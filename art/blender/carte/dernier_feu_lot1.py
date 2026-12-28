"""Dernier-Feu, lot 1 : les onze modèles de priorité 1 du camp (abris de récupération autour du feu commun).

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- [--only a,b] [--vite]   GLB, LOD1, LOD2, vantail, manifeste
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- --marche                essai de marche (collisions du manifeste)
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- dernier_feu

Contient aussi le socle commun à dernier_feu_lot2.py (teintes, toiles rapiécées, boucliers, lances, os, essai de marche, planche).
S'appuie sur selvent_lot1.py et brechemoulin_outils.py (lus, jamais modifiés). Façade -Y, sol à z = 0, pieux à -3.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import selvent_lot1 as SV  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

B, O = SV.B, SV.O
DOMAINE = "dernier_feu"
SV.DOMAINE = B.DOMAINE = O.DOMAINE = DOMAINE
SORTIE = SV.SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = SV.BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/dernier_feu"
O.MOUSSE, O.HUMIDE = (112, 108, 100), (104, 100, 94)            # cendre au pied, ni mousse ni verdure
ARGS = SV.ARGS
lerp, TAU, P = B.lerp, math.tau, SV.P
grille, corde, piquet, gland = SV.grille, SV.corde, SV.piquet, SV.gland

# -------------------------------------------------------------------------------------------------- teintes
_C = dict(
    Toile=dict(Feutre=(150, 140, 122), FeutreB=(122, 114, 102), FeutreV=(132, 100, 80), FeutreVB=(92, 76, 66), FeutreG=(104, 104, 102),
               Laine=(68, 62, 62), LaineB=(86, 76, 70), Blanc=(188, 180, 162), Peaux=(146, 114, 86), PeauxB=(112, 88, 70), Bande=(140, 72, 56),
               Bleu=(80, 98, 114), Indigo=(66, 72, 92), Ocre=(164, 126, 76), Brique=(128, 72, 58), Vert=(98, 108, 88), Ecru=(180, 168, 142),
               Brun=(104, 82, 64), Prune=(102, 76, 84), Corde=(156, 134, 98), Crin=(52, 44, 40), Cuir=(110, 78, 56), Paille=(170, 148, 100),
               ClothB=(160, 146, 120), Farine=(206, 198, 178), Rouge=(140, 70, 58), Ruban=(150, 54, 44), Cloth=(180, 168, 142), AccentB=(140, 72, 56), Papier=(198, 188, 160), Pain=(196, 150, 112), Fleur=(150, 96, 80),
               Foliage=(112, 118, 92), FoliageB=(134, 134, 104)),
    Bois=dict(Wood=(98, 82, 68), WoodB=(138, 118, 94), Sol=(114, 96, 78), Peint=(122, 74, 60), PeintB=(78, 98, 106), PeintO=(160, 126, 80), PeintE=(178, 164, 136)),
    Os=dict(Os=(214, 202, 174), OsB=(184, 170, 142)),
    Fer=dict(Trim=(80, 78, 80), Etain=(136, 138, 142), Cuivre=(142, 106, 74), Or=(166, 136, 82), Rouille=(128, 82, 56), Bronze=(130, 110, 74)),
    Pierre=dict(Stone=(128, 122, 112), StoneB=(148, 140, 126), StoneC=(100, 94, 90), Craie=(176, 168, 152), Terre=(102, 90, 78), Charbon=(52, 46, 44)),
    Glow=dict(Glow=(236, 122, 40), GlowB=(248, 178, 66), Cire=(224, 190, 130), Glass=(230, 160, 90)),
)
TEINTES = {k: (v, p) for p, d in _C.items() for k, v in d.items()}
TEINTES.update(_matieres=dict(Toile=("Fabric", "torchis"), Tissu=("Fabric", "tapis"), Bois=("Wood", "bois"), Os=("Limestone", "pierre_lisse"),
                              Fer=("Metal", "metal_martele"), Pierre=("Slate", "pierre_champs"), Glow=("Neon", None)),
               _mousse=0.0, _usure=1.0, _ao=.55)
SV.TEINTES = TEINTES
# seconde pièce de tissu pour les grands modèles (dix mille triangles au plus par pièce)
ETOFFES = ("Ecru", "Bande", "Bleu", "Indigo", "Ocre", "Brique", "Vert", "Brun", "Prune", "Corde", "Crin", "Cuir", "Paille", "Cloth", "ClothB", "AccentB", "Papier", "Pain")
DEUX_TOILES = {k: "Tissu" for k in ETOFFES}


def teintes(maison=False):
    return dict(TEINTES)


SV.teintes = teintes
MODELES = SV.MODELES
MODELES.clear()                                                  # les modèles de Selvent ne sont pas produits ici


def modele(nom, type_, notes, dedans=None, portes=(), pieces=None, marche=(), **plus):
    """marche = points (x, y) que le joueur doit atteindre depuis l'extérieur."""
    plus = dict(plus, pieces=pieces or {})
    if marche:
        plus["marche"] = [list(q) for q in marche]
    return SV.modele(nom, type_, notes, dedans, portes, maison=False, maxi=20000, **plus)


# -------------------------------------------------------------------------------------------------- toiles
def nappe(m, cle, f, nu, nv, ep=.26, trous=()):
    """Toile épaisse f(u, v), avec des mailles laissées ouvertes (i, j)."""
    if m.lod:
        nu, nv, trous = max(1, nu // 2), max(1, nv // 2), ()
    w = nu + 1
    pts = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(w)]
    faces = [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(nv) for i in range(nu) if (i, j) not in trous]
    if trous:                                                    # pas de sommet orphelin
        num = {}
        faces = [tuple(num.setdefault(a, len(num)) for a in q) for q in faces]
        pts = [pts[a] for a in num]
    m.toile(cle, pts, faces, ep)


def rapiece(m, f, u, v, du, dv, cle, ep=.3, sens=1):
    """Pièce cousue à cheval sur la toile f, avec ses points de fil."""
    if m.lod:
        return

    def g(a, b):
        q = Vector(f(min(1, max(0, u + a * du)), min(1, max(0, v + b * dv))))
        return tuple(q)
    n = (Vector(g(1, 0)) - Vector(g(0, 0))).cross(Vector(g(0, 1)) - Vector(g(0, 0)))
    n = n.normalized() * sens * .16
    for s in (1, -1):
        grille(m, cle, lambda a, b: tuple(Vector(g(a, b)) + n * s), 2, 2, .07)
    for a, b in [((k + .5) / 4, e) for k in range(4) for e in (0, 1)] + [(e, (k + .5) / 3) for k in range(3) for e in (0, 1)]:
        o = Vector(g(a, b)) + n * 1.35
        d = (Vector(g(a + .02 if a < .5 else a - .02, b)) - Vector(g(a, b))) if a in (0, 1) else (Vector(g(a, b + .02 if b < .5 else b - .02)) - Vector(g(a, b)))
        if d.length > 1e-4:
            d = d.normalized() * .28
            m.poutre("Crin", tuple(o - d), tuple(o + d), .08)


CLES_TOILE = ("Feutre", "FeutreB", "FeutreV", "FeutreG", "Blanc", "Peaux", "Ecru", "FeutreVB", "Brique", "Bleu")


def tente(m, w, y0, y1, hm, hr, cles=CLES_TOILE, porte=(6.4, 9.4), trous=0, travees=3, creux=.55, cx=0.0, col=True, pieces=True, faite="Wood", rabats=True, dehors=True):
    """Tente à faîtage le long de Y, pignon d'entrée en y0 : parois, pans de toit, pignons fermés jusqu'au toit."""
    d = y1 - y0
    prof = [(-w / 2, -.3), (-w / 2 + .45, hm), (0, hr), (w / 2 - .45, hm), (w / 2, -.3)]

    def toit_z(x):
        x = x - cx
        for (a, za), (b, zb) in zip(prof, prof[1:]):
            if a - 1e-6 <= x <= b + 1e-6:
                return lerp(za, zb, (x - a) / max(1e-6, b - a))
        return -.3

    def mou(y, poids):
        t = (y - y0) / d * travees
        return creux * abs(math.sin(math.pi * t)) * poids if not m.lod else 0.0
    k = 0
    for s in range(4):                                           # quatre pans : paroi, toit, toit, paroi
        (xa, za), (xb, zb) = prof[s], prof[s + 1]
        toit = s in (1, 2)
        for i in range(travees):
            ya, yb = lerp(y0, y1, i / travees), lerp(y0, y1, (i + 1) / travees)

            def f(u, v, ya=ya, yb=yb, xa=xa, za=za, xb=xb, zb=zb, s=s):
                y = lerp(ya, yb, u)
                t = v if s < 2 else v
                q = {0: 0, 1: t, 2: 1 - t, 3: 0}[s]              # flèche nulle à la sablière, pleine au faîte
                bombe = (.22 * math.sin(math.pi * v) * math.sin(math.pi * u)) if s in (0, 3) else 0
                return (cx + lerp(xa, xb, v) + (bombe if s == 0 else -bombe), y, lerp(za, zb, v) - mou(y, q * .9 + (.35 * math.sin(math.pi * v) if toit else 0)))
            cle = cles[(k * 3 + s) % len(cles)]
            k += 1
            troue = ((1, 1),) if not toit and (i + s) % 3 < trous else ()
            nappe(m, cle, f, 3, 3, trous=troue)
            if pieces and (i + s) % 2 == 0:
                rapiece(m, f, m.u(.1, .55), m.u(.15, .5) if toit else m.u(.45, .6), m.u(.25, .38), m.u(.2, .34), cles[(k + 4) % len(cles)], sens=1)
        if m.lod == 0 and s in (1, 2):
            for i in range(1, travees):
                y = lerp(y0, y1, i / travees)
                m.tube("Corde", [(cx + lerp(xa, xb, t / 4), y, lerp(za, zb, t / 4) + .2) for t in range(5)], .12, 4)
    # pignons
    pw, ph = porte or (0, 0)
    for y, ouvert in ((y0 + .05, bool(porte)), (y1 - .05, False)):
        xs = [-w / 2, -w / 2 + .45, -pw / 2, 0, pw / 2, w / 2 - .45, w / 2] if ouvert else [-w / 2, -w / 2 + .45, -w / 6, 0, w / 6, w / 2 - .45, w / 2]
        for i, (a, b) in enumerate(zip(xs, xs[1:])):
            bas = ph if ouvert and a >= -pw / 2 - .01 and b <= pw / 2 + .01 else -.3
            cle = cles[(i * 2 + (1 if ouvert else 5)) % len(cles)]

            def g(u, v, a=a, b=b, bas=bas, y=y):
                x = cx + lerp(a, b, u)
                return (x, y, lerp(bas, max(bas + .05, toit_z(x) - .02), v))
            nappe(m, cle, g, 1 if abs(b - a) < 1 else 2, 3)
            if pieces and not ouvert and i % 2:
                rapiece(m, g, .15, .2, .6, .3, cles[(i + 6) % len(cles)])
    if porte and dehors:
        for s in (-1, 1):                                        # montants, rabats roulés, liens
            x = cx + s * (pw / 2 + .25)
            m.cyl("Wood", (x, y0 - .2, -2.6), (x, y0 - .2, ph + .5), .26, .2, 6)
            if rabats:
                m.cyl(cles[2 if s > 0 else 0], (x + s * .7, y0 - .45, .25), (x + s * .5, y0 - .45, ph - .4), .5, .42, 7)
                for z in (ph * .3, ph * .72):
                    m.anneau("Corde", (x + s * .6, y0 - .45, z), .55, .09, 8, 3)
        m.poutre("Wood", (cx - pw / 2 - .8, y0 - .28, ph + .2), (cx + pw / 2 + .8, y0 - .28, ph + .2), .4)
    # charpente apparente
    m.cyl(faite, (cx, y0 - 1.0, hr + .15), (cx, y1 + .7, hr + .15), .3, .26, 7)
    if dehors:
        for y in (y0 - .35, y1 + .35):
            for s in (-1, 1):
                m.cyl("Wood", (cx + s * w * .5 * .62, y, hm + (hr - hm) * .25), (cx - s * 1.1, y, hr + 1.9), .24, .16, 6)
            m.anneau("Corde", (cx, y, hr + .4), .42, .14, 8, 4, "Y")
    if m.lod < 2:                                                # ourlet du bas
        for s in (-1, 1):
            m.tube("Corde", [(cx + s * (w / 2 + .12), lerp(y0, y1, i / 6), .35 + .1 * (i % 2)) for i in range(7)], .2, 4)
    if col:
        for s in (-1, 1):
            m.col((cx + s * (w / 2 - .25), (y0 + y1) / 2, hm / 2), (.7, d, hm))
            m.col_rampe((cx + s * (w / 2 - .45), (y0 + y1) / 2, hm), (cx, (y0 + y1) / 2, hr), d, .5)
        for y, ouvert in ((y0, bool(porte)), (y1, False)):
            for a, b in (((-w / 2 + .3, -pw / 2), (pw / 2, w / 2 - .3)) if ouvert else ((-w / 2 + .3, w / 2 - .3),)):
                m.col((cx + (a + b) / 2, y, hm / 2), (b - a, .5, hm))
            if ouvert:
                m.col((cx, y, (ph + .4 + hr - 2) / 2), (pw, .5, hr - 2 - ph - .4))
    return toit_z


