#!/usr/bin/env python3
"""Agent « computer use » artisanal : un modèle (via anyrouter) agit sur ce PC.

Usage :
    $env:ANYROUTER_API_KEY = "sk-ar-..."          # PowerShell, jamais dans le fichier
    python tools/agent_pc.py "Instruction précise ici"
    python tools/agent_pc.py --auto --max-steps 30 "Instruction"
    python tools/agent_pc.py              # mode interactif : une instruction par ligne

Actions que le modèle peut demander (une par tour, en JSON) :
    powershell, read_file, write_file, screenshot, click, type, key, done
Chaque action est montrée puis confirmée (o/n) sauf avec --auto.
Les commandes destructrices demandent TOUJOURS confirmation, même en --auto.
Dépendances : aucune pour powershell/fichiers ; `pip install pyautogui pillow`
pour screenshot/click/type/key.
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

BASE_URL = os.environ.get("ANYROUTER_BASE_URL", "https://anyrouter.dev/api/v1")
MODEL = os.environ.get("ANYROUTER_MODEL", "nvidia/nemotron-3.5-super-vl-120b-a12b")
WORKDIR = os.environ.get("AGENT_WORKDIR", r"C:\Users\Utilisateur\Documents\RobloxForge")
LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "agent_pc.log")

DANGEROUS = re.compile(
    r"(remove-item|\brm\b|\bdel\b|\brmdir\b|format-|\bformat\b|stop-process|taskkill|"
    r"reg\s+(add|delete)|set-itemproperty|shutdown|restart-computer|git\s+(push|reset|clean)|"
    r"invoke-webrequest|\bcurl\b|\biwr\b|start-bitstransfer|net\s+user|icacls)",
    re.IGNORECASE,
)

SYSTEM = f"""Tu es un agent qui contrôle un PC Windows (PowerShell 5.1) pour exécuter les
instructions de l'utilisateur. Dossier de travail : {WORKDIR}.
À CHAQUE tour, réponds UNIQUEMENT par un objet JSON, sans texte autour, sans markdown :
  {{"thought": "courte explication", "action": "<nom>", ...paramètres}}
Actions :
  powershell  {{"command": "..."}}                 exécute une commande, renvoie stdout/stderr
  read_file   {{"path": "..."}}                     lit un fichier texte (max 20000 car.)
  write_file  {{"path": "...", "content": "..."}}   écrit/écrase un fichier texte UTF-8
  screenshot  {{}}                                  capture l'écran (tu la reçois en image)
  click       {{"x": 0, "y": 0, "double": false}}   clic gauche aux coordonnées de la capture
  type        {{"text": "..."}}                     saisit du texte au clavier
  key         {{"keys": "ctrl+s"}}                  appuie sur une combinaison de touches
  done        {{"summary": "..."}}                  tâche terminée (ou impossible : dis pourquoi)
