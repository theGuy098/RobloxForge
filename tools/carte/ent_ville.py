"""Entrées des donjons dans le monde (préfixe ent_) : placement sur le relief figé, terre-plein d'attente, panneau
bilingue, lumières, chemin depuis la route la plus proche. Aucun terrain modifié (le poseur emploie sol=garder).

    python3 tools/carte/ent_ville.py            calcule, contrôle, écrit docs/plans_villes/entrees/ et les planches
    python3 tools/carte/ent_ville.py --sans-image

Repère Roblox : y en haut ; un lacet de 0 tourne la façade vers +Z, de 90 vers +X."""
import json
import math
import pathlib
import re
import subprocess
import sys
import tempfile

import numpy as np
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import couverture as cv
import ent_rendu as er
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/entrees"
APERCU = R / "art/preview/carte"
PAD_L, PAD_P = 30.0, 24.0  # largeur et profondeur du terre-plein
PENTE_MAX = 0.9  # montée sur avancée, au plus, le long d'un chemin (42 degrés)
TALUS_MAX = 1.8  # même chose à moins de 100 studs d'une route (talus de la route)
PLAFOND = 500_000

# modele : (dossier, décalage à droite, décalage vers l'avant, lacet en plus). Repère de la porte, façade vers l'avant.
# « repere » : grand modèle posé au point des données ; les pièces de l'entrée vont devant sa façade.
SITES = {
    "souterrains_de_la_sylve": dict(
        cle="sylve", fr="Souterrains de la Sylve", en="Beneath the Greywood", niv=(20, 30), point=(-248, -11270),
        donnees=(-1000, -10830), cherche=140,
        pieces=[("portail_racines", "tropical", 0, 0, 0), ("arche_temple", "tropical", 0, -34, 0),
                ("colonnes_ruinees", "tropical", -42, -12, 20), ("colonnes_ruinees", "tropical", 42, -12, -20)]),
    "galeries_du_phare": dict(
        cle="phare", fr="Galeries du Phare", en="The Lighthouse Galleries", niv=(30, 42), point=(-27000, 3500),
        donnees=(-27000, 3530), repere=("Repere_PharBrisants", "reperes_a"), vers=270, cherche=130,
        pieces=[("falaise_arche_b", "rochers", 0, 0, 0)]),
    "moulins_de_la_digue": dict(
        cle="digue", fr="Moulins de la Digue", en="Dike Mills", niv=(25, 40), point=(-13450, 16350),
        donnees=(-13450, 16350), cherche=160,
        pieces=[("arche_brisee", "ruines_champs", 0, 0, 0), ("maison_ancien_moulin", "brechemoulin", -44, -14, 20),
                ("maison_ancien_moulin", "brechemoulin", 46, -22, -15), ("mur_eboule", "ruines_champs", -22, -10, 0),
                ("mur_eboule", "ruines_champs", 23, -12, 0)]),
    "marais_des_noyes": dict(
        cle="marais", fr="Marais des Noyés", en="Marsh of the Drowned", niv=(42, 58), point=(20400, 19400),
        donnees=(20400, 19400), cherche=200,
        pieces=[("cote_titan_arc", "ruines_bataille", 0, -46, 0), ("arbre_tordu_c", "terres_corrompues", -36, 4, 0),
                ("arbre_tordu_c", "terres_corrompues", 38, 8, 130), ("monolithe_runique", "terres_corrompues", -20, 10, 0),
                ("monolithe_runique", "terres_corrompues", 20, 10, 0)]),
    "kourgane_du_premier_khan": dict(
        cle="kourgane", fr="Kourgane du Premier Khan", en="Kurgan of the First Khan", niv=(58, 75),
        point=(-14500, 2000), donnees=(-14500, 2000), repere=("Repere_KourganeKhan", "reperes_a"), cherche=40,
        pieces=[("menhir_grave", "rochers", -22, 0, 0), ("menhir_grave", "rochers", 22, 0, 0)]),
    "archives_ensablees": dict(
        cle="archives", fr="Archives Ensablées", en="The Buried Archives", niv=(75, 100), point=(3000, 22500),
        donnees=(3000, 22500), repere=("Repere_SphingeSable", "reperes_a"), cherche=60,
        pieces=[("ruine_arche_sable", "aride", 0, 0, 0), ("obelisque_balise", "aride", -30, 0, 0),
                ("obelisque_balise", "aride", 30, 0, 0)]),
    "col_gele": dict(
        cle="col", fr="Col Gelé", en="Frozen Pass", niv=(100, 125), point=(600, -17200), donnees=(600, -17200),
        cherche=200, loin_route=70,
        pieces=[("arche_glace_b", "glace_cristaux", 0, 0, 0), ("arche_glace_a", "glace_cristaux", 0, -34, 0)]),
    "temple_colosse": dict(
        cle="temple", fr="Temple-Colosse", en="Colossus Temple", niv=(125, 145), point=(22500, -6000),
        donnees=(22500, -6000), repere=("temple_colosse", "reperes_b"), cherche=120, marge=0.4, depuis="route_des_racines", vers=70,
        pieces=[("arche_temple", "tropical", 0, 0, 0)]),
    "faille_d_ardent": dict(
        cle="faille", fr="Faille d'Ardent", en="Ardent's Rift", niv=(145, 165), point=(11000, 5250),
        donnees=(11000, 5250), cherche=220, fumee=True,
        pieces=[("forge_naturelle", "volcan", 0, -26, 0), ("fumerolle_cheminee", "volcan", -32, 4, 0),
                ("fumerolle_cheminee", "volcan", 32, 4, 0), ("basalte_colonnes_a", "volcan", -46, -14, 30),
                ("basalte_colonnes_a", "volcan", 46, -14, -30)]),
    "enclume_fendue": dict(
        cle="enclume", fr="Enclume Fendue", en="The Split Anvil", niv=(165, 185), point=(-20500, -20000),
        donnees=(-20500, -20000), cherche=200,
        pieces=[("porte_col_ruinee", "ruines_bataille", 0, -18, 0)]),
}


