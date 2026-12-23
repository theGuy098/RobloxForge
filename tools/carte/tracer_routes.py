"""Trace le lit des routes du continent à partir de leur tracé officiel.

Entrées : docs/refonte/donnees/carte_orrevane.json (points de passage), simulations/carte/sortie/hauteur.npy,
          docs/carte/rivieres.json, lacs.json. Sortie : docs/carte/routes.json (studs du jeu), lu par exporter_grille.py.
Le tracé officiel donne une suite de points tous les kilomètres. Entre eux, la route cherche son chemin : elle évite
les pentes et longe l'eau au lieu d'y entrer, sans s'éloigner de plus de 420 studs. Puis elle est adoucie, et son
profil est limité à une pente praticable à cheval. Déterministe.

La Montée des Pèlerins (LACETS) se trace autrement : 2 000 studs de dénivelé sur 2 700 de distance. La recherche tient
compte du cap, chaque demi-tour coûte : elle dessine donc de longs lacets, taillés dans la roche.

Usage : python tools/carte/tracer_routes.py           (tout retracer : le Val d'Aube, déjà sculpté, bougerait)
        python tools/carte/tracer_routes.py --suite   (garde les routes existantes, remet leur altitude sur le relief
                                                       hors du Val d'Aube, retrace les lacets)
"""
import heapq
import json
import math
import os
import sys

import numpy as np
from scipy import ndimage as ndi

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
JEU, E = 0.5, 33000.0
H = np.load(os.path.join(RACINE, "simulations", "carte", "sortie", "hauteur.npy")).astype(float) * JEU
CASE = 2 * E / (H.shape[0] - 1)
OFFICIEL = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
RIVIERES = {k: np.column_stack([np.array(v["points"]), np.array(v["largeurs"])]) * JEU
            for k, v in json.load(open(os.path.join(RACINE, "docs", "carte", "rivieres.json"), encoding="utf-8")).items()}

LACS = json.load(open(os.path.join(RACINE, "docs", "carte", "lacs.json"), encoding="utf-8")).values()

PAS = 12.0        # maille de recherche (studs)
COULOIR = 420.0   # écart maximal au tracé officiel (studs)
RIVE = 30.0       # distance gardée entre la route et l'eau (studs)
PENTE = 0.16      # pente maximale du profil : un cheval la monte au trot
# route : (type, largeur, points imposés). Types et largeurs : REFONTE_CARTE §7.7.
ROUTES = {
    "route_de_la_farine": ("principale", 20.0, []),
    "route_du_festival": ("secondaire", 13.0, []),
    "route_du_midi": ("secondaire", 12.0, []),  # longe le fleuve, à portée du Pont-Cassé de l'Aube
    "route_des_roseaux": ("secondaire", 12.0, []),
    "route_des_caravanes": ("principale", 20.0, []),
}
# Bretelle vers la porte sud d'Auréval : la carte officielle ne la relie à aucune route.
BRETELLES = {"porte_sud": ("principale", 18.0, "route_de_la_farine", (-2030.0, 2350.0), [(-1500.0, 2330.0), (-700.0, 2200.0)])}


# route : (type, largeur, pente maximale, écart permis au tracé, maille, coût d'un demi-tour en studs)
LACETS = {"montee_des_pelerins": ("sentier", 9.0, 0.25, 520.0, 20.0, 420.0)}
VAL = (-4900.0, 1748.0, 1652.0, 9152.0)  # déjà sculpté dans la place : aucune route n'y bouge


def hauteur(x, z):
    return ndi.map_coordinates(H, [(np.asarray(z) + E) / CASE, (np.asarray(x) + E) / CASE], order=1, mode="nearest")


