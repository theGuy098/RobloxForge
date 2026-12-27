"""Trace le lit des 18 routes du continent à partir de leur tracé officiel.

Entrées : docs/refonte/donnees/carte_orrevane.json (points de passage), simulations/carte/sortie/hauteur.npy,
          simulations/carte/routes_figees.json (tracés déjà sculptés au Val d'Aube), docs/carte/rivieres.json, lacs.json.
Sorties : docs/carte/routes.json (studs du jeu), lu par exporter_grille.py ; hauteur.npy, dont les abords des routes
          sont adoucis : une route passe dans un vallon ou sur une croupe, jamais dans une tranchée.
Le tracé officiel donne une suite de points tous les kilomètres. Entre eux, la route cherche son chemin : elle évite
les pentes et longe l'eau au lieu d'y entrer, sans s'éloigner de plus de 420 studs. Puis elle est adoucie, et son
profil est limité à une pente praticable à cheval. Déterministe.

Au Val d'Aube (déjà sculpté dans la place), les points viennent de routes_figees.json et ne bougent jamais.
La Montée des Pèlerins (LACETS) se trace autrement : retouches.py taille un versant, qu'elle gravit en longs lacets.

Usage : dans la chaîne tools/carte/chaine.py, juste après relief.py (jamais seul : les abords s'ajouteraient).
"""
import heapq
import json
import math
import multiprocessing
import os

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

from exporter_grille import reduire_route

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
JEU, E = 0.5, 33000.0
HAUTEUR = os.path.join(RACINE, "simulations", "carte", "sortie", "hauteur.npy")
H = np.load(HAUTEUR).astype(float) * JEU
FIGEES = json.load(open(os.path.join(RACINE, "simulations", "carte", "routes_figees.json"), encoding="utf-8"))
CASE = 2 * E / (H.shape[0] - 1)
OFFICIEL = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
RIVIERES = {k: np.column_stack([np.array(v["points"]), np.array(v["largeurs"])]) * JEU
            for k, v in json.load(open(os.path.join(RACINE, "docs", "carte", "rivieres.json"), encoding="utf-8")).items()}

LACS = json.load(open(os.path.join(RACINE, "docs", "carte", "lacs.json"), encoding="utf-8")).values()

PAS = 12.0        # maille de recherche (studs)
COULOIR = 420.0   # écart maximal au tracé officiel (studs)
RIVE = 30.0       # distance gardée entre la route et l'eau (studs)
PORTEE_ABORDS, PENTE_ABORDS = 520.0, 0.62  # largeur de pays adoucie de part et d'autre (studs), pente des vallons
PENTE = 0.16      # pente maximale du profil : un cheval la monte au trot
# route : (type, largeur). Types et largeurs : REFONTE_CARTE §7.7. Dans l'ordre : une route qui en croise une autre
# la rejoint à l'altitude de la première tracée.
ROUTES = {
    "route_de_la_farine": ("principale", 20.0),
    "route_du_festival": ("secondaire", 13.0),
    "porte_sud": ("principale", 18.0),  # bretelle vers Auréval, entièrement figée
    "route_du_midi": ("secondaire", 12.0),
    "route_des_roseaux": ("secondaire", 12.0),
    "route_des_caravanes": ("principale", 20.0),
    "route_de_la_sylve": ("principale", 20.0),
    "route_de_l_ouest": ("principale", 20.0),
    "route_de_l_est": ("principale", 20.0),
    "corniche_des_brisants": ("secondaire", 12.0),
    "route_du_sel": ("secondaire", 12.0),
    "piste_du_sel_brule": ("secondaire", 10.0),
    "piste_du_mirage": ("secondaire", 10.0),
    "route_du_gel": ("secondaire", 12.0),
    "route_de_braise": ("secondaire", 12.0),
    "route_du_fer": ("secondaire", 12.0),
    "route_des_racines": ("secondaire", 10.0),
    "sentier_du_dernier_feu": ("sentier", 6.0),
}
# route : (type, largeur, pente des lacets, points du tracé officiel au pied et au sommet du versant)
LACETS = {"montee_des_pelerins": ("sentier", 9.0, 0.22, 4, 6)}
MARGE_PENTE = 1.15  # le profil fini peut dépasser d'autant la pente visée : il colle alors au terrain
VAL = (-4900.0, 1748.0, 1652.0, 9152.0)  # déjà sculpté dans la place : aucune route n'y bouge
MARGE_VAL = 120.0  # portée d'une route sur le sol (talus compris) : les tracés figés débordent d'autant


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


