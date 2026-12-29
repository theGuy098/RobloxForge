"""Famille `ville` : immeubles des quatre quartiers (agent immeubles). Géométrie : villes_geo.py. Graine fixe.

Production (Python seul, aucun Blender) :  python art/blender/premium/villes_immeubles.py --lot 1
Planche (Blender relit le GLB livré) :      bash tools/verrou_blender.sh <blender.exe> --background \
    --python art/blender/premium/villes_immeubles.py -- --planche 1 --vue rue --ids 1,2,3
Styles : colombage (vieille ville), marchand (pierre claire, toits vert-de-gris), forge (brique, ardoise sombre),
noble (enduit ivoire, toits bleus, or). Types : mitoyen (murs latéraux plats et aveugles, profondeur 28),
angle (un côté mitoyen, un côté sur rue), isole (quatre façades).
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from villes_geo import B, Fr, bounds, cross, fermer, lathe, mix, mul, rbx, slope, tris, write_glb  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "premium", "villes")
PREV = os.path.join(ART, "preview", "premium", "villes")
RDC, ETAGE, PROF = 12.0, 11.0, 28.0  # hauteurs d'étage et profondeur commune des mitoyens (studs)
BUDGET = {"mitoyen": 1500, "angle": 1700, "isole": 1700, "public": 2500}
PALIERS = [(0, 1), (1, 1), (1, 2), (2, 2), (2, 3), (3, 3), (3, 4), (4, 4), (4, 5), (5, 5)]  # économie (façade, côtés)

STYLES = {
    "colombage": dict(
        murs=[(244, 226, 188), (232, 184, 112), (222, 154, 122), (192, 204, 164), (246, 236, 212), (174, 196, 200), (236, 206, 150)],
        toits=[(190, 88, 56), (170, 74, 50), (204, 106, 62), (156, 80, 60)], bois=[(96, 60, 42), (74, 50, 40), (124, 78, 48)],
        pierre=(176, 164, 144), garni=(112, 72, 48), accents=[(58, 124, 120), (184, 66, 54), (86, 120, 62), (210, 146, 52), (72, 92, 140)]),
    "marchand": dict(
        murs=[(238, 222, 186), (228, 206, 164), (244, 232, 208), (222, 206, 178), (236, 212, 176)],
        toits=[(62, 132, 122), (80, 148, 126), (54, 114, 116)], bois=[(120, 78, 48), (98, 66, 46)],
        pierre=(206, 188, 154), garni=(252, 244, 222), accents=[(186, 62, 56), (224, 160, 56), (52, 98, 142), (112, 66, 120), (60, 128, 92)]),
    "forge": dict(
        murs=[(186, 90, 66), (166, 76, 60), (200, 110, 76), (150, 80, 70), (176, 98, 84)],
        toits=[(88, 90, 110), (74, 80, 98), (104, 96, 108)], bois=[(84, 58, 44), (66, 52, 46)],
        pierre=(158, 146, 134), garni=(226, 208, 174), accents=[(214, 124, 52), (62, 112, 116), (196, 166, 70), (92, 106, 74)]),
    "noble": dict(
        murs=[(240, 226, 196), (198, 214, 228), (238, 204, 188), (210, 220, 190), (220, 208, 230)],
        toits=[(78, 106, 154), (66, 90, 136), (94, 120, 162)], bois=[(92, 66, 62), (70, 62, 78)],
        pierre=(212, 208, 200), garni=(250, 242, 226), accents=[(60, 84, 146), (150, 52, 70), (52, 112, 98), (116, 78, 138)]),
}
OR, FER = (232, 186, 84), (66, 66, 76)
VERRE = [(96, 142, 164), (108, 152, 168), (88, 132, 158)]
LUEUR = (246, 200, 116)
QUARTIER = {"colombage": "vieille ville", "marchand": "quartier des marchands", "forge": "quartier des forges", "noble": "quartier haut"}


# ------------------------------------------------------------------------------------------------ détails
def verre(b, chaud=0.14):
    c = LUEUR if b.rng.random() < chaud else b.rng.choice(VERRE)
    return mul(c, b.rng.uniform(0.95, 1.08))


def baie(w, h, haut):
    """Contour d'une ouverture, de bas en bas en passant par le haut. haut : plat, arc, ogive, cintre."""
    a = w / 2
    if haut == "ogive":
        return [(-a, 0), (-a, h - w * 0.55), (-a * 0.55, h - w * 0.2), (0, h), (a * 0.55, h - w * 0.2), (a, h - w * 0.55), (a, 0)]
    if haut == "cintre":
        return [(-a, 0), (-a, h - a)] + [(-a * math.cos(t), h - a + a * math.sin(t)) for t in (math.pi / 4, math.pi / 2, 3 * math.pi / 4)] + [(a, h - a), (a, 0)]
    if haut == "arc":
        return [(-a, 0), (-a, h - w * 0.2), (0, h), (a, h - w * 0.2), (a, 0)]
    return [(-a, 0), (-a, h), (a, h), (a, 0)]


def cadre(F, pts, ep, n, col, alterne=None):
    """Encadrement en relief autour d'un contour ; alterne = seconde teinte de claveaux."""
    b = F.b
    cx = 0
    w = max(p[0] for p in pts) * 2
    ext = [(cx + p[0] * (1 + 2 * ep / w), p[1] + (ep if p[1] > 0.01 else 0)) for p in pts]
    for i in range(len(pts) - 1):
        a, c, d, e = pts[i], pts[i + 1], ext[i + 1], ext[i]
        cc = alterne if alterne and i % 2 else col
        k = 1.06 if 0 < i < len(pts) - 2 else 0.98
        b.poly("Murs", [F.p(*a, n), F.p(*c, n), F.p(*d, n), F.p(*e, n)], mul(cc, k))
        if b.q < 3 or k > 1:
            b.poly("Murs", [F.p(*e, 0), F.p(*d, 0), F.p(*d, n), F.p(*e, n)][::-1], mul(cc, 1.1 if k > 1 else 0.86))
        if b.q < 1:
            b.poly("Murs", [F.p(*a, n), F.p(*c, n), F.p(*c, 0), F.p(*a, 0)][::-1], mul(cc, 0.62))


def fenetre(F, u, v, w, h, S, haut="plat", volets=None, fleurs=False, simple=False, alterne=None, prio=5):
    b = F.b
    G = F.at(u, v)
    if b.q >= 4 and haut == "cintre":
        haut = "arc"
    pts = baie(w, h, haut)
    g = verre(b)
    eco = "lr" if b.q >= 3 else ""
    if b.lo:
        G.quad(-w / 2 - 0.3, w / 2 + 0.3, -0.3, h, 0.45, (mul(g, 0.9), mul(g, 0.66)), pr=prio)
        return
    cg = [mul(g, 1.12 if y < 0.1 and x < 0 else (0.62 if y > h * 0.5 else 0.95)) for x, y in pts]
    m = S["menuis"]
    if simple:  # fenêtre de second rang : tout est peint à plat, sauf l'appui et le linteau
        k = 1 + 1.1 / w
        G.shape([(x * k, y + (0.5 if y > 0.1 else -0.1)) for x, y in pts][::-1], 0.07, mul(S["garni"], 0.97))
        G.shape(pts[::-1], 0.16, cg[::-1], "Vitres")
        if haut == "plat":
            G.box(-w / 2 - 0.6, w / 2 + 0.6, h + 0.1, h + 0.75, 0, 0.4, S["garni"], "bt" + eco)
        G.box(-w / 2 - 0.6, w / 2 + 0.6, -0.65, 0, 0, 0.6, S["garni"], "bd" + eco)
        G.quad(-0.13, 0.13, 0, h * 0.98, 0.24, m)
        if b.q < 5:
            G.quad(-w / 2, w / 2, h * 0.56, h * 0.56 + 0.24, 0.24, m)
        if volets and b.q < 5:
            for s in (-1, 1):
                x = s * (w / 2 + 0.6 + w * 0.2)
                G.quad(x - w * 0.19, x + w * 0.19, -0.1, h * 0.96, 0.2, (mul(volets, 0.9), mul(volets, 1.04)))
        return
    G.shape(pts[::-1], 0.1, cg[::-1], "Vitres")
    cadre(G, pts, 0.55, 0.42, S["garni"], alterne)
    G.box(-w / 2 - 0.9, w / 2 + 0.9, -0.55, 0.05, 0, 0.85, S["garni"], ("bd" if b.q else "b") + eco)
    for x in ((0,) if w < 4.3 else (-w / 6, w / 6)):
        G.quad(x - 0.14, x + 0.14, 0, h * (0.97 if x == 0 or haut == "plat" else 0.8), 0.22, m)
    G.quad(-w / 2, w / 2, h * 0.56, h * 0.56 + 0.26, 0.22, m)
    if volets and b.q < 3:
        lw = min(1.5, w * 0.36)
        hv = h - (w * 0.45 if haut in ("ogive", "cintre") else 0)
        for s in (-1, 1):
            x = s * (w / 2 + 0.6 + lw / 2)
            t = mul(volets, b.rng.uniform(0.92, 1.06))
            G.box(x - lw / 2, x + lw / 2, -0.1, hv, 0, 0.32, t, "btd" if b.q else "bd")
            if b.q < 2:
                G.quad(x - lw / 2 + 0.2, x + lw / 2 - 0.2, hv * 0.62, hv * 0.72, 0.4, mul(volets, 0.72))
    if fleurs and b.q < 3:
        G.box(-w / 2 - 0.3, w / 2 + 0.3, 0.05, 0.95, 0.35, 1.35, S["bois"], "bd")
        fl = b.rng.choice([(226, 84, 92), (240, 176, 66), (232, 130, 176), (246, 240, 226)])
        n = 3
        for i in range(n):
            x = -w / 2 + w * (i + 0.5) / n
            touffe(G, x, 0.9, 0.85, w / n * 0.62, 1.2, fl if i % 2 == 0 else (92, 142, 66))


def touffe(G, u, v, n, r, h, col, plein=False):
    """Touffe ou miche arrondie : flancs évasés et dessus bombé, 8 triangles (l'arrière est caché)."""
    P = G.p
    dx = G.b.rng.uniform(-0.12, 0.12)

    def anneau(k, z):
        return [P(u + dx - r * k, v + z, n - r * 0.7 * k), P(u + dx - r * k, v + z, n + r * 0.7 * k), P(u + dx + r * k, v + z, n + r * 0.7 * k), P(u + dx + r * k, v + z, n - r * 0.7 * k)]
    c, t = anneau(1.0, 0), anneau(0.62, h * 0.72)
    for i, k in enumerate((0.92, 1.0, 0.95)):
        G.b.poly("Murs", [c[i], c[i + 1], t[i + 1], t[i]], [mul(col, k * 0.78), mul(col, k * 0.78), mul(col, k * 1.04), mul(col, k * 1.04)])
    if plein:
        G.b.poly("Murs", [c[3], c[0], t[0], t[3]], mul(col, 0.8))
    G.b.poly("Murs", [t[1], t[2], t[3], t[0]], mul(col, 1.16))


def mur(F, u0, u1, v0, v1, col, pr=0, cols=2, ombre=0.84, pied=1.0):
    """Mur peint : plus sombre sous le débord, teinte qui varie d'une travée à l'autre."""
    b = F.b
    if b.lo:
        if b.bois and pr == 0:  # de loin, les colombages foncent la façade
            col = mix(col, b.bois, 0.24)
        F.quad(u0, u1, v0, v1, 0, (mul(col, pied), mul(col, 0.94)), pr=pr)
        return
    n = 1 if b.q >= 2 else cols
    vm = v0 + (v1 - v0) * 0.72
    for i in range(n):
        a, e = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
        t = b.rng.uniform(0.96, 1.03)
        F.quad(a, e, v0, vm, 0, (mul(col, t * pied), mul(col, t * 1.02)))
        F.quad(a, e, vm, v1, 0, (mul(col, t * 1.02), mul(col, t * ombre)))


def pierres(F, w, h, col, n, libre):
    """Quelques blocs apparents, en relief léger, là où aucune baie ne passe."""
    if F.b.lo or F.b.q >= 1:
        return
    for _ in range(n):
        u, v = F.b.rng.choice(libre) + F.b.rng.uniform(-0.3, 0.3), F.b.rng.uniform(0.8, h - 2.4)
        lw = F.b.rng.uniform(0.6, 1.0)
        F.box(u - lw, u + lw, v, v + 0.8, 0, 0.18, mul(col, F.b.rng.uniform(0.86, 1.1)), "blrd")


def chaine(F, u, v0, v1, col, s):
    """Chaîne d'angle en pierres alternées."""
    if F.b.lo:
        return
    if F.b.q >= 3:
        F.quad(u if s > 0 else u - 1.5, u + 1.5 if s > 0 else u, v0, v1, 0.12, mul(col, 1.02))
        return
    k, v, pas = 0, v0 + 0.3, 2.75 if F.b.q < 2 else 3.7
    while v + pas * 0.8 < v1:
        lw = 1.9 if k % 2 else 1.25
        a, e = (u, u + lw) if s > 0 else (u - lw, u)
        F.box(a, e, v, v + pas * 0.82, 0, 0.3, mul(col, F.b.rng.uniform(0.93, 1.05)), "bd" + ("l" if s > 0 else "r"))
        v, k = v + pas, k + 1


def bandeau(F, u0, u1, v, col, h=0.8, n=0.7, pr=None):
    if F.b.lo:
        if pr is not None:
            F.quad(u0, u1, v - 0.3, v + h, 0.4, col, pr=pr)
        return
    F.box(u0, u1, v, v + h, 0, n, col, "blr")


def porte(F, u, S, w=4.2, h=7.5, haut="arc", perron=True):
    b = F.b
    G = F.at(u)
    if b.lo:
        G.quad(-w / 2, w / 2, 0, h, 0.45, mul(S["porte"], 0.85), pr=3)
        return
    pts = baie(w, h, haut)
    c = S["porte"]
    k = 3
    for i in range(k):  # planches de trois tons
        a, e = -w / 2 + w * i / k, -w / 2 + w * (i + 1) / k

        def top(x):
            for (x0, y0), (x1, y1) in zip(pts[1:-1], pts[2:-1]):
                if x0 - 1e-6 <= x <= x1 + 1e-6:
                    return y0 + (y1 - y0) * (x - x0) / ((x1 - x0) or 1)
            return h
        t = mul(c, (0.94, 1.06, 0.99)[i])
        m = [(x, top(x)) for x, _ in pts if a + 1e-3 < x < e - 1e-3 and _ > 0.01]
        poly = [(a, 0.3), (e, 0.3), (e, top(e))] + m[::-1] + [(a, top(a))]
        G.shape(poly, 0.12, [mul(t, 0.8), mul(t, 0.8)] + [mul(t, 1.0)] * (len(poly) - 2))
    for v in (h * 0.2, h * 0.58):
        G.quad(-w / 2, w * 0.2, v, v + 0.3, 0.2, FER)
    G.box(w * 0.28, w * 0.28 + 0.4, h * 0.42, h * 0.42 + 0.4, 0.1, 0.55, OR, "bd")
    cadre(G, pts, 0.8, 0.6, S["encadre"], None)
    if perron:
        G.box(-w / 2 - 1, w / 2 + 1, 0, 0.45, 0, 1.6, S["pierre"], "bd")


def lanterne(F, u, v, n=1.4):
    b = F.b
    if b.lo or b.q >= 3:
        return
    G = F.at(u, v)
    G.box(-0.12, 0.12, 1.75, 2.0, 0, n + 0.1, FER, "bd")
    G.box(-0.42, 0.42, 0, 1.2, n - 0.42, n + 0.42, LUEUR, "td", "Vitres")
    P, t = G.p, G.p(0, 1.85, n)
    c = [P(-0.62, 1.2, n + 0.62), P(0.62, 1.2, n + 0.62), P(0.62, 1.2, n - 0.62), P(-0.62, 1.2, n - 0.62)]
    for i in range(4):
        b.poly("Murs", [c[i], c[(i + 1) % 4], t], mul(FER, 1.1))


EMBLEMES = {  # polygones (couleur, points) dans [-1, 1]
    "boulanger": [((222, 160, 80), [(-0.8, -0.3), (0.8, -0.3), (0.95, 0.1), (0.5, 0.5), (-0.5, 0.5), (-0.95, 0.1)]), ((248, 214, 140), [(-0.3, -0.1), (-0.1, -0.1), (0.1, 0.4), (-0.1, 0.4)])],
    "forgeron": [((92, 96, 112), [(-0.9, 0.2), (0.2, 0.2), (0.7, 0.55), (-0.9, 0.55)]), ((92, 96, 112), [(-0.45, -0.6), (0.35, -0.6), (0.05, 0.2), (-0.15, 0.2)])],
    "tavernier": [((232, 176, 72), [(-0.55, -0.7), (0.35, -0.7), (0.35, 0.35), (-0.55, 0.35)]), ((252, 246, 230), [(-0.65, 0.35), (0.45, 0.35), (0.3, 0.75), (-0.5, 0.75)]), ((232, 176, 72), [(0.35, -0.4), (0.8, -0.3), (0.8, 0.2), (0.35, 0.1)])],
    "apothicaire": [((110, 196, 150), [(-0.7, -0.7), (0.7, -0.7), (0.2, 0.2), (-0.2, 0.2)]), ((236, 240, 236), [(-0.2, 0.2), (0.2, 0.2), (0.2, 0.8), (-0.2, 0.8)])],
    "tisserand": [((206, 72, 88), [(-0.7, -0.5), (0.7, -0.5), (0.7, 0.5), (-0.7, 0.5)]), ((248, 222, 160), [(-0.7, -0.12), (0.7, -0.12), (0.7, 0.12), (-0.7, 0.12)])],
    "libraire": [((250, 240, 214), [(-0.85, -0.5), (0, -0.65), (0, 0.5), (-0.85, 0.65)]), ((226, 212, 180), [(0, -0.65), (0.85, -0.5), (0.85, 0.65), (0, 0.5)])],
    "cordonnier": [((168, 96, 56), [(-0.5, -0.7), (0.8, -0.7), (0.8, -0.3), (0.1, -0.1), (0.05, 0.8), (-0.5, 0.8)])],
    "poissonnier": [((120, 176, 204), [(-0.9, 0), (-0.2, -0.45), (0.45, 0), (-0.2, 0.45)]), ((92, 146, 180), [(0.3, 0), (0.85, -0.45), (0.85, 0.45)])],
    "joaillier": [((244, 200, 90), [(-0.8, -0.5), (0.8, -0.5), (0.9, 0.5), (0.4, 0), (0, 0.7), (-0.4, 0), (-0.9, 0.5)][:2] + [(0.9, 0.45), (-0.9, 0.45)]), ((210, 70, 90), [(0, -0.35), (0.3, 0), (0, 0.35), (-0.3, 0)])],
    "fleuriste": [((236, 110, 140), [(-0.6, 0.1), (-0.3, -0.3), (0.3, -0.3), (0.6, 0.1), (0.3, 0.7), (-0.3, 0.7)]), ((104, 158, 78), [(-0.1, -0.9), (0.1, -0.9), (0.1, -0.3), (-0.1, -0.3)])],
    "armurier": [((176, 60, 58), [(0, -0.85), (0.7, -0.1), (0.7, 0.7), (-0.7, 0.7), (-0.7, -0.1)]), ((244, 216, 130), [(-0.15, -0.5), (0.15, -0.5), (0.15, 0.6), (-0.15, 0.6)])],
    "cirier": [((250, 240, 210), [(-0.25, -0.8), (0.25, -0.8), (0.25, 0.2), (-0.25, 0.2)]), ((246, 170, 60), [(-0.22, 0.25), (0.22, 0.25), (0, 0.85)])],
}
ETALS = {"boulanger": (226, 166, 92), "poissonnier": (150, 190, 208), "fleuriste": (232, 110, 140), "apothicaire": (124, 190, 150), "tisserand": (198, 84, 110),
         "libraire": (150, 84, 70), "cordonnier": (170, 104, 66), "joaillier": (240, 198, 96), "armurier": (148, 152, 166), "forgeron": (120, 124, 140),
         "tavernier": (190, 120, 70), "cirier": (244, 226, 180)}


