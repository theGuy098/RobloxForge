"""Contrôle d'un plan de ville : lit seulement plan.json, le catalogue des modèles et le relevé du relief.

    python tools/plans_villes/controle.py docs/plans_villes/<ville>/plan.json [...]
    python tools/plans_villes/controle.py --releve val_daube <un autre plan au même format>

ERREUR : à corriger avant de poser. AVIS : à savoir (escalier, soubassement haut). Sortie 1 s'il reste une erreur.
Les vues sont calculées en ligne droite, sur le relief et les bâtiments du plan ; les arbres et la brume n'y sont pas.
"""
import argparse
import collections
import json
import math
import pathlib

import numpy as np
import shapely
from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import nearest_points, unary_union

import modeles
from relief import Relief, appliquer

RACINE = pathlib.Path(__file__).resolve().parents[2]
SERVICES = ("auberge", "forge", "halle", "coffre", "ecurie", "hospice", "garde", "maitre", "porte_fermee")
LARGEURS = {"principale": (18, 24), "secondaire": (10, 14), "ruelle": (6, 10), "sentier": (4, 6), "escalier": (5, 24),
            "passerelle": (4, 12), "rampe": (8, 16), "quai": (10, 40), "pont": (6, 26)}
# Sommet au-dessus du sol : mêmes valeurs que simulations/carte/lieux.py.
REPERES = [("Tour de la Guilde", -3800, -5400, 1764), ("Bibliothèque (dôme)", 700, -2600, 530), ("Cathédrale (flèche)", 9500, -16500, 1230),
           ("Mont Ardent", 11000, 5250, 900), ("Pic Sans-Nom", 1000, -22750, 450), ("Phare des Brisants", -27000, 3500, 240),
           ("Cime des Hérons", -3000, -12000, 420), ("Kourgane", -14500, 2000, 160), ("Sphinge", 3000, 22500, 260),
           ("Temple-Colosse", 22500, -6000, 420), ("Enclume Fendue", -20500, -20000, 700), ("Colosse tombé", -100, 7450, 220),
           ("Souche Noyée", 17250, 16600, 380)]
MONTAGNES = ("Mont Ardent", "Pic Sans-Nom")  # larges : le bord du cratère compte autant que son centre
_continent = None


def continent():
    global _continent
    if _continent is None:
        _continent = Relief("continent")
    return _continent


class Plan:
    def __init__(self, d, releve, travaux=True):
        self.d = d
        self.R = Relief(releve)
        self.creux = [Polygon(t["forme"], t.get("trous")).buffer(0) for t in d.get("relief", []) if t["genre"] == "eau_a_creuser"]
        for t in d.get("relief", []):
            appliquer(self.R, t)
        self.M = dict(modeles.catalogue())
        for n, f in d.get("modeles_a_faire", {}).items():
            self.M[n] = modeles.proposer(n, f["largeur"], f["profondeur"], f["hauteur"], f["role"], f["description"], f["priorite"],
                                         porte=tuple(f["porte"]) if f.get("porte") else None, ronde=f.get("ronde", False))
        self.M.setdefault("reserve", modeles.proposer("reserve", 46, 40, 30, "réserve", ""))
        self.lots = d["lots"]
        self.formes = [Polygon(self.M[l["nom"]].coins(l["x"], l["z"], l["lacet"])) for l in self.lots]
        self.axes = {k: LineString(r["axe"]) for k, r in d["rues"].items()}
        self.bandes = {k: a.buffer(d["rues"][k]["largeur"] / 2) for k, a in self.axes.items()}
        self.places = [Polygon(d["place"]).buffer(0)] + [Polygon(p).buffer(0) for p in d.get("places", {}).values()]
        air = {k for k, r in d["rues"].items() if r.get("genre") == "passerelle" and r.get("niveau", 0) > 0}  # au-dessus du sol
        self.voirie = unary_union([*[b for k, b in self.bandes.items() if k not in air], *self.places])
        self.air = air
        self.etages = any("etage" in l for l in self.lots)
        if self.etages:  # 0 : au sol, 1 : dans les arbres, 2 : rampe entre les deux
            bas = set(d.get("places_au_sol", []))
            pl = dict(zip([None, *d.get("places", {})], self.places))
            self.voiries = {e: unary_union([*[b for k, b in self.bandes.items() if d["rues"][k].get("etage", 0) in (e, 2)], *[q for k, q in pl.items() if (k in bas) == (e == 0)]]) for e in (0, 1)}
        self.niveau = [l.get("niveau", 0) for l in self.lots]

    def nom(self, i):
        l = self.lots[i]
        return f"{l.get('n', i + 1)} {l['nom']} ({l['x']:.0f}, {l['z']:.0f})"

    def denivele(self, i):
        m, l = self.M[self.lots[i]["nom"]], self.lots[i]
        a, b = np.meshgrid(np.linspace(m.x0, m.x1, max(3, int(m.largeur / 6))), np.linspace(m.z0, m.z1, max(3, int(m.profondeur / 6))))
        t = math.radians(l["lacet"])
        v = self.R.h(l["x"] + a * math.cos(t) + b * math.sin(t), l["z"] - a * math.sin(t) + b * math.cos(t))
        return float(v.max() - v.min())


