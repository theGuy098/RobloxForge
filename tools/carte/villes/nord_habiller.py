"""Matières fines des modèles de Vigile et de la Montée : l'importeur ne connaît que la matière de base de couronne_confins.

    python tools/carte/lots_village.py preparer nord_1 couronne_confins/...   (maillages déjà notés)
    python tools/carte/villes/nord_habiller.py nord_1 [nord_2 ...]            -> réécrit <lot>.json et <lot>.rbxm
"""
import json
import pathlib
import subprocess
import sys

RACINE = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RACINE / "tools/carte"))
import importer_modeles as imp  # noqa: E402

ENVOI = RACINE / "art/export/envoi/pose"
# pièce : (matière de base, variante, éclaircissement). Les pierres et les ardoises sont déjà taillées dans le maillage :
# un grain fin suffit. La variante multiplie la couleur, il faut donc l'éclaircir pour garder la teinte du manifeste.
HABITS = {
    "Stone": ("Limestone", "RF_pierre_lisse", 1.35), "Trim": ("Limestone", "RF_pierre_lisse", 1.35),
    "Wood": ("Wood", "RF_bois", 1.35), "Snow": ("Snow", "", 1.0), "Glow": ("Neon", "", 1.0), "Glass": ("Glass", "", 1.0),
}
LAITON = ("Metal", "RF_metal_brosse", 1.15)  # cloches des mâts, ors de la chapelle
PEINT = ("Wood", "RF_bois", 1.3)  # volets, portes et frises peints des maisons


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    for lot in sys.argv[1:]:
        p = ENVOI / f"{lot}.json"
        fiches = json.loads(p.read_text(encoding="utf-8"))
        for f in fiches:
            couleurs = next(m for _, m in imp.modeles([f"couronne_confins/{f['nom']}"]))["couleurs_defaut"]
            for q in f["pieces"]:
                h = HABITS.get(q["nom"])
                if q["nom"] == "Accent":
                    h = (LAITON if "mat_cloches" in f["nom"] or "chapelle" in f["nom"]
                         else PEINT if "vigile_maison" in f["nom"] else ("Fabric", "", 1.0))
                if h:
                    q["matiere"], q["variante"] = h[0], h[1]
                    q["couleur"] = [min(255, round(c * h[2])) for c in couleurs[q["nom"]]]
        imp.ecrire(p, json.dumps(fiches, ensure_ascii=False))
        assert all(f["id"] for f in fiches), f"{lot} : maillages pas encore en ligne"
        subprocess.run(["lune", "run", str(RACINE / "tools/carte/ecrire_lot.luau"), str(p), str(p.with_suffix(".rbxm"))], check=True)
        print(lot, len(fiches), "modèles habillés")


if __name__ == "__main__":
    main()
