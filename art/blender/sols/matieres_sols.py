"""Matières de sol d'Orrevane : relief sculpté -> Blender (cuire_sols.py) -> cartes couleur, normale, rugosité.
Usage : python art/blender/sols/matieres_sols.py <matiere|tout> [preparer|peindre|tout]
Tout est périodique sur le carreau : raccord exact sur les quatre bords. Graine fixe, rejouable."""
import subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[2]
TMP = RACINE / ".claude" / "tmp_sols"
SORTIE = RACINE / "art" / "export" / "sols"
N, G = 1024, 720  # image finale ; grille sculptée envoyée à Blender
CARREAU = {"chemin": 14.0, "falaise": 24.0, "rive": 14.0, "terre_nue": 12.0, "pave": 13.0, "pave_use": 13.0, "herbe_rase": 11.0, "terre_battue": 16.0}  # studs par carreau
BLENDER = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"


def bruit(rng, n, freq, octaves=3, etire=(1.0, 1.0), gain=0.5):
    """Bruit périodique lisse, écart type 1. freq : bosses par carreau."""
    total = np.zeros((n, n))
    fy, fx = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.rfftfreq(n) * n, indexing="ij")
    k = np.hypot(fx * etire[0], fy * etire[1])
    for o in range(octaves):
        f = freq * 2**o
        spectre = np.fft.rfft2(rng.standard_normal((n, n))) * np.exp(-(((k - f) / (0.45 * f)) ** 2))
        couche = np.fft.irfft2(spectre, (n, n))
        total += gain**o * couche / couche.std()
    return total / total.std()


def grille(n):
    c = (np.arange(n) + 0.5) / n
    return np.meshgrid(c, c)  # x, y dans [0, 1[ ; y vers le haut


def cellules(rng, n, nombre, warp=0.0, etire=1.0, serre=0.0):
    """Voronoi périodique : distance au bord (en carreaux), numéro et vecteur au centre."""
    x, y = grille(n)
    if warp:
        x = x + warp * bruit(rng, n, 4, 3)
        y = y + warp * bruit(rng, n, 4, 3)
    pts = rng.random((nombre, 2))
    if serre:  # quelques pas de relâchement : cellules de tailles proches
        for _ in range(3):
            arbre = cKDTree(pts, boxsize=1)
            _, i = arbre.query(pts, k=4)
            d = pts[:, None] - pts[i[:, 1:]]
            d -= np.round(d)
            pts = (pts + serre * d.mean(1)) % 1
    # Étirement : copies du semis dans un espace où x est divisé
    base = np.concatenate([pts + (a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)])
    ident = np.tile(np.arange(nombre), 9)
    ech = np.array([1 / etire, 1.0])
    q = np.stack([x % 1, y % 1], -1).reshape(-1, 2)
    d, i = cKDTree(base * ech).query(q * ech, k=2)
    a, b = base[i[:, 0]], base[i[:, 1]]
    milieu, axe = (a + b) / 2 * ech, (b - a) * ech
    bord = ((milieu - q * ech) * axe).sum(1) / np.linalg.norm(axe, axis=1)
    return bord.reshape(n, n), ident[i[:, 0]].reshape(n, n), (q - a).reshape(n, n, 2)


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def semer(rng, nombre, rmin, rmax, densite=None, seuil=0.0, ecart=1.0, deja=None, puiss=2.0):
    """Positions sans chevauchement (rayons en carreaux) ; densite : carte [G, G] à dépasser."""
    pris = list(deja or [])
    neufs, essais = [], 0
    while len(neufs) < nombre and essais < nombre * 60:
        essais += 1
        p = rng.random(2)
        r = rmin + (rmax - rmin) * rng.random() ** puiss
        if densite is not None:
            v = densite[int(p[1] * G) % G, int(p[0] * G) % G]
            if v < seuil + 0.25 * rng.standard_normal():
                continue
        if pris:
            t = np.array(pris)
            d = t[:, :2] - p
            d -= np.round(d)
            if (np.hypot(d[:, 0], d[:, 1]) < ecart * (t[:, 2] + r)).any():
                continue
        pris.append((*p, r))
        neufs.append((*p, r))
    return neufs


