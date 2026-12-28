"""Plan de Vigile-sur-Neige : terrasses qui suivent la pente, rangées de maisons, galeries couvertes, sol enneigé.

    lune run tools/carte/villes/cote_relief.luau -- 4096 7680 -23680 -20096 art/export/envoi/nord/vigile_relief.json
    python tools/carte/villes/nord_plan.py            -> art/export/envoi/nord/vigile.npz, vigile_plan.json et planches

Repère Roblox (x est, z sud). `lacet` en degrés, façade vers +z à 0, vers +x à 90. Rien au hasard : même relief, même plan.
"""
import json
import math
import pathlib
import sys

import contourpy
import matplotlib
import numpy as np
from scipy import ndimage as ndi
from shapely import contains_xy, prepare
from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import substring, unary_union

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

RACINE = pathlib.Path(__file__).resolve().parents[3]
ENVOI, IMAGES = RACINE / "art/export/envoi/nord", RACINE / "docs/captures/ville_nord"
PAS = 4
CENTRE = (5850.0, -21925.0)
Y_PLACE = 97.0
PLACE = box(-74, -62, 74, 60)  # autour du centre : tout le plateau de la place
VUE = 62.0  # studs entre deux maisons du même modèle
MARCHE = 11.0  # studs entre deux terrasses : une volée de 9 et un bout de rampe
RUE, GALERIE, CHASSE = 7.0, 13.2, 19.9  # demi-rue ; axe de la galerie ; front des maisons d'amont (depuis l'axe)
MAISONS = ["vigile_maison_1_foyer", "vigile_maison_2_tisserande", "vigile_maison_4_croupe", "vigile_maison_3_tourelle",
           "vigile_maison_5_en_l", "vigile_maison_6_caves", "vigile_maison_7_doyenne"]
VOLEE, MONTE = 14.0, 9.0  # montee_escalier_volee
# Terrasses : (nom, altitude, rayon depuis le centre de la ville où la rue est tracée, bâtir à l'aval ?)
TERRASSES = [("Rue des Lisières", 119.0, 480, True), ("Rue Haute", 108.0, 480, True), ("Rue des Galeries", 86.0, 520, True),
             ("Rue des Vapeurs", 75.0, 560, False)]
# Parcelles gardées libres pour les modèles demandés à Atelier : nom, largeur, profondeur
# et point visé : auberge au débouché de la Montée, halle en face, écurie à l'entrée de la Route du Gel, forge à l'écart.
RESERVES = [("auberge", 56, 44, (5905, -21830)), ("forge", 50, 40, (6005, -22076)), ("ecurie", 56, 40, (5745, -21570)),
            ("halle", 60, 44, (5975, -21765))]
ENTRE_PORTES = 52.0  # studs : deux bouts à marches, une travée et le passage de la porte
SANS_GALERIE = {"Rue des Vapeurs"}


