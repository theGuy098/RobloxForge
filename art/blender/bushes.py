"""Buissons et sous-bois d'Orrevane : générateur procédural (Blender 5.3, bpy).

Usage :
    blender --background --python art/blender/bushes.py
    blender --background --python art/blender/bushes.py -- --only fougere --no-render --fast

Même convention de pièces que trees.py : Trunk (tiges, ronces), Foliage_A, Foliage_B, Accent (fleurs, baies, épis).
Sortie : art/export/arbres/Buisson_<type>_<NN>.glb, entrées « buisson » du manifeste, apercus/buissons.png.
Budget : 800 triangles par buisson.
"""
import math
import os
import random
import sys

from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import trees  # noqa: E402
from common import reset  # noqa: E402
from trees import (BUSH_BUDGET, OUT, UP, Tree, card, export_glb, fill_lobes, frame, grow, instantiate,  # noqa: E402
                   pick, quad_card, render_grid, rot_about, sample, tetra, tube, update_manifest)

R_RIVES, R_CHAMPS, R_SYLVE, R_BRUME = "rives_mareval", "champs_de_sel", "sylve_grise", "brume_noire"
R_COL, R_SABLE, R_COURONNE, R_CENDRES, R_ANTIQUE = "col_noir", "sablerune", "couronne_blanche", "cendres_vives", "antique_couronne"
C_YS, C_SAH, C_THO, C_ORY = "ysmark", "sahrane", "thornavel", "oryndel"


def blade(part, rng, base, az, length, width, lean, curve, two_sided=True):
    """Brin d'herbe ou feuille de roseau : 2 segments, courbé vers l'extérieur (6 triangles en double face)."""
    d = Vector((math.cos(az) * math.sin(lean), math.sin(az) * math.sin(lean), math.cos(lean)))
    side = Vector((-math.sin(az), math.cos(az), 0))
    p1 = base + d * length * 0.5
    d2 = (d + Vector((math.cos(az), math.sin(az), 0)) * curve + Vector((0, 0, -curve * 0.7))).normalized()
    p2 = p1 + d2 * length * 0.5
    v = [part.v(q) for q in (base - side * width, base + side * width, p1 + side * width * 0.7, p1 - side * width * 0.7)]
    tip = part.v(p2)
    part.face(v, two_sided)
    part.face((v[3], v[2], tip), two_sided)
    return p2


# ---------------------------------------------------------------------------------------------- styles


def herbe(T):
    """Touffe d'herbe haute : brins en couronne, plus clairs et plus penchés vers l'extérieur."""
    s, rng = T.spec, T.rng
    A, B, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    n, rad, width = T.p("n"), T.p("rad"), T.p("w")
    for _ in range(n):
        r = rng.random() ** 0.8 * rad
        az = rng.uniform(0, math.tau)
        outer = r / rad
        base = Vector((math.cos(az) * r, math.sin(az) * r, -0.1))
        L = T.p("len") * rng.uniform(0.7, 1.2) * (1.0 - 0.25 * outer)
        tip = blade(B if rng.random() < 0.35 + 0.5 * outer else A, rng, base, az + rng.uniform(-0.5, 0.5), L, width,
                    rng.uniform(0.08, 0.2 + 0.4 * outer), rng.uniform(0.2, 0.7))
        if s.get("seed_heads") and rng.random() < s["seed_heads"]:
            quad_card(acc, tip, UP, 0.22, rng)


def fougere(T):
    """Fougère : frondes arquées, pinnules triangulaires de part et d'autre de l'axe."""
    rng = T.rng
    A, B = T.parts["Foliage_A"], T.parts["Foliage_B"]
    n = T.p("fronds")
    for i in range(n):
        az = i * 2.4 + rng.uniform(-0.3, 0.3)
        e = math.radians(rng.uniform(12, 55))
        L = T.p("len") * rng.uniform(0.8, 1.15)
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        base = Vector((math.cos(az) * 0.15, math.sin(az) * 0.15, -0.1))
        pts, _ = grow(rng, base, d, L, 0, 0, 8, -0.1, 0.02)
        part = B if (e > 0.6 or rng.random() < 0.3) else A
        for k in range(len(pts) - 1):
            along = (pts[k + 1] - pts[k])
            side = along.cross(UP)
            side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
            t = k / (len(pts) - 1)
            ln = T.p("leaflet") * math.sin(math.pi * (0.12 + 0.8 * t)) * rng.uniform(0.9, 1.1)
            for sgn in (-1, 1):
                v0, v1 = part.v(pts[k]), part.v(pts[k + 1])
                apex = part.v(pts[k] + along * 0.9 + side * sgn * ln + Vector((0, 0, -ln * 0.15)))
                part.face((v0, v1, apex) if sgn > 0 else (v1, v0, apex), True)
        tip = part.v(pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.5)
        part.face((part.v(pts[-2]), part.v(pts[-1]), tip), True)


