"""Repères de villes : le Mât des Rubans (Selvent, place du Serment) et la Halle des Échos (Auréval, Grand Marché).

    sh tools/blender/file4.sh art/blender/carte/reperes_villes.py -- [--only a,b]        GLB, LOD1, LOD2 et manifeste
    sh tools/blender/file4.sh art/blender/carte/reperes_villes.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- reperes_villes
    python3 art/blender/carte/reperes_villes.py --controle                              passages et essai de marche

S'appuie sur brechemoulin_outils.py et hautepine_parcours.py (lus, jamais modifiés). Les vues relisent les GLB exportés.
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
RACINE = os.path.abspath(os.path.join(ICI, "..", "..", ".."))
DOMAINE = "reperes_villes"
SORTIE = os.path.join(RACINE, "art", "export", "carte", DOMAINE)
APERCU = os.path.join(RACINE, "art", "preview", "carte", DOMAINE + ".png")
BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/reperes_villes"
TAU = math.tau


# ================================================================================================ contrôle à pied (sans Blender)
def controle():
    import numpy as np
    import hautepine_parcours as H
    outils = {"__file__": os.path.join(ICI, "brechemoulin_controle.py"), "__name__": "bm"}  # fonctions de brechemoulin_controle, sans son main()
    src = open(os.path.join(ICI, "brechemoulin_controle.py"), encoding="utf-8").read().rsplit("\nmain()", 1)[0]
    exec(compile(src, "bm", "exec"), outils)
    lire, echantillons, distance, repere = (outils[k] for k in ("lire", "echantillons", "distance", "repere"))
    M = {e["nom"]: e for e in json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}
    fautes = 0
    for groupe in ("halle_des_echos", "mat_des_rubans"):
        noms = [n for n in M if n.startswith(groupe)]
        boites, pts, ouvs, B = [], {}, [], []
        for n in noms:
            boites += [repere(b) for b in M[n]["collisions"]]
            B += H.boites(M[n])
            pts.update(M[n].get("points", {}))
            ouvs += M[n].get("ouvertures", [])
        err = []
        for p in ouvs:                                  # 6 x 9 libres sur toute l'épaisseur
            a = math.radians(p["rot_z"])
            q = np.stack(np.meshgrid(np.linspace(-3, 3, 13), np.linspace(-2.5, 4.5, 15), np.linspace(.8, 9, 17), indexing="ij"), -1).reshape(-1, 3)
            Q = np.array(p["position"]) + q @ np.array([[math.cos(a), math.sin(a), 0], [-math.sin(a), math.cos(a), 0], [0, 0, 1]])
            k = distance(Q, boites) < -.02
            if k.any():
                err.append(f"{p['nom']} bouchée vers {Q[k][0].round(1).tolist()}")
        marche = {k: v for k, v in pts.items() if not k.startswith(("lumiere", "cloche", "eau", "pivot", "haut"))}
        r = H.parcours(B, marche, marge=10)
        rates = [k for k, v in r.items() if not v]
        if rates:
            err.append(f"points non atteints {rates}")
        for n in noms:
            G = lire(os.path.join(SORTIE, M[n]["fichier"]))
            if "rubans_" in n or n.endswith("_toit"):
                continue
            P = np.concatenate([echantillons(t) for k, t in G.items() if k not in ("Toile", "Glow", "Glass", "Eau", "Banniere")])
            zmax = 9.0 if groupe == "mat_des_rubans" else 24.0
            P = P[(P[:, 2] > .8) & (P[:, 2] < zmax)]         # ce qu'un joueur peut toucher
            mou = distance(P, boites) > 1.2
            print(f"      {n:34s} non solide {mou.mean():.1%}")
        fautes += bool(err)
        print(f"{'ÉCHEC' if err else 'ok   '} {groupe} : {len(ouvs)} passages 6x9, points atteints {len(r) - len(rates)}/{len(r)} {' ; '.join(err)}")
    for n, e in M.items():
        t = {k: v for k, v in e["triangles"].items() if k != "total"}
        if len(t) > 8 or max(t.values()) > 10000:
            fautes += 1
            print("ÉCHEC", n, t)
    o = sum(os.path.getsize(os.path.join(SORTIE, f)) for f in os.listdir(SORTIE)) / 1e6
    print(f"erreurs : {fautes} ; domaine {o:.1f} Mo")
    sys.exit(1 if fautes else 0)


if "--controle" in sys.argv:
    controle()

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
B.DOMAINE = O.DOMAINE = DOMAINE
B.SORTIE = O.SORTIE = SORTIE
B.BROUILLON = O.BROUILLON = BROUILLON
O.MOUSSE, O.HUMIDE = (150, 156, 118), (176, 170, 150)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp = B.lerp
MODELES = []


def modele(nom, type_, notes, teint, **plus):
    B.FERMES.add(nom)

    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, teint=teint, plus=plus))
        return fn
    return deco


def teintes(couleurs, pieces, defaut, matieres):
    """Chaque clé du socle reçoit une couleur et une pièce connues (six à huit pièces par fichier)."""
    r = {}
    for k in set(O.MATIERES) | set(couleurs) | set(pieces):
        rgb = couleurs.get(k) or O.MATIERES.get(k, ((200, 180, 150),))[0]
        r[k] = (tuple(rgb), pieces.get(k, defaut))
    r.update(_matieres=matieres, _mousse=0.0, _usure=.8, _ao=.5)
    return r


def pol(a, r, z=0.0):
    return Vector((r * math.cos(a), r * math.sin(a), z))


def disque(m, cle, r, z0, z1, n=16, x=0.0, y=0.0):
    m.tour(cle, [(r, z0), (r, z1)], n, x, y, 0)


# ================================================================================================ MÂT DES RUBANS
RUBANS = dict(RubanRouge=(196, 48, 40), RubanSafran=(226, 166, 46), RubanIndigo=(58, 88, 150), RubanEcru=(238, 226, 196),
              RubanTurquoise=(62, 150, 146), RubanPrune=(132, 68, 108))
POIDS = (.36, .18, .16, .13, .11, .06)
SELVENT = dict(Tronc=(142, 100, 66), TroncB=(120, 82, 56), Bois=(150, 104, 66), BoisB=(178, 132, 84), BoisN=(92, 66, 50),
               Fer=(84, 80, 78), Or=(214, 166, 80), Corde=(206, 180, 128), Feutre=(228, 214, 186), Noir=(72, 62, 58), Cuir=(138, 88, 56),
               Pierre=(190, 170, 136), PierreB=(172, 150, 122), Terre=(176, 108, 72), Pain=(206, 148, 80), Cuivre=(188, 112, 66),
               Glow=(255, 184, 92), Paille=(214, 182, 112), WoodB=(170, 122, 80), Wood=(120, 84, 58), Trim=(84, 80, 78), ClothB=(206, 186, 148),
               AccentB=(176, 84, 66), **RUBANS)
_MAT = dict(Mat=("Wood", "bois"), Charpente=("Wood", "poutre"), Fer=("Metal", "metal_martele"), Corde=("Fabric", None), Toile=("Fabric", None),
            Or=("Metal", "metal_brosse"), Pierre=("Sandstone", "pierre_lisse"), Bois=("Wood", "bois"), Objets=("SmoothPlastic", None),
            Glow=("Neon", None), **{k: ("Fabric", None) for k in RUBANS})
TS_MAT = teintes(SELVENT, dict(Tronc="Mat", TroncB="Mat", Bois="Charpente", BoisB="Charpente", BoisN="Charpente", Fer="Fer", Trim="Fer",
                               Corde="Corde", Or="Or", Feutre="Toile", Noir="Toile", **{k: "Toile" for k in RUBANS}), "Charpente", _MAT)
TS_PIED = teintes(SELVENT, dict(Pierre="Pierre", PierreB="Pierre", StoneB="Pierre", Bois="Bois", BoisB="Bois", BoisN="Bois", Wood="Bois",
                                WoodB="Bois", Fer="Fer", Trim="Fer", Corde="Corde", Paille="Corde", Feutre="Toile", Noir="Toile", Cuir="Toile",
                                Cloth="Toile", ClothB="Toile", AccentB="Toile", Glow="Glow", Or="Or", **{k: "Toile" for k in RUBANS}), "Objets", _MAT)
TS_RUB = teintes(SELVENT, {k: k for k in RUBANS}, "RubanEcru", _MAT)

FUTS = ((7.5, 73, 2.45, 12, .95), (65, 122, 1.6, 8, .82), (116, 160, 1.05, 5, .72), (153, 186, 0.0, 1, .85))
COURONNES = ((70, 9.5, 8, 15, 120, 1.0), (107, 12.0, 14, 25, 150, 1.15), (146, 13.0, 22, 35, 180, 1.3), (176, 8.5, 26, 46, 130, 1.4))
PIEUX = [math.radians(a) for a in (0, 60, 120, 180, 240, 300)]       # la face avant (-Y) reste libre
R_PIEU = 20.6


def ruban(m, cle, p, L, w, a, vent, phase, k, evase=0.0):
    """Ruban : section en triangle aplati (fermé, visible des deux côtés), qui ondule et part vers +X."""
    P = []
    for i in range(k + 1):
        t = i / k
        o = Vector(p) + pol(a - math.pi / 2, evase * L * t) + Vector((vent * L * t ** 1.5 + math.sin(phase + t * 4.2) * .05 * L * t,
                                math.cos(phase * 1.7 + t * 3.3) * .045 * L * t, -L * t * (1 - .3 * vent * t)))
        an = a + math.sin(phase) * .9                      # largeur fixe en direction : chaque bande reste plane, sans envers
        s = Vector((math.cos(an), math.sin(an), 0))
        n = Vector((-s.y, s.x, 0))
        lg = w * (1.0 if 0 < i < k else .55 if i == 0 else .72) * (1 + .12 * math.sin(phase + 9 * t))
        P += [tuple(o - s * lg / 2), tuple(o + s * lg / 2), tuple(o + n * .14)]
    F = [(i * 3 + j, i * 3 + (j + 1) % 3, i * 3 + 3 + (j + 1) % 3, i * 3 + 3 + j) for i in range(k) for j in range(3)]
    m.ajoute(cle, P, F + [(2, 1, 0), (3 * k, 3 * k + 1, 3 * k + 2)])


def rubans(m, couronnes):
    cles = list(RUBANS)
    for z, R, l0, l1, n, w in couronnes:
        nb = round(n * (1, .42, .09)[m.lod])
        for i in range(nb):
            a = TAU * i / nb * 7.0 + m.u(-.1, .1) if m.lod == 0 else TAU * i / nb + m.u(-.15, .15)
            r = R * m.rng.choice((1.0, 1.0, 1.0, .66, .36)) if m.lod < 2 else R
            cle = m.rng.choices(cles, POIDS)[0] if m.lod < 2 else cles[i % 6 if i % 6 < 4 else 0]
            ruban(m, cle, pol(a, r, z - .3 - m.u(0, 1.2)), m.u(l0, l1), w * m.u(.8, 1.3) * (1, 1.9, 4.2)[m.lod], a + math.pi / 2,
                  m.u(.04, .16), m.u(0, TAU), (5, 3, 2)[m.lod], .17 * r / R)
        m.point(f"pivot_couronne_{int(z)}", 0, 0, z)


modele("mat_des_rubans_rubans_bas", "rubans", "Rubans des deux couronnes basses. Une pièce par couleur : les faire osciller autour de l'axe du mât, "
       "chacune avec sa phase (pivots pivot_couronne_*). Vent vers +X.", TS_RUB)(lambda m: rubans(m, COURONNES[:2]))
modele("mat_des_rubans_rubans_haut", "rubans", "Grands rubans du sommet (jusqu'à 58 studs). Même animation, plus ample.", TS_RUB)(
    lambda m: rubans(m, COURONNES[2:]))


def troncs(m):
    if m.lod == 2:                                     # trois fûts pleins suffisent au loin
        for z0, z1, r in ((6, 70, 3.5), (68, 120, 2.5), (118, 186, 1.5)):
            m.cyl("Tronc", (0, 0, z0), (0, 0, z1), r, r * .82, 10)
        for z, r in ((20, 3.6), (45, 3.5), (72, 3.6), (95, 2.6), (122, 2.4), (156, 1.7)):
            m.tour("Fer", [(r, z), (r + .2, z + 1.2)], 10)
        return
    for k, (z0, z1, R, n, r) in enumerate(FUTS):
        if n > 1:
            m.cyl("TroncB", (0, 0, z0), (0, 0, z1 - 2), R * .82, R * .7, 8)
        for i in range(n):
            a = TAU * (i + .5 * k) / n
            zz = z1 - (m.u(0, 2.6) if n > 1 else 0)
            zs = [z0, lerp(z0, zz, .34), lerp(z0, zz, .67), zz - .9, zz]
            rr = [r, r * .97, r * .93, r * .88, r * .45]
            C = [pol(a, R * (1 - .06 * j), zs[j]) + Vector((m.u(-.1, .1), m.u(-.1, .1), 0)) for j in range(5)]
            s = 8 if not m.lod else 4
            P = [tuple(c + pol(TAU * q / s + i, q_r)) for c, q_r in zip(C, rr) for q in range(s)]
            F = [(j * s + q, j * s + (q + 1) % s, (j + 1) * s + (q + 1) % s, (j + 1) * s + q) for j in range(4) for q in range(s)]
            m.ajoute("Tronc" if i % 3 else "TroncB", P, F + [tuple(range(s))[::-1], tuple(range(4 * s, 5 * s))])
        h = R + r
        z = z0 + 3.5
        i = 0
        while z < z1 - 3:
            m.tour("Fer", [(h - .12, z), (h + .14, z + .12), (h + .14, z + .88), (h - .12, z + 1.0)], 14 if not m.lod else 8)
            if not m.lod:
                for q in range(6):
                    a = TAU * q / 6 + i * .5
                    m.bc("Fer", (h + .24) * math.cos(a), (h + .24) * math.sin(a), z + .5, .36, .36, .46, math.degrees(a))
                if i % 2:                              # liure de corde entre deux cercles
                    for q in range(4):
                        m.anneau("Corde", (0, 0, z + 3.4 + q * .42), h + .03, .2, 12, 3)
                elif z < z1 - 10:
                    m.tour("Feutre" if i % 4 else "RubanRouge", [(h - .1, z + 3), (h + .1, z + 3.2), (h + .1, z + 4.8), (h - .1, z + 5)], 14)
            z, i = z + 8.5, i + 1


def couronne(m, z, R, rf):
    """Roue de bois portée par des jambes de force, d'où pendent les rubans."""
    nb = 8
    n = (32, 16, 10)[m.lod]
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        m.poutre("Bois", tuple(pol(a, R, z)), tuple(pol(b + .02, R, z)), .9 if m.lod < 2 else 1.4, .8 if m.lod < 2 else 1.3)
    if m.lod == 2:
        return
    for i in range(nb):
        a = TAU * i / nb
        m.poutre("BoisB", tuple(pol(a, rf * .5, z)), tuple(pol(a, R + 1.0, z + .1)), .6, .6)
        m.poutre("BoisN", tuple(pol(a, rf * .8, z - R * .7)), tuple(pol(a, R * .82, z - .3)), .5, .5)
        m.cyl("Corde", pol(a, R, z + .3), pol(a, rf * .7, z + R * .95), .13, n=3)
        if not m.lod:
            m.tour("Or", [(.12, -.2), (.55, .2), (.5, .9), (.1, 1.25)], 6, *pol(a, R + 1.05, z - .1))
            m.anneau("RubanRouge", tuple(pol(a, R * .7, z)), .55, .16, 8, 3, "Z")
    if not m.lod:
        for k in (.66, .36):
            for i in range(16):
                m.cyl("Corde", pol(TAU * i / 16, R * k, z), pol(TAU * (i + 1) / 16, R * k, z), .11, n=3)