def lacets(officiel, pente, pied, sommet):
    """Approche ordinaire jusqu'au pied, puis zigzag à pente constante sur le versant taillé par relief.py."""
    v = json.load(open(os.path.join(RACINE, "docs", "carte", "versant_pelerins.json"), encoding="utf-8"))
    bas, haut, demi = np.array(v["bas"]), np.array(v["haut"]), v["demi"]
    axe = haut[:2] - bas[:2]
    longue = np.hypot(*axe)
    axe /= longue
    cote = np.array([-axe[1], axe[0]])
    denivele = haut[2] - bas[2]
    # Un bras traverse 2 x demi ; le nombre de bras se déduit de la pente voulue.
    bras = int(round(math.sqrt((denivele / pente) ** 2 - longue ** 2) / (2 * demi)))
    bords = [bas[:2]]
    for k in range(bras):
        # Premier et dernier demi-bras : du centre au bord, du bord au centre.
        t = (k + 0.5) / bras
        bords.append(bas[:2] + axe * longue * t + cote * demi * (1 if k % 2 == 0 else -1))
    bords.append(haut[:2])
    p = egaliser(np.array(bords), 8.0)
    s = np.arange(len(p)) * 8.0
    p = p + np.outer(7 * np.sin(s / 83.0) + 4 * np.sin(s / 41.0), axe)  # aucun bras n'est tiré à la règle
    p = np.column_stack([ndi.gaussian_filter1d(p[:, k], 3.5, mode="nearest") for k in (0, 1)])
    def relier(points):
        return adoucir(np.vstack([chercher(a, b, np.array([a, b])) for a, b in zip(points[:-1], points[1:])]), 7)
    debut = relier(np.vstack([officiel[:pied + 1], bas[:2]]) if np.hypot(*(officiel[pied] - bas[:2])) > 30 else officiel[:pied + 1])
    fin = relier(np.vstack([haut[:2], officiel[sommet:]]))
    return egaliser(egaliser(np.vstack([debut[:-1], p, fin[1:]]), 14.0), 14.0)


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


def profil(p, autres, pente_max=PENTE, attaches=()):
    """Altitude du sol fini. attaches : (indice, altitude) imposées, là où la route touche un tronçon figé."""
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    h = ndi.gaussian_filter1d(hauteur(p[:, 0], p[:, 1]), 3, mode="nearest")
    eau, niveau = distance_eau(p[:, 0], p[:, 1])
    h = np.where(eau < 25, np.maximum(h, niveau + 4.0), h)
    h = np.where(eau < 60, np.maximum(h, niveau + 2.5), h)  # jamais sous le niveau de la rivière qu'on longe
    d = pente_max * np.abs(s[:, None] - s[None, :])
    y = 0.5 * ((h[None, :] + d).min(axis=1) + (h[None, :] - d).max(axis=1))
    y = ndi.gaussian_filter1d(y, 2.5, mode="nearest")
    y = 0.5 * ((y[None, :] + d).min(axis=1) + (y[None, :] - d).max(axis=1))  # le lissage a pu raidir un virage serré
    besoin = np.where(eau < 50, niveau + 2.2, -1e9)
    y = np.maximum(y, (besoin[None, :] - d).max(axis=1))  # rampe douce jusqu'au niveau des berges
    # Rejoindre une route déjà tracée à son altitude, sans marche : une borne de pente autour de chaque contact.
    pins = []
    for q in autres:
        ecart, k = cKDTree(q[:, :2]).query(p)
        pins += [(ecart[i], i, q[k[i], 2]) for i in np.flatnonzero(ecart < 45)]
    for _, i, v in sorted(pins, reverse=True):  # le contact le plus serré a le dernier mot
        y = np.clip(y, v - d[i], v + d[i])
    if pins:  # sur le tronçon commun, exactement la même altitude ; l'écart restant s'efface en 200 studs
        proche = {}
        for e, i, v in sorted(pins, reverse=True):
            proche[i] = v
        i = np.array(sorted(proche))
        reste = np.array([proche[j] for j in i]) - y[i]
        m = np.abs(s[:, None] - s[None, i]).argmin(axis=1)
        y = y + reste[m] * np.exp(-((s - s[i[m]]) / 130.0) ** 2)
        y = 0.5 * ((y[None, :] + d).min(axis=1) + (y[None, :] - d).max(axis=1))
    for i, v in attaches:
        y = np.clip(y, v - d[i], v + d[i])
    return y, s, eau


