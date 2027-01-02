"""Dessine le plan de Cruxmont, la ville minière, sur le relief figé : docs/plans_villes/cruxmont/{plan.json, plan.md}.

    python3 tools/carte/cruxmont_plan.py     environ 1 min ; demande lune, numpy, scipy, matplotlib, shapely

L'idée : la ville est accrochée au flanc est d'un mont. Les rues (les « bancs ») suivent les courbes de niveau, comme
les banquettes d'une carrière ; des ruelles droites les relient dans la pente ; la Coulée descend de la mine à la place,
rails au milieu. Rien n'est creusé. La pose (tools/carte/cruxmont_ville.py) ajuste ensuite chaque bâtiment et dessine.
"""
import json
import math
import pathlib
import random
import re
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from scipy import ndimage as ndi
from shapely.geometry import LineString, Point, Polygon

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import croquevase_ville as cq
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/cruxmont"
X0, X1, Z0, Z1 = 15950, 17450, -5600, -4100
CARREFOUR = (16676.0, -4876.0)  # les trois routes figées s'y rejoignent
PLACE = [(16648, -4868), (16668, -4890), (16712, -4888), (16752, -4866), (16756, -4826), (16736, -4794),
         (16696, -4782), (16660, -4792), (16640, -4822)]
MINE = (16300.0, -4800.0)
D = "braise_cruxmont"
# Les maisons d'Atelier pour Cruxmont et leur poids dans la ville. La sixième, en encorbellement, n'y est pas : sa porte
# est à 28 studs et ne se rejoint pas à pied au calcul.
MAISONS = {"cruxmont_maison_double": 1.0, "cruxmont_maison_wagons": 1.1,
           "cruxmont_maison_echelles": 1.3, "cruxmont_maison_chevalement": 0.8, "cruxmont_maison_encastree": 0.9}
BANCS = {368: "Banc des Fougères", 376: "Banc des Mousses", 383: "Banc des Lavoirs", 392: "Banc des Lampes", 413: "Banc des Porions",
         422: "Banc des Carillons", 431: "Banc du Fer-Chantant", 440: "Banc des Géodes"}
RUELLES = [-5340, -5180, -5040, -4690, -4540, -4390, -4260]
RUE_CENTRE, RAYON_X, RAYON_Z = (16680.0, -4810.0), 540.0, 680.0


def routes_figees():
    t = (R / "src/shared/data/carte/Routes.lua").read_text(encoding="utf-8")
    out = {}
    for n, p in re.findall(r'id = "(route_de_l_est|route_du_fer)",\s*type = "\w+",\s*points = "([^"]+)"', t):
        pts = [tuple(map(float, q.split(",")[:2])) for q in p.split(";")]
        pts = [q for q in pts if abs(q[0] - CARREFOUR[0]) < 700 and abs(q[1] - CARREFOUR[1]) < 700]
        out.setdefault(n, []).append(pts)
    return {n: max(v, key=len) for n, v in out.items()}


def lire_chapitre():
    t = (R / "src/server/histoire/Chapitre7.lua").read_text(encoding="utf-8")
    m = re.search(r'"cruxmont_habitant",\s*"\w+",\s*"[^"]*",\s*"[^"]*",\s*(-?\d+),\s*(-?\d+)', t)
    return (float(m.group(1)), float(m.group(2)))


def dans_ville(x, z, k=1.0):
    return ((x - RUE_CENTRE[0]) / (RAYON_X * k)) ** 2 + ((z - RUE_CENTRE[1]) / (RAYON_Z * k)) ** 2 <= 1


def simplifier(pts, tol=2.0):
    return [[round(x, 1), round(z, 1)] for x, z in LineString(pts).simplify(tol).coords]