def dense(T):
    """Buisson dense : tiges courtes et amas de feuillage serrés."""
    rng, tr = T.rng, T.parts["Trunk"]
    n = T.p("n")
    rad = T.p("rad")
    for i in range(n):
        az = i / n * math.tau + rng.uniform(-0.4, 0.4)
        r = rad * rng.uniform(0.3, 1.0)
        z = T.p("h") * rng.uniform(0.45, 1.0)
        c = Vector((math.cos(az) * r, math.sin(az) * r, z))
        lr = T.p("lobe") * rng.uniform(0.85, 1.15)
        T.lobes.append((c, lr, lr * rng.uniform(0.9, 1.1), lr * T.p("squash")))
        tube(tr, [Vector((c.x * 0.1, c.y * 0.1, -0.3)), c * 0.55 * Vector((1, 1, 0.5)), c - Vector((0, 0, lr * 0.4))], [0.16, 0.12, 0.07], 4)
    acc = T.spec.get("accent")
    nacc = pick(rng, acc["n"]) if acc else 0
    fill_lobes(T, budget_extra=nacc * 4, cs=(0.16, 0.45))
    if acc:
        part = T.parts["Accent"]
        for _ in range(nacc):
            c, rx, ry, rz = rng.choice(T.lobes)
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.6) - 0.1)).normalized()
            p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.02
            if acc["kind"] == "baie":
                tetra(part, p, acc.get("size", 0.17), rng)
            else:
                quad_card(part, p, d, acc.get("size", 0.28), rng)


def bramble(T, dead=False):
    """Ronces : cannes arquées épineuses, feuilles tripartites et mûres (ou cannes sèches si dead)."""
    rng, tr = T.rng, T.parts["Trunk"]
    A, B, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    for _ in range(T.p("canes")):
        az = rng.uniform(0, math.tau)
        d = Vector((math.cos(az) * 0.55, math.sin(az) * 0.55, rng.uniform(0.7, 1.0))).normalized()
        L = T.p("len") * rng.uniform(0.8, 1.15)
        pts, radii = grow(rng, Vector((rng.gauss(0, 0.2), rng.gauss(0, 0.2), -0.2)), d, L, 0.13, 0.04, 5, -0.2, 0.1)
        tube(tr, pts, radii, 3 if dead else 4)
        for k in range(1, len(pts)):
            if not dead:
                for _ in range(2):
                    n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.uniform(0.2, 1.0))).normalized()
                    card(B if n.z > 0.5 else A, rng, pts[k] + n * 0.2, n, T.p("leaf") * rng.uniform(0.8, 1.2))
            if rng.random() < 0.6:  # épines : un triangle planté dans la canne
                n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
                p = pts[k]
                u, v = frame(n)
                tr.face([tr.v(p + u * 0.06), tr.v(p - u * 0.06), tr.v(p + n * 0.38)])
            if dead and rng.random() < 0.5:
                tp, tradii = grow(rng, pts[k], rot_about(d, frame(d)[0], rng.uniform(-1, 1)), L * 0.35, 0.05, 0.02, 2, -0.05, 0.2)
                tube(tr, tp, tradii, 3)
        if not dead and T.spec.get("accent"):
            for _ in range(2):
                p, _, _ = sample(pts, radii, rng.uniform(0.4, 0.95))
                tetra(acc, p + Vector((0, 0, -0.18)), 0.17, rng)


def genet(T):
    """Genêt : tiges vertes fines en gerbe, bouquets de feuilles minuscules et fleurs jaunes."""
    rng, tr = T.rng, T.parts["Trunk"]
    A, B, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    for _ in range(T.p("woody")):
        az = rng.uniform(0, math.tau)
        pts, radii = grow(rng, Vector((rng.gauss(0, 0.15), rng.gauss(0, 0.15), -0.2)), Vector((math.cos(az) * 0.2, math.sin(az) * 0.2, 1)),
                          T.p("h") * 0.55, 0.14, 0.06, 3, 0.05, 0.1)
        tube(tr, pts, radii, 3)
    tips = []
    for _ in range(T.p("stems")):
        az = rng.uniform(0, math.tau)
        r0 = rng.uniform(0, 0.4)
        base = Vector((math.cos(az) * r0, math.sin(az) * r0, T.p("h") * rng.uniform(0.1, 0.35)))
        tips.append(blade(B if rng.random() < 0.4 else A, rng, base, az, T.p("h") * rng.uniform(0.7, 1.15), 0.07, rng.uniform(0.2, 0.7), rng.uniform(0.2, 0.5)))
    for t in tips:
        for _ in range(2):
            n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            card(B if n.z > 0 else A, rng, t + n * 0.15, n, 0.5)
        if rng.random() < 0.9:
            quad_card(acc, t + Vector((rng.gauss(0, 0.15), rng.gauss(0, 0.15), 0)), UP, 0.24, rng)