def dans_val(p, marge):
    return (p[:, 0] > VAL[0] - marge) & (p[:, 0] < VAL[1] + marge) & (p[:, 1] > VAL[2] - marge) & (p[:, 1] < VAL[3] + marge)


def dessiner(nom, officiel, graine):
    """Tracé en plan d'une route : liste de (points, altitudes figées ou None, tranche utile, attaches)."""
    figee = FIGEES.get(nom)
    if figee is None:
        p = adoucir(chercher(officiel[0], officiel[-1], officiel), graine)
        assert not dans_val(p, 100).any(), f"{nom} traverse le Val d'Aube"
        return [(p, None, slice(None), [])]
    q = np.array(figee["points"])
    garde = dans_val(q, MARGE_VAL)
    # Le tronçon figé s'arrête sur un point du tracé réduit : dans le jeu, sa ligne brisée reste exactement la même.
    noeuds = np.flatnonzero((q[:, None, :] == reduire_route(figee["points"], figee["largeur"])[None, :, :3]).all(axis=2).any(axis=1))
    for k in np.flatnonzero(np.diff(garde.astype(int))):
        if garde[k]:
            garde[k:noeuds[noeuds > k].min(initial=len(q) - 1) + 1] = True
        else:
            garde[noeuds[noeuds <= k].max(initial=0):k + 1] = True
    morceaux = []
    for g in np.split(np.arange(len(q)), np.flatnonzero(np.diff(garde.astype(int))) + 1):
        if garde[g[0]]:
            morceaux.append((q[g, :2], q[g, 2], slice(None), []))
            continue
        a = g[0] - 1 if g[0] > 0 else g[0]
        b = g[-1] + 1 if g[-1] < len(q) - 1 else g[-1]
        guide = q[np.unique([*range(a, b, 35), b]), :2]
        elan = [q[min(a + 6, b), :2]] if a < g[0] else []
        arrivee = [q[max(b - 6, a), :2]] if b > g[-1] else []
        etapes = [q[a, :2], *elan, *arrivee, q[b, :2]]
        t = adoucir(np.vstack([chercher(u, v, guide) for u, v in zip(etapes[:-1], etapes[1:])]), graine)
        if elan:
            t[0] = q[a, :2]  # la recherche arrondit à sa maille : le raccord, lui, est exact
        if arrivee:
            t[-1] = q[b, :2]
        attaches = ([(0, q[a, 2])] if elan else []) + ([(len(t) - 1, q[b, 2])] if arrivee else [])
        morceaux.append((t, None, slice(1 if elan else 0, len(t) - 1 if arrivee else len(t)), attaches))
    return morceaux