def bancs(sol):
    """Courbes de niveau du terrain adouci, coupées à l'enceinte de la ville."""
    doux = ndi.gaussian_filter(sol[::4, ::4], 7)
    x, z = np.arange(X0, X1 + 1, 4.0), np.arange(Z0, Z1 + 1, 4.0)
    cs = plt.contour(x, z, doux, levels=sorted(BANCS))
    rues = {}
    for niveau, segments in zip(cs.levels, cs.allsegs):
        bouts = []
        for s in segments:
            cur = []
            for a, b in s:
                if dans_ville(a, b):
                    cur.append((float(a), float(b)))
                else:
                    if len(cur) > 1:
                        bouts.append(cur)
                    cur = []
            if len(cur) > 1:
                bouts.append(cur)
        bouts = sorted((b for b in bouts if LineString(b).length > 150), key=lambda b: -LineString(b).length)[:2]
        print(niveau, [round(LineString(b).length) for b in bouts], flush=True)
        for k, b in enumerate(bouts):
            rues[BANCS[int(niveau)] + ("" if k == 0 else " (bas)")] = simplifier(b)
    plt.close()
    return rues


def rues_du_plan(sol):
    rues = {}
    for nom, pts in routes_figees().items():
        titre, w = ("Route de l'Est", 20) if nom == "route_de_l_est" else ("Route du Fer", 12)
        rues[titre] = {"largeur": w, "axe": simplifier(pts), "genre": "secondaire", "exterieure": True}
    axes = bancs(sol)
    for nom, axe in axes.items():
        rues[nom] = {"largeur": 12, "axe": axe, "genre": "secondaire"}
    # La Coulée : droit dans la pente, de la gueule de la mine à la place.
    rues["La Coulée"] = {"largeur": 16, "axe": [[16345, -4800], [16480, -4806], [16580, -4822], [16660, -4828]],
                         "genre": "secondaire"}
    # Ruelles de traverse : d'un banc à l'autre, un peu de biais pour ne pas faire une grille.
    reseau = [LineString(r["axe"]) for r in rues.values()]
    noms = ["Ruelle du Grisou", "Ruelle des Pics", "Ruelle du Soufflet", "Ruelle de la Géode", "Ruelle des Mules",
            "Ruelle du Dernier Coup", "Ruelle de la Lampe morte"]
    for k, (nom, z) in enumerate(zip(noms, RUELLES)):
        pente = 0.10 if k % 2 else -0.08
        ligne = LineString([(x, z + pente * (x - 16680) + 14 * math.sin(x / 90 + k)) for x in range(16150, 17240, 30)])
        xs = []
        for autre in reseau:
            i = ligne.intersection(autre)
            xs += [ligne.project(q) for q in getattr(i, "geoms", [i]) if not q.is_empty and q.geom_type == "Point"]
        if len(xs) >= 2:
            from shapely.ops import substring
            rues[nom] = {"largeur": 8, "axe": simplifier(substring(ligne, min(xs), max(xs)).coords), "genre": "ruelle"}
    # Accès de la place aux bancs voisins.
    rues["Montée de l'Auberge"] = {"largeur": 10, "axe": [[16748, -4820], [16820, -4812], [16900, -4790], [16990, -4770]],
                                   "genre": "secondaire"}
    rues["Montée de la Halle"] = {"largeur": 10, "axe": [[16700, -4784], [16700, -4700], [16740, -4620], [16800, -4560]],
                                  "genre": "secondaire"}
    return rues


def emprise(nom):
    return cq.fiche(nom)["emprise"]


def rect(nom, x, z, lacet, marge=0.0):
    a, b, c, d = emprise(nom)
    r = bm.rect_local(x, z, lacet, a - marge, b + marge, c - marge, d + marge)
    return Polygon(r.coins())


def lacet_vers(x, z, cible):
    return round(math.degrees(math.atan2(cible[0] - x, cible[1] - z)))