def mound(T):
    """Massif bas de feuilles avec fleurs (massif fleuri, bruyère, buisson de baies)."""
    rng = T.rng
    n = T.p("n")
    rad = T.p("rad")
    for i in range(n):
        az = i / n * math.tau + rng.uniform(-0.5, 0.5)
        r = rad * rng.uniform(0.0, 0.85) * (0.4 if n > 4 and i == 0 else 1)
        lr = T.p("lobe") * rng.uniform(0.85, 1.15)
        T.lobes.append((Vector((math.cos(az) * r, math.sin(az) * r, lr * T.p("squash") * 0.7)), lr, lr * rng.uniform(0.9, 1.1), lr * T.p("squash")))
    nacc = pick(rng, T.spec["accent"]["n"])
    fill_lobes(T, budget_extra=nacc * 2, cs=(0.16, 0.45))
    acc = T.parts["Accent"]
    for _ in range(nacc):
        c, rx, ry, rz = rng.choice(T.lobes)
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 1)) + 0.25)).normalized()
        quad_card(acc, c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.03, d, T.spec["accent"].get("size", 0.3), rng)


def ajonc(T):
    """Ajonc : boule d'épines vert sombre piquetée de fleurs jaunes."""
    rng = T.rng
    A, B, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    r = T.p("rad")
    c = Vector((0, 0, r * 0.55))
    trees.lobe_core(A, rng, c, r * 0.85, r * 0.85, r * 0.6)
    for _ in range(T.p("spikes")):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 0.9)) + 0.05)).normalized()
        p = c + Vector((d.x * r, d.y * r, d.z * r * 0.75)) * rng.uniform(0.82, 1.0)
        u, v = frame(d)
        part = B if d.z > 0.4 else A
        w = 0.11
        base = [part.v(p + u * w), part.v(p - u * w * 0.5 + v * w * 0.87), part.v(p - u * w * 0.5 - v * w * 0.87)]
        tip = part.v(p + d * rng.uniform(0.55, 0.95))
        part.face((base[0], base[1], tip))
        part.face((base[1], base[2], tip))
        part.face((base[2], base[0], tip))
    for _ in range(T.p("flowers")):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 0.9)) + 0.1)).normalized()
        quad_card(acc, c + Vector((d.x * r, d.y * r, d.z * r * 0.75)) * 1.06, d, 0.22, rng)


def reeds(T):
    """Roseaux : longs brins serrés, quelques massettes (épis bruns)."""
    rng, acc = T.rng, T.parts["Accent"]
    A, B = T.parts["Foliage_A"], T.parts["Foliage_B"]
    for _ in range(T.p("n")):
        az = rng.uniform(0, math.tau)
        r = rng.random() ** 0.7 * T.p("rad")
        base = Vector((math.cos(az) * r, math.sin(az) * r, -0.2))
        blade(B if rng.random() < 0.4 else A, rng, base, rng.uniform(0, math.tau), T.p("len") * rng.uniform(0.6, 1.15), 0.2,
              rng.uniform(0.05, 0.3), rng.uniform(0.1, 0.45))
    for _ in range(T.p("cattails")):
        az = rng.uniform(0, math.tau)
        r = rng.random() * T.p("rad") * 0.8
        h = T.p("len") * rng.uniform(0.85, 1.1)
        lean = Vector((rng.gauss(0, 0.06), rng.gauss(0, 0.06), 0))
        a = Vector((math.cos(az) * r, math.sin(az) * r, -0.2))
        stalk_top = a + Vector((0, 0, h)) + lean * h
        blade(A, rng, a, rng.uniform(0, math.tau), h, 0.05, 0.02, 0.05)
        tube(acc, [stalk_top - Vector((0, 0, 0.85)), stalk_top], [0.2, 0.18], 5)