# ---------------------------------------------------------------- relief : hauteur en studs, pièces à poser
# pièce : (forme, x, y, z en studs, rayon en studs, aplati, angle, masque, hasard)
def relief_chemin(rng, S):
    h = 0.20 * bruit(rng, G, 3, 2) + 0.05 * bruit(rng, G, 9, 2)
    zone = bruit(rng, G, 2.2, 2)
    d, num, v = cellules(rng, G, 210, 0.012, serre=0.25)
    seche = lisse(0.35, 1.3, zone)  # plaques de terre fendillée, seulement par endroits
    leve = rng.standard_normal(210)[num] * 0.022
    pli = rng.standard_normal((210, 2))[num]
    h = h + seche * (leve + 0.5 * (pli * v).sum(-1) - 0.055 * np.exp(-((d * S / 0.04) ** 2)))
    h = h + (1 - seche) * 0.009 * bruit(rng, G, 26, 3)
    lache = -zone + 0.4 * bruit(rng, G, 5, 1)  # cailloux où la terre est usée
    P, deja = [], []
    for nombre, a, b, seuil, ec in ((16, 0.34, 0.60, 0.0, 1.25), (120, 0.12, 0.30, -0.1, 1.1), (900, 0.03, 0.10, 0.1, 1.05)):
        s = semer(rng, nombre, a / S, b / S, lache, seuil, ec, deja)
        deja += s
        P += [("pierre", x, y, r, 0.55, -0.12) for x, y, r in s]
    return h, P, {"seche": seche, "fente": seche * np.exp(-((d * S / 0.04) ** 2)), "cel": rng.random(210)[num]}


def relief_falaise(rng, S):
    x, y = grille(G)
    ondule = 0.018 * bruit(rng, G, 2, 2)
    h = 0.45 * bruit(rng, G, 2, 1)
    # Grands blocs couchés, facettes inclinées, puis éclats : aucune arête de maçonnerie grâce à la déformation.
    for nombre, amp, incl, arete, etire in ((34, 0.66, 3.4, 0.13, 2.0), (120, 0.24, 3.6, 0.045, 1.8), (420, 0.05, 2.4, 0.02, 1.5)):
        d, num, v = cellules(rng, G, nombre, 0.009 if nombre < 100 else 0.005, etire)
        k = rng.standard_normal((nombre, 3))
        plan = amp * 0.75 * k[num, 0] + incl * amp * (k[num, 1] * v[..., 0] * 1.2 + (0.8 + k[num, 2]) * -v[..., 1] * 2.6)
        h = h + plan - amp * 0.8 * np.exp(-d * S / arete)
        if nombre == 34:
            grand, bloc = d, rng.random(nombre)[num]
        if nombre == 120:
            moyen = d
    # Strates : bancs d'épaisseurs inégales, le haut de chaque banc fait une petite corniche.
    limites = np.sort(rng.random(9))
    yy = (y + ondule) % 1
    rang = np.searchsorted(limites, yy) % 9
    bas = limites[rang - 1]
    ep = (limites[rang] - bas) % 1
    t = ((yy - bas) % 1) / np.maximum(ep, 1e-3)
    h = h + 0.30 * rng.standard_normal(9)[rang] + 0.20 * lisse(0, 0.8, t) - 0.34 * np.exp(-((np.minimum(t, 1 - t) * ep * S / 0.10) ** 2))
    h = h + 0.03 * bruit(rng, G, 40, 2, (0.6, 1.3))
    h = gaussian_filter(h, 0.9, mode="wrap")
    fente = np.maximum(np.exp(-grand * S / 0.10), 0.35 * np.exp(-moyen * S / 0.05))
    return h, [], {"bloc": bloc, "strate": rng.random(9)[rang], "fente": fente}


def relief_rive(rng, S):
    x, y = grille(G)
    zone = bruit(rng, G, 2, 2)
    vase = lisse(0.35, 1.0, zone)
    phase = 2 * np.pi * (15 * y + 2 * x) + 2.6 * bruit(rng, G, 3, 2)
    ride = 1 - np.abs(np.sin(phase / 2)) ** 0.8
    h = 0.16 * bruit(rng, G, 3, 2) - 0.16 * vase
    h = h + (1 - vase) * (0.075 * ride + 0.010 * bruit(rng, G, 60, 1)) + vase * 0.018 * bruit(rng, G, 12, 2)
    amas = bruit(rng, G, 3, 2)
    P, deja = [], []
    for nombre, a, b, seuil, ec in ((26, 0.30, 0.52, 0.45, 1.0), (170, 0.13, 0.28, 0.40, 0.98), (900, 0.035, 0.12, 0.2, 0.95)):
        s = semer(rng, nombre, a / S, b / S, amas, seuil, ec, deja)
        deja += s
        P += [("galet", x_, y_, r, 0.55, 0.02) for x_, y_, r in s]
    return h, P, {"vase": vase, "ride": (1 - vase) * ride, "amas": lisse(0.0, 1.0, amas)}


