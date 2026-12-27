"""Vue de la place à hauteur du joueur, en silhouettes : relief, bâtiments du plan, arbres, repères du monde.

Panorama cylindrique (les angles sont justes), peint du plus loin au plus près : ce qui est caché l'est vraiment.
Réglage dans plan.json : `croquis: {x, z, cap, titre}` ; par défaut, le milieu de la place, vers le premier repère visible.
"""
import math

import numpy as np
import shapely
from matplotlib.collections import PolyCollection
from matplotlib.colors import to_rgb
from shapely import STRtree
from shapely.geometry import Polygon, LineString, MultiPoint, Point

import controle

CHAMP, HAUT, BAS = 150, 40, -8  # degrés
OEIL = 5.2
ANNEAUX = (*(round(12 * 1.075 ** i) for i in range(60)), 1050, 1400, 1900, 2700, 4000, 6000, 9000, 13000, 19000, 27000)
# Demi-largeur et allure des repères du monde (approché, pour la silhouette seulement).
ALLURES = {"Tour de la Guilde": ("fleche", 130), "Cathédrale (flèche)": ("cathedrale", 330), "Bibliothèque (dôme)": ("dome", 260), "Mont Ardent": ("mont", 1500),
           "Pic Sans-Nom": ("mont", 900), "Phare des Brisants": ("fleche", 40), "Cime des Hérons": ("mont", 420), "Kourgane": ("mont", 260),
           "Sphinge": ("dome", 170), "Temple-Colosse": ("fleche", 170), "Enclume Fendue": ("dome", 300), "Colosse tombé": ("dome", 190), "Souche Noyée": ("fleche", 110)}


# Formes à part : (u de -1 à 1, hauteur de 0 à 1), pour les modèles qui ne sont ni une maison ni un arbre.
FORMES = {"souche_noyee": [(-1, 0), (-.98, .12), (-.89, .22), (-.8, .36), (-.7, .45), (-.62, .5), (-.57, .88), (-.52, .95), (-.48, .91), (-.43, .96), (-.38, .9), (-.34, .82), (-.27, .85), (-.21, .73), (-.16, .7), (-.11, .74), (-.05, .69), (.0, .74), (.05, .7), (.1, .74), (.15, .67), (.2, .68), (.25, .76), (.29, .71), (.34, .76), (.4, .71), (.44, .73), (.5, .67), (.57, .66), (.61, .6), (.66, .5), (.75, .46), (.82, .38), (.9, .28), (.97, .18), (1, 0)]}


def hauteur(d):
    return d.get("croquis", {}).get("haut", HAUT)


def _mel(a, b, t):
    a, b = np.array(to_rgb(a)), np.array(to_rgb(b))
    return tuple(a + (b - a) * min(max(t, 0), 1))


def _profil(genre):
    """Silhouette (u de -1 à 1, hauteur de 0 à 1)."""
    if genre == "mont":
        return [(-1, 0), (-.62, .22), (-.4, .52), (-.16, .93), (-.05, 1), (.07, .97), (.2, .8), (.46, .4), (.7, .2), (1, 0)]
    if genre == "dome":
        return [(-1, 0), (-1, .4), (-.6, .45), (-.55, .62), (-.35, .85), (0, 1), (.35, .85), (.55, .62), (.6, .45), (1, .4), (1, 0)]
    if genre == "cathedrale":
        return [(-1, 0), (-1, .3), (-.55, .42), (-.5, .7), (-.42, .42), (-.12, .5), (0, 1), (.12, .5), (.42, .42), (.5, .7), (.55, .42), (1, .3), (1, 0)]
    return [(-1, 0), (-.7, .2), (-.6, .72), (-.35, .8), (0, 1), (.35, .8), (.6, .72), (.7, .2), (1, 0)]