def rosettes(T):
    """Sous-bois : rosettes de larges feuilles posées au sol, petites fleurs."""
    rng, acc = T.rng, T.parts["Accent"]
    A, B = T.parts["Foliage_A"], T.parts["Foliage_B"]
    for _ in range(T.p("rosettes")):
        az0 = rng.uniform(0, math.tau)
        c = Vector((math.cos(az0), math.sin(az0), 0)) * rng.uniform(0, T.p("rad"))
        nl = T.p("leaves")
        for k in range(nl):
            az = k / nl * math.tau + rng.uniform(-0.3, 0.3)
            d = Vector((math.cos(az), math.sin(az), rng.uniform(0.35, 0.8))).normalized()
            L = T.p("leaf") * rng.uniform(0.8, 1.2)
            center = c + d * L * 0.5 + Vector((0, 0, 0.05))
            u, v = frame(d)
            part = B if rng.random() < 0.5 else A
            pts = [center + d * L * 0.5, center + u * L * 0.32 + d * L * 0.0, center - d * L * 0.5, center - u * L * 0.32]
            part.poly(pts, True)
        if rng.random() < T.spec.get("flower_p", 0):
            quad_card(acc, c + Vector((0, 0, T.p("leaf") * 0.7)), UP, 0.22, rng)


def dead(T):
    bramble(T, dead=True)


STYLES = {"herbe": herbe, "fougere": fougere, "dense": dense, "bramble": bramble, "genet": genet, "mound": mound,
          "ajonc": ajonc, "reeds": reeds, "rosettes": rosettes, "dead": dead}

B_ = dict(budget=BUSH_BUDGET - 20)
BUSHES = {
    "herbe_haute": dict(famille="buissons", style="herbe", var=2, n=(88, 100), rad=(0.9, 1.3), len=(3.4, 4.6), w=(0.2, 0.26), seed_heads=0.12,
                        trunk=(110, 90, 60), a=(86, 134, 52), b=(150, 190, 74), accent=dict(rgb=(214, 190, 120)),
                        regions=[R_RIVES, R_CHAMPS, R_SYLVE], **B_),
    "herbe_doree": dict(famille="buissons", style="herbe", var=1, n=(80, 92), rad=(1.0, 1.4), len=(3.0, 4.2), w=(0.2, 0.26), seed_heads=0.25,
                        trunk=(110, 90, 60), a=(176, 150, 70), b=(224, 200, 110), accent=dict(rgb=(250, 236, 170)),
                        regions=[R_CHAMPS, R_SABLE, C_SAH], **B_),
    "fougere": dict(famille="buissons", style="fougere", var=2, fronds=(11, 13), len=(4.0, 5.0), leaflet=(0.85, 1.05),
                    trunk=(90, 70, 50), a=(40, 106, 52), b=(88, 164, 72), regions=[R_SYLVE, R_BRUME, C_THO], **B_),
    "dense": dict(famille="buissons", style="dense", var=2, n=(6, 7), rad=(1.1, 1.6), h=(2.4, 3.2), lobe=(1.4, 1.8), squash=0.8,
                          trunk=(96, 70, 48), a=(48, 100, 44), b=(98, 154, 58), regions=[R_RIVES, R_CHAMPS, R_SYLVE, R_ANTIQUE], **B_),
    "baies": dict(famille="buissons", style="dense", var=2, n=(5, 6), rad=(1.0, 1.4), h=(2.2, 2.8), lobe=(1.3, 1.6), squash=0.8,
                          trunk=(96, 70, 48), a=(36, 92, 52), b=(78, 142, 66),
                          accent=dict(kind="baie", n=(24, 30), rgb=(200, 36, 44), size=0.17), regions=[R_CHAMPS, R_SYLVE, R_COL], **B_),
    "ronces": dict(famille="buissons", style="bramble", var=2, canes=(7, 8), len=(4.6, 5.6), leaf=(0.55, 0.7),
                   trunk=(92, 60, 52), a=(56, 96, 46), b=(100, 144, 58), accent=dict(kind="baie", n=(14, 16), rgb=(54, 26, 64)),
                   regions=[R_SYLVE, R_BRUME, R_ANTIQUE], **B_),
    "ronces_mortes": dict(famille="buissons", style="dead", var=1, canes=(8, 9), len=(4.6, 5.8),
                          trunk=(88, 78, 70), regions=[R_BRUME, R_CENDRES, R_ANTIQUE], **B_),
    "genet": dict(famille="buissons", style="genet", var=2, woody=(4, 5), stems=(26, 30), h=(3.4, 4.2),
                  trunk=(96, 76, 52), a=(78, 124, 50), b=(128, 172, 66), accent=dict(rgb=(250, 214, 40)),
                  regions=[R_RIVES, R_CHAMPS, R_COL], **B_),
    "massif_fleuri": dict(famille="buissons", style="mound", var=3, n=(4, 5), rad=(1.1, 1.5), lobe=(1.0, 1.3), squash=0.75,
                          trunk=(96, 70, 48), a=(50, 110, 52), b=(98, 164, 70), accent=dict(n=(34, 40), rgb=(240, 120, 170), size=0.3),
                          regions=[R_RIVES, R_CHAMPS], **B_),
    "bruyere": dict(famille="buissons", style="mound", var=2, n=(4, 5), rad=(1.2, 1.7), lobe=(0.9, 1.2), squash=0.6,
                    trunk=(96, 70, 48), a=(74, 96, 62), b=(116, 140, 90), accent=dict(n=(44, 52), rgb=(154, 84, 168), size=0.22),
                    regions=[R_COL, R_COURONNE, R_SYLVE], **B_),
    "ajonc": dict(famille="buissons", style="ajonc", var=2, rad=(1.5, 1.9), spikes=(95, 110), flowers=(30, 40),
                  trunk=(90, 70, 50), a=(44, 82, 44), b=(88, 130, 56), accent=dict(rgb=(250, 208, 30)), regions=[R_RIVES, R_COL], **B_),
    "roseaux": dict(famille="buissons", style="reeds", var=2, n=(36, 40), rad=(1.4, 1.9), len=(5.4, 6.8), cattails=(6, 8),
                    trunk=(110, 90, 60), a=(96, 134, 62), b=(150, 180, 84), accent=dict(rgb=(110, 70, 44)),
                    regions=[R_RIVES, R_BRUME, R_CHAMPS, C_THO], **B_),
    "sous_bois": dict(famille="buissons", style="rosettes", var=2, rosettes=(10, 11), leaves=(6, 7), rad=(1.6, 2.2), leaf=(1.1, 1.5), flower_p=0.5,
                      trunk=(90, 70, 50), a=(44, 96, 48), b=(94, 150, 64), accent=dict(rgb=(250, 248, 240)),
                      regions=[R_SYLVE, R_BRUME, R_ANTIQUE, C_THO], **B_),
}


