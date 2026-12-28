"""Lots de Brasillon et de Cruxmont : lots_village.py, avec le manifeste d'Atelier traduit à la volée.

    python tools/carte/villes/braise_lots.py controler              contrôle les modèles posés (faces, poids)
    python tools/carte/villes/braise_lots.py preparer braise_1      prépare un lot de LOTS (voir LISEZMOI_POSE.md)
    python tools/carte/villes/braise_lots.py noter braise_1_maillages <numéro>

Ce que la traduction ajoute, sans toucher au manifeste : les intérieurs deviennent des modèles, les portes reçoivent un
pivot (leur passage reste libre), les feux et lampes deviennent des « lumiere », et les toits d'obsidienne une ardoise
mate (le marbre noir brille).
"""
import copy
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import couverture as cv  # noqa: E402
import importer_modeles as imp  # noqa: E402
import lots_village as lv  # noqa: E402

DOMAINE = "braise_cruxmont"
LOTS = {
    "braise_1": ["brasillon_maison_canal", "brasillon_maison_forgeron", "brasillon_maison_haute", "brasillon_maison_jumelle",
                 "brasillon_maison_orgue", "brasillon_maison_tablee"],
    "braise_2": ["brasillon_forge_kolven", "brasillon_bains", "brasillon_halle_enclumes", "canal_droit", "canal_virage",
                 "canal_croix", "canal_chute", "canal_tete", "pont_basalte", "pont_grille"],
    "braise_3": ["porte_braise_fermee", "porte_braise_ouverte", "porte_braise_cadre", "porte_braise_vantail_gauche",
                 "porte_braise_vantail_droit", "muraille_cendre_a", "muraille_cendre_b", "muraille_cendre_c"],
    "braise_4": ["cruxmont_maison_encastree", "cruxmont_maison_chevalement", "cruxmont_bouche_mine", "cruxmont_ascenseur_tour",
                 "cruxmont_ascenseur_cabine", "cruxmont_ascenseur_contrepoids", "rail_droit", "rail_courbe", "rail_butoir",
                 "wagonnet_vide", "wagonnet_plein", "wagonnet_renverse", "passerelle_droite", "passerelle_escalier",
                 "passerelle_palier", "passerelle_pont"],
}
# Genre du manifeste : (portée, intensité, couleur) de la lampe posée dans Studio.
LAMPES = {"lampe": (15, 0.8, [255, 178, 104]), "feu": (22, 1.2, [255, 132, 58]), "feu_vivant": (44, 2.0, [255, 132, 58]),
          "braise": (60, 2.0, [255, 120, 48])}
MATES = {"Marble": ("Slate", "RF_ardoise")}  # aucun reflet
TOIT = {(44, 38, 50): [70, 62, 76], (36, 31, 42): [62, 55, 68]}  # la texture d'ardoise assombrit : obsidienne relevée

_origine, _cache = imp.manifeste, {}


def traduire(m0):
    m = copy.deepcopy(m0)
    for st in m["styles"].values():
        for p in st.values():
            if p["matiere"] in MATES:
                p["matiere"], p["variante"] = MATES[p["matiere"]]
    sortie = []
    for x in m["modeles"]:
        x["points"] = [p for p in x.get("points", []) if isinstance(p, dict)]
        x["lumieres"] = [{"position": p["pos"], "portee": LAMPES[p["genre"]][0], "intensite": LAMPES[p["genre"]][1],
                          "couleur": LAMPES[p["genre"]][2]} for p in x["points"] if p["genre"] in LAMPES]
        dedans = x.pop("interieur", None)
        _porte[x["nom"]] = x.get("porte", [])
        x["portes"] = [{"nom": q["nom"], "position": q["pos"], "rot_z": q.get("rz", 0), "ouvrable": bool(dedans),
                        "pivot": [q["pos"][0] - q["largeur"] / 2, q["pos"][1], q["pos"][2]]} for q in x.pop("porte", [])]
        x["couleurs_defaut"] = {k: TOIT.get(tuple(c), c) for k, c in x["couleurs_defaut"].items()}
        sortie.append(x)
        if dedans:
            nom = Path(dedans["fichier"]).stem
            x["interieur"], x["visitable"] = nom, True
            base = {k: v["couleur"] for k, v in m["styles"][x["style"]].items()}
            sortie.append({"nom": nom, "fichier": dedans["fichier"], "style": x["style"], "triangles": dedans["triangles"],
                           "couleurs_defaut": {k: TOIT.get(tuple(c), c) for k, c in base.items()}, "groupe": x["nom"]})
    m["modeles"] = sortie
    return m