def pieu(m, a):
    """Pieu incliné vers l'extérieur, cerclé, calé par des pierres."""
    haut, pied = pol(a, R_PIEU + .35, 3.4), pol(a, R_PIEU - .55, -2.8)
    m.cyl("BoisN", pied, haut, .62, .55, 8)
    m.cyl("BoisB", haut, haut + (haut - pied).normalized() * .5, .55, .25, 8)
    with m.a(*pol(a, R_PIEU, 0), math.degrees(a)):
        if not m.lod:
            for z in (1.6, 2.1):
                m.anneau("Corde", (.1, 0, z), .66, .17, 10, 3)
            m.tour("Fer", [(.66, 2.55), (.74, 2.7), (.66, 3.0)], 10, .15)
            for i in range(5):
                q = TAU * i / 5 + .4
                m.pierre("Pierre", (1.0 * math.cos(q), 1.0 * math.sin(q), .25), (.9, .8, .7), m.u(0, 90))
        m.col((0, 0, 1.8), (1.4, 1.4, 3.6))


@modele("mat_des_rubans", "repere", "Mât démontable : douze troncs cerclés, quatre fûts, quatre couronnes, six haubans sur pieux. "
        "Poser avec mat_des_rubans_pied et les deux fichiers de rubans au même point.", TS_MAT, hauteur=190)
def mat(m):
    troncs(m)
    for z, R, *_ in COURONNES:
        rf = next(f[2] + f[4] for f in FUTS if f[0] <= z <= f[1])
        couronne(m, z, R, rf)
    for a in PIEUX:                                    # deux haubans par pieu
        ancre = pol(a, R_PIEU + .2, 2.9)
        for zh, rh in ((113, 2.3), (157, 1.6)):
            haut = pol(a, rh, zh)
            m.cyl("Corde", ancre, haut, (.24, .3, .5)[m.lod], n=3 if m.lod else 5)
            if not m.lod:
                d = haut - ancre
                for i in range(1, 9):                  # fanions noués le long du hauban
                    p = ancre + d * (i / 9.5 + (zh > 120) * .04)
                    ruban(m, list(RUBANS)[(i + int(zh)) % 5], p, m.u(2.2, 4.0), .8, a + 1.6, .2, m.u(0, 6), 3)
                q = ancre.lerp(haut, 3.0 / d.z)
                m.cyl("BoisB", q, ancre.lerp(haut, 4.6 / d.z), .42, n=8)        # ridoir de bois
        pieu(m, a)
        p0, p1 = pol(a, R_PIEU + .2, 2.9), pol(a, R_PIEU + .2, 2.9).lerp(pol(a, 2.3, 113), 9.0 / 113)
        m.col_rampe(tuple(p0), tuple(p1), .7, .7)
    # tête : mâture fine, cercles croisés dorés et flamme de tissu
    m.cyl("Tronc", (0, 0, 184), (0, 0, 188.3), .5, .25, 6)
    m.anneau("Or", (0, 0, 184.6), 2.2, .28 if m.lod < 2 else .5, 16, 4, "Y")
    m.anneau("Or", (0, 0, 184.6), 2.2, .28 if m.lod < 2 else .5, 16, 4, "X")
    m.tour("Or", [(.25, 187.6), (.9, 188.3), (.6, 189.2), (.08, 190)], 8)
    for i in range(6 if m.lod < 2 else 3):
        a = TAU * i / (6 if m.lod < 2 else 3)
        ruban(m, "RubanRouge" if i % 2 == 0 else "RubanSafran", pol(a, 2.2, 184.6), m.u(17, 26), 1.3 * (1, 1.6, 3)[m.lod], a, .3, a * 2, (6, 3, 2)[m.lod])
    m.col((0, 0, 40), (5.6, 5.6, 66)), m.col((0, 0, 40), (5.6, 5.6, 66), 45)


