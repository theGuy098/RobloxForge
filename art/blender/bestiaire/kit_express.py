"""Voie rapide du bestiaire (kit.py -- <id> --express) : le modèle est sculpté par l'auteur, tout le reste vient du jeu.

- effets.json : fait à partir de THEME et de la palette, sauf si EFFETS est écrit dans le script ;
- jeu.json : geste d'attaque, allure et compétences choisis dans JEU, au format de src/shared/data/monstres/styles ;
- planche des poses : le modèle dans les vraies poses du jeu (shared/logic/monstres/Poses, calculées par lune)."""
import json
import math
import os
import re
import subprocess

import numpy as np
from PIL import Image

import kit_anim
import kit_effets
import kit_rendu as rendu

# thème : textures (attaque, compétence, mort), genre de l'onde, couleur 1 et 2
THEMES = {
    "nature": ("leaf", "leaf", "leaf", (122, 176, 74), (214, 226, 150)), "eau": ("drop", "drop", "smoke", (92, 178, 214), (222, 244, 250)),
    "poison": ("drop", "smoke", "smoke", (128, 176, 74), (206, 226, 120)), "feu": ("flame", "flame", "smoke", (240, 122, 40), (255, 214, 120)),
    "glace": ("shard", "shard", "shard", (160, 212, 240), (236, 248, 255)), "foudre": ("bolt", "bolt", "spark", (120, 176, 255), (240, 246, 255)),
    "sable": ("smoke", "smoke", "smoke", (214, 178, 116), (242, 222, 176)), "pierre": ("shard", "smoke", "smoke", (150, 144, 134), (206, 200, 188)),
    "cristal": ("shard", "orb", "shard", (168, 120, 230), (232, 212, 255)), "ombre": ("smoke", "orb", "smoke", (104, 78, 150), (190, 160, 226)),
    "astral": ("spark", "orb", "spark", (138, 120, 240), (240, 220, 160)), "lumiere": ("spark", "feather", "spark", (240, 206, 120), (255, 246, 214)),
    "encre": ("rune", "rune", "smoke", (70, 74, 140), (214, 200, 160)), "sang": ("spark", "smoke", "smoke", (176, 48, 56), (232, 150, 130)),
}
# articulation d'où part le coup, premier nom présent dans le squelette
BRAS = {"griffes": ("MainD", "PoingD", "PatteAvD", "SerreD", "BoutAileD"), "coup_poing": ("PoingD", "MainD"), "ecrasement": ("PoingD", "MainD", "PatteAvD", "Corps"),
        "lame": ("MainD", "PoingD"), "pince": ("PinceMainD", "MainD"), "tentacule": ("BrasD", "MainD"), "coup_queue": ("Queue2", "Dard", "Queue1", "Queue"),
        "piqure": ("Dard", "Queue2", "Mandibules", "Tete"), "corne": ("Tete",), "bec": ("Tete",), "morsure": ("Machoire", "Mandibules", "Tete"), "crachat": ("Machoire", "Tete")}