def distance_eau(x, z):
    """Distance à la rive la plus proche (négative dans l'eau) et altitude de la surface."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    best, niveau = np.full(x.shape, 1e9), np.zeros(x.shape)
    if x.ndim == 1 and x.size > 4000:  # nuage de points : par paquets, pour ne visiter que les rivières voisines
        for k in range(0, x.size, 4000):
            best[k:k + 4000], niveau[k:k + 4000] = distance_eau(x[k:k + 4000], z[k:k + 4000])
        return best, niveau
    for p in RIVIERES.values():
        proche = (p[:, 0] > np.min(x) - 400) & (p[:, 0] < np.max(x) + 400) & (p[:, 1] > np.min(z) - 400) & (p[:, 1] < np.max(z) + 400)
        for i in np.where(proche[:-1])[0]:
            (ax, az, ay, aw), (bx, bz, by, bw) = p[i], p[i + 1]
            ux, uz = bx - ax, bz - az
            t = np.clip(((x - ax) * ux + (z - az) * uz) / max(ux * ux + uz * uz, 1e-6), 0, 1)
            d = np.hypot(x - ax - ux * t, z - az - uz * t) - (aw + (bw - aw) * t) / 2
            m = d < best
            best, niveau = np.where(m, d, best), np.where(m, ay + (by - ay) * t - 1.0, niveau)
    for lac in LACS:
        d = np.hypot(x - lac["c"][0] * JEU, z - lac["c"][1] * JEU) - lac["r"] * JEU - 20.0  # 20 : rives irrégulières
        m = d < best
        best, niveau = np.where(m, d, best), np.where(m, lac["niveau"] * JEU, niveau)
    return best, niveau


def distance_ligne(x, z, pts):
    best = np.full(np.shape(x), 1e9)
    for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
        ux, uz = bx - ax, bz - az
        t = np.clip(((x - ax) * ux + (z - az) * uz) / max(ux * ux + uz * uz, 1e-6), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - ux * t, z - az - uz * t))
    return best


VOISINS = [(a, b) for a in range(-2, 3) for b in range(-2, 3) if (a, b) != (0, 0) and math.gcd(a, b) == 1]


def chercher(a, b, officiel):
    """Chemin le moins coûteux de a à b : longueur, pente, eau et écart au tracé officiel."""
    marge = COULOIR + 60
    x0, x1 = min(a[0], b[0], *officiel[:, 0]) - marge, max(a[0], b[0], *officiel[:, 0]) + marge
    z0, z1 = min(a[1], b[1], *officiel[:, 1]) - marge, max(a[1], b[1], *officiel[:, 1]) + marge
    X, Z = np.meshgrid(np.arange(x0, x1, PAS), np.arange(z0, z1, PAS))
    # Écart au tracé, tronçon par tronçon, dans sa seule boîte : le rectangle entier est surtout vide.
    ecart = np.full(X.shape, 1e9)
    for p, q in zip(officiel[:-1], officiel[1:]):
        j = np.clip([(min(p[0], q[0]) - marge - x0) / PAS, (max(p[0], q[0]) + marge - x0) / PAS + 1], 0, X.shape[1]).astype(int)
        i = np.clip([(min(p[1], q[1]) - marge - z0) / PAS, (max(p[1], q[1]) + marge - z0) / PAS + 1], 0, X.shape[0]).astype(int)
        b_ = np.s_[i[0]:i[1], j[0]:j[1]]
        ecart[b_] = np.minimum(ecart[b_], distance_ligne(X[b_], Z[b_], np.array([p, q])))
    dans = ecart <= COULOIR
    h, eau = np.zeros(X.shape), np.full(X.shape, 1e9)
    h[dans] = hauteur(X[dans], Z[dans])
    eau[dans] = distance_eau(X[dans], Z[dans])[0]
    poids = 1 + 1.2 * (ecart / COULOIR) ** 2
    poids = np.where(eau < RIVE, poids + 5 * (1 - np.clip(eau, 0, RIVE) / RIVE), poids)
    poids = np.where(eau < 0, 14.0, poids)
    ferme = ecart > COULOIR
    dep, arr = [(int(round((p[1] - z0) / PAS)), int(round((p[0] - x0) / PAS))) for p in (a, b)]
    cout, venu, tas = {dep: 0.0}, {}, [(0.0, dep)]
    while tas:
        c, n = heapq.heappop(tas)
        if n == arr:
            break
        if c > cout[n]:
            continue
        for di, dj in VOISINS:
            m = (n[0] + di, n[1] + dj)
            if not (0 <= m[0] < X.shape[0] and 0 <= m[1] < X.shape[1]) or ferme[m]:
                continue
            long_ = PAS * math.hypot(di, dj)
            pente = abs(h[m] - h[n]) / long_ if eau[m] > 0 and eau[n] > 0 else 0.0
            c2 = c + long_ * (0.5 * (poids[m] + poids[n]) + 9 * (pente / PENTE) ** 2 * 0.25 + (40 * (pente - 0.35) if pente > 0.35 else 0))
            if c2 < cout.get(m, 1e18):
                cout[m], venu[m] = c2, n
                heapq.heappush(tas, (c2, m))
    if arr not in cout:
        raise SystemExit(f"aucun chemin de {a} à {b}")
    chemin = [arr]
    while chemin[-1] != dep:
        chemin.append(venu[chemin[-1]])
    return np.array([(x0 + j * PAS, z0 + i * PAS) for i, j in chemin[::-1]])


def lacets(officiel, pente, couloir, pas, virage):
    """Chemin en lacets : état = (case, cap). Une pente au-delà de la limite se paie en remblai ou en tranchée."""
    marge = couloir + 60
    x0, z0 = officiel.min(axis=0) - marge
    x1, z1 = officiel.max(axis=0) + marge
    X, Z = np.meshgrid(np.arange(x0, x1, pas), np.arange(z0, z1, pas))
    ecart = distance_ligne(X, Z, officiel)
    h = hauteur(X, Z)
    dep, arr = [(int(round((p[1] - z0) / pas)), int(round((p[0] - x0) / pas))) for p in (officiel[0], officiel[-1])]
    caps = [math.atan2(a, b) for a, b in VOISINS]
    longs = [pas * math.hypot(a, b) for a, b in VOISINS]
    tour = [[virage * (abs(math.remainder(a - b, 2 * math.pi)) / math.pi) ** 1.5 for b in caps] for a in caps]
    cout, venu, tas = {(dep, 0): 0.0}, {}, [(0.0, dep, 0)]
    fin = None
    while tas:
        c, n, k = heapq.heappop(tas)
        if n == arr:
            fin = (n, k)
            break
        if c > cout[(n, k)]:
            continue
        for q, (di, dj) in enumerate(VOISINS):
            m = (n[0] + di, n[1] + dj)
            if not (0 <= m[0] < X.shape[0] and 0 <= m[1] < X.shape[1]) or ecart[m] > couloir:
                continue
            raide = abs(h[m] - h[n]) / longs[q] / pente
            c2 = c + longs[q] * (1 + 0.6 * raide ** 2 + 14 * max(0.0, raide - 0.95)) + (tour[k][q] if n != dep else 0)
            if c2 < cout.get((m, q), 1e18):
                cout[(m, q)], venu[(m, q)] = c2, (n, k)
                heapq.heappush(tas, (c2, m, q))
    chemin = [fin]
    while chemin[-1] in venu:
        chemin.append(venu[chemin[-1]])
    p = np.array([(x0 + j * pas, z0 + i * pas) for (i, j), _ in chemin[::-1]])
    p[0], p[-1] = officiel[0], officiel[-1]
    q = egaliser(p, 8.0)
    q = np.column_stack([ndi.gaussian_filter1d(q[:, k], 3.0, mode="nearest") for k in (0, 1)])
    return egaliser(q, 14.0)


def egaliser(p, pas):
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    t = np.linspace(0, s[-1], max(3, int(s[-1] / pas) + 1))
    return np.column_stack([np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])])


def adoucir(p, graine):
    """Courbes amples, puis un léger serpentement : aucune portion droite de plus de cent studs."""
    p = egaliser(p, 10.0)
    debut, fin = p[0].copy(), p[-1].copy()
    q = np.column_stack([ndi.gaussian_filter1d(p[:, k], 6, mode="nearest") for k in (0, 1)])
    tang = np.gradient(q, axis=0)
    tang /= np.maximum(np.hypot(*tang.T)[:, None], 1e-6)
    s = np.arange(len(q)) * 10.0
    rng = np.random.default_rng(graine)
    f = rng.uniform(0, 6.28, 3)
    onde = 7 * np.sin(s / 61 + f[0]) + 5 * np.sin(s / 37 + f[1]) + 3 * np.sin(s / 23 + f[2])
    bout = np.minimum(1, np.minimum(s, s[-1] - s) / 120)
    eau, _ = distance_eau(q[:, 0], q[:, 1])
    onde *= bout * np.clip((eau - 20) / 40, 0, 1)
    q += np.column_stack([-tang[:, 1], tang[:, 0]]) * onde[:, None]
    w = np.minimum(1, np.minimum(s, s[-1] - s) / 60)[:, None]
    ligne = np.where((s < s[-1] / 2)[:, None], debut, fin)
    return egaliser(q * w + ligne * (1 - w), 14.0)


def profil(p, autres, PENTE=PENTE):
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    h = ndi.gaussian_filter1d(hauteur(p[:, 0], p[:, 1]), 3, mode="nearest")
    eau, niveau = distance_eau(p[:, 0], p[:, 1])
    h = np.where(eau < 25, np.maximum(h, niveau + 4.0), h)
    h = np.where(eau < 60, np.maximum(h, niveau + 2.5), h)  # jamais sous le niveau de la rivière qu'on longe
    d = np.abs(s[:, None] - s[None, :])
    y = 0.5 * ((h[None, :] + PENTE * d).min(axis=1) + (h[None, :] - PENTE * d).max(axis=1))
    y = ndi.gaussian_filter1d(y, 2.5, mode="nearest")
    besoin = np.where(eau < 50, niveau + 2.2, -1e9)
    y = np.maximum(y, (besoin[None, :] - PENTE * d).max(axis=1))  # rampe douce jusqu'au niveau des berges
    # Rejoindre une route déjà tracée à son altitude, sans marche.
    for q in autres:
        dist = np.hypot(p[:, None, 0] - q[None, :, 0], p[:, None, 1] - q[None, :, 1])
        k, m = dist.argmin(axis=1), dist.min(axis=1)
        i = np.where(m < 80)[0]
        if i.size:
            voisin = i[np.abs(s[:, None] - s[None, i]).argmin(axis=1)]
            recul = np.exp(-((s - s[voisin]) / 200.0) ** 2)  # l'écart s'efface au-delà du tronçon commun
            y = y + ndi.gaussian_filter1d((q[k[voisin], 2] - y[voisin]) * recul, 1.5, mode="nearest")
    return y, s, eau


def suite():
    """Garde le tracé des routes existantes ; hors du Val d'Aube, leur altitude suit le nouveau relief."""
    chemin = os.path.join(RACINE, "docs", "carte", "routes.json")
    sortie = json.load(open(chemin, encoding="utf-8"))
    for nom, r in sortie.items():
        if nom in LACETS:
            continue
        p = np.array(r["points"])
        d = np.maximum(np.maximum(VAL[0] - p[:, 0], p[:, 0] - VAL[1]), np.maximum(VAL[2] - p[:, 1], p[:, 1] - VAL[3]))
        neuf = profil(p[:, :2], [])[0]
        t = np.clip((d - 400) / 800, 0, 1)
        y = p[:, 2] + (neuf - p[:, 2]) * t * t * (3 - 2 * t)
        print(f"{nom:20} altitude reprise sur {int((np.abs(y - p[:, 2]) > 0.3).sum())} points sur {len(p)}, écart max {np.abs(y - p[:, 2]).max():.1f}")
        r["points"] = [[a, b, c if w == 0 else round(float(v), 2)] for (a, b, c), v, w in zip(r["points"], y, t)]
    for nom, (genre, large, pente, couloir, pas, virage) in LACETS.items():
        officiel = np.array(next(r for r in OFFICIEL["routes"] if r["id"] == nom)["points"], float)
        p = lacets(officiel, pente, couloir, pas, virage)
        y, s, _ = profil(p, [], pente)
        base = hauteur(p[:, 0], p[:, 1])
        q = np.abs(np.diff(y)) / np.diff(s)
        print(f"{nom:20} {s[-1]:.0f} studs (officiel {np.hypot(*np.diff(officiel, axis=0).T).sum():.0f}), pente max {q.max():.2f}, tranchée {np.max(base - y):.0f}, remblai {np.max(y - base):.0f}")
        sortie[nom] = {"type": genre, "largeur": large, "longueur": round(float(s[-1])), "ponts": [],
                       "points": [[round(float(a), 1), round(float(b), 1), round(float(c), 2)] for (a, b), c in zip(p, y)]}
    json.dump(sortie, open(chemin, "w", encoding="utf-8"), ensure_ascii=False)