@modele("mat_des_rubans_pied", "socle", "Deux marches de grès, tambour de bois sculpté, offrandes et lisses à rubans. Devant : -Y, libre.", TS_PIED)
def pied(m):
    n = (22, 14, 8)[m.lod]
    for r0, r1, z, z0 in ((0.5, 11.5, .9, -3.0), (0.4, 8.6, 1.8, .7)):
        m.anneau_plat("Pierre", r0, r1 - 1.2, z0, z - .03, n=max(8, n - 6))
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n - (.008 if m.lod < 2 else 0)
            q = [pol(a, r1 - 1.25), pol(a, r1 + m.u(-.1, .1)), pol(b, r1 + m.u(-.1, .1)), pol(b, r1 - 1.25)]
            zz = z + m.u(-.03, .02)
            m.hexa("Pierre" if i % 3 else "PierreB", [(p.x, p.y, z0) for p in q], [(p.x, p.y, zz) for p in q])
        m.col_disque(r1 - .1, z0, z)
    # tambour : douze potelets torses, panneaux à roues et chevrons
    disque(m, "BoisN", 5.0, 1.7, 8.0, 12)
    for z0, z1, r in ((1.75, 2.7, 5.75), (7.4, 8.2, 5.8), (8.2, 8.7, 5.2)):
        m.tour("BoisB" if z0 > 8 else "Bois", [(r - .3, z0), (r, z0 + .2), (r, z1 - .2), (r - .35, z1)], 12 if m.lod < 2 else 8)
    m.col_disque(5.7, 1.5, 8.7)
    for i in range(12 if m.lod < 2 else 6):
        a = TAU * (i + .5) / (12 if m.lod < 2 else 6)
        with m.a(*pol(a, 5.45, 0), math.degrees(a)):
            m.tour("BoisB", [(.45, 2.7), (.3, 3.2), (.52, 3.9), (.3, 4.6), (.52, 5.3), (.3, 6.0), (.52, 6.7), (.34, 7.1), (.5, 7.45)], 8)
            if not m.lod:
                m.tour("Or", [(.5, 8.65), (.55, 8.9), (.3, 9.25), (.05, 9.4)], 8, -.6)
        if m.lod == 2:
            continue
        with m.a(*pol(TAU * i / 12, 5.12, 0), math.degrees(TAU * i / 12)):   # +X local = vers le dehors
            m.bc("Bois", 0, 0, 5.05, .24, 1.9, 4.4)
            if i % 2:
                m.anneau("BoisB", (.2, 0, 5.1), .85, .17, 14, 4, "X")
                m.anneau("Or", (.24, 0, 5.1), .25, .12, 8, 4, "X")
                for q in range(8):
                    an = TAU * q / 8
                    m.poutre("BoisB", (.2, .22 * math.cos(an), 5.1 + .22 * math.sin(an)), (.2, .85 * math.cos(an), 5.1 + .85 * math.sin(an)), .13)
            else:
                for j in range(4):
                    z = 3.3 + j * .95
                    for s in (-1, 1):
                        m.poutre("BoisB" if j % 2 else "RubanRouge", (.18, 0, z + .55), (.18, s * .82, z), .2)
    for i in range(8):                                  # collier de coins qui cale le mât
        a = TAU * i / 8
        with m.a(*pol(a, 4.0, 8.6), math.degrees(a)):
            m.hexa("BoisB", [(-.5, -.6, 0), (1.0, -.6, 0), (1.0, .6, 0), (-.5, .6, 0)], [(-.5, -.45, 2.2), (-.1, -.45, 2.2), (-.1, .45, 2.2), (-.5, .45, 2.2)])
    if m.lod < 2:
        offrandes(m)
    # lisses à rubans : deux côtés et l'arrière
    for a0, a1 in ((-25, 45), (60, 120), (135, 205)):
        K = 5
        P = [pol(math.radians(lerp(a0, a1, i / K)), 15.0) for i in range(K + 1)]
        for i, p in enumerate(P):
            m.cyl("Bois", (p.x, p.y, -2), (p.x, p.y, 3.8), .32, .26, 6)
        for a, b in zip(P, P[1:]):
            m.poutre("BoisB", (a.x, a.y, 3.45), (b.x, b.y, 3.45), .3, .34)
            c, d = (a + b) / 2, b - a
            m.col((c.x, c.y, 1.8), (d.length + .4, .6, 3.6), math.degrees(math.atan2(d.y, d.x)))
            for j in range(7 if not m.lod else (3 if m.lod == 1 else 0)):
                q = a.lerp(b, (j + .5) / (7 if not m.lod else 3))
                ruban(m, m.rng.choices(list(RUBANS), POIDS)[0], (q.x, q.y, 3.4), m.u(1.2, 2.9), .55 * (1 + m.lod), math.atan2(d.y, d.x), .1, m.u(0, 6), 3)
    for nom, p in (("approche", (0, -18, 0)), ("marche", (0, -10.6, .9)), ("toucher", (0, -7.0, 1.8)), ("offrande_est", (10.4, 0, .9)),
                   ("derriere", (0, 10.4, .9)), ("lisse_ouest", (-13, -3, 0))):
        m.point(nom, *p)
    for i, a in enumerate((225, 315)):
        p = pol(math.radians(a), 9.9, 1.0)
        m.lumiere(p.x, p.y, 2.6, 18, 1.0)
        m.point(f"lumiere_{i}", p.x, p.y, 2.6)


def selle(m, x, y, z, rz, cle="Cuir"):
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Bois", (s * .8, 0, 0), (0, 0, 1.3), .25), m.poutre(cle, (s * .75, -.7, .3), (0, -.55, 1.45), .2, 1.3)
        m.poutre("Bois", (0, -.9, 1.3), (0, .9, 1.3), .3)
        m.tube(cle, [(0, -1.0, 2.0), (0, -.4, 1.55), (0, .4, 1.55), (0, 1.0, 1.95)], .38, 6)
        m.tour("RubanRouge", [(.62, 1.35), (.66, 1.5)], 8)


def offrandes(m):
    """Au pied : bols, jarres, pains, sacs, selles, cairns, veilleuses. Le passage de devant reste libre."""
    for i, a in enumerate(range(0, 360, 15)):
        if 240 <= a <= 300:
            continue
        r, z = (6.75, 1.8) if i % 2 else (9.7, .9)
        x, y = r * math.cos(math.radians(a)), r * math.sin(math.radians(a))
        g = i % 8
        if g == 0:
            m.cruche(x, y, z, 1.5, "Terre"), m.bol(x + .9, y + .4, z, .45), m.bougie(x - .8, y - .3, z, .8, "Feutre")
        elif g == 1:
            m.panier(x, y, z, "Pain", .9)
            m.col((x, y, z + .5), (1.4, 1.4, 1.0))
        elif g == 2:
            selle(m, x, y, z, a)
            m.col((x, y, z + 1.0), (1.8, 2.0, 2.0), a)
        elif g == 3:
            for k, s in enumerate((1.3, 1.0, .75, .5)):
                m.pierre("PierreB" if k % 2 else "Pierre", (x, y, z + .3 + k * .5), (s, s * .9, .55), m.u(0, 90))
            m.col((x, y, z + 1.0), (1.2, 1.2, 2.0))
        elif g == 4:
            m.sac(x, y, z, .7), m.sac(x + .7, y - .5, z, .55)
            m.col((x + .3, y - .2, z + .7), (1.6, 1.6, 1.4))
        elif g == 5:
            for k, cle in enumerate(("Feutre", "RubanRouge", "Noir", "RubanSafran")):
                m.bc(cle, x, y, z + .2 + k * .3, 1.7 - k * .12, 1.1, .3, a + k * 6)
        elif g == 6:
            m.cyl("Cuivre", (x, y, z), (x, y, z + .5), .5, .65, 10), m.pierre("Terre", (x, y, z + .6), (.9, .9, .4), 20)
            m.cruche(x + .9, y, z, 1.0, "Cuivre")
        else:
            m.tour("Bois", [(.5, z), (.75, z + .5), (.62, z + 1.3)], 10, x, y)
            m.tour("Feutre", [(.68, z + 1.3), (.66, z + 1.45)], 10, x, y)
            m.anneau("Corde", (x, y, z + .5), .77, .09, 10, 3), m.col((x, y, z + .7), (1.4, 1.4, 1.4))
    for a in (225, 315):                                 # lanternes posées, basses
        p = pol(math.radians(a), 9.9, .9)
        m.tour("Fer", [(.55, 0), (.6, .25)], 8, *p)
        m.tour("Glow", [(.38, .25), (.52, .8), (.36, 1.45)], 8, *p)
        for i in range(4):
            q = pol(TAU * i / 4 + .4, .55)
            m.poutre("Fer", tuple(p + q + Vector((0, 0, .2))), tuple(p + q * .9 + Vector((0, 0, 1.55))), .1)
        m.tour("Fer", [(.7, 1.45), (.35, 1.85), (.08, 2.15)], 8, *p)
        m.col((p.x, p.y, 2.0), (1.2, 1.2, 2.2))


# ================================================================================================ HALLE DES ÉCHOS
AUREVAL = dict(Stone=(222, 212, 190), StoneB=(238, 232, 216), StoneC=(204, 192, 170), StoneD=(212, 204, 188), Dalle=(196, 186, 168),
               DalleB=(178, 168, 154), Wall=(234, 226, 206), WallB=(240, 233, 215), Roof=(84, 112, 152), RoofB=(68, 92, 132), Ardoise=(98, 124, 158),
               Wood=(116, 82, 58), WoodB=(172, 130, 86), Sol=(160, 120, 80), Trim=(76, 82, 84), Vert=(108, 140, 122), Or=(222, 176, 82),
               Bleu=(46, 76, 146), Glass=(255, 212, 140), Glow=(255, 190, 104), Eau=(92, 158, 174),
               Cloth=(232, 222, 196), ToileB=(52, 84, 150), ToileR=(172, 68, 56), ToileV=(72, 128, 100), ToileO=(214, 152, 56), Cuir=(132, 86, 54),
               Pomme=(188, 56, 44), Orange=(232, 138, 40), Vertf=(112, 154, 62), Prunef=(112, 66, 118), Pain=(204, 144, 76), Fromage=(236, 196, 96),
               Poisson=(150, 176, 190), Terre=(180, 108, 70), Email=(70, 130, 150), Fleur=(214, 102, 128), Foliage=(96, 132, 70), Paille=(212, 180, 112),
               Cuivre=(190, 116, 70), Papier=(240, 222, 180), Etain=(170, 176, 182), Ombre=(72, 68, 72))
_MH = dict(Pierre=("Limestone", "pierre_taille"), Moulure=("Limestone", "pierre_lisse"), Taille=("Limestone", "pierre_lisse"), Dallage=("Limestone", "pierre_lisse"),
           Bois=("Wood", "bois"), Charpente=("Wood", "poutre"), Plancher=("WoodPlanks", "parquet"), Fer=("Metal", "metal_martele"),
           Or=("Metal", "metal_brosse"), Glass=("Glass", None), Glow=("Neon", None), Banniere=("Fabric", None), Toile=("Fabric", None), Sacs=("Fabric", None), Planches=("WoodPlanks", "parquet"), Bronze=("Metal", "metal_martele"),
           Denrees=("SmoothPlastic", None), Objets=("SmoothPlastic", None), Ardoise=("Slate", "torchis"), ArdoiseN=("Slate", "torchis"),
           Eau=("Glass", None))