def fr_n(v):
    return f"{v:.1f}"


# ---------------------------------------------------------------------------------------------- modèles
_MODELES = {}


def modele(nom, dom):
    """Triangles (n,3,3) et couleurs (n,3) d'un modèle, repère du modèle."""
    if nom not in _MODELES:
        man = {x["nom"]: x for x in imp.manifeste(dom)["modeles"]}[nom]
        col = man.get("couleurs_defaut", {})
        t = cv.triangles(imp.CARTE / dom / man.get("fichier", nom + ".glb"))
        f = np.concatenate(list(t.values())).astype(float)
        c = np.concatenate([np.tile(col.get(k, (150, 150, 150)), (len(v), 1)) for k, v in t.items()]).astype(float)
        # Points de surface (un tous les 1,5 stud environ) pour les contrôles de dégagement.
        a, b, d = f[:, 0], f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]
        aire = np.linalg.norm(np.cross(b, d), axis=1) / 2
        n = np.minimum(np.ceil(aire / 1.5).astype(int) + 1, 400)
        rng = np.random.default_rng(1)
        qui = np.repeat(np.arange(len(f)), n)
        u, v = rng.random(len(qui)), rng.random(len(qui))
        hors = u + v > 1
        u[hors], v[hors] = 1 - u[hors], 1 - v[hors]
        pts = a[qui] + b[qui] * u[:, None] + d[qui] * v[:, None]
        _MODELES[nom] = (f, c, pts)
    return _MODELES[nom]


def tourne(p, lacet):
    a = math.radians(lacet)
    m = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    return p @ m.T


def axes(lacet):
    """(droite, avant) dans le plan x,z pour une façade tournée de `lacet`. Droite = à droite de qui fait face."""
    a = math.radians(lacet)
    avant = np.array([math.sin(a), math.cos(a)])
    return np.array([-avant[1], avant[0]]), avant