def main():
    sortie, autres = {}, []
    travaux = []
    for r in OFFICIEL["routes"]:
        if r["id"] in ROUTES:
            travaux.append((r["id"], *ROUTES[r["id"]], np.array(r["points"], float)))
    travaux.sort(key=lambda t: list(ROUTES).index(t[0]))
    for nom, (genre, large, mere, pres, suite) in BRETELLES.items():
        travaux.append((nom, genre, large, [], (mere, pres, suite)))
    for rang, (nom, genre, large, vias, pts) in enumerate(travaux):
        if isinstance(pts, tuple):
            q = np.array(sortie[pts[0]]["points"])
            pts = np.array([q[np.hypot(q[:, 0] - pts[1][0], q[:, 1] - pts[1][1]).argmin(), :2], *pts[2]])
        etapes = [pts[0], *[np.array(v) for v in vias], pts[-1]]
        troncons = []
        for a, b in zip(etapes[:-1], etapes[1:]):
            troncons.append(chercher(a, b, pts))
        p = adoucir(np.vstack(troncons), 100 + rang)
        y, s, eau = profil(p, autres)
        pente = np.abs(np.diff(y)) / np.diff(s)
        base = hauteur(p[:, 0], p[:, 1])
        ponts, dedans = [], np.where(eau < 0)[0]
        for g in np.split(dedans, np.where(np.diff(dedans) > 3)[0] + 1):
            if g.size:
                m = g[len(g) // 2]
                ponts.append({"x": round(float(p[m, 0])), "z": round(float(p[m, 1])), "y": round(float(y[m]), 1), "portee": round(float(s[g[-1]] - s[g[0]]) + 14)})
        sortie[nom] = {"type": genre, "largeur": large, "longueur": round(float(s[-1])), "ponts": ponts,
                       "points": [[round(float(a), 1), round(float(b), 1), round(float(c), 2)] for (a, b), c in zip(p, y)]}
        autres.append(np.column_stack([p, y]))
        print(f"{nom:20} {genre:10} {s[-1]:7.0f} studs, pente max {pente.max():.2f}, moyenne {pente.mean():.3f}, déblai max {np.max(base - y):.0f}, "
              f"remblai max {np.max(y - base):.0f}, écart au tracé {distance_ligne(p[:, 0], p[:, 1], pts).max():.0f}, ponts {[(q['x'], q['z'], q['portee']) for q in ponts]}")
    json.dump(sortie, open(os.path.join(RACINE, "docs", "carte", "routes.json"), "w", encoding="utf-8"), ensure_ascii=False)


if __name__ == "__main__":
    suite() if "--suite" in sys.argv else main()
