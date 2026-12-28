"""Archives Ensablées : tenir les plafonds sans toucher au dessin.

1. Pièces posées une seule fois dans une salle : réunies en une pièce « scene_<salle> » (moins de kits et de MeshParts).
2. Matières voisines réunies dans les pièces très posées (2 matières au-delà de 100 poses, 3 au-delà de 45).
3. Lampes trop serrées retirées ; les autres deviennent de petites pièces « feu ».
"""
import math

import archives_base as B
from archives_base import bat, bpy, bmesh, commun, Matrix, Vector

FAMILLES = [("Gres", "GresLisse", "GresSombre", "Strates", "Roche", "Dalle", "Ecrit", "Argile", "ArgileCrue", "Papier", "Os", "Corde", "Chair", "Sable", "Boue"),
            ("Faience", "Bleu", "EcritBleu", "Turquoise", "Ecailles", "TissuBleu", "VerreMer", "VerreVif"),
            ("Cuivre", "Laiton", "Patine", "Fer", "VerreSable"), ("Bois", "BoisClair", "BoisGris", "Planche", "Cuir", "Noir", "TissuRouge"),
            ("Ambre", "Flamme", "Jour"), ("RayonR", "RayonT"), ("Lin", "Papier", "Corde", "Os"), ("TissuBleu", "TissuRouge", "TapisR", "TapisB", "Cuir")]
GARDER = {"Verre", "Eau", "Rayon", "SableChute", "Vert"}


def _fondre(cible, source, m):
    me = bpy.data.meshes.new("fonte")
    source.to_mesh(me)
    me.transform(m)
    cible.from_mesh(me)
    bpy.data.meshes.remove(me)


def reunir():
    ou, salles = {}, {}
    for i, p in enumerate(bat.placements):
        ou.setdefault(p[0], []).append(i)
    for nom, ids in ou.items():
        if len(ids) <= 3 and len({B.LIEUX[i] for i in ids}) == 1 and B.LIEUX[ids[0]] != "dehors":   # dehors : trop étendu pour une scène
            salles.setdefault(B.LIEUX[ids[0]], []).extend(ids)
    oter = set()
    for s, ids in salles.items():
        # une scène reste sous 1 100 studs et garde ses pièces proches
        noms = {bat.placements[i][0] for i in ids}
        if len(noms) < 2:
            continue
        x = sum(bat.placements[i][1] for i in ids) / len(ids)
        y = sum(bat.placements[i][2] for i in ids) / len(ids)
        z = min(bat.placements[i][3] for i in ids)
        k = bat.kit(f"scene_{s}", "scenes")
        src = {n: bat.kits.pop(n) for n in noms}
        for i in ids:
            nom, a, b, c, rot, e = bat.placements[i]
            m = Matrix.Translation((a - x, b - y, c - z)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(e, 4)
            for cle, (bm, _) in src[nom].groups.items():
                _fondre(k.bm(cle), bm, m)
            for ce, t, rz, p in src[nom].collisions:
                k.collisions.append((tuple(m @ Vector(ce)), tuple(v * e for v in t), rz + math.radians(rot), p))
            for pos, rgb, por, inten in src[nom].lumieres:
                k.lumieres.append((tuple(m @ Vector(pos)), rgb, por, inten))
            oter.add(i)
        for q in src.values():
            for bm, _ in q.groups.values():
                bm.free()
        bat.placements.append((f"scene_{s}", x, y, z, 0.0, 1.0))
        B.LIEUX.append(s)
    bat.placements[:] = [p for i, p in enumerate(bat.placements) if i not in oter]
    B.LIEUX[:] = [p for i, p in enumerate(B.LIEUX) if i not in oter]


def matieres():
    compte = {}
    for p in bat.placements:
        compte[p[0]] = compte.get(p[0], 0) + 1
    for nom, k in bat.kits.items():
        n = compte.get(nom, 0)
        maxi = 2 if n > 100 else 3 if n > 45 else 4 if n > 20 else 6 if n > 8 else 10
        while len(k.groups) > maxi:
            aires = {c: sum(f.calc_area() for f in bm.faces) for c, (bm, _) in k.groups.items()}
            choix = []
            for a in aires:
                for b in aires:
                    if a == b or aires[a] > aires[b] or a in GARDER or b in GARDER:
                        continue
                    memes = any(a in f and b in f for f in FAMILLES)
                    ca, cb = bat.materiaux[a]["rgb"], bat.materiaux[b]["rgb"]
                    d = math.dist(ca, cb) + (0 if memes else 260) + (900 if "Neon" in (bat.materiaux[a]["roblox"], bat.materiaux[b]["roblox"]) and not memes else 0)
                    choix.append(((aires[a] ** .5) * (d + 12), a, b))
            if not choix:
                break
            _, a, b = min(choix)
            _fondre(k.bm(b), k.groups[a][0], Matrix())
            k.groups.pop(a)[0].free()


def lumieres(maxi=680):
    pts = []
    for i, (nom, x, y, z, rot, e) in enumerate(bat.placements):
        k = bat.kits[nom]
        c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        for p, rgb, por, inten in k.lumieres:
            pts.append((por * inten ** .5, x + (p[0] * c - p[1] * s) * e, y + (p[0] * s + p[1] * c) * e, z + p[2] * e, rgb, por, inten, B.LIEUX[i]))
    if not pts:
        return
    for k in bat.kits.values():
        k.lumieres = []
    pts.sort(key=lambda p: -p[0])
    d, garde = 86.0, pts
    while True:
        grille, garde = {}, []
        for p in pts:
            g = tuple(int(v // d) for v in p[1:4])
            if any((p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2 + (2 * (p[3] - q[3])) ** 2 < d * d and p[7] == q[7]
                   for a in (-1, 0, 1) for b in (-1, 0, 1) for h in (-1, 0, 1) for q in grille.get((g[0] + a, g[1] + b, g[2] + h), ())):
                continue
            grille.setdefault(g, []).append(p)
            garde.append(p)
        if len(garde) <= maxi:
            break
        d += 3
    genres = {"feu_vif": ((255, 176, 96), 60, 2.0), "feu_doux": ((255, 196, 124), 52, 1.4), "feu_jour": ((255, 234, 194), 60, 2.8), "feu_braise": ((255, 130, 58), 60, 2.4), "feu_eau": ((160, 224, 214), 54, 1.5)}
    noms = {}
    for _, x, y, z, rgb, por, inten, s in garde:
        g = min(genres, key=lambda n: math.dist(genres[n][0], rgb) + 14 * abs(genres[n][2] - inten))
        if g not in noms:
            k = bat.kit(g, "feux")
            B.bille(k, "Ambre" if g != "feu_eau" else "VerreVif", (0, 0, 0), .3, 6)
            k.lumiere((0, 0, 0), *genres[g])
            noms[g] = 1
        bat.poser(g, x, y, z)
        B.LIEUX.append(s)
    print(f"LUMIERES {len(pts)} -> {len(garde)}, écart {d:.0f}")


def optimiser():
    reunir()
    matieres()
    lumieres()