# ---------------------------------------------------------------------------------------------- relief
class Relief:
    def __init__(self, x0, x1, z0, z1, pas):
        x0, z0 = math.floor(x0 / pas) * pas, math.floor(z0 / pas) * pas
        x1, z1 = math.ceil(x1 / pas) * pas, math.ceil(z1 / pas) * pas
        with tempfile.TemporaryDirectory() as t:
            f = pathlib.Path(t) / "r.json"
            subprocess.run(["lune", "run", str(R / "tools/carte/ent_relief.luau"),
                            *map(str, (x0, x1, z0, z1, f, pas))], check=True, capture_output=True, cwd=R,
                           stdin=subprocess.DEVNULL, timeout=600)
            r = json.loads(f.read_text())
        self.x0, self.z0, self.pas, self.w, self.d = x0, z0, pas, r["w"], r["d"]
        self.h = np.array(r["hauteurs"], float).reshape(self.d, self.w) / 10
        e = np.array(r["eaux"], float).reshape(self.d, self.w) / 10
        self.eau = e > self.h
        self.routes = r["routes"]

    def _lire(self, grille, x, z, ordre):
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
        c = [(z.ravel() - self.z0) / self.pas - 0.5, (x.ravel() - self.x0) / self.pas - 0.5]
        return ndi.map_coordinates(grille, c, order=ordre, mode="nearest").reshape(x.shape)

    def y(self, x, z):
        return self._lire(self.h, x, z, 1)

    def mouille(self, x, z):
        return self._lire(self.eau.astype(float), x, z, 0) > 0.5


def routes_du_jeu():
    s = (R / "src/shared/data/carte/Routes.lua").read_text(encoding="utf-8")
    out = []
    for m in re.finditer(r'id = "([a-z_]+)",\s*type = "[a-z]+",\s*points = "([^"]*)"', s):
        out.append((m.group(1), np.array([[float(v) for v in p.split(",")] for p in m.group(2).split(";")])))
    return out


def rect_points(centre, droite, avant, larg, prof, pas=2.0):
    u = np.arange(-larg / 2, larg / 2 + 0.01, pas)
    v = np.arange(-prof / 2, prof / 2 + 0.01, pas)
    U, V = np.meshgrid(u, v)
    return (centre[0] + droite[0] * U + avant[0] * V).ravel(), (centre[1] + droite[1] * U + avant[1] * V).ravel()


# ---------------------------------------------------------------------------------------------- un site
def degagement(site, objets, centre, droite, avant, larg, prof, ymin, ymax):
    """Nombre de points de maillage dans le volume (rectangle tourné, entre ymin et ymax)."""
    n = 0
    for o in objets:
        p = o["pts"]
        d = p[:, [0, 2]] - centre
        dedans = (np.abs(d @ droite) < larg / 2) & (np.abs(d @ avant) < prof / 2) & (p[:, 1] > ymin) & (p[:, 1] < ymax)
        n += int(dedans.sum())
    return n


def objet(nom, dom, x, z, lacet, relief, y=None):
    f, c, pts = modele(nom, dom)
    sol = tourne(pts[pts[:, 1] < max(pts[:, 1].min(), -0.5) + 2.0], lacet)
    if y is None:
        h = relief.y(sol[:, 0] + x, sol[:, 2] + z)
        # Grands repères et porches : la base descend au quart bas du sol sous l'emprise, rien ne flotte à vue.
        y = float(np.percentile(h, 20))
    o = np.array([x, y, z])
    return {"nom": nom, "dom": dom, "x": x, "y": y, "z": z, "lacet": lacet % 360, "f": tourne(f, lacet) + o,
            "c": c, "pts": tourne(pts, lacet) + o, "tris": len(f)}


def chercher_porte(s, relief, routes_pts, lacet):
    """Point de porte le plus plat autour du point visé (porche + terre-plein), hors eau et hors route."""
    droite, avant = axes(lacet)
    px, pz = s["point"]
    r = s["cherche"]
    meilleur = None
    for dx in range(-r, r + 1, 8):
        for dz in range(-r, r + 1, 8):
            d = np.array([px + dx, pz + dz], float)
            xs, zs = rect_points(d + avant * 14, droite, avant, 50, 60, 4.0)
            if relief.mouille(xs, zs).any():
                continue
            h = relief.y(xs, zs)
            note = float(h.max() - h.min()) + math.hypot(dx, dz) / 60
            if routes_pts is not None and len(routes_pts):
                ecart = np.min(np.hypot(*(routes_pts - (d + avant * 14)).T))
                if ecart < s.get("loin_route", 45):
                    continue
            if meilleur is None or note < meilleur[0]:
                meilleur = (note, d, float(h.max() - h.min()))
    return meilleur[1], meilleur[2]