def dessiner(d, p, ax):
    q = d.get("croquis", {})
    c = p.places[0].centroid if p.places[0].contains(p.places[0].centroid) else p.places[0].representative_point()
    x0, z0 = q.get("x", c.x), q.get("z", c.y)
    vus = controle.vues(p, [(x0, z0)])
    loin = [v for v in vus if v["genre"] == "monde"]
    if "cap" in q:
        cap = q["cap"]
    elif loin:
        g = next(r for r in controle.REPERES if r[0] == loin[0]["repere"])
        cap = math.degrees(math.atan2(g[1] - x0, -(g[2] - z0)))
    else:
        cap = 0
    R, C = p.R, controle.continent()
    HAUT = hauteur(d)

    def sol(x, z):
        x, z = np.asarray(x, float), np.asarray(z, float)
        dedans = (x > R.x0) & (x < R.x1) & (z > R.z0) & (z < R.z1)
        return np.where(dedans, R.h(x, z), C.h(x, z))
    oeil = d.get("plancher_place", float(sol(x0, z0))) + OEIL + q.get("niveau", 0)
    ax.set_xlim(-CHAMP / 2, CHAMP / 2), ax.set_ylim(BAS, BAS + HAUT), ax.axis("off")

    def proj(x, z, y):
        """Azimut (relatif au cap) et élévation, en degrés."""
        dx, dz = np.asarray(x, float) - x0, np.asarray(z, float) - z0
        r = np.maximum(np.hypot(dx, dz), 1.0)
        a = (np.degrees(np.arctan2(dx, -dz)) - cap + 540) % 360 - 180
        return a, np.degrees(np.arctan2(np.asarray(y, float) - oeil, r)), r

    teinte = d.get("couleurs", {}).get("ciel", ["#8fb2c9", "#f2e6cd"])
    haze = _mel(teinte[0], teinte[1], .72)
    terre = d.get("couleurs", {}).get("sol", ["#b9c98a", "#cfd3a0"])[0]
    eau = d.get("couleurs", {}).get("eau", "#5f9fb5")
    ciel = np.linspace(0, 1, 60)[:, None, None] * (np.array(to_rgb(teinte[0])) - np.array(to_rgb(teinte[1]))) + np.array(to_rgb(teinte[1]))
    ax.imshow(ciel, extent=(-CHAMP / 2, CHAMP / 2, 0, BAS + HAUT), origin="lower", aspect="auto", zorder=0)

    objets = []  # (distance, fonction de dessin)
    az = np.radians(cap + np.arange(-CHAMP / 2 - 1, CHAMP / 2 + 1.3, .3))
    A = np.arange(-CHAMP / 2 - 1, CHAMP / 2 + 1.3, .3)

    def anneau(r):
        X, Z = x0 + r * np.sin(az), z0 - r * np.cos(az)
        e = np.degrees(np.arctan2(sol(X, Z) - oeil, r))
        coul = _mel(_mel("#20281c", terre, .62), haze, (min(r, 14000) / 14000) ** .42 * .92)
        ax.fill_between(A, e, BAS - 1, color=coul, lw=0, zorder=2)
        if r < 900:
            m = R.mouille(X, Z)
            pts = [Point(u, v) for u, v in zip(X, Z)]
            m = m | np.array([any(k.contains(u) for k in p.creux) for u in pts])
            if m.any():
                ax.fill_between(A, e, BAS - 1, where=m, color=_mel(eau, haze, min(r / 1400, .6)), lw=0, zorder=2)
    for r in ANNEAUX:
        objets.append((r * 1.02, lambda r=r: anneau(r)))

    # Planchers dans les arbres : on dessine leur dessus par bandes, de loin en près.
    for q in d.get("planchers", []):
        f = Polygon(q["forme"]).buffer(0)
        for v_ in d.get("vides", []):
            f = f.difference(Polygon(v_["forme"]).buffer(0))
        shapely.prepare(f)
        loin = max(math.dist((x0, z0), c_) for c_ in Polygon(q["forme"]).exterior.coords)
        r, pas = 4.0, 1.06
        while r < loin:
            X, Z = x0 + r * np.sin(az), z0 - r * np.cos(az)
            w = shapely.contains(f, shapely.points(X, Z))
            if w.any():
                def bande(r=r, w=w, y=q["y"]):
                    a_, b_ = (math.degrees(math.atan2(y - oeil, s)) for s in (r, r * pas * 1.02))
                    e = math.degrees(math.atan2(y - 2.5 - oeil, r))
                    ax.fill_between(A, min(a_, e), b_ if b_ > a_ else a_, where=w, color=_mel("#8a6238", haze, min(r / 1600, .7)), lw=0, zorder=2)
                objets.append((r, bande))
            r *= pas

    rues = []
    for nom, a in p.axes.items():
        e = d["rues"][nom]
        if e.get("niveau", 0) > 0 or e.get("etage") or e["genre"] in ("pont", "passerelle"):
            rues.append((a, e))
    for a, e in rues:
        n = max(2, int(a.length / 12))
        pts = [a.interpolate(i / n, normalized=True) for i in range(n + 1)]
        X, Z = np.array([u.x for u in pts]), np.array([u.y for u in pts])
        s = np.interp([a.project(u) for u in pts], [a.project(Point(w)) for w in e["axe"]], e["profil"]) if e.get("profil") else sol(X, Z)
        Y = s + (0 if e.get("etage") else e.get("niveau", 2))
        for i in range(n):
            u, v, r = proj(X[i:i + 2], Z[i:i + 2], Y[i:i + 2])
            if abs(u[0] - u[1]) < 40 and min(r) > 9:
                def corde(u=u, v=v, r=r, X=X[i:i + 2], Z=Z[i:i + 2], s=s[i:i + 2], haut=e.get("niveau", 0)):
                    coul = _mel("#5a3b20", haze, min(r.mean() / 2600, .7))
                    ax.plot(u, v, color=coul, lw=max(1.2, 330 / r.mean()), zorder=2, solid_capstyle="round")
                    ax.plot(u, v + np.degrees(np.arctan2(4, r)), color=coul, lw=max(.5, 70 / r.mean()), zorder=2)
                objets.append((float(r.mean()), corde))

    def batiment(l, m, coul_mur, coul_toit, lettre):
        base = l["sol"] + l.get("niveau", 0)
        r0 = math.hypot(l["x"] - x0, l["z"] - z0)
        brume = min((r0 / 5200) ** .55, .85)
        mur, toit = _mel(coul_mur, haze, brume), _mel(coul_toit, haze, brume)
        x0_, x1_, z0_, z1_ = m.murs or (m.x0, m.x1, m.z0, m.z1)
        coins = np.array(m.coins(l["x"], l["z"], l["lacet"]) if m.contour else [m.monde(l["x"], l["z"], l["lacet"], c_) for c_ in ((x0_, z0_), (x1_, z0_), (x1_, z1_), (x0_, z1_))])
        tour = m.h > 1.7 * min(x1_ - x0_, z1_ - z0_)
        plat = d.get("toits") == "plat" and not m.contour
        egout = m.h * (.93 if plat else .74 if tour else .5)

        def f():
            a, b, _ = proj(coins[:, 0], coins[:, 1], np.full(len(coins), base - 2))
            if a.max() - a.min() > 170 or a.max() < -CHAMP / 2 - 5 or a.min() > CHAMP / 2 + 5:
                return
            a2, b2, _ = proj(coins[:, 0], coins[:, 1], np.full(len(coins), base + egout))
            if plat:  # terrasse : le toit reste à la hauteur du mur
                f_ = [m.monde(l["x"], l["z"], l["lacet"], c_) for c_ in ((x0_, z0_), (x1_, z0_), (x1_, z1_), (x0_, z1_))]
            elif m.contour or tour:
                f_ = [m.monde(l["x"], l["z"], l["lacet"], ((x0_ + x1_) / 2 * (not m.contour), (z0_ + z1_) / 2 * (not m.contour)))]
            else:
                cz = (z0_ + z1_) / 2
                f_ = [m.monde(l["x"], l["z"], l["lacet"], (x0_ + (x1_ - x0_) * .06, cz)), m.monde(l["x"], l["z"], l["lacet"], (x1_ - (x1_ - x0_) * .06, cz))]
            f_ = np.array(f_)
            a3, b3, _ = proj(f_[:, 0], f_[:, 1], np.full(len(f_), base + m.h))
            for pts, k in ((list(zip(a, b)) + list(zip(a2, b2)), mur), (list(zip(a2, b2)) + list(zip(a3, b3)), toit)):
                h = MultiPoint(pts).convex_hull
                if h.geom_type == "Polygon":
                    masques.append((r0, h))
                    ax.fill(*h.exterior.xy, fc=k, ec=_mel("#1a120c", haze, brume), lw=.8, zorder=2)
            for i in range(2 if r0 < 420 and not m.contour else 0):  # deux fenêtres allumées
                w = m.monde(l["x"], l["z"], l["lacet"], (x0_ + (x1_ - x0_) * (.3 + .4 * i), z1_))
                if (w[0] - l["x"]) * (x0 - l["x"]) + (w[1] - l["z"]) * (z0 - l["z"]) > 0:
                    u, v, r = proj([w[0]], [w[1]], [base + egout * .55])
                    ax.plot(u, v, "s", ms=max(1.5, 330 / r[0]), color=_mel("#ffd27a", haze, brume * .6), zorder=2)
            if lettre and abs(a3.mean()) < CHAMP / 2 - 1:
                etiquettes.append((float(a3.mean()), float(b3.max()) + .5, lettre, r0, "#2a1a0e", float(b3.max()) - .6))
        return r0, f

    def arbre(x, z, h, w, r, titre=None, b=None):
        b = float(sol(x, z)) if b is None else b
        (a,), (y,), _ = proj([x], [z], [b])
        if abs(a) > CHAMP / 2 + 30:
            return
        k = _mel("#2f4527", haze, min((r / 5200) ** .55, .85))
        dl, haut = math.degrees(math.atan2(w, r)), math.degrees(math.atan2(b + h - oeil, r))
        t = np.linspace(0, 2 * math.pi, 46)
        n = 1 + .07 * np.sin(5 * t + x) + .05 * np.sin(9 * t + z)
        e = math.degrees(math.atan2(max(1.0, w * .13), r))  # le tronc à sa largeur
        ax.fill([a - e * 1.5, a + e * 1.5, a + e, a - e], [y, y, haut - (haut - y) * .4, haut - (haut - y) * .4], fc=_mel("#3a2a1c", haze, min(r / 2500, .7)), ec="none", zorder=2)
        ax.fill(a + dl * n * np.cos(t), y + (haut - y) * (.70 + .32 * n * np.sin(t)), fc=k, ec="none", zorder=2)
        if titre and abs(a) < CHAMP / 2:
            etiquettes.append((a, haut + .5, titre, r, "#2a1a0e", haut - 1))

    etiquettes, masques = [], []
    murs, toits = d.get("couleurs", {}).get("murs", ["#8c7256"]), d.get("couleurs", {}).get("toits", ["#5b4630"])
    for i, l in enumerate(p.lots):
        m = p.M[l["nom"]]
        if p.formes[i].contains(Point(x0, z0)):
            continue
        if l["nom"] in FORMES or (m.fiche and "forme" in d.get("formes", {}).get(l["nom"], {})):
            f = FORMES.get(l["nom"]) or d["formes"][l["nom"]]["forme"]
            r = math.hypot(l["x"] - x0, l["z"] - z0)
            parts = d.get("formes", {}).get(l["nom"], {}).get("parts") or [{"forme": f}]
            if l.get("tronc") and r < 60:
                continue

            def special(l=l, m=m, parts=parts, r=r):
                b, w = l["sol"] + l.get("niveau", 0), m.largeur / 2
                (a,), _, _ = proj([l["x"]], [l["z"]], [b])
                if abs(a) > CHAMP / 2 + 50:
                    return
                brume = min((r / 5200) ** .55, .85) if not l.get("tronc") else min((r / 1500) ** .7, .85)
                for t in parts:
                    pts = [(a + math.degrees(math.atan2(u * w, r)), math.degrees(math.atan2(b + v * m.h - oeil, r))) for u, v in t["forme"]]
                    if not l.get("tronc"):
                        masques.append((r, Polygon(pts).buffer(0)))
                    ax.fill(*zip(*pts), fc=_mel(t.get("couleur") or d.get("couleurs", {}).get("special", "#4a3a2c"), haze, brume), ec=_mel("#1a120c", haze, brume) if not l.get("tronc") else "none", lw=1, zorder=2)
                if l.get("tronc"):
                    return
                etiquettes.append((a, max(q[1] for q in pts) + .5, l.get("titre") or l["nom"], r, "#2a1a0e", None))
            objets.append((r, special))
            continue
        if m.fiche and "arbre" in str(m.fiche[0]):
            r = math.hypot(l["x"] - x0, l["z"] - z0)
            objets.append((r, lambda l=l, m=m, r=r: arbre(l["x"], l["z"], m.h, min(m.largeur, m.profondeur) * .75, r, l.get("titre"), l["sol"])))
            continue
        objets.append(batiment(l, m, murs[i % len(murs)], toits[(i * 7) % len(toits)], l.get("titre") if l.get("unique") else None))
    for nom, liste in d.get("arbres", {}).items():
        m = p.M.get(nom)
        if not m:
            continue
        for x, z, _, e in liste:
            r = math.hypot(x - x0, z - z0)
            if 20 < r < 1500:
                objets.append((r, lambda x=x, z=z, h=m.h * e, w=min(m.largeur, m.profondeur) * .42 * e, r=r: arbre(x, z, h, w, r)))
    for nom, x, z, h in controle.REPERES:
        r = math.hypot(x - x0, z - z0)
        if r < 700 or nom in d.get("reperes_absents", []) or (nom == "Souche Noyée" and r < 3000):
            continue

        def repere(nom=nom, x=x, z=z, h=h, r=r):
            genre, w = ALLURES[nom]
            b = float(C.h(x, z))
            (a,), _, _ = proj([x], [z], [b])
            if abs(a) > CHAMP / 2 + 6:
                return
            pts = [(a + math.degrees(math.atan2(u * w, r)), math.degrees(math.atan2(b + v * h - oeil, r))) for u, v in _profil(genre)]
            ax.fill(*zip(*pts), fc=_mel("#3b3f52", haze, min((r / 30000) ** .5, .72)), ec="none", zorder=2)
            if any(v["repere"] == nom for v in vus):
                etiquettes.append((a, pts[max(range(len(pts)), key=lambda i: pts[i][1])][1] + .5, nom, r, "#8a1c1c", None))
        objets.append((r, repere))
    for u in d.get("points", []):
        if u["genre"] == "pnj" and 24 < math.hypot(u["x"] - x0, u["z"] - z0) < 260:
            def bonhomme(u=u):
                b = float(sol(u["x"], u["z"]))
                (a, _), (y, t), (r, _) = proj([u["x"]] * 2, [u["z"]] * 2, [b, b + 5.2])
                if abs(a) < CHAMP / 2:
                    ax.plot([a, a], [y, t - (t - y) * .25], color="#1c1410", lw=max(1.4, 210 / r), solid_capstyle="round", zorder=2)
                    ax.plot(a, t - (t - y) * .1, "o", ms=max(1.6, 190 / r), color="#1c1410", zorder=2)
            objets.append((math.hypot(u["x"] - x0, u["z"] - z0), bonhomme))
    for r, f in sorted(objets, key=lambda o: -o[0]):
        f()

    # Étiquettes, sans se chevaucher ; un repère du monde passe d'abord.
    pris = []
    for a, y, t, r, coul, tete in sorted(etiquettes, key=lambda e: (e[4] != "#8a1c1c", e[3])):
        if tete is not None and any(d_ < r - 1 and h.contains(Point(a, min(tete, BAS + HAUT))) for d_, h in masques):
            continue  # le bâtiment est caché
        w, y = len(t) * .47, min(y, BAS + HAUT - 3.6)
        if r > 1500:
            t += f", {r / 1000:.1f} km".replace(".", ",")
            w = len(t) * .47
        a = min(max(a, -CHAMP / 2 + w / 2 + .6), CHAMP / 2 - w / 2 - .6)
        while any(abs(a - b) < (w + v) / 2 + .4 and abs(y - c_) < 1.25 for b, c_, v in pris):
            y += 1.3
        if y > BAS + HAUT - 3.2 or (coul != "#8a1c1c" and len(pris) > 11):
            continue
        pris.append((a, y, w))
        import matplotlib.patheffects as pe
        ax.text(a, y, t, fontsize=12.5, weight="bold", color=coul, ha="center", va="bottom", zorder=5, path_effects=[pe.withStroke(linewidth=3, foreground="#f6efdf")])
    noms = ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"]
    ax.fill_between([-CHAMP / 2, CHAMP / 2], BAS + HAUT - 2.4, BAS + HAUT, color="#33261a", zorder=6)
    ax.text(-CHAMP / 2 + 1.5, BAS + HAUT - 1.25, q.get("titre") or f"Depuis la place ({d['nom_place']}), à hauteur du joueur",
            fontsize=17, color="#f6efdf", va="center", weight="bold", zorder=7)
    ax.text(CHAMP / 2 - 1.5, BAS + HAUT - 1.25, "Croquis calculé : volumes et angles justes, formes simplifiées", fontsize=13, color="#d8cbb0", va="center", ha="right", style="italic", zorder=7)
    for i in range(8):
        a = (i * 45 - cap + 540) % 360 - 180
        if abs(a) < CHAMP / 2 - 3:
            ax.text(a, BAS + .5, noms[i], fontsize=13, color="#f6efdf", ha="center", zorder=7, weight="bold")