def enseigne(F, u, v, metier, S, r=1.5):
    """Enseigne perpendiculaire à la rue : potence de fer, panneau peint, emblème des deux côtés."""
    b = F.b
    if b.lo:
        return
    F.box(u - 0.12, u + 0.12, v + r + 0.35, v + r + 0.65, 0, 2 * r + 1.4, FER, "b")
    o = F.p(u, v, r + 0.9)
    U, N = F.u, F.n
    for s in (1, -1):
        # repère du panneau : normale s * U
        G = Fr(b, o, tuple(-s * k for k in N) if s > 0 else N, tuple(s * k for k in U))
        if cross(G.u, (0, 0, 1))[0] * G.n[0] + cross(G.u, (0, 0, 1))[1] * G.n[1] < 0:
            G = Fr(b, o, tuple(-k for k in G.u), G.n)
        hexa = [(-r, -r * 0.75), (-r * 0.6, -r), (r * 0.6, -r), (r, -r * 0.75), (r, r), (-r, r)]
        G.shape(hexa, 0.18, mul(S["accent"], 0.9))
        G.shape([(x * 0.84, y * 0.84) for x, y in hexa], 0.24, (250, 238, 208))
        for col, pts in EMBLEMES[metier]:
            G.shape([(x * r * 0.68, y * r * 0.68) for x, y in pts], 0.3, col)
        if s > 0:
            for (x0, y0), (x1, y1) in zip(hexa, hexa[1:] + hexa[:1]):
                b.poly("Murs", [G.p(x0, y0, -0.18), G.p(x1, y1, -0.18), G.p(x1, y1, 0.18), G.p(x0, y0, 0.18)], mul(S["accent"], 0.7))


