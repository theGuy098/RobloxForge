"""Cantelame, ville de la Mer de Sable : lot 1, sept maisons répétées (et le socle commun au lot 2).

    sh tools/blender/file4.sh art/blender/carte/cantelame_lot1.py -- [--only a,b]           GLB, LOD et manifeste
    sh tools/blender/file4.sh art/blender/carte/cantelame_lot1.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- cantelame
    python3 art/blender/carte/cantelame_lot1.py --controle                                  portes et essai de marche

S'appuie sur brechemoulin_outils.py, brechemoulin_commun.py et hautepine_parcours.py (lus, jamais modifiés).
1 unité = 1 stud, Z haut, façade vers -Y, z = 0 au sol, socle 3 studs dessous.
"""
import json
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
RACINE = os.path.abspath(os.path.join(ICI, "..", "..", ".."))
DOMAINE = "cantelame"
SORTIE = os.path.join(RACINE, "art", "export", "carte", DOMAINE)
BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/cantelame"
TAU = math.tau


# ================================================================================================ contrôle à pied (sans Blender)
def controle():
    import numpy as np
    import hautepine_parcours as H
    M = {e["nom"]: e for e in json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}
    fautes = 0
    for n, e in M.items():
        if n.endswith("_interieur") or e["type"] in ("vantail", "partie"):
            continue
        t = {k: v for k, v in e["triangles"].items() if k != "total"}
        ko = os.path.getsize(os.path.join(SORTIE, e["fichier"])) / 1e6
        err = []
        if max(t.values()) > 10000 or len(t) > (6 if e["type"].startswith("maison") else 8):
            err.append(f"budget {t}")
        if ko > 1.5:
            err.append(f"{ko:.2f} Mo")
        info = ""
        if e.get("visitable") or e.get("marchable"):
            f = [e] + ([M[e["interieur"][:-4]]] if e.get("interieur") else []) + [M[q] for q in e.get("avec", [])]
            B = [b for q in f for b in H.boites(q)]
            pts = {f"{q['nom']}.{k}": v for q in f for k, v in q.get("points", {}).items() if not k.startswith(("lumiere", "eau", "haut", "enseigne"))}
            for p in (e.get("portes", []) if e.get("visitable") else []) + [p for q in f for p in q.get("ouvertures", [])]:      # 6 x 9 libres
                a = math.radians(p["rot_z"])
                q = np.stack(np.meshgrid(np.linspace(-3, 3, 13), np.linspace(-1.5, 3, 10), np.linspace(.8, 9, 17), indexing="ij"), -1).reshape(-1, 3)
                Q = np.array(p["position"]) + q @ np.array([[math.cos(a), math.sin(a), 0], [-math.sin(a), math.cos(a), 0], [0, 0, 1]])
                pris = np.zeros(len(Q), bool)
                for c, h, R in B:
                    pris |= (np.abs((Q - c) @ R) < h - .02).all(1)
                if pris.any():
                    err.append(f"{p['nom']} bouchée vers {Q[pris][0].round(1).tolist()}")
            r = H.parcours(B, pts, marge=10)
            rates = [k for k, v in r.items() if not v]
            if rates:
                err.append(f"non atteints {rates}")
            info = f"points atteints {len(r) - len(rates)}/{len(r)}"
        fautes += bool(err)
        print(f"{'ÉCHEC' if err else 'ok   '} {n:30s} {sum(t.values()):6d} tri {ko:.2f} Mo {info} {' ; '.join(err)}")
    o = sum(os.path.getsize(os.path.join(SORTIE, f)) for f in os.listdir(SORTIE)) / 1e6
    print(f"erreurs : {fautes} ; domaine {o:.1f} Mo")
    sys.exit(1 if fautes else 0)


if "--controle" in sys.argv and __name__ == "__main__":
    controle()

import bpy  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from brechemoulin_commun import auvent, linge  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

O = B.O
B.DOMAINE = O.DOMAINE = DOMAINE
B.SORTIE = O.SORTIE = SORTIE
B.BROUILLON = O.BROUILLON = BROUILLON
O.MOUSSE, O.HUMIDE = (222, 188, 130), (218, 180, 124)          # le sable monte au pied des murs
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp = B.lerp

# ================================================================================================ teintes
COULEURS = dict(
    Wall=(226, 186, 134), WallB=(238, 210, 164), Ocre=(204, 146, 98), Rose=(216, 160, 122),
    Stone=(208, 158, 108), StoneB=(240, 218, 176), StoneC=(182, 128, 86), StoneD=(224, 180, 128), Charbon=(62, 46, 40), Sable=(226, 192, 136),
    Wood=(116, 72, 46), WoodB=(164, 108, 66), Sol=(176, 130, 86), Trim=(92, 70, 56),
    Cuivre=(190, 112, 68), Or=(224, 170, 84), Etain=(150, 160, 160), VertGris=(96, 150, 128),
    Turq=(46, 154, 158), Bleu=(42, 88, 148), Blanc=(236, 228, 204),
    Cloth=(234, 218, 180), ClothB=(208, 180, 134), AccentB=(172, 70, 52), Rouge=(172, 70, 52), Safran=(218, 150, 50), Indigo=(70, 82, 134),
    Violet=(146, 110, 156), Vert=(92, 132, 84), Paille=(212, 176, 108), Datte=(122, 62, 34), Lentille=(196, 108, 52), Foliage=(110, 132, 76),
    FoliageB=(148, 162, 100), Fleur=(190, 90, 96), Pain=(204, 146, 80), Cuir=(132, 84, 52), Papier=(242, 214, 160), Terre=(178, 108, 72),
    Accent=(62, 128, 116), AccentC=(118, 92, 148), Glass=(70, 178, 176), Glow=(255, 190, 100), Eau=(62, 140, 150), Noir=(70, 54, 46))
_PIECE = dict(
    Wall="Wall", WallB="Wall", Ocre="Wall", Rose="Wall",
    Stone="Stone", StoneB="Stone", StoneC="Stone", StoneD="Stone", Charbon="Stone", Sable="Stone", Terre="Stone",
    Wood="Wood", WoodB="Wood", Sol="Wood", Trim="Wood", Accent="Wood", AccentC="Wood", Noir="Wood",
    Cuivre="Cuivre", Or="Cuivre", Etain="Cuivre", VertGris="Cuivre",
    Turq="Faience", Bleu="Faience", Blanc="Faience", Glass="Glass", Glow="Glow", Eau="Eau")
MATIERES = dict(Wall=("Plaster", "torchis"), Stone=("Sandstone", "pierre_lisse"), Wood=("Wood", "bois"), Cuivre=("Metal", "metal_martele"),
                Faience=("SmoothPlastic", None), Cloth=("Fabric", None), Glass=("Glass", None), Glow=("Neon", None), Eau=("Glass", None))


def teintes(pieces=None, matieres=None):
    """Chaque clé du socle reçoit sa couleur et sa pièce ; tout le reste (tissus, fruits, feuilles) va dans Cloth."""
    r = {}
    for k in set(O.MATIERES) | set(COULEURS):
        rgb = COULEURS.get(k) or O.MATIERES[k][0]
        p = _PIECE.get(k, "Cloth")
        r[k] = (tuple(rgb), (pieces or {}).get(p, p))
    r.update(_matieres=dict(MATIERES, **(matieres or {})), _mousse=0.0, _usure=.85, _ao=.55)
    return r


MAISON = teintes(dict(Glow="Cloth", Glass="Faience", Eau="Faience"))                        # six pièces
INTERIEUR = teintes(dict(Wall="Stone", Glass="Glow", Eau="Faience"))                       # Stone, Wood, Cuivre, Faience, Cloth, Glow
UNIQUE = teintes()                                                                          # huit pièces au plus
VERRIER = teintes(dict(Glow="Cloth", Faience="Glass", Eau="Glass"), dict(Glass=("Glass", None)))

MODELES = []


def modele(nom, type_, notes, teint=MAISON, lods=(1, 2), liste=None, **plus):
    B.FERMES.add(nom)

    def deco(fn):
        (MODELES if liste is None else liste).append(dict(nom=nom, fn=fn, type=type_, notes=notes, teint=teint, lods=lods, plus=plus))
        return fn
    return deco


# ================================================================================================ briques de base
FACES = dict(S=(0, -1), E=(1, 0), N=(0, 1), O=(-1, 0))


def porte(m, x, t, cle="Accent", w=6.6, h=9.4, fl=1.9, nom="porte", z=0.0, cadre="StoneB", vantail=True, style="planches"):
    """Porte en arc (repère du mur) : embrasure libre de 6,3 x 9,2, imposte ajourée, vantail livré à part."""
    x0, x1 = x - w / 2, x + w / 2
    m.arc(x0, x1, z + h, t, cle=cadre, mur="Wall", fleche=fl, ep=1.0, s=.3)
    for q, s in ((x0, -1), (x1, 1)):
        zz, i = z, 0
        while zz < z + h - .2:
            hh = min(1.55, z + h - zz)
            lg = 1.25 if i % 2 else .85
            m.bx(cadre if i % 2 else "Stone", q - (lg if s < 0 else 0), -.3, zz + .02, lg, .55, hh - .05, g=.02)
            zz, i = zz + hh, i + 1
    for q, s in ((x0, 1), (x1, -1)):
        m.poutre("Wood", (q + s * .06, t * .45, z), (q + s * .06, t * .45, z + h), .5, .14, haut=(1, 0, 0))
    m.poutre("Wood", (x0, t * .45, z + h + .15), (x1, t * .45, z + h + .15), .7, .35)
    m.bx("Noir", x0 + .05, t * .72, z + h + .2, w - .1, .25, fl - .1)
    if not m.lod:
        for i in range(-3, 4):
            a = x + i * .85
            hh = fl * math.sqrt(max(0, 1 - ((a - x) / (w / 2)) ** 2)) - .15
            if hh > .2:
                m.poutre("WoodB", (a, t * .5, z + h + .2), (a, t * .5, z + h + .2 + hh), .2, .2)
    m.biseau(cadre, (x, -.55, z - .12), (w + 1.2, 2.0, .35), .08)
    m.col((x, -.1, z - .2), (w + .6, 2.4, .4))
    if vantail:
        f = f"{m.nom}_{nom}"
        p = m.T @ Vector((x0 + .2, t * .42, z + .05))
        m.portes.append(dict(nom=nom, position=[round(v, 2) for v in m.T @ Vector((x, 0, z))], largeur=round(w - .35, 2), hauteur=round(h - .1, 2),
                             vantail=f + ".glb", pivot=[round(v, 2) for v in p], rot_z=round(math.degrees(m.T.to_euler("XYZ").z), 2), sens=1))
        m.vantaux[f] = (w - .42, h - .2, cle, -1, style)


