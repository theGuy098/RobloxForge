"""Propose le plan du village du Val d'Aube : bâtiments uniques placés à la main, maisons rangées le long des rues.

    lune run <export des hauteurs> > hauteurs.csv     (grille x -760..300, z 6640..7560, pas de 10 studs, « w » = eau)
    python tools/carte/plan_village.py hauteurs.csv   écrit docs/refonte/donnees/plan_val_daube.json et l'image du plan

Repère Roblox : x vers l'est, z vers le sud. `lacet` en degrés ; la façade d'un modèle regarde +z à 0°, +x à 90°.
Rien n'est posé : ce fichier est une proposition à relire. Aucun tirage au hasard non fixé.
"""
import json
import math
import pathlib
import random
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

RACINE = pathlib.Path(__file__).resolve().parents[2]
SORTIE = RACINE / "docs/refonte/donnees/plan_val_daube.json"
IMAGE = RACINE / "docs/captures/pose/plan_village.png"
X0, Z0, PAS = -760, 6640, 10

PLACE = Polygon([(-278, 7122), (-262, 7078), (-212, 7046), (-160, 7056), (-140, 7092), (-152, 7130), (-196, 7158),
                 (-236, 7180), (-274, 7168)])
ARRIVEE = Point(-250, 7150)  # le joueur y apparaît et regarde le Colosse, au sud-est : rien devant lui
RUES = {  # axe, largeur
    "Route du Festival": ([(-228, 7124), (-262, 7052), (-318, 6934), (-383, 6882), (-401, 6861), (-469, 6754)], 13),
    "Route des Roseaux": ([(-230, 7130), (-177, 7147), (-121, 7149), (-68, 7168), (-18, 7193), (36, 7237), (102, 7288)], 12),
    "Rue du Ruisseau": ([(-150, 7084), (-90, 7062), (-20, 7050), (60, 7058), (140, 7046), (215, 7058)], 9),
    "Ruelle du Lavoir": ([(-206, 7050), (-196, 7000), (-168, 6950), (-150, 6905)], 7),
    "Chemin des Vergers": ([(-262, 7092), (-330, 7078), (-410, 7088), (-500, 7070), (-580, 7084)], 8),
    "Ruelle de la Forge": ([(40, 7056), (32, 7010), (4, 6970), (-70, 6950)], 7),
}
# Bâtiments uniques : nom, x, z, lacet, raison.
UNIQUES = [
    ("tour_cloche", -192, 7112, 0, "au bout de la Route du Festival, le Colosse juste derrière : première image du village"),
    ("auberge_lueur", -316, 7134, 82, "ouvre sur la place, premier toit pour qui arrive de Brèchemoulin"),
    ("halle_marche", -122, 7022, -44, "côté du ruisseau, un grand côté ouvert vers la place"),
    ("forge_haldren", -30, 7008, 0, "un peu à l'écart, près de l'eau : bruit et feu loin des chaumes"),
]
MARGE = {"tour_cloche": 4, "auberge_lueur": 6, "halle_marche": 5, "forge_haldren": 8}
MAISONS = ["maison_colombage", "maison_longere", "maison_ronde", "maison_tisserands", "maison_perron"]
RESERVEES = 18  # maisons encore à recevoir d'Atelier
RESERVE = (46, 40)  # studs : lot moyen d'une maison à venir
MURS = [[238, 222, 188], [232, 206, 172], [222, 196, 158], [226, 214, 196], [214, 182, 150], [236, 210, 184]]
CHAUMES = [[194, 163, 105], [178, 150, 104], [206, 176, 118], [168, 146, 110]]
BARDEAUX = [[150, 112, 78], [128, 104, 92], [142, 118, 88], [118, 100, 84]]
DENIVELE_MAX = 7.5  # studs sous un bâtiment : au-delà, il faudrait un gros terrassement


def hauteurs(p):
    lignes = [x.split(",") for x in pathlib.Path(p).read_text(encoding="utf-8").split()]
    return (np.array([[float(c.rstrip("w")) for c in x] for x in lignes]),
            np.array([[c.endswith("w") for c in x] for x in lignes]))


