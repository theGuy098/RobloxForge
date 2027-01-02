"""Auréval : ce qui manque à la capitale, sur le relief figé (rien n'est creusé). Préfixe aur_.

    python3 tools/carte/aureval_ville.py        environ 3 min ; demande lune, numpy, scipy, matplotlib

Reprend les 880 immeubles des cinq quartiers de Studio (art/export/envoi/aureval/plan_*.json), les rassoit sur le relief,
ajoute les sept quartiers non dessinés, l'enceinte (trois portes d'Atelier), la Halle des Échos, les chemins entre
quartiers, les repères et le coin des guildes au pied de la Tour. Écrit docs/plans_villes/aureval/ et l'image.
"""
import json
import math
import pathlib
import random
import re
import subprocess
import sys
import tempfile

import numpy as np
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/aureval"
IMAGE = R / "art/preview/carte/aureval_plan.png"
X0, X1, Z0, Z1 = -4600, 3000, -4600, 2600
PLAFOND = 500_000
EXISTANTS = ("portes", "grand_marche", "enclumes", "faubourg_sud", "faubourg_nord")
PONTS = ((-1523, 335, 60), (-2029, -919, 60))  # docs/refonte/RELIEF_VILLES.md
# La Grande Bibliothèque (docs/batiments/bibliotheque.md) : 2680 de côté avec le parvis, allée d'honneur au sud.
BIBLIO = (bm.Rect(700, -2600, 1, 0, 1340, 1340), bm.Rect(700, -970, 1, 0, 70, 300))
# Tour de la Guilde : au lac, à 5 km. EtageData.elevator et ServicesVilleData.tour.
ASCENSEUR, TOUR = (-3800.0, -5368.0), ((-3790.0, -5356.0), (-3812.0, -5356.0))

CATALOGUE = {b["id"]: b for b in json.loads((R / "art/export/premium/villes/ville.json").read_text("utf-8"))["batiments"]}


# ---------------------------------------------------------------------------------------- relief et routes
def relief(x0, x1, z0, z1):
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--", *map(str, (x0, x1, z0, z1, f))],
                       check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    h = np.array(r["hauteurs"], float).reshape(r["d"], r["w"]) / 10
    e = np.array(r["eaux"], float).reshape(r["d"], r["w"]) / 10
    return h, e > h