def relief_terre_nue(rng, S):
    h = 0.17 * bruit(rng, G, 3, 2) + 0.055 * bruit(rng, G, 10, 3) + 0.018 * bruit(rng, G, 45, 2)
    P, deja = [], []
    motte = bruit(rng, G, 3, 2)
    for forme, nombre, a, b, seuil, z in (("pierre", 14, 0.18, 0.38, -9, -0.1), ("motte", 150, 0.10, 0.27, 0.0, -0.2), ("motte", 700, 0.03, 0.09, -0.2, 0.0)):
        s = semer(rng, nombre, a / S, b / S, motte, seuil, 1.0, deja)
        deja += s
        P += [(forme, x, y, r, 0.65, z) for x, y, r in s]
    for i in range(6):  # racines : longues, elles traversent le carreau
        P.append(("racine", rng.random(), rng.random(), rng.uniform(0.09, 0.19), rng.uniform(5, 9), 0.0))
    for i in range(46):
        P.append(("brindille", rng.random(), rng.random(), rng.uniform(0.022, 0.045), rng.uniform(0.6, 1.7), 0.03))
    litiere = bruit(rng, G, 2.5, 2)
    s = semer(rng, 210, 0.16 / S, 0.36 / S, litiere, 0.1, 0.55)
    P += [("feuille", x, y, r, 1.0, 0.05) for x, y, r in s]
    return h, P, {"litiere": lisse(-0.5, 1.2, litiere)}


def paves(rng, S, petits=260, r1=0.30, r2=0.98):
    """Pierres de tailles mêlées (diagramme de puissance) : distance au joint en studs, coins arrondis, numéro, vecteur au centre."""
    semis = []
    for nombre, a, b in ((26, 0.72, r2), (70, 0.48, 0.70), (petits, r1 * 0.8, 0.46)):
        semis += semer(rng, nombre, a / S, b / S, None, 0, 0.93, semis, 1.0)
    pts = np.array(semis)
    q = np.stack(grille(G), -1) + 0.0035 * np.stack([bruit(rng, G, 9, 2), bruit(rng, G, 9, 2)], -1)
    base = np.concatenate([pts[:, :2] + (a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)])
    ident, rayon = np.tile(np.arange(len(pts)), 9), np.tile(pts[:, 2], 9)
    d, i = cKDTree(base).query(q.reshape(-1, 2) % 1, k=12)
    i = np.take_along_axis(i, np.argsort(d * d - rayon[i] ** 2, axis=1), 1)
    a, qq = base[i[:, 0]], q.reshape(-1, 2) % 1
    somme = 0
    for k in range(1, 8):
        b = base[i[:, k]]
        axe = b - a
        long = np.linalg.norm(axe, axis=1)
        bord = (((qq - b) ** 2).sum(1) - rayon[i[:, k]] ** 2 - ((qq - a) ** 2).sum(1) + rayon[i[:, 0]] ** 2) / (2 * long)
        somme = somme + np.exp(-np.clip(bord * S, -1, 9) / 0.085)  # minimum doux : coins usés
    bord = np.maximum(-0.085 * np.log(somme) + 0.03, 0)
    return bord.reshape(G, G), ident[i[:, 0]].reshape(G, G), ((qq - a) * S).reshape(G, G, 2), len(pts)


