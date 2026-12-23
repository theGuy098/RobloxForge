"""Garde-fou avant chaque envoi vers le dépôt PUBLIC : refuse un secret, une donnée personnelle ou un fichier trop lourd.

Usage : python -I tools/verifier_secrets.py                              (fichiers indexés, avant un commit)
        python -I tools/verifier_secrets.py origin/phase-0/setup..HEAD   (tout ce qui va partir, avant un push)
Code 1 si quelque chose doit rester privé.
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


def objets(plage):
    """(nom, empreinte) des fichiers à contrôler : l'index, ou tout ce que contiennent les commits de la plage."""
    if plage is None:
        brut = subprocess.run(["git", "diff", "--cached", "--raw", "--no-abbrev", "--diff-filter=ACMR", "-z"], capture_output=True, check=True).stdout
    else:
        brut = subprocess.run(["git", "log", "-m", "--raw", "--no-abbrev", "--diff-filter=ACMR", "--no-renames", "--format=", "-z", plage], capture_output=True, check=True).stdout
    morceaux = brut.decode("utf-8", "surrogateescape").lstrip("\0\n").split("\0")
    vus = {}
    for entete, nom in zip(morceaux[::2], morceaux[1::2]):
        vus[(nom, entete.strip().split(" ")[3])] = True
    return list(vus)


def lire(flux, empreinte):
    flux.stdin.write(empreinte.encode() + b"\n")
    flux.stdin.flush()
    entete = flux.stdout.readline().split()
    contenu = flux.stdout.read(int(entete[2]))
    flux.stdout.read(1)
    return contenu


def main():
    plage = sys.argv[1] if len(sys.argv) > 1 else None
    a_voir = objets(plage)
    fautes = []
    flux = subprocess.Popen(["git", "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    for nom, empreinte in a_voir:
        if INTERDITS.search(nom):
            fautes.append((nom, "fichier privé"))
            continue
        contenu = lire(flux, empreinte)
        if len(contenu) > MAXIMUM:
            fautes.append((nom, f"trop lourd ({len(contenu) // 1_000_000} Mo)"))
        if nom.lower().endswith(BINAIRES):
            continue
        fautes += [(nom, genre) for genre, motif in MOTIFS.items() if re.search(motif, contenu)]
    flux.stdin.close()
    print(f"{len(a_voir)} fichiers contrôlés.")
    for nom, genre in fautes:
        print(f"REFUSÉ  {genre} : {nom}")
    print("Rien de privé dans l'envoi." if not fautes else f"{len(fautes)} problème(s) : ne pas envoyer.")
    return 1 if fautes else 0


if __name__ == "__main__":
    getattr(sys.stdout, "reconfigure", lambda **_: None)(encoding="utf-8")
    sys.exit(main())