def treillis(m, x0, x1, z0, z1, y=0.0, pas=1.15, w=.17, cle="Wood"):
    """Claustra de lattes croisées dans un rectangle (repère du mur)."""
    if m.lod:
        return
    for s, dy in ((1, 0.0), (-1, .1)):
        lo = x0 - (z1 - z0) if s > 0 else x0
        c = lo + pas / 2
        while c < (x1 if s > 0 else x1 + (z1 - z0)):
            # droite x = c + s * (z - z0)
            a = max(0.0, (x0 - c) / s if s > 0 else (x1 - c) / s)
            b = min(z1 - z0, (x1 - c) / s if s > 0 else (x0 - c) / s)
            if b - a > .25:
                m.poutre(cle, (c + s * a, y + dy, z0 + a), (c + s * b, y + dy, z0 + b), w, .14, haut=(0, 1, 0))
            c += pas * 1.4


def fenetre(m, x0, x1, z0, z1, t, style="arc", volets=None, cadre="StoneB"):
    """Fenêtre profonde (repère du mur) : fond sombre, claustra, encadrement, appui ; volets en option."""
    w, fl = x1 - x0, min(.45 * (x1 - x0), 1.6) if style == "arc" else 0
    m.bx("Noir", x0 - .2, t - .25, z0 - .2, w + .4, .3, z1 - z0 + .4)
    if fl:
        m.arc(x0, x1, z1 - fl, t, cle=cadre, mur="Wall", fleche=fl, ep=.55, s=.18, n=7)
    else:
        m.bx(cadre, x0 - .5, -.25, z1, w + 1, .5, .55, g=.02)
    if m.lod:
        return
    treillis(m, x0, x1, z0, z1 - fl * .4, t * .45, max(.8, w / 4))
    for q in (x0, x1):
        m.bx(cadre, q - .28, -.18, z0, .56, .4, z1 - z0 - fl, g=.015)
    m.biseau(cadre, ((x0 + x1) / 2, -.2, z0 - .2), (w + 1.1, .9, .4), .07)
    if volets:
        for s, q in ((-1, x0 - .3), (1, x1 + .3)):
            lv, h = w * .5, z1 - z0 - fl
            a = q + (lv if s > 0 else -lv)
            for i in range(3):
                u0, u1 = lerp(q, a, i / 3), lerp(q, a, (i + 1) / 3)
                m.bx(volets, min(u0, u1) + .02, -.46, z0, abs(u1 - u0) - .04, .2, h - m.u(0, .12))
            for zz in (z0 + .5, z0 + h - .8):
                m.bx("Wood", min(q, a) + .05, -.56, zz, lv - .1, .12, .3)


def niche(m, x0, x1, z0, z1, t, objets=True):
    """Niche aveugle cintrée avec sa tablette et ses pots."""
    fl = (x1 - x0) * .45
    m.bx("Ocre", x0 - .2, .55, z0 - .2, x1 - x0 + .4, t - .55, z1 - z0 + .4)
    m.arc(x0, x1, z1 - fl, t, cle="StoneB", mur="Wall", fleche=fl, ep=.45, s=.15, n=7)
    m.biseau("StoneB", ((x0 + x1) / 2, .05, z0 - .15), (x1 - x0 + .6, 1.2, .3), .06)
    if objets and not m.lod:
        for i in range(2):
            jarre(m, lerp(x0, x1, .3 + .4 * i), .2, z0, m.u(.3, .42), m.rng.choice(("Turq", "Terre", "Cuivre")))


def mur_perce(m, d, z0, z1, t, ouv, cle="Wall", dedans="WallB", col=False, briques=.16, assise=True):
    """Un mur d'axe X, de -d à d (repère du mur), avec ses ouvertures (genre, x, z, larg, haut, options)."""
    lo = [(o[1] - o[3] / 2, o[1] + o[3] / 2, o[2], o[2] + o[4]) for o in ouv]
    a, b = d if isinstance(d, tuple) else (-d, d)
    m.masse = not col
    m.mur(cle, a, b, z0, z1, t, lo, dedans, g=.015, pas=9.0)
    m.masse = False
    if briques:
        m.appareil(a + .4, b - .4, z0 + 1.6, z1 - .6, lo, briques, h=.85, saillie=.1)
    if assise and z0 == 0:
        sauf = sorted((o[0] - .7, o[1] + .7) for o in lo if o[2] < 1)
        x = a - .25
        for s0, s1 in sauf + [(b + .25, b + .25)]:
            q = x
            while s0 - q > .3:
                w = min(m.u(2.6, 4.6) if not m.lod else 99, s0 - q)
                if s0 - q - w < 1:
                    w = s0 - q
                m.bx(m.rng.choice(("Stone", "StoneC", "StoneD")), q + .03, -.35 - (0 if m.lod else m.u(0, .12)), -m.prof, w - .06, .7, m.prof + m.u(1.25, 1.55), g=.03)
                q += w
            x = max(x, s1)
        for s0, s1 in sauf:                                    # sous les seuils
            m.bx("Stone", s0 - .05, -.2, -m.prof, s1 - s0 + .1, .5, m.prof - .1)
    for o, l in zip(ouv, lo):
        g = o[0]
        op = dict(o[5]) if len(o) > 5 else {}
        if g == "f":
            fenetre(m, *l, t, **op)
        elif g == "p":
            porte(m, o[1], t, z=o[2], h=o[4] - op.get("fl", 1.9), w=o[3], **op)
        elif g == "n":
            niche(m, *l, t, **op)
        elif g == "a":
            fl = op.get("fl", o[3] * .42)
            m.arc(l[0], l[1], l[3] - fl, t, cle="StoneB", mur=cle, fleche=fl, ep=1.0, s=.3)
            for q, s in ((l[0], -1), (l[1], 1)):
                lc = .34 if o[3] < 4 else .76                # deux arcades voisines : les tailloirs ne se recouvrent pas
                m.bx("StoneB", q - (lc if s < 0 else 0), -.3, l[3] - fl - .6, lc, t + .6, .65)
                m.bx("Stone", q - (.7 if s < 0 else 0), -.2, o[2], .7, t + .4, l[3] - fl - .6 - o[2], g=.02)


def bloc(m, boite, z0, z1, ouv=None, t=1.2, creux=False, cle="Wall", briques=.14, toit=True, assise=True, angles=True, sauf=""):
    """Volume de grès enduit : quatre murs percés, angles arrondis, dalle de toit ; plein (une boîte) ou creux (on y entre)."""
    x0, x1, y0, y1 = boite
    ouv = ouv or {}
    if not creux:
        bas = -3 if z0 == 0 else z0
        m.col(((x0 + x1) / 2, (y0 + y1) / 2, (bas + z1) / 2), (x1 - x0, y1 - y0, z1 - bas))
    for c in "SENO":
        if c in sauf:
            continue
        with m.cote(boite, c) as d:
            mur_perce(m, d if c in "SN" else (-d + t, d - t), z0, z1, t, ouv.get(c, ()), cle, "WallB", creux, briques, assise)
    if angles:
        for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
            m.tour(cle, [(.85, z0 - (3 if z0 == 0 else 0)), (.62, z1 * .97 + .1), (.5, z1 + .05)], 8, x + (.3 if x == x0 else -.3), y + (.3 if y == y0 else -.3), 0)
    if toit:
        m.bx("StoneD", x0 + .4, y0 + .4, z1 - .7, x1 - x0 - .8, y1 - y0 - .8, .66)      # sous le dessus des murs : pas de faces confondues
        if creux:
            m.col(((x0 + x1) / 2, (y0 + y1) / 2, z1 - .35), (x1 - x0, y1 - y0, .7))


def corniche(m, boite, z, faience=True, saillie=.35, cotes="SENO"):
    """Bandeau de pierre claire et frise de carreaux de faïence, motif de losanges inventé."""
    for c in cotes:
        with m.cote(boite, c) as d:
            e = saillie if c in "SN" else -.1                      # les angles ne sont posés qu'une fois
            m.bx("StoneB", -d - e, -saillie, z, 2 * d + 2 * e, saillie + .1, .45)
            if faience:
                n = max(1, int(2 * d / 1.3))
                w = 2 * d / n
                m.bx("Blanc", -d, -.1, z - 1.3, 2 * d, .2, 1.3)
                for i in range(n if not m.lod else 0):
                    x = -d + (i + .5) * w
                    m.plaque("Turq" if i % 2 else "Bleu", [(x - w * .45, z - .65), (x, z - 1.22), (x + w * .45, z - .65), (x, z - .08)], .14, Matrix.Translation((0, -.14, 0)))
                if m.lod:
                    m.bx("Turq", -d, -.16, z - 1.1, 2 * d, .12, .9)


def parapet(m, boite, z, h=2.4, t=.9, trous=(), merlons=True, cle="Wall"):
    """Muret de terrasse ; trous = [(côté, x0, x1)] ; chaperon de pierre et petits dés arrondis."""
    for c in "SENO":
        with m.cote(boite, c) as d:
            a, b = (-d, d) if c in "SN" else (-d + t, d - t)
            pl, x = [], a
            for _, s0, s1 in sorted(q for q in trous if q[0] == c):
                pl.append((x, s0))
                x = s1
            pl.append((x, b))
            for s0, s1 in pl:
                if s1 - s0 < .2:
                    continue
                m.bx(cle, s0, .02, z - .5, s1 - s0, t - .02, h + .45, g=.03)        # descend jusqu'au toit : pas de fente dessous
                m.biseau("StoneB", ((s0 + s1) / 2, t / 2, z + h + .1), (s1 - s0 + .1, t + .35, .35), .1)
                m.col(((s0 + s1) / 2, t / 2, z + (h + .3) / 2), (s1 - s0, t, h + .3))
                if merlons and not m.lod:
                    n = int((s1 - s0) / 5.5)
                    for i in range(n + 1):
                        q = lerp(s0 + .8, s1 - .8, i / max(1, n))
                        m.tour("StoneB", [(.55, 0), (.5, .45), (.28, .8), (.04, .95)], 8, q, t / 2, z + h + .2)