def relief_pave(rng, S, enfoui=0.0):
    d, num, v, n = paves(rng, S)
    k = rng.standard_normal((n, 4))
    joint = 0.05 + 0.035 * bruit(rng, G, 5, 1)  # demi-largeur de joint, jamais régulière
    t = np.clip((d - np.maximum(joint, 0.02)) / 0.24, 0, 1)
    dome = np.sqrt(1 - (1 - t) ** 2)
    plan = 0.055 * k[num, 0] + 0.085 * (k[num, 1] * v[..., 0] + k[num, 2] * v[..., 1])
    # Dessus taillé : éclats plats propres à chaque pierre, grain fin, fissure sur une pierre sur sept.
    eclat, ne, ve = cellules(rng, G, 620, 0.006)
    pe = rng.standard_normal((620, 3))[ne]
    taille = 0.016 * pe[..., 0] + 0.42 * (pe[..., 1] * ve[..., 0] + pe[..., 2] * ve[..., 1])
    fend = rng.random(n)[num] < 0.15
    angle = rng.random(n)[num] * np.pi
    ligne = np.abs(np.cos(angle) * v[..., 0] + np.sin(angle) * v[..., 1] + 0.05 * bruit(rng, G, 12, 2))
    fissure = fend * np.exp(-((ligne / 0.022) ** 2)) * lisse(0.0, 0.1, t)
    pierre = -0.20 + 0.27 * dome + (plan + taille) * lisse(0, 0.6, t) + 0.006 * bruit(rng, G, 60, 2) - 0.05 * fissure
    zone = bruit(rng, G, 2.4, 2)
    terre = -0.105 + 0.03 * bruit(rng, G, 6, 2) + 0.012 * bruit(rng, G, 30, 2)
    if enfoui:  # la terre remonte par plaques et noie les pierres basses
        terre = terre + enfoui * (0.10 + 0.115 * zone)
    bordure = 0.02
    dessus = lisse(-bordure, bordure, pierre - terre)
    h = np.maximum(pierre, terre) + 0.10 * bruit(rng, G, 2, 1)
    P, deja = [], []
    for nombre, a, b in ((130, 0.05, 0.11), (420, 0.022, 0.05)):  # gravillons coincés dans les joints
        s = semer(rng, nombre, a / S, b / S, 1 - 2 * dessus, 0.35, 1.05, deja)
        deja += s
        P += [("pierre", x, y, r, 0.6, -0.1) for x, y, r in s]
    if enfoui:
        s = semer(rng, 170, 0.15 / S, 0.34 / S, (1 - dessus) * 2 - 1 + 0.35 * bruit(rng, G, 3, 1), 0.65, 0.75)
        P += [("touffe", x, y, r, 1.0, -0.05) for x, y, r in s]
    return h, P, {"pave": dessus, "bord": 1 - t, "ton": rng.random(n)[num], "teinte": rng.random(n)[num],
                  "fissure": fissure, "mousse": lisse(-0.2, 1.2, bruit(rng, G, 3, 2)), "eclat": rng.random(620)[ne]}


def relief_pave_use(rng, S):
    return relief_pave(rng, S, 1.0)


def relief_herbe_rase(rng, S):
    """Lisière piétinée : gazon court et couché, percé de terre battue. Entre l'herbe haute et tous les chemins."""
    h = 0.14 * bruit(rng, G, 3, 2) + 0.045 * bruit(rng, G, 9, 2) + 0.012 * bruit(rng, G, 40, 2)
    nu = bruit(rng, G, 2.6, 2) + 0.35 * bruit(rng, G, 9, 2)
    P = [("pierre", x, y, r, 0.55, -0.15) for x, y, r in semer(rng, 60, 0.05 / S, 0.20 / S, nu, 0.7, 1.1)]
    for nombre, a, b, seuil in ((1500, 0.17, 0.30, -0.75), (2300, 0.24, 0.42, -0.35)):
        P += [("touffe", x, y, r, 1.0, -0.05) for x, y, r in semer(rng, nombre, a / S, b / S, -nu, seuil, 0.0)]
    return h, P, {"nu": lisse(0.3, 1.2, nu)}


