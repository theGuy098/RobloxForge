"""Temple-Colosse : assemblage, essai de marche, vues, export.

-- --rapide (construction et marche) | --rendu nom1,nom2 | --export | --final | --sonde
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from temple_colosse_dehors import *  # noqa: E402,F401,F403
import temple_colosse_structure as structure  # noqa: E402
from temple_colosse_controles import chutes, faces  # noqa: E402
import temple_colosse_loin as loin  # noqa: E402
import temple_colosse_decor as decor  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def escaliers_bas():
    """Rez-de-jungle <-> étage noble et citernes, par les trémies du plan (x = ±180)."""
    escalier("escalier_noble", 60, 32, 1.0, 2.5, fichier="structure")
    escalier("escalier_citerne", 80, 32, 1.0, 1.875, fichier="structure")
    for x in (-180, 180):
        P("escalier_noble", x, 330, plan.BAS)
        P("escalier_citerne", x, 630, plan.CIT, 180)
    for x0, x1, y0 in ((-560, -160, 320), (160, 560, 320), (-160, 160, 560)):     # les seules salles de sous-sol
        bat.creuser(((x0 + x1) / 2, (y0 + 880) / 2, -40), (x1 - x0, 880 - y0, 84))
    for s in (-1, 1):
        for u in (162.5, 197.5):                                 # joues pleines des escaliers des citernes
            C(s * u - 1.5, s * u + 1.5, 484, 632, plan.CIT, 4)
    for s in (-1, 1):                                            # garde-corps des deux paires de trémies
        for x, y0, z in ((159, 320, plan.NOBLE), (201, 320, plan.NOBLE), (159, 480, plan.BAS), (201, 480, plan.BAS)):
            for q in range(4):
                P("garde_20", s * x, y0 + 20 + q * 40, z, 90)
                P("garde_20", s * x, y0 + 40 + q * 40, z, 90) if q < 3 else None


bat.point("Départ, allée", 0, -1180, 0)
structure.monter()
monter_corps()
monter_dehors()
escaliers_bas()
if "--nu" not in ARGS:
    decor.meubler()

# nom : (caméra, cible, focale, lumières, soleil, ambiance)
VUES = {
    "tete": ((40, -420, 1080), (0, 120, 1070), 40, 40, 3.0, .8),
    "face": ((0, -2250, 300), (0, 200, 560), 32, 40, 3.0, .8),
    "loin": ((-1800, -2000, 850), (0, 200, 480), 32, 40, 3.0, .8),
    "entree": ((60, -1010, 20), (-30, -100, 250), 20, 60, 3.0, .8),
    "montee": ((130, -330, 118), (60, 120, 150), 20, 60, 3.0, .8),
    "vestibule": ((0, 90, 92), (0, 280, 100), 19, 60, 1.5, .9, 114),
    "promesse": ((-170, 250, 80), (-400, 380, 90), 18, 60, 1.5, .9),
    "forge": ((-150, 320, 660), (20, 480, 630), 17, 60, .4, .55),
    "puits": ((-18, 402, 82), (6, 480, 165), 15, 40, 1.0, .9),
    "regard": ((-74, 390, 1062), (-80, 210, 1085), 18, 50, 1.2, 1.3),
    "giron": ((-70, 180, 238), (40, 520, 218), 20, 40, 3.0, .8),
    "chapelle": ((0, 660, 80), (0, 860, 96), 17, 60, 1.5, .9),
    "halle": ((-200, 660, 24), (60, 820, 14), 18, 60, 1.5, .9),
    "atelier": ((250, 170, 82), (500, 360, 78), 18, 60, 1.5, .9),
    "maitres": ((-270, 740, 82), (-430, 850, 78), 18, 60, 1.5, .9),
    "mains": ((-680, -460, 40), (-1000, -180, 30), 18, 60, 1.5, .9),
    "inacheves": ((680, 270, 60), (1000, 600, 40), 18, 60, 1.5, .9),
    "bassins": ((730, -1180, 60), (1000, -900, 20), 18, 50, 3.0, .8),
}


def construire():
    if bat._meshes is None:
        poses = {p[0] for p in bat.placements}
        for n in [n for n in bat.kits if n not in poses]:          # pièces dessinées mais jamais posées
            del bat.kits[n]
        for k in bat.kits.values():
            k.fermer()
        bat.construire()
        parts = sum(len(bat._meshes[p[0]]) for p in bat.placements)
        print(f"BUDGET {len(bat.kits)} pièces, {len(bat.placements)} poses, {parts} MeshParts, {sum(bat.triangles[p[0]] for p in bat.placements)} triangles posés")


def vues(noms, res=(1280, 720), samples=8):
    construire()
    terrain((-560, 560, 320, 880))
    comme_roblox()
    for n in noms:
        cam, cib, f, nl, sol, amb, *coupe = VUES[n]
        bat.rendre(f"{n}.png", cam, cib, f, res, samples, soleil=sol, ambiance=amb, lumieres=nl, coupe=coupe[0] if coupe else .1)


def donnees():
    """Lieux, apparitions et portes en repère Roblox (x, y, z) : des données, aucun modèle."""
    def r(x, y, z):
        return [round(x), round(z), round(-y)]
    d = dict(lieux=[dict(nom=n, pos=r(x, y, z)) for n, x, y, z in bat.points],
             apparitions=[dict(lieu=a, monstre=m, n=n, pos=r(x, y, z)) for a, m, n, x, y, z in plan.RENCONTRES],
             portes=[dict(genre=g, pos=r(*((k * 80 + 40, li * 80) if axe == "y" else (li * 80, k * 80 + 40)), z), axe="x" if axe == "y" else "z")
                     for (z, axe, li, k), g in sorted(plan.OUVERTURES.items()) if g != "libre"])
    with open(os.path.join(bat.export, "donnees.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    if "--rapide" in ARGS or "--final" in ARGS or not ARGS:
        bat.tester_marche()
        chutes(bat)
    if "--budget" in ARGS:
        construire()
        faces(bat)
    if "--export" in ARGS or "--final" in ARGS:
        construire()
        bat.exporter()                     # vide le dossier d'export : le lointain vient après
        loin.exporter()
        donnees()
    if "--rendu" in ARGS:
        noms = ARGS[ARGS.index("--rendu") + 1].split(",")
        construire()
        if "loin_leger" in noms:
            comme_roblox()
            terrain((-560, 560, 320, 880))
            loin.vue()
            noms.remove("loin_leger")
        if noms:
            vues(noms)
    print("PIECES", len(bat.kits), "kits,", len(bat.placements), "poses,", len(bat.collisions), "collisions libres")