def chevauchements(p):
    """[(i, j, aire, profondeur)] pour les paires de bâtiments qui s'interpénètrent de plus de 0,5 stud."""
    arbre, r = STRtree(p.formes), []
    for i, f in enumerate(p.formes):
        for j in arbre.query(f):
            if j > i and abs(p.niveau[i] - p.niveau[j]) < 25 and not (p.etages and {p.lots[i].get("etage"), p.lots[int(j)].get("etage")} == {0, 1}):
                k = f.intersection(p.formes[j])
                if k.area > 1 and not k.buffer(-.25).is_empty:
                    q = k.minimum_rotated_rectangle
                    c = list(q.exterior.coords)
                    r.append((i, int(j), k.area, min(math.dist(c[0], c[1]), math.dist(c[1], c[2]))))
    return r


def vues(p, points=None, limite=1.0):
    """Repères vus de la place : part des points de la place d'où la pointe se voit (sol + bâtiments du plan)."""
    place, d_ = p.places[0], p.d
    if points is None:
        x0, z0, x1, z1 = place.bounds
        points = [q for q in ((x, z) for x in np.linspace(x0, x1, 7) for z in np.linspace(z0, z1, 7)) if place.contains(Point(q))]
    arbre, R, C = STRtree(p.formes), p.R, continent()
    cibles = [(n, x, z, C.h(x, z) + h, "monde") for n, x, z, h in REPERES if n not in p.d.get("reperes_absents", [])]
    for r in p.d.get("reperes_locaux", []):
        cibles.append((r["nom"], r["x"], r["z"], R.h(r["x"], r["z"]) + r["hauteur"], "local"))
    sorties = []
    for nom, cx, cz, haut, genre in cibles:
        vu, d = 0, math.hypot(cx - place.centroid.x, cz - place.centroid.y)
        for x, z in points:
            oeil = d_.get("plancher_place", float(R.h(x, z))) + 5
            L = math.hypot(cx - x, cz - z)
            t = np.linspace(0, 1, max(12, int(L / 60)))[1:-1]
            X, Z = x + (cx - x) * t, z + (cz - z) * t
            dedans = (X > R.x0) & (X < R.x1) & (Z > R.z0) & (Z < R.z1)
            sol = np.where(dedans, R.h(X, Z), C.h(X, Z))
            ligne = oeil + (haut - oeil) * t
            garde = L * (1 - t) > (2200 if nom in MONTAGNES else 900 if genre == "monde" and L > 2500 else 30)
            if (sol[garde] > ligne[garde]).any():
                continue
            rayon, bouche = LineString([(x, z), (cx, cz)]), False
            for k in arbre.query(rayon):
                l, m = p.lots[k], p.M[p.lots[k]["nom"]]
                if p.formes[k].contains(Point(cx, cz)) or p.formes[k].contains(Point(x, z)) or not p.formes[k].intersects(rayon):
                    continue
                q = p.formes[k].distance(Point(x, z)) / L
                if l["sol"] + m.h * .82 > oeil + (haut - oeil) * q:
                    bouche = True
                    break
            vu += not bouche
        sorties.append({"repere": nom, "genre": genre, "distance": int(round(d, -1)), "part": round(vu / max(1, len(points)), 2)})
    return sorted([s for s in sorties if s["part"] >= .2], key=lambda s: s["distance"])