def effets_auto(mod, noms, dire):
    t = getattr(mod, "THEME", None)
    if t not in THEMES:
        dire("ERREUR", f"THEME = {t!r} : choisir parmi {', '.join(THEMES)}")
        t = "nature"
    a, s, m, c1, c2 = THEMES[t]
    c1, c2 = getattr(mod, "COULEURS_EFFET", (c1, c2))
    H, boss = mod.HAUTEUR, str(mod.RANG).lower() == "boss"
    jeu = getattr(mod, "JEU", {})
    bout = next((n for n in BRAS.get(jeu.get("m1"), ()) if n in noms), "Tete" if "Tete" in noms else "Corps")
    corps = next(n for n in ("Poitrine", "Corps", "S3", "Tete") if n in noms)
    base = dict(offset=[0, 0, 0], color=list(c1), color2=list(c2))
    k = 1.5 if boss else 1
    E = {
        f"attack_{mod.ID}": [dict(kind="trail", anchor="weapon", joint=bout, texture=a, size=round(H * 0.12, 2), duration=0.3, count=8, speed=3),
                             dict(kind="burst", anchor="weapon", joint=bout, repere="impact", texture=a, size=round(H * 0.07, 2) if H > 3 else 0.2, duration=0.5, count=int(12 * k), speed=8)],
        f"special_{mod.ID}": [dict(kind="ring", anchor="ground", joint="Racine", repere="impact", texture=s, size=round(min(H * 1.5, 24), 1), duration=0.6),
                              dict(kind="burst", anchor="caster", joint=corps, repere="impact", texture=s, size=round(H * 0.08, 2) if H > 3 else 0.2, duration=0.8, count=int(20 * k), speed=10)],
        f"death_{mod.ID}": [dict(kind="burst", anchor="caster", joint=corps, texture=m, size=round(H * 0.12, 2), duration=1.2, count=int(18 * k), speed=5),
                            dict(kind="burst", anchor="caster", joint=corps, texture=a, size=round(H * 0.07, 2) if H > 3 else 0.2, duration=1.6, count=int(12 * k), speed=3)],
        f"aura_{mod.ID}": [dict(kind="aura", anchor="caster", joint=corps, texture=a, size=0.25 if H < 8 else 0.45, duration=2.4, count=6 if not boss else 12, speed=1, loop=True)],
    }
    if boss:
        E[f"ultimate_{mod.ID}"] = [dict(kind="shockwave", anchor="ground", joint="Racine", repere="impact", texture=s, size=30, duration=0.9),
                                   dict(kind="column", anchor="ground", joint="Racine", repere="impact", texture=s, size=round(H, 1), duration=1.2),
                                   dict(kind="burst", anchor="caster", joint=corps, repere="impact", texture=a, size=round(H * 0.1, 2), duration=1.2, count=40, speed=16)]
    return {n: {"layers": [{**l, **{x: y for x, y in base.items() if x not in l}} for l in L]} for n, L in E.items()}


def controle_jeu(mod, racine, dire):
    J = getattr(mod, "JEU", None)
    if not J:
        dire("ERREUR", 'JEU manque : {"m1": geste, "allure": allure, "cone": {"variante": ...}, "charge": {"variante": ...}}')
        return {"m1": "griffes", "allure": "standard"}
    T = open(os.path.join(racine, "src", "shared", "logic", "monstres", "Styles.lua"), encoding="utf-8").read()
    liste = lambda n: re.findall(r'"(\w+)"', re.search(r"Styles\." + n + r" = \{(.*?)\n\}", T, re.S)[1])
    for v, l in ((J.get("m1"), "GESTES"), (J.get("allure"), "ALLURES"), (J.get("cone", {}).get("variante"), "VARIANTES_CONE"), (J.get("charge", {}).get("variante"), "VARIANTES_CHARGE")):
        if v not in liste(l):
            dire("ERREUR", f"JEU : {v!r} absent de Styles.{l} ({', '.join(liste(l))})")
    return J


class _Faux:
    anims = {}