def auvent(m, coins, cles, nu=2, nv=2, mou=.5, pieces=True):
    """Bâche tendue entre quatre coins (avant gauche, avant droit, arrière droit, arrière gauche), en lés rapiécés."""
    a, b, c, d = (Vector(q) for q in coins)
    n = len(cles)
    for i in range(n):
        def f(u, v, i=i):
            t = (i + u) / n
            p = a.lerp(b, t).lerp(d.lerp(c, t), v)
            p.z -= mou * math.sin(math.pi * v) * (.5 + .5 * math.sin(math.pi * u)) if not m.lod else 0
            return tuple(p)
        nappe(m, cles[i], f, nu, nv)
        if pieces and i % 2 == 0:
            rapiece(m, f, .2, m.u(.15, .55), .55, .28, cles[(i + 1) % n])
        if i and not m.lod:
            m.tube("Corde", [tuple(Vector(f(0, t / 4)) + Vector((0, 0, .18))) for t in range(5)], .11, 4)


def frange(m, a, b, n, lg, cles):
    if m.lod:
        return
    a, b = Vector(a), Vector(b)
    for i in range(n):
        gland(m, tuple(a.lerp(b, (i + .5) / n)), lg * m.u(.6, 1.3), cles[i % len(cles)], .2)


def drapeau(m, x, y, z, w, h, cle, cle2, rz=0.0, lambeaux=5):
    """Bannière déchirée pendue à (x, y, z), sans écriture : bandes unies, bas en lambeaux."""
    with m.a(x, y, z, rz):
        for i in range(lambeaux):
            a, b = -w / 2 + w * i / lambeaux, -w / 2 + w * (i + 1) / lambeaux
            bas = -h * (m.u(.6, 1.0))

            def f(u, v, a=a, b=b, bas=bas):
                return (lerp(a, b, u), .3 * math.sin(3 * lerp(a, b, u) + v * 2), lerp(bas + (.9 * u if i % 2 else .9 * (1 - u)) * (1 - v), 0, v))
            nappe(m, cle, f, 2, 5, .2)
            if not m.lod:
                grille(m, cle2, lambda u, v, f=f: tuple(Vector(f(u, .55 + .18 * v)) + Vector((0, -.14, 0))), 2, 1, .08)
        m.cyl("Wood", (-w / 2 - .8, 0, .1), (w / 2 + .8, 0, .1), .25, .22, 6)


# -------------------------------------------------------------------------------------------------- récupération
def pieu(m, x, y, h, r=.35, dx=0.0, dy=0.0, col=True, cle="Wood"):
    m.cyl(cle, (x, y, -3), (x + dx, y + dy, h), r * 1.12, r * .85, 7)
    if not m.lod:
        m.anneau("Corde", (x + dx * .92, y + dy * .92, h - .5), r * 1.05, .1, 8, 3)
    if col:
        m.col((x + dx / 2, y + dy / 2, h / 2), (r * 2, r * 2, h))


def lance(m, a, b, r=.2, fer=True, bout=1.6):
    """Hampe de a vers b, fer en losange au bout, ligature."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    m.cyl("Wood", tuple(a), tuple(b), r, r * .85, 6)
    if fer:
        s = d.orthogonal().normalized()
        t = d.cross(s)
        o = b + d * bout * .4
        pts = [tuple(b - d * .2), tuple(o + s * r * 2.6), tuple(b + d * bout), tuple(o - s * r * 2.6), tuple(o + t * r * .8), tuple(o - t * r * .8)]
        m.ajoute("Etain", pts, ((0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0), (1, 5, 0), (2, 5, 1), (3, 5, 2), (0, 5, 3)))
        m.cyl("Trim", tuple(b - d * .6), tuple(b + d * .1), r * 1.3, r * 1.1, 6)


def lien(m, p, r=.6, axe="Z"):
    for i in range(1 if m.lod else 3):
        q = Vector(p) + Vector({"Z": (0, 0, i * .22), "X": (i * .22, 0, 0), "Y": (0, i * .22, 0)}[axe])
        m.anneau("Corde", tuple(q), r, .13, 10, 4, axe)


def bouclier(m, c, R, rz=0.0, incl=90.0, cle="PeintB", bombe=None, rivets=10):
    """Bouclier rond bombé : disque fermé, cerclage, umbo. incl = 90 : debout, face vers -Y ; 0 : à plat, bombé vers le haut."""
    h = R * .28 if bombe is None else bombe
    with m.a(*c, rz, Matrix.Rotation(math.radians(incl), 4, "X")):
        n = 18 if not m.lod else 10
        dessus = [(R, 0), (R * .72, h * .62), (R * .36, h * .92), (.02, h)]
        dessous = [(.02, h - .22), (R * .36, h * .92 - .22), (R * .72, h * .62 - .22), (R - .06, -.2)]
        m.tour(cle, dessus + dessous + dessus[:1], n)
        m.anneau("Trim", (0, 0, -.08), R, max(.12, R * .055), n, 5)
        m.tour("Etain", [(R * .24, h * .9), (R * .19, h + R * .09), (R * .09, h + R * .14), (.02, h + R * .15)], 10)
        if not m.lod:
            m.anneau("Rouille", (0, 0, h * .66), R * .68, .09, n, 3)
            for i in range(rivets):
                a = TAU * i / rivets
                m.tour("Etain", [(.14, 0), (.1, .14), (.02, .17)], 6, R * .86 * math.cos(a), R * .86 * math.sin(a), h * .32)


def os_long(m, pts, r0, r1, tetes=True, cle="Os", k=7):
    """Os stylisé le long de points : fût effilé renflé aux deux bouts."""
    def r(t):
        return lerp(r0, r1, t) * (1 + .28 * max(0, 1 - t * 9) - .08 * math.sin(math.pi * t))
    m.tube(cle, pts, r, k)
    if tetes and not m.lod:
        for p, q in ((pts[0], r0), (pts[-1], r1)):
            for dx, dy in ((-.45, 0), (.45, .1)):
                m.tour(cle, [(.02, -q * .85), (q * .75, -q * .5), (q * .95, 0), (q * .7, q * .6), (.03, q * .85)], 7, p[0] + dx * q, p[1] + dy * q, p[2])


def vertebre(m, x, y, z, r, rz=0.0):
    with m.a(x, y, z, rz):
        m.tour("Os", [(r * .8, 0), (r, r * .18), (r * .68, r * .55), (r * .95, r * .92), (r * .72, r * 1.1), (.05, r * 1.12)], 9)
        for a in (0, math.pi, math.pi / 2):
            os_long(m, [(r * .6 * math.cos(a), r * .6 * math.sin(a), r * .6), (r * 1.6 * math.cos(a), r * 1.6 * math.sin(a), r * .85), (r * 2.0 * math.cos(a), r * 2.0 * math.sin(a), r * 1.3)], r * .3, r * .14, False)


def rochers(m, pts, col=False):
    """pts = [(x, y, taille)] : pierres de ruine posées, à moitié enfoncées."""
    for x, y, t in pts:
        m.pierre("Stone" if (x + y) % 2 < 1 else "StoneC", (x, y, t * .22), (t * 1.25, t, t * .9), m.u(0, 90))
        if col:
            m.col((x, y, t * .33), (t * 1.2, t * .95, t * .66))


def flamme(m, x, y, z, h, r, cle="Glow", dx=0.0, dy=0.0):
    """Langue de feu tordue et effilée, fermée."""
    n = 3 if m.lod else 6
    ph = m.u(0, TAU)
    pts = [(x + dx * i / n + r * .45 * math.sin(ph + i * 1.3) * i / n, y + dy * i / n + r * .45 * math.cos(ph + i * 1.1) * i / n, z + h * i / n) for i in range(n + 1)]
    m.tube(cle, pts, lambda t: r * (.55 + 1.6 * t) * (1 - t) + .02, 5)


def brasero(m, x, y, z=0.0, e=1.0, portee=22):
    """Cuvette de métal de guerre sur trois pieds, braises et petites flammes."""
    with m.a(x, y, z, 0, None, e):
        for i in range(3):
            a = i * 120 + 90
            m.poutre("Trim", P(1.25, a, 0), P(.7, a, 1.7), .24)
        m.tour("Rouille", [(.5, 1.3), (1.15, 1.75), (1.45, 2.35), (1.22, 2.35), (.95, 1.95), (.02, 1.75)], 12)
        m.anneau("Trim", (0, 0, 2.35), 1.38, .11, 14, 4)
        for i in range(6):
            m.pierre("Glow" if i % 2 else "Charbon", (.6 * math.cos(i * 1.1), .6 * math.sin(i * 1.1), 2.1), (.55, .5, .35), i * 30)
        for i, (dx, dy, h) in enumerate(((0, 0, 1.6), (.45, .2, 1.0), (-.4, -.15, 1.1))):
            flamme(m, dx, dy, 2.05, h, .32 - .04 * i, "GlowB" if i == 0 else "Glow")
    m.col((x, y, z + 1.2 * e), (2.8 * e, 2.8 * e, 2.4 * e))
    m.lumiere(x, y, z + 3.4 * e, portee, 1.5, (255, 140, 60))
    m.point("feu_%d" % (len(m.lumieres)), x, y, z + 2.2 * e)


def paillasse(m, x, y, rz=0.0, z=0.0, cle="Brique", col=True):
    """Natte, matelas de paille, couverture, ballot sous la tête (tête vers +Y)."""
    with m.a(x, y, z, rz):
        m.bx("Paille", -1.9, -3.6, 0, 3.8, 7.2, .2, .04)
        m.biseau("Ecru", (0, 0, .5), (3.2, 6.4, .6), .25)
        m.biseau(cle, (0, -.8, .82), (3.4, 4.4, .36), .15)
        if not m.lod:
            for i in range(3):
                m.bc("Indigo" if cle != "Indigo" else "Ocre", 0, -2.4 + i * 1.4, 1.02, 3.44, .4, .07)
        m.cyl("Vert", (-1.2, 2.5, 1.1), (1.2, 2.5, 1.15), .55, .5, 8)
        if col:
            m.col((0, 0, .45), (3.4, 6.6, .9))


def natte(m, x, y, w, d, cle="Paille", cle2="Brun", z=0.0, rz=0.0):
    with m.a(x, y, z, rz):
        m.bx(cle, -w / 2, -d / 2, 0, w, d, .16)
        if not m.lod:
            for i in range(int(w / 1.4)):
                m.bc(cle2, -w / 2 + .9 + i * 1.4, 0, .17, .22, d - .2, .05)
            for s in (-1, 1):
                for i in range(int(w / .6)):
                    m.bc("Corde", -w / 2 + .3 + i * .6, s * (d / 2 + .2), .07, .12, .5, .08)


def jarre(m, x, y, z=0.0, e=1.0, col=True, cle="Rouille"):
    with m.a(x, y, z, 0, None, e):
        m.tour(cle, [(.45, 0), (1.0, .8), (.95, 1.9), (.5, 2.5), (.62, 2.85), (.45, 2.85), (.05, 2.6)], 10)
        m.anneau("Corde", (0, 0, 2.45), .58, .09, 10, 3)
    if col:
        m.col((x, y, z + 1.4 * e), (1.9 * e, 1.9 * e, 2.8 * e))


def tronc(m, a, b, r, col=True):
    """Tronc couché, bouts clairs, quelques moignons."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    m.cyl("Wood", tuple(a), tuple(b), r, r * .9, 9)
    for p, s, q in ((a, -1, r), (b, 1, r * .9)):
        m.cyl("WoodB", tuple(p - d * .02 * s), tuple(p + d * .08 * s), q * .86, q * .86, 9)
    if not m.lod:
        for t in (.3, .72):
            p = a.lerp(b, t)
            m.cyl("Wood", tuple(p), tuple(p + Vector((-d.y * .5, d.x * .5, r + .25))), r * .3, r * .22, 6)
    if col:
        c = (a + b) / 2
        m.col(tuple(c), ((b - a).length, r * 2, r * 2), math.degrees(math.atan2(d.y, d.x)))


def tas_bois(m, x, y, rz=0.0, w=6.0, h=2.6):
    m.buches(x - w / 2 * math.cos(math.radians(rz)), y - w / 2 * math.sin(math.radians(rz)), w, h, 2.4, rz)
    with m.a(x, y, 0, rz):
        m.col((0, 1.2, h / 2), (w, 2.6, h))


def linge(m, a, b, cles=("Ecru", "FeutreG", "Brique", "Blanc", "Bleu"), n=4):
    """Corde à linge entre deux points, avec des étoffes qui pendent."""
    a, b = Vector(a), Vector(b)
    corde(m, tuple(a), tuple(b), .09, .5)
    for i in range(n):
        t0, t1 = (i + .14) / n, (i + .86) / n
        h = m.u(2.2, 3.6)

        def f(u, v, t0=t0, t1=t1, h=h):
            t = lerp(t0, t1, u)
            p = a.lerp(b, t)
            p.z -= .5 * 4 * t * (1 - t) - .12 + h * (1 - v)
            p.x += .18 * math.sin(u * 7) * (1 - v)
            return tuple(p)
        nappe(m, cles[i % len(cles)], f, 3, 3, .12)