def jarre(m, x, y, z, e=1.0, cle="Terre", col=False):
    n = 8 if e < .7 else 12
    m.tour(cle, [(.55 * e, 0), (1.05 * e, .7 * e), (1.0 * e, 1.6 * e), (.5 * e, 2.2 * e), (.42 * e, 2.5 * e), (.62 * e, 2.7 * e), (.3 * e, 2.72 * e)], n, x, y, z)
    if e > .7 and not m.lod:
        m.tour("Turq" if cle != "Turq" else "Bleu", [(1.04 * e, 1.05 * e), (1.09 * e, 1.25 * e), (1.04 * e, 1.45 * e)], n, x, y, z)
    if col:
        m.col((x, y, z + 1.35 * e), (1.9 * e, 1.9 * e, 2.7 * e))


def coupole(m, x, y, z, r, h=None, cle="Turq", cle2="Bleu", tambour=1.6, pointe=True, n=18, fenetres=False):
    """Coupole sur tambour : quartiers bicolores, nervures de cuivre, épi (boules et fuseau)."""
    h = h or r * .95
    n = 10 if m.lod else n
    if tambour:
        m.tour("WallB", [(r * 1.05, -.3), (r * 1.05, tambour), (r * 1.12, tambour + .1), (r * 1.12, tambour + .45), (r * .9, tambour + .5)], n, x, y, z)
        if fenetres:
            for i in range(8):
                with m.a(x, y, z, i * 45 + 22):
                    m.plaque("Noir", [(-.5, .2), (.5, .2), (.5, tambour - .7), (0, tambour - .2), (-.5, tambour - .7)], .2, Matrix.Translation((0, -r * 1.05, 0)))
    zb = z + tambour + .4
    P = [(r * math.cos(a), h * (math.sin(a) + .12 * math.sin(a) ** 8)) for a in [math.pi / 2 * i / 7 for i in range(7)]] + [(.05, h * 1.14)]
    m.tour(cle, P, n, x, y, zb)
    if not m.lod:
        m.tour(cle2, [(r * 1.02, -.02), (r * 1.015, h * .24), (r * .96, h * .25)], n, x, y, zb)
        for i in range(8):
            a = TAU * i / 8
            m.tube("Cuivre", [(x + q * 1.012 * math.cos(a), y + q * 1.012 * math.sin(a), zb + w) for q, w in P[:-1]] + [(x, y, zb + h * 1.14)], .09 + r * .008, 4)
    if pointe:
        m.tour("Cuivre", [(.35, 0), (.15, .4), (.55, .8), (.15, 1.3), (.35, 1.6), (.08, 2.0), (.02, 3.2)], 8, x, y, zb + h * 1.12)
    return zb + h * 1.14


def rondins(m, boite, z, cotes="SEO", pas=4.0, lg=1.3):
    """Bouts de poutres de cèdre qui sortent du mur."""
    if m.lod == 2:
        return
    for c in cotes:
        with m.cote(boite, c) as d:
            n = max(2, int(2 * d / pas))
            for i in range(n):
                x = lerp(-d + 1.6, d - 1.6, i / (n - 1))
                m.cyl("Wood", (x, .4, z), (x, -lg * m.u(.8, 1.15), z - .05), .36, .3, 6)


def gargouille(m, x, y, z, rz=0.0):
    with m.a(x, y, z, rz):
        m.hexa("Cuivre", [(-.45, -1.8, -.35), (.45, -1.8, -.35), (.55, .3, -.1), (-.55, .3, -.1)], [(-.45, -1.8, -.05), (.45, -1.8, -.05), (.55, .3, .25), (-.55, .3, .25)])


def sable(m, x, y, r=2.6, h=.8, aplati=.45):
    """Congère de sable au pied d'un mur."""
    if m.lod:
        return
    j = [m.u(.7, 1.25) for _ in range(12)]
    with m.a(x, y, 0, 0, Matrix.Diagonal((1, aplati, 1, 1))):
        m.tour("Sable", [(r, -.3), (r * .8, h * .35), (r * .45, h * .8), (.05, h)], 12, module=lambda a, t, q: lerp(j[int(a / TAU * 12 + .5) % 12], 1, t * .7))


def tapis(m, x, y, z, w, d, cle="AccentB", cle2="Safran"):
    m.bx(cle, x - w / 2, y - d / 2, z, w, d, .12)
    m.bx(cle2, x - w * .36, y - d * .36, z + .12, w * .72, d * .72, .04)
    m.bx("Indigo", x - w * .22, y - d * .22, z + .16, w * .44, d * .44, .03)
    if not m.lod:
        m.plaque("Cloth", [(-d * .18, 0), (0, -d * .18), (d * .18, 0), (0, d * .18)], .05, Matrix.Translation((x, y, z + .2)) @ Matrix.Rotation(math.pi / 2, 4, "X"))


def coussin(m, x, y, z, cle="Safran", rz=0.0):
    with m.a(x, y, z, rz):
        m.hexa(cle, [(-.9, -.7, 0), (.9, -.7, 0), (.9, .7, 0), (-.9, .7, 0)], [(-.75, -.55, .65), (.75, -.55, .65), (.75, .55, .65), (-.75, .55, .65)])