def poses(mod, S, sq, racine, essais, J, dire):
    """Le modèle dans les poses du jeu ; écart au sol dit pour chaque pose."""
    lune = next((p for p in (os.environ.get("RF_LUNE"), "/tmp/claude-0/s/466780341681/scratchpad/bin/lune", "lune") if p and (os.path.exists(p) or p == "lune")), "lune")
    r = subprocess.run([lune, "run", os.path.join(racine, "art", "blender", "bestiaire", "kit_poses.luau"), mod.MORPHOTYPE, J["m1"], J["allure"]], capture_output=True, text=True, cwd=racine)
    if r.returncode:
        dire("avis", "poses du jeu non calculées : " + r.stderr.strip()[:300])
        return
    D = json.loads(r.stdout)
    H, ims, vole = mod.HAUTEUR, [], mod.MORPHOTYPE in ("Volant", "Flottant")
    for n in ("marche_1", "marche_2", "course", "coup_prepare", "coup", "competence", "mort"):
        p, e = D[n]["pose"], D[n]["echelle"]
        p = p if isinstance(p, dict) else {}
        R = np.repeat(np.eye(3)[None], len(sq.noms), 0)
        T = np.zeros((len(sq.noms), 3))
        for a, v in p.items():
            if a in sq.i:
                R[sq.i[a]] = kit_anim.rot(*(math.degrees(v.get(q, 0)) for q in ("rx", "ry", "rz")))
                T[sq.i[a]] = [v.get(q, 0) * H for q in ("x", "y", "z")]
        W, P = sq.fk(R, T)
        ech = np.diag([e["x"], e["y"], e["z"]])
        W, P = ech @ W, P @ ech
        bas = sq.bas(W, P, tout=True)
        if n == "mort" or not vole:
            borne = (0.9 if n == "mort" else 0.35) * H            # ModelAnimator.colle : CORRECTION_MAX_PART et _COMPLETE
            P[:, 1] -= np.clip(bas, -borne, borne)
            if abs(bas) > borne:
                dire("avis", f"pose {n} : {bas:+.2f} studs du sol, plus que ce que le jeu rattrape")
        A = type("A", (), dict(duree=1.0, temps=[0, 1], W=np.stack([W, W]), P=np.stack([P, P])))
        V_, N_, _, _ = kit_anim.deformer(sq, S, A, 0) if e["x"] == e["y"] == e["z"] == 1 else _etirer(sq, S, W, P)
        S2 = type("S2", (), {})()
        S2.__dict__.update(S.__dict__)
        cam = rendu.cadrer(_Vue(S, V_), 32, 8, 300, 300, fov=26, marge=1.05)
        omb = rendu.CarteOmbre(V_, rendu.SOLEIL, 512)
        ims.append(rendu.etiqueter(rendu.image(rendu.dessiner(S, cam, ss=1, P=V_, N=N_, texture=getattr(S, "texture", None), ombre=omb, px=0.05)), n, 12))
    im = Image.new("RGB", (300 * 4, 600), (20, 26, 34))
    for i, x in enumerate(ims):
        im.paste(x, (300 * (i % 4), 300 * (i // 4)))
    f = os.path.join(essais, "poses.png")
    im.save(f)
    print("poses du jeu :", f, flush=True)


class _Vue:
    """Ce que cadrer lit d'un modèle, avec d'autres sommets."""

    def __init__(self, S, P):
        self.__dict__.update({k: v for k, v in S.__dict__.items() if k != "P"})
        self.P = P

    def bornes(self):
        X = self.P.reshape(-1, 3)
        return X.min(0), X.max(0)

    def __len__(self):
        return len(self.P)


def _etirer(sq, S, W, P):
    B = kit_anim.B2J
    j = sq.art2j[S.art]
    Wb = np.einsum("ai,kij,jb->kab", B.T, W, B)
    return np.einsum("tij,tkj->tki", Wb[j], S.P - (sq.piv[j] @ B)[:, None]) + (P @ B)[j][:, None], S.N, W, P


def livrer(mod, S, m, squelette, racine, essais, dire):
    d = os.path.join(racine, "art", "export", "bestiaire", mod.ID)
    J = controle_jeu(mod, racine, dire)
    sq = kit_anim.Squelette(S, m, squelette)
    sq.anims = {}
    if not getattr(mod, "EFFETS", None):
        mod.EFFETS = effets_auto(mod, sq.noms, dire)
        kit_effets.preparer(mod, sq, squelette, racine, dire)
    with open(os.path.join(d, "jeu.json"), "w", encoding="utf-8") as f:
        json.dump({"id": mod.ID, "morphotype": mod.MORPHOTYPE, "taille": mod.HAUTEUR, "rang": mod.RANG, "style": J}, f, ensure_ascii=False, indent=1)
    poses(mod, S, sq, racine, essais, J, dire)