_communs = dict(Trim="Fer", Vert="Fer", Or="Or", Glass="Glass", Glow="Glow")
TH = teintes(AUREVAL, dict(_communs, Stone="Pierre", StoneC="Pierre", Wall="Pierre", WallB="Pierre", StoneB="Taille", StoneD="Moulure", Ombre="Moulure",
                           Dalle="Dallage", DalleB="Dallage", Wood="Charpente", WoodB="Plancher", Sol="Plancher", Bleu="Banniere"), "Pierre", _MH)
TH_TOIT = teintes(AUREVAL, dict(_communs, Roof="Ardoise", RoofB="ArdoiseN", Ardoise="Ardoise", Stone="Pierre", StoneB="Pierre", StoneC="Pierre",
                                Wood="Charpente", WoodB="Charpente", Trim="Charpente", Vert="Charpente"), "Charpente", _MH)
_toiles = ("Cloth", "ToileB", "ToileR", "ToileV", "ToileO", "Cuir", "Paille", "AccentB", "ClothB")
_vivres = ("Pomme", "Orange", "Vertf", "Prunef", "Pain", "Fromage", "Poisson", "Foliage", "FoliageB", "Fleur", "Papier")
TH_ETALS = teintes(AUREVAL, dict(Wood="Bois", WoodB="Planches", Sol="Planches", Trim="Fer", Etain="Fer", Cuivre="Objets", Terre="Objets", Email="Objets",
                                 Glow="Glow", Glass="Glow", Stone="Objets", StoneB="Objets", **{**{k: "Toile" for k in _toiles}, **{k: "Sacs" for k in ("Cloth", "Cuir", "Paille")}},
                                 **{k: "Denrees" for k in _vivres}), "Objets", _MH)
TH_DECOR = teintes(AUREVAL, dict({**_communs, "Vert": "Bronze"}, Stone="Pierre", StoneB="Pierre", StoneC="Pierre", Eau="Eau", Wood="Charpente", Bleu="Banniere", 
                                 Papier="Glow", Foliage="Banniere", Fleur="Banniere"), "Pierre", _MH)

X, Y, T, G = 45.0, 30.0, 2.0, 15.0            # demi-longueur, demi-profondeur, mur, sol de la galerie
HE, HF, PENTE = 30.0, 52.0, 22.0 / 30.0       # égout, faîtage
PILES_L = (-45, -33, -21, -9, 9, 21, 33, 45)
PILES_P = (-30, -18, -6, 6, 18, 30)
COLONNES = [(x, s * 19) for x in (-34, -21, -9, 9, 21, 34) for s in (-1, 1)] + [(x, y) for x in (-34, 34) for y in (-6, 6)]
MARCHES = ((-16, -34), (16, 34))              # pied et tête des deux escaliers (x), à y = 13


def cotes(m):
    """(repère, demi-longueur intérieure au mur, baies) pour les quatre faces."""
    L = [(a + 1.3 if a > -45 else a + 2.6, b - 1.3 if b < 45 else b - 2.6) for a, b in zip(PILES_L, PILES_L[1:])]
    P = [(a + 1.3 if a > -30 else a + 2.5, b - 1.3 if b < 30 else b - 2.5) for a, b in zip(PILES_P, PILES_P[1:])]
    return (((0, -Y, 0), X, L, PILES_L), ((0, Y, 180), X, L, PILES_L), ((X, 0, 90), Y - T, P, PILES_P), ((-X, 0, -90), Y - T, P, PILES_P))


@modele("halle_des_echos", "batiment", "Halle ouverte sur ses quatre côtés, galerie à 15 studs, deux escaliers. Poser avec _toit, _etals et _decor "
        "au même point.", TH)
def halle(m):
    lod = m.lod
    # dallage et perron
    if lod:
        m.bx("Dalle", -X - 1, -Y - 1, -3, 2 * X + 2, 2 * Y + 2, 3.6)
    else:
        m.bx("DalleB", -X - .5, -Y - .5, -3, 2 * X + 1, 2 * Y + 1, 3.45)
        nx, ny = 20, 13
        for i in range(nx):
            for j in range(ny):
                w, d = 2 * X / nx, 2 * Y / ny
                anneau = 7.5 < math.hypot(-X + (i + .5) * w, -Y + (j + .5) * d) < 14
                m.bx("DalleB" if (i + j) % 2 and not anneau else ("StoneC" if anneau else "Dalle"), -X + i * w + .04, -Y + j * d + .04, .4, w - .08, d - .08, .2)
    m.col((0, 0, -1.2), (2 * X + 1, 2 * Y + 1, 3.6))
    for s in (-1, 1):                                  # marche basse tout autour
        m.bx("StoneD", -X - 1.8, s * Y + (0 if s > 0 else -1.8) - s * .2, -3, 2 * X + 3.6, 1.8, 3.3)
        m.col((0, s * (Y + .8), -1.35), (2 * X + 3.6, 1.8, 3.3))
        m.bx("StoneD", s * X + (0 if s > 0 else -1.8) - s * .2, -Y + .2, -3, 1.8, 2 * Y - .4, 3.3)
        m.col((s * (X + .8), 0, -1.35), (1.8, 2 * Y - .4, 3.3))
    ouvertures = []
    for k, ((ox, oy, rz), d, baies, piles) in enumerate(cotes(m)):
        with m.a(ox, oy, 0, rz):
            bas = [(a, b, 0, 13.5) for a, b in baies]
            haut = [(a + .4, b - .4, G, 26.5) for a, b in baies]
            m.mur("Stone", -d, d, 0, G, T, bas, "Wall", g=.02, pas=30)
            m.mur("Stone", -d, d, G, HE, T, haut, "Wall", g=.02, pas=30)
            for j, (a, b) in enumerate(baies):
                m.arc(a, b, 10, T, "StoneB", "Stone", n=11, ep=1.0, s=.22, fleche=3.5)
                m.arc(a + .4, b - .4, 23, T, "StoneB", "Stone", n=9, ep=.8, s=.18, fleche=3.5)
                if lod < 2:                            # garde-corps de pierre de l'étage
                    m.bx("StoneB", a + .4, .25, G + 3.2, b - a - .8, 1.1, .45)
                    m.bx("StoneB", a + .4, .25, G, b - a - .8, 1.1, .4)
                    nb = int((b - a - .8) / (2.2 if not lod else 3.4))
                    for i in range(nb):
                        m.tour("StoneD", [(.26, G + .4), (.46, G + 1.2), (.18, G + 2.6), (.3, G + 3.2)], 4 if lod else 5, a + .4 + (b - a - .8) * (i + .5) / nb, .8)
                else:
                    m.bx("StoneB", a + .4, .3, G, b - a - .8, 1.0, 3.5)
                    m.bx("Ombre", a, -.12, .6, b - a, .12, 11.6), m.bx("Ombre", a + .4, -.12, G + 3.5, b - a - .8, .12, 7.0)
                m.col(((a + b) / 2, .8, G + 1.8), (b - a, 1.2, 3.6))
                if k < 2 and j == len(baies) // 2 or k >= 2 and j == 2:
                    c = m.T @ Vector(((a + b) / 2, T / 2, .6))
                    ouvertures.append(dict(nom=("entree_sud", "entree_nord", "entree_est", "entree_ouest")[k], position=[round(v, 2) for v in c],
                                           rot_z=rz, largeur=round(b - a, 2), hauteur=10.0))
            for x in piles:
                if abs(x) > d:
                    continue
                if lod < 2:                            # contreforts : socle, pilastre, chapiteaux, pinacle
                    m.biseau("StoneD", (x, -.25, 1.3), (2.9, 1.2, 2.6), .25)
                    m.biseau("StoneB", (x, -.3, 6.0), (1.7, .9, 6.8), .18)
                    m.biseau("StoneB", (x, -.45, 9.8), (2.5, 1.3, .8), .2)
                    m.biseau("StoneB", (x, -.3, 22.4), (1.3, .9, 14.4), .18)
                    m.col((x, -.3, 4.0), (2.9, 1.3, 8.0))
                else:
                    m.bx("StoneB", x - .8, -.6, 0, 1.6, .8, HE)
                if not lod:
                    m.appareil(x - 1.2, x + 1.2, 10.4, 14.0, (), .5, 1.2)
                    if k == 0 or x in (-21, 21, -6, 6):  # bannières bleues à l'éclair d'or
                        m.bx("Bleu", x - 1.0, -.95, 17.0, 2.0, .16, 10.5)
                        m.plaque("Bleu", [(x - 1, 17.02), (x - 1, 15.6), (x, 16.6), (x + 1, 15.6), (x + 1, 17.02)], .16, Matrix.Translation((0, -.87, 0)))
                        m.cyl("Or", (x - 1.35, -.95, 27.7), (x + 1.35, -.95, 27.7), .18, n=6)
                        z = 26.6
                        for i in range(5):
                            m.poutre("Or", (x + (.45 if i % 2 else -.45), -1.08, z), (x + (-.45 if i % 2 else .45), -1.08, z - 1.7), .12, .26)
                            z -= 1.7
            if not lod:
                for a, b in zip(piles, piles[1:]):
                    m.appareil(max(a + 1.3, -d), min(b - 1.3, d), 27.2, 29.2, (), .4, 1.0)
            for z, h, sail in ((14.2, 1.0, .9), (29.3, 1.2, 1.1)):       # corniches
                e = d + (sail if k < 2 else 0)
                m.bx("StoneB", -e, -sail, z, 2 * e, sail + .3, h * .55)
                m.bx("StoneD", -e, -sail * .55, z - h * .45, 2 * e, sail * .55 + .2, h * .45)
    m.ouvertures = ouvertures
    # colonnes : fût de pierre sous la galerie, poteau de chêne au-dessus
    for x, y in COLONNES:
        n = 8 if not lod else 6
        m.tour("StoneD", [(1.5, .5), (1.5, 1.2), (1.05, 1.7)], n, x, y)
        m.tour("StoneB", [(1.0, 1.6), (.86, 11.6)], n, x, y)
        m.tour("StoneD", [(.9, 11.5), (1.45, 12.4), (1.45, 13.4)], n, x, y)
        m.col((x, y, 7.2), (2.0, 2.0, 14.4))
        if lod < 2:
            m.bc("Wood", x, y, 22.5, 1.1, 1.1, 15.0)
            m.col((x, y, 22), (1.1, 1.1, 14))
            for ax, ay in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if abs(x + ax * 4) < X - T and abs(y + ay * 4) < Y - T:
                    m.poutre("Wood", (x + ax * .5, y + ay * .5, 11.3), (x + ax * 3.4, y + ay * 3.4, 13.6), .55, .6, arc=0)
    # galerie
    for x0, x1, y0, y1, axe in ((-X + T, X - T, -Y + T, -19, "Y"), (-X + T, X - T, 19, Y - T, "Y"), (-X + T, -34, -19, 19, "Y"), (34, X - T, -19, 19, "Y")):
        if lod:
            m.bx("Sol", x0, y0, G - 1, x1 - x0, y1 - y0, 1.0)
            m.col(((x0 + x1) / 2, (y0 + y1) / 2, G - .5), (x1 - x0, y1 - y0, 1.0))
        else:
            m.plafond(x0, x1, y0, y1, G, 3.2 if x1 - x0 > 20 else 3.0, .8, axe)
            for i in range(int((y1 - y0) / 1.5)):      # joints des planches
                m.bx("WoodB", x0, y0 + i * 1.5 + .05, G - .02, x1 - x0, 1.4, .06)
    for s in (-1, 1):                                  # poutres de rive
        m.poutre("Wood", (-34, s * 19, 14.1), (34, s * 19, 14.1), .9, 1.1)
        m.poutre("Wood", (s * 34, -19, 14.1), (s * 34, 19, 14.1), .9, 1.1)
    if lod < 2:
        for s in (-1, 1):
            m.garde_corps((-33.6, s * 19), (33.6, s * 19), 3.6, G)
            for a, b in ((-19, 9.6), (16.4, 19)):
                m.garde_corps((s * 34, a), (s * 34, b), 3.6, G)
    # escaliers
    for (x0, x1) in MARCHES:
        if lod == 2:
            m.poutre("Sol", (x0, 13, 0), (x1, 13, G - .3), 6.0, 1.0)
            continue
        m.escalier((x0, 13, .6), (x1, 13, G), 6.0, 15, (-1, 1), "Sol")
        for s in (-1, 1):
            m.col_rampe((x0, 13 + s * 2.95, 3.9), (x1, 13 + s * 2.95, G + 3.4), .35, 3.0)
        for s in (-1, 1):                              # pilastres de départ à boule de laiton
            m.bc("Wood", x0, 13 + s * 2.9, 2.6, .9, .9, 4.6)
            m.tour("Or", [(.2, 4.9), (.55, 5.3), (.45, 5.8), (.08, 6.1)], 8, x0, 13 + s * 2.9)
            m.col((x0, 13 + s * 2.9, 2.6), (.9, .9, 4.6))
    for nom, p in (("entree_sud", (0, -35, 0)), ("entree_nord", (0, 35, 0)), ("entree_est", (51, 0, 0)), ("entree_ouest", (-51, 0, 0)),
                   ("fontaine", (0, -11, .6)), ("allee_ouest", (-27, 0, .6)), ("allee_est", (27, 0, .6)), ("sous_galerie", (-21, -23.5, .6)),
                   ("pied_escalier_ouest", (-13.5, 13, .6)), ("pied_escalier_est", (13.5, 13, .6)), ("galerie_ouest", (-39, 13, G)),
                   ("galerie_est", (39, 13, G)), ("galerie_sud", (0, -23, G)), ("galerie_nord", (0, 23, G)), ("balcon_sud_est", (39, -23, G)),
                   ("balcon_nord_ouest", (-36, 22, G))):
        m.point(nom, *p)