def sol_camp(m, x, y, w, d, cle="Terre", z=0.0):
    """Terre battue un peu plus sombre sous l'abri."""
    k = 20
    m.tour(cle, [(.05, -.4), (1.0, -.38), (.96, .07), (.05, .09)], k, x, y, z, m=Matrix.Diagonal((w / 2, d / 2, 1, 1)))


# ================================================================================================ 1. tente rapiécée
@modele("dernier_feu_tente_rapiecee", "abri", "Tente faite de dix toiles, trous laissés dans les parois, brasero devant ; ouverte, garnie.",
        ouvert=True, porte=[0, -10, 0], marche=[(0, -2), (0, 3)])
def tente_rapiecee(m):
    sol_camp(m, 0, 1, 17, 17)
    tente(m, 17, -5.0, 8.2, 5.6, 14.0, trous=2)
    for s in (-1, 1):
        for y in (-3.6, 6.8):
            corde(m, (s * 8.2, y, 5.4), (s * 10.4, y - .3, .35), .09)
            piquet(m, s * 10.4, y - .3, 0 if s > 0 else 180)
    paillasse(m, -5.6, 3.6, 0, cle="Brique"), paillasse(m, 5.6, 3.6, 0, cle="Bleu")
    m.caisse(5.9, -2.6, 0, (2.2, 2.0, 1.7)), m.sac(-6.2, -2.8, 0, 1.0)
    jarre(m, 0, 6.8, 0, .9)
    SV.lanterne_pendue(m, 0, 2.0, 9.8, 13.6, .7)
    brasero(m, 7.0, -7.9)
    m.sac(-6.6, -6.9, 0, .95)
    m.point("habitant", -4.5, -7.5, 0)


# ================================================================================================ 2. abri bouclier
@modele("dernier_feu_abri_bouclier", "abri", "Éclat de bouclier géant en toit sur deux perches et des pierres ; nattes et paillasses dessous.",
        ouvert=True, porte=[0, -11, 0], marche=[(0, -4), (-2, 2)])
def abri_bouclier(m):
    sol_camp(m, 0, 0, 26, 20)
    # le toit : grand arc de disque cassé, bord avant déchiqueté
    casse = [(-12.2, -8.2), (-8.0, -6.4), (-5.6, -9.4), (-1.2, -7.8), (1.6, -10.2), (5.4, -7.6), (8.4, -8.8), (12.4, -6.6)]

    def bord(t):
        k = min(int(t * 7), 6)
        q = t * 7 - k
        return lerp(casse[k][0], casse[k + 1][0], q), lerp(casse[k][1], casse[k + 1][1], q)

    def f(u, v, dz=0.0):
        xa, ya = bord(u)
        a = math.pi * (1 - u)
        xb, yb = 12.6 * math.cos(a), -1.2 + 11.0 * math.sin(a)  # arc arrière
        x, y = lerp(xa, xb, v), lerp(ya, yb, v)
        z = 14.0 - (y + 8) * .34 + 3.4 * max(0, 1 - (x / 13.0) ** 2 - ((y - .5) / 12.5) ** 2) + dz
        return (x, y, z)
    nappe(m, "PeintB", f, 14, 6, .7)
    if m.lod < 2:
        m.tube("Trim", [f(1, v / 5) for v in range(6)] + [f(1 - u / 16, 1) for u in range(1, 17)] + [f(0, 1 - v / 5) for v in range(1, 6)], .55, 6)
        m.tube("Etain", [f(u / 14, 0, -.02) for u in range(15)], .28, 5)
        # bandes peintes usées et rivets : l'arme d'un géant
        grille(m, "PeintO", lambda u, v: f(lerp(.04, .96, u), lerp(.66, .8, v), .42), 16, 1, .14)
        grille(m, "PeintE", lambda u, v: f(lerp(.44, .56, u), lerp(.06, .62, v), .42), 2, 5, .14)
        for i in range(13):
            x, y, z = f((i + .5) / 13, .93, .42)
            m.tour("Etain", [(.4, -.1), (.28, .26), (.03, .34)], 6, x, y, z)
        def haut(x, y):
            return (x, y, 14.0 - (y + 8) * .34 + 3.4 * max(0, 1 - (x / 13.0) ** 2 - ((y - .5) / 12.5) ** 2) + .42)
        for r, cle, ep_ in ((8.4, "Rouille", .3), (5.4, "Or", .24)):              # cercles du bouclier, cassés à l'avant
            pts = [haut(r * math.cos(t), .8 + r * .92 * math.sin(t)) for t in (math.radians(-50 + 280 * i / 28) for i in range(29))]
            m.tube(cle, [q for q in pts if q[1] > -6.4], ep_, 5)
        for u in (.18, .34, .5, .66, .82):                       # dessous : lattes de bois et énarmes de cuir
            m.tube("Wood", [f(u, v / 6, -.5) for v in range(7)], .24, 5)
        for v in (.34, .7):
            m.tube("Cuir", [f(.14 + .72 * u / 12, v, -.8 - .9 * math.sin(math.pi * u / 12)) for u in range(13)], .3, 5)
    x, y, z = f(.5, .52, .1)
    m.tour("Etain", [(3.0, -.1), (2.5, 1.0), (1.3, 1.7), (.05, 1.95)], 14, x, y, z)
    m.anneau("Trim", (x, y, z + .2), 3.0, .28, 14, 4)
    # deux perches fourchues devant, pierres derrière
    for s in (-1, 1):
        x, y, z = f(.5 + s * .36, .22, -.55)
        pieu(m, x + s * .7, y - .3, z - .5, .55, -s * .7, .3)
        for q in (-1, 1):
            m.cyl("Wood", (x + q * .1, y, z - 1.1), (x + q * .9, y, z + .1), .28, .2, 6)
        lien(m, (x, y, z - 1.7), .62)
        corde(m, (x, y, z - 1.0), (s * 13.4, -9.6, .3), .1), piquet(m, s * 13.4, -9.6, 0 if s > 0 else 180)
    for x in (-8.4, -3.0, 3.2, 8.2):
        yb = -1.2 + 11.0 * math.sqrt(max(0, 1 - (x / 12.6) ** 2)) - 1.0
        u = math.acos(x / 12.6)
        zb = f(1 - u / math.pi, .93)[2] - .4
        z = 0.0
        t = 3.4
        while z < zb - 1.0:
            h = min(1.9, zb - z)
            m.pierre("Stone" if int(z) % 2 else "StoneC", (x + m.u(-.4, .4), yb + m.u(-.3, .3), z + h / 2), (t, t * .8, h * 1.08), m.u(0, 60), .08)
            z += h * .94
            t *= .86
        m.col((x, yb, zb / 2), (2.8, 2.4, zb))
    auvent(m, ((-10.5, 8.0, .2), (-.5, 9.6, .2), (-.5, 8.6, 7.6), (-10.0, 6.9, 7.2)), ("FeutreV", "Feutre", "FeutreG"), mou=.2)
    natte(m, -3.6, 1.8, 9.0, 9.0), natte(m, 5.6, 2.0, 6.0, 8.0, "Ecru", "Brique", rz=8)
    paillasse(m, -5.2, 2.6, 0), paillasse(m, 5.8, 2.4, -10, cle="Indigo")
    jarre(m, -10.4, .6), jarre(m, -9.6, -1.6, 0, .7)
    m.caisse(9.8, -.8, 0, (2.2, 2.0, 1.6), 14), m.panier(9.4, -3.4, 0, "Pain")
    bouclier(m, (11.6, 3.4, 1.9), 2.1, 62, 76, "Peint")
    for i in range(3):
        lance(m, (-11.6 + i * .7, 4.6 - i * .5, 0), (-10.6 + i * .2, 5.4, 8.4 + i * .5), .16)
    brasero(m, 1.0, -5.6, 0, .9)
    m.point("habitant", -6, -5, 0)


# ================================================================================================ 3. hutte d'ossements
@modele("dernier_feu_hutte_ossements", "abri", "Côtes de titan plantées en arceaux, peaux tendues entre elles ; on y entre, foyer et couches.",
        ouvert=True, porte=[0, -11, 0], marche=[(0, -6), (0, -4)])
def hutte_ossements(m):
    PROF = [(10.4, -.3), (10.2, 5.0), (8.9, 10.0), (6.0, 14.4), (.9, 17.4)]

    def rz_(v):
        k = v * 4
        i = min(int(k), 3)
        t = k - i
        return lerp(PROF[i][0], PROF[i + 1][0], t), lerp(PROF[i][1], PROF[i + 1][1], t)

    def v_de_z(z):
        for i in range(4):
            if z <= PROF[i + 1][1]:
                return (i + (z - PROF[i][1]) / (PROF[i + 1][1] - PROF[i][1])) / 4
        return 1.0
    sol_camp(m, 0, 0, 23, 22.6)
    angles = [-112.5 + 45 * i for i in range(9)]
    peaux = ("Peaux", "PeauxB", "FeutreV", "Peaux", "FeutreB", "PeauxB", "FeutreV", "Feutre")
    for i in range(8):
        a0, a1 = angles[i], angles[i + 1]

        def f(u, v, a0=a0, a1=a1):
            r, z = rz_(v)
            r *= 1 - .07 * math.sin(math.pi * u) * math.sin(math.pi * min(1, v * 1.02))
            return P(r - .15, lerp(a0, a1, u), z)
        if i:
            nappe(m, peaux[i], f, 4, 7)
            if i % 2:
                rapiece(m, f, m.u(.15, .45), m.u(.12, .45), .4, .22, peaux[(i + 3) % 8], sens=-1 if f(1, 0)[0] < f(0, 0)[0] else 1)
        else:                                                    # devant : entrée 6 x 9
            v0 = v_de_z(9.4)
            nappe(m, peaux[0], lambda u, v: f(u, lerp(v0, 1, v)), 4, 4)
            for u0, u1 in ((0, .12), (.88, 1)):
                nappe(m, "PeauxB", lambda u, v: f(lerp(u0, u1, u), v * v0), 1, 3)
            if not m.lod:
                for k in range(9):
                    x, y, z = f((k + .5) / 9, v0)
                    gland(m, (x, y - .2, z + .1), .7 if k % 2 else 1.0, "Crin" if k % 2 else "Brique", .2)
    for i in range(8):                                           # les côtes : de la terre au sommet, pointes croisées
        a = angles[i]
        pts = [P(10.6, a, -3)] + [P(rz_(v)[0] + .35, a, rz_(v)[1]) for v in (0.03, .25, .5, .75, .93)] + [P(.4, a, 18.1), P(1.7, a + 180, 19.3)]
        os_long(m, pts, 1.0 if i in (0, 1) else .85, .18, False, "Os", 8)
        if not m.lod:
            x, y, z = P(10.75, a, .3)
            m.tour("OsB", [(1.45, -.3), (1.5, .5), (1.05, 1.3), (.8, 1.5)], 9, x, y, 0)
            lien(m, P(rz_(.5)[0] + .35, a, rz_(.5)[1]), .95)
    m.tour("OsB", [(1.9, 16.7), (1.6, 17.6), (.6, 18.4), (.05, 18.5)], 10)   # couvercle : aucun jour au sommet
    m.tour("PeauxB", [(2.4, 16.3), (2.0, 16.9), (.05, 17.5)], 12)
    if not m.lod:
        for a in range(8):
            corde(m, P(rz_(.5)[0] + .3, angles[a] + 22.5, rz_(.5)[1] - .4), P(rz_(.5)[0] + .3, angles[a] + 67.5, rz_(.5)[1] - .4), .1) if a != 7 and a != 0 else None
    SV.col_mur_rond(m, 10.3, 0, 9.4, 19.0)
    SV.col_toit_rond(m, [(10.3, 9.4), (6.0, 14.4), (1.0, 17.4)])
    for s in (-1, 1):                                            # crânes d'arc et os dressés à l'entrée
        os_long(m, [(s * 4.6, -10.6, -3), (s * 4.5, -10.9, 3.0), (s * 3.9, -11.1, 7.4)], .5, .28, False, "OsB")
        m.col((s * 4.55, -10.8, 3.6), (1.1, 1.1, 7.2))
    # dedans
    natte(m, 0, 0, 10, 10, "PeauxB", "Peaux")
    for x, y in ((-.0, 0),):
        for i in range(9):
            a = TAU * i / 9
            m.pierre("Stone", (x + 1.7 * math.cos(a), y + 1.7 * math.sin(a), .3), (1.0, .9, .7), a * 57)
        for i in range(4):
            m.cyl("Wood", (1.3 * math.cos(i * 1.6), 1.3 * math.sin(i * 1.6), .25), (0, 0, 1.1), .2, .15, 6)
        flamme(m, 0, 0, .3, 2.0, .45, "GlowB"), flamme(m, .5, .3, .3, 1.3, .35), flamme(m, -.4, -.3, .3, 1.1, .3)
        m.col((0, 0, .7), (4.0, 4.0, 1.4))
        m.lumiere(0, 0, 3.0, 30, 1.6, (255, 140, 62))
        m.point("feu", 0, 0, .8)
    paillasse(m, -6.0, 1.6, 0, cle="Brique"), paillasse(m, 6.0, 1.6, 0, cle="Bleu"), paillasse(m, 0, 6.6, 90, cle="Ocre")
    m.caisse(-5.6, -4.6, 0, (2.2, 2.0, 1.7), 30), jarre(m, 5.6, -4.6), jarre(m, 6.9, -3.0, 0, .7)
    m.sac(-4.2, 6.2, 0, .9), m.sac(4.6, 6.0, 0, 1.0)
    for a in (20, 160):
        os_long(m, [P(9.4, a, 9.0), P(9.4, a + 25, 9.2)], .2, .2, True, "OsB", 5)
        for k in range(3):
            x, y, z = P(9.0, a + 5 + k * 7, 9.0)
            corde(m, (x, y, z), (x, y, z - 1.2 - .4 * k), .06)
            m.tour("Cuir", [(.05, 0), (.35, -.3), (.45, -.9), (.05, -1.2)][::-1], 7, x, y, z - 1.2 - .4 * k)
    m.point("habitant", 4, -13, 0)


