"""Dessine un plan.json : relief, eau, champs, rues, escaliers, bâtiments numérotés, légende, nord, échelle, repères visibles."""
import collections
import math

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.collections import LineCollection, PatchCollection
from matplotlib.colors import LightSource, LinearSegmentedColormap
from matplotlib.patches import PathPatch
from matplotlib.path import Path
from PIL import Image
from scipy import ndimage as ndi
from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon

import controle
import croquis

ENCRE, IVOIRE, OR = "#33261a", "#f6efdf", "#b8801f"
GENRES = {"principale": "#fff6dc", "secondaire": "#fbeecb", "ruelle": "#f3e2b9", "sentier": "#dcc596", "escalier": "#f7d9b0",
          "passerelle": "#a9713c", "rampe": "#e2a35a", "pont": "#c08a4e", "quai": "#d9c7a6"}
ZONES = {"ble": "#e3c363", "labour": "#a97f56", "colza": "#ddc94a", "pature": "#a5bf6c", "potager": "#7fa05a", "verger": "#8fb06a",
         "vigne": "#8f8a4e", "bosquet": "#5f8a4c", "arbre_geant": "#4e7a3f", "foin": "#cfc27a", "marche": "#ead3a4", "foire": "#e8cd98",
         "cour": "#e6d8b8", "ruine": "#9a8f80", "cimetiere": "#b9b79b", "sechoir": "#cdbb8e", "greve": "#eadcae", "roche": "#9b9084",
         "enclos": "#c9b27a", "piste": "#d8b483", "jardin": "#9cc07a", "bassin": "#7fb3c4", "lave": "#e0601f", "tourbe": "#7a6a4a",
         "roseliere": "#a7a861", "sel": "#f0ece0", "neige": "#ffffff", "carriere": "#b3a28d", "tente": "#d8a878", "lin": "#a9b9d6",
         "dalle": "#d8cdb8", "place_libre": "#eadfc4", "trace": "#dcc08c", "rempart": "#8a5a3c", "palmeraie": "#8fae6a", "ombre": "#8d83a0", "cadran": "#d9b56a", "clos": "#c3a272", "vide": "#2b2533"}
ETATS = {"pret": "#b4583a", "a_corriger": "#cf8b45", "ancien": "#8d6f9c", "a_faire": "#4d7ba6"}
NOMS_ETATS = {"pret": "modèle prêt", "a_corriger": "modèle livré, à corriger", "ancien": "modèle ancien, à refaire", "a_faire": "modèle à fabriquer"}


def _chemin(p):
    def anneau(a):
        c = np.asarray(a.coords)
        return c, [Path.MOVETO] + [Path.LINETO] * (len(c) - 2) + [Path.CLOSEPOLY]
    v, k = [], []
    for g in getattr(p, "geoms", [p]):
        for a in [g.exterior, *g.interiors]:
            c, q = anneau(a)
            v.append(c)
            k += q
    return Path(np.concatenate(v), k)


def _halo(t, l=2.2, c=IVOIRE):
    import matplotlib.patheffects as pe
    t.set_path_effects([pe.withStroke(linewidth=l, foreground=c)])
    return t


def cadre(p, marge=70):
    g = [f.bounds for f in p.formes] + [q.bounds for q in p.places]
    for z in p.d.get("zones", []):
        g.append(Polygon(z["forme"]).bounds)
    g = np.array(g)
    x0, z0, x1, z1 = g[:, 0].min() - marge, g[:, 1].min() - marge, g[:, 2].max() + marge, g[:, 3].max() + marge
    return max(x0, p.R.x0), max(z0, p.R.z0), min(x1, p.R.x1), min(z1, p.R.z1)