def auvent(F, u0, u1, v, S, prof=3.4, chute=1.9, toile=True):
    b = F.b
    c, cl = S["accent"], (250, 240, 216)
    if b.lo:
        b.poly("Murs", [F.p(u0, v - chute, prof), F.p(u1, v - chute, prof), F.p(u1, v), F.p(u0, v)], mix(c, cl, 0.25), 2)
        return
    n = max(3, int((u1 - u0) / 1.7)) | 1
    if b.q >= 2:
        n = max(3, n // 2 | 1)
    for i in range(n):
        a, e = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
        cc = (c if i % 2 == 0 else cl) if toile else mul(S["bois"], 1.15 + 0.1 * (i % 2))
        b.poly("Murs", [F.p(a, v - chute, prof), F.p(e, v - chute, prof), F.p(e, v), F.p(a, v)], [mul(cc, 1.05), mul(cc, 1.05), mul(cc, 0.9), mul(cc, 0.9)], dbl=True)
        if toile:
            F.shape([(a, v - chute), (a, v - chute - 0.55), ((a + e) / 2, v - chute - 0.95), (e, v - chute - 0.55), (e, v - chute)], prof, mul(cc, 0.94))
    for x in (u0 + 0.15, u1 - 0.15):
        b.poly("Murs", [F.p(x, v - chute, prof), F.p(x, v - 0.1), F.p(x, v - chute - 0.6)], mul(S["bois"], 0.8), dbl=True)


def vitrine(F, u0, u1, S, metier, h=8.2, store=True, etal=True):
    b = F.b
    c = S["accent"]
    if b.lo:
        F.quad(u0, u1, 1.5, h - 0.4, 0.45, mul(VERRE[0], 0.85), pr=3)
        if store:
            auvent(F, u0 - 0.3, u1 + 0.3, h + 1.9, S)
        return
    w = u1 - u0
    G = F.at((u0 + u1) / 2)
    F.box(u0, u1, 0, 2.3, 0, 0.6, mul(c, 0.86), "bd")
    np = max(1, round(w / 3.4))
    if b.q < 2:
        for i in range(np):
            a = u0 + w * i / np + 0.45
            F.quad(a, a + w / np - 0.9, 0.55, 1.85, 0.68, mul(c, 1.1))
    g = verre(b, 0.45)
    F.quad(u0 + 0.4, u1 - 0.4, 2.3, h - 0.5, 0.15, (mul(g, 1.12), mul(g, 0.72)), "Vitres")
    cadre(G.at(0, 2.3), [(-w / 2 + 0.45, 0), (-w / 2 + 0.45, h - 2.9), (w / 2 - 0.45, h - 2.9), (w / 2 - 0.45, 0)], 0.5, 0.55, c)
    for i in range(1, np + 1):
        if i < np:
            x = u0 + w * i / np
            F.quad(x - 0.17, x + 0.17, 2.3, h - 0.5, 0.3, mul(c, 0.96))
    F.quad(u0 + 0.4, u1 - 0.4, h * 0.72, h * 0.72 + 0.28, 0.32, mul(c, 0.96))
    if etal:  # comptoir garni : ce que l'on vend se voit de la rue
        F.box(u0 + 0.2, u1 - 0.2, 2.2, 2.6, 0.2, 1.9, mul(S["bois"], 1.35), "b")
        k = max(3, int(w / 1.5)) if b.q < 2 else 3
        m = ETALS[metier]
        for i in range(k):
            x = u0 + 0.7 + (w - 1.4) * (i + 0.5) / k
            t = mul(m, b.rng.uniform(0.82, 1.14)) if i % 3 else mix(m, (250, 232, 190), 0.45)
            if metier in ("fleuriste", "poissonnier", "boulanger"):
                touffe(F, x, 2.6, 1.15, 0.6, b.rng.uniform(0.6, 1.0), t)
            else:
                F.box(x - 0.42, x + 0.42, 2.6, 2.6 + b.rng.uniform(0.6, 1.5), 0.75, 1.5, t, "bd")
    if store:
        auvent(F, u0 - 0.3, u1 + 0.3, h + 1.9, S)


# ------------------------------------------------------------------------------------------------ rez-de-chaussée
def rdc(F, w, S, sp, lateral=False):
    """Un rez-de-chaussée par type de façade. Rend la position u de la porte."""
    b, k, h = F.b, sp["rdc"], RDC
    st = sp["style"]
    haut = {"colombage": "plat", "marchand": "cintre", "forge": "arc", "noble": "ogive"}[st]
    s = sp["miroir"]
    if lateral:  # côté sur rue d'un immeuble d'angle ou isolé : fenêtres basses, une vitrine près de l'angle
        n = max(2, round(w / 9))
        for i in range(n):
            u = -w / 2 + w * (i + 0.5) / n
            pres = (lateral == "d" and i == 0) or (lateral == "g" and i == n - 1)
            if pres and k in ("boutique", "double_boutique", "taverne"):
                vitrine(F, u - w / n / 2 + 1.2, u + w / n / 2 - 1.2, S, sp["metier"], etal=False)
            else:
                fenetre(F, u, 3.2, 3.2, 5.4, S, haut, simple=b.q > 0)
        return 0
    if k == "arcades":
        n = max(2, round(w / 8))
        R, pas = -4.0, w / n
        G = F.at(0, 0, R)
        mur(G, -w / 2, w / 2, 0, h, mul(S["base"], 0.72), pr=1)
        F.b.poly("Murs", [F.p(-w / 2, h - 0.4, 0), F.p(w / 2, h - 0.4, 0), F.p(w / 2, h - 0.4, R), F.p(-w / 2, h - 0.4, R)][::-1], mul(S["base"], 0.5))
        for c in (-1, 1):  # joues intérieures de la galerie
            F.b.poly("Murs", [F.p(c * w / 2, 0, R), F.p(c * w / 2, 0, 0), F.p(c * w / 2, h, 0), F.p(c * w / 2, h, R)][::c], mul(S["base"], 0.6), 3)
        pd = 0 if s > 0 else n - 1
        for i in range(n):
            u = -w / 2 + pas * (i + 0.5)
            if i == pd:
                porte(G, u, S, 4.0, 7.5, "arc", False)
            else:
                vitrine(G, u - pas / 2 + 1.1, u + pas / 2 - 1.1, S, sp["metier"], 7.6, False, b.q < 1)
            a = pas / 2 - 1.0
            arc = [(-a, 5.6)] + [(-a * math.cos(t), 5.6 + a * 0.95 * math.sin(t)) for t in (0.52, 1.05, 1.57, 2.09, 2.62)] + [(a, 5.6)]
            H = F.at(u)
            for (x0, y0), (x1, y1) in zip(arc, arc[1:]):
                H.shape([(x0, y0), (x1, y1), (x1, h), (x0, h)], 0, mul(S["base"], b.rng.uniform(0.97, 1.05)), pr=4)
                b.poly("Murs", [H.p(x0, y0, 0), H.p(x0, y0, -1.6), H.p(x1, y1, -1.6), H.p(x1, y1, 0)], mul(S["base"], 0.7))
                if b.q < 2:
                    k0, k1 = 1.0, 1.13
                    H.shape([(x0 * k0, y0), (x1 * k0, y1), (x1 * k1, 5.6 + (y1 - 5.6) * k1), (x0 * k1, 5.6 + (y0 - 5.6) * k1)], 0.12, S["garni"])
        for i in range(n + 1):
            u = -w / 2 + pas * i
            a, e = max(-w / 2, u - 1.0), min(w / 2, u + 1.0)
            if b.lo:
                F.quad(a, e, 0, 5.6, 0, S["base"], pr=3)
                continue
            F.box(a, e, 0, 5.6, -1.6, 0, S["base"], "btd" + ("l" if i == 0 else "") + ("r" if i == n else ""))
            F.quad(a, e, 5.6, h, 0, S["base"])
            F.box(a, e, 5.0, 5.7, 0, 0.35, S["garni"], "b")
            F.box(a, e, 0, 1.2, 0, 0.35, mul(S["base"], 0.85), "bd")
        enseigne(F, s * (w / 2 - pas), 8.4, sp["metier"], S)
        lanterne(F, -s * (w / 2 - pas), 7.6)
        return -w / 2 + pas * (pd + 0.5)
    mur(F, -w / 2, w / 2, 0, h, S["base"], pr=1, cols=3, pied=0.8)
    if not b.lo:
        F.box(-w / 2, w / 2, 0, 1.1, 0, 0.35, mul(S["base"], 0.82), "bd")
    if k == "atelier":  # grande porte charretière et petite porte
        gw = min(9.0, w * 0.42)
        u = -s * (w / 2 - gw / 2 - 1.8)
        G = F.at(u)
        ud = s * (w / 2 - 4.0)
        if b.lo:
            G.quad(-gw / 2, gw / 2, 0, 9, 0.45, mul(S["bois"], 0.8), pr=2)
        else:
            pts = baie(gw, 9.4, "arc")
            G.shape(pts[::-1], 0.1, (52, 40, 40))
            # foyer rougeoyant sous sa hotte, enclume devant
            G.quad(-gw * 0.34, gw * 0.34, 1.6, 4.6, 0.16, ((255, 206, 104), (214, 84, 40)), "Vitres")
            G.shape([(-gw * 0.42, 4.6), (gw * 0.42, 4.6), (gw * 0.2, 7.6), (-gw * 0.2, 7.6)], 0.3, mul(S["pierre"], 0.8))
            G.box(-gw * 0.42, gw * 0.42, 0, 1.7, 0.1, 0.8, mul(S["pierre"], 0.72), "bd")
            G.box(-0.7, 0.7, 0, 1.6, 1.4, 2.4, S["bois"], "bd")
            G.box(-1.5, 1.2, 1.6, 2.5, 1.35, 2.45, (112, 116, 132), "b")
            cadre(G, pts, 1.1, 0.7, S["garni"], mul(S["mur"], 1.05))
            for q in (-1, 1):  # vantaux ouverts contre le mur
                x0, x1 = sorted((q * (gw / 2 + 1.1), q * (gw / 2 + 1.1 + min(3.0, w * 0.1))))
                if -w / 2 < u + x0 and u + x1 < w / 2:
                    G.box(x0, x1, 0.2, 7.6, 0, 0.5, S["porte"], "bd")
                    for v in (1.6, 5.6):
                        G.quad(x0, x1, v, v + 0.45, 0.58, FER)
            for q, (hh, c) in enumerate(((1.5, S["bois"]), (1.2, mul(S["bois"], 1.3)))):  # caisses devant l'atelier
                x = s * (gw / 2 + 2.2 + q * 2.0) if w > 20 else s * (gw / 2 + 1.6)
                if q == 0 or w > 24:
                    G.box(x - 0.9, x + 0.9, 0, hh * 1.3, 0.6, 2.3, c, "d")
        porte(F, ud, S, 4.0, 7.5, "arc")
        enseigne(F, u + s * (gw / 2 + 1.6), 9.0, sp["metier"], S)
        lanterne(F, ud - s * 3.2, 6.2)
        return ud
    if k == "residence":
        n = max(3, round(w / 6.5)) | 1
        pd = n // 2
        for i in range(n):
            u = -w / 2 + w * (i + 0.5) / n
            if i == pd:
                porte(F, u, S, 4.4, 8.2, haut)
                if st == "noble":  # colonnes et fronton doré
                    for q in (-1, 1):
                        F.box(u + q * 3.4 - 0.5, u + q * 3.4 + 0.5, 0, 9.4, 0, 1.3, S["garni"], "bd")
                    F.box(u - 4.4, u + 4.4, 9.4, 10.1, 0, 1.8, S["garni"], "b")
                    if not b.lo:
                        F.shape([(u - 4.4, 10.1), (u + 4.4, 10.1), (u, 11.9)], 1.4, S["garni"])
                        for q in (-1, 1):
                            b.poly("Murs", [F.p(u, 11.9, 1.4), F.p(u + q * 4.4, 10.1, 1.4), F.p(u + q * 4.4, 10.1), F.p(u, 11.9)][::-q], mul(S["toit"], 1.05))
                        F.shape([(u - 0.6, 10.6), (u + 0.6, 10.6), (u, 11.4)], 1.5, OR)
            else:
                fenetre(F, u, 3.2, min(3.4, w / n * 0.55), 5.6, S, haut, fleurs=b.rng.random() < 0.5)
        du = 3.2 if st != "noble" else 5.2
        lanterne(F, -w / 2 + w * (pd + 0.5) / n + s * du, 6.0)
        return -w / 2 + w * (pd + 0.5) / n
    if k == "cochere":  # grand portail fermé d'une cour, porte et fenêtres
        gw = 8.4
        u = -s * (w / 2 - gw / 2 - 1.8)
        G = F.at(u)
        ud = s * (w / 2 - 4.0)
        G.quad(-gw / 2, gw / 2, 0, 9.0, 0.12 if not b.lo else 0.45, (mul(S["porte"], 0.72), mul(S["porte"], 0.9)), pr=2)
        if not b.lo:
            pts = baie(gw, 9.8, "arc")
            G.shape([(-gw / 2, 8.0), (gw / 2, 8.0), (0, 9.8)], 0.1, mul(S["porte"], 0.75))
            for q in range(6):
                x = -gw / 2 + gw * q / 6
                G.quad(x + 0.1, x + gw / 6 - 0.1, 0.3, 8.0, 0.2, mul(S["porte"], 0.95 + 0.1 * (q % 2)))
            for v in (1.6, 5.8):
                for q in (-1, 1):
                    G.quad(*sorted((q * gw / 2, q * 0.7)), v, v + 0.5, 0.3, FER)
            G.quad(-0.18, 0.18, 0.2, 8.6, 0.32, FER)
            cadre(G, pts, 1.1, 0.8, S["encadre"], None)
            for q in (-1, 1):  # chasse-roues
                G.box(q * (gw / 2 + 0.6) - 0.5, q * (gw / 2 + 0.6) + 0.5, 0, 1.6, 0.6, 1.7, S["pierre"], "bd")
        a, e = sorted((u + s * (gw / 2 + 1.4), ud - s * 3.0))
        if e - a > 3.4:
            fenetre(F, (a + e) / 2, 3.2, min(3.4, (e - a) * 0.6), 5.4, S, haut)
        porte(F, ud, S, 4.0, 7.5, "arc")
        if sp["metier"]:
            enseigne(F, u + s * (gw / 2 + 1.5), 9.2, sp["metier"], S, 1.3)
        lanterne(F, ud - s * 2.8, 6.0)
        return ud
    if k == "appentis":  # échoppes sous un long auvent de tuiles
        ud = s * (w / 2 - 3.4)
        porte(F, ud, S, 4.0, 7.2, "arc", False)
        a, e = (-w / 2 + 1.2, ud - 3.0) if s > 0 else (ud + 3.0, w / 2 - 1.2)
        n = max(1, round((e - a) / 7.5))
        for i in range(n):
            x0, x1 = a + (e - a) * i / n, a + (e - a) * (i + 1) / n
            vitrine(F, x0 + 0.2, x1 - 0.2, S if i % 2 == 0 else dict(S, accent=S["accent2"]), [sp["metier"], sp["metier2"]][i % 2], 7.6, False)
        appentis(F, -w / 2 + 0.2, w / 2 - 0.2, 11.6, S, 3.6, 2.4, poteaux=st == "colombage")
        enseigne(F, ud - s * 2.6, 6.6, sp["metier"], S, 1.1) if w > 18 else None
        return ud
    # boutique, double_boutique, taverne
    ud = {"boutique": s * (w / 2 - 3.6), "taverne": s * (w / 2 - 3.6), "double_boutique": 0.0}[k]
    if w >= 26 and k == "taverne":
        ud = 0.0
    porte(F, ud, S, 4.0, 7.5, "arc" if st != "marchand" else "cintre")
    if k == "taverne":
        zones = [(-w / 2, ud - 3.2), (ud + 3.2, w / 2)]
        for a, e in zones:
            if e - a < 4:
                continue
            n = max(1, round((e - a) / 5.5))
            for i in range(n):
                u = a + (e - a) * (i + 0.5) / n
                fenetre(F, u, 3.0, 3.8, 4.8, S, "arc", volets=S["accent"] if (e - a) / n > 7.6 else None, fleurs=True)
            if e - a > 7:
                F.box(a + 1.2, e - 1.2, 1.5, 1.95, 0.8, 2.2, mul(S["bois"], 1.3), "b")  # banc
                for x in (a + 1.8, e - 1.8):
                    F.box(x - 0.2, x + 0.2, 0, 1.5, 1.0, 2.0, S["bois"], "btd")
        auvent(F, ud - 3.2, ud + 3.2, 10.6, S, 3.0, 1.6, False)
        enseigne(F, ud - (s or 1) * 4.2, 8.6, "tavernier", S, 1.7)
        lanterne(F, ud + (s or 1) * 2.9, 5.8)
        return ud
    if k == "double_boutique":
        vitrine(F, -w / 2 + 1.3, -3.4, S, sp["metier"])
        vitrine(F, 3.4, w / 2 - 1.3, dict(S, accent=S["accent2"]), sp["metier2"])
        enseigne(F, -3.1, 9.6, sp["metier"], S, 1.3)
        lanterne(F, 3.0, 6.4)
    else:
        a, e = (-w / 2 + 1.3, ud - 3.3) if s > 0 else (ud + 3.3, w / 2 - 1.3)
        vitrine(F, a, e, S, sp["metier"])
        enseigne(F, ud + s * 2.95, 8.8, sp["metier"], S)
        lanterne(F, ud - s * 2.75, 6.0)
    return ud


# ------------------------------------------------------------------------------------------------ étages
def travees(w, sp):
    """Bords des travées. rythme : egal, axe (large au centre), bords (larges aux extrémités), alterne, decale."""
    n = max(2, round(w / sp.get("travee", 6.6)))
    r = sp.get("rythme", "egal")
    if r == "axe" and n >= 3:
        n -= 1 - n % 2
        P = [1.0] * n
        P[n // 2] = 1.6
    elif r == "bords" and n >= 3:
        P = [1.4] + [1.0] * (n - 2) + [1.4]
    elif r == "alterne" and n >= 3:
        P = [1.35 if k % 2 == 0 else 0.85 for k in range(n)]
    elif r == "decale":
        P = [1.0] * n
        P[0 if sp["miroir"] > 0 else -1] = 1.55
    else:
        P = [1.0] * n
    t, E = sum(P), [-w / 2]
    for p in P:
        E.append(E[-1] + w * p / t)
    return E


def percer(F, a, e, v, h, S, sp, haut, i, k, prio, volets=None, alterne=None, fmax=3.5):
    """Remplit une travée [a, e] : une baie, deux jumelles, ou une large baie à meneaux selon la place."""
    b, pas, u = F.b, e - a, (a + e) / 2
    fl = (k * 3 + i * 2 + sp["seed"]) % 5 == 0
    if sp.get("petit_haut") and i == sp["n"] - 1 and i > 1:
        v, h = v + 0.7, h * 0.7
        haut = "plat" if haut == "ogive" else haut
    if sp.get("jumelles") and pas > 6.2 or pas > 8.4 and sp.get("grand") == "jumelles":
        d = min(2.0, pas * 0.22)
        for q in (-1, 1):
            fenetre(F, u + q * d, v, min(2.6, d * 1.36), h, S, haut, alterne=alterne, prio=prio)
    elif pas > 8.4:
        fenetre(F, u, v, min(5.6, pas * 0.58), h, S, "plat" if haut == "ogive" else haut, None, fl, alterne=alterne, prio=prio)
    else:
        fenetre(F, u, v, min(fmax, pas * 0.5), h, S, haut, volets if pas > 6 else None, fl, alterne=alterne, prio=prio)


def losange(F, u, v, r, k, n, col, part="Murs"):
    F.shape([(u - r, v), (u, v - r * k), (u + r, v), (u, v + r * k)], n, col, part)


def medaillon(F, u, v, r, S, motif):
    """Peinture murale : disque clair, astre, feuille ou blason."""
    if F.b.lo:
        return
    o = [(u + math.cos(t * math.pi / 4) * r, v + math.sin(t * math.pi / 4) * r) for t in range(8)]
    F.shape([(u + (x - u) * 1.16, v + (y - v) * 1.16) for x, y in o], 0.1, S["accent"])
    F.shape(o, 0.18, (250, 238, 210))
    if motif in EMBLEMES:
        for col, pts in EMBLEMES[motif]:
            F.shape([(u + x * r * 0.66, v + y * r * 0.66) for x, y in pts], 0.26, col)
    else:
        for t in range(4):
            a = t * math.pi / 4
            c, s = math.cos(a) * r * 0.86, math.sin(a) * r * 0.86
            F.shape([(u - c, v - s), (u + s * 0.22, v - c * 0.22), (u + c, v + s), (u - s * 0.22, v + c * 0.22)], 0.24 + t * 0.02, OR)


def galerie(F, w, S, sp, n, h):
    """Galerie ajourée sur toute la largeur : arcs de pierre, ou poteaux et liens de bois."""
    b, bois = F.b, sp["style"] == "colombage"
    c = S["bois"] if bois else S["garni"]
    if b.lo:
        F.quad(-w / 2 + 1.5, w / 2 - 1.5, 3.4, 8.4, 0.45, mix(LUEUR, S["mur"], 0.25), pr=4)
        for k in range(1, n):
            u = -w / 2 + w * k / n
            F.quad(u - 0.5, u + 0.5, 3.4, 8.4, 0.8, c, pr=6)
        return
    F.quad(-w / 2 + 1, w / 2 - 1, 3.2, h - 1.4, 0.06, (mul(S["mur"], 0.55), mul(S["mur"], 0.35)))
    m = n if bois else n * 2
    pl = (w - 2) / m
    for k in range(m + 1):
        u = -w / 2 + 1 + pl * k
        F.box(u - 0.32, u + 0.32, 3.4, h - 1.3 if bois else 7.4, 0, 0.9, c, "btd")
        if k == m:
            break
        x0, x1, xm = u, u + pl, u + pl / 2
        if bois:
            F.bar(x0, 6.8, x0 + pl * 0.3, h - 1.4, 0.45, 0.4, 0.8, c)
            F.bar(x1 - pl * 0.3, h - 1.4, x1, 6.8, 0.45, 0.4, 0.8, c)
        else:
            F.shape([(x0, h - 1.2), (x0, 7.2), (x0 + pl * 0.2, 8.4), (xm, 8.9), (xm, h - 1.2)], 0.7, c)
            F.shape([(xm, h - 1.2), (xm, 8.9), (x0 + pl * 0.8, 8.4), (x1, 7.2), (x1, h - 1.2)], 0.7, c)
        F.quad(x0 + 0.5, x1 - 0.5, 3.4, 7.6, 0.12, (mul(LUEUR, 0.95), mul(LUEUR, 0.7)), "Vitres")
    F.box(-w / 2 + 0.8, w / 2 - 0.8, 2.6, 3.5, 0, 1.2, c, "b")
    if bois:
        for k in range(m * 2):
            x = -w / 2 + 1 + (w - 2) * (k + 0.5) / (m * 2)
            F.quad(x - 0.25, x + 0.25, 1.0, 2.7, 0.3, mul(c, 1.1))


def etage(F, w, S, sp, i, saute=(), simple=False, bords=(1, 1)):
    """Façade d'un étage : i = 1 pour le premier. saute : travées prises par un oriel."""
    b, st, h = F.b, sp["style"], sp.get("he", ETAGE)
    if sp.get("bois_haut") and i == sp["n"] - 1:  # dernier étage en pans de bois sur une maison de pierre ou de brique
        st = "colombage"
        S = dict(S, mur=mix(S["mur"], (246, 228, 190), 0.75), garni=S["bois"] if not b.lo else S["garni"])
        sp = dict(sp, style=st)
    E = travees(w, sp)
    n = len(E) - 1
    U = [(a + e) / 2 for a, e in zip(E, E[1:])]
    pm = w / n
    mur(F, -w / 2, w / 2, 0, h, S["mur"] if i % 2 or not sp.get("bicolore") else S["mur2"], cols=n if n < 4 else 2)
    haut = sp.get("baie") or {"marchand": "cintre", "forge": "arc", "noble": "ogive", "colombage": "plat"}[st]
    if sp.get("alterne") and i % 2:
        haut = {"cintre": "arc", "ogive": "plat", "arc": "plat", "plat": "arc"}[haut]
    if st == "colombage" and haut not in ("plat", "arc"):
        haut = "plat"
    volets = S["accent"] if sp["volets"] else None
    prio = 5 if i > 1 else 6
    if simple:  # façade secondaire : mêmes signes de style, à plat
        peint = sp.get("mural") and i == 1 and n >= 3
        for k, u in enumerate(U):
            if peint and k == n // 2:
                medaillon(F, u, 5.6, 2.6, S, sp["metier"] if sp["rdc"] != "residence" else "soleil")
                continue
            fenetre(F, u, 3.2, min(3.2, pm * 0.5), 5.4 if not (sp.get("petit_haut") and i == sp["n"] - 1) else 4.0, S, "arc" if haut in ("cintre", "ogive") else haut, volets if (k + i) % 2 or n < 3 else None, simple=True, prio=7)
        if st == "colombage" and not b.lo:
            for v in (0, h - 1.1):
                F.quad(-w / 2, w / 2, v, v + 1.0, 0.25, S["bois"])
            for k in range(n + 1):
                u = E[k]
                F.quad(max(-w / 2, u - 0.42), min(w / 2, u + 0.42), 1.0, h - 1.1, 0.25, S["bois"])
                if k < n:
                    for q in ((0, 1) if b.q < 4 else (k % 2,)):
                        a, e = (u + 0.4, U[k]) if q else (E[k + 1] - 0.4, U[k])
                        F.bar(*((a, 2.4, e, 1.0) if a < e else (e, 1.0, a, 2.4)), 0.5, 0, 0.2 + 0.02 * q, S["bois"], under=False)
        else:
            bandeau(F, -w / 2, w / 2, 0, S["garni"], pr=6)
            if st == "forge" and not b.lo:
                for u in E:
                    F.quad(max(-w / 2, u - 0.6), min(w / 2, u + 0.6), 0.8, h, 0.25, mul(S["mur"], 0.88))
                F.quad(-w / 2, w / 2, h - 1.4, h - 0.9, 0.12, mul(S["mur"], 0.72))
            elif bords[0]:
                for s, u in ((1, -w / 2), (-1, w / 2)):
                    chaine(F, u, 0.8, h, S["pierre"] if st == "marchand" else S["garni2"], s)
        return
    if sp.get("loggia") == i:
        if st != "colombage":
            bandeau(F, -w / 2, w / 2, 0, S["garni"], pr=6)
        galerie(F, w, S, sp, n, h)
        return
    if st == "colombage":
        bois = S["bois"]
        bard = sp.get("bardage") == i
        if b.lo:
            F.quad(-w / 2, w / 2, 0, 0.9, 0.4, bois, pr=4)
        else:
            F.box(-w / 2, w / 2, 0, 0.9, 0, 0.5, bois, "blr")
            F.box(-w / 2, w / 2, h - 0.8, h, 0, 0.4, bois, "blrt")
            if bard:  # étage bardé de planches ou d'essentes peintes
                c = mix(S["accent"], bois, 0.45)
                m = 6 if b.q < 2 else 4
                for k in range(m):
                    v0, v1 = 0.9 + (h - 1.7) * k / m, 0.9 + (h - 1.7) * (k + 1) / m
                    F.quad(-w / 2, w / 2, v0, v1, 0.1 + 0.02 * (k % 2), (mul(c, b.rng.uniform(1.0, 1.14)), mul(c, 0.82)))
            else:
                F.quad(-w / 2, w / 2, 3.0, 3.5, 0.3, mul(bois, 1.05))
            motif = "" if bard else sp["motif"][i % len(sp["motif"])]
            for k in range(n + 1):
                u = E[k]
                if bard and 0 < k < n:
                    continue
                F.box(max(-w / 2, u - 0.42), min(w / 2, u + 0.42), 0.9, h - 0.8, 0, 0.42, mul(bois, b.rng.uniform(0.94, 1.08)), "btd")
            for k, u in enumerate(U):
                l, r = E[k] + 0.4, E[k + 1] - 0.4
                if motif == "croix":
                    F.bar(l, 1.0, r, 3.0, 0.5, 0, 0.3, bois)
                    F.bar(l, 3.0, r, 1.0, 0.5, 0, 0.34, bois)
                elif motif == "chevron":
                    F.bar(l, 1.0, u, 3.0, 0.5, 0, 0.3, bois)
                    F.bar(u, 3.0, r, 1.0, 0.5, 0, 0.3, bois)
                elif motif == "vague":
                    F.bar(*((l, 1.0, r, 3.0) if (k + i) % 2 else (l, 3.0, r, 1.0)), 0.55, 0, 0.3, bois)
                elif motif == "losange":
                    F.shape([(u - 1.7, 1.95), (u, 1.0), (u + 1.7, 1.95), (u, 2.9)], 0.3, bois)
                    F.shape([(u - 0.8, 1.95), (u, 1.5), (u + 0.8, 1.95), (u, 2.4)], 0.36, S["accent"])
                elif motif == "brique":
                    for t in range(4):
                        x0, x1 = l + (r - l) * t / 4, l + (r - l) * (t + 1) / 4
                        F.quad(x0, x1, 0.9, 3.0, 0.16, mul((190, 98, 70), 0.9 + 0.13 * ((t + k) % 2)))
                elif motif == "grille":
                    for t in (0.25, 0.5, 0.75):
                        F.quad(l + (r - l) * t - 0.2, l + (r - l) * t + 0.2, 0.9, 3.0, 0.3, bois)
                if k in saute or not motif:
                    continue
                if motif != "grille" or k in (0, n - 1):  # écharpes le long des poteaux
                    c = (r - l) / 2 * 0.55
                    if k == 0:
                        F.bar(l, 6.6, l + c, h - 0.9, 0.5, 0, 0.3, bois)
                    if k == n - 1:
                        F.bar(r - c, h - 0.9, r, 6.6, 0.5, 0, 0.3, bois)
        for k in range(n):
            if k not in saute:
                percer(F, E[k], E[k + 1], 3.7, 5.0, S, sp, haut, i, k, prio, volets if i % 2 else None, fmax=3.3)
        return
    if st == "marchand":
        bandeau(F, -w / 2, w / 2, 0, S["garni"], pr=6)
        if sp.get("raye") and not b.lo:  # assises de deux tons
            for v in (2.4, 5.4, 8.4):
                F.quad(-w / 2, w / 2, v, v + 1.3, 0.05, mul(mix(S["mur"], S["accent"], 0.3), 0.98))
        if i == 1 and sp.get("frise", True):
            F.quad(-w / 2, w / 2, 0.8, 2.2, 0.12, mul(S["accent"], 0.95))
            if not b.lo and b.q < 2:  # frise peinte à losanges
                for k in range(n * 2):
                    losange(F, -w / 2 + w * (k + 0.5) / (n * 2), 1.5, 0.55, 1, 0.2, OR)
        for s, u in ((1, -w / 2), (-1, w / 2)):
            if bords[0 if s > 0 else 1]:
                chaine(F, u, 0.8, h, S["pierre"], s)
        for k, u in enumerate(U):
            if k in saute:
                continue
            if sp.get("fresque") == i and n % 2 and k == n // 2:
                medaillon(F, u, 5.8, min(3.0, (E[k + 1] - E[k]) * 0.4), S, "soleil")
                continue
            percer(F, E[k], E[k + 1], 3.0, 6.2, S, sp, haut, i, k, prio, volets, fmax=3.6)
        if sp.get("balcon") == i:
            balcon(F, w * (0.9 if n < 4 else 0.62), S)
        pierres(F, w, h, S["pierre"], 5, E[1:-1] or [0])
        return
    if st == "forge":
        bandeau(F, -w / 2, w / 2, 0, S["garni"], 0.7, 0.45, pr=6)
        nu = sp.get("pilastres", True)
        if not b.lo:
            F.quad(-w / 2, w / 2, h - 1.5, h - 0.9, 0.12, mul(S["mur"], 0.72))
            for k, u in enumerate(E):
                if nu or k in (0, n):  # pilastres de brique
                    F.box(max(-w / 2, u - 0.6), min(w / 2, u + 0.6), 0.7, h, 0, 0.55, mul(S["mur"], b.rng.uniform(0.84, 0.96)), "btd")
                elif b.q < 4:  # briques vernissées en losange
                    losange(F, u, 5.6, 0.95, 1.7, 0.14, mul(S["garni"], 0.95))
                    losange(F, u, 5.6, 0.5, 1.7, 0.2, mul(S["mur"], 0.7))
                if b.q < 1 and nu and 0 < k < n and i % 2:  # ancre de fer en X
                    F.bar(u - 0.9, 0.9, u + 0.9, 2.7, 0.32, 0.5, 0.75, FER)
                    F.bar(u - 0.9, 2.7, u + 0.9, 0.9, 0.32, 0.5, 0.8, FER)
        for k in range(n):
            if k not in saute:
                percer(F, E[k], E[k + 1], 2.6, 6.4, S, sp, haut, i, k, prio, volets if not nu else None, mul(S["mur"], 1.12), 3.9)
        pierres(F, w, h, S["mur2"], 5, [u + pm * 0.36 for u in U] + [u - pm * 0.36 for u in U])
        return
    # noble
    bandeau(F, -w / 2, w / 2, 0, S["garni"], 0.9, 0.8, pr=6)
    if sp.get("colonnes") and not b.lo:  # ordre de pilastres entre les travées
        for u in E:
            a, e = max(-w / 2, u - 0.55), min(w / 2, u + 0.55)
            F.box(a, e, 0.9, h - 0.9, 0, 0.5, S["garni"], "btd")
            F.box(max(-w / 2, u - 0.85), min(w / 2, u + 0.85), h - 0.9, h, 0, 0.75, S["garni"], "bt")
    else:
        for s, u in ((1, -w / 2), (-1, w / 2)):
            if bords[0 if s > 0 else 1]:
                chaine(F, u, 0.9, h, S["garni2"], s)
    for k, u in enumerate(U):
        if k in saute:
            continue
        if sp.get("fresque") == i and n % 2 and k == n // 2:
            medaillon(F, u, 5.8, min(3.0, (E[k + 1] - E[k]) * 0.4), S, "soleil")
            continue
        percer(F, E[k], E[k + 1], 2.4, 6.6, S, sp, haut, i, k, prio, volets if sp.get("volets_noble") else None)
        pas = E[k + 1] - E[k]
        if haut == "plat" and not b.lo and pas <= 8.4 and not (sp.get("petit_haut") and i == sp["n"] - 1):  # petit fronton
            fw = min(3.5, pas * 0.5)
            F.shape([(u - fw / 2 - 0.8, 9.5), (u + fw / 2 + 0.8, 9.5), (u, 10.7)], 0.5, S["accent"])
    if sp.get("balcon") == i:
        balcon(F, w * (0.9 if n < 4 else 0.62), S)
    if not sp.get("colonnes"):
        pierres(F, w, h, S["garni2"], 3, E[1:-1] or [0])


def balcon(F, w, S, prof=2.4):
    b = F.b
    if b.lo:
        return
    F.box(-w / 2, w / 2, 1.0, 1.6, 0, prof, S["garni"], "b")
    for x in (-w / 2 + 1, 0, w / 2 - 1):
        F.box(x - 0.4, x + 0.4, -0.4, 1.0, 0, 1.5, S["garni"], "bt")
    G = F.at(0, 0, prof - 0.25)
    G.box(-w / 2, w / 2, 4.0, 4.35, 0, 0.3, OR if S["st"] == "noble" else S["bois"], "")
    n = max(4, int(w / (1.3 if b.q < 2 else 2.4)))
    for k in range(n + 1):
        x = -w / 2 + 0.15 + (w - 0.3) * k / n
        G.quad(x - 0.13, x + 0.13, 1.6, 4.0, 0.15, FER if S["st"] == "noble" else mul(S["bois"], 1.1), dbl=True)
    for s in (-1, 1):
        G.box(s * (w / 2 - 0.15) - 0.15, s * (w / 2 - 0.15) + 0.15, 4.0, 4.35, -prof + 0.3, 0, FER, "fb")


def oriel(F, u, S, sp, i0, i1, zt, pignon=False):
    """Avancée vitrée sur plusieurs étages, portée par une console, coiffée d'un petit toit. F : façade, v = 0 au sol."""
    b, st = F.b, S["st"]
    wd, pr = 6.4, 2.6
    ETAGE = sp.get("he", 11.0)
    z0, z1 = RDC + (i0 - 1) * ETAGE + 1.6, RDC + i1 * ETAGE - 0.4
    if pignon:
        z1 = zt + 5.0
    G = F.at(u)
    a, c = wd / 2, wd / 2 - 1.5  # base large, face avant étroite
    P = G.p
    face, coul = S["mur2"] if st in ("colombage", "forge") else S["garni"], S["bois"] if st == "colombage" else S["pierre"]
    if b.lo:
        G.box(-a, a, z0, z1, 0, pr, face, "bdt", pr=3)
    else:
        b.poly("Murs", [P(-c, z0, pr), P(c, z0, pr), P(c, z1, pr), P(-c, z1, pr)], [mul(face, 0.95)] * 2 + [mul(face, 0.88)] * 2)
        b.poly("Murs", [P(-a, z0, 0), P(-c, z0, pr), P(-c, z1, pr), P(-a, z1, 0)], mul(face, 0.92))
        b.poly("Murs", [P(c, z0, pr), P(a, z0, 0), P(a, z1, 0), P(c, z1, pr)], mul(face, 0.92))
        for (x0, n0), (x1, n1) in (((-a, 0), (-c, pr)), ((-c, pr), (c, pr)), ((c, pr), (a, 0))):  # console
            b.poly("Murs", [P(x0 * 0.3, z0 - 3.0, 0), P(x1 * 0.3, z0 - 3.0, 0), P(x1, z0, n1), P(x0, z0, n0)], [mul(coul, 0.6)] * 2 + [mul(coul, 0.98)] * 2)
    s2 = math.hypot(a - c, pr)
    dirs = [((a + c) / 2, pr / 2, (pr / s2, (a - c) / s2)), (0, pr, (0, 1)), (-(a + c) / 2, pr / 2, (-pr / s2, (a - c) / s2))]
    for i in range(i0, i1 + 1):
        zb = RDC + (i - 1) * ETAGE
        for x, n, (dx, dn) in dirs:
            if b.lo and x:
                continue
            nn = tuple(F.u[k] * dx + F.n[k] * dn for k in range(3))
            uu = cross((0, 0, 1), nn)
            H = Fr(b, P(x, zb, n), uu, nn)
            g = verre(b, 0.35)
            fw = 2.4 if x == 0 else 1.9
            if b.lo:
                H.quad(-fw / 2, fw / 2, 3.4, 8.6, 0.4, mul(g, 0.8), pr=4)
                continue
            H.quad(-fw / 2, fw / 2, 3.4, 8.8, 0.12, (mul(g, 1.1), mul(g, 0.68)), "Vitres")
            lw = c if x == 0 else s2 / 2
            H.box(-lw, lw, 2.7, 3.4, 0, 0.45, coul, "blr")
            H.box(-lw, lw, 8.8, 9.6, 0, 0.45, coul, "blr")
            for q in (-1, 1):
                H.quad(q * lw - 0.25 - 0.25 * q, q * lw + 0.25 - 0.25 * q, 3.4, 8.8, 0.24, coul)
            H.quad(-0.14, 0.14, 3.4, 8.8, 0.22, S["menuis"])
            H.quad(-fw / 2, fw / 2, 6.6, 6.85, 0.22, S["menuis"])
            H.quad(-lw * 0.7, lw * 0.7, 1.9 if i > i0 else 1.8, 2.5, 0.14, S["accent"])
    if pignon:  # traverse l'égout et devient un pignon
        e, hh = a + 0.7, 6.2
        G.shape([(-a, z1), (a, z1), (0, z1 + hh - 0.8)], pr, mul(face, 0.9), pr=3)
        b.poly("Murs", [P(-a, z1, 0), P(a, z1, 0), P(a, z1, pr), P(-a, z1, pr)], mul(coul, 0.6))
        fenetre(G.at(0, 0, pr), 0, z1 + 0.2, 1.8, 2.6, S, simple=True)
        bk = -9.0
        slope(b, [P(-e, z1 - 0.8, bk), P(-e, z1 - 0.8, pr + 0.7), P(0, z1 + hh, pr + 0.7), P(0, z1 + hh, bk)], S["toit"], 3, 1, pr=1)
        slope(b, [P(e, z1 - 0.8, pr + 0.7), P(e, z1 - 0.8, bk), P(0, z1 + hh, bk), P(0, z1 + hh, pr + 0.7)], S["toit"], 3, 1, pr=1)
        for q in (-1, 1):
            G.bar(*((0, z1 + hh - 0.3, -e, z1 - 1.1) if q < 0 else (e, z1 - 1.1, 0, z1 + hh - 0.3)), 0.8, pr - 0.6, pr + 0.8, S["bois"], under="force", dos=True)
            b.poly("Murs", [P(q * a, z1 - 5, 0), P(q * a, z1 - 5, bk), P(q * a, z1, bk), P(q * a, z1, 0)][::-q], mul(S["mur"], 0.85))
    else:
        t = z1 + 3.4
        for q in ([(-a - 0.5, -0.2), (-c - 0.3, pr + 0.6), 0], [(-c - 0.3, pr + 0.6), (c + 0.3, pr + 0.6), 1], [(c + 0.3, pr + 0.6), (a + 0.5, -0.2), 2]):
            (x0, n0), (x1, n1), _ = q
            slope(b, [P(x0, z1, n0), P(x1, z1, n1), P(x1 * 0.3, t, 0), P(x0 * 0.3, t, 0)], S["toit"], 2, 1, 0.25, pr=4)


# ------------------------------------------------------------------------------------------------ toitures
def lucarne(F, u, v, S, recul, h=4.6, wd=4.0, st="pignon"):
    """Lucarne : F façade, u position, v base, recul = distance horizontale au nu du mur ; se perd dans la pente."""
    b = F.b
    G = F.at(u, v, -recul)
    c = S["mur"] if S["st"] != "noble" else S["garni"]
    bk = -7.0
    P, a = G.p, wd / 2
    G.quad(-a, a, 0, h, 0, (mul(c, 0.98), mul(c, 0.84)), pr=3, dbl=b.lo)
    fenetre(G, 0, 0.8, wd * 0.5, h - 1.5, S, simple=True, prio=5)
    b.poly("Murs", [P(-a, 0, bk), P(-a, 0), P(-a, h), P(-a, h, bk)], mul(c, 0.8))
    b.poly("Murs", [P(a, 0), P(a, 0, bk), P(a, h, bk), P(a, h)], mul(c, 0.8))
    e, r = a + 0.6, wd * 0.62
    b.poly("Murs", [P(a, 0, bk), P(-a, 0, bk), P(-a, h, bk), P(0, h + r, bk), P(a, h, bk)], mul(c, 0.8))
    if b.lo:
        G.shape([(-e, h), (e, h), (0, h + r)], 0.1, mul(S["toit"], 0.8), pr=3, dbl=True)
        return
    G.shape([(-a, h), (a, h), (0, h + r)], 0, mul(c, 0.9))
    slope(b, [P(-e, h - 0.4, bk), P(-e, h - 0.4, 0.8), P(0, h + r, 0.8), P(0, h + r, bk)], S["toit"], 2, 1, 0.22)
    slope(b, [P(e, h - 0.4, 0.8), P(e, h - 0.4, bk), P(0, h + r, bk), P(0, h + r, 0.8)], S["toit"], 2, 1, 0.22)
    for q in ((-e, h - 0.55, 0, h + r - 0.2), (0, h + r - 0.2, e, h - 0.55)):
        G.bar(q[2], q[3], q[0], q[1], 0.5, 0.2, 0.9, S["garni"] if S["st"] != "colombage" else S["bois"])


def cheminee(b, x, y, z0, z1, S, r=1.3, pots=2, haute=False):
    c = S["pierre"] if S["st"] in ("colombage", "marchand") else (mul(S["mur"], 0.92) if S["st"] == "forge" else S["garni2"])
    F = Fr(b, (x, y - r, 0), (1, 0, 0), (0, -1, 0))
    F.box(-r, r, z0, z1, -2 * r, 0, c, "d", pr=3)
    if b.lo:
        return
    F.box(-r - 0.35, r + 0.35, z1, z1 + 0.8, -2 * r - 0.35, 0.35, mul(c, 0.86), "")
    if haute:
        F.box(-r - 0.25, r + 0.25, z1 - 3.4, z1 - 2.8, -2 * r - 0.25, 0.25, S["garni"], "")
    for k in range(pots if b.q < 2 else 1):
        px = 0 if pots == 1 else (-0.62 + 1.24 * k) * (r / 1.3)
        F.box(px - 0.42, px + 0.42, z1 + 0.8, z1 + 2.1, -r - 0.42, -r + 0.42, (184, 96, 66), "d")


def epi(b, x, y, z, h=3.4, col=OR):
    """Épi de faîtage doré."""
    if b.lo:
        return
    lathe(b, "Toit", x, y, [(0.16, z - 0.6), (0.16, z + h * 0.35), (0.62, z + h * 0.52), (0.0, z + h)], col, 4, 0)


def toit_rue(b, x0, x1, z, S, sp, D, h, libre=(False, False), croupe=False, avant=0.0, over=1.6, baies=1, motif=True):
    """Toit à pignon sur rue. libre = débord d'égout à gauche, à droite. Rend z(x, y)."""
    m, a = (x0 + x1) / 2, (x1 - x0) / 2
    if b.lo:
        over = 0.2
    yf, yb = -D / 2 - avant - over, D / 2 + 0.4
    el, er = (1.3 if libre[0] else 0), (1.3 if libre[1] else 0)
    p = h / a
    zt = z + h
    F = Fr(b, (m, -D / 2 - avant, z), (1, 0, 0), (0, -1, 0))
    L, R = (x0 - el, z - el * p), (x1 + er, z - er * p)
    zc = h * 0.6 if croupe else h
    xc = a * (1 - zc / h)
    ys = yf + (h - zc) * 0.75
    if croupe:
        for s, (xe, ze) in ((-1, L), (1, R)):
            q = [(xe, yb, ze), (xe, yf, ze), (m + s * xc, yf, z + zc), (m + s * xc, yb, z + zc)]
            q2 = [(m + s * xc, yb, z + zc), (m + s * xc, yf, z + zc), (m, ys, zt), (m, yb, zt)]
            for w_, r_ in ((q, 3), (q2, 2)):
                slope(b, w_ if s < 0 else [w_[1], w_[0], w_[3], w_[2]], S["toit"], r_, 2)
        slope(b, [(m - xc - 0.3, yf - 0.3, z + zc - 0.3), (m + xc + 0.3, yf - 0.3, z + zc - 0.3), (m, ys, zt), (m, ys, zt)], S["toit"], 2, 1)
    else:
        slope(b, [(L[0], yb, L[1]), (L[0], yf, L[1]), (m, yf, zt), (m, yb, zt)], S["toit"], 5, 2)
        slope(b, [(R[0], yf, R[1]), (R[0], yb, R[1]), (m, yb, zt), (m, yf, zt)], S["toit"], 5, 2)
    if not b.lo:
        T = Fr(b, (m, yf, 0), (1, 0, 0), (0, -1, 0))
        ry = ys if croupe else yf - 0.2
        T.at(0, 0, yf - ry).box(-0.45, 0.45, zt - 0.1, zt + 0.55, -(yb - ry), 0, mul(S["toit"], 0.8), "d", "Toit")
    c = S["mur2"]
    top = [(-a, 0), (a, 0), (xc, zc), (-xc, zc)]
    F.shape(top, 0, [mul(c, 1.0), mul(c, 1.0), mul(c, 0.84), mul(c, 0.84)], pr=1)
    G = Fr(b, (m, D / 2, z), (-1, 0, 0), (0, 1, 0))
    G.shape([(-a, 0), (a, 0), (0, h)], 0, mul(c, 0.86), pr=1)
    rive = S["bois"] if S["st"] != "noble" else S["garni"]
    if b.lo:
        for i in range(baies):
            fenetre(F, (i - (baies - 1) / 2) * 5.2, 2.2, 2.6, 4.2, S, prio=5)
        return lambda x, y: z + h - abs(x - m) * p
    for s, (xe, ze) in ((-1, L), (1, R)):  # rives et sous-face du débord
        g = [(xe - m, ze - z - 0.35), (s * xc, zc - 0.35)]
        F.bar(*(g[1] + g[0] if s < 0 else g[0] + g[1]), 0.95, over - 0.5, over + 0.3, rive, under="force", dos=True)
        P = F.p
        b.poly("Murs", [P(*g[0], 0), P(*g[1], 0), P(*g[1], over), P(*g[0], over)][::s], mul(S["bois"], 0.7))
    if S["st"] == "colombage":
        F.box(-a, a, 0, 0.9, 0, 0.5, S["bois"], "blr")
        v = h * 0.62 if not croupe else zc - 0.5
        xv = a * (1 - v / h)
        F.quad(-xv, xv, v - 0.35, v + 0.35, 0.34, S["bois"])
        F.box(-0.4, 0.4, v, zc, 0, 0.4, S["bois"], "btd")
        for s in (-1, 1):
            xx = 2.6 if baies == 1 else 5.2
            if a > xx + 1.5:
                F.box(s * xx - 0.4, s * xx + 0.4, 0.9, min(v, h * (1 - xx / a) - 0.4), 0, 0.4, S["bois"], "btd")
                F.bar(*((s * (a - 1.6), 0.9, s * xx, h * (1 - xx / a) * 0.72) if s > 0 else (s * xx, h * (1 - xx / a) * 0.72, s * (a - 1.6), 0.9)), 0.5, 0, 0.32, S["bois"])
    for i in range(baies):
        fenetre(F, (i - (baies - 1) / 2) * 5.2, 2.2, 2.7, min(4.6, h * 0.42), S, "plat" if S["st"] == "colombage" else "arc", S["accent"] if baies == 1 and a > 9 and S["st"] == "colombage" else None)
    if h > 11 and not croupe and S["st"] != "colombage":
        fenetre(F, 0, h * 0.62, 1.4, 2.0, S, simple=True)
    if croupe or S["st"] in ("noble", "marchand"):
        epi(b, m, ys if croupe else yf + 0.4, zt + 0.3, 3.2, OR if S["st"] != "colombage" else (110, 90, 70))
    return lambda x, y: z + h - abs(x - m) * p


def toit_mur(b, w, z, S, sp, D, h, libre, avant=0.0, brisis=False, lucs=2):
    """Toit à égout sur rue ; brisis = pente raide puis douce. Murs latéraux au nu exact des mitoyens."""
    a, over, cote = w / 2, 0.3 if b.lo else 1.5, 0.0 if b.lo else 1.0
    xl, xr = -a - (cote if libre[0] else 0), a + (cote if libre[1] else 0)
    yf, yb = -D / 2 - avant, D / 2
    ym = (yf + yb) / 2
    half = (yb - yf) / 2
    if brisis:
        hb, rb = h * 0.62, half * 0.36
    else:
        hb, rb = h * 0.5, half * 0.5
    zt, p = z + h, hb / rb
    prof = [(half + over, -over * p * 0.55), (half - rb, hb), (0, h)] if brisis else [(half + over, -over * h / half), (0, h)]
    for s in (-1, 1):
        for i, ((r0, z0), (r1, z1)) in enumerate(zip(prof, prof[1:])):
            q = [(xl, ym + s * r0, z + z0), (xr, ym + s * r0, z + z0), (xr, ym + s * r1, z + z1), (xl, ym + s * r1, z + z1)]
            slope(b, q if s < 0 else [q[1], q[0], q[3], q[2]], S["toit"], (3 if brisis else 5) if s < 0 else 3, 3 if s < 0 else 2)
    pr2 = [(half, 0), (half - rb, hb), (0, h)]
    for s, lib in ((-1, libre[0]), (1, libre[1])):  # pignons latéraux
        G = Fr(b, (s * a, ym, z), (0, s, 0), (s, 0, 0))
        G.shape([(-half, 0), (half, 0), (half - rb, hb), (0, h), (-half + rb, hb)], 0, [mul(S["mur2"], 0.98)] * 2 + [mul(S["mur2"], 0.86)] * 3, pr=1)
        if lib and not b.lo:
            fenetre(G, -4.2, 2.4, 2.8, 4.6, S, "arc", simple=True)
            fenetre(G, 4.2, 2.4, 2.8, 4.6, S, "arc", simple=True)
            rv = S["bois"] if S["st"] == "colombage" else S["garni"]
            E = [(half + over, prof[0][1] - 0.4)] + [(r, v - 0.4) for r, v in prof[1:]]
            for (r0, v0), (r1, v1) in zip(E, E[1:]):
                G.bar(r0, v0, r1, v1, 0.9, 0.3, 1.2, rv, under="force", dos=True)
                G.bar(-r1, v1, -r0, v0, 0.9, 0.3, 1.2, rv, under="force", dos=True)
    if not b.lo:
        F = Fr(b, (0, yf, z), (1, 0, 0), (0, -1, 0))
        F.box(-a, a, -1.2, -0.1, 0, 1.1, S["garni"] if S["st"] != "colombage" else S["bois"], "blrt")
        if b.q < 2 and S["st"] != "colombage":  # corbeaux de corniche
            n = max(4, int(w / 3.2))
            for k in range(n):
                x = -a + w * (k + 0.5) / n
                F.box(x - 0.35, x + 0.35, -2.1, -1.2, 0, 0.8, S["garni"], "bt")
        T = Fr(b, (0, ym - 0.45, 0), (1, 0, 0), (0, -1, 0))
        T.box(xl, xr, zt - 0.1, zt + 0.55, -0.9, 0, mul(S["toit"], 0.8), "d", "Toit")
    F = Fr(b, (0, yf, z), (1, 0, 0), (0, -1, 0))
    pente = p if brisis else h / half
    for k in range(lucs):
        u = -a + w * (k + 0.5) / lucs
        if sp.get("oriel") and sp.get("pignon") and abs(u - sp["u_oriel"]) < 5.5:
            continue
        if sp.get("fronton") and abs(u - sp.get("fronton_u", 0) * w / 2) < sp["fronton"] / 2 + 2.8:
            continue
        if sp.get("tour") and abs(u - sp["tour"] * (w / 2 - 5.3)) < 6:
            continue
        v = 1.6
        lucarne(F, u, v, S, max(0.2, v / pente - 0.1), wd=4.4 if S["st"] == "noble" else 4.0)

    def zz(x, y):
        r = abs(y - ym)
        return z + (h - (h - hb) * r / (half - rb) if r < half - rb else hb * (half - r) / rb)
    return zz


def toit_pavillon(b, w, z, S, sp, D, h, libre, avant=0.0, lucs=2):
    """Haut comble du quartier noble : quatre pans raides, crête et épis dorés."""
    a, over = w / 2, 1.3
    xl, xr = -a - (over if libre[0] else 0), a + (over if libre[1] else 0)
    yf, yb = -D / 2 - avant, D / 2
    ym = (yf + yb) / 2
    tw, td = max(1.5, a - h * 0.38), 1.2
    zb, zt = z - 0.7, z + h
    lo = [(xl, yf - over, zb), (xr, yf - over, zb), (xr, yb + over, zb), (xl, yb + over, zb)]
    hi = [(-tw, ym - td, zt), (tw, ym - td, zt), (tw, ym + td, zt), (-tw, ym + td, zt)]
    for i in range(4):
        j = (i + 1) % 4
        slope(b, [lo[i], lo[j], hi[j], hi[i]], S["toit"], 5 if i == 0 else 4, 3 if i == 0 else 2, arete=True)
    b.poly("Toit", hi, mul(S["toit"], 0.8), 2)
    for s, lib in zip((-1, 1), libre):
        if not lib:
            Fr(b, (s * (a - 0.06), ym, z), (0, -s, 0), (-s, 0, 0)).quad(yf - ym, ym - yf, -1.4, 0, 0, mul(S["mur2"], 0.9), pr=3)
    F = Fr(b, (0, yf, z), (1, 0, 0), (0, -1, 0))
    if not b.lo:
        F.box(-a, a, -1.4, -0.3, 0, 1.0, S["garni"], "blrt")
        T = F.at(0, h, yf - ym)
        T.quad(-tw, tw, 0, 0.35, 0, OR, "Toit", dbl=True)
        n = max(3, int(tw * 2 / 1.6))
        for k in range(n):
            x = -tw + tw * 2 * (k + 0.5) / n
            T.shape([(x - 0.45, 0.3), (x + 0.45, 0.3), (x, 1.5)], 0, OR, "Toit", dbl=True)
        for s in (-1, 1):
            epi(b, s * tw, ym, zt + 0.4, 4.0)
    pente = h / ((D + avant) / 2 - td)
    for k in range(lucs):
        u = (-a + w * (k + 0.5) / lucs) * 0.82
        if sp.get("pignon") and abs(u - sp.get("u_oriel", 99)) < 5.5:
            continue
        lucarne(F, u, 1.0, S, 1.0 / pente + 0.1, 5.4, 4.2)

    def zz(x, y):
        return z + min(h, max(0, (D / 2 - abs(y - ym)) * pente), max(0, (a - abs(x)) / max(0.1, a - tw) * h))
    return zz


ECRANS = {  # demi-largeur et hauteur relatives ; le toit caché derrière monte à la fraction donnée
    "volutes": (0.87, [(1.0, 0), (1.0, 0.1), (0.86, 0.2), (0.7, 0.26), (0.66, 0.44), (0.62, 0.55), (0.44, 0.66), (0.3, 0.72), (0.27, 0.86), (0.0, 1.0)]),
    "cloche_ecran": (0.6, [(1.0, 0), (1.0, 0.08), (0.8, 0.17), (0.6, 0.3), (0.46, 0.46), (0.4, 0.62), (0.4, 0.72), (0.24, 0.85), (0.0, 1.0)]),
    "lune": (0.8, [(1.0, 0), (1.0, 0.14), (0.8, 0.2), (0.78, 0.44), (0.7, 0.62), (0.52, 0.8), (0.28, 0.93), (0.0, 1.0)]),
    "pinacles": (0.92, [(1.0, 0), (1.0, 0.06), (0.67, 0.37), (0.34, 0.69), (0.0, 1.0)]),
}


def pignon_mur(b, w, z, S, h, D, avant, forme, marches=4):
    """Pignon écran : gradins (forge) ou volutes (marchand), devant un toit perpendiculaire à la rue."""
    F = Fr(b, (0, -D / 2 - avant, z), (1, 0, 0), (0, -1, 0))
    a, ep, c, cop = w / 2, 1.5, S["mur"], S["garni"]
    if forme == "gradins":
        n = marches
        pas = a / (n + 0.4)
        for k in range(n + 1):
            v = (h + 2.2) * (k + 1) / (n + 1)
            r = a - pas * k
            vb = (h + 2.2) * k / (n + 1)
            F.box(-r, r, vb, v, -ep, 0, mul(c, 1.0 - 0.02 * k), "dlr" if b.lo else "td", pr=1)
            if b.lo:
                continue
            for s in (-1, 1):  # dalle de chaque marche
                x0, x1 = sorted((s * r, s * max(0, r - pas)))
                F.box(x0 - (0.35 if s < 0 and k else 0), x1 + (0.35 if s > 0 and k else 0), v, v + 0.65, -ep - 0.3, 0.45, cop, "d" if s else "")
        fenetre(F, 0, 2.0, 3.4, 5.2, S, "arc", alterne=mul(c, 1.12))
        if a > 9:
            for s in (-1, 1):
                fenetre(F, s * 5.6, 1.8, 2.4, 3.8, S, "arc", simple=True)
        if h > 10:
            fenetre(F, 0, h * 0.62, 1.8, 2.4, S, "arc", simple=True)
    else:
        frac, prof = ECRANS[forme]
        H = h / frac
        if b.lo:
            prof = [prof[0], prof[1], prof[len(prof) // 2 - 1], prof[-3], prof[-1]]
        P = F.p
        for (r0, v0), (r1, v1) in zip(prof, prof[1:]):
            q = [(-r0 * a, v0 * H), (r0 * a, v0 * H), (r1 * a, v1 * H), (-r1 * a, v1 * H)]
            F.shape(q, 0, [mul(c, 1.02), mul(c, 1.02), mul(c, 0.98), mul(c, 0.98)], pr=1, dbl=b.lo)
            if b.lo:
                continue
            F.shape(q[::-1], -ep, mul(c, 0.85))
            for s in (-1, 1):
                x0, x1, w0, w1 = s * r0 * a, s * r1 * a, v0 * H, v1 * H
                b.poly("Murs", [P(x0, w0, 0.4), P(x0, w0, -ep), P(x1, w1, -ep), P(x1, w1, 0.4)][::s], mul(cop, 1.05))
                b.poly("Murs", [P(x0, w0, 0.4), P(x1, w1, 0.4), P(x1 - s * min(0.7, abs(x1)), w1 - 0.75, 0.4), P(x0 - s * 0.7, w0 - 0.5, 0.4)][::s], cop)
        fenetre(F, 0, 2.0, 3.4, 5.4, S, "cintre")
        if a > 9:
            for s in (-1, 1):
                fenetre(F, s * 5.4, 1.8, 2.2, 3.6, S, "cintre", simple=True)
        if forme == "pinacles" and not b.lo:
            for r, v in prof[1:-1]:
                for s in (-1, 1):
                    lathe(b, "Murs", s * (r * a - 0.55), -D / 2 - avant + 0.55, [(0.75, z + v * H - 0.6), (0.75, z + v * H + 1.6), (0.0, z + v * H + 4.4)], cop, 4, math.pi / 4)
        if not b.lo and (forme != "pinacles" or a > 9):  # oculus
            o = [(math.cos(t * math.pi / 3) * 1.1, H * 0.6 + math.sin(t * math.pi / 3) * 1.1) for t in range(6)]
            F.shape([(x * 1.45, H * 0.6 + (y - H * 0.6) * 1.45) for x, y in o], 0.15, cop)
            F.shape(o, 0.28, verre(b), "Vitres")
        epi(b, 0, -D / 2 - avant + 0.7, z + H, 3.4)


def terrasse(b, w, z, S, sp, D, libre):
    """Toit-terrasse des riches marchands : créneaux arrondis, belvédère et verdure."""
    F = Fr(b, (0, -D / 2, z), (1, 0, 0), (0, -1, 0))
    b.poly("Toit", [(-w / 2, -D / 2, z + 0.3), (w / 2, -D / 2, z + 0.3), (w / 2, D / 2, z + 0.3), (-w / 2, D / 2, z + 0.3)], mul(S["pierre"], 0.95), 0)
    K = Fr(b, (0, D / 2, z), (-1, 0, 0), (0, 1, 0))
    for G in (F, K):
        G.box(-w / 2, w / 2, -1.0, 2.6, -1.1, 0.7, S["mur"], "", pr=1 if G is F else 3)
    if not b.lo:
        n = max(4, int(w / 4))
        for k in range(n):
            x = -w / 2 + w * (k + 0.5) / n
            F.box(x - w / n * 0.3, x + w / n * 0.3, 2.6, 4.2, -1.1, 0.7, S["garni"], "d")
            F.shape([(x - w / n * 0.4, -1.0), (x, -2.2), (x + w / n * 0.4, -1.0)], 0.5, S["garni"])
    for s, lib in ((-1, libre[0]), (1, libre[1])):
        G = Fr(b, (s * w / 2, 0, z), (0, s, 0), (s, 0, 0))
        G.box(-D / 2, D / 2, 0 if not lib else -1.0, 2.6, -1.0, 0.6 if lib else 0, S["mur"], "lrd", pr=2)
    s = sp["miroir"]  # belvédère
    bx, r, hh = -s * (w / 2 - 6.0), 4.2, 9.0
    G = Fr(b, (bx, -3.0, z), (1, 0, 0), (0, -1, 0))
    G.box(-r, r, 0.3, hh, -2 * r, 0, S["mur2"], "td", pr=1)
    for V in (G, Fr(b, (bx + s * r, -3.0 + r, z), (0, s, 0), (s, 0, 0))):
        fenetre(V, 0, 2.4, 3.4, 5.0, S, "cintre")
    e = r + 1.0
    c = [(bx - e, -3.0 - 1.0, z + hh), (bx + e, -3.0 - 1.0, z + hh), (bx + e, -3.0 + 2 * r + 1.0, z + hh), (bx - e, -3.0 + 2 * r + 1.0, z + hh)]
    ap = (bx, -3.0 + r, z + hh + 7.5)
    for i in range(4):
        slope(b, [c[i], c[(i + 1) % 4], ap, ap], S["toit"], 3, 1, pr=1)
    epi(b, bx, -3.0 + r, z + hh + 7.4, 3.6)
    if not b.lo:  # jardin et pergola
        for k in range(4):
            touffe(F, s * (2.0 + k * (w / 2 - 4.0) / 3), 2.6, -1.8, 1.5, b.rng.uniform(2.2, 3.6), (84, 142, 74) if k % 2 else (112, 164, 80))
        px = s * (w / 4)
        for q in (-1, 1):
            F.box(px + q * 3.4 - 0.3, px + q * 3.4 + 0.3, 0.3, 7.6, -4.2, -3.6, S["bois"], "td")
        F.box(px - 4.4, px + 4.4, 7.6, 8.1, -4.4, -3.4, S["bois"], "")
        auvent(F.at(px, 0, -9.4), -4.2, 4.2, 9.6, S, 5.6, 1.6)
    return lambda x, y: z


def tourelle(b, cx, cy, z0, z1, S, sp, r=4.6, coiffe=13.0, dedans=(0, 0), toit=None):
    """toit : niveau à partir duquel la face tournée vers le bâtiment redevient visible. Tourelle d'angle octogonale en encorbellement, toit en poivrière."""
    ai = math.atan2(dedans[1], dedans[0])

    def keep(t):
        return math.cos(t - ai) < 0.72
    st = S["st"]
    c = S["mur2"]
    coul = S["bois"] if st == "colombage" else S["garni"]
    if toit is not None and z1 > toit - 1:
        lathe(b, "Murs", cx, cy, [(r, toit - 1), (r, z1)], c, 6 if b.lo else 8, 0 if b.lo else math.pi / 8, pr=4, keep=lambda t: not keep(t))
    if b.lo:
        lathe(b, "Murs", cx, cy, [(r, z0), (r, z1)], c, 6, 0, pr=1, keep=keep)
        lathe(b, "Toit", cx, cy, [(r + 1, z1), (0, z1 + coiffe)], S["toit"], 6, 0, pr=1)
        return
    lathe(b, "Murs", cx, cy, [(r * 0.25, z0 - 5.0), (r * 0.7, z0 - 2.2), (r + 0.5, z0)], S["pierre"], 8, keep=keep)
    lathe(b, "Murs", cx, cy, [(r + 0.5, z0), (r + 0.5, z0 + 0.9), (r, z0 + 0.9)], coul, 8, keep=keep)
    lathe(b, "Murs", cx, cy, [(r, z0 + 0.9), (r, z1)], c, 8, keep=keep)
    if b.q < 4:
        lathe(b, "Murs", cx, cy, [(r, z1 - 1.0), (r + 0.9, z1 - 0.2)], coul, 8, keep=keep)
    ap = r * math.cos(math.pi / 8)
    n = max(1, round((z1 - z0) / sp.get("he", ETAGE)))
    for i in range(n):
        v = z0 + (z1 - z0) * i / n
        for k in range(8):
            t = k * math.pi / 4
            if math.cos(t - ai) > 0.3:
                continue
            nn = (math.cos(t), math.sin(t), 0)
            G = Fr(b, (cx + nn[0] * ap, cy + nn[1] * ap, v), cross((0, 0, 1), nn), nn)
            if math.cos(t - ai) < -0.6 or b.q < 2:
                fenetre(G, 0, 3.0, 1.9, 5.2, S, "arc" if st != "colombage" else "plat", simple=True)
        if i and b.q < 5:
            lathe(b, "Murs", cx, cy, [(r, v - 0.4), (r + 0.4, v), (r, v + 0.4)], coul, 8, keep=keep)
    R = r + 1.3
    lathe(b, "Toit", cx, cy, [(R, z1 - 0.5), (R + 0.1, z1), (r * 0.74, z1 + coiffe * 0.3), (r * 0.7, z1 + coiffe * 0.33), (0.0, z1 + coiffe)],
          [mul(S["toit"], 0.6), S["toit"], mul(S["toit"], 0.7), mul(S["toit"], 1.05)], 8, jit=0.09)
    epi(b, cx, cy, z1 + coiffe - 0.3, 4.0, OR)


def treuil(F, v, S):
    """Poutre de levage des ateliers : corde et ballot."""
    if F.b.lo:
        return
    F.box(-0.35, 0.35, v, v + 0.8, 0, 5.0, S["bois"], "b")
    F.bar(0, v - 2.4, 0.01, v, 0.4, 0, 0.4, S["bois"])
    F.at(0, 0, 4.2).quad(-0.1, 0.1, v - 9.5, v, 0, (214, 190, 140), dbl=True)
    F.box(-1.1, 1.1, v - 11.3, v - 9.4, 3.3, 5.1, (206, 170, 112), "")
    F.box(-1.18, 1.18, v - 10.6, v - 10.2, 3.2, 5.2, (150, 74, 56), "td")


def lierre(F, u, v0, v1, larg, rng):
    b = F.b
    if b.lo or b.q >= 2:
        return
    n = 6
    for k in range(n):
        t = k / (n - 1)
        x, v = u + rng.uniform(-0.5, 0.5) * larg, v0 + (v1 - v0) * t
        r = larg * (0.75 - 0.4 * t) + 0.5
        c = rng.choice([(86, 134, 66), (108, 152, 74), (72, 118, 62)])
        pts = [(x + math.cos(a + 0.3) * r * rng.uniform(0.8, 1.15), v + math.sin(a + 0.3) * r * 1.5) for a in [i * math.tau / 6 for i in range(6)]]
        ctr = F.p(x, v, 1.0)
        for i in range(6):
            b.poly("Murs", [F.p(*pts[i], 0.05), F.p(*pts[(i + 1) % 6], 0.05), ctr], mul(c, rng.uniform(0.85, 1.12)))


def linge(F, u0, u1, v, rng):
    """Corde à linge entre deux fenêtres, côté rue de la vieille ville."""
    b = F.b
    if b.lo or b.q >= 2:
        return
    F.box(u0, u1, v, v + 0.12, 1.7, 1.82, (210, 190, 150), "bd")
    for s in (u0, u1):
        F.box(s - 0.12, s + 0.12, v - 0.1, v + 0.2, 0, 1.9, S_BOIS, "b")
    n = int((u1 - u0) / 1.9)
    for k in range(n):
        x = u0 + 0.4 + (u1 - u0 - 0.8) * k / n
        c = rng.choice([(250, 246, 234), (210, 92, 84), (106, 152, 186), (240, 200, 110)])
        F.quad(x, x + 1.25, v - rng.uniform(1.6, 2.6), v, 1.76, (mul(c, 0.92), c), dbl=True)


S_BOIS = (96, 66, 46)


PROFILS = {  # combles à quatre pans : (retrait en studs, hauteur en fraction)
    "carene": [(-1.3, -0.05), (0.2, 0.3), (1.6, 0.58), (4.2, 0.82), (8.0, 0.94), (14.0, 1.0)],
    "cloche": [(-1.8, -0.05), (2.2, 0.13), (5.0, 0.38), (7.4, 0.68), (9.0, 1.0)],
    "bulbe": [(-1.2, -0.04), (1.2, 0.08), (0.6, 0.24), (1.6, 0.42), (4.4, 0.58), (8.4, 0.68), (9.6, 0.8), (14.0, 1.0)],
    "croupes": [(-1.4, -0.09), (14.0, 1.0)],
}


def comble(b, x0, x1, y0, y1, z, ht, prof, S, bords=(1, 1), rangs=2, segs=3, pr=1, col=None):
    """Comble à quatre pans selon un profil : carène, cloche, bulbe... bords = débord permis à gauche et à droite."""
    col = col or S["toit"]
    pts = PROFILS[prof] if isinstance(prof, str) else prof
    if b.lo and len(pts) > 3:
        pts = [pts[0], pts[len(pts) // 2], pts[-1]]
    lim = min(x1 - x0, y1 - y0) / 2
    R = []
    for d, h in pts:
        d = min(d, lim - 0.02)
        R.append((x0 + (d if d > 0 or bords[0] else 0), x1 - (d if d > 0 or bords[1] else 0), y0 + d, y1 - d, z + h * ht))
    n = 1 if len(pts) > 3 else rangs
    if len(pts) == 2:
        n = 5
    for bande, ((a0, a1, c0, c1, h0), (e0, e1, f0, f1, h1)) in enumerate(zip(R, R[1:])):
        lo = [(a0, c0, h0), (a1, c0, h0), (a1, c1, h0), (a0, c1, h0)]
        hi = [(e0, f0, h1), (e1, f0, h1), (e1, f1, h1), (e0, f1, h1)]
        for i in range(4):
            j = (i + 1) % 4
            slope(b, [lo[i], lo[j], hi[j], hi[i]], col, n, segs if i == 0 else max(1, segs - 1), 0.32, pr=pr, arete=True, egout=bande == 0)
    for s, lib in zip((-1, 1), bords):  # côté mitoyen : le mur dépasse un peu l'égout, on voit sa face intérieure
        if not lib:
            Fr(b, (x0 + 0.06 if s < 0 else x1 - 0.06, (y0 + y1) / 2, z), (0, -s, 0), (-s, 0, 0)).quad(-(y1 - y0) / 2, (y1 - y0) / 2, pts[0][1] * ht - 0.6, 0, 0, mul(S["mur2"], 0.9), pr=3)
    e = R[-1]
    if e[1] - e[0] > 0.3 and e[3] - e[2] > 0.3:
        b.poly("Toit", [(e[0], e[2], e[4]), (e[1], e[2], e[4]), (e[1], e[3], e[4]), (e[0], e[3], e[4])], mul(col, 0.85), pr + 1)

    def zz(x, y):
        d = min(x - x0 if bords[0] or len(pts) != 9 else 99, x1 - x, y - y0, y1 - y)
        for (d0, h0), (d1, h1) in zip(pts, pts[1:]):
            if d <= d1 or (d1, h1) == pts[-1]:
                return z + ht * (h0 + (h1 - h0) * max(0, min(1, (d - d0) / ((d1 - d0) or 1))))
        return z + ht
    return zz


def grande_lucarne(F, u, S, sp, wd=9.0, h=6.0, prof=12.0):
    """Grand pignon au nu de la façade, au milieu d'un toit parallèle à la rue."""
    b, a = F.b, wd / 2
    G, P = F.at(u), F.at(u).p
    c = S["mur2"]
    hh = a * 1.35
    G.quad(-a, a, -0.3, h, 0.02, (mul(c, 1.0), mul(c, 0.94)), pr=2, dbl=b.lo)
    G.shape([(-a, h), (a, h), (0, h + hh)], 0.02, [mul(c, 0.96), mul(c, 0.96), mul(c, 0.84)], pr=2)
    for q in (-1, 1):
        b.poly("Murs", [P(q * a, -0.3, 0), P(q * a, -0.3, -prof), P(q * a, h, -prof), P(q * a, h, 0)][::q], mul(c, 0.84))
    b.poly("Murs", [P(a, 0, -prof), P(-a, 0, -prof), P(-a, h, -prof), P(0, h + hh, -prof), P(a, h, -prof)], mul(c, 0.8))
    bois = S["st"] == "colombage"
    rive = S["bois"] if bois else S["garni"]
    if wd > 7.5:
        for q in (-1, 1):
            fenetre(G, q * wd * 0.23, 1.2, wd * 0.24, h - 1.8, S, "plat" if bois else "arc", simple=b.q > 1, prio=5)
        fenetre(G, 0, h + 0.6, 1.8, hh * 0.38, S, simple=True)
    else:
        fenetre(G, 0, 1.2, wd * 0.44, h - 1.4, S, "plat" if bois else "arc", prio=5)
    if bois and not b.lo:
        for x in (-a + 0.4, 0, a - 0.4):
            G.box(x - 0.4, x + 0.4, 0, h, 0, 0.4, S["bois"], "btd")
        G.box(-a, a, h - 0.4, h + 0.4, 0, 0.45, S["bois"], "blr")
    j, av = (0.05, 0.1) if b.lo else (0.9, 1.2)
    e = a + j
    zb = h - j * hh / a
    slope(b, [P(-e, zb, -prof), P(-e, zb, av), P(0, h + hh, av), P(0, h + hh, -prof)], S["toit"], 4, 1, pr=2)
    slope(b, [P(e, zb, av), P(e, zb, -prof), P(0, h + hh, -prof), P(0, h + hh, av)], S["toit"], 4, 1, pr=2)
    if not b.lo:
        for q in ((-e, zb - 0.35, 0, h + hh - 0.35), (0, h + hh - 0.35, e, zb - 0.35)):
            G.bar(q[2], q[3], q[0], q[1], 0.8, 0.6, 1.4, rive, under="force", dos=True)
        if S["st"] in ("noble", "marchand"):
            o = P(0, h + hh, 1.0)
            epi(b, o[0], o[1], o[2], 3.0)


def toit_asym(b, w, z, S, sp, D, h, libre, avant, dec):
    """Pignon sur rue à faîte décalé : un pan court et raide, un pan long qui descend."""
    a, xm, over = w / 2, dec * w / 2, 0.2 if b.lo else 1.6
    yf, yb, zt = -D / 2 - avant - over, D / 2 + 0.4, z + h
    F = Fr(b, (0, -D / 2 - avant, z), (1, 0, 0), (0, -1, 0))
    c = S["mur2"]
    F.shape([(-a, 0), (a, 0), (xm, h)], 0, [c, c, mul(c, 0.84)], pr=1)
    Fr(b, (0, D / 2, z), (-1, 0, 0), (0, 1, 0)).shape([(-a, 0), (a, 0), (-xm, h)], 0, mul(c, 0.86), pr=1)
    pts = []
    for s in (-1, 1):
        run = abs(s * a - xm)
        e = 1.3 if libre[0 if s < 0 else 1] else 0
        xe, ze = s * (a + e), z - e * h / run
        pts.append((xe, ze))
        q = [(xe, yb, ze), (xe, yf, ze), (xm, yf, zt), (xm, yb, zt)]
        slope(b, q if s < 0 else [q[1], q[0], q[3], q[2]], S["toit"], 5, 2)
    if not b.lo:
        Fr(b, (xm, yf, 0), (1, 0, 0), (0, -1, 0)).box(-0.45, 0.45, zt - 0.1, zt + 0.55, -(yb - yf), 0, mul(S["toit"], 0.8), "d", "Toit")
        (xl, zl), (xr, zr) = pts
        F.bar(xm, h - 0.35, xl, zl - z - 0.35, 0.95, over - 0.5, over + 0.3, S["bois"], under="force", dos=True)
        F.bar(xr, zr - z - 0.35, xm, h - 0.35, 0.95, over - 0.5, over + 0.3, S["bois"], under="force", dos=True)
        P = F.p
        for s, (xe, ze) in zip((-1, 1), pts):
            b.poly("Murs", [P(xe, ze - z - 0.35, 0), P(xm, h - 0.35, 0), P(xm, h - 0.35, over), P(xe, ze - z - 0.35, over)][::s], mul(S["bois"], 0.7))
        F.box(-a, a, 0, 0.9, 0, 0.5, S["bois"], "blr")
        for x in (xm, xm * 0.2 - math.copysign(a * 0.42, xm)):
            hx = h * (1 - abs(x - xm) / abs(-math.copysign(a, xm) - xm))
            F.box(x - 0.4, x + 0.4, 0.9, hx - 0.6, 0, 0.4, S["bois"], "btd")
    x = xm * 0.45
    fenetre(F, x, 2.0, 3.2, min(4.4, h * 0.36), S, prio=5)
    if abs(xm) > 2:
        fenetre(F, -math.copysign(a * 0.52, xm), 1.6, 2.0, 2.6, S, simple=True)
    return lambda x, y: z + h * (1 - abs(x - xm) / abs(math.copysign(a, x - xm) - xm))


def lanterneau(b, x, y, z, w, S, h=3.4, p=5.0):
    """Lanterne de faîtage vitrée, courante aux forges : jour et fumée."""
    F = Fr(b, (x, y - p / 2, z), (1, 0, 0), (0, -1, 0))
    F.box(-w / 2, w / 2, -2.0, h, -p, 0, S["bois"], "td", pr=2)
    if not b.lo:
        n = max(3, int(w / 3))
        for k in range(n):
            a, e = -w / 2 + w * k / n + 0.35, -w / 2 + w * (k + 1) / n - 0.35
            F.quad(a, e, 0.6, h - 0.5, 0.12, (mul(LUEUR, 0.95), mul(LUEUR, 0.75)), "Vitres")
    a = w / 2 + 0.8
    for s in (-1, 1):
        q = [(x - a, y + s * (p / 2 + 0.9), z + h - 0.4), (x + a, y + s * (p / 2 + 0.9), z + h - 0.4), (x + a, y, z + h + 2.6), (x - a, y, z + h + 2.6)]
        slope(b, q if s < 0 else [q[1], q[0], q[3], q[2]], S["toit"], 2, 2, 0.25, pr=2)
        G = Fr(b, (x + s * w / 2, y, z + h), (0, s, 0), (s, 0, 0))
        G.shape([(-p / 2, 0), (p / 2, 0), (0, 2.6)], 0, mul(S["bois"], 0.9))


def clocheton(b, x, y, z, S, r=2.0, h=5.0, pointe=8.0, cotes=4, cloche=True):
    """Petit campanile ajouré posé sur un faîte."""
    rot = math.pi / cotes
    c = S["garni"] if S["st"] != "colombage" else S["bois"]
    if b.lo:
        lathe(b, "Murs", x, y, [(r, z - 1), (r, z + h)], c, 4, math.pi / 4, pr=2)
        lathe(b, "Toit", x, y, [(r + 0.9, z + h), (0, z + h + pointe)], S["toit"], 4, math.pi / 4, pr=2)
        return
    lathe(b, "Murs", x, y, [(r + 0.3, z - 3), (r + 0.3, z + 0.6), (r * 0.8, z + 0.6), (r * 0.8, z + h)], [c, c, (60, 50, 52)], cotes, rot)
    for k in range(cotes):
        t = rot + k * math.tau / cotes
        G = Fr(b, (x + math.cos(t) * r, y + math.sin(t) * r, z + 0.6), cross((0, 0, 1), (math.cos(t), math.sin(t), 0)), (math.cos(t), math.sin(t), 0))
        G.box(-0.3, 0.3, 0, h - 0.6, -0.5, 0.1, c, "btd")
    if cloche:
        lathe(b, "Toit", x, y, [(r * 0.86, z + h * 0.35), (r * 0.82, z + h * 0.55)], OR, cotes, rot)
    lathe(b, "Toit", x, y, [(r + 0.9, z + h - 0.3), (r + 1.0, z + h), (r * 0.55, z + h + pointe * 0.35), (0, z + h + pointe)], [mul(S["toit"], 0.6), S["toit"], mul(S["toit"], 1.05)], cotes, rot, jit=0.08)
    epi(b, x, y, z + h + pointe - 0.3, 3.0)


def tonneaux(F, u, S, n=2):
    b = F.b
    if b.lo or b.q >= 4:
        return
    for k in range(n):
        o = F.p(u + k * 2.1, 0, 1.4)
        lathe(b, "Murs", o[0], o[1], [(0.8, o[2]), (1.0, o[2] + 1.2), (0.8, o[2] + 2.4), (0.0, o[2] + 2.4)], [mul(S["bois"], 1.35), mul(S["bois"], 1.35), mul(S["bois"], 0.95)], 6)


def appentis(F, u0, u1, v, S, prof=3.0, chute=2.2, pr=None, poteaux=True):
    """Petit toit couvert de tuiles, adossé au mur."""
    b, P = F.b, F.p
    slope(b, [P(u0, v - chute, prof), P(u1, v - chute, prof), P(u1, v, 0), P(u0, v, 0)], S["toit"], 2, max(1, int((u1 - u0) / 7)), 0.25, pr=2 if pr is None else pr)
    if b.lo:
        return
    b.poly("Murs", [P(u0, v - 0.1, 0), P(u1, v - 0.1, 0), P(u1, v - chute - 0.05, prof), P(u0, v - chute - 0.05, prof)], mul(S["bois"], 0.7))
    F.box(u0, u1, v - chute - 0.5, v - chute, prof - 0.4, prof, S["bois"], "bt")
    n = max(2, round((u1 - u0) / 8) + 1)
    for k in range(n):
        x = u0 + 0.3 + (u1 - u0 - 0.6) * k / (n - 1)
        if poteaux:
            F.box(x - 0.25, x + 0.25, 0, v - chute - 0.5, prof - 0.5, prof - 0.05, S["bois"], "td")
        else:
            b.poly("Murs", [P(x, v - chute - 0.3, prof - 0.3), P(x, v - 0.2, 0), P(x, v - chute - 2.2, 0)], S["bois"], dbl=True)


def arriere(K, w, S, sp):
    """Rez-de-chaussée côté cour : porte de service, fenêtre, appentis, tonneaux."""
    b = K.b
    s = sp["miroir"]
    fenetre(K, s * w / 4, 3.4, 3.0, 4.6, S, simple=True)
    if w >= 24:
        fenetre(K, 0, 3.4, 2.6, 4.6, S, simple=True)
    G = K.at(-s * w / 4)
    if b.lo:
        return
    G.quad(-2.5, 2.5, 0, 8.1, 0.08, S["garni"])
    G.quad(-1.9, 1.9, 0, 7.5, 0.16, (mul(S["porte"], 0.75), mul(S["porte"], 0.95)))
    if b.q < 4 and sp["seed"] % 3 != 1:
        appentis(G, -3.4, 3.4, 10.4, S, 2.6, 1.6, poteaux=False)
    if sp["seed"] % 2:
        tonneaux(K, s * w / 4 - 1, S)


# ------------------------------------------------------------------------------------------------ assemblage
def palette(b, sp):
    st = STYLES[sp["style"]]
    r = b.rng
    m = st["murs"][sp["mur"] % len(st["murs"])]
    S = dict(st=sp["style"], mur=m, bois=st["bois"][sp["seed"] % len(st["bois"])], toit=mul(st["toits"][sp["seed"] % len(st["toits"])], r.uniform(0.95, 1.06)),
             pierre=st["pierre"], garni=st["garni"], accent=st["accents"][sp["acc"] % len(st["accents"])], accent2=st["accents"][(sp["acc"] + 2) % len(st["accents"])])
    S["garni2"] = {"noble": mix(m, (190, 176, 160), 0.45)}.get(sp["style"], mix(m, S["pierre"], 0.6))
    S["menuis"] = {"colombage": mul(S["bois"], 1.25), "forge": (240, 226, 196), "marchand": S["bois"], "noble": (250, 246, 236)}[sp["style"]]
    S["mur2"] = {"colombage": mix(m, st["murs"][(sp["mur"] + 3) % len(st["murs"])], 0.35), "forge": mul(m, 0.88)}.get(sp["style"], mul(m, 0.97))
    S["base"] = {"colombage": S["pierre"], "marchand": mix(m, S["pierre"], 0.55), "forge": mix(S["pierre"], m, 0.25), "noble": mix(S["pierre"], m, 0.3)}[sp["style"]]
    S["porte"] = mul(S["accent"], 0.82) if sp["seed"] % 3 else mul(S["bois"], 1.25)
    S["encadre"] = S["bois"] if sp["style"] == "colombage" else S["garni"]
    return S


def construire(sp, q=0, lo=False, qs=None):
    """q : économie de la façade sur rue ; qs : économie des côtés et de l'arrière."""
    if sp.get("public"):
        sys.modules.setdefault("villes_immeubles", sys.modules[__name__])
        import villes_publics
        return villes_publics.construire(sp, q, lo)
    qs = q if qs is None else qs
    ETAGE = sp.get("he", 11.0)
    b = B(sp["seed"] * 7919 + 13, q, lo)
    S = palette(b, sp)
    b.bois = S["bois"] if sp["style"] == "colombage" else None
    w, D, n, st = sp["w"], sp["d"], sp["n"], sp["style"]
    s, typ = sp["miroir"], sp["type"]
    libre = {"mitoyen": (False, False), "isole": (True, True), "angle": (s < 0, s > 0)}[typ]
    # encorbellements : la vieille ville avance au-dessus de la rue
    jet = sp.get("jet", 0)
    off = [0.0] + [min(i, jet) * 1.3 for i in range(1, n)]
    H = RDC + (n - 1) * ETAGE
    F0 = Fr(b, (0, -D / 2, 0), (1, 0, 0), (0, -1, 0))
    K = Fr(b, (0, D / 2, 0), (-1, 0, 0), (0, 1, 0))
    ud = rdc(F0, w, S, sp)
    E = travees(w, sp)
    nb = len(E) - 1
    saute = ()
    if sp.get("oriel"):
        k = sp["oriel"][2] if len(sp["oriel"]) > 2 else nb // 2
        saute = (k,)
        sp["u_oriel"] = (E[k] + E[k + 1]) / 2
        if nb % 2 == 0 and len(sp["oriel"]) < 3:  # oriel centré sur une façade à travées paires
            saute, sp["u_oriel"] = (nb // 2 - 1, nb // 2), 0.0
    if sp.get("tour"):
        xt = sp["tour"] * (w / 2 - 5.3)
        saute = tuple(set(saute) | {k for k in range(nb) if abs((E[k] + E[k + 1]) / 2 - xt) < 5.2})
    for i in range(1, n):
        z = RDC + (i - 1) * ETAGE
        F = F0.at(0, z, off[i])
        o = sp.get("oriel")
        etage(F, w, S, dict(sp, jumelles=sp.get("jumelles") and q < 5), i, saute if sp.get("tour") or o and (o[0] <= i <= o[1] or sp.get("pignon")) else (), bords=(1, 1))
        if off[i] > off[i - 1]:  # sous-face et abouts de solives
            b.poly("Murs", [F0.p(-w / 2, z, off[i - 1]), F0.p(w / 2, z, off[i - 1]), F0.p(w / 2, z, off[i]), F0.p(-w / 2, z, off[i])], mul(S["bois"], 0.6), 6)
            if not lo:
                m = max(4, int(w / (2.6 if q < 2 else 5)))
                for k in range(m):
                    x = -w / 2 + w * (k + 0.5) / m
                    F0.box(x - 0.36, x + 0.36, z - 0.85, z, off[i - 1], off[i] + 0.25, S["bois"], "bt")
    # murs latéraux et arrière
    b.q = qs
    second = dict(sp, oriel=None, loggia=None, balcon=None, fresque=None, travee=9.3, rythme="egal", bardage=None)
    for c, lib in ((-1, libre[0]), (1, libre[1])):
        i = 0
        while i < n:
            j = i
            while j + 1 < n and off[j + 1] == off[i] and (lo or not lib) and lo:
                j += 1
            z0 = 0 if i == 0 else RDC + (i - 1) * ETAGE
            z1 = RDC + j * ETAGE
            G = Fr(b, (c * w / 2, 0, z0), (0, c, 0), (c, 0, 0))
            u0, u1 = (-D / 2 - off[i], D / 2) if c > 0 else (-D / 2, D / 2 + off[i])
            if sp["rdc"] == "arcades" and i == 0 and j == 0:
                pass
            if lib and not lo:
                L = Fr(b, (c * w / 2, 0, z0), (0, c, 0), (c, 0, 0))
                if i == 0:
                    mur(L, u0, u1, 0, z1, S["base"], cols=2, pied=0.8)
                    rdc(L, D, S, sp, "d" if c > 0 else "g")
                    L.box(u0, u1, 0, 1.1, 0, 0.35, mul(S["base"], 0.82), "bd")
                else:
                    etage(L, D, S, dict(second, mural=sp.get("mural", sp["seed"] % 2)), i, simple=qs >= 1)
                    if off[i]:
                        L.quad(-D / 2 - off[i] if c > 0 else D / 2, -D / 2 if c > 0 else D / 2 + off[i], 0, ETAGE, 0, mul(S["mur"], 0.95))
            else:
                k = S["base"] if i == 0 and not lo else S["mur"]
                t = b.rng.uniform(0.93, 0.99)
                G.quad(u0, u1, 0, z1 - z0, 0, (mul(k, t * (0.82 if i == 0 else 0.97)), mul(k, t * 0.93)), pr=0)
                if lib and lo:
                    for m in range(i, j + 1):
                        zz = RDC + (m - 1) * ETAGE - z0
                        for x in (-D / 4 - 1, D / 4 + 1):
                            if m:
                                G.quad(x - 1.9, x + 1.9, zz + 2.8, zz + 8.8, 0.45, mul(VERRE[0], 0.8), pr=7)
            i = j + 1
        if lib and not lo:
            L = Fr(b, (c * w / 2, 0, 0), (0, c, 0), (c, 0, 0))
            if sp["seed"] % 3 == 0:
                q0, b.q = b.q, min(b.q, 1)
                lierre(L, (D / 2 - 2.2) * c, 1.0, RDC + ETAGE * 0.8, 1.7, b.rng)
                b.q = q0
            elif sp["seed"] % 3 == 1:
                tonneaux(L, 2.0 * c, S)
    if lo:
        K.quad(-w / 2, w / 2, 0, H, 0, (mul(S["mur"], 0.85), mul(S["mur"], 0.9)), pr=0)
    else:
        mur(K, -w / 2, w / 2, 0, RDC, S["base"], cols=1, pied=0.8)
        for i in range(1, n):
            if typ != "mitoyen":
                etage(K.at(0, RDC + (i - 1) * ETAGE), w, S, dict(second, mural=False), i, simple=True)
            else:
                G = K.at(0, RDC + (i - 1) * ETAGE)
                mur(G, -w / 2, w / 2, 0, ETAGE, S["mur"], cols=1)
                m = max(2, round(w / 9))
                for k in range(m):
                    fenetre(G, -w / 2 + w * (k + 0.5) / m, 3.2, 3.0, 5.2, S, simple=True)
        arriere(K, w, S, sp)
        if typ != "mitoyen" and n > 2 and sp["seed"] % 2 == 0:
            balcon(K.at(0, RDC, 0), min(w * 0.6, 14), dict(S, st="colombage"), 2.6)
    b.q = q
    # toiture
    av, t = off[-1], sp["toit"]
    if t in ("rue", "croupe"):
        zz = toit_rue(b, -w / 2, w / 2, H, S, sp, D, w / 2 * sp.get("pente", 1.2), libre, t == "croupe", av, baies=2 if w >= 24 else 1)
    elif t == "double":
        h2 = w / 4 * sp.get("pente", 1.45)
        z1 = toit_rue(b, -w / 2, 0, H, S, sp, D, h2, (libre[0], False), False, av)
        z2 = toit_rue(b, 0, w / 2, H, S, dict(sp), D, h2, (False, libre[1]), False, av)

        def zz(x, y):
            return z1(x, y) if x < 0 else z2(x, y)
    elif t in ("mur", "brisis"):
        zz = toit_mur(b, w, H, S, sp, D, sp.get("ht", 13.5 if t == "mur" else 14.5), libre, av, t == "brisis", sp.get("lucs", 2))
    elif t == "pavillon":
        zz = toit_pavillon(b, w, H, S, sp, D, sp.get("ht", 17.0), libre, av, sp.get("lucs", 2))
    elif t in ("gradins", "volutes"):
        h2 = w / 2 * sp.get("pente", 1.1)
        zz = toit_nu(b, w, H, S, D, h2, libre, av)
        pignon_mur(b, w, H, S, h2, D, av, t, sp.get("marches", 4))
    elif t in ("cloche_ecran", "lune", "pinacles"):
        h2 = w / 2 * sp.get("pente", 1.1) * ECRANS[t][0]
        zz = toit_nu(b, w, H, S, D, h2, libre, av)
        pignon_mur(b, w, H, S, h2, D, av, t)
    elif t == "asym":
        zz = toit_asym(b, w, H, S, sp, D, sp.get("ht", 14.0), libre, av, sp.get("dec", 0.4))
    elif t in ("carene", "cloche", "bulbe", "croupes"):
        zz = comble(b, -w / 2, w / 2, -D / 2 - av, D / 2, H, sp.get("ht", 15.0), t, S, libre)
        if not lo:
            F0.at(0, H, off[-1]).box(-w / 2, w / 2, -1.4, -0.3, 0, 1.0, S["garni"] if st != "colombage" else S["bois"], "blrt")
        for k in range(sp.get("lucs", 2)):
            u = (-w / 2 + w * (k + 0.5) / sp.get("lucs", 2)) * 0.86
            if not (sp.get("pignon") and abs(u - sp.get("u_oriel", 99)) < 5.5) and not sp.get("fronton"):
                lucarne(F0.at(0, H, off[-1]), u, {"bulbe": 1.5}.get(t, 0.6), S, {"carene": -1.0, "cloche": 2.4, "bulbe": 0.1, "croupes": 0.9}[t], 5.0, 4.0)
        if t != "croupes" or st in ("noble", "marchand"):
            for x in {0} if w <= 28 else {-w / 2 + 14, w / 2 - 14}:
                epi(b, x, -av / 2, H + sp.get("ht", 15.0) + 0.1, 4.0)
    else:
        zz = terrasse(b, w, H, S, sp, D, libre)
    if sp.get("fronton"):
        grande_lucarne(F0.at(0, H, off[-1]), sp.get("fronton_u", 0) * w / 2, S, sp, sp["fronton"])
    if sp.get("lanterneau"):
        lanterneau(b, 0, -av / 2, zz(0, -av / 2) - 0.6, w * 0.5, S)
    if sp.get("clocheton"):
        x = sp["clocheton"] * w / 2 if sp["clocheton"] is not True else 0
        clocheton(b, x, 0, zz(x, 0) - 0.4, S)
    if sp.get("tour"):
        tourelle(b, sp["tour"] * (w / 2 - 5.3), -D / 2 - off[-1] + 0.4, RDC + 2.6, H + sp.get("tour_h", 5.0), S, sp, 4.0, 12.0, (0, 1), H - 1)
    # accents de silhouette
    if sp.get("oriel"):
        oriel(F0.at(0, 0, off[-1]), sp["u_oriel"], S, sp, sp["oriel"][0], sp["oriel"][1], H, sp.get("pignon", False))
    if sp.get("tourelle"):
        c = s if typ != "isole" else sp["tourelle"]
        tourelle(b, c * (w / 2 - 0.6), -D / 2 - off[-1] + 0.6, RDC + 2.6, H + sp.get("tour_h", 5.0), S, sp, 4.6, 14.0 if st != "noble" else 17.0, (-c, 1), H - 1)
    for x, y, dz in sp.get("chem", []):
        z = zz(x * w / 2, y)
        cheminee(b, x * w / 2, y, z - 2.5, max(z + 4.0, H + 6) + dz, S, 1.3 if st != "forge" else 1.7, 2 if st != "forge" else 1, st == "forge")
    F = F0.at(0, 0, off[-1])
    if sp.get("treuil"):
        treuil(F, H + (3.0 if t in ("gradins", "rue", "croupe") else -2.0) + (5.4 if t == "gradins" else 4.6), S)
    if sp.get("lierre"):
        lierre(F0.at(0, 0, off[1] if n > 1 else 0), sp["lierre"] * (w / 2 - 1.6), RDC + 0.5, H - 4, 1.6, b.rng)
    if sp.get("linge") and n > 2:
        linge(F0.at(0, 0, off[2]), -w * 0.36, w * 0.36, RDC + ETAGE + 3.0, b.rng)
    if sp.get("banniere") and not lo:
        for u in sp["banniere"]:
            G = F0.at(u * w / 2, RDC + ETAGE * 0.9, off[1])
            G.box(-1.3, 1.3, 0.8, 1.05, 0, 1.2, OR, "bd")
            G.shape([(-1.1, 0.9), (-1.1, -6.2), (0, -7.6), (1.1, -6.2), (1.1, 0.9)], 0.95, S["accent"], dbl=True)
            G.shape([(-0.55, -2.4), (0, -3.4), (0.55, -2.4), (0, -1.4)], 1.02, OR)
    # rien ne dépasse d'un mur mitoyen : tout sommet au-delà est ramené au nu exact
    parts, g, d = b.finish(), (-1e9 if libre[0] else -w / 2), (1e9 if libre[1] else w / 2)
    return {k: [([(min(d, max(g, p[0])), p[1], p[2]) for p in pts], cols) for pts, cols in fs] for k, fs in parts.items()}, ud


def toit_nu(b, w, z, S, D, h, libre, av):
    """Deux pans derrière un pignon écran : ni débord avant ni rive."""
    a, yf, yb, zt = w / 2, -D / 2 - av + (0.05 if b.lo else 1.0), D / 2 + 0.4, z + h
    p = h / a
    el, er = (1.2 if libre[0] else 0), (1.2 if libre[1] else 0)
    slope(b, [(-a - el, yb, z - el * p), (-a - el, yf, z - el * p), (0, yf, zt), (0, yb, zt)], S["toit"], 5, 2)
    slope(b, [(a + er, yf, z - er * p), (a + er, yb, z - er * p), (0, yb, zt), (0, yf, zt)], S["toit"], 5, 2)
    Fr(b, (0, yf, 0), (1, 0, 0), (0, -1, 0)).box(-0.45, 0.45, zt - 0.1, zt + 0.5, -(yb - yf), 0, mul(S["toit"], 0.8), "d", "Toit")
    Fr(b, (0, D / 2, z), (-1, 0, 0), (0, 1, 0)).shape([(-a, 0), (a, 0), (0, h)], 0, mul(S["mur"], 0.86), pr=1)
    return lambda x, y: z + h - abs(x) * p


# ------------------------------------------------------------------------------------------------ catalogue
def m(style, typ, w, n, toit, rdc_, metier="boulanger", **k):
    return dict(style=style, type=typ, w=w, n=n, toit=toit, rdc=rdc_, metier=metier, **k)


CO, MA, FO, NO = "colombage", "marchand", "forge", "noble"
LOTS = {1: [
    # vieille ville à colombages
    m(CO, "mitoyen", 20, 4, "rue", "boutique", "boulanger", jet=2, motif=["croix", "chevron"], linge=True, chem=[(-0.6, 5, 0)], pente=1.4),
    m(CO, "mitoyen", 16, 3, "croupe", "taverne", "tavernier", jet=1, motif=["chevron"], chem=[(0.5, 4, 1)], pente=1.5),
    m(CO, "mitoyen", 28, 4, "double", "double_boutique", "tisserand", metier2="cordonnier", jet=1, motif=["grille", "croix"], chem=[(0.0, 6, 5)], pente=1.6),
    m(CO, "mitoyen", 24, 5, "mur", "boutique", "apothicaire", jet=2, motif=["croix", "grille"], oriel=(1, 2, 2), chem=[(-0.8, 2, 1), (0.8, 4, -1)], lucs=3),
    m(CO, "angle", 24, 4, "rue", "boutique", "libraire", tourelle=1, motif=["chevron", "croix"], chem=[(-0.5, 6, 2)], pente=1.25),
    m(CO, "angle", 20, 3, "mur", "taverne", "tavernier", jet=1, motif=["croix"], chem=[(-0.5, 3, 2)], lucs=2, lierre=-1),
    m(CO, "isole", 28, 3, "croupe", "residence", "cirier", jet=1, motif=["grille", "croix"], oriel=(1, 1), chem=[(0.7, 8, 2), (-0.7, -2, 2)], pente=1.1),
    m(CO, "mitoyen", 20, 3, "brisis", "atelier", "cordonnier", jet=1, motif=["chevron", "croix"], oriel=(1, 2, 1), pignon=True, chem=[(0.8, 3, 1)], lucs=3),
    # quartier des marchands
    m(MA, "mitoyen", 24, 4, "volutes", "arcades", "joaillier", loggia=2, jumelles=False, chem=[(0.7, 8, 2)], pente=1.15),
    m(MA, "mitoyen", 20, 3, "terrasse", "boutique", "poissonnier", alterne=True),
    m(MA, "mitoyen", 28, 5, "mur", "arcades", "tisserand", jumelles=True, travee=9.0, banniere=(-0.36, 0.36), chem=[(-0.8, 3, 1), (0.8, 3, 1)], lucs=3),
    m(MA, "mitoyen", 16, 4, "volutes", "boutique", "fleuriste", alterne=True, chem=[(-0.6, 9, 2)], pente=1.4),
    m(MA, "angle", 24, 3, "terrasse", "arcades", "libraire", tourelle=1, tour_h=6, loggia=2),
    m(MA, "angle", 28, 3, "volutes", "double_boutique", "boulanger", metier2="joaillier", jumelles=True, chem=[(-0.5, 7, 4)], pente=1.0),
    m(MA, "isole", 32, 3, "pavillon", "arcades", "tisserand", loggia=1, ht=13, chem=[(-0.6, 4, 0), (0.6, 4, 0)], lucs=3),
    m(MA, "mitoyen", 24, 3, "brisis", "taverne", "tavernier", oriel=(1, 2, 0), alterne=True, chem=[(0.75, 2, 1)], lucs=3),
    # quartier des forges
    m(FO, "mitoyen", 24, 4, "gradins", "atelier", "forgeron", treuil=True, chem=[(0.65, 7, 8)], pente=1.15),
    m(FO, "mitoyen", 20, 3, "mur", "boutique", "armurier", chem=[(-0.7, 2, 9), (0.7, 4, 3)], lucs=2, ht=12),
    m(FO, "mitoyen", 28, 5, "double", "double_boutique", "cirier", metier2="cordonnier", chem=[(0, 5, 10)], pente=1.3),
    m(FO, "mitoyen", 16, 4, "gradins", "residence", "forgeron", chem=[(-0.6, 8, 6)], pente=1.4),
    m(FO, "mitoyen", 24, 3, "brisis", "atelier", "armurier", oriel=(1, 2, 2), pignon=True, chem=[(-0.75, 5, 9)], lucs=3),
    m(FO, "angle", 20, 4, "gradins", "boutique", "forgeron", tourelle=1, chem=[(-0.5, 8, 7)], pente=1.1),
    m(FO, "isole", 28, 3, "rue", "atelier", "forgeron", treuil=True, chem=[(0.6, 8, 10), (-0.6, 8, 6)], pente=0.95),
    # quartier haut
    m(NO, "mitoyen", 24, 4, "pavillon", "residence", "joaillier", balcon=1, alterne=True, chem=[(-0.72, 5, 2), (0.72, 5, 2)], ht=18, lucs=2),
    m(NO, "mitoyen", 20, 3, "pavillon", "residence", "libraire", oriel=(1, 2), pignon=True, chem=[(0.7, 6, 3)], ht=19, lucs=2),
    m(NO, "mitoyen", 28, 4, "mur", "double_boutique", "joaillier", metier2="fleuriste", balcon=2, chem=[(-0.8, 3, 2), (0.8, 3, 2)], lucs=3, ht=16),
    m(NO, "mitoyen", 16, 5, "rue", "boutique", "apothicaire", balcon=3, chem=[(0.5, 7, 3)], pente=1.9),
    m(NO, "angle", 24, 4, "pavillon", "residence", "libraire", tourelle=1, tour_h=7, balcon=1, alterne=True, chem=[(-0.6, 6, 2)], ht=17),
    m(NO, "angle", 28, 3, "double", "taverne", "tavernier", tourelle=1, tour_h=3, balcon=2, chem=[(0, 6, 4)], pente=1.5),
    m(NO, "isole", 28, 3, "pavillon", "residence", "joaillier", tourelle=1, tour_h=8, oriel=(1, 2), pignon=True, chem=[(0.5, 6, 2)], ht=17, lucs=2),
]}
PROF_ISOLE = {7: 28, 15: 28, 23: 32, 30: 28}


MOTIFS = ["croix", "chevron", "grille", "vague", "losange", "brique"]
COMBLES = {
    CO: ["rue", "croupe", "double", "mur", "brisis", "asym", "mur+fronton", "croupes+fronton", "rue", "croupes"],
    MA: ["volutes", "cloche_ecran", "lune", "terrasse", "mur", "brisis", "carene", "croupes+fronton", "mur+fronton", "pinacles", "bulbe"],
    FO: ["gradins", "gradins", "mur", "mur+lanterneau", "double", "brisis", "rue", "asym", "mur+fronton", "croupes+fronton"],
    NO: ["pavillon", "cloche", "bulbe", "carene", "rue", "double", "pinacles", "mur+fronton", "croupes+clocheton", "pavillon"],
}
REZ = {
    CO: ["boutique", "taverne", "double_boutique", "appentis", "appentis", "atelier", "residence", "cochere"],
    MA: ["arcades", "arcades", "boutique", "double_boutique", "taverne", "cochere", "residence"],
    FO: ["atelier", "atelier", "cochere", "boutique", "double_boutique", "residence", "appentis", "arcades"],
    NO: ["residence", "residence", "boutique", "double_boutique", "cochere", "taverne", "arcades"],
}
ATOUTS = {
    CO: ["", "oriel", "oriel_pignon", "tour", "loggia", "bardage", "bardage", "linge", "lierre"],
    MA: ["", "oriel", "tour", "loggia", "loggia", "fresque", "raye", "bois_haut", "balcon", "banniere"],
    FO: ["", "oriel_pignon", "tour", "treuil", "treuil", "bois_haut", "bois_haut", "losanges", "losanges", "lierre"],
    NO: ["", "oriel", "oriel_pignon", "tour", "balcon", "colonnes", "colonnes", "fresque", "banniere", "lierre"],
}
BAIES = {CO: ["plat", "plat", "arc"], MA: ["cintre", "arc", "ogive", "plat"], FO: ["arc", "arc", "cintre", "plat"], NO: ["ogive", "plat", "cintre", "arc"]}
PENTU = ("mur", "brisis", "pavillon", "croupes", "carene", "cloche", "bulbe")
HAUTEURS = {"mur": (12, 16.5), "brisis": (13.5, 17), "pavillon": (14, 20), "carene": (12, 16), "cloche": (16, 22), "bulbe": (15, 19), "croupes": (12, 16), "asym": (12, 17)}
PENTES = {"rue": (1.05, 1.5), "croupe": (1.1, 1.5), "double": (1.25, 1.7), "gradins": (1.0, 1.4)}


def tirer(r, style, typ):
    """Un candidat au hasard, dans les règles du quartier ; None si les choix ne vont pas ensemble."""
    w = {"mitoyen": r.choice([12, 16, 16, 20, 20, 24, 24, 28, 32]), "angle": r.choice([20, 24, 24, 28]), "isole": r.choice([24, 28, 28, 32, 36])}[typ]
    n = r.choices([2, 3, 4, 5], {"mitoyen": [26, 34, 28, 12], "angle": [25, 45, 30, 0], "isole": [50, 50, 0, 0]}[typ])[0]
    if w <= 12:
        n = max(3, n)
    toit, _, opt = r.choice(COMBLES[style]).partition("+")
    c = dict(style=style, type=typ, w=w, n=n, toit=toit, rdc=r.choice(REZ[style]), rythme=r.choice(["egal", "axe", "bords", "alterne", "decale"]), travee=r.choice([5.6, 6.2, 6.8, 7.6, 8.4]),
             baie=r.choice(BAIES[style]), grand=r.choice(["jumelles", "large"]), alterne=r.random() < 0.35, petit_haut=r.random() < 0.4, he=r.choice([11.0, 11.0, 11.5, 12.0]),
             volets=r.random() < 0.5, mur=r.randrange(7), acc=r.randrange(5), miroir=r.choice([-1, 1]), bicolore=r.random() < 0.3, atout=r.choice(ATOUTS[style]),
             motif=r.sample(MOTIFS, 2), metier=r.choice(list(EMBLEMES)), metier2=r.choice(list(EMBLEMES)), lucs=max(1, min(4, round(w / r.choice([7, 9, 12])))))
    if opt == "fronton":
        c["fronton"] = min(w * 0.46, r.choice([8.0, 10.0, 11.0]))
        c["fronton_u"] = r.choice([0, 0, -0.42, 0.42]) if w >= 28 else 0
    elif opt:
        c[opt] = True
    p = r.uniform(*PENTES.get(toit, (1.0, 1.35))) * (1.2 if w <= 16 else (0.86 if w >= 28 else 1)) * (1.25 if style == NO and toit == "rue" else 1)
    c.update(pente=round(p, 2), ht=r.uniform(*HAUTEURS.get(toit, (14, 14.1))), dec=r.choice([-0.45, 0.45, 0.35, -0.35]), marches=r.choice([3, 4, 5]) if w > 16 else 3)
    if typ == "isole":
        c["d"] = r.choice([24, 28, 32])
    c["jet"] = r.choice([0, 1, 1, 2]) if style == CO else 0
    a, k = c["atout"], c["rdc"]
    if a == "oriel":
        c["oriel"] = (1, max(1, n - 1 - r.randrange(2)))
    elif a == "oriel_pignon":
        c.update(oriel=(1, n - 1), pignon=True)
    elif a == "tour":
        c.update(tour=r.choice([-1, 1]), tour_h=r.uniform(3, 8))
    elif a in ("loggia", "balcon", "fresque"):
        c[a] = r.randint(1, n - 1)
    elif a == "bardage":
        c[a] = n - 1
    elif a in ("bois_haut", "treuil", "linge", "raye", "colonnes"):
        c[a] = True
    elif a == "losanges":
        c["pilastres"] = False
    elif a == "lierre":
        c[a] = r.choice([-1, 1])
    elif a == "banniere":
        c[a] = r.choice([(-0.4, 0.4), (0.0,), (-0.66, 0.66)])
    if typ != "mitoyen" and r.random() < (0.6 if typ == "angle" else 0.25) and a not in ("tour", "oriel_pignon", "oriel"):
        c.update(tourelle=1 if typ == "angle" else r.choice([-1, 1]), tour_h=r.uniform(3, 8))
    c["chem"] = [] if toit == "terrasse" else [(r.choice([-1, 1]) * r.uniform(0.45, 0.82), r.uniform(2, 8), r.uniform(-1, 4) + (r.uniform(3, 7) if style == FO else 0)) for _ in range(r.choice([1, 1, 2]))]
    ecran = toit in ("gradins", "volutes", "cloche_ecran", "lune", "pinacles")
    non = [
        toit == "double" and w < 24, toit == "terrasse" and w < 20, k in ("double_boutique", "cochere") and w < 24, k == "atelier" and w < 20, k in ("arcades", "taverne") and w < 16,
        w <= 12 and (k not in ("boutique", "residence", "appentis") or not (ecran or toit in ("rue", "croupe", "asym", "pavillon"))),
        a == "oriel_pignon" and (toit not in PENTU or "fronton" in c or w < 20), a == "oriel" and w < 16,
        a == "tour" and (w < 24 or "fronton" in c or toit in ("double", "terrasse")), "fronton" in c and w < 20, a == "banniere" and w < 20, a == "linge" and n < 3,
        a == "treuil" and toit in ("mur", "brisis", "double", "croupes"), a == "bois_haut" and toit == "gradins",
        toit in ("bulbe", "carene", "cloche") and (w > 28 and typ == "mitoyen" or w < 20), "clocheton" in c and w > 32,
        ecran and w > 28, toit in ("rue", "croupe", "asym") and w > 28, n >= 5 and w >= 32, a in ("balcon", "loggia") and n == 2 and k == "residence",
    ]
    return None if any(non) else c


def ecart(a, c):
    """Distance de silhouette et de façade entre deux immeubles du même quartier."""
    d = 3.0 * (a["toit"] != c["toit"]) + 1.0 * (bool(a.get("fronton")) != bool(c.get("fronton"))) + 2.0 * (a["rdc"] != c["rdc"]) + 1.4 * min(2, abs(a["n"] - c["n"]))
    d += 0.5 * min(3, abs(a["w"] - c["w"]) / 4) + 1.6 * (a.get("atout", "") != c.get("atout", "")) + 0.8 * (a.get("rythme") != c.get("rythme")) + 0.8 * (a.get("baie") != c.get("baie"))
    return d + 1.2 * (a["mur"] % 5 != c["mur"] % 5) + 0.6 * (a["acc"] % 5 != c["acc"] % 5) + 0.8 * (bool(a.get("tourelle")) != bool(c.get("tourelle")))


PUBLICS_LOT = {2: ["halle", "mairie", "entrepot", "theatre"], 3: ["ecole", "bains", "beffroi", "temple"], 4: ["hospice", "bourse", "caserne", "bibliotheque"], 5: ["relais", "fonderie", "observatoire"]}
RETOUCHES = {52: dict(n=4, chem=[]), 55: dict(lucs=3), 122: dict(n=4)}  # corrections à la main après contrôle des planches : identifiant -> champs remplacés
_FAITS = {}
FICHES = os.path.join(HERE, "villes_fiches.json")


def specs(lot):
    """Les fiches d'un lot. Lot 1 : écrit à la main. Lots 2 à 5 : tirés au sort, on garde le candidat le plus éloigné des précédents."""
    if lot in _FAITS:
        return _FAITS[lot]
    if lot > 1 and os.path.exists(FICHES):  # tirage figé : une retouche ne rebat pas les lots suivants
        with open(FICHES, encoding="utf-8") as h:
            figees = json.load(h)
        if str(lot) in figees:
            _FAITS[lot] = [dict(sp, **RETOUCHES.get(sp["seed"], {})) for sp in figees[str(lot)]]
            return _FAITS[lot]
    out, vu = [], {}
    if lot == 1:
        L = LOTS[1]
    else:
        import random
        sys.modules.setdefault("villes_immeubles", sys.modules[__name__])
        import villes_publics
        avant = [s for k in range(1, lot) for s in specs(k)]
        r = random.Random(4200 + lot)
        L = []
        for k in range(30 - len(PUBLICS_LOT[lot])):
            style, q = (CO, MA, FO, NO)[k % 4], k // 4
            typ = "angle" if q in (2, 5) else ("isole" if q == 4 and (k + lot) % 4 < 3 else "mitoyen")
            meme = [s for s in avant + L if s["style"] == style and not s.get("public")]
            best, note = None, -99
            for _ in range(260):
                c = tirer(r, style, typ)
                if not c:
                    continue
                e = [ecart(c, s) for s in meme]
                v = min(e) * 1.6 + min(e[-4:]) + sum(sorted(e)[:4]) / 8 - 1.2 * sum(s["toit"] == c["toit"] for s in L if s["style"] == style)
                if v > note:
                    best, note = c, v
            L.append(best)
        L.sort(key=lambda c: (CO, MA, FO, NO).index(c["style"]))
        for p in PUBLICS_LOT[lot]:
            st, w, d, e, _ = villes_publics.PUBLICS[p]
            L.append(dict(public=p, style=st, type="isole", w=w, d=d, n=e, toit=p, rdc="public", metier=None, miroir=1, mur=lot % 2, acc=lot, volets=True))
    for k, sp in enumerate(L):
        i = 30 * (lot - 1) + k + 1
        j = vu.setdefault(sp["style"], 0)
        vu[sp["style"]] += 1
        sp = dict(sp, id=f"ville_{i:03d}", seed=i)
        if lot == 1:
            sp.update(d=PROF_ISOLE.get(i, 28) if sp["type"] == "isole" else PROF, mur=j, acc=j)
        sp.setdefault("d", PROF)
        sp.setdefault("miroir", 1 if (i * 5 // 3) % 2 else -1)
        sp.setdefault("motif", ["croix"])
        sp.setdefault("volets", i % 3 != 1)
        sp.setdefault("metier2", "libraire")
        sp.update(RETOUCHES.get(i, {}))
        out.append(sp)
    _FAITS[lot] = out
    return out


def produire(lot, srgb=True):
    os.makedirs(OUT, exist_ok=True)
    items, cat = [], []
    pas_x, pas_z, cols = 48, 96, 10
    for k, sp in enumerate(specs(lot)):
        plafond = BUDGET["public" if sp.get("public") else sp["type"]]
        for allege in ({}, dict(travee=8.4, rythme="axe"), dict(travee=9.6, rythme="egal", lucs=1, chem=sp.get("chem", [])[:1])):
            sp = dict(sp, **allege)
            for q, qs in PALIERS:
                parts, ud = construire(sp, q, False, qs)
                t = tris(parts)
                if t <= plafond:
                    break
            if t <= plafond:
                break
        parts = fermer(parts)  # bords refermés après le choix du palier : la façade ne change pas
        t = tris(parts)
        loin, _ = construire(sp, 0, True)
        tl = tris(loin)
        r, c = divmod(k, cols)
        pos = (c * pas_x, 0, r * pas_z)
        pos2 = (c * pas_x, 0, r * pas_z + pas_z / 2)
        items += [(sp["id"], pos, parts), (sp["id"] + "_loin", pos2, loin)]
        lo, hi = zip(*[bounds(f) for f in parts.values()])
        lo, hi = [min(v) for v in zip(*lo)], [max(v) for v in zip(*hi)]
        pieces = {}
        for n, f in list(parts.items()) + [("loin", loin["loin"])]:
            a, e = bounds(f)
            pieces[n] = dict(centre=[round((x + y) / 2, 3) for x, y in zip(a, e)], taille=[round(y - x, 3) for x, y in zip(a, e)])
        s = sp["miroir"]
        cat.append(dict(
            id=sp["id"], famille="ville", style=sp["style"], type=sp["type"], fonction=sp.get("public", "immeuble"), emprise=[sp["w"], sp["d"]], hauteur=round(hi[1], 1), etages=sp["n"],
            toit=sp["toit"], rdc=sp["rdc"], metiers=[sp["metier"]] + ([sp["metier2"]] if sp["rdc"] == "double_boutique" else []) if sp["rdc"] not in ("residence", "public", "cochere") else [],
            triangles=t, triangles_loin=tl, economie=q, porte=[round(-ud, 2), 0, -sp["d"] / 2 + (4 if sp["rdc"] == "arcades" else 0)], largeur_porte=4,
            cotes_mitoyens={"mitoyen": ["-X", "+X"], "isole": []}.get(sp["type"], ["+X" if s > 0 else "-X"]),
            debord=dict(avant=round(-sp["d"] / 2 - lo[2], 2), arriere=round(hi[2] - sp["d"] / 2, 2), gauche=round(-sp["w"] / 2 - lo[0], 2), droite=round(hi[0] - sp["w"] / 2, 2)),
            quartiers=[QUARTIER[sp["style"]]], position_glb=pos, position_glb_loin=pos2, pieces=pieces, fichier=f"ville_{lot:02d}.glb"))
        print(sp["id"], sp["style"], sp["type"], sp["w"], "x", sp["n"], sp["toit"], "| tris", t, "q", q, "loin", tl, "h", round(hi[1]))
    # voisins à éviter : même quartier, silhouette ou façade trop proche
    tous = [s for k in range(1, lot + 1) for s in specs(k) if not s.get("public")]
    for c, a in zip(cat, specs(lot)):
        c["voisins_a_eviter"] = [] if a.get("public") else [s["id"] for s in tous if s is not a and s["style"] == a["style"] and ecart(a, s) < 6.0]
    glb = os.path.join(OUT, f"ville_{lot:02d}.glb")
    write_glb(glb, items, srgb)
    f = os.path.join(OUT, "ville.json")
    tout = json.load(open(f, encoding="utf-8"))["batiments"] if os.path.exists(f) else []
    tout = sorted([c for c in tout if c["fichier"] != f"ville_{lot:02d}.glb"] + cat, key=lambda c: c["id"])
    with open(f, "w", encoding="utf-8") as h:
        json.dump(dict(famille="ville", unite="stud", avant="-Z", pivot="sol, centre de l'emprise", batiments=tout), h, ensure_ascii=False, indent=1)
    print(glb, round(os.path.getsize(glb) / 1e6, 2), "Mo ; proche", sum(c["triangles"] for c in cat), "loin", sum(c["triangles_loin"] for c in cat))


# ------------------------------------------------------------------------------------------------ planches (dans Blender)
def planche(lot, vue, ids, sortie, res, ech, controle=False):
    """controle : l'envers des faces ressort en magenta ; tout magenta visible est un trou."""
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, f"ville_{lot:02d}.glb"))
    cat = {c["id"]: c for c in json.load(open(os.path.join(OUT, "ville.json"), encoding="utf-8"))["batiments"]}
    sc = bpy.context.scene
    for mt in bpy.data.materials:
        mt.use_nodes = True
        nt = mt.node_tree
        p = nt.nodes["Principled BSDF"]
        for l in list(p.inputs["Base Color"].links):
            nt.links.remove(l)
        a = nt.nodes.new("ShaderNodeVertexColor")
        g = nt.nodes.new("ShaderNodeGamma")  # le fichier porte du sRGB direct
        g.inputs[1].default_value = 2.2
        nt.links.new(a.outputs[0], g.inputs[0])
        nt.links.new(g.outputs[0], p.inputs["Base Color"])
        if controle:
            e, mx, ge = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeNewGeometry")
            e.inputs[0].default_value = (1, 0, 1, 1)
            so = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
            nt.links.new(ge.outputs["Backfacing"], mx.inputs[0])
            nt.links.new(p.outputs[0], mx.inputs[1])
            nt.links.new(e.outputs[0], mx.inputs[2])
            nt.links.new(mx.outputs[0], so.inputs[0])
        p.inputs["Roughness"].default_value = 0.3 if mt.name.startswith("Verre") else 0.9
    loin = vue == "loin"
    noms = [f"ville_{i:03d}" + ("_loin" if loin else "") for i in ids]
    for o in list(sc.objects):
        r = o
        while r.parent:
            r = r.parent
        if r.name not in noms:
            bpy.data.objects.remove(o)
    x, ligne = 0.0, []
    larg = sum(cat[n[:9]]["emprise"][0] for n in noms) + 6 * len(noms)
    for n in noms:
        o, c = sc.objects[n], cat[n[:9]]
        w = c["emprise"][0]
        e = 0 if vue in ("rue", "jeu", "dos") and c["type"] == "mitoyen" else 7
        x += e + w / 2
        o.location = (-x, 0, 0)  # demi-tour : l'avant revient du côté Blender +Y, X inversé
        o.rotation_mode, o.rotation_euler = "XYZ", (0, 0, math.pi)
        ligne.append(x)
        x += w / 2 + e
    larg = x

    def cube(cx, cy, cz, sx, sy, sz, rgb):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(cx, cy, cz))
        o = bpy.context.object
        o.scale = (sx, sy, sz)
        mt = bpy.data.materials.new("m")
        mt.use_nodes = True
        mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[(v / 255) ** 2.2 for v in rgb], 1)
        o.data.materials.append(mt)
    cube(-larg / 2, 0, -0.5, 2000, 2000, 1, (150, 140, 122))
    hx = -ligne[len(ligne) // 2] - 2 if vue != "jeu" else -ligne[0] + 1.5
    for dx, z, sx, sz, rgb in ((-0.5, 1, 0.9, 2, (70, 110, 80)), (0.5, 1, 0.9, 2, (70, 110, 80)), (0, 3, 2, 2, (46, 110, 190)), (-1.5, 3, 0.9, 2, (235, 200, 160)), (1.5, 3, 0.9, 2, (235, 200, 160)), (0, 4.5, 1.1, 1, (235, 200, 160))):
        cube(hx + dx, 14 + 7, z, sx, 1, sz, rgb)
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising = "CPU", ech, True
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = res
    wd = bpy.data.worlds.new("ciel")
    sc.world = wd
    wd.use_nodes = True
    bg = wd.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (0.5, 0.68, 0.95, 1), 0.85
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy, sun.data.angle = 3.0, 0.03
    sun.rotation_euler = Vector((0.55, -0.75, -0.8)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.clip_end = 3000
    hm = max(cat[n[:9]]["hauteur"] for n in noms)
    if vue == "jeu":  # joueur dans la rue, caméra à 25 studs, champ vertical 70
        cam.data.sensor_fit, cam.data.angle = "VERTICAL", math.radians(70)
        cam.location, but = Vector((-ligne[0] + 13, 14 + 26, 9)), Vector((-ligne[0] - 4, 14, 13))
    else:
        cam.data.angle = math.radians(30)
        ar = res[0] / res[1]
        d = max(larg * 1.06, (hm + 8) * ar) / 2 / math.tan(math.radians(15))
        el, az = math.radians(9 if vue != "toits" else 32), math.radians(0 if vue == "face" else 14)
        but = Vector((-larg / 2, 8, hm * 0.47))
        cam.location = but + Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el))) * (d + 14)
        if vue == "dos":
            cam.location = but + Vector((d * 0.4, -d, d * 0.35))
    cam.rotation_euler = (but - cam.location).to_track_quat("-Z", "Y").to_euler()
    os.makedirs(PREV, exist_ok=True)
    sc.render.filepath = os.path.join(PREV, sortie + ".png")
    bpy.ops.render.render(write_still=True)


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]

    def opt(n, d=None):
        return a[a.index(n) + 1] if n in a else d
    if "--planche" in a:
        lot = int(opt("--planche"))
        ids = [int(v) for v in opt("--ids").split(",")]
        planche(lot, opt("--vue", "rue"), ids, opt("--sortie", f"lot{lot}"), tuple(int(v) for v in opt("--res", "900x420").split("x")), int(opt("--ech", "12")))
    else:
        produire(int(opt("--lot", "1")), "--lineaire" not in a)


if __name__ == "__main__":
    main()