# ================================================================================================ 4. abri chariot
def chariot_de_guerre(m, x0, x1, y, lg=6.4):
    """Caisse de chariot sans roues, posée sur des billots : flancs ferrés, essieux nus, timon cassé."""
    z = 2.2
    yb, yf = y + lg / 2, y - lg / 2
    for x in (x0 + 2.6, x1 - 2.6):
        for yy in (yf + .8, yb - .8):
            m.pierre("StoneC", (x, yy, .5), (2.2, 1.8, 1.4), m.u(0, 40))
            m.cyl("Wood", (x, yy, 1.0), (x, yy, z - .2), .85, .8, 9)
        m.cyl("Trim", (x, yf - 1.3, 1.9), (x, yb + 1.3, 1.9), .32, .32, 8)
        for yy in (yf - 1.3, yb + 1.3):
            m.cyl("Etain", (x, yy - .15, 1.9), (x, yy + .15, 1.9), .6, .6, 8)
    m.bx("Wood", x0, yf, z - .2, x1 - x0, lg, .6)
    for yy, haut in ((yf, 3.0), (yb - .45, 5.0)):
        for k in range(int(haut / 1.0)):
            m.bx("WoodB", x0, yy, z + .4 + k * 1.0, x1 - x0 - (m.u(0, 1.6) if k > 1 else 0), .45, .94, .05)
    for x in (x0, x1 - .45):
        for k in range(3):
            m.bx("WoodB", x, yf, z + .4 + k * 1.0, .45, lg, .94, .05)
    n = 5
    for i in range(n + 1):
        x = lerp(x0 + .2, x1 - .2, i / n)
        for yy, haut in ((yf - .12, 3.4), (yb + .12, 5.6)):
            m.bc("Trim", x, yy, z + haut / 2, .38, .2, haut)
            m.tour("Etain", [(.22, 0), (.02, .9)], 6, x, yy, z + haut)
    for yy in (yf - .2, yb + .2):
        m.bc("Rouille", (x0 + x1) / 2, yy, z + 1.7, x1 - x0 + .3, .16, .4)
    m.poutre("Wood", (x0 + .2, y, z), (x0 - 2.6, y - .4, .3), .55)
    m.col(((x0 + x1) / 2, y, 2.2), (x1 - x0, lg, 4.4))
    m.col(((x0 + x1) / 2, yb - .2, 5.6), (x1 - x0, .6, 3.2))


@modele("dernier_feu_abri_chariot", "abri", "Chariot de guerre sans roues, bâche tendue devant, linge de l'autre côté ; couches sous la bâche.",
        ouvert=True, porte=[0, -9, 0], marche=[(0, -4), (-3, -2)])
def abri_chariot(m):
    sol_camp(m, -2, -1, 24, 16)
    chariot_de_guerre(m, -10.6, 6.0, 3.8, 6.0)
    zb = 11.2
    for x in (-10.2, -2.4, 5.6):
        pieu(m, x, 6.2, zb + .6, .32, col=False)
    auvent(m, ((-12.0, -7.8, 10.0), (7.4, -7.8, 9.8), (7.0, 6.4, zb), (-11.4, 6.4, zb + .2)), ("FeutreV", "Feutre", "Brique", "FeutreB", "FeutreG"), 2, 4, .8)
    auvent(m, ((-11.4, 7.2, 4.0), (7.0, 7.2, 4.4), (7.0, 6.4, zb), (-11.4, 6.4, zb + .2)), ("FeutreB", "FeutreG", "Feutre", "FeutreV", "FeutreB"), 2, 3, .15, False)
    frange(m, (-12.0, -7.9, 9.9), (7.4, -7.9, 9.7), 24, .7, ("Ocre", "Crin", "Ecru"))
    m.cyl("Wood", (-12.2, -7.8, 10.0), (7.6, -7.8, 9.8), .24, .24, 6)
    for x in (-11.6, 7.0):
        pieu(m, x, -7.8, 10.2, .34)
        corde(m, (x, -7.8, 10.0), (x + (1.6 if x > 0 else -1.6), -8.6, .3), .09), piquet(m, x + (1.6 if x > 0 else -1.6), -8.6, 0)
    paillasse(m, -6.6, -1.8, 90, cle="Brique"), paillasse(m, 2.6, -1.8, 90, cle="Bleu")
    m.tonneau(-10.0, -3.6, 0, .9, 2.4), jarre(m, -10.0, -5.6, 0, .8)
    m.caisse(5.6, -3.4, 0, (1.8, 1.8, 1.5), 12)
    bouclier(m, (-1.4, .65, 4.2), 1.7, 0, 84, "Peint")
    # le linge, à droite
    for y in (-6.0, 6.0):
        pieu(m, 13.0, y, 8.2, .3)
        m.cyl("Wood", (12.2, y, 7.6), (13.8, y, 7.6), .16, .16, 6)
    linge(m, (13.0, -6.0, 7.8), (13.0, 6.0, 7.8))
    jarre(m, 11.2, 1.0, 0, .9, cle="Etain")
    m.seau(10.6, -1.4, 0, 1.3)
    lance(m, (7.0, 6.8, 0), (7.4, 7.0, 12.6), .24)
    drapeau(m, 9.4, 7.0, 12.0, 3.4, 4.6, "Brique", "Ecru", lambeaux=3)
    brasero(m, -0.0, -6.0, 0, .75, 18) if False else brasero(m, 10.4, -6.6, 0, .85)
    m.point("habitant", 0, -10, 0)


# ================================================================================================ 5. foyer commun
def banc_tronc(m, a, R, lg):
    d = math.degrees(lg / 2 / R)
    p, q = P(R, a - d, 1.0), P(R, a + d, 1.0)
    tronc(m, p, q, .9)
    for k in (-.6, .6):
        x, y, _ = P(R, a + d * k, 0)
        m.pierre("StoneC", (x, y, .15), (1.6, 1.3, .9), a)


@modele("dernier_feu_foyer_commun", "feu", "Grand foyer de pierres de ruine et bancs de troncs en anneau : le seul point chaud du camp.",
        ouvert=True, porte=[0, -13, 0], marche=[(0, -7)], ronde=True)
def foyer_commun(m):
    m.tour("Terre", [(.05, -.5), (13.0, -.45), (12.6, .08), (.05, .1)], 36)
    m.tour("Charbon", [(.05, .0), (5.0, .02), (4.6, .2), (.05, .22)], 20)
    for i in range(16):                                          # couronne de pierres taillées dépareillées
        a = i * 22.5
        x, y, _ = P(5.2, a, 0)
        h = m.u(1.1, 1.9)
        with m.a(x, y, 0, a + 90):
            m.biseau(("Stone", "StoneB", "StoneC")[i % 3], (0, 0, h / 2 - .25), (m.u(1.7, 2.1), m.u(1.2, 1.7), h), .28, m.u(-8, 8))
            m.col((0, 0, h / 2 - .1), (2.0, 1.5, h))
    for i in range(7):                                           # bûches dressées en faisceau
        a = i * 360 / 7 + 8
        m.cyl("Wood", P(3.6, a, .2), P(.35, a + 160, 4.4 + (i % 3) * .5), .45, .3, 8)
        m.cyl("Charbon", P(3.65, a, .18), P(2.4, a + 6, 1.5), .5, .42, 8)
    for i in range(22):
        a, r = m.u(0, 360), m.u(.3, 3.8)
        x, y, _ = P(r, a, 0)
        m.pierre("Glow" if i % 3 else "Charbon", (x, y, .35), (m.u(.6, 1.1), m.u(.5, .9), .5), a)
    flamme(m, 0, 0, .5, 7.2, 1.35, "Glow")
    flamme(m, .2, -.2, .5, 5.4, .95, "GlowB")
    for i in range(6):
        a = i * 60 + 20
        x, y, _ = P(1.7, a, 0)
        flamme(m, x, y, .4, m.u(2.8, 4.8), m.u(.55, .85), "Glow", -x * .35, -y * .35)
        x, y, _ = P(2.7, a + 30, 0)
        flamme(m, x, y, .3, m.u(1.2, 2.2), .42, "GlowB" if i % 2 else "Glow")
    m.col((0, 0, 2.5), (7.0, 7.0, 5.0))
    m.col((0, 0, 2.5), (7.0, 7.0, 5.0), 45)
    for a in (-42, 0, 45, 90, 138, 180, 222):                    # bancs : l'entrée reste libre devant
        banc_tronc(m, a, 10.0, 5.6)
    for a in (22, 112, 202):
        x, y, _ = P(11.6, a, 0)
        m.cyl("Wood", (x, y, -.4), (x, y, 1.6), .85, .8, 9)
        m.cyl("WoodB", (x, y, 1.6), (x, y, 1.68), .74, .74, 9)
        m.col((x, y, .8), (1.7, 1.7, 1.6))
    tas_bois(m, 7.0, -8.6, 45, 4.6, 1.9)
    for x, y, n in ((-7.6, -7.2, 3),):
        for i in range(n):
            m.cyl("Wood", (x + i * .6, y - i * .7, .3), (x + 2.6 + i * .5, y + 1.6 - i * .7, .3), .32, .3, 7)
    for i in range(6):
        a = i * 1.1
        x, y, _ = P(8.0, i * 62 + 14, 0)
        m.bol(x, y, .1, .42, "Cuivre")
    m.lumiere(0, 0, 6.0, 60, 2.6, (255, 138, 56))
    m.point("feu", 0, 0, 1.5), m.point("fumee", 0, 0, 8.0), m.point("veillee", 0, -8, 0)
    for i, a in enumerate((-42, 0, 45, 90, 138, 180, 222)):
        m.point("assise_%d" % (i + 1), *P(10.0, a, 1.9))


# ================================================================================================ 6. marmite commune
@modele("dernier_feu_marmite_commune", "auberge", "Auvent ouvert : marmite sur trépied, paillasses au fond, tables, réserve de bois et planche aux contrats (feuilles vierges).",
        ouvert=True, porte=[0, -17, 0], pieces=DEUX_TOILES, marche=[(0, -6), (0, 2), (-8, 3)])