def main():
    cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
    cq.domaine_de = lambda nom: D
    sol, eau = cq.relever()
    h = lambda x, z: round(float(sol[cq.ij(x, z)]), 1)
    rues = rues_du_plan(sol)
    coeur = [LineString(r["axe"]).buffer(r["largeur"] / 2 - 0.5) for r in rues.values()]
    place = Polygon(PLACE)
    oda = lire_chapitre()
    gardes = [Point(oda).buffer(8), Point(16724, -4838).buffer(14), Point(16680, -4826).buffer(12),
              Point(16700, -4878).buffer(10), Point(16714, -4838).buffer(10)]
    lots, formes = [], []

    def libre(p, marge=2.0, sur_place=False):
        return (not any(p.intersects(c) for c in coeur) and not any(p.distance(f) < marge for f in formes)
                and not any(p.intersects(g) for g in gardes) and (sur_place or not p.intersects(place)))

    def unique(nom, x, z, cible, titre, raison, service=None, rayon=140, quartier=None):
        o = sorted(((dx, dz) for dx in range(-rayon, rayon + 1, 6) for dz in range(-rayon, rayon + 1, 6)),
                   key=lambda q: q[0] ** 2 + q[1] ** 2)
        for dx, dz in o:
            px, pz = x + dx, z + dz
            lacet = cible if isinstance(cible, int) else lacet_vers(px, pz, cible)
            p = rect(nom, px, pz, lacet)
            # devant la porte : 12 studs sans rue ni voisin, sauf la rue elle-même
            if libre(p, 10):
                lot = {"nom": nom, "x": px, "z": pz, "lacet": lacet, "sol": h(px, pz), "unique": True, "titre": titre,
                       "raison": raison, "quartier": quartier}
                if service:
                    lot["service"] = service
                lots.append(lot)
                formes.append(p)
                return
        raise SystemExit(f"pas de place pour {nom} près de ({x}, {z})")

    unique("cruxmont_bouche_mine", *MINE, 90, "La mine du Fer-Chantant", "en haut de la Coulée, dos à la montagne ; la "
           "Galerie murée est à sa droite", "porte_fermee", 90, "La Fosse")
    unique("cruxmont_fonderie_oda", 16540, -4905, 0, "Fonderie d'Oda", "au pied des rails : le minerai descend tout "
           "seul ; le haut fourneau se voit des trois routes", "maitre", 150, "La Coulée")
    unique("brasillon_halle_enclumes", 16690, -4725, (16690, -4810), "Halle aux Lingots", "au sud de la place : on y "
           "pèse et on y vend ; le coffre est à côté", "halle", 120, "La Place")
    unique("brasillon_maison_tablee", 16810, -4775, (16730, -4810), "La Tablée du Porion", "à l'entrée de la place, "
           "tables dehors", "auberge", 120, "La Place")
    unique("brasillon_bains", 16830, -4660, (16730, -4660), "Les Bains chauffés à la coulée", "l'eau chaude du "
           "fourneau soigne les dos et les brûlures", "hospice", 150, "Les Bas")
    unique("brasillon_maison_haute", 16640, -4945, (16690, -4890), "Tour du Guet", "au carrefour des trois routes",
           "garde", 100, "La Place")
    unique("cruxmont_maison_wagons", 16760, -4945, (16720, -4870), "Les Wagons de Horn", "les mules attendent au bord "
           "de la Route du Fer", "ecurie", 120, "La Place")
    unique("cruxmont_maison_chevalement", 16420, -4720, (16420, -4800), "Maison du Chef de fosse", "sur les rails, "
           "entre la mine et la fonderie", None, 110, "La Fosse")
    # Repères posés tels quels : ascenseur, falaises au dos de la mine, rochers.
    objets = []

    def objet(nom, domaine, x, z, lacet, rayon=60):
        cq.domaine_de = lambda n, d=domaine: d
        o = sorted(((dx, dz) for dx in range(-rayon, rayon + 1, 5) for dz in range(-rayon, rayon + 1, 5)),
                   key=lambda q: q[0] ** 2 + q[1] ** 2)
        for dx, dz in o:
            p = rect(nom, x + dx, z + dz, lacet)
            if libre(p, 1.0):
                objets.append({"nom": nom, "domaine": domaine, "x": x + dx, "z": z + dz, "lacet": lacet})
                formes.append(p)
                break
        cq.domaine_de = lambda n: D

    objet("cruxmont_ascenseur_tour", D, 16610, -4760, 90, 90)
    objet("falaise_granit", "rochers_regions", 16270, -4885, 90)
    objet("falaise_granit_b", "rochers_regions", 16268, -4718, 90)
    objet("falaise_granit_b", "rochers_regions", 16232, -4930, 70)
    objet("falaise_granit", "rochers_regions", 16230, -4672, 110)
    print("uniques posés", flush=True)

    # Maisons : le long des bancs puis des ruelles, des deux côtés, façade vers la rue.
    alea = random.Random(77)
    compte = {n: 0 for n in MAISONS}
    ordre = [n for n in rues if n.startswith("Banc")] + [n for n in rues if n.startswith(("Ruelle", "Montée"))] + ["La Coulée", "Route de l'Est", "Route du Fer"]
    ecart = (4, 12)  # de l'air entre les maisons : c'est ce qui tient le budget de triangles
    for nom_rue in ordre:
        ligne, demi = LineString(rues[nom_rue]["axe"]), rues[nom_rue]["largeur"] / 2
        for cote in (1, -1):
            d = alea.uniform(4, 30)
            while d < ligne.length - 20:
                choix = sorted(MAISONS, key=lambda n: (compte[n] + 1) / MAISONS[n] * alea.uniform(0.7, 1.4))
                pose = False
                for nom in choix[:4]:
                    a, b, c, front = emprise(nom)
                    w = b - a
                    if d + w > ligne.length + 12:
                        continue
                    p0, p1 = ligne.interpolate(d), ligne.interpolate(min(d + w, ligne.length))
                    tx, tz = p1.x - p0.x, p1.y - p0.y
                    n = math.hypot(tx, tz) or 1
                    nx, nz = -tz / n * cote, tx / n * cote
                    m = ligne.interpolate(min(d + w / 2, ligne.length))
                    for retrait in (9, 16, 24):
                        rec = demi + retrait + front
                        x, z = round(m.x + nx * rec, 1), round(m.y + nz * rec, 1)
                        lacet = round(math.degrees(math.atan2(-nx, -nz)) + alea.uniform(-4, 4))
                        cx, cz = bm.monde(0, 0, lacet, (a + b) / 2, 0)
                        x, z = round(x - cx, 1), round(z - cz, 1)
                        if not dans_ville(x, z, 1.08):
                            continue
                        f = rect(nom, x, z, lacet)
                        xs, zs = np.array(f.exterior.coords).T
                        if np.ptp(sol[cq.ij(xs, zs)]) > 14 or not libre(f, 4.0):
                            continue
                        # pas deux jumelles côte à côte
                        if any(o["nom"] == nom and math.dist((o["x"], o["z"]), (x, z)) < 100 for o in lots):
                            continue
                        quartier = "Les Hauts" if h(x, z) > 408 else "Les Bas" if h(x, z) < 396 else "La Place"
                        lots.append({"nom": nom, "x": x, "z": z, "lacet": lacet, "sol": h(x, z), "rue": nom_rue,
                                     "quartier": quartier})
                        formes.append(f)
                        compte[nom] += 1
                        d += w + alea.uniform(*ecart)
                        pose = True
                        break
                    if pose:
                        break
                if not pose:
                    d += 8
        print(f"  {nom_rue} : {len(lots)}", flush=True)

    # Lanternes en quinconce, arbres de montagne et blocs au pourtour.
    points = []
    cote = 1
    for nom, r in rues.items():
        ligne = LineString(r["axe"])
        d = 30.0
        while d < ligne.length:
            p, q = ligne.interpolate(max(d - 2, 0)), ligne.interpolate(min(d + 2, ligne.length))
            n = math.hypot(q.x - p.x, q.y - p.y) or 1
            k = (r["largeur"] / 2 + 2.5) * cote
            x, z = (p.x + q.x) / 2 - (q.y - p.y) / n * k, (p.y + q.y) / 2 + (q.x - p.x) / n * k
            if dans_ville(x, z, 1.1) and not any(f.distance(Point(x, z)) < 2 for f in formes):
                points.append({"genre": "lumiere", "nom": "lanterne_rue", "x": round(x, 1), "z": round(z, 1)})
            cote, d = -cote, d + 85
    arbres = {"pin_sylvestre_droit": [], "pin_sylvestre_tordu": [], "cedre_jeune": [], "conifere_mort": []}
    poids = [4, 3, 2, 1]
    pris = [Point(q["x"], q["z"]) for q in points]
    libres = [f.buffer(12) for f in formes] + [LineString(r["axe"]).buffer(r["largeur"] / 2 + 8) for r in rues.values()] + [place.buffer(14)]
    essais, total = 0, 0
    while total < 150 and essais < 9000:
        essais += 1
        x, z = alea.uniform(16080, 17300), alea.uniform(-5520, -4100)
        q = Point(x, z)
        if not dans_ville(x, z, 1.22) or any(o.contains(q) for o in libres) or any(q.distance(o) < 26 for o in pris):
            continue
        nom = alea.choices(list(arbres), poids)[0]
        arbres[nom].append([round(x, 1), round(z, 1), alea.randrange(0, 360, 5), round(alea.uniform(0.85, 1.25), 2)])
        pris.append(q)
        total += 1
    npcs = [("Fondeuse Oda", oda, "forge et métaux, la Coulée", "toujours"),
            ("Chef de fosse Barrak", (16420.0, -4776.0), "tient la fosse", "jour"),
            ("Intendante Moire", (16714.0, -4796.0), "marché", "jour"),
            ("Muletier Horn", (16736.0, -4902.0), "voyages", "aube et soir"),
            ("tavernier de la Tablée", (16762.0, -4800.0), "auberge, contrats", "toujours"),
            ("baigneuse", (16790.0, -4660.0), "soins", "toujours"),
            ("guetteur", (16668.0, -4905.0), "surveille les trois routes", "jour et nuit"),
            ("accordeur de carillons", (16560.0, -4822.0), "il écoute la montagne avant de parler", "soir et nuit")]
    points += [{"genre": "pnj", "nom": n, "x": p[0], "z": p[1], "role": r, "quand": q} for n, p, r, q in npcs]
    points += [{"genre": "histoire", "nom": "c7_01 La galerie murée (proposé)", "x": 16336.0, "z": -4835.0,
                "role": "elle sonne sous les pioches"},
               {"genre": "arrivee", "nom": "arrivée du muletier", "x": 16690.0, "z": -4930.0}]

    cx, cz = 16700, -4850
    for k, lot in enumerate(lots, 1):
        lot.update(n=k, rx=round(lot["x"] - cx, 1), rz=round(lot["z"] - cz, 1))
        if lot.get("quartier") is None:
            del lot["quartier"]
    for r in rues.values():
        r["axe_rel"] = [[round(x - cx, 1), round(z - cz, 1)] for x, z in r["axe"]]
        r["profil"] = [h(x, z) for x, z in r["axe"]]
    services = {}
    for lot in lots:
        if lot.get("service"):
            services[lot["service"]] = [lot["n"]]
    services["coffre"] = services["halle"]
    services["forge"] = services["maitre"]
    textes = {
        "pourquoi": "Le Col Noir est creux comme un vieux tronc. On a ouvert la mine là où trois chemins passaient déjà, "
                    "puis chaque équipe a bâti sa maison sur la banquette au-dessus de la précédente.",
        "arrivee": "Des trois routes, on voit d'abord la fumée du haut fourneau, puis les lampes étagées sur le mont. On "
                   "arrive au carrefour : la place, le coffre, et la Coulée qui monte droit vers la gueule de la mine.",
        "place": "La Place de la Coulée, petite et pleine : on y pose les lingots le soir de la fête, chaque barre donne "
                 "sa note.",
        "porte_fermee": "La Galerie murée, à droite de l'entrée de la mine. Depuis la Rupture, elle sonne sous les pioches.",
    }
    plan = {
        "etat": "PROPOSITION, rien n'est posé",
        "repere": "Roblox, studs ; lacet en degrés, façade vers +z à 0, vers +x à 90",
        "centre": {"x": cx, "z": cz, "altitude": h(cx, cz), "note": "relief figé, docs/refonte/RELIEF_VILLES.md"},
        "ville": "cruxmont", "nom": "Cruxmont", "sous_titre": "La ville en gradins sous la montagne qui chante",
        "place": PLACE, "nom_place": "Place de la Coulée", "places": {},
        "arrivee": {"x": 16690, "z": -4930, "par": "Route de l'Est (nord), Route du Fer et Route des Racines (est)"},
        "fourchette_maisons": [180, 260], "rues": rues, "lots": lots, "services": services, "arbres": arbres,
        "zones": [], "points": points, "relief": [], "objets": objets,
        "reperes_locaux": [{"nom": "Haut fourneau", "x": next(l["x"] for l in lots if l["nom"] == "cruxmont_fonderie_oda"),
                            "z": next(l["z"] for l in lots if l["nom"] == "cruxmont_fonderie_oda"), "hauteur": 79}],
        "modeles_a_faire": {}, "textes": textes,
        "couleurs": {"pierre": "#66707A", "accent": "#B0603A"},
        "cadre": [16100, -5500, 17250, -4130],
        "ouvrages": [{"nom": "Rails de la Coulée", "genre": "voie de mine", "largeur": 4,
                      "axe": [[16352, -4800], [16480, -4806], [16580, -4822], [16632, -4826]]}],
    }
    DOSSIER.mkdir(parents=True, exist_ok=True)
    lignes = ["{"]
    for i, (k, v) in enumerate(plan.items()):
        fin = "," if i < len(plan) - 1 else ""
        court = lambda q: json.dumps(q, ensure_ascii=False)
        if k in ("lots", "points", "objets") and v:
            lignes.append(f' "{k}": [\n' + ",\n".join("  " + court(q) for q in v) + f"\n ]{fin}")
        elif k == "rues":
            lignes.append(f' "{k}": {{\n' + ",\n".join(f"  {court(a)}: {court(b)}" for a, b in v.items()) + f"\n }}{fin}")
        else:
            lignes.append(f' "{k}": {court(v)}{fin}')
    imp.ecrire(DOSSIER / "plan.json", "\n".join(lignes) + "\n}\n")
    longueur = sum(LineString(r["axe"]).length for r in rues.values())
    md = f"""# Cruxmont

*{plan['sous_titre']}* Plan : `art/preview/carte/cruxmont_plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
{textes['pourquoi']}

## L'arrivée
{textes['arrivee']}

## Forme
- **La Coulée** monte droit de la place à la mine, rails au milieu.
- **Les Bancs** suivent les courbes de niveau, quatre au-dessus de la place et quatre au-dessous.
- **Les ruelles** coupent la pente d'un banc à l'autre.
- Couleurs : gris bleu `#66707A`, accent rouille `#B0603A`.

## La porte fermée
{textes['porte_fermee']}

## Services
| Service | Lot | Position |
|---|---|---|
""" + "".join(f"| {s} | {v[0]} {lots[v[0] - 1]['titre']} | {lots[v[0] - 1]['x']:.0f}, {lots[v[0] - 1]['z']:.0f} |\n"
              for s, v in services.items()) + f"""
## Contrôle
- {len(lots)} bâtiments (moins que les 250 à 400 d'une ville : voir la note de pose), {len(rues)} rues, {longueur:.0f} studs.
- Refaire : `python3 tools/carte/cruxmont_plan.py` puis `python3 tools/carte/cruxmont_ville.py`.
"""
    imp.ecrire(DOSSIER / "plan.md", md)
    print(len(lots), "bâtiments", compte, "; rues", list(rues), "; arbres", total)


if __name__ == "__main__":
    main()