class Sol:
    def __init__(self, x0, x1, z0, z1):
        self.x0, self.z0 = x0, z0
        self.h, self.e = relief(x0, x1, z0, z1)

    def __call__(self, x, z):
        c = [(np.asarray(z, float) - self.z0) / 4 - 0.5, (np.asarray(x, float) - self.x0) / 4 - 0.5]
        v = ndi.map_coordinates(self.h, np.atleast_2d(c[0], c[1]) if np.ndim(x) == 0 else c, order=1, mode="nearest")
        return float(v.ravel()[0]) if np.ndim(x) == 0 else v

    def eau(self, x, z):
        j = np.clip(((np.asarray(z) - self.z0) // 4).astype(int), 0, self.h.shape[0] - 1)
        i = np.clip(((np.asarray(x) - self.x0) // 4).astype(int), 0, self.h.shape[1] - 1)
        return self.e[j, i]


def routes():
    t = (R / "src/shared/data/carte/Routes.lua").read_text("utf-8")
    return [(m[1], np.array([[float(v) for v in q.split(",")] for q in m[2].split(";")]))
            for m in re.finditer(r'id = "(\w+)"[^{}]*?points = "([^"]*)"', t, re.S)]


def densifier(pts, pas):
    pts = np.array(pts, float)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    s = np.arange(0, d[-1] + 0.01, pas)
    return np.c_[np.interp(s, d, pts[:, 0]), np.interp(s, d, pts[:, 1])]


# ---------------------------------------------------------------------------------------- occupation (cases de 2 studs)
class Grille:
    def __init__(self):
        self.g = np.zeros(((Z1 - Z0) // 2 + 1, (X1 - X0) // 2 + 1), np.uint8)

    def cases(self, r, marge=0.0):
        rayon = math.hypot(r.a, r.b) + marge + 2
        xs = np.arange(2 * math.floor((r.c[0] - rayon) / 2), r.c[0] + rayon + 2, 2)
        zs = np.arange(2 * math.floor((r.c[1] - rayon) / 2), r.c[1] + rayon + 2, 2)
        x, z = np.meshgrid(xs, zs)
        dx, dz = x - r.c[0], z - r.c[1]
        d = (np.abs(dx * r.u[0] + dz * r.u[1]) <= r.a + marge) & (np.abs(dx * r.v[0] + dz * r.v[1]) <= r.b + marge)
        d &= (x >= X0) & (x <= X1) & (z >= Z0) & (z <= Z1)
        return ((z[d] - Z0) // 2).astype(int), ((x[d] - X0) // 2).astype(int)

    def poser(self, r, bit, marge=0.0):
        self.g[self.cases(r, marge)] |= bit

    def libre(self, r, bits, marge=0.0):
        return not (self.g[self.cases(r, marge)] & bits).any()


BATI, RUE, GARDE, INTERDIT = 1, 2, 4, 8


def bandes(grille, axe, largeur, bit=RUE):
    for a, b in zip(axe, axe[1:]):
        u = np.subtract(b, a)
        L = np.linalg.norm(u)
        if L > 0.5:
            grille.poser(bm.Rect(*((np.add(a, b)) / 2), *(u / L), L / 2 + 0.5, largeur / 2), bit)


def emprise(modele):
    w, d = CATALOGUE[modele]["emprise"]
    return w, d


def rectangle(modele, x, z, yaw):
    w, d = emprise(modele)
    return bm.Rect(x, z, math.cos(yaw), -math.sin(yaw), w / 2, d / 2)


def devant(modele, x, z, yaw, recul=3.0):
    """Point devant la porte (façade -Z locale, VilleGeo)."""
    px, d = CATALOGUE[modele].get("porte", [0, 0, 0])[0], emprise(modele)[1]
    c, s = math.cos(yaw), math.sin(yaw)
    lz = -d / 2 - recul
    return x + px * c + lz * s, z - px * s + lz * c


def assise(sol, r, pas=4.0):
    p = r.semis(pas) if hasattr(r, "semis") else np.array(r.coins())
    p = np.asarray(p).reshape(-1, 2)
    h = sol(p[:, 0], p[:, 1])
    return float(h.max()), float(h.min()), bool(sol.eau(p[:, 0], p[:, 1]).any())


# ---------------------------------------------------------------------------------------- les sept quartiers neufs
def arc(cx, cz, rx, rz, a0, a1, n=14, bruit=0.0, alea=None):
    t = np.radians(np.linspace(a0, a1, n))
    k = [1 + (alea.uniform(-bruit, bruit) if alea else 0) for _ in t]
    return [(cx + rx * k[i] * math.cos(a), cz + rz * k[i] * math.sin(a)) for i, a in enumerate(t)]


def quartiers_neufs(sol, alea):
    q = []

    def ajouter(cle, nom, centre, place, rues, styles, publics=(), libre=None):
        q.append({"id": cle, "nom": nom, "centre": centre, "place": place, "rues": rues, "styles": styles,
                  "publics": list(publics), "libre": libre})

    # Savoirs : damier de copistes entre la route de la Sylve et le parvis de la Bibliothèque.
    r = [("Parvis des Copistes", 22, [(-700, -2900), (-700, -1360)]), ("Rue des Papetiers", 16, [(-840, -2760), (-840, -1360)]),
         ("Rue des Enlumineurs", 14, [(-980, -2520), (-980, -1420)])]
    r += [(n, 12, [(-1090, z), (-700, z)]) for n, z in (("Rue de l'Encre", -1480), ("Rue du Vélin", -1790),
                                                        ("Rue des Relieurs", -2100), ("Rue du Registre", -2420))]
    ajouter("savoirs", "Quartier des Savoirs", (-840, -1950), ("Cour des Lettres", -840, -1945, 34), r,
            ["quartier haut"], ["ville_087", "ville_150"])

    # Quais du Miroir : trois rues en croissant qui suivent la rive ouest.
    rive = []
    for z in range(-3860, -3139, 60):
        xs = np.arange(-3300, -2000, 4.0)
        e = sol.eau(xs, np.full(len(xs), z))
        rive.append((float(xs[np.argmax(e)]) if e.any() else -2700.0, float(z)))
    bx = ndi.uniform_filter1d([p[0] for p in rive], 5, mode="nearest")
    quai = [(x - 46, z) for x, (_, z) in zip(bx, rive)]
    r = [("Quai du Miroir", 20, quai), ("Rue des Mariniers", 14, [(x - 96, z) for x, z in quai]),
         ("Rue des Filets", 12, [(x - 188, z) for x, z in quai[1:-1]])]
    r += [(n, 10, [(quai[k][0] - 190, quai[k][1]), (quai[k][0], quai[k][1])]) for n, k in
          (("Venelle du Bac", 2), ("Venelle des Rames", 6), ("Venelle du Sel", 10))]
    ajouter("quais", "Quais du Miroir", (quai[6][0] - 60, quai[6][1]), ("Place du Bac", quai[6][0] - 48, quai[6][1], 30), r,
            ["quartier des marchands", "vieille ville"], ["ville_118"])

    # Tisserands : deux anneaux d'ateliers autour de la cour des teinturiers, quatre ruelles en rayons.
    cx, cz = -3000.0, 900.0
    r = [("Ronde des Teinturiers", 14, arc(cx, cz, 110, 95, 0, 360, 22)), ("Ronde des Tisseuses", 12, arc(cx, cz, 235, 200, 0, 360, 30))]
    r += [(n, 10, [(cx + 45 * math.cos(a), cz + 40 * math.sin(a)), (cx + 300 * math.cos(a), cz + 260 * math.sin(a))])
          for n, a in (("Rue du Fil", 0.25), ("Rue du Tan", 1.85), ("Rue de la Garance", 3.4), ("Rue du Métier", 4.95))]
    ajouter("tisserands", "Quartier des Tisserands", (cx, cz), ("Cour des Teinturiers", cx, cz, 42), r,
            ["quartier des marchands", "vieille ville"], [])

    # Ville Basse : ruelles tordues, pas de place.
    cx, cz = -2430.0, 2180.0
    r = []
    for k, n in enumerate(("Boyau des Trois Clefs", "Ruelle Sans-Sceau", "Passage du Chat", "Ruelle aux Murmures",
                           "Boyau du Puisard", "Ruelle des Dettes")):
        z = cz - 230 + k * 92
        r.append((n, 9, [(cx - 260 + i * 104 + alea.uniform(-20, 20), z + alea.uniform(-30, 30)) for i in range(6)]))
    for n, x in (("Descente Noire", cx - 150), ("Descente des Ombres", cx + 110)):
        r.append((n, 10, [(x + alea.uniform(-30, 30), cz - 260 + i * 104) for i in range(6)]))
    ajouter("ville_basse", "Ville Basse", (cx, cz), None, r, ["vieille ville"], [])

    # Lices : une grande piste ovale, la ville tout autour.
    cx, cz = 800.0, 1200.0
    r = [("Piste des Lices", 30, arc(cx, cz, 250, 130, 0, 360, 36)), ("Tour des Lices", 16, arc(cx, cz, 340, 220, 0, 360, 40))]
    r += [(n, 12, [(cx + 250 * math.cos(a), cz + 130 * math.sin(a)), (cx + 440 * math.cos(a), cz + 320 * math.sin(a))])
          for n, a in (("Rue des Écuyers", 0.7), ("Rue des Hérauts", 2.45), ("Rue de l'Arène", 3.9), ("Rue des Casernes", 5.5))]
    ajouter("lices", "Quartier des Lices", (cx, cz), None, r, ["quartier des forges", "vieille ville"],
            ["ville_119", "ville_060"], bm.Rect(cx, cz, 1, 0, 215, 95))

    # Colline des Veilleurs : terrasses en croissants autour de l'hospice.
    cx, cz = 2150.0, 350.0
    r = [(n, 12, arc(cx, cz, k, k * 0.85, 20 + i * 25, 340 - i * 10, 26, 0.03, alea))
         for i, (n, k) in enumerate((("Lacet de l'Aube", 110), ("Lacet des Veilles", 220), ("Lacet des Apaisés", 330)))]
    r += [("Montée du Temple", 12, [(cx - 400, cz - 20), (cx, cz)]), ("Sentier des Cierges", 9, [(cx, cz), (cx + 330, cz + 180)])]
    ajouter("colline", "Colline des Veilleurs", (cx, cz), ("Parvis de l'Aube", cx, cz, 44), r,
            ["quartier haut", "vieille ville"], ["ville_090", "ville_117"])

    # Vieille Ville : petit damier serré, tourné, avec une enceinte de ruines à faire (modèles manquants).
    cx, cz, a = 2100.0, -760.0, math.radians(18)
    m = lambda u, v: (cx + u * math.cos(a) - v * math.sin(a), cz + u * math.sin(a) + v * math.cos(a))
    r = [(f"Rue des Sceaux {i + 1}", 10, [m(-230, v), m(230, v)]) for i, v in enumerate((-150, -50, 50, 150))]
    r += [(f"Traverse {i + 1}", 9, [m(u, -190), m(u, 190)]) for i, u in enumerate((-180, 0, 180))]
    ajouter("vieille_ville", "Vieille Ville", (cx, cz), ("Place de l'Ancien Sceau", cx, cz, 30), r, ["vieille ville"], [])
    return q


# ---------------------------------------------------------------------------------------- enceinte et grands modèles
def sommets(domaine, nom):
    d = next(m for m in imp.manifeste(domaine)["modeles"] if m["nom"] == nom)
    v = np.concatenate([t.reshape(-1, 3) for t in bm_triangles(imp.CARTE / domaine / d["fichier"]).values()])
    return float(v[:, 0].min()), float(v[:, 0].max()), float(v[:, 2].min()), float(v[:, 2].max())


def bm_triangles(f):
    import couverture as cv
    return cv.triangles(f)


def chercher_porte(sol, traces, ident, fenetre, vise, grille, gardes):
    """Le long d'une route, l'endroit où la chaussée (26 × 62) est la plus plate. Renvoie (x, z, lacet, y, dénivelé)."""
    best = None
    for nom, p in traces:
        if nom != ident:
            continue
        a = densifier(p[:, :2], 8.0)
        for k in range(5, len(a) - 5):
            x, z = a[k]
            if not fenetre(x, z):
                continue
            u = a[k + 5] - a[k - 5]
            u = u / np.linalg.norm(u)
            if (x - (-1000)) * u[0] + (z - (-1000)) * u[1] < 0:
                u = -u  # la façade regarde la campagne
            lacet = math.degrees(math.atan2(u[0], u[1]))
            hi, lo, eau = assise(sol, bm.rect_local(x, z, lacet, -13, 13, -26, 36))
            r = bm.rect_local(x, z, lacet, -64, 64, -26, 36)
            if eau or any(r.touche(g) for g in gardes):
                continue
            score = (hi - lo) + math.dist((x, z), vise) / 150
            if best is None or score < best[0]:
                best = (score, float(x), float(z), lacet, hi, hi - lo)
    return best[1:] if best else None


def main():
    alea = random.Random(2027)
    print("relief...", flush=True)
    sol = Sol(X0, X1, Z0, Z1)
    traces = routes()
    grille = Grille()
    for nom, p in traces:
        bandes(grille, densifier(p[:, :2], 12.0), float(p[:, 3].max()) + 4)
    for r in BIBLIO:
        grille.poser(r, INTERDIT)

    # Points du récit, services et repères : gardés libres.
    points = {"registre_de_la_porte": (-786, 1918), "grand_portrait": (-697, 2186), "commandante_brune": (-942, -1044),
              "greffiere_pelagie": (-934, -1038), "retour_c1": (-942, -975), "contrat_1": (-968, -1082),
              "contrat_2": (-912, -1100), "contrat_3": (-874, -1064), "lanterne_oubliee": (-1200, -790),
              "boutique_discrete": (-1160, -800), "sans_sceau": (-1180, -820), "coffre": (-690, -490),
              "passeur": (-748, 1444), "poste": (-776, 1438)}
    gardes = [bm.Rect(x, z, 1, 0, 9, 9) for x, z in points.values()]
    for g in gardes:
        grille.poser(g, GARDE)
    grille.poser(bm.Rect(-700, -500, 1, 0, 24, 24), GARDE)
    grille.poser(bm.Rect(-930, -1050, 1, 0, 60, 45), GARDE)  # parvis de l'antenne de la Tour (chapitre 1)

    # 1. Enceinte : trois portes, puis la muraille de chaque côté tant que le sol le permet.
    print("enceinte...", flush=True)
    grands, manques, rapport_portes = [], [], []
    sites = (("porte_sud", "porte_sud", lambda x, z: 1840 < z < 2350 and -1300 < x < -600, (-790, 2000)),
             ("porte_nord", "route_de_la_sylve", lambda x, z: -4300 < z < -3300, (-1000, -3800)),
             ("porte_ouest", "route_de_l_ouest", lambda x, z: -4400 < x < -3600, (-3900, -400)))
    # Vantaux et herses : lots_village.py ne les range pas en bibliothèque ; les portes restent ouvertes (voir la note).
    parties = {"porte_sud": ("bas", "haut", "interieur"), "porte_nord": ("bas", "haut"), "porte_ouest": ("bas", "haut")}
    for porte, route, fen, vise in sites:
        t = chercher_porte(sol, traces, route, fen, vise, grille, gardes)
        if not t:
            manques.append(f"{porte} : aucun emplacement sur {route}")
            continue
        x, z, lacet, y, deni = t
        y = round(y - 0.2, 1)
        for s in parties[porte]:
            grands.append(("aureval_portes", f"{porte}_{s}", round(x, 2), y, round(z, 2), round(lacet, 1)))
        grille.poser(bm.rect_local(x, z, lacet, -64, 64, -26, 36), BATI)
        grille.poser(bm.rect_local(x, z, lacet, -14, 14, 36, 90), GARDE)
        murs = 0
        for sens in (-1, 1):
            for k, nom in enumerate(("muraille_travee", "muraille_travee", "muraille_travee", "muraille_tour")):
                mx, mz = bm.monde(x, z, lacet, sens * (88 + 48 * k), 0)
                r = bm.rect_local(mx, mz, lacet, -24, 24, -8, 11)
                hi, lo, eau = assise(sol, r)
                if eau or hi > y + 12 or lo < y - 20 or not grille.libre(r, BATI | RUE | GARDE):
                    break
                grands.append(("aureval_portes", nom, round(mx, 2), y, round(mz, 2), round(lacet, 1)))
                grille.poser(r, BATI)
                murs += 1
        points[porte] = tuple(round(v, 1) for v in bm.monde(x, z, lacet, 0, -45))
        rapport_portes.append(f"{porte} : ({x:.0f}, {y}, {z:.0f}) lacet {lacet:.0f}, dénivelé sous la chaussée {deni:.1f}, "
                              f"{murs} pièces de muraille")

    def pres(nom_modele, domaine, vise, lacet_vers, titre, rayon=160, deni_max=7.0):
        a, b, c, d = sommets(domaine, nom_modele)
        cand = sorted(((dx, dz) for dx in range(-rayon, rayon + 1, 8) for dz in range(-rayon, rayon + 1, 8)),
                      key=lambda q: q[0] ** 2 + q[1] ** 2)
        for dx, dz in cand:
            x, z = vise[0] + dx, vise[1] + dz
            lacet = math.degrees(math.atan2(lacet_vers[0] - x, lacet_vers[1] - z))
            r = bm.rect_local(x, z, lacet, a, b, c, d)
            if not grille.libre(r, BATI | RUE | GARDE | INTERDIT, 2):
                continue
            hi, lo, eau = assise(sol, r)
            seuil = sol(*bm.monde(x, z, lacet, 0, d + 5))
            if eau or hi - lo > deni_max or abs(hi - seuil) > 5:
                continue
            seuils.append((x, z, lacet, d, round(hi, 1), titre))
            grille.poser(r, BATI, 3)
            points[titre] = tuple(round(float(v), 1) for v in bm.monde(x, z, lacet, 0, d + 5))  # devant l'entrée
            return x, z, lacet % 360, round(hi, 1), r, lo
        manques.append(f"{nom_modele} : pas de place près de {vise}")
        return None

    socles_grands, seuils = [], []
    halle = pres("halle_des_echos", "reperes_villes", (-660, -460), (-700, -500), "halle_des_echos", 200, 5.0)
    if halle:
        x, z, lacet, y, r, lo = halle
        for s in ("", "_toit", "_etals", "_decor"):
            grands.append(("reperes_villes", "halle_des_echos" + s, round(x, 1), y, round(z, 1), round(lacet, 1)))
        socles_grands.append((r, y, lo))
    if "porte_sud" in points:
        for nom, vise, titre in (("corps_de_garde_aureval", points["porte_sud"], "corps_de_garde"),
                                 ("bureau_inscription", (-786, 1890), "bureau_inscription")):
            t = pres(nom, "aureval_portes", vise, points["porte_sud"], titre, 220, 9.0)
            if t:
                x, z, lacet, y, r, lo = t
                for s in ("", "_interieur"):
                    grands.append(("aureval_portes", nom + s, round(x, 1), y, round(z, 1), round(lacet, 1)))
                socles_grands.append((r, y, lo))

    # 2. Les immeubles de Studio, rassis sur le relief figé.
    print("quartiers de Studio...", flush=True)
    quartiers, batis, ecartes = {}, [], {}

    def essayer(modele, x, z, yaw, quartier, deni_max=10.0, marge=0.3, bits=BATI | RUE | GARDE | INTERDIT):
        r = rectangle(modele, x, z, yaw)
        if not grille.libre(r, bits, marge):
            return "place"
        hi, lo, eau = assise(sol, r)
        if eau:
            return "eau"
        if hi - lo > deni_max:
            return "pente"
        px, pz = devant(modele, x, z, yaw)
        seuil = sol(px, pz)
        if hi - seuil > 9 or seuil - hi > 1.5 or sol.eau(px, pz):
            return "porte"
        grille.poser(r, BATI, 0.3)
        grille.poser(bm.Rect(px, pz, 1, 0, 2, 2), GARDE)
        batis.append({"modele": modele, "x": round(x, 1), "z": round(z, 1), "yaw": round(yaw, 4), "y": round(hi + 0.1, 1),
                      "bas": round(lo, 1), "quartier": quartier, "rect": r, "porte": (px, pz), "seuil": seuil})
        return None

    for q in EXISTANTS:
        d = json.loads((R / f"art/export/envoi/aureval/plan_{q}.json").read_text("utf-8"))
        p = d["plan"]
        rues = [{"nom": r["nom"] or "ruelle", "largeur": r["largeur"], "axe": [(a["x"], a["z"]) for a in r["points"]]}
                for r in p["rues"] if r["nom"] != "Bretelle de la Porte"]  # sur la montagne : la route existe déjà
        place = p["place"]
        quartiers[q] = {"nom": q, "centre": (place["x"], place["z"]), "place": (place["nom"], place["x"], place["z"], place["r"]),
                        "rues": rues, "neuf": False, "parcs": p["parcs"], "arbres": [(a["x"], a["z"]) for a in p["arbres"]]}
    for q in EXISTANTS:
        # Les rues d'abord : un immeuble de Studio ne mord jamais une route figée ni un grand modèle neuf.
        for b in json.loads((R / f"art/export/envoi/aureval/plan_{q}.json").read_text("utf-8"))["plan"]["batiments"]:
            motif = essayer(b["modele"], b["x"], b["z"], b["yaw"], q)
            if motif:
                ecartes.setdefault(q, {}).setdefault(motif, 0)
                ecartes[q][motif] += 1
        for r in quartiers[q]["rues"]:
            bandes(grille, r["axe"], r["largeur"] - 4)

    # 3. Les sept quartiers neufs.
    print("quartiers neufs...", flush=True)
    neufs = quartiers_neufs(sol, alea)
    for q in neufs:
        q["neuf"] = True
        q["rues"] = [{"nom": n, "largeur": l, "axe": [tuple(map(float, v)) for v in densifier(p, 12.0)]} for n, l, p in q["rues"]]
        for r in q["rues"]:
            axe = [p for p in r["axe"] if not sol.eau(p[0], p[1]) and not (grille.g[(int(p[1]) - Z0) // 2, (int(p[0]) - X0) // 2] & INTERDIT)]
            r["axe"] = axe
            bandes(grille, axe, r["largeur"])
        if q["place"]:
            n, x, z, rr = q["place"]
            grille.poser(bm.Rect(x, z, 1, 0, rr * 0.75, rr * 0.75), GARDE)
        if q["libre"] is not None:
            grille.poser(q["libre"], GARDE)
        quartiers[q["id"]] = q
    for q in neufs:
        immeubles = [m for m, b in CATALOGUE.items() if b["fonction"] == "immeuble" and set(b["quartiers"]) & set(q["styles"])]
        compte = {m: 0 for m in immeubles}
        publics = list(q["publics"])
        for rue in q["rues"]:
            if len(rue["axe"]) < 3 or rue["nom"] == "Piste des Lices":
                continue
            axe = np.array(rue["axe"])
            d = np.r_[0, np.cumsum(np.hypot(*np.diff(axe, axis=0).T))]
            for cote in (1, -1):
                s = 14.0
                while s < d[-1] - 12:
                    choix = publics[:1] + sorted(immeubles, key=lambda m: compte[m] + alea.random() * 1.5)[:6]
                    for m in choix:
                        w, prof = emprise(m)
                        c = s + w / 2
                        if c > d[-1]:
                            continue
                        x = np.interp(c, d, axe[:, 0]); z = np.interp(c, d, axe[:, 1])
                        tx = np.interp(c + 6, d, axe[:, 0]) - np.interp(c - 6, d, axe[:, 0])
                        tz = np.interp(c + 6, d, axe[:, 1]) - np.interp(c - 6, d, axe[:, 1])
                        n = math.hypot(tx, tz) or 1
                        nx, nz = -tz / n * cote, tx / n * cote
                        rec = rue["largeur"] / 2 + prof / 2 + CATALOGUE[m].get("debord", {}).get("avant", 0) * 0.5 + 2
                        yaw = math.atan2(nx, nz)  # façade -Z tournée vers la rue
                        if math.dist((x, z), q["centre"]) > 620:
                            continue
                        if essayer(m, float(x + nx * rec), float(z + nz * rec), yaw, q["id"], 9.0, 0.6) is None:
                            if m in compte:
                                compte[m] += 1
                            else:
                                publics.remove(m)
                            s += w + alea.choice((0.5, 1, 1, 3, 8))
                            break
                    else:
                        s += 9
        manques += [f"{q['nom']} : bâtiment {CATALOGUE[m]['fonction']} non placé" for m in publics]

    # 4. Chemins à pied entre quartiers : le plus court sur un sol praticable, en préférant routes et rues.
    print("chemins...", flush=True)
    P = 8
    xs, zs = np.arange(X0 + 4, X1, P), np.arange(Z0 + 4, Z1, P)
    gx, gz = np.meshgrid(xs, zs)
    h = sol(gx.ravel(), gz.ravel()).reshape(gx.shape)
    eau = sol.eau(gx, gz)
    occ = grille.g[((gz - Z0) // 2).astype(int), ((gx - X0) // 2).astype(int)]
    for px, pz, demi in PONTS:
        m = (np.hypot(gx - px, gz - pz) <= demi) & ((occ & RUE) > 0)
        eau[m] = False
        h[m] = np.nan
    passe = ~eau & ((occ & (BATI | INTERDIT)) == 0)
    idx = -np.ones(gx.shape, int)
    idx[passe] = np.arange(passe.sum())
    lig, col, val = [], [], []
    for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = idx[max(-dj, 0):idx.shape[0] - dj, max(-di, 0):idx.shape[1] - di]
        b = idx[max(dj, 0):, max(di, 0):idx.shape[1] + min(di, 0)]
        dh = np.abs(np.nan_to_num(h[max(dj, 0):, max(di, 0):idx.shape[1] + min(di, 0)]
                                  - h[max(-dj, 0):idx.shape[0] - dj, max(-di, 0):idx.shape[1] - di]))
        rue = (occ[max(dj, 0):, max(di, 0):idx.shape[1] + min(di, 0)] & RUE) > 0
        dist = P * math.hypot(dj, di)
        ok = (a >= 0) & (b >= 0) & (dh <= dist * 0.75)
        cout = dist * (1 + 6 * (dh / dist) ** 2 * 4) * np.where(rue, 0.45, 1.0)
        lig.append(a[ok]); col.append(b[ok]); val.append(cout[ok])
    g = coo_matrix((np.concatenate(val), (np.concatenate(lig), np.concatenate(col))), shape=(passe.sum(),) * 2).tocsr()
    noeuds_x, noeuds_z = gx[passe], gz[passe]

    def noeud(x, z):
        d = (noeuds_x - x) ** 2 + (noeuds_z - z) ** 2
        return int(np.argmin(d)), float(math.sqrt(d.min()))

    liens = [("grand_marche", (-1000, -1000)), ("grand_marche", "savoirs"), ("grand_marche", "enclumes"),
             ("grand_marche", "faubourg_nord"), ("faubourg_nord", "faubourg_sud"), ("faubourg_sud", "portes"),
             ("portes", "porte_sud"), ("savoirs", "porte_nord"), ("savoirs", "quais"), ("enclumes", "porte_ouest"),
             ("enclumes", "tisserands"), ("tisserands", "ville_basse"), ("ville_basse", "portes"),
             ("grand_marche", "lices"), ("lices", "colline"), ("colline", "vieille_ville"), ("vieille_ville", "grand_marche")]

    def lieu(v):
        if isinstance(v, tuple):
            return v
        if v in points:
            return points[v]
        q = quartiers[v]
        return q["place"][1:3] if q["place"] else q["rues"][0]["axe"][len(q["rues"][0]["axe"]) // 2]

    chemins, longueurs = [], {}
    for a, b in liens:
        if b not in quartiers and isinstance(b, str) and b not in points:
            continue
        (na, _), (nb, _) = noeud(*lieu(a)), noeud(*lieu(b))
        _, pred = dijkstra(g, directed=False, indices=na, return_predecessors=True)
        if pred[nb] < 0 and na != nb:
            manques.append(f"chemin {a} -> {b if isinstance(b, str) else 'carrefour des routes'} : aucun passage praticable")
            continue
        ch = [nb]
        while ch[-1] != na:
            ch.append(pred[ch[-1]])
        pts = [(float(noeuds_x[i]), float(noeuds_z[i])) for i in ch[::-1]]
        chemins.append((a, b, pts))
        longueurs[f"{a} - {b if isinstance(b, str) else 'carrefour'}"] = round(sum(math.dist(p, q) for p, q in zip(pts, pts[1:])))
    # Points et portes : chacun doit être relié au Grand Marché.
    n0, _ = noeud(*lieu("grand_marche"))
    dist = dijkstra(g, directed=False, indices=n0)
    isoles = []
    for nom, (x, z) in list(points.items()) + [(f"porte {b['modele']} {b['quartier']}", b["porte"]) for b in batis]:
        i, ecart = noeud(x, z)
        if not np.isfinite(dist[i]) or ecart > 24:
            isoles.append(nom)

    # 5. Rues, places, chemins, socles et marches.
    pieces = {}

    def dalle(cle, style, x, y, z, sx, sy, sz, lacet=0.0, pente=0.0, devers=0.0):
        pieces.setdefault(cle, []).append(f"{style} {x:.1f} {y:.2f} {z:.1f} {sx:.1f} {sy:.1f} {sz:.1f} {lacet:.1f} {pente:.1f} {devers:.1f}")

    def ruban(cle, style, axe, largeur, pas=16.0, sauf_routes=False):
        a = densifier(axe, pas)
        for p, q in zip(a, a[1:]):
            m = (p + q) / 2
            L = math.dist(p, q)
            if L < 2 or sol.eau(m[0], m[1]):
                continue
            if sauf_routes and grille.g[(int(m[1]) - Z0) // 2, (int(m[0]) - X0) // 2] & RUE:
                continue
            hp, hq = sol(*p), sol(*q)
            lacet = math.degrees(math.atan2(q[0] - p[0], q[1] - p[1]))
            nx, nz = (q[1] - p[1]) / L * largeur / 2, -(q[0] - p[0]) / L * largeur / 2
            devers = math.degrees(math.atan2(sol(m[0] + nx, m[1] + nz) - sol(m[0] - nx, m[1] - nz), largeur))
            y = max((hp + hq) / 2, sol(*m))
            dalle(cle, style, m[0], y - 0.2, m[1], largeur, 0.6, math.hypot(L, hq - hp) + 0.8, lacet,
                  -math.degrees(math.atan2(hq - hp, L)), devers)

    for cle, q in quartiers.items():
        for r in q["rues"]:
            if len(r["axe"]) > 1:
                ruban(cle, "Piste" if r["nom"] == "Piste des Lices" else "Rue" if r["largeur"] >= 14 else "Ruelle",
                      r["axe"], r["largeur"])
        if q["place"]:
            n, x, z, rr = q["place"]
            for i in np.arange(-rr, rr, 16):
                for k in np.arange(-rr, rr, 16):
                    if math.hypot(i + 8, k + 8) <= rr:
                        dalle(cle, "Place", x + i + 8, sol(x + i + 8, z + k + 8) - 0.15, z + k + 8, 16.6, 0.6, 16.6)
    # Les chemins : tracés seulement là où aucune rue ni route ne marche déjà.
    for r in [r for q in quartiers.values() for r in q["rues"]]:
        bandes(grille, r["axe"], r["largeur"])
    for a, b, pts in chemins:
        if len(pts) > 3:
            lisse = ndi.uniform_filter1d(np.array(pts), 3, axis=0, mode="nearest")
            ruban("commun", "Chemin", lisse, 10.0, 20.0, True)

    raides = {}
    for cle, l in pieces.items():
        v = [abs(float(t.split()[8])) for t in l if t.split()[0] in ("Rue", "Ruelle", "Chemin", "Piste")]
        raides[cle] = [len(v), sum(a > 27 for a in v), round(max(v, default=0))]

    def socle(cle, r, haut, bas):
        dalle(cle, "Socle", r.c[0], (haut + bas - 0.8) / 2, r.c[1], 2 * r.a - 0.4, haut - bas + 0.8, 2 * r.b - 0.4,
              math.degrees(math.atan2(-r.u[1], r.u[0])))

    marches = 0
    for b in batis:
        if b["y"] - b["bas"] > 0.6:
            socle(b["quartier"], b["rect"], b["y"], b["bas"])
        ecart = b["y"] - b["seuil"]
        if ecart > 1.2:
            n = math.ceil(ecart / 1.0)
            for k in range(n):
                px, pz = devant(b["modele"], b["x"], b["z"], b["yaw"], 0.6 + 1.4 * k)
                top = b["y"] - (k + 0.5) * ecart / n
                bas = min(sol(px, pz) - 0.4, top - 0.5)
                dalle(b["quartier"], "Marche", px, (top + bas) / 2, pz, 7.0, top - bas, 1.5, math.degrees(b["yaw"]))
                marches += 1
    for x, z, lacet, d, y, titre in seuils:  # marches devant l'entrée des grands modèles
        ecart = y - sol(*bm.monde(x, z, lacet, 0, d + 5))
        if ecart > 1.2:
            n = math.ceil(ecart)
            for k in range(n):
                px, pz = bm.monde(x, z, lacet, 0, d + 0.7 + 1.4 * k)
                top = y - (k + 0.5) * ecart / n
                bas = min(sol(px, pz) - 0.4, top - 0.5)
                dalle("commun", "Marche", px, (top + bas) / 2, pz, 10.0, top - bas, 1.5, lacet)
                marches += 1
    for r, y, lo in socles_grands:
        if y - lo > 0.4:
            socle("commun", r, y, lo)

    # 6. Mobilier (bibliothèque MobilierAureval, déjà envoyée), arbres.
    print("mobilier et arbres...", flush=True)
    meubles, arbres = {}, {}

    def meuble(cle, nom, x, z, lacet, rayon=10, r=1.6):
        for dx, dz in sorted(((i, k) for i in range(-rayon, rayon + 1, 2) for k in range(-rayon, rayon + 1, 2)),
                             key=lambda p: p[0] ** 2 + p[1] ** 2):
            m = bm.Rect(x + dx, z + dz, 1, 0, r, r)
            if grille.libre(m, BATI | GARDE | INTERDIT) and not sol.eau(x + dx, z + dz):
                grille.poser(m, GARDE)
                meubles.setdefault(cle, []).append((nom, x + dx, sol(x + dx, z + dz), z + dz, lacet % 360))
                return True
        return False

    for cle, q in quartiers.items():
        if cle != "ville_basse":
            cote = 1
            for r in q["rues"]:
                if r["largeur"] < 10 or len(r["axe"]) < 2:
                    continue
                a = densifier(r["axe"], 4.0)
                for k in range(8, len(a) - 2, 20):
                    u = a[k + 1] - a[k - 1]
                    u = u / (np.linalg.norm(u) or 1)
                    n = np.array([-u[1], u[0]]) * cote * (r["largeur"] / 2 - 1.2)
                    meuble(cle, "lampadaire_fer", *(a[k] + n), math.degrees(math.atan2(-n[0], -n[1])), 2, 0.8)
                    cote = -cote
        if q["place"]:
            n, x, z, rr = q["place"]
            noms = {"grand_marche": ("fontaine_statue", "etal_fruits", "etal_poisson", "etal_tissus", "etal_herbes", "etal_boulanger", "kiosque"),
                    "enclumes": ("statue_heros", "etal_armes", "charrette", "tonneaux_pile"),
                    "savoirs": ("fontaine_vasque", "banc_pierre", "banc_pierre", "jardiniere", "panneau_route"),
                    "quais": ("etal_poisson", "etal_poisson", "caisses_pile", "tonneaux_pile", "charrette"),
                    "tisserands": ("puits_couvert", "etal_tissus", "etal_tissus", "abreuvoir"),
                    "colline": ("fontaine_vasque", "banc_pierre", "banc_pierre", "arbre_pot"),
                    "vieille_ville": ("statue_lion", "puits_couvert", "banc_pierre")}.get(cle, ("puits_couvert", "banc_pierre", "panneau_route"))
            for k, nom in enumerate(noms):
                ang = 2 * math.pi * k / len(noms)
                d = 0 if k == 0 else rr * 0.6
                meuble(cle, nom, x + d * math.cos(ang), z + d * math.sin(ang), math.degrees(math.atan2(-math.cos(ang), -math.sin(ang))),
                       28, 7.0 if nom.startswith("fontaine") else 4.0)
    meuble("lices", "statue_cavalier", 800, 1200, 180, 20, 6.0)
    essences = {"arbre_marronnier": (1, 2, 3), "arbre_orme": (1, 2), "arbre_frene": (1, 2)}

    def arbre(cle, nom, x, z):
        m = bm.Rect(x, z, 1, 0, 5, 5)
        if grille.libre(m, BATI | RUE | GARDE | INTERDIT) and not sol.eau(x, z):
            grille.poser(m, GARDE)
            arbres.setdefault(cle, []).append((nom, x, sol(x, z) - 0.3, z, alea.randrange(0, 360, 5), round(alea.uniform(0.85, 1.15), 2)))
            return True
        return False

    for cle, q in quartiers.items():
        if not q["neuf"]:
            for x, z in q["arbres"]:
                arbre(cle, "Arbre_marronnier_01" if alea.random() < 0.6 else "Arbre_orme_01", x, z)
        elif cle != "ville_basse":
            n = 0
            for _ in range(2500):
                if n >= 40:
                    break
                x, z = q["centre"][0] + alea.uniform(-330, 330), q["centre"][1] + alea.uniform(-330, 330)
                n += arbre(cle, alea.choice(("Arbre_frene_01", "Arbre_orme_01", "Arbre_marronnier_01")), x, z)

    # 7. Coin des guildes au pied de la Tour (le guichet et le tableau sont posés par le jeu : place gardée).
    sol_tour = Sol(-3872, -3728, -5440, -5300)
    ax, az = ASCENSEUR
    ys = sol_tour(ax, az)
    tour = []
    dalle("tour", "Place", ax, ys - 0.15, az + 6, 56, 0.6, 40)
    for rr, y, st in ((9, ys + 0.35, "Estrade"), (5.5, ys + 0.75, "Portail")):
        dalle("tour", st, ax, y, az, rr * 2, 0.5, rr * 2)
    for sx in (-26, 26):
        for dz in (-10, 2, 14):
            dalle("tour", "Mat", ax + sx, ys + 7, az + 6 + dz, 0.8, 14, 0.8)
            dalle("tour", "Banniere", ax + sx, ys + 10, az + 6 + dz + 1.7, 0.2, 7, 3)
    for sx in (-14, 14):
        meubles.setdefault("tour", []).append(("banc_pierre", ax + sx, ys + 0.15, az - 8, 0))
        meubles.setdefault("tour", []).append(("lampadaire_double", ax + sx * 1.4, ys + 0.15, az - 12, 0))
    tour_reperes = [("ascenseur_guildes", ax, ys + 1.0, az), ("salon_des_guildes", ax - 18, ys + 1.0, az + 2)]

    # 8. Repères.
    habitants = {"aureval_habitant_verane": ("savoirs", 8, 6), "aureval_donneur_sol": ("enclumes", 10, 4),
                 "aureval_marchand_reis": ("grand_marche", -30, 22), "aureval_passeur_ilda": (None, -770, 1446),
                 "aureval_personne": (None, -1184, -826)}
    reperes = {k: v for k, v in points.items()}
    for k, (q, dx, dz) in habitants.items():
        reperes[k] = (dx, dz) if q is None else (quartiers[q]["place"][1] + dx, quartiers[q]["place"][2] + dz)
    rep = [(k, x, sol(x, z) + 0.5, z) for k, (x, z) in reperes.items()] + tour_reperes

    # ------------------------------------------------------------------------------------ contrôles
    print("contrôles...", flush=True)
    fautes = []
    vu = Grille()
    for k, b in enumerate(batis):
        j, i = vu.cases(b["rect"], -1.2)
        if vu.g[j, i].any():
            fautes.append(f"chevauchement {b['modele']} ({b['x']}, {b['z']})")
        vu.g[j, i] = 1
        hi, lo, e = assise(sol, b["rect"], 2.0)
        if e:
            fautes.append(f"dans l'eau {b['modele']} ({b['x']}, {b['z']})")
        if hi - b["y"] > 0.8:
            fautes.append(f"plancher enterré de {hi - b['y']:.1f} : {b['modele']} ({b['x']}, {b['z']})")
    fautes += [f"isolé : {n}" for n in isoles]
    fautes += [f"pas de chemin : {m}" for m in manques if m.startswith("chemin")]
    for nom, (x, z) in points.items():
        if nom in ("halle_des_echos", "corps_de_garde", "bureau_inscription") or nom.startswith("porte_"):
            continue
        g_ = bm.Rect(x, z, 1, 0, 2, 2)
        if not grille.libre(g_, BATI):
            fautes.append(f"point couvert : {nom}")

    # Triangles vus : cône de 108°, immeubles complets sous 350 studs, version lointaine jusqu'à 768.
    objets = [(b["x"], b["z"], max(emprise(b["modele"])) / 2, CATALOGUE[b["modele"]]["triangles"],
               CATALOGUE[b["modele"]]["triangles_loin"]) for b in batis]
    for dom, nom, x, y, z, lacet in grands:
        m = next(m for m in imp.manifeste(dom)["modeles"] if m["nom"] == nom)
        t = m["triangles"]["total"] if isinstance(m["triangles"], dict) else m["triangles"]
        l = m.get("triangles_lod1", t)
        l = l["total"] if isinstance(l, dict) else l
        interieur = nom.endswith("_interieur") or "vantail" in nom
        objets.append((x, z, 50, t, 0 if interieur else l))
    for cle, l in arbres.items():
        objets += [(x, z, 5, 2500, 400) for n, x, y, z, a, e in l]
    for cle, l in meubles.items():
        objets += [(x, z, 3, 1500, 0) for n, x, y, z, a in l]
    o = np.array(objets, float)
    vues = {}
    lieux_vus = {cle: lieu(cle) for cle in quartiers}
    for p_ in ("porte_sud", "porte_nord", "porte_ouest"):
        if p_ in points:
            lieux_vus[p_] = points[p_]
    for nom, (x, z) in lieux_vus.items():
        pire = 0
        dx, dz = o[:, 0] - x, o[:, 1] - z
        d = np.hypot(dx, dz)
        for cap in range(0, 360, 45):
            ux, uz = math.sin(math.radians(cap)), math.cos(math.radians(cap))
            in_ = (d <= o[:, 2]) | ((d <= 768) & (dx * ux + dz * uz >= d * math.cos(math.radians(54)) - o[:, 2]))
            pire = max(pire, int(np.where(d < 350, o[:, 3], o[:, 4])[in_].sum()))
        vues[nom] = pire
    fautes += [f"budget : {n} {v}" for n, v in vues.items() if v > PLAFOND]

    ecrire(quartiers, batis, grands, pieces, meubles, arbres, rep, chemins)
    dessiner(sol, traces, quartiers, batis, grands, chemins, points)
    par_q = {q: sum(b["quartier"] == q for b in batis) for q in quartiers}
    resume = {"batiments_par_quartier": par_q, "total": len(batis), "ecartes_du_plan_de_studio": ecartes,
              "portes": rapport_portes, "grands_modeles": len(grands), "chemins_studs": longueurs,
              "meubles": sum(map(len, meubles.values())), "arbres": sum(map(len, arbres.values())),
              "pieces": sum(map(len, pieces.values())), "marches": marches, "triangles_vus": vues,
              "reperes": {r[0]: [round(float(v), 1) for v in r[1:]] for r in rep}, "manques": manques,
              "sol_tour": round(ys, 1), "pentes_troncons_plus_de_27_degres_max": raides,
              "socles_studs_max": round(max(b["y"] - b["bas"] for b in batis), 1), "fautes": fautes}
    (DOSSIER / "controle.json").write_text(json.dumps(resume, ensure_ascii=False, indent=1), "utf-8")
    for k, v in resume.items():
        if k not in ("reperes", "fautes"):
            print(k, ":", v)
    for f in fautes[:40]:
        print("FAUTE", f)
    print(len(fautes), "faute(s)")
    sys.exit(1 if fautes else 0)


# ---------------------------------------------------------------------------------------- scripts de pose
ENTETE = """-- Écrit par tools/carte/aureval_ville.py : ne pas retoucher. Aucun terrain modifié.
-- En Edit, sous verrou. Rejouable : remplace seulement le dossier qu'il a posé. Retirer : détruire Workspace.Carte.Aureval
-- (les dossiers posés ici s'appellent aur_<nom> et portent l'attribut aur).
local SS = game:GetService("ServerStorage")
local Carte = workspace:FindFirstChild("Carte") or Instance.new("Folder")
Carte.Name, Carte.Parent = "Carte", workspace
local ville = Carte:FindFirstChild("Aureval") or Instance.new("Folder")
ville.Name, ville.Parent = "Aureval", Carte
-- Studio a peut-être déjà posé ce quartier avec son propre outil : ne rien doubler, ne rien remplacer.
assert(not ville:FindFirstChild("@CLE@"), "Carte.Aureval.@CLE@ existe déjà : ce quartier est posé, ne pas le reposer")
local vieux = ville:FindFirstChild("aur_@CLE@")
if vieux then
	if vieux:GetAttribute("aur") then
		vieux:Destroy()
	else
		error("un dossier aur_@CLE@ existe déjà et n'est pas à ce script")
	end
end
local racine = Instance.new("Folder")
racine.Name = "aur_@CLE@"
racine:SetAttribute("aur", true)
racine.Parent = ville
local rapport, absents = {}, {}
local function lire(t, f)
	local n = 0
	for ligne in string.gmatch(t, "[^\\n]+") do
		f(string.split(ligne, " "))
		n += 1
		if n % 60 == 0 then
			task.wait()
		end
	end
	return n
end
local function dossier(nom)
	local d = Instance.new("Folder")
	d.Name, d.Parent = nom, racine
	return d
end
"""
IMMEUBLES = """
-- Immeubles : bibliothèque ServerStorage.ModelesAureval (tools/studio/villes/aureval_bibliotheque.luau).
local bib = assert(SS:FindFirstChild("ModelesAureval"), "ModelesAureval absente")
local GRILLE = 48
local bati, ilots = dossier("aur_immeubles"), {}
rapport[#rapport + 1] = lire([[
@BATIS@
]], function(v)
	local source = bib:FindFirstChild(v[1])
	if not source or not source:FindFirstChild("Murs") then
		absents[v[1]] = true
		return
	end
	local x, y, z, yaw = tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5])
	local cle = math.floor(x / 128) .. "_" .. math.floor(z / 128)
	local g = ilots[cle]
	if not g then
		g = Instance.new("Model")
		g.Name, g.LevelOfDetail = "aur_ilot_" .. cle, Enum.ModelLevelOfDetail.SLIM
		g:AddTag("VilleIlot")
		for _, n in { "Bati", "Vitres" } do
			local s = Instance.new("Model")
			s.Name, s.Parent = n, g
		end
		g.Parent, ilots[cle] = bati, g
	end
	local p = source.Murs.Position
	local origine = Vector3.new(math.round(p.X / GRILLE) * GRILLE, 0, math.round(p.Z / GRILLE) * GRILLE)
	local cadre = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	for _, piece in source:GetChildren() do
		local c = piece:Clone()
		c.CFrame = cadre * (piece.CFrame - origine)
		c:SetAttribute("Modele", v[1])
		c.Parent = if piece.Name == "Vitres" then g.Vitres else g.Bati
	end
end) .. " immeubles"
"""
MEUBLES = """
-- Mobilier : ServerStorage.MobilierAureval (tools/studio/villes/aureval_meubles.luau).
local meubles = assert(SS:FindFirstChild("MobilierAureval"), "MobilierAureval absente")
local mob = dossier("aur_mobilier")
rapport[#rapport + 1] = lire([[
@MEUBLES@
]], function(v)
	local source = meubles:FindFirstChild(v[1])
	if not source then
		absents[v[1]] = true
		return
	end
	local c = source:Clone()
	c:PivotTo(CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0))
	c.LevelOfDetail, c.Parent = Enum.ModelLevelOfDetail.SLIM, mob
end) .. " meubles"
"""
ARBRES = """
-- Arbres : bibliothèque des lots aur_ ; feuillage traversable, un tronc solide.
local arbres = dossier("aur_arbres")
local modeles = SS:FindFirstChild("ModelesAur")
rapport[#rapport + 1] = lire([[
@ARBRES@
]], function(v)
	local source = modeles and modeles:FindFirstChild(v[1])
	if not source then
		absents[v[1]] = true
		return
	end
	local x, y, z, ech = tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[6])
	local m = source:Clone()
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			q.Anchored, q.CanCollide = true, false
		end
	end
	m.WorldPivot = CFrame.identity
	m:ScaleTo(ech)
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0))
	m.Parent = arbres
	local t = Instance.new("Part")
	t.Name, t.Shape, t.Anchored, t.Transparency, t.CastShadow = "aur_tronc", Enum.PartType.Cylinder, true, 1, false
	t.Size = Vector3.new(8 * ech, 2.4, 2.4)
	t.CFrame = CFrame.new(x, y + 4 * ech, z) * CFrame.Angles(0, 0, math.rad(90))
	t.Parent = m
end) .. " arbres"
"""
PIECES = """
-- Rues, places, chemins, socles, marches : « style x y z sx sy sz lacet pente devers ».
local STYLES = {
	Rue = { Color3.fromRGB(150, 142, 130), Enum.Material.Cobblestone, false },
	Ruelle = { Color3.fromRGB(126, 112, 94), Enum.Material.Ground, false },
	Chemin = { Color3.fromRGB(140, 120, 94), Enum.Material.Ground, false },
	Piste = { Color3.fromRGB(176, 148, 108), Enum.Material.Sand, false },
	Place = { Color3.fromRGB(178, 170, 154), Enum.Material.Cobblestone, false },
	Marche = { Color3.fromRGB(160, 152, 138), Enum.Material.Slate, true },
	Socle = { Color3.fromRGB(140, 132, 118), Enum.Material.Slate, true },
	Estrade = { Color3.fromRGB(232, 227, 218), Enum.Material.Marble, true },
	Portail = { Color3.fromRGB(96, 190, 236), Enum.Material.Neon, true },
	Mat = { Color3.fromRGB(244, 200, 112), Enum.Material.Metal, true },
	Banniere = { Color3.fromRGB(30, 58, 122), Enum.Material.Fabric, false },
}
local ouvrages = dossier("aur_ouvrages")
rapport[#rapport + 1] = lire([[
@PIECES@
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 10 do
		n[i] = tonumber(v[i])
	end
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size = "aur_" .. v[1], true, Vector3.new(n[5], n[6], n[7])
	p.CFrame = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, math.rad(n[10]))
	p.Color, p.Material, p.CanCollide = s[1], s[2], s[3]
	p.CanTouch, p.CanQuery, p.CastShadow = false, s[3], s[3]
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = ouvrages
end) .. " pièces"
"""
GRANDS = """
-- Portes, muraille, Halle des Échos, corps de garde, bureau : « modèle x y z lacet » (façade +Z à 0°).
local Poseur = SS._Outils_carte.Poseur
rapport[#rapport + 1] = require(Poseur:Clone())({ dossier = "Aureval.aur_@CLE@", bib = "ModelesAur", poses = [[
@GRANDS@
]] })
"""
REPERES = """
-- Repères invisibles : services, habitants, histoire, ascenseur des guildes.
local reperes = dossier("aur_reperes")
lire([[
@REPERES@
]], function(v)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.Transparency = v[1], true, Vector3.one, 1
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Position, p.Parent = Vector3.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])), reperes
end)
"""
FIN = """
for n in absents do
	rapport[#rapport + 1] = "absent : " .. n
end
return table.concat(rapport, " ; ")
"""


def ecrire(quartiers, batis, grands, pieces, meubles, arbres, rep, chemins):
    for f in DOSSIER.glob("poser_*.luau"):
        f.unlink()  # fichiers écrits par ce script seul
    for cle in list(quartiers) + ["commun", "tour"]:
        t = ENTETE
        b = [f"{x['modele']} {x['x']} {x['y']} {x['z']} {x['yaw']}" for x in batis if x["quartier"] == cle]
        if b:
            t += IMMEUBLES.replace("@BATIS@", "\n".join(b))
        if pieces.get(cle):
            t += PIECES.replace("@PIECES@", "\n".join(pieces[cle]))
        if meubles.get(cle):
            t += MEUBLES.replace("@MEUBLES@", "\n".join(f"{n} {x:.1f} {y:.2f} {z:.1f} {a:.0f}" for n, x, y, z, a in meubles[cle]))
        if arbres.get(cle):
            t += ARBRES.replace("@ARBRES@", "\n".join(f"{n} {x:.1f} {y:.2f} {z:.1f} {a} {e}" for n, x, y, z, a, e in arbres[cle]))
        if cle == "commun":
            t += GRANDS.replace("@GRANDS@", "\n".join(
                f"{n} {x} {z} {a} y={y} sol=garder cle=aur_{k}" for k, (d, n, x, y, z, a) in enumerate(grands)))
            t += REPERES.replace("@REPERES@", "\n".join(f"{n} {x:.1f} {y:.1f} {z:.1f}" for n, x, y, z in rep))
        (DOSSIER / f"poser_{cle}.luau").write_text((t + FIN).replace("@CLE@", cle), "utf-8")
    plan = {"ville": "aureval", "prefixe": "aur_",
            "quartiers": {c: {"nom": q["nom"], "place": q["place"], "neuf": q["neuf"],
                              "rues": [{"nom": r["nom"], "largeur": r["largeur"],
                                        "axe": [[round(float(a), 1), round(float(b), 1)] for a, b in r["axe"]]}
                                       for r in q["rues"]] if q["neuf"] else "voir art/export/envoi/aureval/plan_" + c + ".json"}
                          for c, q in quartiers.items()},
            "batiments": [[b["quartier"], b["modele"], b["x"], b["y"], b["z"], b["yaw"]] for b in batis],
            "grands": grands, "chemins": [[a, b if isinstance(b, str) else "carrefour", [[int(x), int(z)] for x, z in p]]
                                          for a, b, p in chemins]}
    (DOSSIER / "pose.json").write_text(json.dumps(plan, ensure_ascii=False, separators=(",", ":")), "utf-8")


def dessiner(sol, traces, quartiers, batis, grands, chemins, points):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(19, 18))
    ax.imshow(sol.h, extent=(X0, X1, Z1, Z0), cmap="gist_earth", vmin=0, vmax=300, alpha=0.75)
    ax.imshow(np.ma.masked_where(~sol.e, sol.h), extent=(X0, X1, Z1, Z0), cmap="Blues_r", vmin=0, vmax=120)
    for _, p in traces:
        ax.plot(p[:, 0], p[:, 1], color="#5a3a1a", lw=1.6)
    for r in BIBLIO:
        ax.add_patch(plt.Polygon(r.coins(), fill=False, ec="#7a4fa3", lw=1.5, ls="--"))
    ax.text(700, -2600, "Grande Bibliothèque\n(place réservée, non posée)", ha="center", color="#4a2a73", fontsize=11)
    for cle, q in quartiers.items():
        for r in q["rues"]:
            if len(r["axe"]) > 1:
                p = np.array(r["axe"])
                ax.plot(p[:, 0], p[:, 1], color="#f2ead8", lw=1.1)
        x, z = q["place"][1:3] if q["place"] else q["centre"]
        ax.text(x, z - 130, q["nom"] if q["neuf"] else cle.replace("_", " "), ha="center", fontsize=10, color="w",
                bbox=dict(boxstyle="round,pad=0.2", fc="#000000aa", lw=0), zorder=9)
    for a, b, pts in chemins:
        p = np.array(pts)
        ax.plot(p[:, 0], p[:, 1], color="#ffd23a", lw=1.2, ls="--", zorder=5)
    for b in batis:
        ax.add_patch(plt.Polygon(b["rect"].coins(), color="#b5522f" if quartiers[b["quartier"]]["neuf"] else "#46566b", lw=0, zorder=6))
    for d, n, x, y, z, a in grands:
        if n.endswith("_bas") or n.startswith("muraille") or n in ("halle_des_echos", "corps_de_garde_aureval", "bureau_inscription"):
            w = 128 if n.endswith("_bas") else 48 if n.startswith("muraille") else 99 if n.startswith("halle") else 44
            h_ = 62 if n.endswith("_bas") else 19 if n.startswith("muraille") else 69 if n.startswith("halle") else 38
            ax.add_patch(plt.Polygon(bm.rect_local(x, z, a, -w / 2, w / 2, -h_ / 2, h_ / 2).coins(), color="k", zorder=8))
    for nom, (x, z) in points.items():
        ax.plot(x, z, "*", color="#00e000", ms=7, mec="k", zorder=10)
    ax.set_xlim(X0, X1)
    ax.set_ylim(Z1, Z0)
    ax.set_title("Auréval (nord en haut). Gris bleu : immeubles des plans de Studio, rassis ; rouille : sept quartiers neufs ; "
                 "noir : portes, muraille, halle ; jaune : chemins ajoutés ; brun : routes ; étoiles : services et histoire")
    f.savefig(IMAGE, dpi=80, bbox_inches="tight")


if __name__ == "__main__":
    main()