def claie(m, x, y, z, rz=0.0):
    """Claie de dattes sur tréteaux."""
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.8, -1.0, 0), (s * 1.8, 0, 1.7), .22), m.poutre("Wood", (s * 1.8, 1.0, 0), (s * 1.8, 0, 1.7), .22)
        m.bx("Paille", -2.2, -1.2, 1.7, 4.4, 2.4, .18)
        for i in range(34 if not m.lod else 0):
            m.pierre("Datte", (-1.9 + (i % 9) * .47 + m.u(-.1, .1), -.9 + (i // 9) * .55 + m.u(-.1, .1), 2.0), (.3, .55, .28), m.u(0, 180), .08)
        m.col((0, 0, 1.0), (4.4, 2.4, 2.0))


def lanterne(m, x, y, z, e=1.0, lum=True):
    """Lampe de verre sur potence de cuivre (repère du mur, sortie vers -Y)."""
    m.poutre("Cuivre", (x, .1, z), (x, -1.4 * e, z), .16), m.poutre("Cuivre", (x, .1, z - 1.1), (x, -1.0 * e, z - .05), .1)
    m.tour("Glow", [(.12, -.2), (.5, -.55), (.42, -1.2), (.1, -1.35)], 8, x, -1.3 * e, z - .1)
    m.tour("Cuivre", [(.6, -.3), (.1, .02)], 8, x, -1.3 * e, z), m.tour("Cuivre", [(.08, -1.6), (.22, -1.35)], 8, x, -1.3 * e, z - .1)
    if lum:
        m.lumiere(x, -1.8, z - .9, 16, 1.0)


def voile(m, pts, cle="AccentB", cle2="Cloth", n=5):
    """Toile d'ombre tendue entre quatre coins (a, b devant ; c, d derrière), qui ploie au milieu."""
    a, b, c, d = (Vector(p) for p in pts)
    n = 2 if m.lod else n
    for k in range(n):
        P, F = [], []
        for j in range(5):
            v = j / 4
            for u in (k / n, (k + 1) / n):
                p = a.lerp(b, u).lerp(d.lerp(c, u), v)
                p.z -= .9 * math.sin(math.pi * v) * (.5 + math.sin(math.pi * u) * .5)
                P.append(tuple(p))
        for j in range(4):
            F.append((2 * j, 2 * j + 1, 2 * j + 3, 2 * j + 2))
        m.toile(cle if k % 2 else cle2, P, F, .14)


def rideau(m, x0, x1, z0, z1, y, cle="Indigo", ouvert=.0):
    """Rideau épais à plis, devant une embrasure."""
    n = 2 if m.lod else max(4, int((x1 - x0) / .45))
    P = [(lerp(x0, x1, i / n), y + .22 * (i % 2), z) for z in (z1, z0) for i in range(n + 1)]
    m.toile(cle, P, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], .16)
    m.poutre("Cuivre", (x0 - .3, y, z1 + .1), (x1 + .3, y, z1 + .1), .2)


def escalier_gres(m, a, b, larg, n=None, sous=True):
    """Escalier maçonné plein, de a (bas) vers b (haut) le long d'un axe ; rampe de collision continue."""
    a, b = Vector(a), Vector(b)
    d = Vector((b.x - a.x, b.y - a.y, 0))
    L = d.length
    d.normalize()
    s = Vector((-d.y, d.x, 0)) * larg / 2
    n = n or max(2, round((b.z - a.z) / .95))
    for i in range(n):
        p, q = a + d * (L * i / n), a + d * (L * (i + 1) / n)
        z = a.z + (b.z - a.z) * (i + 1) / n
        base = -m.prof if sous else max(a.z - .6, z - 1.8)
        m.hexa("Stone", [(*(p + s).xy, base), (*(p - s).xy, base), (*(q - s).xy, base), (*(q + s).xy, base)],
               [(*(p + s).xy, z - .22), (*(p - s).xy, z - .22), (*(q - s).xy, z - .22), (*(q + s).xy, z - .22)])
        m.hexa("StoneB", [(*(p + s * 1.04 - d * .12).xy, z - .25), (*(p - s * 1.04 - d * .12).xy, z - .25), (*(q - s * 1.04).xy, z - .25), (*(q + s * 1.04).xy, z - .25)],
               [(*(p + s * 1.04 - d * .12).xy, z), (*(p - s * 1.04 - d * .12).xy, z), (*(q - s * 1.04).xy, z), (*(q + s * 1.04).xy, z)])
        if sous:
            m.col((*((p + q) / 2).xy, z / 2 - .5 - .4), (abs(s.x) * 2 + abs(d.x) * L / n, abs(s.y) * 2 + abs(d.y) * L / n, max(.2, z - 1.0)))
    m.col_rampe(tuple(a - d * (L / n * .6)), tuple(b - d * (L / n * .6) + Vector((0, 0, 0))), larg, .9)
    m.col_rampe(tuple(b - d * (L / n * .6)), tuple(b), larg, .9)      # la dernière marche, à plat


def auvent_raye(m, x0, x1, z, prof=3.4, chute=1.6, cle="AccentB", cle2="Cloth", rayures=8):
    """Auvent de toile sans poteaux, tenu par deux bras de cuivre (repère du mur)."""
    for i in range(rayures):
        a, b = lerp(x0, x1, i / rayures), lerp(x0, x1, (i + 1) / rayures)
        k = 2 if m.lod else 4
        P = [(x, -prof * j / k, z - chute * j / k - .3 * math.sin(math.pi * j / k)) for j in range(k + 1) for x in (a, b)]
        P += [(a, -prof - .03, z - chute - .7), ((a + b) / 2, -prof - .03, z - chute - 1.0), (b, -prof - .03, z - chute - .7)]
        q = 2 * (k + 1)
        m.toile(cle if i % 2 else cle2, P, [(2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1) for j in range(k)] + [(2 * k, q, q + 1, q + 2, 2 * k + 1)], .1)
    m.poutre("Wood", (x0 - .2, -prof, z - chute), (x1 + .2, -prof, z - chute), .24)
    for x in (x0, x1):
        m.poutre("Cuivre", (x, 0, z - chute - 2.2), (x, -prof, z - chute - .05), .18)


def linteau_grave(m, x, z, w):
    """Petite plaque gravée de traits : aucun signe réel."""
    m.bx("StoneB", x - w / 2, -.35, z, w, .4, 1.1)
    for i in range(0 if m.lod else int(w / .55)):
        a = x - w / 2 + .35 + i * .55
        m.poutre("StoneC", (a, -.38, z + .2), (a + m.u(-.25, .25), -.38, z + m.u(.6, .95)), .1, .08, haut=(0, 1, 0))


# ================================================================================================ maisons
@modele("cantelame_echoppe", "maison", "Échoppe d'une pièce, rideau épais, auvent rayé, coupole basse de faïence. Visitable : comptoir, lentilles, encres, dattes, sabliers. "
        "Habillages : recolorer la pièce Cloth.", visitable=True, interieur="cantelame_echoppe_interieur.glb")
def echoppe(m):
    b = (-9, 9, -8, 8)
    bloc(m, b, 0, 12.6, dict(S=[("p", -3.6, 0, 6.6, 11.3, dict(cle="Accent")), ("a", 4.3, 3.6, 6.4, 7.6, dict(fl=2.2))],
                              E=[("f", 0, 4.5, 2.6, 4.2, dict(volets="Accent"))], O=[("n", -2.5, 3.5, 2.6, 3.8)], N=[("f", 3, 5, 2.4, 3.6)]), creux=True)
    corniche(m, b, 12.6)
    parapet(m, b, 13.0, 1.3, merlons=False)
    coupole(m, 3.0, 2.0, 12.9, 3.6, 2.6, tambour=.8, pointe=False, n=14)
    with m.cote(b, "S"):
        auvent_raye(m, .2, 8.6, 12.0, 3.6, 1.7)
        m.biseau("WoodB", (4.3, -.35, 3.5), (7.0, 2.3, .35), .08), m.col((4.3, -.35, 3.5), (7.0, 2.3, .35))
        for x in (1.6, 7.0):
            m.poutre("Wood", (x, -1.2, -.3), (x, -1.2, 3.4), .35), m.poutre("Wood", (x, -1.2, 1.5), (x, .1, 3.3), .25)
        rideau(m, -6.9, -5.4, .4, 9.3, -.5)
        linteau_grave(m, -3.6, 11.55, 4.6)
        lanterne(m, .4, 0, 8.6)
        for x, c, l in ((2.2, "Lentille", "Lentille"), (3.9, "Datte", "Datte"), (5.6, "Safran", "Safran")):
            m.tour("Paille", [(.55, 0), (.75, .8), (.7, .85), (.55, .8)], 10, x, -.75, 3.68)
            m.tour(l, [(.62, .72), (.35, 1.1), (.04, 1.3)], 8, x, -.75, 3.68)
        jarre(m, -8.2, -1.2, 0, .95, "Terre", True)
        jarre(m, 8.3, -1.6, 0, .75, "Turq", True), jarre(m, 7.2, -1.1, 0, .55, "Cuivre")
        sable(m, -6.8, -.4, 2.2, .7), sable(m, 9.0, .2, 2.4, .8, .6)
    for x, y in ((-6.6, 4.5), (-4.6, 5.4)):
        jarre(m, x, y, 12.6, .8)
    m.cyl("Wood", (-7.6, 6.6, 12), (-7.6, 6.6, 15.6), .18), m.ruban((-7.6, 6.6, 15.4), (1, .1, 0), 3.0, .9, "Safran")
    m.point("devant", 4.3, -11.5, 0), m.point("client", -3.6, -10.5, 0)


@modele("cantelame_echoppe_interieur", "maison_interieur", "Intérieur, même origine que cantelame_echoppe.", INTERIEUR, lods=(), visitable=True, groupe="cantelame_echoppe")
def echoppe_int(m):
    m.plafond(-7.9, 7.9, -6.9, 6.9, 12.0, 3.4, .5, "Y")
    m.bx("Stone", -7.85, -6.85, -.3, 15.7, 13.7, .6), m.col((0, 0, 0), (15.7, 13.7, .6))
    for i in range(20):
        x, y = -7.6 + (i % 5) * 3.1, -6.6 + (i // 5) * 3.3
        m.bx("StoneB" if (i + i // 5) % 2 else "StoneD", x, y, .26, 2.9, 3.1, .08)
    # comptoir derrière la baie
    m.bx("Wood", 1.0, -5.0, .3, 6.6, 1.5, 3.2), m.col((4.3, -4.25, 1.9), (6.6, 1.5, 3.2))
    m.bx("WoodB", .8, -5.2, 3.5, 7.0, 1.9, .3)
    for x in (2.0, 3.6, 5.2, 6.8):
        m.plaque("Turq", [(x - .55, 1.9), (x, 1.2), (x + .55, 1.9), (x, 2.6)], .12, Matrix.Translation((0, -3.46, 0)))
    m.balance(2.4, -4.2, 3.8, .7), m.bol(5.4, -4.2, 3.82, .55, "Cuivre"), m.bougie(6.8, -4.4, 3.8)
    # étagères du fond : sabliers, flacons d'encre, pots
    with m.a(0, 6.9, .3):
        for z in (2.6, 4.9, 7.2):
            m.bx("WoodB", -6.6, -1.3, z, 13.2, 1.3, .25)
            for i in range(10):
                x, k = -6.0 + i * 1.33, (i + int(z)) % 3
                if k == 0:
                    m.tour("Glow", [(.34, .25), (.3, .5), (.06, .85), (.3, 1.2), (.34, 1.45)], 8, x, -.65, z)
                    for h in (.2, 1.45):
                        m.tour("Cuivre", [(.45, h), (.45, h + .14)], 8, x, -.65, z)
                elif k == 1:
                    jarre(m, x, -.65, z + .25, .36, "Bleu")
                else:
                    jarre(m, x, -.65, z + .25, .45, "Terre")
        for x in (-6.6, 0, 6.6):
            m.poutre("Wood", (x, -.2, 0), (x, -.2, 8.6), .35)
        m.col((0, -.7, 4.2), (13.4, 1.4, 8.4))
    # sacs ouverts
    for x, y, c in ((5.9, .4, "Lentille"), (6.2, 2.4, "Datte"), (5.8, 4.3, "Safran"), (-6.3, 4.2, "Lentille")):
        m.sac(x, y, .3, 1.0, c, cle="ClothB")
    tapis(m, -1.6, .4, .34, 5.6, 6.4)
    coussin(m, -6.2, -.6, .34, "Indigo", 80), coussin(m, -6.3, 1.4, .34, "AccentB", 100)
    m.table(-3.4, 2.4, 2.8, 2.0, 0, 1.8, .3, False)
    m.cruche(-3.4, 2.4, 2.1, .7), m.chope(-2.7, 2.2, 2.1)
    m.pendus(4.5, -2.0, 11.4, 4, "oignons")
    for x, y in ((-3.6, -1.0), (3.8, 1.5)):
        m.cyl("Cuivre", (x, y, 11.6), (x, y, 9.8), .05, n=5)
        m.tour("Glow", [(.15, 0), (.55, .45), (.4, 1.0), (.1, 1.15)], 8, x, y, 8.7)
        m.tour("Cuivre", [(.65, 9.75), (.1, 10.1)], 8, x, y, 0)
        m.lumiere(x, y, 8.8, 20, 1.2)
    m.point("marchand", 4.0, -1.8, .3), m.point("client", -3.0, -3.0, .3)


@modele("cantelame_maison_tour", "maison", "Quatre étages d'une seule pièce en retraits successifs, fenêtres de plus en plus grandes en montant, petite coupole au sommet.", visitable=False)
def tour(m):
    b0 = (-11, 11, -11, 11)
    bloc(m, b0, 0, 11.6, dict(S=[("p", 0, 0, 6.6, 11.3, dict(cle="Accent"))], E=[("f", -4, 6, 1.1, 2.6), ("f", 4, 6, 1.1, 2.6)],
                              O=[("f", 0, 6, 1.2, 2.8)], N=[("f", 0, 6, 1.2, 2.8)]), briques=.3)
    corniche(m, b0, 11.6, False)
    b1 = (-10.1, 10.1, -10.1, 10.1)
    f = lambda w, h, z, xs: [("f", x, z, w, h) for x in xs]
    bloc(m, b1, 12.0, 20.6, {c: f(2.0, 3.8, 14.4, (-4.2, 4.2)) for c in "SENO"}, assise=False)
    corniche(m, b1, 20.6, False)
    b2 = (-9.2, 9.2, -9.2, 9.2)
    bloc(m, b2, 21.0, 29.6, {c: f(3.2, 5.2, 23.0, (-3.8, 3.8)) for c in "SENO"}, assise=False, cle="Rose")
    corniche(m, b2, 29.6)
    b3 = (-8.3, 8.3, -8.3, 8.3)
    bloc(m, b3, 30.0, 39.0, {c: [("f", 0, 31.6, 6.4, 6.4)] for c in "SENO"}, assise=False, briques=.06)
    corniche(m, b3, 39.0)
    parapet(m, b3, 39.4, 1.5, merlons=True)
    coupole(m, 0, 0, 39.3, 4.2, 3.0, tambour=1.0, n=14)
    rondins(m, b0, 10.7, "SEO", 4.5), rondins(m, b1, 19.8, "SEO", 4.5), rondins(m, b2, 28.3, "EO", 4.5)
    # balcon de bois au troisième étage
    with m.cote(b2, "S"):
        m.bx("WoodB", -6.2, -2.0, 22.3, 12.4, 2.0, .35)
        for x in (-5.6, -1.9, 1.9, 5.6):
            m.poutre("Wood", (x, .2, 20.6), (x, -1.8, 22.3), .35)
        for i in range(17 if not m.lod else 2):
            x = -6.0 + i * (.75 if not m.lod else 12.0)
            m.poutre("Wood", (x, -1.8, 22.6), (x, -1.8, 25.0), .18)
        m.poutre("WoodB", (-6.2, -1.8, 25.1), (6.2, -1.8, 25.1), .35)
        tapis_pendu = [(2.0, -2.12, 25.3), (5.0, -2.12, 25.3), (5.0, -2.2, 21.0), (2.0, -2.2, 21.0)]
        m.toile("AccentB", tapis_pendu, [(0, 1, 2, 3)], .14)
    with m.cote(b0, "S"):
        lanterne(m, 4.9, 0, 9.0)
        jarre(m, -8.0, -1.3, 0, 1.0, "Terre", True), sable(m, 8.5, -.4, 3.0, 1.0)
    with m.cote(b0, "O"):
        sable(m, -5, -.3, 5.0, 1.4, .4)


@modele("cantelame_maison_terrasse", "maison", "Basse, terrasse meublée (tapis, jarres, linge, claies de dattes, voile d'ombre), escalier de grès extérieur. Visitable.",
        visitable=True, interieur="cantelame_maison_terrasse_interieur.glb")
def terrasse(m):
    b = (-14, 9.2, -13, 13)
    bloc(m, b, 0, 13.0, dict(S=[("p", 2.4, 0, 6.6, 11.3, dict(cle="AccentC")), ("f", -7.0, 4.6, 3.2, 4.8, dict(volets="AccentC"))],
                              O=[("f", -5, 4.6, 2.8, 4.6), ("f", 5, 4.6, 2.8, 4.6)], N=[("f", -5, 5, 2.6, 4.2), ("n", 4, 4, 2.6, 3.8)]), creux=True)
    # la porte est à x = 0 du modèle : le mur S est centré en x = -2.4
    corniche(m, b, 12.6, True, cotes="SON")
    parapet(m, b, 13.0, 2.6, trous=[("E", 4.0, 11.6)])
    m.bx("StoneD", -13.0, -12.0, 12.9, 21.2, 24, .14)
    escalier_gres(m, (11.6, -12.6, 0), (11.6, 4.8, 13.05), 4.4)
    m.bx("Stone", 9.0, 4.6, -3, 4.8, 8.2, 15.7), m.bx("StoneB", 8.9, 4.5, 12.7, 5.1, 8.5, .35), m.col((11.4, 8.7, 5.0), (4.8, 8.2, 16.1))
    m.bx("Wall", 13.3, 4.6, 13.05, .6, 8.2, 2.6), m.col((13.6, 8.7, 14.4), (.6, 8.2, 2.7))
    m.bx("Wall", 9.2, 12.2, 13.05, 4.1, .6, 2.6), m.col((11.2, 12.5, 14.4), (4.1, .6, 2.7))
    # chambre haute au fond
    h = (-13.2, -2.0, 3.0, 12.2)
    bloc(m, h, 13.0, 20.2, dict(S=[("f", -2.4, 14.6, 2.4, 3.8), ("f", 2.4, 14.6, 2.4, 3.8)], E=[("f", 0, 14.6, 2.4, 3.8)]), assise=False, briques=.08)
    corniche(m, h, 20.2, False)
    parapet(m, h, 20.4, .9, merlons=False)
    z = 13.05
    tapis(m, -7.0, -5.6, z, 8.0, 7.0)
    coussin(m, -10.2, -5.8, z + .2, "Safran", 90), coussin(m, -7.0, -8.6, z + .2, "Indigo"), coussin(m, -4.0, -8.2, z + .2, "Violet", 20)
    m.tour("Cuivre", [(.9, .2), (.25, .6), (.2, 1.3), (1.6, 1.5), (1.6, 1.65), (.1, 1.66)], 14, -7.0, -5.6, z), m.col((-7, -5.6, z + .8), (3.0, 3.0, 1.7))
    m.cruche(-7.3, -5.5, z + 1.66, .7)
    for x, y, e, c in ((6.8, 10.6, 1.2, "Terre"), (4.4, 11.2, .9, "Turq"), (7.4, 7.9, .8, "Terre"), (-12.0, -11.0, 1.1, "Terre")):
        jarre(m, x, y, z, e, c, True)
    claie(m, 3.4, -9.6, z), claie(m, 3.6, -5.4, z, 6)
    linge(m, (.2, 4.0, z + 5.6), (8.0, 4.0, z + 5.6), 3, 1.1)
    for x in (.2, 8.0):
        m.poutre("Wood", (x, 4.0, z), (x, 4.0, z + 5.9), .3), m.col((x, 4.0, z + 2.8), (.35, .35, 5.6))
    for x, y, zz in ((-13.2, -12.0, 21.6), (-1.0, -12.0, 20.4)):
        m.poutre("Wood", (x, y, z), (x, y, zz), .34), m.col((x, y, (z + zz) / 2), (.4, .4, zz - z))
    voile(m, [(-13.2, -12.0, 21.5), (-1.0, -12.0, 20.3), (-2.0, 3.0, 20.0), (-13.2, 3.0, 20.0)], "AccentB", "Cloth", 6)
    rondins(m, b, 11.0, "SO", 4.6)
    with m.cote(b, "S"):
        lanterne(m, 7.4, 0, 9.0)
        jarre(m, -10.2, -1.4, 0, 1.0, "Terre", True), jarre(m, -8.6, -1.1, 0, .6, "Turq")
        sable(m, -3.0, -.4, 2.0, .6)
    m.point("devant", 0, -16, 0), m.point("terrasse", 2.0, -1.0, 13.2), m.point("haut_escalier", 11.6, 8.0, 13.05)


@modele("cantelame_maison_terrasse_interieur", "maison_interieur", "Intérieur, même origine que cantelame_maison_terrasse.", INTERIEUR, lods=(), visitable=True,
        groupe="cantelame_maison_terrasse")
def terrasse_int(m):
    x0, x1, y0, y1 = -12.9, 8.1, -11.9, 11.9
    m.plafond(x0, x1, y0, y1, 12.0, 4.0, .5, "X")
    m.bx("Stone", x0, y0, -.3, x1 - x0, y1 - y0, .6), m.col(((x0 + x1) / 2, 0, 0), (x1 - x0, y1 - y0, .6))
    for i in range(7):
        for j in range(8):
            m.bx("StoneB" if (i + j) % 2 else "StoneD", x0 + i * 3.0 + .05, y0 + j * 2.97 + .05, .26, 2.9, 2.87, .08)
    # alcôve à banquette le long du mur ouest
    m.bx("Stone", x0, -10, .3, 3.2, 14, 1.5), m.col((x0 + 1.6, -3, 1.05), (3.2, 14, 1.5))
    m.bx("Rouge", x0 + .1, -9.8, 1.8, 3.0, 13.6, .45)
    for k, c in enumerate(("Safran", "Indigo", "Violet", "Safran", "Vert")):
        with m.a(x0 + .7, -8.4 + k * 2.7, 2.25):
            m.hexa(c, [(-.3, -.9, 0), (.4, -.9, 0), (.4, .9, 0), (-.3, .9, 0)], [(-.55, -.8, 1.5), (-.05, -.8, 1.5), (-.05, .8, 1.5), (-.55, .8, 1.5)])
    tapis(m, -4.2, -3.0, .34, 8.6, 11.0)
    m.tour("Cuivre", [(1.0, 0), (.3, .5), (.25, 1.2), (2.0, 1.4), (2.0, 1.55), (.1, 1.56)], 16, -5.0, -3.0, .4), m.col((-5.0, -3.0, 1.2), (3.6, 3.6, 1.7))
    m.cruche(-5.4, -2.8, 1.96, .8), m.chope(-4.4, -3.4, 1.96), m.chope(-4.6, -2.2, 1.96), m.bol(-5.3, -3.8, 1.96, .5)
    coussin(m, -2.2, -3.0, .5, "AccentB", 90), coussin(m, -5.0, -.2, .5, "Indigo")
    # four à pain dans l'angle nord-est
    m.tour("Stone", [(3.0, 0), (2.9, 2.2), (2.1, 3.6), (.8, 4.3), (.05, 4.4)], 14, 5.2, 9.0, .3), m.col((5.2, 9.0, 2.5), (5.4, 5.4, 4.4))
    m.plaque("Charbon", [(-1.1, 0), (1.1, 0), (1.1, 1.0), (.6, 1.7), (-.6, 1.7), (-1.1, 1.0)], .4, Matrix.Translation((5.2, 6.15, 1.1)))
    m.plaque("Glow", [(-.7, 0), (.7, 0), (.3, .7), (-.3, .6)], .1, Matrix.Translation((5.2, 5.92, 1.15)))
    m.cyl("Stone", (5.2, 9.0, 4.4), (5.2, 9.0, 11.6), .7, .6, 8)
    m.miche(2.0, 10.4, .3, .6), m.table(-1.4, 10.4, 5.0, 2.2, 0, 3.0, .3, False), m.col((-1.4, 10.4, 1.8), (5.0, 2.2, 3.0))
    for x in (-3.2, -1.8, -.4, .7):
        m.bol(x, 10.4, 3.34, .5, "Terre")
    for x, y, e in ((6.8, -10.4, 1.0), (6.9, -8.2, .8), (-11.6, 10.4, 1.2), (-9.4, 10.8, .9)):
        jarre(m, x, y, .3, e, "Terre", True)
    # métier à tisser
    with m.a(6.4, 0.5, .3, -90):
        for s in (-1, 1):
            m.poutre("Wood", (s * 2.6, 0, 0), (s * 2.6, 0, 7.0), .4)
        for z in (1.0, 6.6):
            m.poutre("WoodB", (-3.0, 0, z), (3.0, 0, z), .4)
        m.bx("AccentB", -2.2, -.08, 1.2, 4.4, .16, 2.4), m.bx("Safran", -2.2, -.09, 2.0, 4.4, .18, .5)
        for i in range(15):
            m.poutre("Cloth", (-2.1 + i * .3, 0, 3.6), (-2.1 + i * .3, 0, 6.5), .06)
        m.col((0, 0, 3.5), (6.0, .6, 7.0))
    m.coffre(-8.0, 8.0, .3, 0, (3.4, 1.8, 2.0)), m.coffre(-11.2, 6.2, .3, 90, (2.6, 1.6, 1.6))
    m.pendus(-3.0, 8.0, 11.2, 6, "oignons")
    for x, y in ((-5.0, -3.0), (3.0, 4.0)):
        m.cyl("Cuivre", (x, y, 11.6), (x, y, 9.8), .05, n=5)
        m.tour("Glow", [(.15, 0), (.6, .5), (.45, 1.1), (.1, 1.25)], 8, x, y, 8.6)
        m.tour("Cuivre", [(.75, 9.75), (.1, 10.15)], 8, x, y, 0)
        m.lumiere(x, y, 8.6, 24, 1.3)
    m.point("habitant", 1.0, -4.0, .3), m.point("banquette", -8.6, -3.0, .3), m.point("four", 2.0, 6.0, .3)


def traits(m, x0, x1, z0, z1, sauf=(), n=26):
    """Longues lignes gravées qui serpentent, jamais une ligne lisible en entier (repère du mur)."""
    if m.lod == 2:
        return
    for k in range(n if not m.lod else n // 3):
        x, z = m.u(x0, x1), m.u(z0, z1)
        d = m.rng.choice((0, 0, 0, 1))
        for i in range(m.rng.randrange(3, 9)):
            lg = m.u(.6, 2.6)
            a, b = (x + lg, z) if d == 0 else (x, z + lg * m.rng.choice((-.6, .6))) if d == 1 else (x + lg * .7, z + lg * .5)
            a, b = min(x1, max(x0, a)), min(z1, max(z0, b))
            if not any(q[0] - .4 < (x + a) / 2 < q[1] + .4 and q[2] - .5 < (z + b) / 2 < q[3] + .5 for q in sauf):
                m.poutre("StoneC", (x, -.06, z), (a, -.06, b), .15, .1, haut=(0, 1, 0))
            x, z = a, b
            d = m.rng.choice((0, 0, 1, 2))


@modele("cantelame_maison_graveur", "maison", "Façade couverte de lignes gravées, grand arc sur rue avec établi, parapet en gradins. Aucune ligne lisible en entier.", visitable=False)
def graveur(m):
    b = (-13, 13, -8.6, 12)
    bloc(m, b, 0, 20.0, dict(S=[("p", 0, 0, 6.6, 11.3, dict(cle="Accent")), ("f", -8.4, 14.4, 2.6, 4.0, dict(volets="Accent")), ("f", 8.4, 14.4, 2.6, 4.0, dict(volets="Accent"))],
                              E=[("f", -3, 5, 2.4, 4.0), ("f", 4, 13.6, 2.4, 4.0)], O=[("f", 2, 13.6, 2.4, 4.0), ("n", -3, 4, 2.6, 3.8)], N=[("f", 4, 13, 2.4, 4)]), briques=.05)
    corniche(m, b, 20.0)
    parapet(m, b, 20.4, 1.4, merlons=False)
    with m.cote(b, "S"):
        traits(m, -12.2, 12.2, 2.0, 18.2, [(-11.6, 11.6, 0, 16.0), (-10, -6.8, 14, 19), (6.8, 10, 14, 19)], 26)
        # porche : deux piles et un grand arc en avant de la façade
        for s in (-1, 1):
            m.bx("Wall", s * 8.4 - 1.5, -3.4, -3, 3.0, 3.4, 15.4, g=.03), m.col((s * 8.4, -1.7, 4.7), (3.0, 3.4, 15.4))
            m.bx("StoneB", s * 8.4 - 1.7, -3.6, 8.2, 3.4, 3.7, .5)
            m.bx("Stone", s * 8.4 - 1.7, -3.6, -3, 3.4, 3.7, 4.3, g=.04)
        with m.a(0, -3.4):
            m.arc(-6.9, 6.9, 10.2, 3.4, cle="StoneB", mur="Wall", fleche=5.2, ep=1.1, s=.3, n=13)
            for s in (-1, 1):
                m.bx("Wall", s * 8.4 - 1.5, 0, 12.4, 3.0, 3.4, 3.0)
            m.bx("Wall", -9.9, 0, 15.4, 19.8, 3.4, 1.0), m.bx("StoneB", -10.2, -.35, 16.4, 20.4, 3.8, .5)
            traits(m, -9.4, 9.4, 1.6, 8.0, [(-6.9, 6.9, 0, 17)], 12)
            traits(m, -9.4, 9.4, 12.6, 15.9, [(-5.5, 5.5, 10, 15.4)], 8)
        parapet_z = 16.9
        for x in (-8.6, -6.6, 7.6):
            jarre(m, x, -1.6, parapet_z, .55, "Turq")
        # établi sous l'arc, à droite de la porte
        m.bx("WoodB", 3.9, -2.7, 2.7, 3.0, 2.2, .3), m.col((5.4, -1.6, 1.5), (3.0, 2.2, 3.0))
        for x in (4.1, 6.7):
            m.poutre("Wood", (x, -2.5, -.2), (x, -2.5, 2.7), .28), m.poutre("Wood", (x, -.7, -.2), (x, -.7, 2.7), .28)
        m.bx("Cuivre", 4.3, -2.3, 3.0, 1.8, 1.3, .12)
        for i in range(5):
            m.poutre("Cuivre", (4.4 + i * .5, -.55, 3.0), (4.5 + i * .5, -.7, 4.2), .1)
        for x, z in ((-5.4, 6.0), (-5.4, 3.4)):                  # tablettes de cuivre pendues
            m.bx("Cuivre", x - .9, -.3, z - 1.0, 1.8, .14, 2.0), m.bx("Wood", x - 1.0, -.36, z + 1.0, 2.0, .24, .2)
        lanterne(m, -3.9, 0, 9.4)
        sable(m, -11.4, -3.4, 2.4, .8)
    rondins(m, b, 18.6, "EON", 4.4)
    h = (-12, -1, 1.0, 10.8)
    bloc(m, h, 20.0, 25.0, dict(S=[("f", 0, 21.2, 2.2, 3.0)], E=[("f", 0, 21.2, 2.2, 3.0)]), assise=False, briques=0, cle="Ocre")
    parapet(m, h, 25.0, .6, merlons=False, cle="Ocre")
    for x, y in ((5.0, 6.0), (8.4, 7.6)):
        jarre(m, x, y, 20.0, 1.0)
    linge(m, (-1.0, 4.0, 25.0), (11.6, 4.0, 24.4), 3, .9)
    m.poutre("Wood", (11.6, 4.0, 20), (11.6, 4.0, 24.6), .3)


@modele("cantelame_maison_moucharabieh", "maison", "Grande loge de bois ajouré au-dessus de la ruelle, qui filtre la lumière ; trois niveaux, édicule à coupole.", visitable=False)
def moucharabieh(m):
    b = (-13, 13, -13, 13)
    bloc(m, b, 0, 29.0, dict(S=[("p", 0, 0, 6.6, 11.3, dict(cle="AccentC")), ("f", -9, 4.5, 2.6, 4.4), ("f", 9, 4.5, 2.6, 4.4), ("f", -10.6, 22, 1.8, 4), ("f", 10.6, 22, 1.8, 4)],
                              E=[("f", -5, 5, 2.4, 4), ("f", 5, 14, 3, 5), ("f", -5, 14, 3, 5), ("f", 0, 22.5, 3, 4.4)],
                              O=[("f", 4, 5, 2.4, 4), ("f", -5, 14, 3, 5), ("f", 5, 22.5, 3, 4.4), ("f", -5, 22.5, 3, 4.4)], N=[("f", 0, 14, 3, 5)]), briques=.12)
    corniche(m, b, 29.0)
    parapet(m, b, 29.4, 2.0)
    with m.cote(b, "S"):
        X, Y, z0, z1 = 8.2, 3.4, 14.0, 25.4
        for x in (-7.4, -2.6, 2.6, 7.4):                          # consoles en encorbellement
            m.poutre("Wood", (x, .3, z0 - 3.4), (x, -Y + .3, z0 - .3), .55, .6, arc=.5)
            m.poutre("Wood", (x, .3, z0 - .45), (x, -Y - .2, z0 - .45), .6, .5)
        m.bx("WoodB", -X - .4, -Y - .4, z0 - .2, 2 * X + .8, Y + .5, .6)
        m.bx("Noir", -X + .3, -Y + .65, z0 + .4, 2 * X - .6, Y - .7, z1 - z0 - .5)
        for i in range(4):                                        # trois travées de face
            x = -X + i * 2 * X / 3
            m.poutre("Wood", (x, -Y, z0), (x, -Y, z1), .55)
        for i in range(3):
            a, c = -X + i * 2 * X / 3 + .25, -X + (i + 1) * 2 * X / 3 - .25
            zz = z1 - (1.6 if i != 1 else .8)
            m.bx("WoodB", a, -Y - .05, z0 + .4, c - a, .3, 2.2)
            for k in range(0 if m.lod else 3):
                q = lerp(a, c, (k + .5) / 3)
                m.plaque("Accent", [(q - .6, z0 + 1.5), (q, z0 + .7), (q + .6, z0 + 1.5), (q, z0 + 2.3)], .14, Matrix.Translation((0, -Y - .1, 0)))
            treillis(m, a, c, z0 + 2.8, zz, -Y, .8, .16, "WoodB")
            m.poutre("Wood", (a, -Y - .05, z0 + 2.7), (c, -Y - .05, z0 + 2.7), .35)
            m.poutre("Wood", (a, -Y - .05, zz), (c, -Y - .05, zz), .35)
            m.bx("WoodB", a, -Y - .02, zz, c - a, .25, z1 - zz)
        for s in (-1, 1):                                        # joues
            with m.a(s * X, -Y / 2, 0, 90 if s > 0 else -90):
                m.bx("WoodB", -Y / 2, -.05, z0 + .4, Y, .25, 2.2)
                treillis(m, -Y / 2 + .2, Y / 2 - .2, z0 + 2.8, z1 - 1.0, 0, .8, .16, "WoodB")
                m.bx("WoodB", -Y / 2, -.05, z1 - 1.0, Y, .25, 1.0)
        m.col((0, -Y / 2, (z0 + z1) / 2), (2 * X, Y, z1 - z0))
        # toit de la loge : bardeaux de cuivre
        m.hexa("Cuivre", [(-X - 1.0, -Y - 1.2, z1), (X + 1.0, -Y - 1.2, z1), (X + 1.0, .1, z1), (-X - 1.0, .1, z1)],
               [(-X + .8, -Y * .4, z1 + 2.2), (X - .8, -Y * .4, z1 + 2.2), (X - .8, .1, z1 + 2.2), (-X + .8, .1, z1 + 2.2)])
        for i in range(0 if m.lod else 9):
            x = -X - .4 + i * (2 * X + .8) / 8
            m.poutre("VertGris", (x, -Y - 1.2, z1 + .12), (x * (X - .8) / (X + 1.0), -Y * .4, z1 + 2.32), .16, .12)
        lanterne(m, -4.9, 0, 9.6), lanterne(m, 4.9, 0, 9.6, lum=False)
        jarre(m, 11.0, -1.4, 0, 1.0, "Terre", True), sable(m, -10.0, -.3, 3.2, 1.0)
    rondins(m, b, 27.4, "EO", 4.6)
    h = (-4, 9.5, 0, 10)
    bloc(m, h, 29.0, 32.4, dict(S=[("f", 0, 29.8, 2.4, 2.2)]), assise=False, briques=0, cle="Rose")
    coupole(m, 2.75, 5.0, 32.0, 3.2, 1.8, tambour=.4, pointe=False, n=12)
    for x, y in ((-9.6, 8.4), (-10.0, 4.8), (10.2, -8.6)):
        jarre(m, x, y, 29.0, .9)


@modele("cantelame_maison_verrier", "maison", "Maison de verrier : coupole de verre turquoise, four à verre et cheminée dans la cour, tessons scellés sur le mur.", VERRIER, visitable=False)
def verrier(m):
    b = (-16, 6, -14, 12)
    bloc(m, b, 0, 17.0, dict(S=[("p", 2.6, 0, 6.6, 11.3, dict(cle="Accent")), ("f", -6.0, 4.6, 3.0, 4.8), ("f", -6, 12, 2.0, 3.0), ("f", 4, 12.6, 1.8, 2.6)],
                              O=[("f", -5, 5, 2.6, 4.4), ("f", 5, 5, 2.6, 4.4), ("f", 0, 11.6, 3, 4)], N=[("f", 0, 6, 2.6, 4.4)]), briques=.14)
    # la porte est à x = 0 du modèle : le mur S est centré en x = -5
    corniche(m, b, 17.0)
    parapet(m, b, 17.4, 1.3, merlons=False)
    coupole(m, -5.0, -1.0, 17.0, 8.4, 8.2, "Glass", "Turq", tambour=2.6, fenetres=True, n=20)
    for x, y in ((-13.4, -11.4), (3.4, -11.4), (-13.4, 9.4), (3.4, 9.4)):
        coupole(m, x, y, 17.0, 1.5, 1.2, "Glass", "Turq", tambour=.5, pointe=False, n=8)
    # cour : mur à tessons, four en ruche, cheminée
    for x0, x1, y0, y1 in ((6.0, 16, -14, -12.8), (14.8, 16, -12.8, 12), (6.0, 14.8, 10.8, 12)):
        m.bx("Wall", x0, y0, -3, x1 - x0, y1 - y0, 10.4, g=.04), m.col(((x0 + x1) / 2, (y0 + y1) / 2, 2.4), (x1 - x0, y1 - y0, 10.8))
        m.bx("StoneB", x0, y0 - .1, 7.35, x1 - x0, y1 - y0 + .2, .35)
        lg = x1 - x0 >= y1 - y0
        L = x1 - x0 if lg else y1 - y0
        for i in range(int(L / .75) if not m.lod else 0):
            q = (i + .5) * L / int(L / .75)
            x, y = (x0 + q, (y0 + y1) / 2) if lg else ((x0 + x1) / 2, y0 + q)
            m.tour(m.rng.choice(("Glass", "Turq", "Bleu", "Glass")), [(.22, 0), (.02, m.u(.5, 1.0))], 4, x + m.u(-.2, .2), y + m.u(-.2, .2), 7.65)
    with m.a(10.6, 2.0):
        m.tour("Stone", [(4.0, -3), (4.0, 1.4), (3.7, 3.4), (2.6, 5.2), (1.2, 6.2), (.05, 6.4)], 16)
        for h in (1.4, 3.4, 5.0):
            m.anneau("StoneC", (0, 0, h), {1.4: 4.0, 3.4: 3.7, 5.0: 2.75}[h], .22, 16, 4)
        m.plaque("Charbon", [(-1.2, 0), (1.2, 0), (1.2, 1.2), (.6, 2.0), (-.6, 2.0), (-1.2, 1.2)], .5, Matrix.Translation((0, -3.85, .5)))
        m.plaque("Safran", [(-.8, 0), (.8, 0), (.3, .9), (-.2, .7)], .1, Matrix.Translation((0, -4.13, .55)))
        m.lumiere(0, -5.5, 2, 16, 1.5, (255, 130, 50))
        m.col((0, 0, 1.6), (7.4, 7.4, 9.2))
    m.tour("Stone", [(1.9, -3), (1.5, 18), (1.35, 26.0), (1.75, 26.3), (1.75, 27.2), (1.2, 27.3)], 12, 12.4, 7.6, 0), m.col((12.4, 7.6, 12), (3.2, 3.2, 30))
    for h in (9, 17, 23):
        m.tour("Turq", [(1.82 - h * .019, h), (1.9 - h * .019, h + .3), (1.8 - h * .019, h + .6)], 12, 12.4, 7.6, 0)
    for i, (x, y) in enumerate(((7.6, -10.6), (9.4, -11.2), (13.0, -10.2), (13.4, -6.0))):
        jarre(m, x, y, 0, .9 + .15 * (i % 2), ("Terre", "Turq", "Bleu", "Terre")[i], True)
    with m.a(13.4, -2.4):                                       # râtelier de cannes
        for i in range(4):
            m.poutre("Cuivre", (.9, -1.2 + i * .8, 0), (1.3, -1.2 + i * .8, 6.4), .14)
    rondins(m, b, 15.4, "SO", 4.6)
    with m.cote(b, "S"):
        lanterne(m, 1.9, 0, 9.4)
        sable(m, -9.5, -.3, 2.8, .9)


@modele("cantelame_maison_double", "maison", "Deux familles : un arc de passage entre elles, escalier commun vers la terrasse, une tour à vent. Passage et escalier praticables.",
        visitable=False)
def double(m):
    A, C = (-21, -5.6, -13, 13), (5.6, 21, -13, 13)
    bloc(m, A, 0, 16.0, dict(S=[("f", -2.6, 4.4, 2.8, 4.4, dict(volets="Accent")), ("f", 3.6, 4.4, 2.0, 4.4), ("f", -1, 11, 3.6, 3.8)],
                              E=[("p", -6.0, 0, 6.6, 11.3, dict(cle="Accent", nom="porte_ouest"))], O=[("f", -5, 5, 2.4, 4), ("f", 4, 10.6, 3, 4)], N=[("f", 0, 6, 2.6, 4)]))
    bloc(m, C, 0, 20.0, dict(S=[("f", -2.6, 5, 2.2, 3.6), ("f", 2.6, 5, 2.2, 3.6), ("f", -2.6, 13.4, 3.0, 4.6, dict(volets="AccentC")), ("f", 3.0, 13.4, 3.0, 4.6, dict(volets="AccentC"))],
                              O=[("p", 4.0, 0, 6.6, 11.3, dict(cle="AccentC", nom="porte_est"))], E=[("f", -4, 6, 2.6, 4), ("f", 4, 13, 2.6, 4)], N=[("f", 0, 13, 2.6, 4)]), cle="Rose")
    corniche(m, A, 16.0, True, cotes="SNO")
    corniche(m, C, 20.0, True)
    # la chambre-pont au-dessus du passage
    for y, rz in ((-13, 0), (7.0, 180)):
        with m.a(0, y, 0, rz):
            m.arc(-5.6, 5.6, 11.0, 1.4, cle="StoneB", mur="Wall", fleche=3.6, ep=1.0, s=.3, n=11)
    m.bx("Wall", -5.7, -13, 14.55, 11.4, 1.4, 1.45), m.bx("Wall", -5.7, 5.6, 14.55, 11.4, 1.4, 1.45)
    m.bx("StoneD", -5.7, -11.7, 14.6, 11.4, 17.4, 1.0), m.col((0, -3.0, 15.0), (11.4, 20, 2.0))
    for y in (-9, -5, -1, 3):
        m.poutre("Wood", (-5.7, y, 14.3), (5.7, y, 14.3), .5, .6)
    m.bx("StoneB", -5.9, -13.35, 15.7, 11.8, .5, .4)
    with m.a(0, -13):
        m.plaque("Turq", [(-.9, 15.0), (0, 14.3), (.9, 15.0), (0, 15.7)], .2, Matrix.Translation((0, -.15, 0)))
    # escalier commun au fond du passage, vers la terrasse ouest
    escalier_gres(m, (3.2, 12.4, 0), (-5.6, 12.4, 9.0), 4.4)
    m.bx("Stone", -5.8, 7.2, -3, 1.0, 1.0, 3.2)
    parapet(m, A, 16.4, 2.0, trous=[("E", 6.0, 12.0)])
    parapet(m, C, 20.4, 2.0)
    parapet(m, (-5.6, 5.6, -13, 7), 16.0, 2.0, t=.8, merlons=False, trous=[("E", -9, 9), ("O", -9, 9)])
    # la tour à vent
    t = (10.4, 17.4, 2.0, 9.0)
    bloc(m, t, 20.0, 27.0, {c: [("a", -1.45, 21.6, 2.2, 4.6, dict(fl=1.0)), ("a", 1.45, 21.6, 2.2, 4.6, dict(fl=1.0))] for c in "SENO"}, t=.6, assise=False, briques=0, angles=False)
    m.bx("Noir", 11.1, 2.7, 20, 5.6, 5.6, 6.4)
    for x, y in ((10.6, 2.2), (17.2, 2.2), (17.2, 8.8), (10.6, 8.8)):
        m.tour("WallB", [(.55, 20), (.5, 27.4), (.62, 27.6), (.1, 28.0)], 8, x, y, 0)
    m.bx("StoneB", 10.1, 1.7, 26.9, 7.6, 7.6, .5)
    for i in (-1, 0, 1):
        m.poutre("Wood", (13.9 + i * 1.9, 1.2, 22.0 + .2 * i), (13.9 + i * 1.9, 9.8, 22.0), .22)
    coupole(m, -14.0, 3.0, 16.0, 4.6, 3.6, "Turq", "Blanc", tambour=1.0, pointe=True, n=14)
    jarre(m, -18.6, -9.6, 16.0, 1.0), jarre(m, -16.4, -10.4, 16.0, .7), claie(m, -10.0, -8.0, 16.0, 90)
    linge(m, (7.0, -9.0, 26.0), (19.6, -9.0, 26.0), 4, 1.0)
    for x in (7.0, 19.6):
        m.poutre("Wood", (x, -9.0, 20), (x, -9.0, 26.3), .3)
    rondins(m, A, 14.0, "SO", 4.4), rondins(m, C, 18.0, "SE", 4.4)
    with m.cote(A, "S"):
        auvent_raye(m, -6.2, 1.4, 10.4, 2.4, 1.0, "Safran", "Cloth", 7)
        jarre(m, 5.6, -1.3, 0, .9, "Terre", True), sable(m, -5.6, -.3, 2.6, .8)
    with m.cote(C, "S"):
        lanterne(m, -5.6, 0, 10.0)
        sable(m, 5.6, -.3, 2.6, .9)
    with m.cote(A, "E"):
        lanterne(m, -0.6, 0, 9.6)
    m.point("passage", 0, -4.0, 0), m.point("terrasse", -10.0, 6.0, 16.1)


# ================================================================================================ export
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(modeles, seuls=None):
    os.makedirs(SORTIE, exist_ok=True)
    chemin_m = os.path.join(SORTIE, "manifeste.json")
    for r in modeles:
        nom = r["nom"]
        if seuls and nom not in seuls and not any(nom == s + "_interieur" for s in seuls):
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(r["teint"]), f, prof=3.0 if not r["type"].endswith("interieur") else .4)
        couleurs = {p: m.mailles[p][3] for p in tri}
        mn, mx = bo
        e = dict(nom=nom, type=r["type"], fichier=nom + ".glb", facade="-Y", visitable=r["plus"].get("visitable", False),
                 triangles=dict(total=sum(tri.values()), **tri), taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
                 couleurs_defaut={k: list(m.mailles[k][3]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
                 textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, notes=r["notes"])
        e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
        e["points"], e["lumieres"], e["portes"] = m.points, m.lumieres, m.portes
        if getattr(m, "ouvertures", None):
            e["ouvertures"] = m.ouvertures
        e.update({k: v for k, v in r["plus"].items()})
        vantaux = dict(m.vantaux)
        e["lod"] = []
        for lod in r["lods"]:
            fl = f"{nom}_LOD{lod}.glb"
            _, tl, _ = B.exporter(nom, r["fn"], dict(r["teint"]), os.path.join(SORTIE, fl), lod, None, couleurs, prof=3.0)
            e["lod"].append(dict(fichier=fl, triangles=sum(tl.values())))
        extra = []
        for v, (w, h, cle, gond, style) in vantaux.items():
            _, tv, _ = B.exporter(v, lambda mm: B.vantail(mm, w, h, cle, gond, style), dict(r["teint"]), os.path.join(SORTIE, v + ".glb"), prof=0.0)
            extra.append(dict(nom=v, type="vantail", fichier=v + ".glb", triangles=sum(tv.values()), origine="axe des gonds, au sol", largeur=round(w, 2), hauteur=round(h, 2)))
        # deux lots peuvent tourner : on relit et on fusionne sous verrou
        import fcntl
        with open(chemin_m + ".verrou", "w") as v:
            fcntl.flock(v, fcntl.LOCK_EX)
            d = json.load(open(chemin_m, encoding="utf-8")) if os.path.exists(chemin_m) else {}
            L = {x["nom"]: x for x in d.get("modeles", [])}
            L.update({x["nom"]: x for x in [e] + extra})
            d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y (GLB : Y haut, façade vers +Z). Origine au centre de l'emprise, z = 0 au sol ; socle 3 studs dessous.",
                     angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
                     couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). Glow est un Neon.",
                     modeles=sorted(L.values(), key=lambda x: x["nom"]))
            with open(chemin_m, "w", encoding="utf-8") as fm:
                json.dump(d, fm, indent=1, ensure_ascii=False)
        ko = os.path.getsize(f) // 1024
        print(f"MODELE {nom:36s} {sum(tri.values()):6d} tri LOD {[x['triangles'] for x in e['lod']]} {ko:5d} Ko {e['taille']} z={mn[2]:.1f}..{mx[2]:.1f} {tri} "
              f"col={len(m.collisions)} ouverts={m.ouverts}{'' if max(tri.values()) <= 10000 and ko < 1465 else '  HORS BUDGET'}", flush=True)
    if os.path.exists(chemin_m + ".verrou"):
        os.remove(chemin_m + ".verrou")


# ================================================================================================ rendus
def poser(d, nom, M=None, lod=0, lampes=True):
    e = d[nom]
    M = M or Matrix.Identity(4)
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + (f"_LOD{lod}" if lod else "") + ".glb"))
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            o.data.color_attributes[0].name = "Color"
            o.data.materials.clear()
            tex = e.get("textures", {}).get(p)
            coul = tuple(e.get("couleurs_defaut", {}).get(p, (200, 200, 200)))
            o.data.materials.append(O.matiere_blender(p, (coul, e.get("matieres", {}).get(p, "Fabric"), tex[3:] if tex else None), False, True))
        if not o.parent:
            o.matrix_world = M @ o.matrix_world
    if lampes:
        O.lampes([(M @ Vector(l["position"]), l) for l in e.get("lumieres", [])], k=.9, maxi=30)


def vantaux(d, nom, M=None, angle=100):
    M = M or Matrix.Identity(4)
    for p in d[nom].get("portes", []):
        v = p["vantail"][:-4]
        T = M @ Matrix.Translation(p["pivot"]) @ Matrix.Rotation(math.radians(p["rot_z"] + angle), 4, "Z")
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, v + ".glb"))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                o.data.color_attributes[0].name = "Color"
                o.data.materials.clear()
                k = o.name.split(".")[0]
                o.data.materials.append(O.matiere_blender(k, ((170, 108, 68) if k == "Wood" else (120, 90, 70), "Wood", "bois" if k == "Wood" else None), False, True))
            if not o.parent:
                o.matrix_world = T @ o.matrix_world


def temoin(x, y, z=0.0):
    """Personnage de 5,5 studs."""
    m = O.Modele("temoin", {"_ao": 0, "AccentB": (196, 60, 48), "Cloth": (232, 196, 160), "Wood": (60, 64, 92)})
    for s in (-1, 1):
        m.bx("Wood", s * .55 - .45, -.45, 0, .9, .9, 2.1), m.bx("Cloth", s * 1.45 - .4, -.4, 2.1, .8, .8, 2.0)
    m.bx("AccentB", -1.05, -.55, 2.1, 2.1, 1.1, 2.0), m.bx("Cloth", -.65, -.65, 4.15, 1.3, 1.3, 1.35)
    m.finir()
    O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


SABLE_SOL = (206, 172, 122)


def vue(noms, cam, cible, foc, gens=(), expo=0.0, ouvrir=()):
    def f(d):
        for n in noms:
            poser(d, n)
        for n in ouvrir:
            vantaux(d, n)
        for n in noms:
            if n not in ouvrir and not n.endswith("_interieur") and not d[n].get("visitable"):
                vantaux(d, n, angle=0)
        for p in gens:
            temoin(*p)
        return cam, cible, foc, expo
    return f


def planche(cases, apercu, colonnes=3, lw=560, lh=480):
    os.makedirs(BROUILLON, exist_ok=True)
    nom = os.path.basename(apercu)[:-4]
    f = [os.path.join(BROUILLON, f"{nom}_{i}.png") for i in range(len(cases))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(cases))
    for i in choix:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
        cam, cible, foc, expo = cases[i](d)
        O.ciel(False)
        O.sol("Terre", SABLE_SOL, t=4000, z=-.02, tex=None)
        O.rendre(f[i], cam, cible, foc, (lw, lh), 10, expo=expo)
    if not all(os.path.exists(q) for q in f):
        return
    nl = (len(cases) + colonnes - 1) // colonnes
    T_ = np.full((nl * lh, colonnes * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (nl - 1 - i // colonnes) * lh
        T_[y:y + lh, (i % colonnes) * lw:(i % colonnes + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", colonnes * lw, nl * lh)
    s.pixels.foreach_set(T_.ravel())
    s.filepath_raw, s.file_format = apercu, "PNG"
    s.save()
    print("PLANCHE", apercu)


import numpy as np  # noqa: E402

E, T_ = "cantelame_echoppe", "cantelame_maison_terrasse"
N = lambda s: "cantelame_maison_" + s
CASES = [
    vue([E], (-20, -40, 17), (0, 0, 7), 45, ((1, -13, 0),)),                                                   # 0
    vue([N("tour")], (-46, -82, 34), (0, 0, 22), 45, ((6, -15, 0),)),                                          # 1
    vue([T_], (38, -48, 38), (0, 0, 9), 42, ((0, -16, 0), (1, -2, 13.1))),                                     # 2
    vue([N("graveur")], (-26, -60, 22), (0, 0, 12), 45, ((-3, -15, 0),)),                                      # 3
    vue([N("moucharabieh")], (34, -66, 24), (0, 0, 17), 45, ((3, -18, 0),)),                                   # 4
    vue([N("verrier")], (32, -62, 44), (0, 0, 11), 45, ((0, -18, 0),)),                                        # 5
    vue([N("double")], (-24, -74, 30), (0, 0, 12), 42, ((0, -16, 0),)),                                        # 6
    vue([E, E + "_interieur"], (-6.6, -5.6, 8.4), (3, 4, 4), 19, ((2.0, -1.0, .3),), .5, ouvrir=(E,)),         # 7
    vue([T_, T_ + "_interieur"], (6.8, -10.6, 9.4), (-6, 2, 2.5), 18, ((1.0, -3.0, .3),), .5, ouvrir=(T_,)),   # 8
]

if __name__ == "__main__":
    if "--planche" in ARGS:
        planche(CASES, os.path.join(RACINE, "art", "preview", "carte", "cantelame_lot1.png"))
    else:
        produire(MODELES, ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