def rosace(m, r, z, y, t):
    """Rose vitrée sans symbole : anneaux de pierre, rayons et verre chaud (repère du mur, des deux côtés)."""
    for yy, s in ((y - .25, -1), (y + t + .25, 1)):
        m.tube("Glass", [(0, yy - s * .3, z), (0, yy - s * .05, z)], r - .2, 16 if not m.lod else 8)
        m.anneau("StoneB", (0, yy, z), r, .55, 20 if not m.lod else 10, 5, "Y")
        m.anneau("StoneB", (0, yy, z), r * .36, .3, 12, 4, "Y")
        for i in range(8 if m.lod < 2 else 0):
            a = TAU * i / 8
            m.poutre("StoneB", (r * .36 * math.cos(a), yy, z + r * .36 * math.sin(a)), (r * math.cos(a), yy, z + r * math.sin(a)), .38)


def zt(y):
    """Dessous du toit à la distance y de l'axe."""
    return HE + (Y - abs(y)) * PENTE


@modele("halle_des_echos_toit", "toit", "Toit d'ardoise bleue, pignons à roses, fronton à horloge, lanterneau, tourelles et charpente à grands arcs. "
        "Fermé : aucun ciel visible de l'intérieur.", TH_TOIT)
def toit(m):
    lod = m.lod
    deb = 2.4
    zb = HE - deb * PENTE
    for s, cle, cle2 in ((-1, "Roof", "Roof"), (1, "RoofB", "RoofB")):
        a, b = (s * X * 1.0 + s * 1.6, s * (Y + deb), zb), (-s * X - s * 1.6, s * (Y + deb), zb)
        m.versant(a, b, (-s * X - s * 1.6, 0, HF), (s * X + s * 1.6, 0, HF), 3.1, 3.0, .28, "Wood", cle, cle2, 0, .45, "bardeau")
    m.faite((-X - 1.7, 0, HF + .7), (X + 1.7, 0, HF + .7), 1.0, "Roof")
    for s in (-1, 1):                                  # pignons et roses
        with m.a(s * X, 0, 0, 90 * s):
            m.pignon("Stone", -Y, Y, HE - .1, HF + .1, T)
            rosace(m, 6.0, 39, 0, T)
            if lod < 2:
                for q in (-1, 1):
                    a, b = Vector((q * (Y + 1), .4, HE - .2)), Vector((0, .4, HF + 1.6))
                    m.poutre("StoneB", tuple(a), tuple(b), 1.4, 1.0)
                m.tour("Or", [(.3, HF + 2), (.9, HF + 2.9), (.45, HF + 3.8), (.08, HF + 5.6)], 8, 0, .6)
    # fronton sud : horloge et toit transversal
    with m.a(0, -Y - .6, 0, 0):
        m.pignon("Stone", -11, 11, HE - .1, 47, 1.6)
        for q in (-1, 1):
            m.poutre("StoneB", (q * 12, .2, 30.2), (0, .2, 48), 1.3, 1.0)
        m.tube("StoneB", [(0, -.15, 37.5), (0, .1, 37.5)], 5.0, 16 if not lod else 8)
        m.tube("Glass", [(0, -.35, 37.5), (0, -.1, 37.5)], 4.2, 16 if not lod else 8)
        m.anneau("Or", (0, -.4, 37.5), 4.35, .32, 24 if not lod else 10, 4, "Y")
        if lod < 2:
            for i in range(12):
                a = TAU * i / 12
                m.poutre("Trim", (3.1 * math.cos(a), -.5, 37.5 + 3.1 * math.sin(a)), (3.8 * math.cos(a), -.5, 37.5 + 3.8 * math.sin(a)), .25)
            m.poutre("Trim", (0, -.6, 37.5), (1.9, -.6, 39.0), .4, .3), m.poutre("Trim", (0, -.62, 37.5), (-.6, -.62, 40.7), .3, .22)
        m.tour("Or", [(.3, 48), (.8, 48.8), (.4, 49.6), (.06, 51.4)], 8, 0, .5)
    for s in (-1, 1):
        a, b = (s * 12.4, -Y - .9, HE + .2), (s * 12.4, -Y + 2.2, HE + .2)
        r0, r1 = (0, -Y - .9, 47.8), (0, -6.0, 47.8)
        if s < 0:
            m.versant(b, a, r0, r1, 3.1, 3.0, .28, "Wood", "Roof", "Roof", 0, .4, "bardeau")
        else:
            m.versant(a, b, r1, r0, 3.1, 3.0, .28, "Wood", "Roof", "Roof", 0, .4, "bardeau")
    m.faite((0, -Y - 1.0, 48.5), (0, -7.0, 48.5), .7, "Roof")
    # lanterneau de faîte : clos, vitré, coupole d'ardoise et anneaux dorés
    for s in (-1, 1):                                  # socle qui chevauche le faîte : rien ne descend sous la toiture
        bas = [(-9, 0, HF + .3), (9, 0, HF + .3), (9, s * 5, zt(5) + .6), (-9, s * 5, zt(5) + .6)]
        haut = [(x, y, 53.2) for x, y, _ in bas]
        m.hexa("Stone", bas[::s], haut[::s])
    m.bx("StoneB", -9.6, -5.6, 57.4, 19.2, 11.2, 1.0)
    m.bx("Glass", -8.4, -4.4, 53.2, 16.8, 8.8, 4.2)
    for x in (-8.6, -5.2, -1.8, 1.8, 5.2, 8.6):
        for y in (-4.6, 4.6):
            m.bc("StoneB", x, y, 55.3, .8, .8, 4.3)
    for y in (-1.6, 1.6):
        for x in (-8.6, 8.6):
            m.bc("StoneB", x, y, 55.3, .7, .7, 4.3)
    B_, H_ = [(-10.2, -6.2, 58.4), (10.2, -6.2, 58.4), (10.2, 6.2, 58.4), (-10.2, 6.2, 58.4)], [(-4, -.3, 64.5), (4, -.3, 64.5), (4, .3, 64.5), (-4, .3, 64.5)]
    m.hexa("Roof", B_, H_)
    if not lod:
        for p, q in zip(B_, H_):
            m.faite(p, q, .45, "RoofB")
        m.faite((-4.2, 0, 64.6), (4.2, 0, 64.6), .5, "RoofB")
    m.cyl("Or", (0, 0, 64), (0, 0, 71), .35, n=6)
    for axe in "XY":
        m.anneau("Or", (0, 0, 68.3), 2.0, .25, 16, 4, axe)
    m.tour("Or", [(.2, 70.4), (.8, 71.2), (.08, 72.6)], 8)
    # tourelles d'angle en encorbellement
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (X + .4), sy * (Y + .4)
            n = 8 if lod < 2 else 6
            m.tour("Stone", [(.6, 17), (1.6, 19.5), (3.3, 22.5), (3.5, 23)], n, x, y)
            m.tour("Stone", [(3.1, 22.9), (3.0, 37)], n, x, y)
            for z in (29.6, 36.2):
                m.tour("StoneB", [(3.05, z), (3.6, z + .4), (3.6, z + .9), (3.05, z + 1.3)], n, x, y)
            if lod < 2:
                for i in range(4):
                    a = TAU * i / 4 + TAU / 8 * (lod == 0)
                    with m.a(x, y, 0, math.degrees(a)):
                        m.bx("Glass", 2.6, -.55, 31.6, .5, 1.1, 3.2), m.bc("StoneB", 3.0, 0, 35.1, .5, 1.7, .5), m.bc("StoneB", 3.0, 0, 31.4, .6, 1.6, .4)
            if lod:
                m.tour("Roof", [(4.2, 37.3), (.1, 49)], n, x, y)
            else:
                m.tour("Roof", [(4.3, 37.2), (3.0, 39.2), (1.6, 44), (.1, 49.5)], 12, x, y)
                for z, r in ((38.4, 3.6), (41, 2.6), (44, 1.62)):
                    m.tour("RoofB", [(r, z - .2), (r + .2, z), (r - .15, z + .35)], 12, x, y)
            m.tour("Or", [(.2, 49), (.55, 50), (.08, 52.5)], 8, x, y)
    if lod == 2:
        return
    # charpente : entraits retroussés, grands arcs, arbalétriers, pannes
    for x in (-34, -21, -9, 9, 21, 34):
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 19, 29.5), (x, s * 19, zt(19) + .1), 1.1, 1.1)
            m.poutre("Wood", (x, s * (Y - .3), HE - .2), (x, s * 18.6, HE - .2), .9, 1.1)
            m.poutre("Wood", (x, s * (Y - .5), HE - .1), (x, 0, HF - .45), .8, .9)
            K = 8 if not lod else 4
            P = []
            for i in range(K + 1):                     # quart d'arc du poteau à la clef
                a = math.pi / 2 * i / K
                P.append(Vector((x, s * (19 - .4) * math.cos(a), 24 + 21.5 * math.sin(a))))
            for p, q in zip(P, P[1:]):
                m.poutre("Wood", tuple(p), tuple(q + (q - p).normalized() * .15), .75, 1.1)
            for i in (2, 4, 6) if not lod else ():     # potelets entre l'arc et l'arbalétrier
                p = P[i]
                m.poutre("Wood", tuple(p), (x, p.y, zt(p.y) - .3), .45)
        m.poutre("Wood", (x, -11.2, 44), (x, 11.2, 44), .8, 1.0)
        m.poutre("Wood", (x, 0, 44), (x, 0, HF - .2), .8, .8)
        if not lod:
            m.tour("Or", [(.1, 42.3), (.6, 43), (.35, 43.6)], 8, x, 0)
    for y in (-24, -15, -7, 0, 7, 15, 24):
        m.poutre("Wood", (-X + 1.2, y, zt(y) - .45), (X - 1.2, y, zt(y) - .45), .7, .8)
    if not lod:
        for s in (-1, 1):                              # croix de contreventement
            for x0, x1 in zip((-34, -21, -9, 9, 21), (-21, -9, 9, 21, 34)):
                m.poutre("Wood", (x0, s * 19, 30.6), (x1, s * 19, zt(19) - 1), .4)
                m.poutre("Wood", (x1, s * 19, 30.6), (x0, s * 19, zt(19) - 1), .4)