def main():
    h, eau = hauteurs(sys.argv[1])
    manifeste = json.loads((RACINE / "art/export/carte/val_daube_village/manifeste.json").read_text(encoding="utf-8"))
    emprises = {m["nom"]: m["emprise"] for m in manifeste["modeles"]}

    def emprise(nom, x, z, lacet, marge=0.0):
        if nom == "reserve":
            b = box(-RESERVE[0] / 2 - marge, -RESERVE[1] / 2 - marge, RESERVE[0] / 2 + marge, RESERVE[1] / 2 + marge)
        else:
            mini, maxi = emprises[nom]["min"], emprises[nom]["max"]  # Blender : z du jeu = -y
            b = box(mini[0] - marge, -maxi[1] - marge, maxi[0] + marge, -mini[1] + marge)
        # Un lacet positif tourne +z vers +x ; dans le repère (x, z) de shapely, c'est l'angle opposé.
        return translate(rotate(b, -lacet, origin=(0, 0)), x, z)

    def sol(poly):
        x0, z0, x1, z1 = poly.bounds
        v = [h[j, i] for j in range(h.shape[0]) for i in range(h.shape[1])
             if x0 <= X0 + i * PAS <= x1 and z0 <= Z0 + j * PAS <= z1 and poly.buffer(4).covers(Point(X0 + i * PAS, Z0 + j * PAS))]
        return (min(v), max(v)) if v else (0.0, 99.0)

    rues = {k: LineString(a).buffer(w / 2) for k, (a, w) in RUES.items()}
    voirie = unary_union(list(rues.values()))
    ruisseau = unary_union([box(X0 + i * PAS - 9, Z0 + j * PAS - 9, X0 + i * PAS + 9, Z0 + j * PAS + 9)
                            for j, i in zip(*np.nonzero(eau), strict=True)])
    lots, pris = [], []
    vue = LineString([ARRIVEE, (-100, 7450)]).buffer(22, cap_style="flat")
    libre = ARRIVEE.buffer(28).union(vue)
    for nom, x, z, lacet, raison in UNIQUES:
        p = emprise(nom, x, z, lacet)
        if p.intersects(libre):
            print("gêne l'arrivée :", nom)
        bas, haut = sol(p)
        lots.append({"nom": nom, "x": x, "z": z, "lacet": lacet, "sol": round((bas + haut) / 2, 1),
                     "denivele": round(haut - bas, 1), "raison": raison})
        pris.append(p.buffer(MARGE[nom]))
        if nom != "tour_cloche" and p.intersects(voirie):
            print("chevauche une rue :", nom)

    # Emplacements le long des rues, des deux côtés, façade vers la rue ; les plus proches de la place d'abord.
    alea = random.Random(31)
    candidats = []
    for rue, (axe, largeur) in RUES.items():
        ligne = LineString(axe)
        d = 14.0
        while d < ligne.length - 6:
            a, b = ligne.interpolate(d - 1), ligne.interpolate(d + 1)
            p, tx, tz = ligne.interpolate(d), (b.x - a.x) / 2, (b.y - a.y) / 2
            for cote in (-1, 1):
                nx, nz = -tz * cote, tx * cote
                candidats.append((PLACE.distance(p), rue, p.x, p.y, nx, nz, largeur))
            d += 6
    candidats.sort(key=lambda c: c[0])
    maisons = 0
    compte = dict.fromkeys(MAISONS, 0)
    for _, rue, px, pz, nx, nz, largeur in candidats:
        if maisons >= 12 + RESERVEES:
            break
        # Deux maisons présentes pour trois à venir, en évitant de répéter la voisine.
        presente = maisons % 5 in (0, 2) and sum(compte.values()) < 12
        noms = sorted(MAISONS, key=lambda n: (compte[n], MAISONS.index(n))) if presente else ["reserve"]
        for nom in noms:
            voisins = [m for m in lots if m["nom"] == nom and math.hypot(m["x"] - px, m["z"] - pz) < 95]
            if presente and voisins:
                continue
            fond = RESERVE[1] / 2 if nom == "reserve" else -emprises[nom]["min"][1]
            recul = largeur / 2 + fond + alea.uniform(2.5, 8)
            x, z = round(px + nx * recul, 1), round(pz + nz * recul, 1)
            lacet = round(math.degrees(math.atan2(-nx, -nz)) + alea.uniform(-9, 9))
            p = emprise(nom, x, z, lacet)
            bas, haut = sol(p)
            if (haut - bas > DENIVELE_MAX or p.intersects(voirie) or p.intersects(PLACE) or p.distance(ruisseau) < 6 or p.intersects(libre)
                    or any(p.buffer(5).intersects(q) for q in pris)):
                continue
            lot = {"nom": nom, "x": x, "z": z, "lacet": lacet, "sol": round((bas + haut) / 2, 1),
                   "denivele": round(haut - bas, 1), "rue": rue}
            if nom != "reserve":
                k = compte[nom]
                compte[nom] += 1
                toits = BARDEAUX if nom in ("maison_colombage", "maison_tisserands") else CHAUMES
                lot["teintes"] = {"Wall": MURS[(k * 2 + MAISONS.index(nom)) % len(MURS)],
                                  "Roof": toits[(k + MAISONS.index(nom)) % len(toits)]}
                if nom == "maison_perron":
                    del lot["teintes"]["Wall"]  # murs de pierre : cette pièce y porte le bois peint
            lots.append(lot)
            pris.append(p)
            maisons += 1
            break
    donnees = {
        "etat": "PROPOSITION, rien n'est posé",
        "repere": "Roblox, studs ; lacet en degrés, façade vers +z à 0, vers +x à 90",
        "place": [list(map(round, c)) for c in list(PLACE.exterior.coords)[:-1]],
        "rues": {k: {"largeur": w, "axe": a} for k, (a, w) in RUES.items()},
        "lots": lots,
    }
    with open(SORTIE, "w", encoding="utf-8", newline="") as f:
        f.write(json.dumps(donnees, ensure_ascii=False, indent=1) + "\n")

    fig, ax = plt.subplots(figsize=(14, 11.5), dpi=110)
    X, Z = X0 + PAS * np.arange(h.shape[1]), Z0 + PAS * np.arange(h.shape[0])
    ax.contourf(X, Z, h, levels=np.arange(44, 134, 4), cmap="YlGn", alpha=0.55)
    ax.contour(X, Z, h, levels=np.arange(44, 134, 4), colors="#6b7a55", linewidths=0.4)

    def peindre(p, **k):
        for q in getattr(p, "geoms", [p]):
            ax.fill(*q.exterior.xy, **k)
    peindre(ruisseau, color="#4f93b8")
    for p in rues.values():
        peindre(p, color="#c9ad80")
    peindre(PLACE, color="#e6cf9f", ec="#8a6a3a")
    couleurs = {"tour_cloche": "#7a4fa3", "auberge_lueur": "#c4562f", "halle_marche": "#c48b2f", "forge_haldren": "#3f4a55",
                "maison_colombage": "#b9604f", "maison_longere": "#5b8f4a", "maison_ronde": "#d59a3a",
                "maison_tisserands": "#4f6fa8", "maison_perron": "#8c6b55"}
    for m in lots:
        p = emprise(m["nom"], m["x"], m["z"], m["lacet"])
        libre = m["nom"] == "reserve"
        peindre(p, fc="white" if libre else couleurs[m["nom"]], ec="black", lw=0.8, ls="--" if libre else "-", alpha=0.95)
        t, fond = math.radians(m["lacet"]), 21
        ax.plot([m["x"], m["x"] + math.sin(t) * fond], [m["z"], m["z"] + math.cos(t) * fond], color="black", lw=1)
        etiquette = "libre" if libre else m["nom"].replace("maison_", "").split("_")[0]
        ax.text(m["x"], m["z"], etiquette, ha="center", va="center", fontsize=7.5, color="black" if libre else "white",
                weight="bold")
    for k, (a, _) in RUES.items():
        q = LineString(a).interpolate(0.62, normalized=True)
        ax.text(q.x, q.y, k, fontsize=8, style="italic", ha="center", color="#4a3515")
    ax.text(-100, 7440, "Colosse", ha="center", fontsize=13, weight="bold", color="#555")
    ax.set(xlim=(-640, 260), ylim=(7480, 6660), aspect="equal", xlabel="x (est à droite)", ylabel="z (nord en haut)",
           title="Val d'Aube : plan proposé, rien n'est posé (trait = façade, pointillé = maison à venir)")
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(IMAGE, bbox_inches="tight")
    reserves = sum(m["nom"] == "reserve" for m in lots)
    print(f"{len(lots)} lots : {len(UNIQUES)} uniques, {sum(compte.values())} maisons {compte}, {reserves} réservés")
    print("dénivelé max", max(m["denivele"] for m in lots), [(m["nom"], m["denivele"]) for m in lots[:4]])


if __name__ == "__main__":
    main()