def dessiner(d, sortie, releve=None, numeros=True, hauteur_px=2600):
    p = controle.Plan(d, releve or d.get("releve") or d["ville"])
    x0, z0, x1, z1 = d.get("cadre") or cadre(p)
    L, H = x1 - x0, z1 - z0
    k = hauteur_px / H
    if L * k > 3000:
        k = 3000 / L
    if H * k < 1750:
        z0, z1 = z0 - (1750 / k - H) / 2, z1 + (1750 / k - H) / 2
        H = z1 - z0
    lw, hh, colonne, tete = L * k, H * k, 900, 110
    dpi, W = 100, lw + colonne
    bande = W * croquis.hauteur(d) / croquis.CHAMP
    T = hh + tete + bande
    fig = plt.figure(figsize=(W / dpi, T / dpi), dpi=dpi, facecolor=IVOIRE)
    plt.rcParams["font.family"] = "DejaVu Sans"
    croquis.dessiner(d, p, fig.add_axes([0, 0, 1, bande / T]))
    ax = fig.add_axes([0, bande / T, lw / W, hh / T])
    ax.set_xlim(x0, x1), ax.set_ylim(z1, z0), ax.axis("off")
    plt.rcParams["font.family"] = "DejaVu Sans"

    # Relief : même base pour toutes, la teinte du sol est celle de la région.
    n = max(2, int(3 * 10 * k / 6))
    X, Z = np.linspace(x0, x1, int(L / 4)), np.linspace(z0, z1, int(H / 4))
    XX, ZZ = np.meshgrid(X, Z)
    h = ndi.gaussian_filter(p.R.h(XX, ZZ), 1.5)
    c = d.get("couleurs", {})
    cm = LinearSegmentedColormap.from_list("sol", c.get("sol", ["#b9c98a", "#cfd3a0", "#d9cfa8", "#c9b795"]))
    ombre = LightSource(315, 48).hillshade(-h, vert_exag=1.6, dx=4, dy=-4) if False else LightSource(315, 45).hillshade(h[::-1], vert_exag=1.5, dx=4, dy=4)[::-1]
    bas, haut = np.percentile(h, [1, 99])
    rvb = cm((h - bas) / max(haut - bas, 12))[..., :3]
    rvb = np.clip(rvb * (.62 + .50 * ombre[..., None]), 0, 1)
    ax.imshow(np.round(rvb * 40) / 40, extent=(x0, x1, z1, z0), interpolation="bilinear", zorder=0)
    amp = haut - bas
    pas = next(q for q in (2, 5, 10, 20, 50, 100) if amp / q < 26)
    niveaux = np.arange(math.floor(h.min() / pas) * pas, h.max() + pas, pas)
    if len(niveaux) > 1:
        co = ax.contour(X, Z, h, niveaux, colors=ENCRE, linewidths=.7, alpha=.28, zorder=1)
        ax.clabel(co, co.levels[::2], fontsize=9, fmt="%d", inline_spacing=2)
    m = ndi.gaussian_filter(p.R.eau.astype(float), .8)
    ax.contourf(p.R.X, p.R.Z, m, [.5, 2], colors=[c.get("eau", "#5f9fb5")], zorder=2, antialiased=True)
    ax.contour(p.R.X, p.R.Z, m, [.5], colors=[c.get("rive", "#2f6478")], linewidths=1.6, zorder=2)
    for t in d.get("relief", []):
        if t["genre"] == "eau_a_creuser":
            ax.add_patch(PathPatch(_chemin(Polygon(t["forme"], t.get("trous"))), fc=t.get("couleur", c.get("eau", "#5f9fb5")), ec="#184a60", lw=1.6, zorder=2.2))
        elif t["genre"] == "plateforme":
            ax.add_patch(PathPatch(_chemin(Polygon(t["forme"])), fc="none", ec="#7a3d1a", lw=1.3, ls=(0, (6, 4)), alpha=.75, zorder=3.2))

    # Zones
    vus = []
    for z in d.get("zones", []):
        g, coul = z["genre"], ZONES.get(z["genre"], "#d0c49a")
        f = Polygon(z["forme"])
        ax.add_patch(PathPatch(_chemin(f), fc=coul, ec=ENCRE if g != "trace" else "none", lw=.5, alpha=.88 if g != "trace" else .55, zorder=3 if g != "trace" else 2.9))
        if g not in vus:
            vus.append(g)
        if g in ("ble", "labour", "vigne", "potager", "lin", "foin", "colza"):
            r = f.minimum_rotated_rectangle.exterior.coords
            a, b, e = np.array(r[0]), np.array(r[1]), np.array(r[2])
            if math.dist(a, b) < math.dist(b, e):
                a, b, e = b, e, np.array(r[3])
            nb, s = int(math.dist(b, e) / 7), []
            for i in range(1, nb):
                q = LineString([a + (e - b) * i / nb, b + (e - b) * i / nb]).intersection(f)
                s += [np.asarray(w.coords) for w in getattr(q, "geoms", [q]) if w.geom_type == "LineString" and not w.is_empty]
            ax.add_collection(LineCollection(s, colors=ENCRE, linewidths=.45, alpha=.35, zorder=3))
        elif g in ("verger", "bosquet", "arbre_geant"):
            bx = f.bounds
            pts = [(u + 5 * math.sin(v), v + 4 * math.cos(u)) for u in np.arange(bx[0] + 8, bx[2], 19) for v in np.arange(bx[1] + 8, bx[3], 19)]
            pts = [] if d.get("arbres") else [q for q in pts if f.buffer(-5).contains(Point(q))]
            if pts:
                ax.scatter(*zip(*pts), s=(11 * k) ** 2 * .55, c="#4f7c3b", edgecolors="#33521f", linewidths=.5, zorder=3.1)
        if z["nom"] and f.area * k * k > 16000 and z["nom"] not in [t.get_text() for t in ax.texts]:
            q = f.representative_point()
            _halo(ax.text(q.x, q.y, z["nom"], fontsize=11, style="italic", color=ENCRE, ha="center", va="center", zorder=9), 2.5)

    # Arbres placés : la couronne à sa vraie taille.
    for nom, l in d.get("arbres", {}).items():
        m = p.M.get(nom)
        r0 = (min(m.largeur, m.profondeur) if m else 30) / 2 * .82
        geant = bool(m) and m.h > 60
        for x, z, _, e in l:
            if x0 - 20 < x < x1 + 20 and z0 - 20 < z < z1 + 20:
                t = (x * 7.3 + z * 3.1) % 1
                ax.add_patch(plt.Circle((x + 2, z + 3), r0 * e, fc="#22331a", ec="none", alpha=.22, zorder=3.05))
                ax.add_patch(plt.Circle((x, z), r0 * e, fc=("#3f6b35", "#4a7a3c", "#557f3f")[int(t * 3)] if geant else ("#6b9150", "#78995a", "#5f8a4c")[int(t * 3)],
                                        ec="#2f4a22", lw=.7, alpha=.95, zorder=3.1 + (geant * .05)))
                ax.add_patch(plt.Circle((x - r0 * e * .25, z - r0 * e * .25), r0 * e * .5, fc="#ffffff", ec="none", alpha=.10, zorder=3.2))

    for q in d.get("lignes_eau", []):
        a = np.array(q["axe"], float)
        ax.plot(a[:, 0], a[:, 1], color="white", lw=2.6, ls=(0, (5, 4)), alpha=.85, zorder=2.6)
        for u in q.get("arrets", []):
            ax.plot(*u, "o", ms=13, mfc="#1f6f8a", mec="white", mew=2, zorder=7.4)

    # Rues : une bordure sombre, puis la chaussée.
    ordre = sorted(d["rues"].items(), key=lambda q: (q[1].get("niveau", 0), q[1]["largeur"]))
    for nom, r in ordre:
        q = p.bandes[nom]
        zo = 2.9 if p.etages and r.get("etage", 0) == 0 else 6.4 if r["genre"] in ("passerelle", "pont", "rampe") else 4
        ax.add_patch(PathPatch(_chemin(q.buffer(1.1)), fc="#6b5236", ec="none", zorder=zo, alpha=.9))
    for q in d.get("planchers", []):  # planches dans les arbres : plus clair quand c'est plus haut
        f, t = Polygon(q["forme"]), (q["y"] - d["planchers_y"][0]) / max(1, d["planchers_y"][1] - d["planchers_y"][0])
        ax.add_patch(PathPatch(_chemin(f), fc="#1c2a1c", ec="none", alpha=.35, zorder=3.5, transform=ax.transData))
        ax.add_patch(PathPatch(_chemin(f), fc=plt.cm.colors.to_hex(np.array([.50, .36, .22]) * (1 - t) + np.array([.90, .74, .50]) * t), ec="#3a2716", lw=1.6, zorder=3.6))
    for f in p.places:
        ax.add_patch(PathPatch(_chemin(f.buffer(1.2)), fc="#6b5236", ec="none", zorder=4))
    for q in d.get("vides", []):
        ax.add_patch(PathPatch(_chemin(Polygon(q["forme"])), fc=q.get("couleur", "#27402c"), ec="#2a1a0e", lw=2.2, zorder=4.35))
    for nom, r in ordre:
        zo = 2.95 if p.etages and r.get("etage", 0) == 0 else 6.5 if r["genre"] in ("passerelle", "pont", "rampe") else 4.2
        ax.add_patch(PathPatch(_chemin(p.bandes[nom]), fc=GENRES.get(r["genre"], "#f3e2b9"), ec="none", zorder=zo))
    for f in p.places:
        ax.add_patch(PathPatch(_chemin(f), fc="#ffe9b3", ec="none", zorder=4.3))
    for o in d.get("ouvrages", []):
        for t in o.get("traits", []):
            ax.plot(*zip(*t), color=o.get("couleur", "#b8702a"), lw=o.get("epaisseur", 2.4), solid_capstyle="round", zorder=4.6)
    # Marches : là où la rue monte de plus de 35 %.
    traits = []
    for nom, r in d["rues"].items():
        a, axe = p.axes[nom], r["axe"]
        if r["genre"] == "passerelle" or not r.get("profil"):
            continue
        s = np.arange(3, a.length, 5)
        hs = np.interp(s, [a.project(Point(q)) for q in axe], r["profil"])
        pente = np.abs(np.gradient(hs, 5)) if len(s) > 2 else np.zeros(len(s))
        for u, v in zip(s, pente):
            if v > .35 or r["genre"] == "escalier":
                q, w = a.interpolate(max(0, u - 1)), a.interpolate(min(a.length, u + 1))
                L2 = math.dist(q.coords[0], w.coords[0]) or 1
                nx, nz = -(w.y - q.y) / L2 * r["largeur"] / 2, (w.x - q.x) / L2 * r["largeur"] / 2
                traits.append([(q.x - nx, q.y - nz), (q.x + nx, q.y + nz)])
        if r["genre"] in ("passerelle", "pont"):
            continue
    ax.add_collection(LineCollection(traits, colors="#7a4a22", linewidths=1.0, zorder=4.4))

    # Bâtiments
    for i, l in enumerate(p.lots):
        f, m = p.formes[i], p.M[l["nom"]]
        zo = 5 + (l.get("niveau", 0) > 0) * 1.7
        coul = "#b9ab8c" if l.get("decor") else ETATS[m.etat]
        if l.get("tronc"):
            q, w = f.centroid, m.largeur / 2
            for s, c_ in ((1.0, "#2c1d12"), (.86, "#5b4028"), (.45, "#7a5a3a")):
                ax.add_patch(plt.Circle((q.x, q.y), w * s, fc=c_, ec="none", zorder=5.2))
            continue
        ax.add_patch(PathPatch(_chemin(f), fc=coul, ec=ENCRE if not l.get("unique") else "#000000", lw=2.4 if l.get("unique") else .9, zorder=zo,
                               alpha=.55 if l.get("sur_rue") and f.area > 9000 and not m.contour else 1))
        a, b = m.monde(l["x"], l["z"], l["lacet"], (m.x0, m.z1)), m.monde(l["x"], l["z"], l["lacet"], (m.x1, m.z1))
        if m.contour and m.largeur > 100:
            a = b
        elif m.contour:  # rond : un simple trait devant la porte
            w = m.largeur * .16
            a, b = (m.monde(l["x"], l["z"], l["lacet"], (q, max(c_[1] for c_ in m.contour))) for q in (-w, w))
        ax.plot(*zip(a, b), color="#ffe27a", lw=2.6, zorder=zo + .05, solid_capstyle="butt")
        o = m.monde(l["x"], l["z"], l["lacet"], m.porte)
        ax.plot(*o, "o", ms=max(2.5, 3.2 * k), color="#1d120a", zorder=zo + .06)
        if numeros and not l.get("decor"):
            t = min(m.largeur, m.profondeur) * k * .30
            c0 = f.centroid
            taille = float(np.clip(t if not l.get("unique") else t * 1.05, 6.5, 24))
            ax.text(c0.x, c0.y, str(l.get("n", i + 1)), fontsize=taille, color="white", weight="bold", ha="center", va="center", zorder=zo + .1, clip_on=True)

    for q in d.get("points", []):
        if q["genre"] == "lumiere":
            ax.plot(q["x"], q["z"], "o", ms=max(3, 3.0 * k), mfc="#ffd23c", mec="#7a5200", mew=.6, zorder=7.5)
        elif q["genre"] == "pnj":
            ax.plot(q["x"], q["z"], "s", ms=max(5, 4.5 * k), mfc="#ffffff", mec="#111111", mew=1.2, zorder=7.6)
        elif q["genre"] == "arrivee":
            ax.plot(q["x"], q["z"], "*", ms=26, mfc="#ff5a36", mec="white", mew=1.4, zorder=7.7)
        elif q["genre"] == "histoire":
            ax.plot(q["x"], q["z"], "D", ms=max(8, 6 * k), mfc="#8c4bb0", mec="white", mew=1.2, zorder=7.6)

    # Noms des rues et des places
    libres = STRtree(p.formes)
    poses = []
    for nom, r in sorted(d["rues"].items(), key=lambda q: -p.axes[q[0]].length):
        a = p.axes[nom]
        taille = float(np.clip(r["largeur"] * k * .52, 8, 15))
        besoin = len(nom) * taille * .86 / k
        if nom.startswith("Venelle") or a.length < besoin * 1.15 or r["genre"] == "sentier" and a.length < besoin * 1.5:
            continue
        for part in (.5, .35, .65, .25, .75):
            q, u, v = a.interpolate(part, normalized=True), a.interpolate(a.length * part - besoin / 2), a.interpolate(a.length * part + besoin / 2)
            if not (x0 + 40 < q.x < x1 - 40 and z0 + 40 < q.y < z1 - 40) or any(math.dist((q.x, q.y), w) < besoin * .7 for w in poses):
                continue
            ang = -math.degrees(math.atan2(v.y - u.y, v.x - u.x))
            ang = (ang + 90) % 180 - 90
            _halo(ax.text(q.x, q.y, nom, fontsize=taille, color="#4a2d12", ha="center", va="center", rotation=ang, zorder=8, weight="bold"), 2)
            poses.append((q.x, q.y))
            break
    for nom, f in [(d["nom_place"], p.places[0]), *[(n, p.places[1 + i]) for i, n in enumerate(d.get("places", {}))]]:
        q = f.representative_point() if not f.contains(f.centroid) else f.centroid
        _halo(ax.text(q.x, q.y, nom, fontsize=15 if nom == d["nom_place"] else 12 if f.area > 1800 else 9.5, weight="bold", color="#7a1f0c", ha="center", va="center", zorder=9), 3.2)
    for e in d.get("etiquettes", []):
        _halo(ax.text(e["x"], e["z"], e["texte"], fontsize=e.get("taille", 14), style="italic", color=e.get("couleur", ENCRE), ha="center", va="center", zorder=9), 3)

    # Direction des repères vus de la place
    v = controle.vues(p)
    cx, cz = p.places[0].centroid.coords[0]
    faits = []
    for q in v[:6]:
        if q["genre"] == "local":
            continue
        g = next(r for r in controle.REPERES if r[0] == q["repere"])
        ux, uz = g[1] - cx, g[2] - cz
        L2 = math.hypot(ux, uz)
        ux, uz = ux / L2, uz / L2
        t = min([abs(((x1 - 95 if ux > 0 else x0 + 95) - cx) / ux) if abs(ux) > 1e-6 else 1e9,
                 abs(((z1 - 60 if uz > 0 else z0 + 60) - cz) / uz) if abs(uz) > 1e-6 else 1e9, L2])
        ex, ez = cx + ux * t, cz + uz * t
        ax.annotate("", (ex, ez), (ex - ux * 90, ez - uz * 90), arrowprops=dict(arrowstyle="-|>,head_width=.7,head_length=1.1", color="#8a1c1c", lw=3.2), zorder=9.5)
        dist = f"{q['distance'] / 1000:.1f} km".replace(".", ",") if q["distance"] > 1500 else f"{q['distance']} studs"
        r_ = 110 / max(k, .6)
        while any(math.dist((ex - ux * r_, ez - uz * r_), w) < 170 / k for w in faits) and r_ < 900:
            r_ += 30
        faits.append((ex - ux * r_, ez - uz * r_))
        _halo(ax.text(ex - ux * r_, ez - uz * r_, f"{q['repere']}\n{dist}", fontsize=12, weight="bold", color="#8a1c1c", ha="center", va="center", zorder=9.6), 3)
    for q in d.get("perspectives", []):
        ax.add_patch(PathPatch(_chemin(Polygon(q["forme"])), fc="#8a1c1c", ec="#8a1c1c", lw=1.4, ls=(0, (2, 4)), alpha=.13, zorder=4.6))
    # Échelle et nord
    e = next(q for q in (500, 200, 100, 50) if q < L / 4)
    sx, sz = x0 + 40 / k, z1 - 45 / k
    ax.add_patch(plt.Rectangle((sx - 18 / k, sz - 52 / k), e + 36 / k, 80 / k, fc=IVOIRE, ec=ENCRE, lw=1, alpha=.92, zorder=10))
    for i in range(4):
        ax.add_patch(plt.Rectangle((sx + e * i / 4, sz), e / 4, 12 / k, fc=ENCRE if i % 2 == 0 else "white", ec=ENCRE, zorder=11))
    ax.text(sx, sz - 10 / k, "0", fontsize=13, ha="center", zorder=11), ax.text(sx + e, sz - 10 / k, f"{e} studs", fontsize=13, ha="right", zorder=11)
    nx, nz = x1 - 60 / k, z0 + 110 / k
    ax.add_patch(plt.Circle((nx, nz), 46 / k, fc=IVOIRE, ec=ENCRE, lw=1.2, alpha=.92, zorder=10))
    ax.add_patch(plt.Polygon([(nx, nz - 38 / k), (nx - 13 / k, nz + 14 / k), (nx, nz + 5 / k)], fc=ENCRE, zorder=11))
    ax.add_patch(plt.Polygon([(nx, nz - 38 / k), (nx + 13 / k, nz + 14 / k), (nx, nz + 5 / k)], fc="white", ec=ENCRE, zorder=11))
    ax.text(nx, nz + 32 / k, "N", fontsize=15, weight="bold", ha="center", va="center", zorder=11)

    # Titre
    a2 = fig.add_axes([0, (hh + bande) / T, 1, tete / T])
    a2.set_xlim(0, W), a2.set_ylim(0, tete), a2.axis("off")
    a2.add_patch(plt.Rectangle((0, 0), W, tete, fc=ENCRE))
    a2.text(34, 60, d["nom"], fontsize=36, color=IVOIRE, weight="bold", va="center", family="DejaVu Serif")
    a2.text(W - 30, 72, d.get("sous_titre", ""), fontsize=18, color="#f0d9a0", va="center", ha="right", style="italic")
    batis = [l for l in p.lots if not l.get("decor")]
    a2.text(W - 30, 34, f"{len(batis)} bâtiments, {len({l['nom'] for l in batis})} modèles, {len(d['rues'])} rues. Proposition d'Atelier, rien n'est posé.",
            fontsize=14, color="#d8cbb0", va="center", ha="right")

    # Légende
    a3 = fig.add_axes([lw / W, bande / T, colonne / W, hh / T])
    ns_ = sum(bool(l.get("unique") and not l.get("decor")) for l in p.lots)
    ek = min(1.42, max(1.0, hh / (ns_ * 27 + 900)))  # peu de bâtiments uniques : la légende grossit
    hh, colonne = hh / ek, colonne / ek
    a3.set_xlim(0, colonne), a3.set_ylim(hh, 0), a3.axis("off")
    pc, pq = (colonne - 40) / 2, (colonne - 40) / 4
    ecrire = a3.text
    a3.text = lambda *a, fontsize=12, **q: ecrire(*a, fontsize=fontsize * ek, **q)
    y = [38]

    def ligne(t, taille=14, saut=26, x=28, **q):
        a3.text(x, y[0], t, fontsize=taille, va="center", color=q.pop("color", ENCRE), **q)
        y[0] += saut
    ligne("Bâtiments uniques", 19, 34, weight="bold")
    uniques = [l for l in p.lots if l.get("unique") and not l.get("decor")]
    place = hh - 38 - 34 - 620
    saut = min(27, place / max(1, len(uniques)))  # la suite de la légende demande environ 620 points
    taille = min(13.5, saut * .55)
    for l in uniques:
        a3.text(66, y[0], str(l["n"]), fontsize=taille, weight="bold", ha="right", va="center", color=ETATS[p.M[l["nom"]].etat])
        t = l.get("titre") or l["nom"].replace("_", " ")
        s = l.get("service")
        a3.text(78, y[0], (t + (f"  [{controle_nom(s)}]" if s else ""))[:66], fontsize=taille, va="center", color=ENCRE)
        y[0] += saut
    y[0] += 14
    ligne("Couleurs", 17, 32, weight="bold")
    n_ = collections.Counter(p.M[l["nom"]].etat for l in batis)
    for e_, t in NOMS_ETATS.items():
        if n_[e_]:
            a3.add_patch(plt.Rectangle((28, y[0] - 9), 26, 18, fc=ETATS[e_], ec=ENCRE))
            ligne(f"{t} : {n_[e_]}", 13, 25, 66)
    a3.plot([28, 54], [y[0], y[0]], color="#e0b52e", lw=4)
    ligne("façade ; le point noir est la porte", 13, 25, 66)
    genres = [g for g in GENRES if any(r["genre"] == g for r in d["rues"].values())]
    for i, g in enumerate(genres):
        a3.add_patch(plt.Rectangle((28 + (i % 2) * pc, y[0] - 9), 26, 18, fc=GENRES[g], ec="#6b5236", lw=2))
        l3 = sorted({r["largeur"] for r in d["rues"].values() if r["genre"] == g})
        a3.text(62 + (i % 2) * pc, y[0], f"{g} {l3[0]:g}" + (f" à {l3[-1]:g}" if len(l3) > 1 else ""), fontsize=13, va="center", color=ENCRE)
        if i % 2 == 1 or i == len(genres) - 1:
            y[0] += 25
    for i, g in enumerate(vus):
        a3.add_patch(plt.Rectangle((28 + (i % 4) * pq, y[0] - 9), 26, 18, fc=ZONES.get(g, "#d0c49a"), ec=ENCRE))
        a3.text(62 + (i % 4) * pq, y[0], NOMS_ZONES.get(g, g), fontsize=13, va="center", color=ENCRE)
        if i % 4 == 3 or i == len(vus) - 1:
            y[0] += 25
    if d.get("lignes_eau"):
        a3.plot([28, 62], [y[0], y[0]], color="#1f6f8a", lw=5), a3.plot([28, 62], [y[0], y[0]], color="white", lw=2.4, ls=(0, (3, 2)))
        a3.plot(41 + pc, y[0], "o", ms=12, mfc="#1f6f8a", mec="white", mew=2)
        a3.text(72, y[0], "ligne de barques", fontsize=12.5, va="center", color=ENCRE), a3.text(62 + pc, y[0], "arrêt de barque", fontsize=12.5, va="center", color=ENCRE)
        y[0] += 27
    if d.get("arbres"):
        a3.plot(41, y[0], "o", ms=15, mfc="#4a7a3c", mec="#2f4a22")
        a3.plot(41 + pc, y[0], "o", ms=11, mfc="#78995a", mec="#2f4a22")
        a3.text(62, y[0], "arbre géant", fontsize=12.5, va="center", color=ENCRE)
        a3.text(62 + pc, y[0], "arbre", fontsize=12.5, va="center", color=ENCRE)
        y[0] += 27
    for m_, coul, t in (("o", "#ffd23c", "lumière"), ("s", "#ffffff", "personnage"), ("D", "#8c4bb0", "histoire"), ("*", "#ff5a36", "arrivée")):
        i = "osD*".index(m_)
        a3.plot(40 + i * pq, y[0], m_, ms=13, mfc=coul, mec=ENCRE)
        a3.text(58 + i * pq, y[0], t, fontsize=12.5, va="center", color=ENCRE)
    y[0] += 27
    ligne("Traits serrés : marches. Pointillés bruns : terrain à aplanir.", 12.5, 24)
    ligne("Courbes : sol tous les %d studs. Couloir rosé : vue à garder libre." % pas, 12.5, 24)
    # Maisons ordinaires : où va chaque modèle.
    groupes = collections.defaultdict(list)
    for l in batis:
        if not l.get("unique"):
            groupes[l["nom"]].append(l["n"])
    if groupes:
        y[0] += 14
        ligne(f"Maisons, par modèle (nom : {d['ville']}_…)", 15.5, 30, weight="bold")
        lignes = []
        for nom, ns in sorted(groupes.items()):
            t = f"{nom.removeprefix(d['ville'] + '_')} : " + ", ".join(map(str, ns))
            while len(t) > 66:
                c_ = t.rfind(",", 0, 65) + 1
                lignes.append(t[:c_])
                t = "        " + t[c_:].strip()
            lignes.append(t)
        reste = hh - y[0] - 14
        saut = min(22, reste / len(lignes))
        if saut < 11 and reste > 40:  # trop de modèles : on garde le compte seul, sur deux colonnes
            lignes = [f"{nom} : {len(ns)}" for nom, ns in sorted(groupes.items())]
            saut = min(22, reste / math.ceil(len(lignes) / 3))
            for i, t in enumerate(lignes):
                m_ = math.ceil(len(lignes) / 3)
                a3.text(28 + (i // m_) * 290, y[0] + (i % m_) * saut, t, fontsize=min(11.5, saut * .55), va="center", color=ENCRE)
        else:
            for i, t in enumerate(lignes):
                a3.text(28, y[0] + i * saut, t, fontsize=min(11.5, saut * .55), va="center", color=ENCRE)
    fig.savefig(sortie, dpi=dpi, facecolor=IVOIRE)
    plt.close(fig)
    brut = Image.open(sortie).convert("RGB")
    # Palette réduite pour le poids, mais les couleurs de la légende y restent toutes.
    cles = [*GENRES.values(), *ZONES.values(), *ETATS.values(), "#8c4bb0", "#ff5a36", "#8a1c1c", "#7a1f0c", ENCRE, IVOIRE]
    cles = [tuple(int(q[i:i + 2], 16) for i in (1, 3, 5)) for q in dict.fromkeys(cles)]
    pal = Image.new("P", (1, 1))
    base = brut.resize((brut.width // 3, brut.height // 3)).quantize(256 - len(cles)).getpalette()[:3 * (256 - len(cles))]
    pal.putpalette(base + [v for q in cles for v in q])
    im = brut.quantize(palette=pal, dither=Image.Dither.NONE)
    im.save(sortie, optimize=True)
    return im.size


NOMS_ZONES = {"clos": "cour murée", "rempart": "rempart", "ombre": "voiles d'ombre", "trace": "ancien camp", "ble": "blé", "pature": "pâture", "arbre_geant": "futaie", "marche": "marché", "cimetiere": "cimetière", "sechoir": "séchoirs",
              "greve": "grève", "roseliere": "roselière", "carriere": "carrière", "place_libre": "sol libre", "foire": "fête"}


def controle_nom(s):
    return {"ecurie": "écurie du passeur", "maitre": "maison du maître", "porte_fermee": "porte fermée", "garde": "poste de garde",
            "coffre": "coffre de ville", "hospice": "guérisseur", "auberge": "auberge, contrats", "halle": "halle, marché", "forge": "forge"}.get(s, s)