def chemin(s, but, fautes, routes, interdits=()):
    """Plus court chemin à pied d'un point de route au `but` (pente et eau comptées)."""
    tous = np.concatenate([p[:, :2] for _, p in routes])
    dmin = float(np.min(np.hypot(*(tous - but).T)))
    proches = tous[np.hypot(*(tous - but).T) < dmin * 1.35 + 400]
    lo, hi = np.minimum(proches.min(0), but), np.maximum(proches.max(0), but)
    marge = max(320.0, dmin * s.get("marge", 0.15))
    rel = Relief(lo[0] - marge, hi[0] + marge, lo[1] - marge, hi[1] + marge, 8)
    w, d, pas = rel.w, rel.d, rel.pas
    idx = np.arange(w * d).reshape(d, w)
    X, Z = np.meshgrid(rel.x0 + (np.arange(w) + 0.5) * pas, rel.z0 + (np.arange(d) + 0.5) * pas)
    bloque = rel.eau.copy()
    for x0, x1, z0, z1 in interdits:  # on ne traverse pas un grand repère
        bloque |= (X > x0) & (X < x1) & (Z > z0) & (Z < z1)
    li, co, va = [], [], []
    # Le long des routes taillées dans la pente, le talus est plus raide : on le franchit (le moins possible).
    talus = np.zeros(rel.h.shape, bool)
    for x, z in proches:
        i, j = int((x - rel.x0) / pas), int((z - rel.z0) / pas)
        talus[max(j - 12, 0):max(j + 13, 0), max(i - 12, 0):max(i + 13, 0)] = True
    for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = (slice(0, d - dj), slice(max(0, -di), w - max(0, di)))
        b = (slice(dj, d), slice(max(0, di), w - max(0, -di)))
        dist = pas * math.hypot(dj, di)
        pente = np.abs(rel.h[b] - rel.h[a]) / dist
        ok = (pente <= np.where(talus[a] | talus[b], TALUS_MAX, PENTE_MAX)) & ~bloque[a] & ~bloque[b]
        cout = dist * (1 + 12 * pente * pente)
        for u, v in ((a, b), (b, a)):
            li.append(idx[u][ok])
            co.append(idx[v][ok])
            va.append(cout[ok])
    g = coo_matrix((np.concatenate(va), (np.concatenate(li), np.concatenate(co))), shape=(w * d, w * d)).tocsr()

    def case(p):
        i = min(max(int((p[0] - rel.x0) / pas), 0), w - 1)
        j = min(max(int((p[1] - rel.z0) / pas), 0), d - 1)
        return j * w + i

    dans = proches[(proches[:, 0] > rel.x0) & (proches[:, 1] > rel.z0)]
    sources = sorted({case(p) for p in dans})
    dist, pred, _ = dijkstra(g, indices=sources, min_only=True, return_predecessors=True)
    fin = case(but)
    if not math.isfinite(dist[fin]):
        fautes.append(f"{s['cle']} : aucun chemin à pied depuis une route")
        return np.array([but, but]), rel, None
    suite = [fin]
    while pred[suite[-1]] >= 0:
        suite.append(pred[suite[-1]])
    pts = np.array([[rel.x0 + (k % w + 0.5) * pas, rel.z0 + (k // w + 0.5) * pas] for k in suite[::-1]])
    # Les pas de la grille sont gardés (chacun a sa pente contrôlée) ; deux pas alignés sont réunis.
    garde = [pts[0]]
    for k in range(1, len(pts) - 1):
        u, v = pts[k] - garde[-1], pts[k + 1] - pts[k]
        if abs(u[0] * v[1] - u[1] * v[0]) > 1e-6 or np.linalg.norm(pts[k + 1] - garde[-1]) > 24:
            garde.append(pts[k])
    pts = np.array(garde + [np.array(but, float)])
    depart = pts[0]
    ecart, route = min((float(np.min(np.hypot(*(p[:, :2] - depart).T))), n) for n, p in routes)
    return pts, rel, route


def construire(nom, s, routes, fautes):
    cle = s["cle"]
    if s.get("depuis"):  # la route la plus proche est derrière une barrière : on part de celle-ci
        routes = [(n, p) for n, p in routes if n == s["depuis"]]
    tous = np.concatenate([p[:, :2] for _, p in routes])
    px, pz = s["point"]
    proche = tous[int(np.argmin(np.hypot(tous[:, 0] - px, tous[:, 1] - pz)))]
    lacet = s.get("vers")
    if lacet is None:  # la façade regarde la route d'où l'on vient (au quart de cercle de 5 degrés près)
        lacet = round(math.degrees(math.atan2(proche[0] - px, proche[1] - pz)) / 5) * 5 % 360
    droite, avant = axes(lacet)
    demi = 1100 if "repere" in s else 420
    rel = Relief(px - demi, px + demi, pz - demi, pz + demi, 4 if demi < 600 else 8)
    pres = tous[np.hypot(tous[:, 0] - px, tous[:, 1] - pz) < demi * 1.5]
    objets = []
    if "repere" in s:
        rnom, rdom = s["repere"]
        grand = objet(rnom, rdom, px, pz, lacet, rel)
        objets.append(grand)
        f, _, _ = modele(rnom, rdom)
        devant = float(f[..., 2].max())
        s = dict(s, point=tuple(np.array([px, pz]) + avant * (devant + 24)))
    porte, relief_porte = chercher_porte(s, rel, pres, lacet)
    for mnom, dom, du, dv, dl in s["pieces"]:
        q = porte + droite * du + avant * dv
        objets.append(objet(mnom, dom, float(q[0]), float(q[1]), lacet + dl, rel))

    # Terre-plein : devant la porte, le premier recul libre de tout maillage.
    centre, dessus, base = None, 0.0, 0.0
    for recul in range(22, 120, 2):
        c = porte + avant * recul
        xs, zs = rect_points(c, droite, avant, PAD_L, PAD_P, 2.0)
        h = rel.y(xs, zs)
        haut = float(h.max()) + 0.3
        if degagement(s, objets, c, droite, avant, PAD_L + 2, PAD_P + 2, haut + 0.6, haut + 9) == 0:
            centre, dessus, base = c, haut, float(h.min()) - 1.5
            break
    if centre is None:
        fautes.append(f"{cle} : pas de place libre pour le terre-plein")
        centre = porte + avant * 40
        dessus, base = float(rel.y(*centre)) + 0.3, float(rel.y(*centre)) - 2
    if dessus - base > 10:
        fautes.append(f"{cle} : sol trop en pente sous le terre-plein ({dessus - base:.1f} studs)")
    if rel.mouille(*rect_points(centre, droite, avant, PAD_L, PAD_P, 2.0)).any():
        fautes.append(f"{cle} : terre-plein dans l'eau")
    # Passage entre le terre-plein et la porte : 6 de large, sans maillage de 1,5 à 7 studs au-dessus du sol.
    long = float(np.dot(centre - porte, avant)) - PAD_P / 2
    if "repere" not in s and long > 0:
        bouche = 0
        for k in np.arange(0, long + 1, 4.0):
            c = porte + avant * k
            y = float(rel.y(*c))
            bouche += degagement(s, objets, c, droite, avant, 6, 4, y + 2.2, y + 7)
        if bouche > 40:
            fautes.append(f"{cle} : passage vers la porte encombré ({bouche} points)")

    pieces, lampes, panneaux = [], [], []

    def bloc(genre, x, y, z, sx, sy, sz, lac=lacet, pente=0.0):
        pieces.append((genre, float(x), float(y), float(z), float(sx), float(sy), float(sz), float(lac),
                       float(pente)))

    def au_sol(du, dv):
        q = centre + droite * du + avant * dv
        return q, float(rel.y(*q))

    bloc("Dalle", centre[0], (dessus + base) / 2, centre[1], PAD_L, dessus - base, PAD_P)
    for du in (-PAD_L / 2 + 0.5, PAD_L / 2 - 0.5):
        q = centre + droite * du
        bloc("Bordure", q[0], dessus + 0.3, q[1], 1.0, 0.6, PAD_P)
    # Marches : devant et derrière, tant que le sol est plus bas de plus d'un stud.
    for sens in (1, -1):
        y, dv = dessus, PAD_P / 2
        for k in range(12):
            q, sol = au_sol(0, sens * (dv + 1.5))
            if y - sol <= 1.1:
                break
            y -= 1.0
            bloc("Marche", q[0], (y + min(sol, y) - 1.5) / 2, q[1], 12, max(y - min(sol, y) + 1.5, 1), 3.0)
            dv += 3.0
        q, sol = au_sol(0, sens * (dv + 1.5))
        if y - sol > 1.25:
            fautes.append(f"{cle} : marche de {y - sol:.1f} au bord du terre-plein")
        if sens == 1:
            marche_devant = dv
    # Quatre braseros aux coins, deux bancs, le panneau.
    for du in (-PAD_L / 2 + 2, PAD_L / 2 - 2):
        for dv in (-PAD_P / 2 + 2, PAD_P / 2 - 2):
            q = centre + droite * du + avant * dv
            bloc("Pilier", q[0], dessus + 2, q[1], 1.6, 4, 1.6)
            bloc("Flamme", q[0], dessus + 4.7, q[1], 1.4, 1.4, 1.4)
            lampes.append((float(q[0]), dessus + 5.5, float(q[1]), 32.0))
    for du in (-PAD_L / 2 + 3.5, PAD_L / 2 - 3.5):
        q = centre + droite * du
        bloc("Banc", q[0], dessus + 1.2, q[1], 2.2, 0.5, 9)
        for dv in (-3.5, 3.5):
            r = q + avant * dv
            bloc("Pied", r[0], dessus + 0.5, r[1], 1.8, 1.0, 0.8)
    q = centre + droite * 8.5 + avant * (PAD_P / 2 - 1.5)
    for du in (-5.2, 5.2):
        r = q + droite * du
        bloc("Poteau", r[0], dessus + 5, r[1], 0.8, 10, 0.8)
    bloc("Panneau", q[0], dessus + 7, q[1], 11.6, 6, 0.6)
    niv = s["niv"]
    panneaux.append(f"{fr_n(q[0])}|{fr_n(dessus + 7)}|{fr_n(q[1])}|{s['fr']}|{s['en']}|"
                    f"Niveau {niv[0]} à {niv[1]} · 1 à 5 joueurs|Level {niv[0]}-{niv[1]} · 1 to 5 players")
    # Deux fanaux hauts, de part et d'autre de la porte : le repère de nuit, vu de loin.
    for du in (-14, 14):
        q = porte + droite * du + avant * 6
        y = float(rel.y(*q))
        if degagement(s, objets, q, droite, avant, 3, 3, y + 1, y + 24) == 0:
            bloc("Fut", q[0], y + 9, q[1], 2.0, 22, 2.0)
            bloc("Vasque", q[0], y + 20.6, q[1], 4.0, 1.2, 4.0)
            bloc("Feu", q[0], y + 22.6, q[1], 2.6, 3.0, 2.6)
            lampes.append((float(q[0]), y + 24, float(q[1]), 60.0))

    # Chemin depuis la route.
    but = centre + avant * (marche_devant + 3)
    interdits = []
    if "repere" in s:
        f = objets[0]["f"].reshape(-1, 3)
        lo, hi = f.min(0), f.max(0)
        retrait = 0.12 * (hi - lo)
        interdits = [(lo[0] + retrait[0], hi[0] - retrait[0], lo[2] + retrait[2], hi[2] - retrait[2])]
    trace, rch, route = chemin(s, but, fautes, routes, interdits)
    if route is None:
        print(f"{cle} : AUCUN CHEMIN")
    d = trace
    longueur = float(np.hypot(*np.diff(d, axis=0).T).sum())
    y = rch.y(d[:, 0], d[:, 1])
    y[-1] = float(rel.y(*but))
    pente_max, talus_max = 0.0, 0.0
    for k in range(len(d) - 1):
        a, b = d[k], d[k + 1]
        v = b - a
        plat = math.hypot(*v)
        pente = math.degrees(math.atan2(y[k + 1] - y[k], plat))
        raideur = abs(y[k + 1] - y[k]) / max(plat, 1e-6)
        if np.min(np.hypot(*(tous - (a + b) / 2).T)) > 110:
            pente_max = max(pente_max, raideur)
        else:
            talus_max = max(talus_max, raideur)
        m = (a + b) / 2
        bloc("Sentier", m[0], (y[k] + y[k + 1]) / 2 + 0.25, m[1], 7, 0.4, math.hypot(plat, y[k + 1] - y[k]) + 0.8,
             math.degrees(math.atan2(v[0], v[1])), -pente)
    if rch.mouille(d[:, 0], d[:, 1]).any():
        fautes.append(f"{cle} : le chemin passe dans l'eau")
    if pente_max > 1.0 or talus_max > TALUS_MAX + 0.15:
        fautes.append(f"{cle} : chemin trop raide ({pente_max:.2f})")
    # Balises : une lanterne sur piquet tous les 96 studs, à droite puis à gauche ; la dernière près du terre-plein.
    parcouru, balises = 0.0, [0]
    for k in range(len(d) - 2):
        parcouru += float(np.linalg.norm(d[k + 1] - d[k]))
        if parcouru >= 110:
            parcouru, balises = 0.0, balises + [k + 1]
    for n, k in enumerate(balises):
        v = d[k + 1] - d[k]
        v = v / max(np.linalg.norm(v), 1e-6)
        q = d[k] + np.array([-v[1], v[0]]) * (5.5 if n % 2 else -5.5)
        h = float(rch.y(*q))
        bloc("Piquet", q[0], h + 2.5, q[1], 0.8, 7, 0.8, lacet)
        bloc("Lanterne", q[0], h + 6.6, q[1], 1.3, 1.5, 1.3, lacet)
        lampes.append((float(q[0]), h + 6.6, float(q[1]), 20.0))

    tris = sum(o["tris"] for o in objets) + 12 * sum(1 for p in pieces if p[0] not in ("Sentier", "Piquet", "Lanterne"))
    if tris > PLAFOND:
        fautes.append(f"{cle} : {tris} triangles (plafond {PLAFOND})")
    ecart = {o["nom"]: None for o in objets}
    for o in objets:  # flottement et enfouissement, au centre de la base
        ecart[o["nom"]] = round(float(o["y"] - rel.y(o["x"], o["z"])), 1)
    fumee = None
    if s.get("fumee"):
        fumee = (float(porte[0] - avant[0] * 30), float(rel.y(*(porte - avant * 30))) + 8,
                 float(porte[1] - avant[1] * 30))
    return {"id": nom, "cle": cle, "lacet": lacet, "porte": porte, "centre": centre, "dessus": dessus, "base": base,
            "objets": objets, "pieces": pieces, "lampes": lampes, "panneaux": panneaux, "trace": d, "ytrace": y,
            "route": route, "longueur": longueur, "pente_max": pente_max, "talus_max": talus_max, "tris": tris, "rel": rel,
            "relief_porte": relief_porte, "ecart": ecart, "fumee": fumee, "donnees": s["donnees"]}


# ---------------------------------------------------------------------------------------------- images
TEINTES = {"Dalle": (150, 142, 128), "Bordure": (110, 104, 96), "Marche": (140, 132, 120), "Pilier": (100, 96, 90),
           "Flamme": (255, 170, 60), "Banc": (130, 92, 60), "Pied": (96, 70, 48), "Poteau": (90, 64, 42),
           "Panneau": (170, 130, 80), "Fut": (88, 82, 76), "Vasque": (60, 56, 52), "Feu": (255, 150, 40),
           "Sentier": (122, 96, 64), "Piquet": (86, 62, 42), "Lanterne": (255, 200, 90)}


def faces_du_site(e, rayon, pas):
    rel, c = e["rel"], e["centre"]
    xs = np.arange(c[0] - rayon, c[0] + rayon + 1, pas)
    zs = np.arange(c[1] - rayon, c[1] + rayon + 1, pas)
    X, Z = np.meshgrid(xs, zs)
    P = np.stack([X, rel.y(X, Z), Z], -1)
    a, b, cc, d = P[:-1, :-1], P[:-1, 1:], P[1:, 1:], P[1:, :-1]
    sol = np.concatenate([np.stack([a, b, cc], -2).reshape(-1, 3, 3), np.stack([a, cc, d], -2).reshape(-1, 3, 3)])
    mouille = rel.mouille(sol[:, :, 0].mean(1), sol[:, :, 2].mean(1))
    col = np.where(mouille[:, None], (70, 120, 180), (112, 128, 84)).astype(float)
    F, C = [sol], [col]
    for o in e["objets"]:
        F.append(o["f"])
        C.append(o["c"])
    for p in e["pieces"]:
        if math.hypot(p[1] - c[0], p[3] - c[1]) > rayon:
            continue
        b = er.boite(p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8])
        F.append(b)
        C.append(np.tile(TEINTES[p[0]], (len(b), 1)).astype(float))
    return np.concatenate(F), np.concatenate(C)


def planches(entrees):
    import matplotlib.pyplot as plt
    for lot, groupe in enumerate((entrees[:5], entrees[5:]), 1):
        f, ax = plt.subplots(len(groupe), 3, figsize=(24, 5.6 * len(groupe)))
        for ligne, e in zip(ax, groupe):
            droite, avant = axes(e["lacet"])
            c = e["centre"]
            grand = max(float(np.ptp(o["f"].reshape(-1, 3)[:, 0])) for o in e["objets"])
            rayon = 700 if grand > 200 else 240
            F, C = faces_du_site(e, rayon, rayon / 60)
            # de loin : à la distance où le repère doit déjà se lire
            loin = 950 if grand > 200 else 300
            oeil = np.array([c[0] + avant[0] * loin, 0, c[1] + avant[1] * loin])
            oeil[1] = max(float(e["rel"].y(oeil[0], oeil[2])), e["dessus"]) + loin * 0.16
            cible = (e["porte"][0], e["dessus"] + grand * 0.18, e["porte"][1])
            er.scene(ligne[0], F, C, oeil, cible, focale=2.6)
            ligne[0].set_title(f"{e['id']} : vu de {loin} studs", fontsize=11)
            # de près : depuis l'arrivée du chemin, à hauteur de joueur un peu relevée
            oeil = np.array([c[0] + avant[0] * 62 + droite[0] * 16, e["dessus"] + 17, c[1] + avant[1] * 62 + droite[1] * 16])
            F, C = faces_du_site(e, 160, 4)
            er.scene(ligne[1], F, C, oeil, (e["porte"][0], e["dessus"] + 8, e["porte"][1]), focale=1.5)
            ligne[1].set_title("à l'arrivée du chemin (panneau : planche en bois à droite)", fontsize=11)
            # plan : relief, chemin, route
            rel, t = e["rel"], e["trace"]
            a = ligne[2]
            lo = np.minimum(t.min(0), c) - 150
            hi = np.maximum(t.max(0), c) + 150
            m = max(hi - lo)
            milieu = (lo + hi) / 2
            a.set_xlim(milieu[0] - m * 0.75, milieu[0] + m * 0.75)
            a.set_ylim(milieu[1] + m * 0.5, milieu[1] - m * 0.5)
            a.imshow(rel.h, extent=(rel.x0, rel.x0 + rel.w * rel.pas, rel.z0 + rel.d * rel.pas, rel.z0), cmap="terrain")
            for _, p in routes_du_jeu():
                a.plot(p[:, 0], p[:, 1], color="red", lw=2)
            a.plot(t[:, 0], t[:, 1], color="black", lw=2)
            a.plot(*c, "s", color="white", mec="black", ms=8)
            a.set_aspect("equal")
            a.set_title(f"{e['longueur']:.0f} studs depuis {e['route']} (noir : chemin, rouge : routes)", fontsize=11)
        f.tight_layout()
        f.savefig(APERCU / f"ent_planche_{lot}.png", dpi=62)
        plt.close(f)


def main():
    routes = routes_du_jeu()
    fautes, entrees = [], []
    for nom, s in SITES.items():
        e = construire(nom, s, routes, fautes)
        entrees.append(e)
        print(f"{nom} : porte ({e['porte'][0]:.0f}, {e['porte'][1]:.0f}) lacet {e['lacet']:g}, terre-plein "
              f"({e['centre'][0]:.0f}, {e['centre'][1]:.0f}) y={e['dessus']:.1f} (relief {e['dessus'] - e['base']:.1f}), "
              f"chemin {e['longueur']:.0f} depuis {e['route']} (pente max {e['pente_max']:.2f}, talus de route {e['talus_max']:.2f}), "
              f"{len(e['pieces'])} pièces, {len(e['lampes'])} lumières, {e['tris']} triangles, base-sol {e['ecart']}")
    import ent_sorties
    ent_sorties.ecrire(entrees)
    if "--sans-image" not in sys.argv:
        planches(entrees)
    print("\n".join(fautes))
    print(f"{len(fautes)} faute(s)")
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.exit(main())