def grille(p):
    """Part de la longueur des rues rangée sur deux directions perpendiculaires (30 % est normal, 60 % est une grille)."""
    h = np.zeros(90)
    for a in p.axes.values():
        c = np.array(a.simplify(6).coords)
        for u, v in zip(c, c[1:]):
            h[int(math.degrees(math.atan2(v[1] - u[1], v[0] - u[0]))) % 90] += math.dist(u, v)
    return max(sum(np.roll(h, -k)[:13]) for k in range(90)) / h.sum()


def controler(p, services=SERVICES, portee=32):
    E, A, stats = [], [], {}
    d = p.d
    batis = [i for i, l in enumerate(p.lots) if not l.get("decor")]
    # 1. Chevauchements
    for i, j, aire, prof in chevauchements(p):
        if not (p.lots[i].get("accole") == p.lots[j].get("n") or p.lots[j].get("accole") == p.lots[i].get("n")):
            E.append(("chevauchement", f"{p.nom(i)} et {p.nom(j)} : {aire:.0f} studs² sur {prof:.1f} de profondeur"))
    # 2. Rue, place, eau, pente
    haut = 0
    for i, l in enumerate(p.lots):
        if not l.get("sur_rue") and l.get("niveau", 0) == 0:
            k = p.formes[i].buffer(-.5).intersection(p.voiries[l["etage"]] if l.get("etage") in (0, 1) else p.voirie)
            if k.area > 1:
                qui = [n for n, b in p.bandes.items() if b.intersection(p.formes[i]).area > 1] or ["la place"]
                E.append(("sur la rue", f"{p.nom(i)} couvre {k.area:.0f} studs² de {', '.join(qui)}"))
            for n in p.air:
                if not p.M[l["nom"]].raccords and p.bandes[n].intersection(p.formes[i]).area > 1:
                    E.append(("sous une passerelle", f"{p.nom(i)} sous {n}"))
        c = np.array(p.formes[i].exterior.coords)
        if not l.get("eau") and (p.R.mouille(c[:, 0], c[:, 1]).any() or any(e.intersects(p.formes[i]) for e in p.creux)):
            E.append(("dans l'eau", p.nom(i)))
        if not l.get("sur_pilotis"):
            v = p.denivele(i)
            haut = max(haut, v)
            if v > 8.2:
                E.append(("pente", f"{p.nom(i)} : {v:.1f} studs de dénivelé sous la maison"))
    # 3. Portes
    bandes = unary_union([p.voirie])
    arbre = STRtree(p.formes)
    longs = []
    for i in batis:
        l = p.lots[i]
        m = p.M[l["nom"]]
        q = Point(m.monde(l["x"], l["z"], l["lacet"], m.porte))
        if p.etages:
            bandes = p.voiries.get(l.get("etage"), p.voirie)
        n = nearest_points(bandes, q)[0]
        # On sort droit devant la porte, puis on rejoint la rue la plus proche.
        s = Point(m.monde(l["x"], l["z"], l["lacet"], (m.porte[0], m.z1 + 3)))
        chemins = [LineString([q, n]), LineString([q, s, nearest_points(bandes, s)[0]])]
        L = min(c.length for c in chemins)
        longs.append(L)
        if L > portee + (12 if l.get("unique") else 0) and not l.get("isole"):
            E.append(("porte sans rue", f"{p.nom(i)} : rue la plus proche à {L:.0f} studs"))
            continue
        ferme = []
        for c in chemins:
            genant = [k for k in arbre.query(c) if k != i and p.lots[k].get("etage") == l.get("etage") and p.niveau[k] == p.niveau[i] and p.formes[k].buffer(-.6).intersects(c)]
            ferme.append(genant)
        if all(ferme) and not l.get("isole"):
            E.append(("porte bouchée", f"{p.nom(i)} par {p.nom(ferme[0][0])}"))
    # 4. Répétitions
    maisons = [i for i in batis if not p.lots[i].get("unique") and p.lots[i]["nom"] != "reserve"]
    for i in maisons:
        v = [k for k in arbre.query(p.formes[i].buffer(30)) if k != i and not p.lots[k].get("decor")]
        for k in v:
            if k > i and p.lots[k]["nom"] == p.lots[i]["nom"]:
                E.append(("même modèle voisin", f"{p.nom(i)} et {p.nom(int(k))}, à {p.formes[i].distance(p.formes[k]):.0f} studs"))
    # 5. Nombre et services
    bas, max_ = d.get("fourchette_maisons", (0, 9999))
    if not bas <= len(batis) <= max_:
        E.append(("nombre", f"{len(batis)} bâtiments, attendu de {bas} à {max_}"))
    for s in d.get("services_attendus", services):
        if not d.get("services", {}).get(s):
            E.append(("service absent", s))
    # 6. Rues
    morceaux = getattr(p.voirie.buffer(1.0), "geoms", [p.voirie])
    if len(morceaux) > 1:
        petits = sorted(morceaux, key=lambda g: g.area)[:-1]
        for g in petits:
            c = g.representative_point()
            E.append(("rue isolée", f"morceau de {g.area:.0f} studs² autour de ({c.x:.0f}, {c.y:.0f})"))
    if p.etages:
        for e, v in p.voiries.items():
            for g in sorted(getattr(v.buffer(1.0), "geoms", [v]), key=lambda g: g.area)[:-1]:
                c = g.representative_point()
                E.append(("rue isolée", f"étage {e}, morceau de {g.area:.0f} studs² autour de ({c.x:.0f}, {c.y:.0f})"))
        for i in batis:  # rien de haut sous un plancher
            l = p.lots[i]
            if l.get("etage") == 0:
                for k in arbre.query(p.formes[i]):
                    if p.lots[k].get("etage") == 1 and p.formes[k].intersects(p.formes[i]) and p.lots[k]["sol"] - l["sol"] < p.M[l["nom"]].h + 4:
                        E.append(("sous un plancher", f"{p.nom(i)} sous {p.nom(int(k))}"))
    # On ne passe pas debout sous une passerelle basse.
    for k, a in p.axes.items():
        if d["rues"][k].get("genre") == "passerelle" and 0 < d["rues"][k].get("niveau", 0) < 10:
            for q, b in p.bandes.items():
                if d["rues"][q].get("genre") not in ("passerelle", "pont") and b.intersection(p.bandes[k]).area > 6:
                    c = b.intersection(p.bandes[k]).centroid
                    E.append(("passerelle trop basse", f"{k} à {d['rues'][k]['niveau']} studs au-dessus de {q} vers ({c.x:.0f}, {c.y:.0f})"))
    raides, hautes = [], [k for k in p.axes if d["rues"][k].get("etage") == 1]
    for k in hautes:  # marcher sans sauter : jamais plus de 30 % dans les arbres
        r = d["rues"][k]
        x = [p.axes[k].project(Point(q)) for q in r["axe"]]
        v = max((abs(b - a) / max(t - s, .5) for a, b, s, t in zip(r["profil"], r["profil"][1:], x, x[1:]) if t - s > 4), default=0)
        if v > .3:
            E.append(("passerelle trop raide", f"{k} : {100 * v:.0f} %"))
    for k, a in p.axes.items():
        r = d["rues"][k]
        genre = r.get("genre")
        if genre in LARGEURS and not LARGEURS[genre][0] <= r["largeur"] <= LARGEURS[genre][1] and not r.get("exterieure"):
            E.append(("largeur de rue", f"{k} ({genre}) : {r['largeur']}"))
        s = np.arange(0, a.length, 10)
        c = shapely.get_coordinates(shapely.line_interpolate_point(a, s))
        if len(c) > 2:
            if genre not in ("passerelle", "pont", "quai") and not r.get("pont"):
                mouille = p.R.mouille(c[:, 0], c[:, 1])
                if mouille.mean() > 0 and mouille.sum() * 10 > 260 and not r.get("exterieure"):
                    E.append(("rue dans l'eau", f"{k} : {mouille.sum() * 10} studs"))
            h = np.array(r["profil"]) if r.get("profil") else p.R.h(c[:, 0], c[:, 1])
            if r.get("profil"):
                h = np.interp(s, [a.project(Point(q)) for q in r["axe"]], h)
            pente = np.abs(h[2:] - h[:-2]) / 20
            if genre not in ("passerelle",) or r.get("etage"):
                raides.append((float(pente.max()), k, genre, float((pente > .35).mean() * a.length)))
    for v, k, genre, L in sorted(raides, reverse=True):
        if v > 1.0:
            E.append(("rue trop raide", f"{k} : pente {100 * v:.0f} %"))
        elif v > .35 and genre != "escalier":
            A.append(("marches à prévoir", f"{k} : jusqu'à {100 * v:.0f} %, sur {L:.0f} studs environ"))
    g = grille(p)
    if g > .6:
        E.append(("grille", f"{100 * g:.0f} % des rues sur deux directions perpendiculaires"))
    # 7. Points
    for q in d.get("points", []):
        k = [i for i in arbre.query(Point(q["x"], q["z"])) if p.formes[i].buffer(-.5).contains(Point(q["x"], q["z"]))]
        if k and not q.get("dedans") and q["genre"] in ("lumiere", "arrivee", "fontaine") and not all(p.lots[i].get("decor") for i in k):
            E.append(("point dans un mur", f"{q.get('nom', q['genre'])} ({q['x']}, {q['z']}) dans {p.nom(k[0])}"))
    # 8. Vues
    v = vues(p)
    if len(v) < 2:
        E.append(("vues", "moins de deux repères depuis la place : " + (", ".join(q["repere"] for q in v) or "aucun")))
    noms = collections.Counter(p.lots[i]["nom"] for i in batis)
    stats = {"batiments": len(batis), "modeles": len(noms), "maisons": len(maisons), "plus_repete": noms.most_common(1)[0] if noms else None,
             "denivele_max": round(haut, 1), "deniveles_plus_de_3": sum(p.denivele(i) > 3 for i in batis),
             "rues": len(p.axes), "longueur_rues": int(sum(a.length for a in p.axes.values())), "indice_grille": round(g, 2),
             "porte_rue_mediane": round(float(np.median(longs)), 1) if longs else 0, "porte_rue_max": round(max(longs), 1) if longs else 0, "vues": v}
    return E, A, stats


def main():
    q = argparse.ArgumentParser()
    q.add_argument("plans", nargs="+")
    q.add_argument("--releve")
    q.add_argument("--court", action="store_true")
    a = q.parse_args()
    mauvais = 0
    for f in a.plans:
        d = json.loads(pathlib.Path(f).read_text(encoding="utf-8"))
        E, A, s = controler(Plan(d, a.releve or d.get("releve") or d["ville"]))
        mauvais += len(E)
        print(f"\n== {d.get('nom', f)} : {len(E)} erreur(s), {len(A)} avis")
        print("  ", json.dumps(s, ensure_ascii=False))
        for genre, t in E:
            print(f"   ERREUR {genre} : {t}")
        if not a.court:
            for genre, t in A:
                print(f"   avis {genre} : {t}")
    return 1 if mauvais else 0


if __name__ == "__main__":
    raise SystemExit(main())
