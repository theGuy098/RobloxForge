"""Archives Ensablées (donjon géant, Mer de Sable, 70 à 105) : 2 480 x 2 480 studs, cinq niveaux, 71 lieux.

sh tools/blender/file4.sh art/blender/batiments/archives_ensablees.py -- --rapide | --rendu vue1,vue2 | --final
Plan et données : archives_plan.py. Pièces : archives_structure, archives_puits, archives_mobilier*, archives_dehors.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import archives_base as B  # noqa: E402
from archives_base import bat, commun, plan, bpy  # noqa: E402
import archives_coques as C  # noqa: E402

try:
    import archives_meubles as Me
except ImportError:
    Me = None
try:
    import archives_dehors as Dh
except ImportError:
    Dh = None
import archives_vues as V  # noqa: E402


def construire():
    bat.point("Esplanade des Heures", 0, -1290, 0)
    for s in plan.SALLES:
        if not B.actif(s):
            continue
        B.COURANTE[0] = s
        if s == "puits":
            C.puits()
        elif s in plan.ESCALIERS:
            C.escalier(s)
        elif s in plan.VIS:
            if Me:
                Me.vis(s)
        elif s == "dernier_rayon":
            if Me:
                Me.arene(s)
        else:
            C.coque(s)
        if Me:
            Me.meubler(s)
    B.COURANTE[0] = "dehors"
    if Dh and B.actif("dehors"):
        Dh.dehors()


def bilan():
    n = sum(len(bat._meshes[p[0]]) for p in bat.placements)
    tri = sum(bat.triangles[p[0]] for p in bat.placements)
    lum = sum(len(bat.kits[p[0]].lumieres) for p in bat.placements)
    print(f"BILAN kits {len(bat.kits)} | poses {len(bat.placements)} | MeshParts {n} | triangles {tri / 1e6:.2f} M | collisions {len(bat.toutes_collisions())} | lumières {lum}")


def principal():
    o = commun.options()
    if o["rendu"]:
        B.ACTIVES = set()
        for v in o["rendu"]:
            B.ACTIVES |= set(V.VUES[v.split(":")[-1]][2])
        if "tout" in B.ACTIVES:
            B.ACTIVES = None
    if os.environ.get("SALLES"):
        B.ACTIVES = set(os.environ["SALLES"].split(","))
    construire()
    import archives_budget as G
    G.optimiser()
    B.decouper()
    B.fermer_normales()
    bat.construire()
    bilan()
    if o["rapide"]:
        poses = {}
        for p in bat.placements:
            poses[p[0]] = poses.get(p[0], 0) + 1
        print("KITS", " ".join(f"{a}:{poses.get(a, 0)}x{len(bat._meshes[a])}" for a in sorted(bat.kits)))
        print("PIECES", sorted(((poses[a] * len(bat._meshes[a]), a) for a in poses), reverse=True)[:28])
        print("TRIS", sorted(((poses[a] * bat.triangles[a] // 1000, a) for a in poses), reverse=True)[:28])
        print("LUMIERES", sorted(((poses[a] * len(bat.kits[a].lumieres), a) for a in poses if bat.kits[a].lumieres), reverse=True)[:20])
        for v in filter(None, os.environ.get("SONDES", "").split(";")):
            bat.point("sonde " + v, *map(float, v.split(",")))
            x, y, z = map(float, v.split(","))
            for nom, a, b, c, rot, e in bat.placements + [("(batiment)", 0, 0, 0, 0, 1)]:
                ra = math.radians(-rot)
                for ce, t, rz, pe in (bat.kits[nom].collisions if nom in bat.kits else bat.collisions):
                    dx, dy = x - a, y - b
                    lx, ly = (dx * math.cos(ra) - dy * math.sin(ra)) / e - ce[0], (dx * math.sin(ra) + dy * math.cos(ra)) / e - ce[1]
                    ux, uy = lx * math.cos(rz) + ly * math.sin(rz), -lx * math.sin(rz) + ly * math.cos(rz)
                    if abs(ux) < t[0] / 2 + 1 and abs(uy) < t[1] / 2 + 1 and not pe and c + ce[2] * e - t[2] * e / 2 < z + 5 and c + ce[2] * e + t[2] * e / 2 > z + 1:
                        print("BLOQUE", v, nom, (a, b, c, rot), ce, t)
        bat.tester_marche(marge=140)
        return
    if o["rendu"]:
        B.envers_invisible()
        V.rendre(o["rendu"])
    if os.environ.get("PLANCHE"):
        B.envers_invisible()
        V.planche()
    if o["final"]:
        import archives_livraison as L
        L.livrer()


principal()