def relief_terre_battue(rng, S):
    """Milieu des chemins, tassé par les pas et les roues : presque lisse, gravier affleurant, rares fissures."""
    h = 0.08 * bruit(rng, G, 3, 2)
    # Croûte tassée : petites plaques usées, à peine inclinées, aux arêtes fondues ; puis le grain de la terre.
    for nombre, incl, flou in ((130, 0.10, 3.0), (620, 0.12, 1.6)):
        _, num, v = cellules(rng, G, nombre, 0.02)
        k = rng.standard_normal((nombre, 3))[num]
        plaque = 0.010 * k[..., 0] + incl * S * 0.5 * (k[..., 1] * v[..., 0] + k[..., 2] * v[..., 1]) * 0.35
        h = h + gaussian_filter(plaque, flou, mode="wrap")
    h = h + 0.012 * bruit(rng, G, 16, 3) + 0.004 * bruit(rng, G, 48, 2)
    tasse = bruit(rng, G, 2.3, 2)
    P, deja = [], []
    for nombre, a, b, seuil, ec in ((34, 0.16, 0.34, 0.2, 1.3), (420, 0.06, 0.14, 0.15, 1.1), (1500, 0.022, 0.055, -0.3, 1.05)):
        s = semer(rng, nombre, a / S, b / S, tasse, seuil, ec, deja)
        deja += s
        P += [("galet", x_, y_, r, 0.45, -0.16) for x_, y_, r in s]
    return h, P, {"tasse": lisse(-1.0, 1.2, tasse), "poudre": lisse(0.2, 1.4, bruit(rng, G, 5, 3))}


RELIEFS = {"chemin": relief_chemin, "falaise": relief_falaise, "rive": relief_rive, "terre_nue": relief_terre_nue,
           "pave": relief_pave, "pave_use": relief_pave_use, "herbe_rase": relief_herbe_rase, "terre_battue": relief_terre_battue}
GRAINES = {"chemin": 11, "falaise": 23, "rive": 37, "terre_nue": 41, "pave": 53, "pave_use": 59, "herbe_rase": 67, "terre_battue": 71}


def preparer(nom):
    TMP.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(GRAINES[nom])
    S = CARREAU[nom]
    h, P, masques = RELIEFS[nom](rng, S)
    lignes = []
    for forme, x, y, r, aplati, dz in P:
        z = h[int(y * G) % G, int(x * G) % G]
        if forme not in ("racine", "brindille"):
            r = r * S  # semé en carreaux, posé en studs
        lignes.append((["pierre", "galet", "motte", "feuille", "racine", "brindille", "touffe"].index(forme),
                       x * S, y * S, z + dz * r, r, aplati, rng.random() * 6.283, rng.random()))
    np.savez(TMP / f"{nom}_relief.npz", h=h, S=S, pieces=np.array(lignes).reshape(-1, 8), graine=GRAINES[nom], **{"m_" + k: v for k, v in masques.items()})
    subprocess.run(["bash", str(RACINE / "tools/verrou_blender.sh").replace("\\", "/"), BLENDER, "--background", "--factory-startup",
                    "--python-exit-code", "1", "--python", str(ICI / "cuire_sols.py"), "--", nom], check=True, stdout=subprocess.DEVNULL)


# ---------------------------------------------------------------- peinture
def rvb(*c):
    return (np.array(c) / 255.0) ** 2.2


def degrade(t, *couleurs):
    t = np.clip(t, 0, 1) * (len(couleurs) - 1)
    i = np.minimum(t.astype(int), len(couleurs) - 2)
    f = (t - i)[..., None]
    c = np.stack(couleurs)
    return c[i] * (1 - f) + c[i + 1] * f


def melange(a, b, m):
    return a * (1 - m[..., None]) + b * m[..., None]


def touches(rng, freq, force=6.0):
    """Touches de pinceau : aplats aux bords doux, comme posés à la gouache."""
    b = bruit(rng, N, freq, 3)
    dx, dy = bruit(rng, N, freq * 0.6, 1) * 14, bruit(rng, N, freq * 0.6, 1) * 14
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    b = map_coordinates(b, [yy + dy, xx + dx], order=1, mode="grid-wrap")
    v = b * 1.6
    marche = np.floor(v) + lisse(0.5 - 1 / force, 0.5 + 1 / force, v - np.floor(v))
    return np.clip(marche / 6 + 0.42, 0, 1)


def brins(h1, h2, t):
    """Vert de l'herbe du jeu, avec quelques touffes jaunies par les pas."""
    vert = degrade(0.15 + 0.5 * h1 + 0.6 * (t - 0.5), rvb(38, 58, 20), rvb(56, 82, 26), rvb(80, 106, 34), rvb(112, 134, 50))
    return melange(vert, rvb(150, 136, 74), 0.6 * lisse(0.84, 0.9, h2))