def rejoindre(p, autres, tenus):
    """Deux routes à moins d'une largeur de talus n'en font qu'une : la nouvelle prend l'axe de l'ancienne, puis s'en
    écarte en fourche. `tenus` : bouts qui ne bougent pas (raccord à un tronçon figé)."""
    s = np.arange(len(p)) * 14.0
    libre = np.ones(len(p))
    if tenus[0]:
        libre = np.minimum(libre, np.clip(s / 120, 0, 1))
    if tenus[1]:
        libre = np.minimum(libre, np.clip((s[-1] - s) / 120, 0, 1))
    for q in autres:
        fin = egaliser(q[:, :2], 3.0)
        ecart, k = cKDTree(fin).query(p)
        if ecart.min() < 70:
            t = np.clip((70 - ecart) / 40, 0, 1)
            w = (t * t * (3 - 2 * t) * libre)[:, None]
            p = p + (fin[k] - p) * w
    return egaliser(egaliser(p, 14.0), 14.0)


def tracer(morceaux, autres):
    """Altitude du sol fini : tracé (x, z), altitude, masque des points figés."""
    fait = []
    for p, y, utile, attaches in morceaux:
        fige = np.full(len(p), y is not None)
        if y is None:
            n = len(p)
            p = rejoindre(p, autres, (utile.start == 1, utile.stop is not None and utile.stop < n))
            attaches = [(0 if i == 0 else len(p) - 1, v) for i, v in attaches]
            utile = slice(utile.start, len(p) - 1 if utile.stop is not None and utile.stop < n else len(p))
            y = profil(p, autres, attaches=attaches)[0]
            fige = np.zeros(len(p), bool)
        fait.append((p[utile], y[utile], fige[utile]))
    return tuple(np.concatenate([m[k] for m in fait]) for k in range(3))


def abords(sortie):
    """Pays adouci autour des routes : à d studs du bas-côté, le sol ne s'écarte pas de plus de 3 + PENTE_ABORDS x d."""
    n = H.shape[0]
    Z, X = np.meshgrid(np.linspace(-E, E, n), np.linspace(-E, E, n), indexing="ij")
    points = np.vstack([np.column_stack([np.array(r["points"]), np.full(len(r["points"]), r["largeur"] / 2), np.full(len(r["points"]), nom in LACETS)])
                        for nom, r in sortie.items()])
    d, k = cKDTree(points[:, :2]).query(np.column_stack([X.ravel(), Z.ravel()]), distance_upper_bound=PORTEE_ABORDS)
    d, k = d.reshape(n, n), k.reshape(n, n)
    pres = np.isfinite(d) & (H > 0.6) & ~dans_val(np.column_stack([X.ravel(), Z.ravel()]), 200.0).reshape(n, n)
    y, demi, raide = (points[k[pres], c] for c in (2, 3, 4))
    ecart = 3.0 + np.maximum(0, d[pres] - demi - 20.0) * np.where(raide > 0, 1.05, PENTE_ABORDS) + np.maximum(0, d[pres] - 0.6 * PORTEE_ABORDS) * 8.0
    neuf = H.copy()
    neuf[pres] = np.clip(H[pres], y - ecart, y + ecart)
    np.save(HAUTEUR, (neuf / JEU).astype(np.float32))
    print(f"abords : {int((np.abs(neuf - H) > 1).sum())} cases adoucies, au plus {np.abs(neuf - H).max():.0f} studs")


def main():
    # Une fois publiée par figer_villes.py, une route ne bouge plus : la ville et le terrain écrit s'appuient dessus.
    sortie, autres = {k: v for k, v in FIGEES.items() if "reduit" in v}, []
    print(f"{len(sortie)} routes figées reprises telles quelles")
    officiels = {r["id"]: np.array(r["points"], float) for r in OFFICIEL["routes"]}
    equipe = multiprocessing.Pool(5)  # la recherche de chemin prend une minute par route : cinq à la fois
    plans = {nom: equipe.apply_async(dessiner, (nom, officiels.get(nom), 100 + rang)) for rang, nom in enumerate(ROUTES) if "reduit" not in FIGEES.get(nom, {})}
    for nom, (genre, large) in ROUTES.items():
        if "reduit" in FIGEES.get(nom, {}):
            continue
        p, y, fige = tracer(plans[nom].get(), autres)
        ranger(sortie, autres, nom, genre, large, p, y, fige)
    for nom, (genre, large, pente, pied, sommet) in LACETS.items():
        if "reduit" in FIGEES.get(nom, {}):
            continue
        p = rejoindre(lacets(officiels[nom], pente, pied, sommet), autres, (False, False))
        y, _, _ = profil(p, autres, pente * MARGE_PENTE)
        ranger(sortie, autres, nom, genre, large, p, y)
    json.dump(sortie, open(os.path.join(RACINE, "docs", "carte", "routes.json"), "w", encoding="utf-8"), ensure_ascii=False)
    abords(sortie)