Règles : une seule action par tour ; ne fais que ce qui est demandé ; vérifie le résultat
(relis le fichier, refais une capture) avant de dire done ; n'efface rien sans demande
explicite ; n'écris jamais de mot de passe ni de clé dans un fichier ; si tu es bloqué,
arrête-toi avec done et explique."""


def log(msg: str) -> None:
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(msg + "\n")


# Modèles gratuits avec vision (liste AnyRouter /models du 2026-12-21), par ordre de préférence.
FALLBACK_MODELS = [
    "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning",
    "intern/intern-s2-free",
    "agents-a1/agents-a1-free",
    "anyrouter/cowork",
    "anyrouter/auto",
    # Testés le 2026-12-21 : nex-n2.6, sage-s2.1-flash, openrouter/free, crux-alpha et
    # arena-auto répondent 403 (BYOK : clé personnelle requise), donc exclus.
]
_models: list[str] = []  # chaîne active, remplie au premier appel


def refresh_models(key: str) -> list[str]:
    """Relit /models et garde les modèles chat gratuits avec vision."""
    req = urllib.request.Request(BASE_URL.rstrip("/") + "/models",
                                 headers={"Authorization": f"Bearer {key}"})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = json.load(r)["data"]
    out = []
    for m in data:
        p = m.get("pricing") or {}
        free = p.get("input_per_1m") == 0 and p.get("output_per_1m") == 0
        caps = m.get("capabilities") or []
        if free and "vision" in caps and "chat" in caps:
            out.append(m["id"])
    return out


def _post(model: str, messages: list[dict], key: str) -> str:
    import time
    body = json.dumps({"model": model, "messages": messages, "temperature": 0.1,
                       "max_tokens": 2000}).encode()
    for attempt in range(1, 4):
        req = urllib.request.Request(
            BASE_URL.rstrip("/") + "/chat/completions", data=body, method="POST",
            headers={"Content-Type": "application/json", "Authorization": f"Bearer {key}"})
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                return json.load(r)["choices"][0]["message"]["content"] or ""
        except urllib.error.HTTPError as e:
            detail = e.read().decode(errors="replace")[:200]
            if e.code in (429, 500, 502, 503, 504) and attempt < 3:
                print(f"  {model}: API {e.code}, nouvel essai dans {10 * attempt}s")
                time.sleep(10 * attempt)
                continue
            raise RuntimeError(f"{model}: API {e.code} {detail}") from e
        except (urllib.error.URLError, TimeoutError, KeyError, IndexError) as e:
            if attempt < 3:
                time.sleep(5)
                continue
            raise RuntimeError(f"{model}: {type(e).__name__} {e}") from e
    raise RuntimeError(f"{model}: échec")


def call_model(messages: list[dict], key: str) -> str:
    """Essaie le modèle principal, puis chaque repli ; relit /models en dernier recours."""
    global MODEL
    if not _models:
        _models.extend([MODEL] + [m for m in FALLBACK_MODELS if m != MODEL])
    tried_refresh = False
    while True:
        for model in list(_models):
            try:
                reply = _post(model, messages, key)
                if model != MODEL:
                    print(f"  (repli sur {model})")
                    MODEL = model  # on reste sur celui qui marche
                return reply
            except RuntimeError as e:
                print(f"  ✗ {e}")
                log(f"ECHEC {e}")
        if tried_refresh:
            raise SystemExit("Tous les modèles ont échoué.")
        tried_refresh = True
        try:
            extra = [m for m in refresh_models(key) if m not in _models]
            print(f"  liste /models relue : {len(extra)} modèle(s) en plus")
            _models[:] = extra or _models
        except Exception as e:  # noqa: BLE001
            raise SystemExit(f"Tous les modèles ont échoué et /models est illisible : {e}")


def parse_action(text: str) -> dict | None:
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL).strip()
    m = re.search(r"\{.*\}", text, flags=re.DOTALL)
    if not m:
        return None
    try:
        return json.loads(m.group(0))
    except json.JSONDecodeError:
        return None


def confirm(prompt: str, auto: bool, dangerous: bool = False) -> bool:
    if auto and not dangerous:
        return True
    tag = " [DESTRUCTIF]" if dangerous else ""
    return input(f"{prompt}{tag} — exécuter ? (o/n) ").strip().lower() in ("o", "oui", "y")


def screenshot_b64() -> str:
    import pyautogui  # type: ignore
    img = pyautogui.screenshot()
    img.thumbnail((1600, 1600))
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return base64.b64encode(buf.getvalue()).decode()


def run_action(a: dict, auto: bool) -> tuple[str, str | None]:
    """Renvoie (texte de résultat, image base64 éventuelle)."""
    act = a.get("action")
    if act == "powershell":
        cmd = str(a.get("command", ""))
        print(f"  PS> {cmd}")
        if not confirm("Commande", auto, bool(DANGEROUS.search(cmd))):
            return "REFUSÉ par l'utilisateur.", None
        p = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", cmd],
                           cwd=WORKDIR, capture_output=True, text=True, timeout=300,
                           encoding="utf-8", errors="replace")
        out = (p.stdout + ("\n[stderr]\n" + p.stderr if p.stderr else ""))[:8000]
        return f"code={p.returncode}\n{out}", None
    if act == "read_file":
        path = os.path.join(WORKDIR, str(a.get("path", "")))
        print(f"  LIRE {path}")
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read(20000), None
    if act == "write_file":
        path = os.path.join(WORKDIR, str(a.get("path", "")))
        print(f"  ÉCRIRE {path} ({len(str(a.get('content', '')))} car.)")
        if not confirm("Écriture fichier", auto, os.path.exists(path)):
            return "REFUSÉ par l'utilisateur.", None
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(str(a.get("content", "")))
        return "fichier écrit", None
    if act == "screenshot":
        return "capture jointe", screenshot_b64()
    if act in ("click", "type", "key"):
        import pyautogui  # type: ignore
        print(f"  {act.upper()} {json.dumps({k: v for k, v in a.items() if k not in ('thought', 'action')}, ensure_ascii=False)}")
        if not confirm("Action souris/clavier", auto):
            return "REFUSÉ par l'utilisateur.", None
        if act == "click":
            fn = pyautogui.doubleClick if a.get("double") else pyautogui.click
            fn(int(a["x"]), int(a["y"]))
        elif act == "type":
            pyautogui.write(str(a.get("text", "")), interval=0.02)
        else:
            pyautogui.hotkey(*str(a.get("keys", "")).lower().split("+"))
        return "ok", None
    return f"Action inconnue : {act!r}", None


def run_task(task: str, key: str, auto: bool, max_steps: int) -> None:
    messages: list[dict] = [{"role": "system", "content": SYSTEM},
                            {"role": "user", "content": task}]
    log(f"\n=== TÂCHE : {task}")
    for step in range(1, max_steps + 1):
        reply = call_model(messages, key)
        log(f"[{step}] MODÈLE : {reply}")
        a = parse_action(reply)
        if a is None:
            messages += [{"role": "assistant", "content": reply},
                         {"role": "user", "content": "Réponse invalide : renvoie UNIQUEMENT un objet JSON."}]
            continue
        print(f"[{step}] {a.get('thought', '')}")
        if a.get("action") == "done":
            print(f"\nTERMINÉ : {a.get('summary', '')}")
            log(f"DONE : {a.get('summary', '')}")
            return
        try:
            result, img = run_action(a, auto)
        except Exception as e:  # noqa: BLE001 - renvoyé au modèle
            result, img = f"ERREUR : {type(e).__name__}: {e}", None
        log(f"    RÉSULTAT : {result[:500]}")
        content: list | str = f"Résultat de {a.get('action')} :\n{result}"
        if img:
            content = [{"type": "text", "text": content},
                       {"type": "image_url", "image_url": {"url": f"data:image/png;base64,{img}"}}]
        messages += [{"role": "assistant", "content": reply}, {"role": "user", "content": content}]
    print(f"\nArrêt : {max_steps} étapes atteintes sans « done ».")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    ap.add_argument("task", nargs="?", help="instruction (sinon mode interactif)")
    ap.add_argument("--auto", action="store_true", help="n'exige pas de confirmation (sauf destructif)")
    ap.add_argument("--max-steps", type=int, default=20)
    args = ap.parse_args()
    key = os.environ.get("ANYROUTER_API_KEY")
    if not key:
        sys.exit("Définis d'abord la clé : $env:ANYROUTER_API_KEY = 'sk-ar-...'")
    if args.task:
        run_task(args.task, key, args.auto, args.max_steps)
        return
    while True:
        try:
            task = input("\nInstruction (vide pour quitter) > ").strip()
        except EOFError:
            break
        if not task:
            break
        run_task(task, key, args.auto, args.max_steps)


if __name__ == "__main__":
    main()