def peindre(nom):
    c = np.load(TMP / f"{nom}_cuit.npz")
    r = np.load(TMP / f"{nom}_relief.npz")
    rng = np.random.default_rng(GRAINES[nom] + 1000)
    n, haut, h1, h2 = c["normale"].astype(float), c["haut"].astype(float), c["h1"].astype(float), c["h2"].astype(float)
    ao = np.clip(c["ao"].astype(float), 0, 1)
    pierre, feuille, bois = (np.clip(c[k].astype(float), 0, 1) for k in ("pierre", "feuille", "bois"))
    m = {k[2:]: zoom(r[k], N / G, order=1, mode="grid-wrap", grid_mode=True) for k in r.files if k.startswith("m_")}
    px = N / CARREAU[nom]  # pixels par stud
    fin = haut - gaussian_filter(haut, 0.06 * px, mode="wrap")
    moyen = haut - gaussian_filter(haut, 0.45 * px, mode="wrap")
    large = haut - gaussian_filter(haut, 2.0 * px, mode="wrap")
    arete, creux = np.clip(fin / (2.2 * fin.std()), 0, 1), np.clip(-fin / (2.2 * fin.std()), 0, 1)
    t = np.clip(0.5 + 0.17 * moyen / moyen.std() + {"falaise": 0.10}.get(nom, 0.04) * large / large.std(), 0, 1)
    p1, p2 = touches(rng, 7), touches(rng, 18)
    ton = 0.55 * t + 0.27 * p1 + 0.18 * p2
    rug = np.full((N, N), 0.93)
    if nom == "chemin":
        img = degrade(ton * 1.25 - 0.12, rvb(108, 83, 60), rvb(132, 103, 74), rvb(152, 121, 87), rvb(174, 143, 104))
        img = melange(img, img * rvb(268, 252, 228), m["seche"] * (0.35 + 0.5 * m["cel"]))
        img = melange(img, rvb(70, 51, 42), 0.38 * m["fente"] * (1 - pierre))
        caillou = degrade(0.25 + 0.5 * h1 + 0.35 * (t - 0.5) + 0.15 * (p2 - 0.4), rvb(104, 99, 96), rvb(136, 128, 117), rvb(166, 154, 134), rvb(188, 172, 146))
        caillou = melange(caillou, rvb(150, 118, 94), 0.45 * lisse(0.7, 0.8, h2))
        img = melange(img, caillou, pierre)
        rug = rug - 0.07 * pierre
        ombre, clair, fa, fc = rvb(150, 118, 122), rvb(222, 198, 160), 0.36, 0.45
    elif nom == "falaise":
        base = 0.45 * ton + 0.27 * m["bloc"] + 0.28 * m["strate"]
        img = degrade(base * 1.35 - 0.16, rvb(92, 90, 96), rvb(118, 115, 113), rvb(143, 137, 127), rvb(170, 160, 142))
        img = melange(img, rvb(156, 130, 98), 0.42 * lisse(0.55, 0.8, touches(rng, 4)) * lisse(0.3, 0.8, m["strate"]))
        img = melange(img, rvb(62, 58, 66), 0.6 * np.clip(m["fente"], 0, 1) * (1 - ao))
        tache = bruit(rng, N, 5, 4, gain=0.75)
        lichen = lisse(0.95, 1.25, tache + 0.5 * np.clip(n[..., 1], -1, 1)) * lisse(0.45, 0.8, ao)
        img = melange(img, degrade(p2, rvb(110, 118, 82), rvb(146, 150, 104), rvb(178, 176, 128)), 0.7 * lichen)
        rug = rug - 0.04 * m["strate"] + 0.03 * lichen
        ombre, clair, fa, fc = rvb(128, 120, 142), rvb(214, 204, 184), 0.45, 0.6
    elif nom == "rive":
        img = degrade(ton * 1.2 - 0.1, rvb(126, 106, 80), rvb(152, 130, 98), rvb(172, 149, 113), rvb(190, 168, 130))
        img = melange(img, rvb(196, 174, 136), 0.35 * m["ride"])
        boue = degrade(ton, rvb(82, 70, 58), rvb(104, 89, 71), rvb(126, 108, 84))
        img = melange(img, boue, 0.42 * m["vase"])  # plus fort, les flaques de vase se lisent comme un motif
        galet = degrade(h1 + 0.2 * (t - 0.5), rvb(98, 100, 106), rvb(134, 130, 124), rvb(166, 156, 140), rvb(196, 184, 162))
        galet = melange(galet, rvb(150, 112, 90), 0.6 * lisse(0.78, 0.84, h2))
        galet = melange(galet, rvb(104, 116, 112), 0.55 * lisse(0.2, 0.14, h2))
        img = melange(img, galet, pierre)
        rug = rug - 0.16 * m["vase"] - 0.09 * pierre
        ombre, clair, fa, fc = rvb(140, 116, 118), rvb(232, 218, 188), 0.32, 0.4
    elif nom in ("pave", "pave_use"):
        dessus = m["pave"]
        # Terre des joints, plus sombre et plus grasse que le chemin ; mousse au pied des pierres.
        img = degrade(ton * 1.25 - 0.12, rvb(92, 72, 54), rvb(118, 93, 68), rvb(142, 113, 82), rvb(164, 134, 98))
        mousse = degrade(0.6 * p2 + 0.4 * t, rvb(62, 72, 38), rvb(88, 98, 48), rvb(118, 126, 64))
        img = melange(img, mousse, 0.75 * m["mousse"] * (1 - dessus) * (0.4 + 0.6 * p2))
        clairs = degrade(0.16 + 0.44 * m["ton"] + 0.34 * (ton - 0.5) + 0.12 * (m["eclat"] - 0.5),
                         rvb(100, 97, 100), rvb(128, 123, 118), rvb(154, 146, 133), rvb(182, 171, 150))
        clairs = melange(clairs, clairs * rvb(270, 238, 206), 0.75 * lisse(0.62, 0.72, m["teinte"]))  # pierres chaudes
        clairs = melange(clairs, clairs * rvb(226, 240, 262), 0.70 * lisse(0.24, 0.16, m["teinte"]))  # pierres bleutées
        clairs = melange(clairs, img, 0.42 * m["bord"] ** 2 * (0.5 + 0.8 * p1))  # terre remontée sur les bords
        clairs = melange(clairs, mousse, 0.55 * m["mousse"] * m["bord"] ** 1.5 * lisse(0.35, 0.6, p2))
        clairs = melange(clairs, rvb(60, 54, 58), 0.65 * m["fissure"])
        img = melange(img, clairs, dessus)
        gravier = degrade(0.25 + 0.6 * h1, rvb(112, 104, 98), rvb(144, 134, 120), rvb(176, 162, 138))
        img = melange(img, gravier, pierre)
        img = melange(img, brins(h1, h2, t), bois)
        rug = rug - 0.13 * dessus * (1 - 0.6 * m["bord"])  # pierre polie par les pas
        ombre, clair, fa, fc = rvb(142, 120, 130), rvb(224, 210, 184), 0.40, 0.5
    elif nom == "terre_battue":
        img = degrade(ton * 0.8 + 0.12, rvb(122, 98, 74), rvb(143, 118, 90), rvb(161, 136, 105), rvb(180, 156, 122))
        img = melange(img, img * rvb(262, 254, 240), 0.8 * m["poudre"])  # poussière claire
        img = melange(img, img * rvb(222, 214, 210), 0.6 * m["tasse"])
        caillou = degrade(0.25 + 0.55 * h1 + 0.3 * (t - 0.5), rvb(118, 111, 104), rvb(148, 139, 126), rvb(180, 168, 146))
        img = melange(img, melange(caillou, img, np.full((N, N), 0.15)), pierre)
        ombre, clair, fa, fc = rvb(170, 142, 138), rvb(214, 194, 160), 0.22, 0.4
    elif nom == "herbe_rase":
        img = degrade(ton * 1.25 - 0.12, rvb(84, 66, 46), rvb(108, 86, 59), rvb(130, 105, 73), rvb(150, 124, 87))
        caillou = degrade(0.3 + 0.5 * h1, rvb(108, 103, 98), rvb(136, 130, 118), rvb(164, 154, 134))
        img = melange(img, caillou, pierre)
        img = melange(img, brins(h1, h2, t), bois)
        ombre, clair, fa, fc = rvb(118, 124, 96), rvb(176, 190, 104), 0.42, 0.35
    else:
        img = degrade(ton * 1.25 - 0.12, rvb(72, 54, 42), rvb(96, 73, 53), rvb(120, 93, 66), rvb(146, 116, 82))
        img = melange(img, rvb(94, 84, 54), 0.35 * m["litiere"] * p1)
        caillou = degrade(0.3 + 0.5 * h1, rvb(104, 100, 96), rvb(132, 126, 112), rvb(158, 148, 128))
        img = melange(img, caillou, pierre)
        ecorce = degrade(0.2 + 0.6 * t + 0.3 * h1, rvb(82, 62, 48), rvb(118, 92, 68), rvb(154, 124, 92))
        img = melange(img, ecorce, bois)
        f = degrade(h1, rvb(118, 74, 42), rvb(156, 100, 50), rvb(172, 128, 62), rvb(132, 122, 62), rvb(104, 78, 54))
        img = melange(img, f * (0.8 + 0.4 * t[..., None]), feuille)
        rug = rug - 0.05 * feuille - 0.05 * pierre
        ombre, clair, fa, fc = rvb(138, 108, 116), rvb(206, 178, 138), 0.38, 0.45
    # Occlusion fondue : l'ombre tourne au violet froid, jamais au gris ; les arêtes prennent la lumière.
    fond = {"falaise": 0.60}.get(nom, 0.80)  # sol plat : ombre légère, sinon des taches noires se répètent
    ao = lisse(0.0, {"falaise": 1.0}.get(nom, 0.85), ao)
    img = img * melange(ombre[None, None] * fond, np.ones(3)[None, None], ao)
    img = melange(img, img * ombre, {"terre_battue": 0.4}.get(nom, 0.8) * creux)
    img = melange(img, clair[None, None] * np.ones_like(img), fa * arete * fc / 0.45)
    srgb = np.clip(img, 0, 1) ** (1 / 2.2)
    if nom != "falaise":  # les grandes ondulations viennent des voxels ; dans l'image, elles feraient des taches
        for k in (0, 1):
            n[..., k] -= 0.85 * gaussian_filter(n[..., k], 0.55 * px, mode="wrap")
    n[..., :2] *= {"falaise": 0.9, "terre_battue": 0.85}.get(nom, 1.15)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    SORTIE.mkdir(parents=True, exist_ok=True)
    def ecrire(a, suffixe):  # la ligne 0 de Blender est en bas
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)[::-1]).save(SORTIE / f"{nom}_{suffixe}.png", optimize=True)
    ecrire(srgb, "couleur")
    ecrire(n * 0.5 + 127 / 255, "normale")
    rug = np.clip(rug + 0.03 * creux, 0.7, 1)
    ecrire(rug.reshape(N // 2, 2, N // 2, 2).mean((1, 3)), "rugosite")  # 512 suffit : variation lente
    # Contrôle du raccord : saut au bord comparé au saut moyen intérieur
    saut = lambda a, ax: np.abs(np.diff(a, axis=ax)).mean()
    for ax in (0, 1):
        bord = np.abs(np.take(srgb, 0, ax) - np.take(srgb, -1, ax)).mean()
        print(f"{nom} raccord axe {ax} : bord {bord:.4f}, intérieur {saut(srgb, ax):.4f}")
    print(nom, "moyenne sRGB", (srgb.mean((0, 1)) * 255).round(), "rugosité min", rug.min().round(2))
    # Aperçu 2 x 2 éclairé en biais
    soleil = np.array([0.55, 0.45, 0.70]); soleil /= np.linalg.norm(soleil)
    lum = np.clip((n * soleil).sum(-1), 0, 1)[..., None] * np.array([1.05, 0.98, 0.88]) + np.array([0.30, 0.33, 0.42])
    vue = np.clip((img * lum), 0, 1) ** (1 / 2.2)
    vue = np.tile((vue * 255).astype(np.uint8)[::-1], (2, 2, 1))
    Image.fromarray(vue).resize((1200, 1200), Image.LANCZOS).save(TMP / f"{nom}_apercu.jpg", quality=88)


if __name__ == "__main__":
    noms = list(RELIEFS) if sys.argv[1] == "tout" else sys.argv[1].split(",")
    etape = sys.argv[2] if len(sys.argv) > 2 else "tout"
    for nom in noms:
        if etape in ("preparer", "tout"):
            preparer(nom)
        if etape in ("peindre", "tout"):
            peindre(nom)