def marmite_commune(m):
    sol_camp(m, 0, 0, 44, 32)
    # toit à deux pans, faîtage le long de X
    X = (-20.5, -10.2, 0.0, 10.2, 20.5)
    for x in X:
        pieu(m, x, -9.6, 11.2, .45)
        pieu(m, x, 11.0, 8.6, .45)
        m.cyl("Wood", (x, -9.6, 11.0), (x, 1.4, 17.0), .28, .26, 6)
        m.cyl("Wood", (x, 1.4, 17.0), (x, 11.0, 8.4), .28, .26, 6)
    for x in (X[0], X[2], X[4]):
        pieu(m, x, 1.4, 17.2, .5, col=x != 0)
        lance(m, (x, 1.4, 17.0), (x, 1.4, 18.8), .24, True, 1.2)
    cles = ("FeutreV", "Feutre", "FeutreG", "Brique", "Peaux", "FeutreB", "Blanc", "FeutreVB")
    auvent(m, ((-21.5, -11.4, 10.6), (21.5, -11.4, 10.6), (21.0, 1.4, 17.4), (-21.0, 1.4, 17.4)), cles, 2, 4, .55)
    auvent(m, ((-21.5, 12.4, 8.0), (21.5, 12.4, 8.0), (21.0, 1.4, 17.4), (-21.0, 1.4, 17.4)), cles[3:] + cles[:3], 2, 3, .4)
    for y, z in ((-11.4, 10.6), (12.4, 8.0), (1.4, 17.5)):
        m.cyl("Wood", (-22.0, y, z), (22.0, y, z), .25, .25, 6)
    frange(m, (-21.4, -11.6, 10.4), (21.4, -11.6, 10.4), 44, .8, ("Ocre", "Brique", "Ecru", "Crin"))
    auvent(m, ((-20.5, 12.6, .2), (20.5, 12.6, .2), (20.5, 12.2, 8.0), (-20.5, 12.2, 8.0)), ("FeutreG", "FeutreB", "Peaux", "Feutre", "FeutreV", "FeutreB", "FeutreG", "Peaux"), 2, 3, .15, False)
    for s in (-1, 1):                                            # demi-pignons et parois arrière

        def g(u, v, s=s):
            y = lerp(-9.8, 11.2, u)
            haut = 11.0 + (y + 9.6) / 11.0 * 6.0 if y < 1.4 else 17.0 - (y - 1.4) / 9.6 * 8.6
            return (s * 20.8, y, lerp(8.2, max(8.3, haut), v))
        nappe(m, "FeutreV" if s < 0 else "Brique", g, 8, 2)
        auvent(m, ((s * 20.7, -1.0, .2), (s * 20.7, 12.4, .2), (s * 20.7, 12.2, 8.2), (s * 20.7, -1.0, 8.2)), ("Feutre", "FeutreB", "FeutreG"), 2, 2, .1, False)
        m.cyl("Wood", (s * 20.7, -1.4, -2), (s * 20.7, -1.4, 13.4), .26, .24, 6)
        m.col((s * 20.7, 5.7, 4.0), (.6, 13.4, 8.0))
    m.col((0, 12.4, 4.0), (41.0, .6, 8.0))
    for p, q, z, zz in ((-11.4, 1.4, 10.6, 17.4), (12.4, 1.4, 8.0, 17.4)):
        m.col_rampe((0, p, z), (0, q, zz), 43.0, .4)
    # la marmite sur son trépied, à gauche de l'allée
    cx, cy = -10.0, -4.6
    for i in range(3):
        a = i * 120 + 90
        lance(m, P(4.4, a, -.6, cx, cy), P(-.5, a, 11.2, cx, cy), .26, True, 1.0)
    lien(m, (cx, cy, 10.2), .7)
    for k in range(9):
        m.anneau("Trim", (cx, cy, 10.1 - k * .55), .3, .08, 8, 3, "Y" if k % 2 else "X")
    m.tour("Trim", [(.9, 2.0), (2.1, 2.5), (2.75, 3.7), (2.55, 5.0), (2.85, 5.45), (2.55, 5.5), (2.35, 5.0), (.05, 4.6)], 18, cx, cy, 0)
    m.tour("Cuivre", [(.05, 4.75), (2.42, 4.95), (.05, 5.0)], 14, cx, cy, 0)
    m.anneau("Rouille", (cx, cy, 3.4), 2.75, .14, 18, 4)
    for s in (-1, 1):
        m.anneau("Trim", (cx + s * 2.85, cy, 4.9), .5, .13, 8, 4, "Y")
        corde(m, (cx + s * 2.7, cy, 5.3), (cx, cy, 6.6), .09, cle="Trim")
    for i in range(10):
        a = i * 36
        x, y, _ = P(2.9, a, 0, cx, cy)
        m.pierre("Stone" if i % 2 else "StoneC", (x, y, .35), (1.4, 1.1, 1.0), a + 90)
    for i in range(5):
        m.cyl("Wood", P(2.2, i * 72, .25, cx, cy), P(.2, i * 72 + 30, 1.2, cx, cy), .3, .22, 7)
        x, y, _ = P(.9, i * 72 + 20, 0, cx, cy)
        flamme(m, x, y, .3, m.u(1.4, 2.4), .45, "GlowB" if i % 2 else "Glow")
    m.cyl("WoodB", (cx + 1.2, cy - .6, 4.6), (cx + 3.4, cy - 2.0, 7.6), .18, .18, 6)
    m.col((cx, cy, 2.8), (5.8, 5.8, 5.6))
    m.lumiere(cx, cy - 3.6, 3.4, 34, 2.0, (255, 138, 56))
    m.point("feu", cx, cy, 1.0), m.point("fumee", cx, cy, 6.5), m.point("aubergiste", cx + 4.4, cy + .6, 0)
    # tables et bancs à droite
    for y in (-5.6, .8):
        m.table(9.6, y, 9.0, 2.8, 0, 3.0)
        for dy in (-2.4, 2.4):
            tronc(m, (5.8, y + dy, .8), (13.4, y + dy, .8), .65)
        for i in range(4):
            m.bol(6.4 + i * 2.0, y + (.5 if i % 2 else -.5), 3.02, .45, "Cuivre" if i % 2 else "WoodB")
        m.cruche(12.6, y, 3.0, .95)
        m.miche(8.0, y + .1, 3.05, .55)
    for i in range(5):                                           # les couches au fond
        paillasse(m, -16.4 + i * 4.6 if i < 3 else 6.0 + (i - 3) * 5.0, 8.0, 0, cle=("Brique", "Bleu", "Ocre", "Indigo", "Vert")[i])
    tas_bois(m, 17.0, -13.6, 0, 6.0, 3.0), tas_bois(m, -17.8, 3.0, 90, 6.0, 2.6)
    m.tonneau(17.6, 7.6, 0), m.tonneau(15.2, 9.6, 0, .9, 2.4), jarre(m, 18.2, 4.6), jarre(m, -18.0, 9.8)
    m.sac(-3.0, 9.8, 0, 1.1), m.sac(-1.2, 10.4, 0, .9)
    with m.a(17.4, -1.4, 0, -74):                                # planche aux contrats : feuilles sans écriture
        for s in (-1, 1):
            pieu(m, s * 3.0, 0, 7.4, .25, col=False)
        for k in range(4):
            m.bx("WoodB", -3.3, -.2, 2.8 + k * 1.05, 6.6, .4, .98, .04)
        for i, (x, z) in enumerate(((-2.4, 3.3), (-.7, 4.9), (.9, 3.2), (2.3, 4.6), (-2.2, 5.7), (1.0, 5.9))):
            m.bx("Papier", x - .6, -.34, z - .65, 1.2, .1, 1.3, .08)
            m.bc("Trim", x, -.42, z + .5, .2, .14, .2)
        m.col((0, 0, 3.6), (6.8, .7, 7.2))
        m.point("contrats", 0, -2.4, 0)
    SV.lanterne_pendue(m, 0, -4.0, 10.8, 13.9, .8), SV.lanterne_pendue(m, 0, 7.0, 9.4, 12.2, .6)
    m.point("habitant", 4, -13, 0)


# ================================================================================================ 7. étal des reliques
def casque(m, x, y, z, rz, cle="Etain"):
    with m.a(x, y, z, rz):
        m.tour(cle, [(.85, 0), (.82, .5), (.62, 1.0), (.3, 1.25), (.03, 1.35)], 10)
        m.anneau("Trim", (0, 0, .15), .85, .1, 10, 4)
        m.bx("Trim", -.12, -.95, .1, .24, .3, .75)


def epee(m, a, b, lg_lame=.5):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = d.orthogonal().normalized()
    t = d.cross(s)
    g = a + d * 1.0
    pts = [tuple(g + s * lg_lame / 2), tuple(g + t * .1), tuple(g - s * lg_lame / 2), tuple(g - t * .1),
           tuple(b + s * lg_lame * .3), tuple(b + t * .07), tuple(b - s * lg_lame * .3), tuple(b - t * .07)]
    m.ajoute("Etain", pts, ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)))
    m.cyl("Cuir", tuple(a), tuple(g), .12, .12, 6)
    m.poutre("Rouille", tuple(g - s * .7), tuple(g + s * .7), .2)
    m.tour("Rouille", [(.02, -.2), (.2, 0), (.02, .2)], 6, *a)


def coffre_cercle(m, x, y, rz=0.0):
    with m.a(x, y, 0, rz):
        m.coffre(0, 0, .1, 0, (5.0, 3.0, 3.0))
        for sx in (-1.9, 0, 1.9):
            m.bc("Trim", sx, -1.56, 1.2, .34, .14, 2.3)
        for z in (.45, 1.9):
            m.bc("Trim", 0, -1.56, z, 5.1, .14, .28)
        m.tour("Or", [(.34, -.1), (.34, .1), (.02, .14)], 8, 0, -1.75, 1.9, m=Matrix.Rotation(math.pi / 2, 4, "X"))


def chaine(m, a, b, fleche, n):
    a, b = Vector(a), Vector(b)
    if m.lod:
        return corde(m, tuple(a), tuple(b), .16, fleche, "Trim")
    for i in range(n):
        t = (i + .5) / n
        p = a.lerp(b, t) - Vector((0, 0, fleche * 4 * t * (1 - t)))
        d = b - a
        with m.a(p.x, p.y, p.z, math.degrees(math.atan2(d.y, d.x))):
            m.anneau("Trim", (0, 0, 0), (b - a).length / n * .62, .1, 8, 4, "Z" if i % 2 else "Y")


@modele("dernier_feu_etal_des_reliques", "marche", "Table longue sous bâche, reliques étiquetées (étiquettes vierges), coffre cerclé enchaîné à un os géant.",
        ouvert=True, porte=[0, -13, 0], pieces=DEUX_TOILES, marche=[(0, -7), (-13, 1)])
def etal_des_reliques(m):
    sol_camp(m, 0, 0, 38, 24)
    for x in (-16.0, -5.6, 5.6, 16.0):
        pieu(m, x, -6.8, 11.6, .4)
        pieu(m, x, 6.6, 14.0, .42)
    auvent(m, ((-17.6, -9.8, 11.0), (17.6, -9.8, 11.0), (17.2, 7.4, 14.6), (-17.2, 7.4, 14.6)), ("FeutreV", "Feutre", "Brique", "FeutreG", "Peaux", "FeutreB", "Indigo"), 2, 4, .7)
    auvent(m, ((-17.2, 11.2, 7.4), (17.2, 11.2, 7.4), (17.2, 7.4, 14.6), (-17.2, 7.4, 14.6)), ("FeutreB", "FeutreG", "Feutre", "Peaux", "FeutreV", "FeutreB", "FeutreG"), 2, 2, .15, False)
    auvent(m, ((-16.6, 11.0, .2), (16.6, 11.0, .2), (16.6, 11.2, 7.4), (-16.6, 11.2, 7.4)), ("Feutre", "FeutreV", "FeutreB", "FeutreG", "Peaux", "Feutre", "FeutreB"), 2, 2, .1, False)
    for y, z in ((-9.8, 11.0), (7.4, 14.7), (11.2, 7.4)):
        m.cyl("Wood", (-18.0, y, z), (18.0, y, z), .26, .24, 6)
    frange(m, (-17.4, -10.0, 10.8), (17.4, -10.0, 10.8), 34, .9, ("Ocre", "Ecru", "Brique", "Crin"))
    m.col((0, 11.1, 3.7), (33.4, .6, 7.4))
    m.col_rampe((0, -9.8, 11.3), (0, 7.4, 14.9), 35.0, .4)
    lance(m, (-16.0, 6.6, 13.6), (-16.0, 6.6, 17.0), .24), lance(m, (16.0, 6.6, 13.6), (16.0, 6.6, 16.6), .24)
    drapeau(m, -16.0, 6.9, 15.6, 3.6, 4.4, "Bleu", "Ecru", lambeaux=3)
    # la table longue et son tapis
    m.table(0, -3.6, 22.0, 3.8, 0, 3.0)
    nappe(m, "Brique", lambda u, v: (lerp(-9, 9, u), lerp(-5.75, -1.45, v), 3.06 if .08 < v < .92 else 2.2), 8, 8, .1)
    zt = 3.15
    casque(m, -9.4, -3.4, zt, 12), casque(m, -7.2, -4.2, zt, -30, "Bronze")
    for i, (x, y, a) in enumerate(((-5.4, -4.4, 8), (-3.0, -3.2, -14), (6.4, -4.6, 22))):
        epee(m, (x, y, zt + .15), (x + 2.6 * math.cos(math.radians(a)), y + 2.6 * math.sin(math.radians(a)) + .2, zt + .15))
    bouclier(m, (.6, -3.6, zt + .05), 1.35, 0, 0, "Peint")
    for x, y in ((3.0, -2.8), (3.9, -4.2), (4.7, -3.0)):
        m.cruche(x, y, zt, m.u(.8, 1.1), m.rng.choice(("Cuivre", "Etain", "Bronze")))
    os_long(m, [(8.0, -2.6, zt + .35), (10.2, -4.4, zt + .35)], .28, .28)
    m.tour("Bronze", [(.75, 0), (.7, .5), (.45, 1.05), (.2, 1.25), (.02, 1.3)], 10, 10.2, -2.8, zt)
    for i in range(10):                                          # étiquettes pendues, sans écriture
        x = -9.6 + i * 2.1
        corde(m, (x, -5.6, 3.0), (x + .1, -5.75, 2.2), .05)
        m.bx("Papier", x - .3, -5.85, 1.45, .7, .08, .8, .06)
    # présentoirs au fond : étagères, faisceaux, boucliers accrochés
    for x in (-9.0, 4.0):
        for z in (2.4, 5.0):
            m.bx("WoodB", x - 4.4, 8.4, z, 8.8, 1.8, .3, .03)
        for s in (-1, 1):
            m.bx("Wood", x + s * 4.4 - .2, 8.6, 0, .4, 1.4, 6.0)
        for k in range(5):
            px = x - 3.4 + k * 1.7
            if k % 2:
                casque(m, px, 9.2, 5.3, k * 20, "Rouille")
            else:
                jarre(m, px, 9.3, 5.3, .55, False, "Cuivre")
            m.caisse(px, 9.3, 2.7, (1.3, 1.2, 1.0), k * 9)
        m.col((x, 9.3, 3.0), (9.2, 1.8, 6.0))
    for x, c in ((-14.0, "PeintB"), (12.0, "Peint"), (-2.4, "PeintO")):
        bouclier(m, (x, 10.4, 4.6 if x != -2.4 else 8.4), 1.9, 0, 90, c)
    # coffre enchaîné à un os planté
    coffre_cercle(m, 12.6, 1.6, -14)
    os_long(m, [(17.0, 1.0, -3), (17.3, 1.4, 2.5), (16.6, 2.2, 7.6)], 1.15, .75, True)
    lien(m, (17.2, 1.3, 2.6), 1.15)
    chaine(m, (14.9, .9, 2.0), (16.6, .7, 2.7), .9, 6)
    chaine(m, (10.3, 2.2, 1.6), (9.2, -.4, .3), .2, 7)
    m.col((17.1, 1.4, 3.6), (2.4, 2.4, 7.2))
    m.point("coffre", 12.2, -1.4, 0), m.point("marchand", -2, .6, 0)
    vertebre(m, -16.0, -.6, 0, 1.3, 20), m.col((-16.0, -.6, .8), (2.8, 2.8, 1.6))
    m.caisse(-13.6, 5.6, 0, (2.6, 2.2, 2.0), 10), m.sac(-15.4, 7.6, 0, 1.0), m.tonneau(16.0, 8.0, 0, .9, 2.4)
    for i in range(3):
        lance(m, (14.6 + i * .8, 8.6, 0), (15.6 + i * .3, 10.2, 9.0 + i * .4), .16)
    SV.lanterne_pendue(m, -8.0, -1.0, 9.2, 12.6, .8), SV.lanterne_pendue(m, 8.0, -1.0, 9.2, 12.6, .8)
    brasero(m, -13.4, -9.8, 0, .8)