# ------------------------------------------------------------------------------------------------ étals
def boules(m, cle, x, y, z, w, d, r=.34):
    """Tas de fruits : rangées qui montent en pyramide."""
    if m.lod:
        return m.bx(cle, x - w / 2, y - d / 2, z, w, d, r * 2.4)
    k = 0
    while w > r and d > r and k < 3:
        nx, ny = max(1, int(w / (2 * r))), max(1, int(d / (2 * r)))
        for i in range(nx):
            for j in range(ny):
                c = (x - w / 2 + (i + .5) * w / nx + m.u(-.05, .05), y - d / 2 + (j + .5) * d / ny, z + r * .85 + k * r * 1.35)
                e = r * m.u(.85, 1.1)
                P = [(c[0] + e, c[1], c[2]), (c[0] - e, c[1], c[2]), (c[0], c[1] + e, c[2]), (c[0], c[1] - e, c[2]), (c[0], c[1], c[2] + e), (c[0], c[1], c[2] - e)]
                m.ajoute(cle, P, ((0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)))
        w, d, k = w - 2 * r, d - 2 * r, k + 1


def cagette(m, x, y, z, w, d, cle=None, r=.3):
    m.bx("WoodB", x - w / 2, y - d / 2, z, w, d, .15)
    for s in (-1, 1):
        m.bx("Wood", x - w / 2, y + s * d / 2 - .08, z, w, .16, .55)
        m.bx("Wood", x + s * w / 2 - .08, y - d / 2, z, .16, d, .55)
    if cle:
        boules(m, cle, x, y, z + .1, w - .25, d - .25, r)