def build_bush(sid, seed):
    spec = BUSHES[sid]
    T = Tree(sid, spec, seed)
    T.trunk_data = None
    # les accents lisent spec["accent"]["rgb"] ; certains styles n'ont pas de dict complet
    STYLES[spec["style"]](T)
    return T


def main():
    only, no_render = trees.args()
    trees.PREVIEWS = trees.opt("--prev-dir", trees.PREVIEWS)
    os.makedirs(trees.PREVIEWS, exist_ok=True)
    modeles, items = [], []
    for sid, spec in BUSHES.items():
        if only and sid not in only:
            continue
        for seed in range(1, spec["var"] + 1):
            name = f"Buisson_{sid}_{seed:02d}"
            T = build_bush(sid, seed)
            tris = {k: p.tris() for k, p in T.parts.items() if not p.empty()}
            total = sum(tris.values())
            assert total <= BUSH_BUDGET, f"{name} : {total} triangles"
            box = T.bbox()
            colors = {k: list(p.rgb) for k, p in T.parts.items() if not p.empty()}
            if "--previews-only" not in sys.argv:
                reset()
                instantiate(T.parts, name)
                export_glb(os.path.join(OUT, name + ".glb"))
            modeles.append({"id": name, "categorie": "buisson", "fichier": name + ".glb", "espece": sid, "famille": spec["famille"],
                            "graine": seed, "regions": spec["regions"], "triangles": {"total": total, **tris}, "taille": box,
                            "couleurs_defaut": colors})
            print(f"{name:30s} {total:4d} tris  h={box['hauteur']:4.1f}  r={box['rayon_max']:4.1f}  {tris}")
            T2 = build_bush(sid, seed)
            items.append((T2.parts, f"{sid}_{seed:02d}"))
    tot = [m["triangles"]["total"] for m in modeles]
    if not only and "--previews-only" not in sys.argv:
        update_manifest("buisson", modeles, {"modeles": len(modeles), "types": len(BUSHES), "triangles_min": min(tot),
                                             "triangles_max": max(tot), "budget": BUSH_BUDGET})
    print(f"== {len(modeles)} buissons, triangles min {min(tot)} max {max(tot)}")
    if not no_render:
        render_grid(os.path.join(trees.PREVIEWS, "buissons.png"), items, cols=int(trees.opt("--cols", 7)), res=(2000, 1000))
        print("aperçu buissons", len(items))


if __name__ == "__main__":
    main()