def manifeste(domaine):
    if domaine != DOMAINE:
        return _origine(domaine)
    if domaine not in _cache:
        _cache[domaine] = traduire(imp.lire_json(imp.CARTE / domaine / "manifeste.json"))
    return _cache[domaine]


imp.manifeste = manifeste
MAILLE, GROSSE = 2.0, 4.0  # studs : cube de base des boîtes hautes, petits et grands bâtiments


def boites_hautes(m):
    """Bâtiment visitable : cheminées, souches et pignons de pierre au-dessus des portes, que le manifeste laisse sans
    boîte. Les points découverts sont rangés en cubes, puis les cubes voisins réunis. Près d'une porte, rien n'est ajouté
    plus bas que son linteau : aucun passage ne peut se fermer."""
    portes = _porte[m["nom"]]
    seuil = max(q["pos"][2] + q["hauteur"] for q in portes) + 0.5
    maille = GROSSE if max(m["taille"][:2]) > 55 else MAILLE
    r = cv.bilan(DOMAINE, m, imp.boites(DOMAINE, m), np.random.default_rng(5))
    pts = np.concatenate([x[2] for k, x in r.items() if k in ("Stone", "Wall")] or [np.zeros((0, 3))])
    loin = np.ones(len(pts), bool)
    for q in portes:
        x, _, z = imp.versroblox(q["pos"])
        loin &= np.hypot(pts[:, 0] - x, pts[:, 2] - z) > q["largeur"] / 2 + 6
    pts = pts[((pts[:, 1] > seuil) | loin) & (pts[:, 1] > 0.3)]
    pleins = {tuple(c) for c in np.floor(pts / maille).astype(int)}
    neuves = []
    while pleins:
        a = min(pleins, key=lambda c: (c[1], c[0], c[2]))
        b = list(a)
        for axe in (1, 0, 2):
            while True:
                n = [range(a[k], b[k] + 1) for k in range(3)]
                n[axe] = [b[axe] + 1]
                if not all((x, y, z) in pleins for x in n[0] for y in n[1] for z in n[2]):
                    break
                b[axe] += 1
        pleins -= {(x, y, z) for x in range(a[0], b[0] + 1) for y in range(a[1], b[1] + 1) for z in range(a[2], b[2] + 1)}
        bas, haut = np.array(a) * maille, (np.array(b) + 1) * maille
        dedans = pts[((pts >= bas) & (pts <= haut)).all(1)]
        bas, haut = dedans.min(0) - 0.15, dedans.max(0) + 0.15  # serrée sur la pierre vue
        c, t = (bas + haut) / 2, haut - bas
        neuves.append([float(c[0]), float(-c[2]), float(c[1]), float(t[0]), float(t[2]), float(t[1]), 0.0, 0.0])
    return neuves


_porte = {}


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    if sys.argv[1] == "controler":
        noms = [n for l in LOTS.values() for n in l]
        noms += [m["interieur"] for m in manifeste(DOMAINE)["modeles"] if m.get("interieur") and m["nom"] in noms]
        return imp.controler([f"{DOMAINE}/{n}" for n in noms], False)
    if sys.argv[1] == "preparer":
        for m in manifeste(DOMAINE)["modeles"]:
            if m.get("visitable") and m["nom"] in LOTS[sys.argv[2]]:
                neuves = boites_hautes(m)
                m["collisions"] += neuves
                print(f"{m['nom']} : {len(neuves)} boîtes hautes")
        return lv.preparer(sys.argv[2], [f"{DOMAINE}/{n}" for n in LOTS[sys.argv[2]]])
    sys.argv = ["lots_village.py", *sys.argv[1:]]
    return lv.main()


if __name__ == "__main__":
    raise SystemExit(main())