def marchandise(m, genre, w, d, z):
    """Garnit le plateau (repère de l'étal, client vers -Y)."""
    cases = [(-w / 2 + w / 6 + i * w / 3, 0) for i in range(3)]
    if genre in ("fruits", "legumes"):
        for i, (x, y) in enumerate(cases):
            cle = (("Pomme", "Orange", "Prunef") if genre == "fruits" else ("Vertf", "Orange", "Fromage"))[i]
            cagette(m, x, y, z, w / 3 - .3, d - .5, cle, .34 if genre == "fruits" else .4)
    elif genre == "pain":
        for x, y in cases:
            cagette(m, x, y, z, w / 3 - .3, d - .6)
            for i in range(6):
                m.miche(x + (i % 3 - 1) * .65, y + (i // 3 - .5) * .9, z + .15, .34)
        for i in range(4):
            m.cyl("Pain", (-w / 2 + .6 + i * .3, d / 2 - .4, z + .2), (-w / 2 + .9 + i * .3, d / 2 - .1, z + 1.9), .14, n=6)
    elif genre == "poisson":
        m.bx("StoneB", -w / 2 + .15, -d / 2 + .15, z, w - .3, d - .3, .35)
        for i in range(12):
            x, y = -w / 2 + 1 + (i % 6) * (w - 2) / 5, -.6 + (i // 6) * 1.2
            m.tube("Poisson", [(x - .1, y - .55, z + .48), (x, y - .1, z + .55), (x + .1, y + .4, z + .5)], lambda t: .1 + .2 * math.sin(math.pi * min(.95, t + .1)), 6)
            m.plaque("Poisson", [(x + .1, z + .35), (x + .4, z + .7), (x - .2, z + .7)], .1, Matrix.Translation((0, y + .55, 0)))
    elif genre == "tissus":
        for i in range(9):
            x, k = -w / 2 + .8 + (i % 5) * (w - 1.6) / 4, i // 5
            cle = ("ToileB", "ToileR", "ToileV", "ToileO", "Cloth")[(i + k) % 5]
            m.cyl(cle, (x, -d / 2 + .3, z + .42 + k * .72), (x, d / 2 - .3, z + .42 + k * .72), .42, n=10)
            m.cyl("Wood", (x, -d / 2 + .1, z + .42 + k * .72), (x, d / 2 - .1, z + .42 + k * .72), .12, n=6)
        for i, cle in enumerate(("ToileR", "ToileO", "ToileB")):
            m.bx(cle, -w / 2 + .5 + i * 2.6, -d / 2 - .12, 1.2, 1.5, .14, z - 1.15)
    elif genre in ("poterie", "epices"):
        for i in range(6):
            x = -w / 2 + .75 + i * (w - 1.5) / 5
            if genre == "epices":
                m.sac(x, -.45, z, .5)
                m.tour(("Pomme", "Orange", "Vertf", "Fromage", "Prunef", "Pain")[i], [(.42, .5), (.3, .85), (.04, 1.1)], 8, x, -.45, z)
                m.tour("Email", [(.2, 0), (.34, .5), (.18, .85), (.24, 1.0)], 8, x, .7, z)
            else:
                m.cruche(x, -.4 if i % 2 else .5, z, 1.2 + .3 * (i % 3), ("Terre", "Email", "Cuivre")[i % 3])
                m.bol(x + .1, -.95 if i % 2 == 0 else .9, z, .42, ("Email", "Terre")[i % 2])
    elif genre == "fromage":
        for i in range(5):
            x = -w / 2 + 1 + i * (w - 2) / 4
            for k in range(1 + i % 3):
                m.tour("Fromage", [(.62, 0), (.7, .15), (.7, .4), (.6, .52)], 10, x, .2, z + k * .53)
        m.cruche(-w / 2 + .5, -.8, z, 1.1, "Etain")
    elif genre == "fleurs":
        for i in range(5):
            x, y = -w / 2 + 1 + i * (w - 2) / 4, (i % 2) * .7 - .35
            m.tour("Email" if i % 2 else "Terre", [(.42, 0), (.62, .9)], 8, x, y, z)
            for k in range(9 if not m.lod else 3):
                a, r = TAU * k / 9 * 2, .12 + .05 * k
                p = (x + r * math.cos(a), y + r * math.sin(a), z + 1.9 - k * .08)
                m.cyl("Foliage", (x, y, z + .7), p, .05, n=3)
                boules(m, ("Fleur", "Orange", "Papier", "Prunef")[i % 4], p[0], p[1], p[2] - .2, .42, .42, .23)
    elif genre == "outils":
        for i in range(5):
            x = -w / 2 + .9 + i * (w - 1.8) / 4
            m.poutre("WoodB", (x, -.8, z + .15), (x, .8, z + .15), .2)
            if i % 2:
                m.bc("Etain", x, .8, z + .2, 1.0, .35, .35)
            else:
                m.plaque("Etain", [(x - .15, z + .15), (x + .15, z + .15), (x + .6, z + .2), (x + .1, z + .26)], .5, Matrix.Translation((0, .85, 0)))
        for i in range(4):
            m.anneau("Trim", (-w / 2 + 1.2 + i * 1.6, -.9, z + .1), .4, .1, 10, 4)
    else:                                              # lanternes à vendre
        for i in range(5):
            x = -w / 2 + .9 + i * (w - 1.8) / 4
            y = (i % 2) * .8 - .4
            m.tour("Trim", [(.45, 0), (.45, .15)], 8, x, y, z), m.tour("Glow", [(.3, .15), (.45, .6), (.3, 1.05)], 8, x, y, z)
            m.tour("Trim", [(.5, 1.05), (.2, 1.4), (.06, 1.65)], 8, x, y, z)


GENRES = ("fruits", "pain", "tissus", "poterie", "legumes", "poisson", "epices", "fromage", "fleurs", "outils", "lanternes")


def etal(m, x, y, rz, genre, i, z=.6, auvent=True, w=8.0):
    """Étal : tréteaux, plateau, quatre montants, auvent de toile rayée à lambrequin."""
    with m.a(x, y, z, rz):
        d, h = 3.0, 2.7
        m.col((0, 0, h / 2 + .3), (w, d, h + .6))
        m.bx("WoodB", -w / 2, -d / 2, h, w, d, .3)
        for s in (-1, 1):
            for t in (-1, 1):
                m.bc("Wood", s * (w / 2 - .25), t * (d / 2 - .25), h / 2, .4, .4, h)
        if m.lod < 2:
            for k in range(8):                         # devanture de planches
                m.bx("Wood" if k % 2 else "WoodB", -w / 2 + .1 + k * (w - .2) / 8, -d / 2 - .02, .5, (w - .2) / 8 - .08, .16, h - .5)
            m.poutre("Wood", (-w / 2, -d / 2 + .2, 1.0), (w / 2, -d / 2 + .2, 1.0), .2)
            if m.lod:
                for k, cle in enumerate(("Pomme", "Pain", "ToileV")):
                    m.bx(cle, -w / 2 + .5 + k * (w - 1) / 3, -d / 2 + .4, h + .3, (w - 1) / 3 - .3, d - .9, .7)
            else:
                marchandise(m, genre, w - .3, d, h + .3)
            for k, (px, py) in enumerate(((-w / 2 + 1.2, d / 2 + .9), (w / 2 - 1.4, d / 2 + 1.0))):
                (m.tonneau if (i + k) % 2 else m.sac)(px, py, 0) if (i + k) % 3 else m.caisse(px, py, 0, (1.9, 1.6, 1.5), m.u(-20, 20))
                m.col((px, py, 1.3), (2.0, 1.8, 2.6))
        if not auvent:
            return
        toile = ("ToileB", "ToileR", "ToileV", "ToileO")[i % 4]
        for s in (-1, 1):
            m.bc("Wood", s * (w / 2 - .2), d / 2 - .1, 3.9, .3, .3, 7.8)
            m.bc("Wood", s * (w / 2 - .2), -d / 2 + .1, 3.4, .3, .3, 6.8)
            for t in (-1, 1):
                m.col((s * (w / 2 - .2), t * (d / 2 - .1), 3.6), (.35, .35, 7.2))
        n = 8
        for k in range(n):
            a, b = -w / 2 - .4 + k * (w + .8) / n, -w / 2 - .4 + (k + 1) * (w + .8) / n
            cle = toile if k % 2 else "Cloth"
            m.hexa(cle, [(a, -d / 2 - .8, 6.7), (b, -d / 2 - .8, 6.7), (b, d / 2 + .3, 7.75), (a, d / 2 + .3, 7.75)],
                   [(a, -d / 2 - .8, 6.86), (b, -d / 2 - .8, 6.86), (b, d / 2 + .3, 7.91), (a, d / 2 + .3, 7.91)])
            m.plaque(cle, [(a, 6.8), (a, 6.15), ((a + b) / 2, 5.75), (b, 6.15), (b, 6.8)], .1, Matrix.Translation((0, -d / 2 - .82, 0)))


ETALS = ([(x, -23.6, 180) for x in (-27, -15, 15, 27)] + [(x, 23.6, 0) for x in (-27, -15, 15, 27)]
         + [(38.6, y, 90) for y in (-12, 12)] + [(-38.6, y, -90) for y in (-12, 12)]
         + [(x, y, 0) for x in (-18.5, 18.5) for y in (-11.5, 1.0)] + [(x, -12.5, 0) for x in (-29, 29)])


@modele("halle_des_echos_etals", "mobilier", "Étals garnis du rez-de-chaussée, comptoirs et bancs de la galerie.", TH_ETALS)
def etals(m):
    for i, (x, y, rz) in enumerate(ETALS):
        nef = abs(x) < 32 and abs(y) < 18
        if m.lod == 2:
            with m.a(x, y, .6, rz):
                m.bx("WoodB", -4, -1.5, 0, 8, 3, 3.2)
                m.bx(("ToileB", "ToileR", "ToileV", "ToileO")[i % 4], -4.2, -2, 6.6, 8.4, 3.8, .6)
            continue
        etal(m, x, y, rz, GENRES[i % len(GENRES)], i, auvent=nef or i % 2 == 0)
        m.point(f"marchand_{i:02d}", *(Vector((x, y, .6)) + Matrix.Rotation(math.radians(rz), 3, "Z") @ Vector((0, 2.6, 0))))
    if m.lod == 2:
        return
    # galerie : comptoirs des courtiers, bancs, ballots et pots
    for k, (x, y, rz) in enumerate(((-24, -25.5, 180), (24, -25.5, 180), (-12, 25.5, 0), (12, 25.5, 0))):
        etal(m, x, y, rz, ("lanternes", "tissus", "poterie", "epices")[k], k + 1, G, False, 7.0)
    for x, y, rz in ((0, -26.3, 0), (0, 26.3, 180), (-41, 0, 90), (41, 0, -90), (-28, 26.3, 180), (28, -26.3, 0)):
        m.banc(x, y, 7, rz, True, G)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 39.5, sy * 24.5
            for k, (dx, dy) in enumerate(((0, 0), (-2.3 * sx, .2), (.1, -2.3 * sy))):
                (m.tonneau(x + dx, y + dy, G) if k == 0 else m.caisse(x + dx, y + dy, G, (2, 1.8, 1.6), m.u(-15, 15)) if k == 1 else m.sac(x + dx, y + dy, G, 1.1))
                m.col((x + dx, y + dy, G + 1.3), (2.1, 2.1, 2.6))
    for x, y in ((-31.5, -25.5), (31.5, 25.5), (-7, 26.3), (7, -26.3)):
        m.tour("Terre", [(.7, 0), (1.05, 1.5), (1.15, 1.7)], 10, x, y, G)
        m.col((x, y, G + 1), (2.0, 2.0, 2.0))
        for k in range(22 if not m.lod else 5):
            a = k * 2.4
            boules(m, "Foliage" if k % 5 else "Fleur", x + math.cos(a) * (.2 + k * .035), y + math.sin(a) * (.2 + k * .035), G + 1.6 + (22 - k) * .055, .7, .7, .36)


# ------------------------------------------------------------------------------------------------ fontaine-horloge et lumières
def lampe(m, x, y, z, chaine=0.0, e=1.0):
    """Lanterne à six pans suspendue à sa chaîne (z = bas)."""
    if chaine and m.lod < 2:
        m.cyl("Trim", (x, y, z + 2.2 * e), (x, y, z + 2.2 * e + chaine), .1, n=3)
    m.tour("Glow", [(.5 * e, .3 * e), (.68 * e, 1.0 * e), (.5 * e, 1.6 * e)], 6, x, y, z)
    if m.lod:
        return
    m.tour("Trim", [(.08, 0), (.55 * e, .2 * e), (.6 * e, .4 * e)], 6, x, y, z)
    m.tour("Vert", [(.85 * e, 1.55 * e), (.4 * e, 2.0 * e), (.1, 2.3 * e)], 6, x, y, z)
    for i in range(6):
        a = TAU * i / 6
        m.poutre("Trim", (x + .57 * e * math.cos(a), y + .57 * e * math.sin(a), z + .3 * e), (x + .7 * e * math.cos(a), y + .7 * e * math.sin(a), z + 1.55 * e), .1)


@modele("halle_des_echos_decor", "decor", "Fontaine-horloge centrale (sans chiffres), grands lustres, lanternes des galeries et des façades.", TH_DECOR)
def decor(m):
    lod = m.lod
    n = 8
    # bassin octogonal
    for i in range(n):
        a, b = TAU * (i + .5) / n, TAU * (i + 1.5) / n
        for r0, r1, z0, z1, cle in ((6.3, 7.4, .5, 2.4, "StoneB"), (6.0, 7.8, 2.4, 2.9, "StoneB"), (7.0, 8.0, .5, 1.0, "Stone")):
            q = [pol(a, r0), pol(a, r1), pol(b, r1), pol(b, r0)]
            m.hexa(cle, [(p.x, p.y, z0) for p in q], [(p.x, p.y, z1) for p in q])
        c = pol(TAU * (i + 1) / n, 7.0 * math.cos(math.pi / n))
        m.col((c.x, c.y, 1.7), (6.0, 1.4, 2.4), math.degrees(TAU * (i + 1) / n) + 90)
    disque(m, "Stone", 6.5, .4, 1.0, 8)
    disque(m, "Eau", 6.45, 1.0, 2.0, 16)
    # colonne, vasque et horloge à quatre faces
    m.tour("StoneB", [(2.4, .5), (2.4, 2.4), (1.3, 3.0), (1.0, 5.2), (1.2, 5.6)], 8)
    m.tour("StoneB", [(1.0, 5.4), (4.0, 6.3), (4.2, 6.9), (3.7, 6.9), (1.4, 6.6)], 16 if not lod else 8)
    disque(m, "Eau", 3.75, 6.55, 6.75, 16)
    m.tour("Stone", [(1.2, 6.5), (.9, 7.6), (.85, 10.6), (1.5, 11.0)], 8)
    m.col((0, 0, 9), (4.0, 4.0, 14))
    m.bc("StoneB", 0, 0, 13.0, 3.8, 3.8, 4.0)
    for z in (11.0, 15.2):
        m.bc("Stone", 0, 0, z, 4.6, 4.6, .5)
    for k in range(4):
        with m.a(0, 0, 0, 90 * k):
            m.tube("Glass", [(0, -2.05, 13.1), (0, -1.9, 13.1)], 1.5, 16 if not lod else 8)
            m.anneau("Or", (0, -2.08, 13.1), 1.6, .18, 20 if not lod else 8, 4, "Y")
            if not lod:
                for i in range(12):
                    a = TAU * i / 12
                    m.poutre("Trim", (1.1 * math.cos(a), -2.15, 13.1 + 1.1 * math.sin(a)), (1.38 * math.cos(a), -2.15, 13.1 + 1.38 * math.sin(a)), .12)
                m.poutre("Trim", (0, -2.2, 13.1), (.75, -2.2, 13.6), .18, .12), m.poutre("Trim", (0, -2.22, 13.1), (-.2, -2.22, 14.3), .14, .1)
            for i in range(3 if not lod else 0):       # jets : filets d'eau qui retombent dans le bassin
                a = math.radians(-20 - 25 * i)
                p = pol(a, 3.9, 6.8)
                m.tube("Eau", [tuple(p), tuple(p * 1.12 + Vector((0, 0, -1.2))), tuple(pol(a, 4.9, 2.0))], .14, 4)
    m.hexa("Roof" if "Roof" in m.mat and False else "Vert", [(-2.5, -2.5, 15.4), (2.5, -2.5, 15.4), (2.5, 2.5, 15.4), (-2.5, 2.5, 15.4)],
           [(-.4, -.4, 17.6), (.4, -.4, 17.6), (.4, .4, 17.6), (-.4, .4, 17.6)])
    m.cyl("Or", (0, 0, 17.4), (0, 0, 20.6), .2, n=6)
    for axe in "XY":
        m.anneau("Or", (0, 0, 19.3), 1.25, .14, 14, 4, axe)
    m.tour("Or", [(.1, 20.3), (.45, 20.8), (.06, 21.6)], 8)
    # lustres à couronne, pendus aux entraits
    for x in (-21, 0, 21):
        z = 27.0 if x else 30.0
        sommet = 44.0 if x else HF - .6
        R = 4.2
        m.anneau("Trim", (x, 0, z), R, .28, 24 if not lod else 10, 4)
        m.anneau("Or", (x, 0, z + .45), R, .14, 24 if not lod else 10, 3)
        m.cyl("Trim", (x, 0, z + 5), (x, 0, sommet), .14, n=4)
        for i in range(8 if lod < 2 else 4):
            a = TAU * i / (8 if lod < 2 else 4)
            p = pol(a, R)
            if lod < 2 and i % 2 == 0:
                m.cyl("Trim", (x + p.x, p.y, z), (x, 0, z + 5), .08, n=3)
            lampe(m, x + p.x, p.y, z - 2.3, .1, .9)
        m.lumiere(x, 0, z - 2, 40, 1.3)
    # lanternes sous galerie, sur les poteaux et aux façades
    k = 0
    for x in (-39, -27, -15, 15, 27, 39):
        for s in (-1, 1):
            lampe(m, x, s * 22.0, 9.8, 2.2)
            if k % 2 == 0:
                m.lumiere(x, s * 22.0, 10.5, 22, 1.0)
            k += 1
    for x in (-39, 39):
        lampe(m, x, 0, 9.8, 2.2)
        m.lumiere(x, 0, 10.5, 22, 1.0)
    for x, y in ((-21, -19), (21, -19), (-21, 19), (21, 19), (-9, -19), (9, 19), (-9, 19), (9, -19)):
        s = -1 if y > 0 else 1
        m.poutre("Trim", (x, y, 23.4), (x, y + s * 2.0, 23.4), .22)
        lampe(m, x, y + s * 2.0, 20.4, .8, .8)
    for (ox, oy, rz), d, baies, piles in cotes(m):
        with m.a(ox, oy, 0, rz):
            for x in piles:
                if abs(x) < d and lod < 2:
                    m.poutre("Trim", (x, -.6, 12.6), (x, -2.2, 12.6), .25), m.poutre("Trim", (x, -.6, 11.2), (x, -1.9, 12.5), .18)
                    lampe(m, x, -2.1, 9.7, .7, .9)
    for p in ((-21, -36), (21, -36), (0, -36)):
        m.lumiere(p[0] * .75, -33, 11, 24, .9)
    m.point("lumiere_centre", 0, 0, 20), m.point("cloche_echos", 0, 0, 19.3)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and not any(nom.startswith(s) for s in seuls):
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(r["teint"]), f, prof=3.0)
        couleurs = {p: m.mailles[p][3] for p in tri}
        mn, mx = bo
        tot = sum(tri.values())
        e = dict(nom=nom, type=r["type"], fichier=nom + ".glb", facade="-Y", visitable=nom.startswith("halle"),
                 triangles=dict(total=tot, **tri), taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
                 couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
                 textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, notes=r["notes"])
        e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
        e["points"], e["lumieres"], e["portes"] = m.points, m.lumieres, []
        if getattr(m, "ouvertures", None):
            e["ouvertures"] = m.ouvertures
        e.update(r["plus"])
        e["lod"] = []
        for lod in (1, 2):
            fl = f"{nom}_LOD{lod}.glb"
            _, tl, _ = B.exporter(nom, r["fn"], dict(r["teint"]), os.path.join(SORTIE, fl), lod, None, couleurs, prof=3.0)
            e["lod"].append(dict(fichier=fl, triangles=sum(tl.values())))
        anciens[nom] = e
        print(f"MODELE {nom:28s} {tot:6d} tri LOD {[x['triangles'] for x in e['lod']]} {os.path.getsize(f) // 1024:4d} Ko {e['taille']} z={mn[2]:.1f}..{mx[2]:.1f} "
              f"{tri} {len(m.collisions)} col ouverts={m.ouverts}{'' if max(tri.values()) <= 10000 and len(tri) <= 8 else '  HORS BUDGET'}", flush=True)
        d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). z = 0 au sol ; socle 3 studs dessous.",
                 angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
                 couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Glow et Glass sont des Neon.",
                 assemblages=dict(mat_des_rubans=[q["nom"] for q in MODELES if q["nom"].startswith("mat_")],
                                  halle_des_echos=[q["nom"] for q in MODELES if q["nom"].startswith("halle_")], note="Tous au même point, même orientation."),
                 modeles=[anciens[q["nom"]] for q in MODELES if q["nom"] in anciens])
        with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as fm:
            json.dump(d, fm, indent=1, ensure_ascii=False)