# ================================================================================================ 8. forge bâchée
def enclume(m, x, y, z=0.0, rz=0.0):
    with m.a(x, y, z, rz):
        m.cyl("Wood", (0, 0, -.4), (0, 0, 2.0), 1.1, 1.0, 9)
        m.anneau("Trim", (0, 0, 1.6), 1.08, .09, 10, 3)
        m.biseau("Trim", (0, 0, 2.25), (1.9, 1.0, .5), .1)
        m.biseau("Trim", (0, 0, 2.7), (1.0, .7, .5), .1)
        m.biseau("Etain", (.1, 0, 3.3), (2.5, 1.15, .75), .12)
        m.cyl("Etain", (-1.1, 0, 3.4), (-2.5, 0, 3.5), .42, .04, 8)
        m.col((0, 0, 1.85), (2.6, 2.0, 3.7))


def soufflet(m, x, y, z, rz=0.0):
    with m.a(x, y, z, rz):
        for k, (dz, w) in enumerate(((0, 2.2), (1.5, 1.9))):
            m.hexa("WoodB", [(-2.2, -w / 2, dz), (1.6, -.35, dz * .55 + .3 * k), (1.6, .35, dz * .55 + .3 * k), (-2.2, w / 2, dz)],
                   [(-2.2, -w / 2, dz + .28), (1.6, -.35, dz * .55 + .28 + .3 * k), (1.6, .35, dz * .55 + .28 + .3 * k), (-2.2, w / 2, dz + .28)])
        for i in range(3):
            m.hexa("Cuir", [(-2.0, -.95 + i * .04, .25 + i * .42), (1.4, -.3, .3 + i * .2), (1.4, .3, .3 + i * .2), (-2.0, .95 - i * .04, .25 + i * .42)],
                   [(-2.1, -1.02, .62 + i * .42), (1.4, -.3, .5 + i * .2), (1.4, .3, .5 + i * .2), (-2.1, 1.02, .62 + i * .42)])
        m.cyl("Trim", (1.5, 0, .8), (3.2, 0, .8), .3, .18, 8)
        m.poutre("Wood", (-2.2, 0, 1.7), (-3.3, 0, 2.2), .3)