def lire():
    d = json.loads((ENVOI / "vigile_relief.json").read_text())
    f = (d["d"], d["w"])
    return d, np.array(d["hauteurs"]).reshape(f) / 10.0, np.array(d["eaux"]).reshape(f) / 10.0, np.array(d["sols"]).reshape(f)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    d, H, eau, sols = lire()
    x0, z0 = d["x0"], d["z0"]
    X, Z = x0 + PAS * (np.arange(d["w"]) + 0.5), z0 + PAS * (np.arange(d["d"]) + 0.5)
    emprises = {}
    for m in json.loads((RACINE / "art/export/carte/couronne_confins/manifeste.json").read_text(encoding="utf-8"))["modeles"]:
        e = m["emprise"]
        porte = m.get("porte")
        emprises[m["nom"]] = (e["x"][0], e["x"][1], -e["y"][1], -e["y"][0], porte["position"][0] if porte else 0.0)

    def emprise(nom, x, z, lacet, marge=0.0):
        if nom.startswith("reserve_"):
            _, w, p, _ = next(r for r in RESERVES if r[0] == nom[8:])
            a, b, c, e = -w / 2, w / 2, -p / 2, p / 2
        else:
            a, b, c, e, _ = emprises[nom]
        return translate(rotate(box(a - marge, c - marge, b + marge, e + marge), -lacet, origin=(0, 0)), x, z)

    def local(x, z, lacet, lx, lz):
        t = math.radians(lacet)
        return x + lx * math.cos(t) + lz * math.sin(t), z - lx * math.sin(t) + lz * math.cos(t)

    lire_h = lambda G, x, z: ndi.map_coordinates(G, [[(z - z0) / PAS - 0.5], [(x - x0) / PAS - 0.5]], order=1, mode="nearest")[0]  # noqa: E731

    # 1. Axes des rues : courbes de niveau du relief lissé, prises du côté sud de l'éperon, ramenées à des tronçons droits.
    doux = ndi.gaussian_filter(H, 14)
    place = translate(PLACE, *CENTRE)
    rues = []  # (nom, y, ligne, aval)
    for nom, y, rayon, aval in TERRASSES:
        lignes = contourpy.contour_generator(X, Z, doux).lines(y)
        zone = Point(CENTRE).buffer(rayon)
        meilleure = None
        for li in lignes:
            c = LineString(li).intersection(zone)
            for g in getattr(c, "geoms", [c]):
                if g.geom_type == "LineString" and (meilleure is None or g.length > meilleure.length):
                    meilleure = g
        li = meilleure.simplify(16)
        # Tronçons d'au moins 70 studs : la grille des galeries demande du droit.
        pts = [li.coords[0]]
        for p in li.coords[1:-1]:
            if math.dist(p, pts[-1]) >= 70 and math.dist(p, li.coords[-1]) >= 60:
                pts.append(p)
        pts.append(li.coords[-1])
        # Amont à gauche du sens de marche ou à droite ? On oriente : amont à gauche (nord-ouest vers est, dos à l'éperon).
        li = LineString(pts)
        m, q = li.interpolate(li.length / 2 - 5), li.interpolate(li.length / 2 + 5)
        ux, uz = (q.x - m.x) / 10, (q.y - m.y) / 10
        if lire_h(doux, m.x + uz * 40, m.y - ux * 40) < lire_h(doux, m.x - uz * 40, m.y + ux * 40):
            li = LineString(pts[::-1])
        rues.append((nom, y, li, aval))
        print(f"{nom} : y {y:.0f}, {li.length:.0f} studs, {len(li.coords) - 1} tronçons")

    # 2. Routes qui arrivent sur la place (tracé figé) : route du Gel et Montée des Pèlerins.
    routes = {}
    for r in d["routes"]:
        p = np.array(r["points"])
        dedans = (p[:, 0] > x0) & (p[:, 0] < x0 + PAS * d["w"]) & (p[:, 1] > z0) & (p[:, 1] < z0 + PAS * d["d"])
        routes[r["id"]] = p[dedans]
    voies = {k: LineString(p[:, :2]) for k, p in routes.items()}
    voirie = unary_union([v.buffer(9 if k == "route_du_gel" else 7.5) for k, v in voies.items()])

    # 3. Niveaux : chaque terrasse est plate, le talus se partage entre elles et le relief naturel (poids en 1/d²).
    GX, GZ = np.meshgrid(X, Z)
    proche = np.hypot(GX - CENTRE[0], GZ - CENTRE[1]) < 900
    bancs = [(Y_PLACE, place)]
    for _, y, li, aval in rues:
        amont, bas = li.buffer(CHASSE + 34, single_sided=True, cap_style="flat"), li.buffer(-(CHASSE + 20 if aval else RUE + 5), single_sided=True, cap_style="flat")
        bancs.append((y, unary_union([amont, bas, li.buffer(2)]).buffer(6).buffer(-6)))

    def distance(poly):
        prepare(poly)
        m = np.ones(H.shape, bool)
        m[proche] = ~contains_xy(poly, GX[proche], GZ[proche])
        return ndi.distance_transform_edt(m) * PAS

    # La terrasse la plus haute l'emporte si deux emprises se touchent : le mur tombe alors côté aval.
    dist = [distance(b) for _, b in bancs]
    somme, poids = H / 34.0 ** 2, np.full(H.shape, 1 / 34.0 ** 2)
    for (y, _), q in zip(bancs, dist, strict=True):
        p = 1 / np.maximum(q, 0.4) ** 2
        loin = np.clip((q - 70) / 60, 0, 1)
        p *= 1 - loin * loin * (3 - 2 * loin)
        somme, poids = somme + p * y, poids + p
    T = somme / poids

    # 4. Routes : profil adouci sur le nouveau sol, puis entaille.
    def chemin(points, demi, raccord, pente, fixes=()):
        """Creuse une voie. points : (x, z) ; fixes : [(rang, y)] à respecter. Rend le profil."""
        nonlocal T
        li = LineString(points)
        n = max(int(li.length // 4), 2)
        s = np.linspace(0, li.length, n + 1)
        c = np.array([li.interpolate(v).coords[0] for v in s])
        y = ndi.map_coordinates(T, [(c[:, 1] - z0) / PAS - 0.5, (c[:, 0] - x0) / PAS - 0.5], order=1, mode="nearest")
        y = ndi.gaussian_filter1d(y, 6, mode="nearest")
        for rang, v in fixes:
            y[rang] = v
        pas = s[1] - s[0]
        haut, bas = y.copy(), y.copy()  # enveloppes de pente bornée ; la moyenne respecte la borne
        for i in range(1, len(y)):
            haut[i], bas[i] = max(haut[i], haut[i - 1] - pente * pas), min(bas[i], bas[i - 1] + pente * pas)
        for i in range(len(y) - 2, -1, -1):
            haut[i], bas[i] = max(haut[i], haut[i + 1] - pente * pas), min(bas[i], bas[i + 1] + pente * pas)
        y = (haut + bas) / 2
        k = li.buffer(demi + raccord + 4)
        prepare(k)
        ici = proche & contains_xy(k, GX, GZ)
        px, pz = GX[ici], GZ[ici]
        dd = np.hypot(px[:, None] - c[None, :, 0], pz[:, None] - c[None, :, 1])
        i = dd.argmin(1)
        t = 1 - np.clip((dd[np.arange(len(i)), i] - demi) / raccord, 0, 1)
        t = t * t * (3 - 2 * t)
        T[ici] += (y[i] - T[ici]) * t
        return s, y

    profils = {}
    for k, v in voies.items():
        p = [c for c in v.coords if math.dist(c, CENTRE) < 780]
        profils[k] = (chemin(p, 8 if k == "route_du_gel" else 6.5, 14, 0.17), p)

    # 5. Poses. Lieux d'abord, à la main, autour de la place.
    cx, cz = CENTRE
    poses, pris, galeries, volees, ruelles = [], [], [], [], []

    def poser(nom, x, z, lacet, y, marge=3.0, **k):
        poses.append({"nom": nom, "x": round(x, 2), "z": round(z, 2), "lacet": round(lacet, 2) % 360, "y": round(y, 2), **k})
        pris.append((emprise(nom, x, z, lacet, marge), nom))

    poser("vigile_poste_veilleurs", cx + 2, cz - 43, 0, Y_PLACE, cle="poste_veilleurs")
    poser("vigile_maison_soins_lunne", cx - 54, cz + 6, 90, Y_PLACE, cle="maison_soins")
    poser("vigile_maison_7_doyenne", cx + 56, cz + 2, -90, Y_PLACE, cle="maison_doyenne")
    poser("montee_mat_cloches_a", cx + 34, cz + 46, 0, Y_PLACE, cle="mat_place")

    def module(nom, x, z, lacet, y):
        g = emprise(nom, x, z, lacet, -0.6)
        if any(g.intersects(q) for q, _ in pris) or any(g.intersects(q) for q in ruelles):
            return False
        galeries.append((nom, x, z, lacet, y, g))
        return True

    def galerie(ax, az, ux, uz, a, b, y):
        """Galerie droite entre les abscisses a et b (marches comprises) le long de (ux, uz) depuis (ax, az)."""
        n = int((b - a - 30) // 16)
        if n < 0:
            return
        lacet = math.degrees(math.atan2(-uz, ux))
        m = (a + b) / 2
        debut = m - 8 * n - 8  # centre du module à marches de gauche
        suite = [("vigile_galerie_escalier", debut, 180)] + [("vigile_galerie_droite", debut + 16 * (i + 1), 0) for i in range(n)]
        suite.append(("vigile_galerie_escalier", debut + 16 * (n + 1), 0))
        essais = [(nom, ax + ux * s, az + uz * s, lacet + tour) for nom, s, tour in suite]
        if any(emprise(nom, x, z, la, -0.6).intersects(q) for nom, x, z, la in essais for q in [p.buffer(-2.6) for p, _ in pris] + [voirie, *ruelles]):
            return
        for nom, x, z, la in essais:
            module(nom, x, z, la % 360, y)

    # Galerie de la place : de la porte des soins au poste, avec un coude.
    lx, lz = cx - 25, cz - 15  # axe vertical (devant les soins) et horizontal (devant le poste)
    if module("vigile_galerie_angle", lx, lz, 90, Y_PLACE):
        module("vigile_galerie_escalier", lx + 16, lz, 0, Y_PLACE)
        module("vigile_galerie_escalier", lx, lz + 16, 270, Y_PLACE)

    # Ruelles d'escaliers entre terrasses : une volée de pierre de 9 et une rampe douce.
    niveaux = sorted([(y, li, nom) for nom, y, li, _ in rues], key=lambda r: -r[0])
    departs = {"Rue des Lisières": [0.32, 0.68], "Rue Haute": [0.5], "Rue des Galeries": [0.22, 0.8]}
    for (y1, l1, n1), (y2, l2, _) in zip(niveaux[:-1], niveaux[1:], strict=True):
        if y1 - y2 > MARCHE + 1:
            continue  # la place est entre les deux : les routes et sa ruelle s'en chargent
        for f in departs.get(n1, []):
            p = l1.interpolate(f, normalized=True)
            q = l2.interpolate(l2.project(p))
            ruelles.append(LineString([p, q]).buffer(8.5))
            volees.append((p, q, y1, y2))
    haute = next(li for nom, _, li, _ in rues if nom == "Rue Haute")
    bas_place = next(li for nom, _, li, _ in rues if nom == "Rue des Galeries")
    for depuis, li, y1, y2 in [(Point(cx + 38, cz - 62), haute, 108.0, Y_PLACE), (Point(cx - 66, cz + 56), bas_place, Y_PLACE, 86.0)]:
        q = li.interpolate(li.project(depuis))
        p, r = (q, depuis) if y1 > Y_PLACE else (depuis, q)
        ruelles.append(LineString([p, r]).buffer(8.5))
        volees.append((p, r, y1, y2))

    # Rangées de maisons.
    libres = list(RESERVES)
    compte = dict.fromkeys(MAISONS, 0)
    portes = {}  # (rue, tronçon) -> [(abscisse de la porte)]
    bains = False
    for ir, (nom_rue, y, li, aval) in enumerate(rues):
        for it, (a, b) in enumerate(zip(li.coords[:-1], li.coords[1:], strict=True)):
            long = math.dist(a, b)
            ux, uz = (b[0] - a[0]) / long, (b[1] - a[1]) / long
            nx, nz = uz, -ux  # vers l'amont
            if lire_h(doux, a[0] + nx * 40, a[1] + nz * 40) < lire_h(doux, a[0] - nx * 40, a[1] - nz * 40):
                nx, nz = -nx, -nz
            for cote in ("amont", "aval") if aval else ("amont",):
                sx, sz = (nx, nz) if cote == "amont" else (-nx, -nz)
                lacet = math.degrees(math.atan2(-sx, -sz))
                s = 4.0
                while s < long - 4:
                    if nom_rue == "Rue des Vapeurs" and not bains and s > 6:
                        choix = ["vigile_bains_vapeur"]
                    else:
                        choix = sorted(MAISONS, key=lambda m: (compte[m], (MAISONS.index(m) + 3 * ir) % 7))
                    ici = (a[0] + ux * (s + 26) + sx * 38, a[1] + uz * (s + 26) + sz * 38)
                    choix = ["reserve_" + q[0] for q in libres if math.dist(q[3], ici) < 34] + choix
                    fait = False
                    for m in choix:
                        if m.startswith("reserve_"):
                            w, p = next(q for q in libres if q[0] == m[8:])[1:3]
                            g, dr, front, porte = -w / 2, w / 2, p / 2, 0.0
                        else:
                            g, dr, _, front, porte = emprises[m]
                        recul = (CHASSE if cote == "amont" else RUE + 2.5) + front
                        c = s - g  # abscisse du centre (façade vers la rue : x local suit ±u)
                        sens = 1 if math.cos(math.radians(lacet)) * ux - math.sin(math.radians(lacet)) * uz > 0 else -1
                        if sens < 0:
                            c = s + dr
                        if cote == "amont" and nom_rue not in SANS_GALERIE and not m.startswith("reserve_") and portes.get((ir, it)):
                            c += max(0.0, portes[ir, it][-1] + ENTRE_PORTES - (c + sens * porte))
                        x, z = a[0] + ux * c + sx * recul, a[1] + uz * c + sz * recul
                        if c + (dr if sens > 0 else -g) > long + 14:
                            continue
                        if any(q["nom"] == m and math.dist((q["x"], q["z"]), (x, z)) < VUE for q in poses):
                            continue
                        e = emprise(m, x, z, lacet, 2.0)
                        if e.intersects(voirie) or any(e.intersects(q) for q, _ in pris) or any(e.intersects(q) for q in ruelles):
                            continue
                        zone = contains_xy(emprise(m, x, z, lacet, -2.0), GX[proche], GZ[proche])
                        t = T[proche][zone]
                        if np.abs(t - y).max() > 4.5:
                            continue
                        if m == "vigile_bains_vapeur":
                            bains = True
                        if m.startswith("reserve_"):
                            poser(m, x, z, lacet, y, 2.0)
                            libres = [q for q in libres if q[0] != m[8:]]
                        else:
                            compte[m] = compte.get(m, 0) + 1
                            poser(m, x, z, lacet, y, 2.0, rue=nom_rue)
                            if cote == "amont":
                                portes.setdefault((ir, it), []).append(c + sens * porte)
                        s = c + (dr if sens > 0 else -g) + (7 if cote == "amont" else 9)
                        fait = True
                        break
                    if not fait:
                        s += 4
    # Galeries le long des façades d'amont, coupées devant chaque porte.
    for (ir, it), ss in portes.items():
        nom_rue, y, li, _ = rues[ir]
        a, b = li.coords[it], li.coords[it + 1]
        long = math.dist(a, b)
        ux, uz = (b[0] - a[0]) / long, (b[1] - a[1]) / long
        nx, nz = uz, -ux
        if lire_h(doux, a[0] + nx * 40, a[1] + nz * 40) < lire_h(doux, a[0] - nx * 40, a[1] - nz * 40):
            nx, nz = -nx, -nz
        for s1, s2 in zip(sorted(ss)[:-1], sorted(ss)[1:], strict=True):
            if s2 - s1 < 120 and nom_rue not in SANS_GALERIE:
                galerie(a[0] + nx * GALERIE, a[1] + nz * GALERIE, ux, uz, s1 + 3, s2 - 3, y)

    # 6. Sol exact sous les bâtiments, escaliers entre terrasses.
    for q in poses:
        if q["nom"].startswith("reserve_"):
            continue
        e = emprise(q["nom"], q["x"], q["z"], q["lacet"], 5.0)
        ici = contains_xy(e, GX, GZ) & proche
        T[ici] = q["y"]
    for _, x, z, lacet, y, g in galeries:
        T[contains_xy(g.buffer(4), GX, GZ) & proche] = y
    marches = []
    for p, r, y1, y2 in volees:
        # p en haut, r en bas : la volée part du bord de la terrasse haute, la rampe finit le reste.
        long = p.distance(r)
        ux, uz = (r.x - p.x) / long, (r.y - p.y) / long
        s = np.arange(0, long, 2.0)
        t = np.array([lire_h(T, p.x + ux * v, p.y + uz * v) for v in s])
        bord = s[np.flatnonzero(t > y1 - 0.8)[-1]] if (t > y1 - 0.8).any() else 0.0
        pied = bord + VOLEE + max((y1 - y2 - MONTE) / 0.22, 2)
        axe = LineString([(p.x + ux * (bord - 6), p.y + uz * (bord - 6)), (p.x + ux * (pied + 6), p.y + uz * (pied + 6))])
        ici = contains_xy(axe.buffer(16, cap_style="flat"), GX, GZ) & proche
        av = (GX[ici] - p.x) * ux + (GZ[ici] - p.y) * uz
        tr = np.abs((GX[ici] - p.x) * uz - (GZ[ici] - p.y) * ux)
        base = y1 - MONTE
        prof = np.interp(av, [bord, bord + VOLEE, pied], [y1, base, y2])
        prof = np.where((av > bord + 1) & (av < bord + VOLEE - 1), prof - 1.6, prof)  # sous les marches
        k = 1 - np.clip((tr - 7) / 9, 0, 1)
        T[ici] += (prof - T[ici]) * k * k * (3 - 2 * k)
        mx, mz = p.x + ux * (bord + VOLEE / 2), p.y + uz * (bord + VOLEE / 2)
        poser("montee_escalier_volee", mx, mz, math.degrees(math.atan2(ux, uz)), base, 0.0)
        marches.append((mx, mz))
    # Talus : le sol libre se tend entre les parties plates (moyenne des voisins), sans marche ni bosse.
    fixe = np.zeros(H.shape, bool)
    for q in [b for _, b in bancs] + [e.buffer(3) for e, _ in pris] + [g.buffer(4) for *_, g in galeries] + [voirie, *ruelles]:
        prepare(q)
        fixe[proche] |= contains_xy(q, GX[proche], GZ[proche])
    libre = ~fixe & (ndi.distance_transform_edt(~fixe) * PAS < 60)
    for _ in range(220):
        T[libre] += (ndi.uniform_filter(T, 3)[libre] - T[libre]) * 0.9

    for nom, x, z, lacet, y, _ in galeries:
        poses.append({"nom": nom, "x": round(x, 2), "z": round(z, 2), "lacet": round(lacet, 2) % 360, "y": y})

    # 7. Matières.
    noms = list(d["noms"])
    def rang(n):
        if n not in noms:
            noms.append(n)
        return noms.index(n)
    dedans = np.hypot(GX - cx, GZ - cz) < 700
    S = sols.copy()
    neige = rang("Snow")
    S[dedans & (S != neige) & (eau < -900)] = neige
    gz, gx = np.gradient(T, PAS)
    raide = np.hypot(gx, gz) > 0.95
    S[dedans & raide] = rang("Roche_nord")

    def peindre(poly, matiere, bord=0.0):
        ici = proche & contains_xy(poly, GX, GZ)
        if bord:  # bord irrégulier : jamais une bande au cordeau
            alea = np.random.default_rng(5).random(H.shape)
            ici &= ~(~contains_xy(poly.buffer(-bord), GX, GZ) & (ndi.gaussian_filter(alea, 0.8) > 0.5))
        S[ici] = rang(matiere)

    for _, _, li, _ in rues:
        peindre(li.buffer(RUE + 1, cap_style="flat"), "Neige_tassee", 3)
    for g in ruelles:
        peindre(g.buffer(-3), "Neige_tassee", 2)
    peindre(place.buffer(-14).buffer(6), "Neige_tassee", 5)
    peindre(Polygon([(cx - 18, cz - 22), (cx + 26, cz - 24), (cx + 34, cz - 4), (cx + 30, cz + 30), (cx + 4, cz + 44), (cx - 16, cz + 34)]).buffer(5),
            "Pave_nord", 4)
    for k, v in voies.items():
        loin = v.buffer(6.5 if k == "route_du_gel" else 5)
        ici = contains_xy(loin, GX, GZ)
        S[ici] = rang("Neige_tassee")
        S[contains_xy(v.buffer(3.4), GX, GZ)] = rang("Terre_gelee")
        peindre(LineString([c for c in v.coords if math.dist(c, CENTRE) < 170]).buffer(5.5), "Pave_nord", 3)

    ENVOI.mkdir(parents=True, exist_ok=True)
    IMAGES.mkdir(parents=True, exist_ok=True)
    niveau = np.where(eau > -900, eau, np.nan)
    np.savez_compressed(ENVOI / "vigile.npz", H=T, sol=np.array(noms)[S], niveau=niveau, x0=x0, z0=z0)
    batis = [p for p in poses if not p["nom"].startswith("reserve_")]
    reserves = [p for p in poses if p["nom"].startswith("reserve_")]
    (ENVOI / "vigile_plan.json").write_text(json.dumps({"poses": batis, "reserves": reserves}, indent=1), encoding="utf-8")
    nb = {}
    for p in batis:
        nb[p["nom"]] = nb.get(p["nom"], 0) + 1
    print(len(batis), "poses", nb)
    print("parcelles libres", [(p["nom"][8:], p["x"], p["z"]) for p in reserves])
    # Contrôles : aucun bâtiment sur un autre, aucune pose sur une route.
    fautes = 0
    solides = [(emprise(p["nom"], p["x"], p["z"], p["lacet"], -1.0), p) for p in batis if "galerie" not in p["nom"]]
    for i, (a, p) in enumerate(solides):
        for b, q in solides[i + 1:]:
            if a.intersects(b):
                fautes += 1
                print("CHEVAUCHE", p["nom"], q["nom"], p["x"], p["z"])
        if a.intersects(voirie.buffer(-2)):
            fautes += 1
            print("SUR LA ROUTE", p["nom"], p["x"], p["z"])
    for k, ((s, y), _) in profils.items():
        print(k, f"pente max {np.abs(np.diff(y) / np.diff(s)).max():.2f}")
    print("fautes", fautes, "| terrassement : au plus", round(float(np.abs(T - H).max()), 1), "studs")

    # 8. Planches.
    fig, ax = plt.subplots(figsize=(17, 14), dpi=90)
    lum = np.clip(0.75 - (gx * 0.6 + gz * 0.6), 0.25, 1)
    teintes = {"Snow": (0.93, 0.95, 0.98), "Neige_tassee": (0.78, 0.81, 0.86), "Terre_gelee": (0.6, 0.55, 0.5), "Pave_nord": (0.55, 0.57, 0.62),
               "Roche_nord": (0.42, 0.44, 0.5)}
    img = np.array([teintes.get(n, (0.7, 0.75, 0.7)) for n in noms])[S] * lum[..., None]
    ax.imshow(img, extent=(X[0] - 2, X[-1] + 2, Z[-1] + 2, Z[0] - 2), interpolation="nearest")
    ax.contour(X, Z, T, levels=np.arange(40, 160, 3), colors="#5b6e86", linewidths=0.35)
    pal = dict(zip(MAISONS, ["#c0392b", "#148f8f", "#4a68a8", "#c99a2e", "#6d8f45", "#8e4a86", "#b9652f"], strict=True))
    for p in poses:
        e = emprise(p["nom"], p["x"], p["z"], p["lacet"])
        c = pal.get(p["nom"], "#8a5a34" if "galerie" in p["nom"] else "white" if "reserve" in p["nom"] else "#222")
        ax.fill(*e.exterior.xy, fc=c, ec="k", lw=0.6, ls="--" if "reserve" in p["nom"] else "-")
        if "galerie" not in p["nom"]:
            q = local(p["x"], p["z"], p["lacet"], 0, 20)
            ax.plot([p["x"], q[0]], [p["z"], q[1]], "k-", lw=0.8)
            if p["nom"] not in pal:
                ax.text(p["x"], p["z"], p["nom"].replace("vigile_", "").replace("reserve_", "libre : ").replace("montee_", "")[:18], fontsize=7, ha="center",
                        color="black" if "reserve" in p["nom"] else "white")
    for nom, y, li, _ in rues:
        q = li.interpolate(0.04, normalized=True)
        ax.text(q.x, q.y, f"{nom} ({y:.0f})", fontsize=9, style="italic", weight="bold")
    ax.set(xlim=(cx - 560, cx + 560), ylim=(cz + 440, cz - 480), aspect="equal", title="Vigile-sur-Neige : plan (nord en haut ; trait = façade ; pointillé = parcelle gardée)")
    fig.savefig(IMAGES / "plan_vigile.jpg", bbox_inches="tight", pil_kwargs={"quality": 85})
    fig, axes = plt.subplots(2, 1, figsize=(17, 8), dpi=85)
    for q, (titre, axe, val) in zip(axes, [("Profil nord-sud par la place (x = 5850)", 0, cx), ("Profil ouest-est par la place (z = -21925)", 1, cz)], strict=True):
        i = int((val - (x0 if axe == 0 else z0)) / PAS)
        c, natif, neuf = (Z, H[:, i], T[:, i]) if axe == 0 else (X, H[i], T[i])
        q.fill_between(c, neuf, 40, color="#e6ecf2")
        q.plot(c, natif, "--", color="#999", lw=1, label="relief d'origine")
        q.plot(c, neuf, color="#5B6E86", lw=1.6, label="terrasses")
        for p in poses:
            a, b = (p["x"], p["z"]) if axe == 0 else (p["z"], p["x"])
            if abs(a - val) < 26 and "reserve" not in p["nom"]:
                haut = {"poste": 64, "galerie": 19, "volee": 14, "mat": 24}.get(next((k for k in ("poste", "galerie", "volee", "mat_") if k in p["nom"]), "").strip("_"), 38)
                q.add_patch(plt.Rectangle((b - 15, p["y"]), 30 if "volee" not in p["nom"] else 14, haut, fc="#8a5a34", ec="k", alpha=0.55))
        q.set(xlim=((cz if axe == 0 else cx) - 480, (cz if axe == 0 else cx) + 480), ylim=(50, 190), aspect="equal", title=titre)
        q.legend(loc="upper right")
    fig.savefig(IMAGES / "profil_vigile.jpg", bbox_inches="tight", pil_kwargs={"quality": 85})


if __name__ == "__main__":
    main()