# ================================================================================================ rendus
def poser(d, nom, lod=0, M=None, lampes=True):
    e = d[nom]
    M = M or Matrix.Identity(4)
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + (f"_LOD{lod}" if lod else "") + ".glb"))
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            o.data.color_attributes[0].name = "Color"
            o.data.materials.clear()
            tex = e["textures"].get(p)
            cle = "Glow" if p == "Glow" else "Glass" if p == "Glass" else p
            o.data.materials.append(O.matiere_blender(cle, (tuple(e["couleurs_defaut"].get(p, (200, 200, 200))), e["matieres"].get(p, "Fabric"),
                                                            tex[3:] if tex else None), False, True))
        if not o.parent:
            o.matrix_world = M @ o.matrix_world
    if lampes:
        O.lampes([(M @ Vector(l["position"]), l) for l in e.get("lumieres", [])], k=.9, maxi=30)


def temoin(x, y, z=0.0):
    m = O.Modele("temoin", {"_ao": 0, "AccentB": (196, 60, 48)})
    m.tour("AccentB", [(.5, 0), (.75, 1.6), (.95, 3.4), (.55, 3.9), (.35, 4.0), (.6, 4.3), (.62, 5.0), (.3, 5.5)], 12, 0, 0, 0)
    m.finir()
    O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


MAT = ("mat_des_rubans", "mat_des_rubans_pied", "mat_des_rubans_rubans_bas", "mat_des_rubans_rubans_haut")
HALLE = ("halle_des_echos", "halle_des_echos_toit", "halle_des_echos_etals", "halle_des_echos_decor")
STEPPE, PAVE = (190, 168, 110), (150, 146, 128)


def scene(noms, cam, cible, foc, gens=(), lod=0, sol=PAVE, expo=0.0):
    def f(d):
        for n in noms:
            poser(d, n, lod)
        for p in gens:
            temoin(*p)
        return cam, cible, foc, sol, expo
    return f


def loin(d):
    """Vu à 1 500 studs : complet, LOD1, LOD2 côte à côte."""
    for i, lod in enumerate((0, 1, 2)):
        for n in MAT:
            poser(d, n, lod, Matrix.Translation(((i - 1) * 90, 0, 0)), False)
    return (0, -1500, 40), (0, 0, 95), 190, STEPPE, 0.0


def lod_halle(d):
    for i, lod in enumerate((1, 2)):
        for n in HALLE:
            poser(d, n, lod, Matrix.Translation(((i * 2 - 1) * 62, 0, 0)), False)
    return (-40, -290, 130), (0, 0, 18), 60, PAVE, 0.0


CASES = [
    scene(MAT, (150, -245, 90), (0, 0, 94), 40, ((0, -14, 0),), sol=STEPPE),                                   # 0 entier
    scene(MAT, (-4, -34, 10), (0, 0, 7), 33, ((-4, -10.5, .9), (8, -13, 0)), sol=STEPPE),                      # 1 pied
    scene(MAT, (34, -70, 124), (0, 0, 138), 36, sol=STEPPE),                                                    # 2 couronnes
    loin,                                                                                                        # 3
    scene(HALLE, (-86, -112, 58), (2, 0, 22), 36, ((0, -36, 0), (6, -38, 0))),                                   # 4 dehors
    scene(HALLE, (0, -118, 24), (0, 0, 28), 34, ((0, -34, .3), (-12, -34, .3))),                                 # 5 façade
    scene(HALLE, (-30.5, -6, 8), (6, 4, 11), 18, ((-9, -8, .6), (6, -12, .6)), expo=.9),                        # 6 nef
    scene(HALLE, (-40, -15, 23), (8, 6, 23), 17, ((-20, -23, G), (-13, 13, 1)), expo=.9),                       # 7 galerie
    scene(HALLE, (-7, -3, 9), (-30, 14, 10), 20, ((-17, 13, .6), (-30, 13, 11.6)), expo=.9),                    # 8 escalier
    scene(HALLE, (-6, -10, 7), (-24, -24, 3), 20, ((-13, -19, .6),), expo=.9),                                        # 9 étals
    scene(HALLE, (-22, -4, 20), (14, 6, 44), 17, expo=.9),                                                      # 10 charpente
    lod_halle,                                                                                                   # 11
]


def planche():
    lw, lh = 640, 460
    os.makedirs(BROUILLON, exist_ok=True)
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in range(len(CASES))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(CASES))
    for i in choix:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
        cam, cible, foc, rgb, expo = CASES[i](d)
        O.ciel(False)
        O.sol("Terre", rgb, t=4000, z=-.02, tex=None)
        O.rendre(f[i], cam, cible, foc, (lw, lh), 10, expo=expo)
    if not all(os.path.exists(q) for q in f):
        return
    nl = (len(CASES) + 2) // 3
    T_ = np.full((nl * lh, 3 * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (nl - 1 - i // 3) * lh
        T_[y:y + lh, (i % 3) * lw:(i % 3 + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", 3 * lw, nl * lh)
    s.pixels.foreach_set(T_.ravel())
    s.filepath_raw, s.file_format = APERCU, "PNG"
    s.save()
    print("PLANCHE", APERCU)


if "--planche" in ARGS:
    planche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