def forge_dedans(m):
    # le four de pierre, encore tiède, et sa cheminée qui perce la bâche
    for k in range(4):
        for i in range(5 - (k > 1)):
            x = -4.0 + i * 2.0 + (.9 if k > 1 else 0) + m.u(-.1, .1)
            m.pierre("Stone" if (i + k) % 2 else "StoneC", (x, 7.3, .5 + k * .95), (2.1, 2.8 - k * .15, 1.15), 0, .05)
    m.bx("Charbon", -3.2, 5.6, 3.7, 6.4, 2.8, .35)
    for i in range(12):
        m.pierre("Glow" if i % 4 == 1 else "Charbon", (-2.2 + (i % 6) * .9, 6.4 + (i // 6) * .8, 4.15), (.8, .7, .45), i * 40)
    m.tour("Trim", [(2.6, 6.4), (1.0, 8.6), (.85, 9.0)], 10, 0, 7.4, 0)
    m.cyl("Trim", (0, 7.4, 8.8), (0, 7.4, 18.2), .75, .7, 9)
    m.tour("Rouille", [(1.35, 18.5), (.2, 19.4), (.02, 19.45)], 9, 0, 7.4, 0)
    for s in (-1, 1):
        m.poutre("Trim", (s * .6, 7.4, 17.8), (s * 1.0, 7.4, 18.6), .16)
    m.col((0, 7.3, 2.1), (10.0, 3.0, 4.2))
    soufflet(m, -7.6, 6.4, 1.4, 8)
    for x in (-9.4, -6.6):
        m.bx("Wood", x, 5.7, 0, .5, 1.4, 1.4)
    m.col((-7.6, 6.4, 1.6), (6.0, 2.4, 3.2))
    m.lumiere(0, 4.4, 4.6, 16, .7, (255, 120, 50))
    m.point("braises_tiedes", 0, 6.6, 4.3)
    enclume(m, -3.4, .6, 0, 20)
    # râtelier d'outils bien rangés, bac de trempe, lingots, lames à finir
    for x in (6.6, 10.2):
        m.bx("Wood", x - .2, 4.6, 0, .45, .45, 6.6)
    m.bx("WoodB", 6.4, 4.75, 5.6, 4.0, .25, .5), m.bx("WoodB", 6.4, 4.75, 3.0, 4.0, .25, .4)
    for i in range(5):
        x = 6.9 + i * .72
        m.cyl("WoodB", (x, 4.55, 2.9), (x, 4.55, 5.7), .11, .11, 6)
        if i % 2:
            m.bc("Trim", x, 4.55, 2.9, .8, .4, .5)
        else:
            for s in (-1, 1):
                m.poutre("Trim", (x, 4.55, 3.4), (x + s * .28, 4.55, 2.2), .14)
    m.col((8.4, 4.8, 3.2), (4.2, .8, 6.4))
    m.bx("WoodB", 5.2, -.4, 0, 3.8, 2.0, 1.7, .03), m.bx("Charbon", 5.45, -.15, 1.55, 3.3, 1.5, .2)
    for z in (.4, 1.35):
        m.bx("Trim", 5.1, -.48, z, 4.0, 2.16, .2)
    m.col((7.1, .6, .85), (3.9, 2.1, 1.7))
    for i in range(7):
        m.bx("Etain", 8.6 - (i % 2) * .2, -5.2 + (i % 3) * .7, (i // 3) * .42, 2.0, .55, .4, .03)
    m.col((9.6, -4.4, .6), (2.2, 2.2, 1.3))
    m.caisse(-9.4, -3.6, 0, (2.6, 2.4, 2.0), -12, "Charbon"), m.tonneau(-9.8, .6, 0, .95, 2.5)
    for i in range(3):
        epee(m, (8.8 + i * .5, 1.6, 0), (9.6 + i * .3, 3.0, 4.8), .55)
    m.table(-8.0, 3.0 - 4.4, 3.6, 2.0, 90, 3.0, 0, False, False) if False else None


@modele("dernier_feu_forge_bachee", "porte_fermee",
        "Forge entière sous une bâche cordée (four, soufflet, enclume, outils). Le pan d'entrée est un vantail fermé par défaut ; suie et braises tièdes.",
        portes=[("bache", 0, -8.6, 0, 8.0, 9.6, "bache", "FeutreG")], pieces=DEUX_TOILES, visitable=True, marche=[(0, -4), (1, 2)])
def forge_bachee(m):
    sol_camp(m, 0, 0, 29, 25)
    m.tour("Charbon", [(.05, -.2), (8.5, -.1), (7.8, .11), (.05, .13)], 20, 0, 3.0, 0)
    tente(m, 25.0, -8.6, 9.8, 7.4, 16.2, ("FeutreG", "FeutreVB", "LaineB", "FeutreB", "FeutreV", "Laine"), (8.0, 9.6), 0, 3, .7, rabats=False)
    forge_dedans(m)
    # cordes qui sanglent la bâche
    for i, y in enumerate((-5.4, -.6, 4.2, 8.4)):
        for s in (-1, 1):
            m.tube("Corde", [(s * (12.5 - .45 + .25), y, 7.4), (s * 6.0, y, 7.4 + 8.8 * .52 - .1), (0, y, 16.6)], .17, 4)
            corde(m, (s * 12.3, y, 7.6), (s * 14.4, y - .5, .3), .15)
            piquet(m, s * 14.4, y - .5, 0 if s > 0 else 180)
    # dehors : une enclume et un soufflet sous une toile, dont les formes se devinent
    def bosse(u, v):
        x, y = lerp(-4.6, 4.6, u), lerp(-2.4, 2.4, v)
        h = 3.6 * math.exp(-((x + 1.9) / 1.5) ** 2 - (y / 1.3) ** 2) + 1.9 * math.exp(-((x - 2.1) / 1.8) ** 2 - ((y - .2) / 1.1) ** 2)
        bord = min(1, 4 * min(u, 1 - u, v, 1 - v))
        return (-9.2 + x, -10.4 + y * .9, .06 + h * bord + .25 * bord * math.sin(x * 2.2))
    nappe(m, "FeutreVB", bosse, 14, 8, .16)
    m.cyl("Trim", (-5.0, -10.3, .5), (-3.6, -10.6, .45), .3, .2, 8)
    for x, y in ((-13.6, -12.3), (-4.8, -12.3), (-13.6, -8.6), (-4.8, -8.6)):
        rochers(m, [(x, y, 1.0)])
    m.col((-9.2, -10.4, 1.2), (8.4, 3.6, 2.4))
    tas_bois(m, 8.8, -12.6, 0, 6.6, 2.4)
    m.tonneau(12.8, -10.6, 0, 1.0, 2.7), m.seau(11.0, -10.4, 0, 1.3)
    m.point("habitant", 4.6, -11, 0)


def vantail_bache(m, w, h, style, cle):
    """Pan de bâche lacé sur un cadre ; origine sur le montant de gauche, ouvre vers -Y."""
    nappe(m, cle, lambda u, v: (.1 + u * (w - .2), -.2 * math.sin(math.pi * u) - .06 * math.sin(u * 17) * (1 - v), .05 + v * (h - .1)), 8, 6, .24)
    for x in (.18, w - .18):
        m.cyl("Wood", (x, .1, .02), (x, .1, h - .05), .18, .18, 6)
    m.cyl("Wood", (.1, .1, h - .3), (w - .1, .1, h - .3), .18, .18, 6)
    for i in range(4):
        z0, z1 = .8 + i * 2.1, .8 + (i + 1) * 2.1
        for a, b in (((.4, z0), (w - .4, z1)), ((w - .4, z0), (.4, z1))):
            m.tube("Corde", [(lerp(a[0], b[0], t / 4), -.42 - .1 * math.sin(math.pi * t / 4), lerp(a[1], b[1], t / 4)) for t in range(5)], .13, 4)
        for x in (.4, w - .4):
            m.anneau("Trim", (x, -.4, z0), .24, .07, 8, 3, "Y")
    rapiece(m, lambda u, v: (.1 + u * (w - .2), -.2 * math.sin(math.pi * u) - .06 * math.sin(u * 17) * (1 - v), .05 + v * (h - .1)), .55, .5, .3, .2, "FeutreB", sens=1)
    m.col((w / 2, 0, h / 2), (w, .5, h))


_vantail_sv = SV.vantail


def _vantail(m, w, h, style, cle):
    return vantail_bache(m, w, h, style, cle) if style == "bache" else _vantail_sv(m, w, h, style, cle)


SV.vantail = _vantail


# ================================================================================================ 9. piquet des montures
def lame_plantee(m, x, y, h, rz=0.0, penche=0.0):
    """Lame géante fichée en terre : lame à arête, garde, fusée liée, pommeau."""
    with m.a(x, y, 0, rz, Matrix.Rotation(math.radians(penche), 4, "Y")):
        hg = h * .74
        w, e = 1.25, .17
        sec = lambda z, k: [(-w * k, 0, z), (0, -e, z), (w * k, 0, z), (0, e, z)]
        m.ajoute("Etain", sec(-3, .65) + sec(hg * .55, .9) + sec(hg, 1.0),
                 [(3, 2, 1, 0), (8, 9, 10, 11)] + [(i + 4 * k, (i + 1) % 4 + 4 * k, (i + 1) % 4 + 4 * k + 4, i + 4 * k + 4) for k in (0, 1) for i in range(4)])
        for s in (-1, 1):
            m.poutre("Trim", (0, s * .2, .1), (0, s * .2, hg - .4), .26, .07, haut=(0, s, 0))
            for k, z in enumerate((hg * .24, hg * .55, hg * .72)):
                q = s * (1 if k % 2 else -1)
                m.plaque("Rouille", [(q * .25, z), (q * 1.0, z + .25), (q * .6, z + .9), (q * .2, z + 1.3)], .08, Matrix.Translation((0, s * .15, 0)))
        m.poutre("Rouille", (-1.9, 0, hg + .2), (1.9, 0, hg + .2), .55, .6)
        for s in (-1, 1):
            m.tour("Trim", [(.02, -.34), (.36, 0), (.02, .34)], 7, s * 1.95, 0, hg + .2)
        m.cyl("Cuir", (0, 0, hg + .4), (0, 0, h - .5), .34, .3, 8)
        for i in range(4):
            m.anneau("Corde", (0, 0, hg + .8 + i * .4), .36, .07, 8, 3)
        m.tour("Rouille", [(.02, -.55), (.55, -.2), (.55, .2), (.02, .55)], 9, 0, 0, h - .2)
    m.col((x, y, h * .4), (1.9, .8, h * .8), rz)


def selle(m, x, y, z, rz=0.0):
    with m.a(x, y, z, rz):
        m.biseau("Cuir", (0, 0, .35), (1.9, 2.4, .6), .28)
        for s in (-1, 1):
            m.biseau("Cuir", (0, s * 1.0, .85), (1.5, .45, .6), .2)
            m.biseau("Brique", (s * 1.05, 0, -.4), (.2, 1.9, 1.6), .08)
            m.anneau("Trim", (s * 1.15, 0, -1.6), .35, .08, 8, 3, "X")


@modele("dernier_feu_piquet_des_montures", "ecurie", "Cordes tendues entre des lames plantées, auge de bouclier retourné, foin et selles.",
        ouvert=True, porte=[0, -14, 0], pieces=DEUX_TOILES, marche=[(0, -4), (0, 3)])
def piquet_des_montures(m):
    sol_camp(m, 0, 0, 44, 27)
    lames = [(-20.0, -7.0, 10.6, 8, 5), (-20.6, 7.4, 11.6, -12, -4), (-7.0, 8.0, 10.0, 5, 3), (6.6, 7.6, 11.8, -6, -5),
             (20.0, 7.0, 10.4, 14, 4), (20.6, -7.2, 11.2, -8, -6)]
    for x, y, h, rz, p in lames:
        lame_plantee(m, x, y, h, rz, p)
    ordre = lames
    for a, b in zip(ordre, ordre[1:]):
        za, zb = min(a[2], b[2]) * .5, min(a[2], b[2]) * .5
        corde(m, (a[0], a[1], za), (b[0], b[1], zb), .18, .7, n=10)
    for i, x in enumerate((-15.0, -3.0, 9.0, 16.0)):             # longes et anneaux où attacher
        y = 7.6
        corde(m, (x, y, 4.2), (x + .6, y - 2.0, .3), .11)
        m.anneau("Trim", (x + .6, y - 2.2, .2), .4, .1, 8, 4)
        m.point("monture_%d" % (i + 1), x, 3.6, 0)
    # auge : un bouclier retourné, plein d'eau sombre, calé par des pierres
    ax, ay = -9.0, 1.6
    m.tour("PeintB", [(.05, .5), (2.6, .9), (4.4, 2.3), (4.05, 2.3), (2.5, 1.2), (.05, .8)], 18, ax, ay, 0)
    m.anneau("Trim", (ax, ay, 2.3), 4.3, .26, 18, 5)
    m.tour("Bleu", [(.05, 1.7), (3.5, 1.85), (.05, 1.95)], 18, ax, ay, 0)
    for i in range(6):
        x, y, _ = P(3.3, i * 60 + 15, 0, ax, ay)
        m.pierre("Stone" if i % 2 else "StoneC", (x, y, .5), (1.6, 1.3, 1.5), i * 60)
    m.col((ax, ay, 1.2), (8.0, 8.0, 2.4))
    m.point("auge", ax, ay - 5, 0)
    # foin, barre aux selles sous une petite bâche, palefrenier
    for x, y, e in ((9.0, 2.0, 1.0), (12.0, 3.6, .8), (-17.0, 2.4, .7)):
        m.tour("Paille", [(2.4, -.3), (2.3, .7), (1.5, 1.7), (.4, 2.2), (.05, 2.3)], 14, x, y, 0, module=lambda a, t, k: 1 + .14 * math.sin(a * 9 + k * 5) + .08 * math.sin(a * 4), m=Matrix.Scale(e, 4))
        m.col((x, y, .9 * e), (4.0 * e, 4.0 * e, 1.8 * e))
    for x in (8.0, 17.0):
        pieu(m, x, -8.6, 8.2, .32)
        pieu(m, x, -3.6, 6.4, .3, col=False)
    auvent(m, ((6.4, -11.0, 8.6), (18.6, -11.0, 8.6), (18.4, -3.0, 6.4), (6.6, -3.0, 6.4)), ("FeutreV", "Feutre", "FeutreG"), 3, 3, .5)
    m.cyl("Wood", (7.6, -6.6, 3.4), (17.4, -6.6, 3.4), .42, .4, 8)
    for x in (8.0, 17.0):
        m.cyl("Wood", (x, -6.6, -2), (x, -6.6, 3.4), .35, .32, 7)
    for i, x in enumerate((9.8, 12.6, 15.4)):
        selle(m, x, -6.6, 3.6, 0)
    m.col((12.5, -6.6, 2.4), (10.0, 2.6, 4.8))
    m.sac(19.0, -4.6, 0, 1.0), m.seau(6.0, -5.0, 0, 1.3), jarre(m, -4.0, -9.0, 0, 1.0, cle="Etain")
    tas_bois(m, -16.0, -10.6, 0, 5.0, 1.8)
    brasero(m, -6.6, -11.2, 0, .8)
    m.point("passeur", 3.0, -9.0, 0)


# ================================================================================================ 10. tente de Tarn
def tarn_dedans(m):
    """Objets cassés rangés avec soin ; aucun outil."""
    SV.carpettes(m, 9.0, .05, ("Prune", "Indigo", "Brique", "Ecru"))
    for x0, rz in ((-11.6, -90), (11.6, 90)):
        with m.a(x0, 4.6, 0, rz):                                # étagère contre la paroi : face vers l'allée
            for s in (-1, 0, 1):
                m.bx("Wood", s * 5.0 - .2, -.5, 0, .4, 1.0, 6.6)
            for z in (1.4, 3.8, 6.2):
                m.bx("WoodB", -5.4, -1.0, z, 10.8, 1.6, .24, .03)
            for z in (1.64, 4.04):
                q = -4.4
                k = 0
                while q < 4.6:
                    g = (k + int(z) + (rz > 0) * 2) % 6
                    if g == 0:                                   # cruche fendue et son tesson
                        m.cruche(q, -.3, z, .9, "Cuivre")
                        m.bx("Cuivre", q + .45, -.8, z, .4, .5, .1, .08)
                    elif g == 1:                                 # bouclier fendu : deux moitiés écartées
                        for s in (-1, 1):
                            m.plaque("PeintB", [(q + s * .12, z), (q + s * .95, z + .25), (q + s * .9, z + 1.1), (q + s * .1 + .12, z + 1.5), (q + s * .3, z + .8)], .2, Matrix.Translation((0, -.3, 0)))
                    elif g == 2:                                 # lame brisée en deux morceaux alignés
                        epee(m, (q - .7, -.55, z + .1), (q + .4, -.45, z + .1), .3)
                        m.poutre("Etain", (q + .6, -.45, z + .1), (q + 1.0, -.4, z + .1), .26, .08)
                    elif g == 3:                                 # casque cabossé
                        casque(m, q, -.3, z, 40, "Rouille")
                    elif g == 4:                                 # lanterne sans verre
                        for s in (-1, 1):
                            for t in (-1, 1):
                                m.bc("Trim", q + s * .35, -.3 + t * .35, z + .55, .09, .09, 1.1)
                        m.bc("Trim", q, -.3, z + 1.12, .85, .85, .1), m.bc("Trim", q, -.3, z + .05, .85, .85, .1)
                        m.anneau("Trim", (q, -.3, z + 1.35), .22, .05, 8, 3, "Y")
                    else:                                        # roue miniature cassée
                        m.anneau("WoodB", (q, -.2, z + .75), .7, .09, 12, 4, "Y", .4, 5.4)
                        for a in (1.0, 2.4, 4.0):
                            m.poutre("WoodB", (q, -.2, z + .75), (q + .65 * math.cos(a), -.2, z + .75 + .65 * math.sin(a)), .1)
                    q += 1.75
                    k += 1
            m.col((0, -.2, 3.2), (11.0, 1.8, 6.4))
    SV.lit_bas(m, -5.4, 11.2, .1, 180, 7.6, 3.8, "Laine", "Prune")
    m.coffre(4.6, 11.6, .1, 0, (4.0, 2.2, 2.2))
    m.bol(3.6, 11.4, 2.7, .5, "Etain"), m.cruche(5.6, 11.5, 2.6, .8, "Bronze")
    SV.table_basse(m, 2.8, 3.0, .12, 2.2, 1.5, False)
    for i in range(5):                                           # tasse brisée posée morceau par morceau
        a = i * 1.3
        m.bx("Cloth", 2.8 + .8 * math.cos(a), 3.0 + .8 * math.sin(a), 1.64, .36, .26, .1, .08)
    m.bol(2.8, 3.0, 1.62, .42, "Cloth")
    SV.coussin(m, 2.8, -.2, .1, "Prune"), SV.coussin(m, 6.0, 3.6, .1, "Indigo")
    brasero(m, -2.6, 2.0, .05, .8, 24)
    SV.lanterne_pendue(m, -5.0, 7.0, 9.4, 12.4, .8), SV.lanterne_pendue(m, 5.0, -2.0, 9.4, 12.4, .8)
    drapeau(m, 0, 12.3, 11.6, 6.0, 6.0, "Prune", "Ecru", lambeaux=4)
    m.point("veuve", 2.6, 6.4, 0), m.point("histoire", 7.6, 4.6, 3.0)


@modele("dernier_feu_tente_de_tarn", "maison", "Tente sombre sous une bannière déchirée ; dedans, des objets cassés rangés sur des étagères.",
        dedans=tarn_dedans, porte=[0, -12.4, 0], marche=[(0, -8), (0, -2), (0, 6)])
def tente_de_tarn(m):
    sol_camp(m, 0, .7, 34, 28.4)
    tente(m, 27.0, -10.0, 13.4, 7.6, 17.2, ("Laine", "FeutreVB", "Indigo", "LaineB", "FeutreG", "Laine"), (6.4, 9.6), 0, 3, .65)
    for s in (-1, 1):
        for y in (-7.6, 1.6, 11.0):
            corde(m, (s * 13.1, y, 7.4), (s * 16.8, y - .6, .3), .13)
            piquet(m, s * 16.8, y - .6, 0 if s > 0 else 180)
        lame_plantee(m, s * 8.6, -12.4, 8.6, 0, s * 6)
    # le mât et la grande bannière au-dessus de l'entrée
    pieu(m, 0, -11.4, 20.6, .5, col=False)
    lance(m, (0, -11.4, 20.3), (0, -11.4, 20.9), .3, True, 1.2)
    drapeau(m, 0, -12.1, 19.9, 10.0, 8.8, "Brique", "Ecru", lambeaux=6)
    for s in (-1, 1):
        corde(m, (s * 5.6, -12.1, 19.9), (0, -11.4, 20.5), .1)
        jarre(m, s * 5.6, -12.2, 0, .8, cle="Etain")
    bouclier(m, (-9.0, -10.4, 3.6), 2.0, 0, 90, "PeintB")
    m.caisse(10.6, -11.4, 0, (2.6, 2.0, 1.8), 8)


# ================================================================================================ 11. tour de guet
@modele("dernier_feu_tour_de_guet", "garde", "Tour de hampes de lances liées, plate-forme couverte à 38 studs, cloche fêlée ; échelle (TrussPart à poser dans Studio).",
        porte=[0, -11, 0], pieces=DEUX_TOILES)
def tour_de_guet(m):
    ZP = 38.0

    def pied(s, t, z):
        k = min(1, max(0, z / ZP))
        r = lerp(7.8, 4.6, k)
        return Vector((s * r, t * r, z))
    for s in (-1, 1):
        for t in (-1, 1):
            for dx, dy, h, deb in ((0, 0, ZP + 8.6, 0), (.55, .1, 30.0, 0), (.1, .55, ZP + 1.0, 12.0)):
                a = pied(s, t, -3) if not deb else pied(s, t, deb)
                b = pied(s, t, h)
                if h > ZP:
                    b = Vector((s * 4.6, t * 4.6, h))
                o = Vector((s * dx, t * dy, 0))
                lance(m, tuple(a + o), tuple(b + o), .34, h == 30.0, 2.2)
            rochers(m, [(s * 8.8, t * 8.0, 2.2), (s * 7.4, t * 9.2, 1.6)])
            for z in (3.0, 12.5, 22.0, 31.5):
                lien(m, tuple(pied(s, t, z) + Vector((s * .2, t * .2, 0))), .78)
            m.col(tuple((pied(s, t, 0) + pied(s, t, ZP)) / 2), (1.2, 1.2, ZP))
    niveaux = (3.0, 12.5, 22.0, 31.5)
    coins = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for i, z in enumerate(niveaux):
        for k in range(4):
            a, b = coins[k], coins[(k + 1) % 4]
            if i or k != 0:
                lance(m, tuple(pied(*a, z)), tuple(pied(*b, z + .25)), .24, False)
            z2 = niveaux[i + 1] if i < 3 else ZP - .5
            if k != 0:
                c, d = (a, b) if (i + k) % 2 else (b, a)
                lance(m, tuple(pied(*c, z + .4)), tuple(pied(*d, z2 - .4)), .2, False)
    # plate-forme de planches et de boucliers
    for k in range(8):
        m.bx("WoodB", -6.0 + k * 1.5, -6.0 + m.u(-.3, .1), ZP - .5, 1.44, 12.0 + m.u(-.1, .4), .5, .03)
    for y in (-4.6, 4.6):
        m.cyl("Wood", (-6.6, y, ZP - .9), (6.6, y, ZP - .9), .42, .4, 7)
    for s in (-1, 1):
        for t in (-1, 1):
            m.poutre("Wood", tuple(pied(s, t, ZP - 6.5)), (s * 6.0, t * 4.6, ZP - .9), .4)
    m.col((0, 0, ZP - .25), (12.2, 12.2, .5))
    for k, (a, b) in enumerate((((-6, -6), (6, -6)), ((6, -6), (6, 6)), ((6, 6), (-6, 6)), ((-6, 6), (-6, -6)))):
        a, b = Vector((*a, 0)), Vector((*b, 0))
        for i in range(4):
            p = a.lerp(b, i / 4)
            m.bx("Wood", p.x - .2, p.y - .2, ZP, .4, .4, 3.6)
        trou = ((0, .3), (.7, 1)) if k == 0 else ((0, 1),)
        for u, v in trou:
            p, q = a.lerp(b, u), a.lerp(b, v)
            for z in (1.8, 3.5):
                m.poutre("WoodB", (p.x, p.y, ZP + z), (q.x, q.y, ZP + z), .28)
            c = (p + q) / 2
            m.col((c.x, c.y, ZP + 1.8), (max(abs(q.x - p.x), .4), max(abs(q.y - p.y), .4), 3.6))
        if k:
            mil = a.lerp(b, .5)
            bouclier(m, (mil.x * 1.04, mil.y * 1.04, ZP + 1.7), 2.1, k * 90, 90, ("Peint", "PeintB", "PeintO")[k - 1])
    # toit fermé à quatre pans de toile
    zb, zs = ZP + 8.4, ZP + 14.2
    C = [(-7.6, -7.6), (7.6, -7.6), (7.6, 7.6), (-7.6, 7.6)]
    for k in range(4):
        a, b = Vector((*C[k], zb)), Vector((*C[(k + 1) % 4], zb))

        def f(u, v, a=a, b=b):
            p = a.lerp(b, u).lerp(Vector((0, 0, zs)), v * .995)
            p.z -= .6 * math.sin(math.pi * u) * (1 - v) * .9
            return tuple(p)
        nappe(m, ("FeutreV", "FeutreG", "Brique", "Feutre")[k], f, 4, 3, .3)
        rapiece(m, f, .2, .15, .3, .3, ("Feutre", "Brique", "FeutreB", "FeutreV")[k])
        m.cyl("Wood", tuple(a), (0, 0, zs + .2), .24, .2, 6)
        m.cyl("Wood", tuple(a), tuple(b), .2, .2, 6)
        frange(m, tuple(a - Vector((0, 0, .1))), tuple(b - Vector((0, 0, .1))), 12, .9, ("Ocre", "Crin", "Ecru"))
    pieu_haut = (0, 0, zs - .6)
    lance(m, pieu_haut, (0, 0, 54.0), .3, True, 2.0)
    drapeau(m, 2.0, 0, 55.0, 3.2, 3.6, "Brique", "Ecru", lambeaux=3)
    # la cloche fêlée
    m.cyl("Wood", (-4.6, -4.6, ZP + 7.4), (4.6, -4.6, ZP + 7.4), .3, .3, 7)
    m.tour("Bronze", [(1.5, -2.4), (1.25, -2.1), (1.0, -1.2), (.8, -.35), (.35, 0), (.02, .05)], 14, 0, -4.6, ZP + 6.6)
    m.tour("Charbon", [(.02, -2.25), (1.2, -2.2), (.02, -1.6)], 12, 0, -4.6, ZP + 6.6)
    m.tube("Charbon", [(.35, -5.75, ZP + 4.3), (.1, -5.85, ZP + 4.8), (.4, -5.6, ZP + 5.3), (.2, -5.5, ZP + 5.8)], .09, 4)
    corde(m, (0, -4.6, ZP + 4.6), (1.6, -4.4, ZP + 2.6), .07)
    m.anneau("Trim", (0, -4.6, ZP + 6.95), .34, .1, 8, 4, "Y")
    # échelle : en façade, légèrement inclinée
    m.echelle((0, -10.4, -.6), (0, -6.3, ZP + 1.6), 2.6, 34 if not m.lod else 8)
    m.point("echelle_bas", 0, -11.0, 0), m.point("echelle_haut", 0, -5.0, ZP), m.point("guetteur", 2.5, -3.0, ZP), m.point("cloche", 0, -4.6, ZP + 5)
    SV.lanterne_pendue(m, 4.4, -4.4, ZP + 5.6, ZP + 7.6, .8)
    brasero(m, -8.6, -10.2, 0, .7, 18)


# ================================================================================================ essai de marche
def marche(domaine_sortie=None):
    """Un joueur (rayon 1, haut 5,5) part de devant la porte et doit atteindre les points `marche` ; portes supposées ouvertes."""
    d = {e["nom"]: e for e in O.lire_manifeste()["modeles"]}
    pas, R, bilan = .5, 1.0, []
    for nom, e in d.items():
        if not e.get("marche"):
            continue
        boites = list(e["collisions"])
        if e.get("interieur"):
            boites += d[e["interieur"][:-4]]["collisions"]
        obst = []
        for b in boites:
            c, t = Vector(b["centre"]), Vector(b["taille"])
            M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(b["rot_z"]), 4, "Z") @ Matrix.Rotation(math.radians(b["pente"]), 4, "X")
            coins = [M @ Vector((i * t.x / 2, j * t.y / 2, k * t.z / 2)) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
            obst.append((M.inverted(), t / 2, min(q.x for q in coins), max(q.x for q in coins), min(q.y for q in coins), max(q.y for q in coins), min(q.z for q in coins), max(q.z for q in coins)))
        cache = {}

        def libre(i, j):
            if (i, j) not in cache:
                x, y = i * pas, j * pas
                proches = [o for o in obst if o[2] - R < x < o[3] + R and o[4] - R < y < o[5] + R and o[7] > 1.3 and o[6] < 5.4]
                pts = [(x, y)] + [(x + R * math.cos(k * TAU / 8), y + R * math.sin(k * TAU / 8)) for k in range(8)]
                ok = True
                for Mi, h, *_ in proches:
                    for px, py in pts:
                        for z in (1.4, 2.4, 3.4, 4.4, 5.4):
                            q = Mi @ Vector((px, py, z))
                            if abs(q.x) <= h.x and abs(q.y) <= h.y and abs(q.z) <= h.z:
                                ok = False
                                break
                        if not ok:
                            break
                    if not ok:
                        break
                cache[i, j] = ok
            return cache[i, j]
        my = e["emprise"]["min"][1]
        depart = (0, round((min(my, -1) - 2) / pas))
        lx = max(abs(e["emprise"]["min"][0]), e["emprise"]["max"][0]) / pas + 8
        ly = max(abs(my), e["emprise"]["max"][1]) / pas + 8
        vus, file = {depart}, [depart]
        while file:
            i, j = file.pop()
            for q in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if q not in vus and abs(q[0]) <= lx and abs(q[1]) <= ly and libre(*q):
                    vus.add(q), file.append(q)
        rates = [p for p in e["marche"] if not any((round(p[0] / pas) + a, round(p[1] / pas) + b) in vus for a in range(-2, 3) for b in range(-2, 3))]
        bilan.append((nom, rates))
        print(f"MARCHE {'ok    ' if not rates else 'BLOQUE'} {nom:38s} {len(e['marche'])} points {('manqués ' + str(rates)) if rates else ''}", flush=True)
    print("== essai de marche :", sum(1 for _, r in bilan if r), "modèle(s) bloqué(s) sur", len(bilan))


# ================================================================================================ planche
_sol = O.sol
O.sol = lambda cle, rgb=None, **kw: _sol(cle, (118, 112, 102), **kw)


def seul(nom, az=26, el=15, k=1.0, gens=(), z=None):
    e = {q["nom"]: q for q in O.lire_manifeste()["modeles"]}[nom]
    mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
    cz = z if z is not None else mx.z * .38
    R = math.hypot(mx.x - mn.x, mx.z) * .5
    d = max(R * 3.0, 34) * k
    a, b = math.radians(az), math.radians(el)
    cam = (d * math.sin(a) * math.cos(b), -d * math.cos(a) * math.cos(b), cz + d * math.sin(b))
    p = e.get("porte") or [0, mn.y, 0]
    return SV.vue([(nom, 0, 0, 0)], cam, (0, 0, cz), 42, gens or ((-4.0, min(p[1], mn.y) - .5, 0),))


def lancer(lot, cases, sortie, cols=3):
    """Point d'entrée d'un script de lot."""
    if "--planche" in ARGS:
        SV.planche(cases(), sortie, cols, (480, 360), 10)
    elif "--vues" in ARGS:                                       # rendus d'essai, dans le brouillon
        noms = ARGS[ARGS.index("--vues") + 1].split(",")
        ap, SV.O.APERCU = SV.O.APERCU, BROUILLON
        SV.planche([seul(n, 26, float(ARGS[ARGS.index("--el") + 1]) if "--el" in ARGS else 15) for n in noms], ARGS[ARGS.index("--sortie") + 1], min(3, len(noms)), (440, 330), 8)
    elif "--marche" in ARGS:
        marche()
    else:
        seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
        SV.produire(seuls, lot, "--vite" in ARGS)
        chemin = os.path.join(SORTIE, "manifeste.json")
        d = json.load(open(chemin, encoding="utf-8"))
        d["couleurs"] = "Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct). La pièce Glow est un Neon (le feu, seule chaleur du camp)."
        d["textures_source"] = "art/export/batiments/textures"
        for e in d["modeles"]:
            if e.get("porte") and e["nom"] == "dernier_feu_forge_bachee":
                e["notes"] = e["notes"]
        with open(chemin, "w", encoding="utf-8") as f:
            json.dump(d, f, indent=1, ensure_ascii=False)


def cases_lot1():
    n = "dernier_feu_"
    return [seul(n + "tente_rapiecee"), seul(n + "abri_bouclier", -30, 27), seul(n + "hutte_ossements", 22),
            seul(n + "abri_chariot", 34, 14, .95), seul(n + "foyer_commun", 18, 30, 1.1), seul(n + "marmite_commune", -24, 13, .9),
            seul(n + "etal_des_reliques", 22, 13, .9), seul(n + "forge_bachee", 28), seul(n + "piquet_des_montures", -20, 24, .85),
            seul(n + "tente_de_tarn", 26), seul(n + "tour_de_guet", 28, 10, 1.15, z=27),
            SV.vue([(n + "tente_de_tarn", 0, 0, 0)], (0, -9.2, 9.0), (1.0, 6, 3.6), 17, ((-7, 1, 0),), True, 1.1)]


if __name__ == "__main__":
    lancer(1, cases_lot1, "dernier_feu_lot1.png")