def alleger(nom, p, y, fige, large, autres):
    """Tracé réduit pour le jeu, en un ou plusieurs morceaux. Un tronçon figé garde les points de sa réduction d'origine ;
    un tronçon commun avec une route déjà tracée n'est pas répété : une seule chaussée, sans dévers."""
    commun = np.zeros(len(p), bool)
    for q in autres:
        commun |= cKDTree(egaliser(q[:, :2], 3.0)).query(p)[0] < 7
    commun &= ~fige
    commun = ndi.binary_erosion(commun, iterations=2)  # un pas de recouvrement à chaque fourche
    suites = [g for g in np.split(np.arange(len(p)), np.flatnonzero(np.diff(commun.astype(int))) + 1) if not commun[g[0]] and len(g) > 1]
    return [alleger_suite(nom, p[g], y[g], fige[g], large) for g in suites]


def alleger_suite(nom, p, y, fige, large):
    morceaux, tout = [], np.column_stack([p, y])
    ancien = reduire_route(FIGEES[nom]["points"], FIGEES[nom]["largeur"]) if fige.any() else None
    for g in np.split(np.arange(len(p)), np.flatnonzero(np.diff(fige.astype(int))) + 1):
        if fige[g[0]]:
            a, b = (np.flatnonzero((ancien[:, :2] == p[i]).all(axis=1))[0] for i in (g[0], g[-1]))
            morceaux.append(ancien[a:b + 1])
        else:
            morceaux.append(reduire_route(tout[g], large))
    return np.vstack(morceaux)


def ranger(sortie, autres, nom, genre, large, p, y, fige=None):
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    pente, base, eau = np.abs(np.diff(y)) / np.maximum(np.diff(s), 1e-6), hauteur(p[:, 0], p[:, 1]), distance_eau(p[:, 0], p[:, 1])[0]
    ponts, dedans = [], np.flatnonzero(eau < 0)
    for g in np.split(dedans, np.flatnonzero(np.diff(dedans) > 3) + 1):
        if g.size:
            m = g[len(g) // 2]
            ponts.append({"x": round(float(p[m, 0])), "z": round(float(p[m, 1])), "y": round(float(y[m]), 1), "portee": round(float(s[g[-1]] - s[g[0]]) + 14)})
    figee = FIGEES.get(nom)
    if figee:  # les ponts du Val gardent leurs chiffres exacts
        ponts = [q for q in ponts if not dans_val(np.array([[q["x"], q["z"]]], float), 0).any()]
        ponts = [q for q in figee["ponts"] if dans_val(np.array([[q["x"], q["z"]]], float), 0).any()] + ponts
    sortie[nom] = {"type": genre, "largeur": large, "longueur": round(float(s[-1])), "ponts": ponts,
                   "reduit": [[[round(float(a), 2) for a in q] for q in suite] for suite in alleger(nom, p, y, np.zeros(len(p), bool) if fige is None else fige, large, autres)],
                   "points": [[round(float(a), 1), round(float(b), 1), round(float(c), 2)] for (a, b), c in zip(p, y)]}
    autres.append(np.column_stack([p, y]))
    print(f"{nom:24} {genre:10} {s[-1]:7.0f} studs, pente max {pente.max():.2f}, moyenne {pente.mean():.3f}, déblai max {np.max(base - y):.0f}, "
          f"remblai max {np.max(y - base):.0f}, ponts {[(q['x'], q['z'], q['portee']) for q in ponts]}", flush=True)


if __name__ == "__main__":
    main()
