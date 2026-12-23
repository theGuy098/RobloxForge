"""Garde-fou avant chaque envoi vers le dépôt PUBLIC : refuse un secret, une donnée personnelle ou un fichier trop lourd.

Usage : python -I tools/verifier_secrets.py   (contrôle les fichiers indexés par git ; code 1 si quelque chose doit rester privé)
"""
import re
import subprocess
import sys

MOTIFS = {
    "jeton GitHub": rb"gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}",
    "clé d'API": rb"sk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}",
    "clé privée": rb"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "cookie Roblox": rb"_\|WARNING:-DO-NOT-SHARE-THIS",
    "jeton JWT": rb"eyJ[A-Za-z0-9_-]{20,}\.eyJ[A-Za-z0-9_-]{20,}",
    "clé affectée": rb"(?i)(?:api[_-]?key|secret|password|mot_de_passe)[\"']?\s*[:=]\s*[\"'][A-Za-z0-9+/=_-]{16,}[\"']",
    "adresse e-mail personnelle": rb"[A-Za-z0-9._%+-]+@(?:gmail|hotmail|outlook|yahoo|icloud|proton)[A-Za-z.]*\.[a-z]{2,}",
    "webhook": rb"hooks\.slack\.com/services/|discord(?:app)?\.com/api/webhooks/\d",
}
INTERDITS = re.compile(r"\.jsonl$|(^|/)\.env|credentials\.json$|token_[^/]*\.json$|user_profile\.json$|\.pem$|\.key$|^C--Users|^\.claude/(?!skills/)")
BINAIRES = (".glb", ".png", ".jpg", ".jpeg", ".fbx", ".blend", ".wav", ".mp3", ".ogg", ".npy", ".npz", ".zip")
MAXIMUM = 95_000_000  # GitHub refuse un fichier de plus de 100 Mo


def main():
    noms = subprocess.run(["git", "diff", "--cached", "--name-only", "--diff-filter=ACMR", "-z"], capture_output=True, check=True).stdout
    fautes = []
    for nom in filter(None, noms.decode("utf-8", "surrogateescape").split("\0")):
        if INTERDITS.search(nom):
            fautes.append((nom, "fichier privé"))
            continue
        taille = int(subprocess.run(["git", "cat-file", "-s", ":" + nom], capture_output=True, check=True).stdout)
        if taille > MAXIMUM:
            fautes.append((nom, f"trop lourd ({taille // 1_000_000} Mo)"))
        if nom.lower().endswith(BINAIRES):
            continue
        contenu = subprocess.run(["git", "cat-file", "blob", ":" + nom], capture_output=True, check=True).stdout
        fautes += [(nom, genre) for genre, motif in MOTIFS.items() if re.search(motif, contenu)]
    for nom, genre in fautes:
        print(f"REFUSÉ  {genre} : {nom}")
    print("Rien de privé dans l'envoi." if not fautes else f"{len(fautes)} problème(s) : ne pas envoyer.")
    return 1 if fautes else 0


if __name__ == "__main__":
    getattr(sys.stdout, "reconfigure", lambda **_: None)(encoding="utf-8")
    sys.exit(main())
