"""Yggdrakhan, Cœur-Racine (fiche 77, boss) : un dragon fait d'un arbre millénaire enroulé.

Lignes de force : tout le corps est du bois tordu (troncs à torons, `tordu`) ; le poitrail est une vraie cage de racines ouverte sur la
graine-cœur ; la gueule est une bûche fendue dont l'aubier clair fait les dents ; les ailes sont des dômes de feuillage sur trois branches.
Repère : avant -Y, haut +Z, gauche du monstre +X. Unité : le stud."""
import math

from mathutils import Matrix, Vector as V

from anatomie_b import meche
from dragon_coeur_racine_mouvements import ANIMATIONS, EFFETS  # noqa: F401 (lus par le kit)
from sculpture_b import courbe, hasard

ID = "dragon_coeur_racine"
MORPHOTYPE = "Quadrupede"
HAUTEUR = 12.5
TRIANGLES = 10500
RANG = "boss"
CACHEES = ("Arbre",)
VUE = (32, 8)

ARTICULATIONS_EN_PLUS = {
    "Cou2": "Cou", "Cou3": "Cou2", "Tete": "Cou3",                    # cou en trois tronçons de tronc
    "Barbe": "Machoire",
    "Queue3": "Queue2", "Queue4": "Queue3",
    "Graine": "Poitrine", "GraineG": "Graine", "GraineD": "Graine",   # la graine bat : ses deux lobes s'écartent
    "Ruine": "Colonne",
    "AileG": "Poitrine", "AileD": "Poitrine",
    "BoutAileG": "AileG", "BoutAileD": "AileD",                       # branche maîtresse haute
    "RameauMiG": "AileG", "RameauMiD": "AileD",                       # branche maîtresse du milieu
    "RameauBasG": "AileG", "RameauBasD": "AileD",                     # branche maîtresse basse
    "Arbre": "Colonne",                                               # caché dans le tronc, ne sort qu'à la mort
    "LuciolesA": "Racine", "LuciolesB": "Racine",                     # deux orbites de quatre
}

MATIERES = {
    "ecorce_sombre": {"hex": "#35241A", "matiere": "ecorce"},         # C1
    "ecorce_mi": {"hex": "#523925", "matiere": "ecorce"},             # C1 + C2
    "ecorce": {"hex": "#6D4C2F", "matiere": "ecorce"},                # C2
    "ecorce_claire": {"hex": "#8A6845", "matiere": "ecorce"},         # C2 + C5
    "mousse": {"hex": "#3C6E37", "matiere": "mousse"},                # C3
    "feuille_sombre": {"hex": "#2C5230", "matiere": "feuille"},       # C3 à l'ombre
    "feuille": {"hex": "#3C6E37", "matiere": "feuille"},              # C3
    "feuille_claire": {"hex": "#639846", "matiere": "feuille"},       # C3 + C4
    "pousse": {"hex": "#9BD35A", "matiere": "feuille"},               # C4
    "aubier": {"hex": "#D7C49E", "matiere": "bois"},                  # C5
    "pierre": {"hex": "#D7C49E", "matiere": "pierre"},                # C5
    "pierre_ombre": {"hex": "#A8977A", "matiere": "pierre"},          # C5 à l'ombre
    "gueule": {"hex": "#2E1C18", "matiere": "peau"},
    "gencive": {"hex": "#7A4A3A", "matiere": "peau"},
    "graine": {"hex": "#7CFFB2", "matiere": "lueur"},                 # C6
    "graine_ombre": {"hex": "#4CCB88", "matiere": "lueur"},           # C6 à l'ombre : le Neon n'a pas de facettes, on les peint
    "nervure": {"hex": "#9BD35A", "matiere": "lueur"},                # C4
}

BOIS = ("ecorce_sombre", "ecorce_mi", "ecorce", "ecorce_claire")
Z = V((0, 0, 1))


# ---------------------------------------------------------------------------------------------------------------- outils
def tordu(m, sections, lobes=4, pas=3, tour=0.35, creux=0.26, tons=BOIS, mousse=None, depart=0.0, **k):
    """Tronc à torons : section à `lobes` bourrelets de `pas` points, qui vrille de `tour` tour d'un bout à l'autre. Le creux entre deux
    torons est sombre, l'arête éclairée est claire. mousse = (hauteur mini, part de faces) : plaques de mousse sur le dessus."""
    nb, n = len(sections), lobes * pas
    prof = {}
    for i in range(nb):
        a = (depart + tour * i / (nb - 1)) * math.tau
        prof[i] = []
        for j in range(n):
            r = 1 - creux if j % pas == 0 else 1.0
            th = a + j / n * math.tau
            prof[i].append((math.cos(th) * r, math.sin(th) * r))

    def peintre(f):
        a = (depart + tour * min(f.i + 0.5, nb - 1) / (nb - 1)) * math.tau
        ph = ((math.atan2(f.h, f.c) - a) % (math.tau / lobes)) / (math.tau / n)     # 0 = creux, puis les facettes du toron
        if mousse and f.h > mousse[0] and hasard(round(abs(f.p.x), 2), round(f.p.y, 2)) < mousse[1] * 2 - 1:
            return "mousse"
        if ph < 0.95:
            return tons[0] if f.h < 0.35 else tons[1]
        if f.h < -0.6:
            return tons[1]
        if ph > pas - 0.95:
            return tons[1] if f.h < 0.2 else tons[2]
        return tons[3] if f.h > 0.35 else tons[2]
    m.loft(sections, peintre, n=n, profils=prof, **k)


def racine(m, pts, r, tons=("ecorce_sombre", "ecorce", "ecorce_claire"), n=5, k=1, **o):
    """Racine isolée : dessous sombre, dessus clair."""
    sec = [(p, q, q) for p, q in zip(pts, r)]
    if k > 1:
        sec = courbe(sec, k)
    o.setdefault("debut", "rien")
    o.setdefault("fin", "pointe" if sec[-1][1] < 0.02 else "rien")
    if o["fin"] == "pointe":
        sec[-1] = (sec[-1][0], 0, 0)
    m.loft(sec, lambda f: tons[0] if f.h < -0.25 else tons[2] if f.h > 0.45 else tons[1], n=n, **o)


def liane(m, axe, a0, tours, r, tons=("ecorce_sombre", "ecorce", "ecorce_claire"), k=3, n=5, **o):
    """Racine enroulée autour d'un membre : axe = [(centre, rayon)], angle de départ et nombre de tours. Les bouts rentrent dans le bois."""
    A = courbe([(c, q) for c, q in axe], k)
    pts, ray = [], []
    for i, (c, q) in enumerate(A):
        s = i / (len(A) - 1)
        t = (A[min(i + 1, len(A) - 1)][0] - A[max(i - 1, 0)][0]).normalized()
        x = V((1, 0, 0)) - t * t.x
        x.normalize()
        y = t.cross(x)
        a = (a0 + tours * s) * math.tau
        bord = 0.72 if i in (0, len(A) - 1) else 0.98
        pts.append(c + (x * math.cos(a) + y * math.sin(a)) * q * bord)
        ray.append(r * (0.8 + 0.4 * math.sin(math.pi * s)))
    racine(m, pts, ray, tons=tons, n=n, bruit=0.05, fin="rien", **o)


def eclat(m, p, d, L, r, plat=0.55, cote=(1, 0, 0)):
    """Dent : écharde d'aubier, large dans le sens de la mâchoire, mince en travers, plantée dans la gencive."""
    p, d = V(p), V(d).normalized()
    b = V((0, 0.12 * hasard(p.y, L) * L, 0))
    m.loft([(p - d * L * 0.2, r * plat, r), (p + d * L * 0.45 + b, r * plat * 0.8, r * 0.72), (p + d * L + b * 2, 0, 0)], lambda f: "aubier", n=4, debut="rien", fin="pointe", cote=cote)


def deplacer(m, arts, M):
    """Déplace d'un bloc tout ce que portent ces articulations (pivots compris)."""
    for (a, _), bm in m.groupes.items():
        if a in arts:
            for v in bm.verts:
                v.co = M @ v.co
    for a in arts:
        if a in m.pivots:
            m.pivots[a] = M @ m.pivots[a]
    m._ouverts = [((a, q, [M @ p for p in pts] if a in arts else pts), mir) for (a, q, pts), mir in m.__dict__.get("_ouverts", [])]


def volume(m, faces, role=None):
    """Volume fermé décrit face par face : [(rôle, points)], retourné vers l'extérieur."""
    c = sum((V(p) for _, f in faces for p in f), V()) / sum(len(f) for _, f in faces)
    vol = 0
    for _, f in faces:
        for q in range(1, len(f) - 1):
            vol += (V(f[0]) - c).dot((V(f[q]) - c).cross(V(f[q + 1]) - c))
    m._verser([(m._art, role or r, [V(p) for p in (f if vol > 0 else reversed(f))]) for r, f in faces])


def feuille(m, base, direction, normale, L, l, tons=("feuille", "feuille_claire"), pli=0.4, tombe=0.25, ventre=0.42):
    """Feuille pliée le long de sa nervure, fermée, en 6 triangles : une moitié claire, une moitié plus sombre, dessous à l'ombre."""
    b, d = V(base), V(direction).normalized()
    nrm = V(normale)
    nrm = (nrm - d * nrm.dot(d)).normalized()
    c = d.cross(nrm)
    t = b + d * L - nrm * tombe * L
    mi = b + d * L * ventre + nrm * l * pli
    g, e = b + d * L * ventre + c * l, b + d * L * ventre - c * l
    volume(m, [(tons[0], (b, e, mi)), (tons[0], (e, t, mi)), (tons[1], (t, g, mi)), (tons[1], (g, b, mi)), ("feuille_sombre", (b, g, t)), ("feuille_sombre", (b, t, e))])


def lierre(m, base, direction, normale, L, l):
    """Feuille de lierre à trois lobes, 10 triangles."""
    b, d = V(base), V(direction).normalized()
    nrm = V(normale)
    nrm = (nrm - d * nrm.dot(d)).normalized()
    c = d.cross(nrm)
    o = [b, b + d * L * 0.28 + c * l, b + d * L * 0.5 + c * l * 0.42, b + d * L, b + d * L * 0.5 - c * l * 0.42, b + d * L * 0.28 - c * l]
    h = b + d * L * 0.42 + nrm * l * 0.3
    f = [("feuille_claire" if i < 3 else "feuille", (o[i], o[(i + 1) % 6], h)) for i in range(6)]
    volume(m, f + [("feuille_sombre", p) for p in ((o[0], o[2], o[1]), (o[0], o[3], o[2]), (o[0], o[4], o[3]), (o[0], o[5], o[4]))])


def bouquet(m, c, r, nb, L, l, axe=(0, 0, 1), bas=-0.35, graine=0, pousses=0.18, chute=0.75):
    """Dôme de feuillage : un cœur sombre facetté, puis des feuilles en tuiles qui tombent du sommet vers le bord."""
    c, a = V(c), V(axe).normalized()
    r = V(r)
    m.bloc("feuille_sombre", c, r * 0.8, n=6, k=2, axe=a if abs(a.z) > 0.7 else (0, 0, 1))
    x = a.cross(V((0, 1, 0.01))).normalized()
    y = a.cross(x)
    for i in range(nb):
        h = 1 - (i + 0.35) / nb * (1 - bas)
        th = i * 2.39996 + graine
        q = math.sqrt(max(0.0, 1 - h * h))
        o = a * h + (x * math.cos(th) + y * math.sin(th)) * q
        t = (o * h - a) if i else x                                     # tangente qui descend
        t = t.normalized() if t.length > 0.05 else x
        p = c + V((o.x * r.x, o.y * r.y, o.z * r.z)) * 0.86
        s = 1 + 0.18 * hasard(i, graine)
        clair = hasard(i * 3.1, graine + 1) < pousses * 2 - 1
        feuille(m, p - t * L * 0.3, t * chute + o * 0.55, o, L * s, l * s, ("feuille_claire", "pousse") if clair or h > 0.8 else ("feuille", "feuille_claire"))


def arbrisseau(m, base, direction, h, r, nb=7, graine=0):
    """Petit arbre de la crête : tronc torse et houppier."""
    b, d = V(base), V(direction).normalized()
    racine(m, [b - d * 0.15, b + d * h * 0.5 + V((0.05, 0.04, 0)), b + d * h], [r * 0.32, r * 0.2, r * 0.16], n=4)
    bouquet(m, b + d * (h + r * 0.55), (r, r, r * 0.85), nb, r * 1.15, r * 0.42, axe=d, graine=graine, bas=-0.45)


def moignon(m, base, direction, L, r, n=5):
    """Branche cassée : fût d'écorce et bout d'aubier taillé en biseau."""
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * 0.25, r * 1.25, r * 1.25), (b + d * L * 0.65, r * 0.8, r * 0.8), (b + d * L, r * 0.12, r * 0.12)],
           lambda f: "aubier" if f.i == 1 else "ecorce_mi" if f.h < 0 else "ecorce_claire", n=n, debut="rien", fin="plat")


# ---------------------------------------------------------------------------------------------------------------- poitrail
def cage(m):
    """Poitrail-cage : échine et bréchet en troncs, côtes de racines croisées, grande fenêtre en amande devant."""
    m.pivot("Poitrine", (0, 0.7, 6.3))
    with m.art("Poitrine"):
        tordu(m, [((0, 1.5, 7.0), 1.35, 0.95), ((0, 0.4, 7.42), 1.35, 0.72, 0.6), ((0, -0.8, 7.7), 1.3, 0.6, 0.42), ((0, -1.75, 7.9), 1.12, 0.62, 0.42), ((0, -2.35, 8.15), 0.9, 0.7, 0.5)],
              lobes=5, pas=2, tour=0.3, mousse=(0.45, 0.55), bruit=0.04)
        tordu(m, courbe([((0, 1.3, 4.75), 0.75, 0.6), ((0, 0.0, 4.2), 0.62, 0.42), ((0, -1.5, 4.12), 0.55, 0.42), ((0, -2.6, 4.55), 0.42, 0.42), ((0, -3.0, 5.0), 0.22, 0.25)], 1),
              lobes=3, pas=3, tour=0.4, bruit=0.04)
        with m.miroir():
            # montants de la fenêtre : deux grosses racines noueuses en ogive, qui se doublent d'une plus fine
            tordu(m, courbe([((0.5, -1.8, 8.1), 0.42, 0.42), ((1.14, -2.45, 7.65), 0.38, 0.38), ((1.6, -2.7, 6.4), 0.33, 0.33), ((1.32, -2.95, 5.1), 0.32, 0.32), ((0.2, -2.85, 4.2), 0.3, 0.3)], 2),
                  lobes=3, pas=2, tour=0.6, creux=0.3, bruit=0.06, cote=(0, 1, 0), debut="rien", fin="rond")
            # côtes du dessus : elles partent de l'échine et penchent vers l'arrière
            for y, dy, q, x in ((0.95, -0.5, 0.3, 2.3), (-0.1, -0.7, 0.25, 2.36), (-1.05, -1.15, 0.22, 2.28)):
                racine(m, [(0.7, y, 7.55), (x * 0.82, y + 0.06, 7.2), (x, y + dy * 0.35, 6.1), (x * 0.78, y + dy * 0.8, 4.9), (0.35, y + dy, 4.3)], [q * 1.3, q * 1.05, q * 0.85, q * 0.95, q * 1.1], n=5, k=2, bruit=0.09, cote=(0, 1, 0))
            # côtes du dessous : elles penchent vers l'avant et croisent les premières
            for y, dy, q in ((-1.95, 1.75, 0.16), (-0.7, 1.4, 0.19)):
                racine(m, [(0.8, y, 7.4), (1.75, y + dy * 0.2, 6.95), (2.16, y + dy * 0.5, 5.95), (1.62, y + dy * 0.8, 4.8), (0.4, y + dy, 4.35)], [q, q, q * 0.9, q, q], n=5, bruit=0.08, tons=("ecorce_sombre", "ecorce_mi", "ecorce"), cote=(0, 1, 0))
            # rejets qui s'échappent des montants : la fenêtre n'est pas un cercle de tonneau
            racine(m, [(1.35, -2.6, 7.0), (1.85, -2.95, 7.3), (2.3, -2.85, 7.75), (2.45, -2.45, 8.05)], [0.2, 0.15, 0.1, 0], n=4)
            racine(m, [(1.4, -2.85, 5.3), (1.85, -3.1, 4.75), (2.0, -3.0, 4.1), (1.75, -2.8, 3.6)], [0.2, 0.15, 0.1, 0], n=4)
            # doigts de racine : ils tiennent la graine par les flancs sans la cacher
            for z, h, q in ((6.6, 0.12, 0.13), (5.3, -0.25, 0.14)):
                racine(m, [(1.45, -2.7, z), (1.22, -2.95, z + h), (0.86, -2.62, z + h * 1.7), (0.5, -2.68, z + h * 2.4)], [q * 1.2, q, q * 0.75, 0], n=4)
            # radicelles arrachées sous le bréchet
            for x, y, L in ((0.3, -1.9, 0.75), (0.38, -0.7, 0.6)):
                racine(m, [(x, y, 4.0), (x * 1.5, y - 0.1, 3.75 - L * 0.4), (x * 1.2, y + 0.12, 3.85 - L)], [0.12, 0.08, 0], n=4)
        # une radicelle barre le haut, une autre le bas : la cage est fermée, l'amande reste entière
        racine(m, [(1.1, -2.5, 7.75), (0.4, -2.68, 7.62), (-0.55, -2.75, 7.55), (-1.35, -2.65, 7.1)], [0.17, 0.12, 0.11, 0.16], n=4)
        racine(m, [(-1.4, -2.85, 5.4), (-0.6, -3.05, 4.85), (0.35, -3.05, 4.66), (1.1, -2.9, 4.95)], [0.16, 0.12, 0.11, 0.16], n=4)
        # calice sous la graine, tige au-dessus
        for th in (0.6, 2.54, 4.71):
            o = V((math.cos(th), math.sin(th), 0))
            racine(m, [V((0, -1.7, 4.2)) + o * 0.15, V((0, -1.7, 4.55)) + o * 0.55, V((0, -1.7, 5.0)) + o * 0.95], [0.2, 0.15, 0], n=4)
        racine(m, [(0, -1.3, 7.75), (0.05, -1.55, 7.5), (0, -1.7, 7.2)], [0.26, 0.14, 0.08], n=5, fin="plat")


def graine(m):
    """Graine-cœur : amande facettée, fendue en deux lobes qui s'écartent quand elle bat ; nervures en feuille sur chaque lobe."""
    C = V((0, -1.72, 5.82))
    m.pivot("Graine", C)
    m.pivot2("Graine", C + V((0.0, 0.75, -0.95)))
    A = [(-1.2, 0.0), (-1.0, 0.46), (-0.6, 0.88), (-0.1, 1.02), (0.42, 0.8), (0.92, 0.4), (1.42, 0.0)]           # profil : hauteur, rayon

    def rayon(z):
        for (a, r), (b, s) in zip(A, A[1:]):
            if a <= z <= b:
                return r + (s - r) * (z - a) / (b - a)
        return 0.0

    with m.art("Graine"):
        m.loft([(C + V((0, 0, z * 0.86)), r * 0.72, r * 0.84) for z, r in A], "nervure", n=8, debut="pointe", fin="pointe")
    with m.miroir(), m.art("GraineG"):
        e = 0.035
        N = 5
        faces = []

        def pt(i, j):
            z, r = A[i]
            th = -math.pi / 2 + j / N * math.pi + (0.1 * (1 if i % 2 else -1) if 0 < j < N else 0)
            return C + V((e + math.cos(th) * r, math.sin(th) * r, z))
        for i in range(len(A) - 1):
            for j in range(N):
                q = [pt(i, j), pt(i, j + 1), pt(i + 1, j + 1), pt(i + 1, j)]
                T = [q[:3], [q[0], q[2], q[3]]] if (i + j) % 2 else [q[:2] + [q[3]], q[1:]]
                for t in T:
                    if min((t[a] - t[b]).length for a, b in ((0, 1), (1, 2), (0, 2))) < 1e-4:
                        continue
                    nrm = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
                    faces.append(("graine" if nrm.z > -0.12 and hasard(i, j, len(faces)) < 0.55 else "graine_ombre", t))
        dos = [pt(i, 0) for i in range(len(A))] + [pt(i, N) for i in range(len(A) - 2, 0, -1)]
        faces.append(("graine_ombre", list(reversed(dos))))
        volume(m, faces)

        def sur(th, z, k=1.0):
            r = rayon(z)
            return C + V((e + math.cos(th) * r * k, math.sin(th) * r * k, z))
        # nervure maîtresse au bord de la fente, puis des nervures en chevron, devant et sur le flanc
        for cote in (-1, 1):
            b = cote * math.pi / 2
            m.loft([(sur(b - cote * 0.07, z), 0.055, 0.07) for z in (-1.0, -0.55, -0.05, 0.5, 1.05)], "nervure", n=4, debut="rien", fin="rien")
            for z0 in ((-0.72, -0.3, 0.14, 0.52) if cote < 0 else (-0.4, 0.2)):
                m.loft([(sur(b - cote * 0.06, z0), 0.05, 0.06), (sur(b - cote * 0.65, z0 + 0.25), 0.045, 0.055), (sur(b - cote * 1.25, z0 + 0.36), 0, 0)], "nervure", n=4, debut="rien", fin="pointe")


# ---------------------------------------------------------------------------------------------------------------- tronc, bassin, ruine
def tronc(m):
    m.pivot("Bassin", (0, 3.0, 5.6))
    m.pivot("Colonne", (0, 1.9, 5.9))
    tordu(m, [((0, 4.5, 4.9), 0.85, 0.9), ((0, 3.9, 5.15), 1.35, 1.3), ((0, 2.9, 5.5), 1.6, 1.5), ((0, 1.9, 5.85), 1.5, 1.45), ((0, 1.0, 6.05), 1.65, 1.55), ((0, 0.35, 6.05), 1.55, 1.45)],
          lobes=6, pas=3, tour=-0.35, creux=0.24, mousse=(0.62, 0.5), arts=["Bassin", "Bassin", "Bassin", "Colonne", "Poitrine"], debut="rond", fin="plat", bruit=0.03)
    # grosses racines enroulées autour du corps, d'un bout à l'autre
    for s, d in ((1, 0.0), (-1, 0.55)):
        pts = []
        for i, (y, z, r) in enumerate(((4.1, 5.05, 1.2), (3.3, 5.35, 1.55), (2.5, 5.65, 1.6), (1.7, 5.9, 1.58), (0.9, 6.05, 1.65))):
            a = d - 0.6 + i * 0.62
            pts.append((V((math.cos(a) * r * s, y, z + math.sin(a) * r * 0.97)), 0.36 if 0 < i < 4 else 0.24, 0.36 if 0 < i < 4 else 0.24))
        m.loft(pts, lambda f: "ecorce_sombre" if f.h < -0.3 else "ecorce_claire" if f.h > 0.4 else "ecorce", n=6, arts=["Bassin", "Bassin", "Colonne", "Colonne"], bruit=0.05)


def ruine(m):
    """Bout de temple pris dans le dos : dalle fendue, quatre colonnes brisées, arche moussue, racines qui l'enserrent."""
    m.pivot("Ruine", (0, 1.1, 7.6))
    R = Matrix.Rotation(math.radians(-7), 3, "X") @ Matrix.Rotation(math.radians(5), 3, "Y")
    O = V((0, 1.15, 7.72))

    def P(x, y, z):
        return O + R @ V((x, y, z))
    X, Y, H = R @ V((1, 0, 0)), R @ V((0, 1, 0)), R @ Z

    def dalle(contour, z0, z1, role="pierre"):
        b = [P(x, y, z0) for x, y in contour]
        t = [P(x * 0.95, y * 0.95, z1) for x, y in contour]
        n = len(b)
        volume(m, [(role, t)] + [("pierre_ombre", (b[i], b[(i + 1) % n], t[(i + 1) % n], t[i])) for i in range(n)] + [("pierre_ombre", list(reversed(b)))])

    def fut(x, y, h, r=0.2, casse=0.0, chapiteau=False):
        dalle([(x - r * 1.45, y - r * 1.45), (x + r * 1.45, y - r * 1.45), (x + r * 1.45, y + r * 1.45), (x - r * 1.45, y + r * 1.45)], 0.12, 0.36)
        sec = [(P(x, y, 0.3), r, r), (P(x, y, 0.3 + h * 0.5), r * 0.94, r * 0.94), (P(x, y, 0.3 + h), r * 0.88, r * 0.88)]
        m.loft(sec, lambda f: "pierre_ombre" if f.i >= 0 and (round((math.atan2(f.h, f.c) / math.tau) * 7) % 2) else "pierre", n=7, debut="rien", fin="plat", cote=X,
               plans={2: H + X * casse + Y * casse * 0.6} if casse else None)
        if chapiteau:
            m.loft([(P(x, y, 0.22 + h), r * 0.9, r * 0.9), (P(x, y, 0.38 + h), r * 1.5, r * 1.5), (P(x, y, 0.5 + h), r * 1.5, r * 1.5)], "pierre", n=4, phase=0.5, cote=X, debut="rien", fin="plat")

    with m.art("Ruine"):
        dalle([(-1.2, -0.85), (0.2, -1.1), (1.15, -0.8), (1.25, 0.6), (0.6, 1.1), (-1.0, 1.0)], -0.45, 0.14)
        fut(-0.78, 0.55, 0.95, chapiteau=True)
        fut(0.78, 0.55, 0.95, chapiteau=True)
        fut(0.72, -0.5, 0.8, casse=0.5)
        fut(-0.75, -0.5, 0.42, casse=-0.6)
        # arche en claveaux
        K = 6
        for i in range(K):
            a0, a1 = math.pi * (i / K) + 0.02, math.pi * ((i + 1) / K) - 0.02
            pts = []
            for a in (a0, a1):
                for r in (0.6, 1.0 if i not in (2, 3) else 1.06):
                    for y in (-0.21, 0.21):
                        pts.append(P(math.cos(a) * r, 0.55 + y, 1.38 + math.sin(a) * r * 0.72))
            a, b, c, d, e, f, g, h = pts
            volume(m, [("pierre", (a, c, d, b)), ("pierre", (e, f, h, g)), ("pierre", (a, e, g, c)), ("pierre", (b, d, h, f)), ("mousse" if 0 < i < 5 else "pierre", (c, g, h, d)), ("pierre_ombre", (a, b, f, e))])
        # mousse qui coule de l'arche, tambour tombé, touffe
        for x, z, L in ((-0.62, 2.0, 0.55), (-0.1, 2.16, 0.42), (0.45, 2.1, 0.62)):
            meche(m, "mousse", P(x, 0.3, z), -H + Y * -0.12, L, 0.17, 0.1, cote=X, n=4)
        m.loft([(P(-0.35, -0.85, 0.32), 0.2, 0.2), (P(0.12, -0.7, 0.32), 0.2, 0.2)], "pierre", n=7, debut="plat", fin="plat")
        for x, y, r in ((0.05, 0.1, 0.34), (-0.95, 0.05, 0.26), (0.95, 0.05, 0.3)):
            m.bloc("mousse", P(x, y, 0.13), (r, r * 1.1, 0.14), n=6, k=1)
        with m.miroir():
            racine(m, [(1.55, 0.1, 7.3), (1.35, 0.35, 7.85), (0.95, 0.75, 8.0), (1.1, 1.35, 8.05), (1.5, 1.9, 7.4)], [0.2, 0.2, 0.17, 0.18, 0.2], n=5)
        racine(m, [(-1.4, 1.9, 7.3), (-1.02, 1.95, 8.0), (-0.95, 1.55, 8.5), (-0.6, 1.62, 8.95), (-0.72, 1.8, 9.4)], [0.2, 0.16, 0.12, 0.09, 0], n=4)


# ---------------------------------------------------------------------------------------------------------------- cou et tête
def cou(m):
    """Trois tronçons de tronc emboîtés : le bord d'écorce déchirée de l'un coiffe le suivant, l'aubier se voit à la cassure."""
    P = [V((0, -2.05, 8.05)), V((0, -2.72, 8.98)), V((0, -2.95, 9.86)), V((0, -2.78, 10.75))]
    noms = ("Cou", "Cou2", "Cou3")
    r = [(1.1, 1.0), (0.98, 0.92), (0.88, 0.84), (0.78, 0.76)]
    for i, nom in enumerate(noms):
        m.pivot(nom, P[i])
        a, b = P[i], P[i + 1]
        d = (b - a).normalized()
        with m.art(nom):
            (ra, _), (rb, _) = r[i], r[i + 1]
            tordu(m, [(a - d * 0.35, ra * 0.8, ra * 0.8), (a + d * 0.05, ra * 1.08, ra * 1.08), (a.lerp(b, 0.5), (ra + rb) * 0.47, (ra + rb) * 0.47), (b - d * 0.12, rb * 1.02, rb * 1.02), (b + d * 0.12, rb * 0.7, rb * 0.7)],
                  lobes=5, pas=2, tour=0.32, depart=i * 0.13, bruit=0.03, debut="rien")
            # collerette d'écorce éclatée : lames qui descendent sur le tronçon du dessous
            u = V((1, 0, 0))
            w = d.cross(u)
            nb = 8
            for k in range(nb):
                th = (k + 0.5 * (i % 2)) / nb * math.tau
                o = u * math.cos(th) + w * math.sin(th)
                L = 0.62 + 0.16 * hasard(k, i)
                meche(m, "ecorce_claire" if k % 3 == 0 else "ecorce", a + d * 0.32 + o * ra * 0.98, -d + o * 0.42, L, ra * 0.36, 0.14, cote=d.cross(o), n=4)
    with m.art("Cou"):
        arbrisseau(m, (0.12, -1.65, 8.5), (0.15, 0.85, 0.7), 0.35, 0.5, graine=1)
    with m.art("Cou2"):
        arbrisseau(m, (-0.1, -2.1, 9.35), (-0.15, 0.95, 0.5), 0.3, 0.45, graine=2)
    with m.art("Cou3"):
        arbrisseau(m, (0.05, -2.2, 10.4), (0.1, 0.95, 0.4), 0.25, 0.4, graine=3)


def tete(m):
    """Bûche fendue : crâne en coin, arcades d'écorce, lèvres et dents en éclats d'aubier, cornes-branches, barbe de lierre."""
    m.pivot("Tete", (0, -2.65, 10.9))
    CH = V((0, -2.6, 10.55))
    m.pivot("Machoire", CH)
    ang = 0.42
    RJ = Matrix.Rotation(ang, 3, "X")

    def J(p):
        return CH + RJ @ (V(p) - CH)

    haut = [((0, -1.85, 11.0), 0.72, 0.66, 0.55), ((0, -2.5, 11.15), 1.08, 0.84, 0.6), ((0, -3.25, 11.13), 1.15, 0.8, 0.52), ((0, -3.95, 10.98), 0.9, 0.62, 0.42), ((0, -4.7, 10.82), 0.72, 0.52, 0.36),
            ((0, -5.35, 10.78), 0.68, 0.54, 0.36), ((0, -5.78, 10.68), 0.5, 0.38, 0.28)]

    def peau_haut(f):
        if f.h < -0.8 and f.i >= 1:
            return "gueule"
        if f.h < -0.3 and f.i >= 2:
            return "aubier"                                            # lèvre : le bois fendu à vif
        if f.h > 0.82:
            return "ecorce_mi" if f.i % 2 else "ecorce"
        if f.h > 0.3:
            return "ecorce_claire" if (f.i + (f.c > 0)) % 2 else "ecorce"
        return "ecorce_mi"
    with m.art("Tete"):
        m.loft(haut, peau_haut, n=10, phase=0.5, exposant=0.82, bruit=0.05)
        # palais : gorge qui luit
        with m.miroir():
            # arcades : deux plaques d'écorce qui plongent vers le nez, regard dur
            m.loft([((0.2, -4.45, 11.36), 0.12, 0.12), ((0.66, -3.95, 11.6), 0.3, 0.2), ((1.12, -3.25, 11.95), 0.36, 0.24), ((1.42, -2.45, 12.2), 0.22, 0.17), ((1.62, -1.75, 12.5), 0, 0)],
                   lambda f: "ecorce_claire" if f.h > 0.1 else "ecorce_sombre", n=6, cote=(0.4, 1, 0), fin="pointe", bruit=0.05)
            # pommettes et éclats de branche vers l'arrière
            m.loft([((0.72, -4.25, 10.78), 0.12, 0.12), ((1.08, -3.4, 10.82), 0.24, 0.24), ((1.35, -2.6, 10.86), 0.24, 0.26), ((1.75, -1.75, 11.05), 0, 0)],
                   lambda f: "aubier" if f.i == 2 else "ecorce" if f.h > 0 else "ecorce_mi", n=5, fin="pointe", cote=(0.4, 1, 0))
            m.loft([((1.0, -2.6, 10.55), 0.2, 0.2), ((1.35, -2.1, 10.4), 0.16, 0.16), ((1.6, -1.45, 10.38), 0, 0)], lambda f: "aubier" if f.i else "ecorce_mi", n=5, debut="rien", fin="pointe")
            # narines
            m.loft([((0.36, -5.0, 11.24), 0.14, 0.1), ((0.42, -5.42, 11.27), 0.22, 0.17), ((0.38, -5.76, 11.05), 0.13, 0.11)], lambda f: "ecorce_claire" if f.h > 0 else "ecorce", n=6)
            m.dome("gueule", [(0.3, -5.86, 11.13), (0.52, -5.74, 11.16), (0.53, -5.78, 11.0), (0.33, -5.9, 10.96)], (0.25, -0.95, 0.15), fond=0.12)
            # dents : éclats d'aubier, longueurs inégales, crocs devant
            for y, x, L, r in ((-5.8, 0.24, 0.45, 0.13), (-5.5, 0.54, 0.86, 0.19), (-5.08, 0.6, 0.38, 0.17), (-4.7, 0.63, 0.6, 0.18), (-4.3, 0.7, 0.34, 0.17), (-3.92, 0.78, 0.5, 0.17), (-3.5, 0.9, 0.3, 0.16)):
                eclat(m, (x, y, 10.5 + (0.07 if y > -4.5 else 0)), (0.08, -0.05, -1), L, r)
        m.bloc("graine", (0, -2.75, 10.62), (0.42, 0.3, 0.3), n=6, k=2)                    # au fond de la gorge, la sève luit
        # chanfrein : plaques d'écorce qui se chevauchent, du front au nez
        for y, z, L, l in ((-3.0, 11.88, 1.0, 0.44), (-3.75, 11.6, 0.95, 0.38), (-4.5, 11.33, 0.85, 0.32)):
            meche(m, "ecorce_claire", (0, y, z), (0, -1, -0.22), L, l, 0.17, leve=0.05, cote=(1, 0, 0), n=6)
        m.loft([((0, -5.15, 11.2), 0.15, 0.12), ((0, -5.45, 11.42), 0.16, 0.18), ((0, -5.5, 11.88), 0, 0)], "aubier", n=5, debut="rien", fin="pointe")
        with m.miroir():
            m.oeil((1.0, -3.66, 11.3), (0.74, -0.66, 0.12), 0.4, 0.33, incl=0.38, iris="graine", contour="gueule", pupille="gueule", reflet=None, cerne=1.4)
        cornes(m)
        # touffe de feuilles entre les cornes
        bouquet(m, (0, -2.05, 11.75), (0.62, 0.55, 0.5), 11, 0.7, 0.24, axe=(0, 0.35, 0.95), graine=5)
    machoire(m, J, RJ)


def cornes(m):
    with m.miroir():
        t = [V(p) for p in ((0.55, -2.35, 11.6), (0.98, -1.75, 12.3), (1.5, -1.35, 12.7), (1.95, -0.75, 12.95), (1.95, -0.1, 13.45))]
        m.loft([(t[0], 0.3, 0.3), (t[1], 0.26, 0.26), (t[2], 0.21, 0.21), (t[3], 0.15, 0.15), (t[4], 0, 0)],
               lambda f: "aubier" if f.i == 3 else "ecorce_mi" if f.h < -0.2 else "ecorce_claire" if f.i % 2 else "ecorce", n=6, debut="rien", fin="pointe", bruit=0.08)
        for i, d, L, r in ((1, (0.9, -0.35, 0.35), 0.85, 0.17), (1, (-0.45, 0.15, 1.0), 0.6, 0.14), (2, (-0.25, -0.35, 1.0), 0.8, 0.15), (3, (0.95, -0.1, 0.45), 0.75, 0.12)):
            d = V(d).normalized()
            a = t[i]
            m.loft([(a, r, r), (a + d * L * 0.55 + V((0, 0, -0.04)), r * 0.7, r * 0.7), (a + d * L + V((0, 0, 0.1)), 0, 0)], lambda f: "aubier" if f.i else "ecorce", n=5, debut="rien", fin="pointe")
        for p, d in ((t[1], (0.7, 0.5, 0.1)), (t[2], (0.3, 0.9, 0.2)), (t[3], (-0.5, 0.6, 0.5)), (t[1].lerp(t[2], 0.5), (0.8, -0.5, -0.2))):
            feuille(m, p, d, (0, 0, 1), 0.5, 0.17)


def machoire(m, J, RJ):
    bas = [((0, -2.35, 10.32), 0.76, 0.18, 0.55), ((0, -3.1, 10.22), 0.98, 0.2, 0.58), ((0, -3.95, 10.2), 0.78, 0.18, 0.48), ((0, -4.75, 10.2), 0.62, 0.16, 0.42), ((0, -5.35, 10.24), 0.55, 0.16, 0.42), ((0, -5.68, 10.3), 0.36, 0.1, 0.26)]

    def peau(f):
        if f.h > 0.75:
            return "gueule"
        if f.h > 0.1:
            return "aubier"
        return "ecorce_sombre" if f.h < -0.8 else "ecorce" if f.i % 2 else "ecorce_mi"
    with m.art("Machoire"):
        m.loft([(J(s[0]), *s[1:]) for s in bas], peau, n=10, phase=0.5, exposant=0.82, bruit=0.05)
        with m.miroir():
            for y, x, L, r in ((-5.6, 0.2, 0.4, 0.12), (-5.28, 0.46, 0.7, 0.17), (-4.86, 0.52, 0.34, 0.15), (-4.45, 0.6, 0.52, 0.17), (-4.02, 0.68, 0.3, 0.15), (-3.55, 0.8, 0.4, 0.15)):
                eclat(m, J((x, y, 10.32)), RJ @ V((0.1, -0.06, 1)), L, r)
            m.loft([(J((0.62, -3.3, 9.95)), 0.2, 0.18), (J((0.92, -2.6, 9.75)), 0.16, 0.15), (J((1.15, -1.95, 9.6)), 0, 0)], lambda f: "aubier" if f.i else "ecorce", n=5, debut="rien", fin="pointe")
        # langue : feuille charnue
        m.loft([(J((0, -3.0, 10.4)), 0.36, 0.08), (J((0, -3.9, 10.5)), 0.34, 0.1), (J((0, -4.7, 10.52)), 0.24, 0.08), (J((0, -5.1, 10.62)), 0, 0)], "gencive", n=6, debut="rien", fin="pointe")
    m.pivot("Barbe", J((0, -4.6, 9.9)))
    with m.art("Barbe"):
        for x, y, L, nb in ((0, -5.2, 1.75, 5), (0.34, -4.7, 1.45, 4), (-0.36, -4.6, 1.55, 4), (0.5, -3.9, 1.15, 3), (-0.52, -3.8, 1.05, 3)):
            a = J((x, y, 10.0))
            fil = [a, a + V((x * 0.15, 0.06, -L * 0.4)), a + V((x * 0.3 + 0.06, 0.02, -L * 0.75)), a + V((x * 0.3, -0.06, -L))]
            racine(m, fil, [0.08, 0.06, 0.05, 0], tons=("feuille_sombre", "mousse", "feuille"), n=3)
            for k in range(nb):
                s = (k + 0.6) / nb
                q = a + V((x * 0.25, 0.03, -L * s))
                g = 1 if (k + (x > 0)) % 2 else -1
                lierre(m, q, (g * 0.55, -0.12, -0.75), (g * 0.35, -1, 0.25), 0.5 - 0.12 * s, 0.24 - 0.05 * s)


# ---------------------------------------------------------------------------------------------------------------- ailes
def ailes(m):
    """Ailes-canopées : bras de bois, trois branches maîtresses en éventail, dômes de feuilles en tuiles."""
    E, W = V((1.05, 0.35, 7.55)), V((3.7, 0.35, 9.75))
    m.pivot2("Aile", E)
    m.pivot2("BoutAile", W)
    m.pivot2("RameauMi", W)
    m.pivot2("RameauBas", W + V((-0.15, 0.1, -0.2)))
    with m.miroir():
        with m.art("AileG"):
            tordu(m, [(E - V((0.35, 0, 0.1)), 0.6, 0.62), (V((1.7, 0.35, 7.95)), 0.62, 0.62), (V((2.55, 0.3, 8.75)), 0.5, 0.5), (V((3.35, 0.32, 9.45)), 0.42, 0.42), (W + V((0.12, 0, 0.12)), 0.48, 0.48)],
                  lobes=3, pas=3, tour=0.45, bruit=0.04, cote=(0, 1, 0))
            moignon(m, (2.35, 0.3, 8.9), (-0.35, 0.1, 1), 0.7, 0.17)
            for p, d, L in (((1.9, 0.2, 8.45), (0.3, -0.6, 0.6), 0.8), ((2.6, 0.5, 9.1), (-0.2, 0.7, 0.6), 0.8), ((3.3, 0.4, 9.15), (0.35, 0.25, -1), 1.6), ((2.75, 0.45, 8.6), (0.35, 0.3, -1), 1.35), ((2.15, 0.5, 8.05), (0.3, 0.35, -1), 1.05)):
                feuille(m, p, d, (0, -1, 0.4), L, L * 0.28)
        # les branches passent devant le feuillage : de face on lit trois doigts d'aile, d'en haut deux dômes
        B = {"BoutAileG": [W, V((5.1, -0.35, 11.15)), V((6.9, -0.4, 11.95)), V((8.7, -0.1, 11.95)), V((10.1, 0.35, 11.25))],
             "RameauMiG": [W, V((5.6, -0.1, 10.0)), V((7.5, 0.0, 10.05)), V((9.0, 0.35, 9.35)), V((10.05, 0.8, 8.2))],
             "RameauBasG": [W + V((-0.15, 0.1, -0.2)), V((4.8, 0.2, 8.75)), V((6.1, 0.45, 8.15)), V((7.3, 0.8, 7.45)), V((8.0, 1.15, 6.45))]}
        F = {"BoutAileG": (((5.4, 0.35, 11.0), (1.15, 1.2, 0.8)), ((7.6, 0.45, 11.6), (1.3, 1.25, 0.85))),
             "RameauMiG": (((6.4, 0.7, 9.95), (1.15, 1.1, 0.8)), ((8.4, 0.95, 9.75), (1.1, 1.05, 0.8))),
             "RameauBasG": (((5.05, 0.95, 8.65), (0.95, 0.95, 0.7)), ((6.6, 1.35, 7.95), (1.0, 1.0, 0.75)))}
        for j, (nom, t) in enumerate(B.items()):
            with m.art(nom):
                m.loft([(t[0], 0.36, 0.36), (t[1], 0.27, 0.27), (t[2], 0.21, 0.21), (t[3], 0.15, 0.15), (t[4], 0, 0)],
                       lambda f: "aubier" if f.i == 3 else "ecorce_mi" if f.h < -0.2 else "ecorce_claire" if f.h > 0.5 else "ecorce", n=6, debut="rond", fin="pointe", bruit=0.07, cote=(0, 1, 0))
                for i, (c, r) in enumerate(F[nom]):
                    bouquet(m, c, r, 15, 1.05, 0.36, axe=V((0.25, -0.1, 1)), graine=j * 3 + i, bas=-0.25)
                # feuilles pendantes le long de la branche : le bord festonné de l'aile
                for s, L in ((0.55, 1.1), (1.05, 1.5), (1.6, 1.8), (2.2, 1.9), (2.75, 1.7), (3.25, 1.35)):
                    i = int(s)
                    p = t[i].lerp(t[i + 1], s - i)
                    feuille(m, p, (0.42, 0.16, -1), (0.1, -1, 0.1), L, L * 0.26, ("feuille", "feuille_claire") if i % 2 else ("feuille_sombre", "feuille"), tombe=0.1)


# ---------------------------------------------------------------------------------------------------------------- pattes et queue
def orteils(m, cheville, r, avant=0.95, doigts=4, taille=1.0):
    """Pied de racines : orteils noueux qui partent de la cheville, se cambrent, et plantent leur griffe dans le sol."""
    c = V(cheville)
    for k in range(doigts + 1):
        a = -0.95 + 1.9 * k / (doigts - 1) if k < doigts else math.pi - 0.35
        d = V((math.sin(a), -math.cos(a), 0))
        L = avant * taille * (1.0 if k < doigts else 0.7) * (1.08 if k in (1, 2) else 0.95)
        s = c + d * r * 0.45
        q = [V((s.x, s.y, c.z * 0.8)), V((c.x, c.y, 0)) + d * (r * 0.7 + L * 0.42) + Z * 0.62, V((c.x, c.y, 0)) + d * (r * 0.7 + L * 0.95) + Z * 0.33, V((c.x, c.y, 0)) + d * (r * 0.7 + L * 1.32)]
        e = 0.28 * taille * (1 if k < doigts else 0.85)
        m.loft([(q[0], e * 1.05, e * 1.05), (q[1], e * 1.08, e * 1.0), (q[2], e * 0.8, e * 0.8, e * 0.8), (q[3], 0, 0)],
               lambda f: "aubier" if f.i == 2 else "ecorce_sombre" if f.h < -0.2 else "ecorce" if f.i == 0 else "ecorce_claire", n=6, debut="rien", fin="pointe", cote=d.cross(Z))


def pattes(m):
    e, c, p = V((1.95, -0.05, 6.55)), V((2.95, 0.65, 4.0)), V((2.85, -0.35, 1.15))
    for n, q in (("EpauleAv", e), ("CoudeAv", c), ("PatteAv", p)):
        m.pivot2(n, q)
    with m.miroir():
        with m.art("EpauleAvG"):
            tordu(m, [(e + V((-0.35, 0.05, 0.65)), 0.6, 0.65), (e + V((0.1, 0.05, 0)), 0.92, 1.0), (e.lerp(c, 0.5) + V((0.1, 0, 0)), 0.82, 0.9), (c, 0.58, 0.62)], lobes=4, pas=2, tour=0.3, mousse=(2, 0), bruit=0.04)
            liane(m, [(e + V((0.05, 0, 0.5)), 0.95), (e.lerp(c, 0.45) + V((0.1, 0, 0)), 0.9), (c + V((0, 0, 0.1)), 0.62)], 0.55, 0.7, 0.19)
            for i, (x, z) in enumerate(((2.35, 7.15), (2.75, 6.5), (2.95, 5.8))):                                 # épaulière d'écorce, moussue en haut
                meche(m, "mousse" if i == 0 else "ecorce_claire", (x - 0.15, 0.1, z), (0.62, 0.05, -0.8), 1.05, 0.62 - 0.08 * i, 0.2, leve=0.12, cote=(0, 1, 0), n=5)
            moignon(m, (2.6, 0.75, 6.4), (0.6, 0.75, 0.5), 0.85, 0.2)
        with m.art("CoudeAvG"):
            tordu(m, [(c + (c - p).normalized() * 0.3, 0.45, 0.45), (c.lerp(p, 0.1), 0.62, 0.66), (c.lerp(p, 0.5), 0.56, 0.58), (p + V((0, 0, 0.1)), 0.46, 0.46), (p - V((0, 0, 0.3)), 0.4, 0.4)], lobes=4, pas=2, tour=0.35, bruit=0.04)
            liane(m, [(c, 0.62), (c.lerp(p, 0.5), 0.58), (p - V((0, 0, 0.1)), 0.5)], 0.1, 0.9, 0.16)
            liane(m, [(c.lerp(p, 0.35), 0.58), (p, 0.52), (p - V((0, 0, 0.55)), 0.62)], 0.75, -0.6, 0.12, k=2, n=4)
            moignon(m, c + V((0.1, 0.3, 0.1)), (0.15, 1, 0.35), 0.8, 0.2)
        with m.art("PatteAvG"):
            m.loft([(p + V((0, 0, 0.18)), 0.46, 0.46), (p + V((0, -0.05, -0.35)), 0.6, 0.6), (V((p.x, p.y - 0.05, 0.3)), 0.62, 0.62), (V((p.x, p.y - 0.05, 0.05)), 0.5, 0.5)], lambda f: "ecorce_mi" if f.c < 0 else "ecorce", n=7, fin="plat", bruit=0.06)
            orteils(m, p, 0.5)
    h, g, j, q = V((1.45, 3.1, 5.4)), V((2.75, 2.15, 3.75)), V((2.85, 4.0, 2.25)), V((2.8, 3.55, 0.95))
    for n, s in (("HancheAr", h), ("GenouAr", g), ("PatteAr", q)):
        m.pivot2(n, s)
    with m.miroir():
        with m.art("HancheArG"):
            tordu(m, [(h + V((-0.3, 0.45, 0.75)), 0.65, 0.7), (h + V((0.2, 0.1, 0.05)), 1.05, 1.25), (h.lerp(g, 0.55) + V((0.05, 0.1, 0)), 0.95, 1.08), (g, 0.62, 0.66)], lobes=4, pas=2, tour=-0.28, bruit=0.04)
            liane(m, [(h + V((0.15, 0.15, 0.6)), 1.1), (h.lerp(g, 0.5) + V((0.05, 0.1, 0)), 1.05), (g + V((0, 0, 0.1)), 0.66)], 0.6, 0.65, 0.2)
            for i, (x, y, z) in enumerate(((1.75, 3.2, 6.35), (2.3, 3.0, 5.75), (2.65, 2.75, 5.05))):
                meche(m, "mousse" if i == 0 else "ecorce_claire", (x, y, z), (0.62, -0.15, -0.8), 1.05, 0.62 - 0.08 * i, 0.2, leve=0.1, cote=(0.1, 1, 0), n=5)
        with m.art("GenouArG"):
            tordu(m, [(g + V((0, -0.2, 0.15)), 0.48, 0.5), (g + V((0, 0.12, -0.12)), 0.64, 0.66), (g.lerp(j, 0.6), 0.5, 0.52), (j, 0.44, 0.48), (j.lerp(q, 0.55), 0.38, 0.4), (q - V((0, 0.02, 0.2)), 0.4, 0.4)], lobes=4, pas=2, tour=0.35, bruit=0.04)
            liane(m, [(g.lerp(j, 0.15), 0.62), (j, 0.5), (q, 0.42)], 0.2, 0.9, 0.15)
            moignon(m, j + V((0, 0.2, 0.05)), (0.1, 1, 0.5), 0.7, 0.18)
        with m.art("PatteArG"):
            m.loft([(q + V((0, 0, 0.18)), 0.42, 0.42), (q + V((0, -0.08, -0.3)), 0.56, 0.56), (V((q.x, q.y - 0.1, 0.3)), 0.58, 0.58), (V((q.x, q.y - 0.1, 0.05)), 0.46, 0.46)], lambda f: "ecorce_mi" if f.c < 0 else "ecorce", n=7, fin="plat", bruit=0.06)
            orteils(m, q, 0.48)


def queue(m):
    """Queue-tronc fuselée qui serpente, un bourgeon à chaque nœud."""
    S = [((0, 3.75, 5.0), 1.05), ((0.1, 4.6, 4.45), 0.92), ((0.6, 5.4, 3.7), 0.76), ((1.15, 6.15, 2.95), 0.62), ((1.2, 7.05, 2.35), 0.5), ((0.55, 7.8, 2.0), 0.39), ((-0.4, 8.35, 1.95), 0.28), ((-1.15, 8.9, 2.35), 0.17), ((-1.3, 9.5, 3.0), 0)]
    arts = ["Queue1", "Queue1", "Queue2", "Queue2", "Queue3", "Queue3", "Queue4", "Queue4"]
    for n, i in (("Queue1", 0), ("Queue2", 2), ("Queue3", 4), ("Queue4", 6)):
        m.pivot(n, S[i][0])
    tordu(m, [(c, r, r) for c, r in S], lobes=4, pas=2, tour=0.9, creux=0.24, mousse=(0.6, 0.35), arts=arts, fin="pointe", bruit=0.03)

    def bourgeon(i, t, a, r):
        c = V(S[i][0]).lerp(V(S[i + 1][0]), t)
        d = (V(S[i + 1][0]) - V(S[i][0])).normalized()
        q = S[i][1] + (S[i + 1][1] - S[i][1]) * t
        x = d.cross(Z).normalized()
        o = (x * math.cos(a) + x.cross(d) * math.sin(a)).normalized()
        e = (o + d * 0.45).normalized()
        b = c + o * q * 0.8
        with m.art(arts[i]):
            m.loft([(b, r * 0.45, r * 0.45), (b + e * r * 0.95, r, r), (b + e * r * 1.9, r * 0.72, r * 0.72), (b + e * r * 3.0, 0, 0)], lambda f: "pousse" if f.i else "feuille_claire", n=6, debut="rien", fin="pointe", phase=0.5)
            for s in (-1, 1):
                w = e.cross(o + d).normalized() * s
                feuille(m, b, e + w * 0.7, w + e * 0.2, r * 1.9, r * 0.62, tombe=-0.15)
    for i, t, a, r in ((0, 0.7, 0.5, 0.3), (1, 0.4, 2.6, 0.29), (2, 0.1, 1.2, 0.27), (2, 0.75, 0.1, 0.26), (3, 0.5, 2.5, 0.24), (4, 0.3, 1.0, 0.22), (5, 0.05, 2.9, 0.2), (5, 0.75, 0.9, 0.18), (6, 0.6, 2.0, 0.16)):
        bourgeon(i, t, a, r)
    with m.art("Bassin"):
        arbrisseau(m, (-0.1, 3.0, 6.85), (0, 0.3, 1), 0.35, 0.55, graine=7)
    with m.art("Queue1"):
        arbrisseau(m, (0.05, 4.5, 5.2), (0.05, 0.5, 0.9), 0.3, 0.42, graine=8)


def arbre(m):
    """Petit arbre paisible, couché et caché dans le tronc : il ne sort qu'à la mort, là où la graine a roulé."""
    O, d = V((0, 0.62, 6.02)), V((0, 1, -0.26)).normalized()
    m.pivot("Arbre", O)
    x = V((1, 0, 0))
    y = d.cross(x)

    def P(a, b, h):
        return O + x * a + y * b + d * h
    with m.art("Arbre"):
        m.loft([(P(0, 0, 0), 0.42, 0.42), (P(0.03, 0, 0.35), 0.23, 0.23), (P(-0.07, 0.03, 1.15), 0.18, 0.18), (P(0.02, 0, 2.1), 0.13, 0.13)], lambda f: "ecorce_claire" if f.h > 0 else "ecorce", n=6, debut="plat", fin="plat", bruit=0.05)
        for a, b, h in ((0.6, 0.1, 1.85), (-0.5, -0.25, 1.65)):
            m.loft([(P(0, 0, h - 0.75), 0.1, 0.1), (P(a, b, h), 0.05, 0.05)], "ecorce", n=4, debut="plat", fin="plat")
        bouquet(m, P(0, 0, 2.42), (0.82, 0.82, 0.84), 19, 0.66, 0.27, axe=d, graine=11, bas=-0.6, pousses=0.4)


def lucioles(m):
    m.pivot("LuciolesA", (0, 0, 9))
    m.pivot("LuciolesB", (0, 0, 9))
    for k in range(8):
        a = (k + 0.5) / 8 * math.tau
        c = V((math.cos(a) * 6, math.sin(a) * 6, 9 + (0.7, -0.6)[k % 2]))
        with m.art("LuciolesA" if k % 2 == 0 else "LuciolesB"):
            m.bloc("graine", c, (0.15, 0.17, 0.15), n=5, k=2)
            for s in (-1, 1):
                t = V((-math.sin(a), math.cos(a), 0))
                o = V((math.cos(a), math.sin(a), 0)) * s
                volume(m, [("graine", f) for f in ((c, c + o * 0.3 + Z * 0.2 - t * 0.05, c + o * 0.24 + Z * 0.12 + t * 0.16), (c, c + o * 0.24 + Z * 0.12 + t * 0.16, c + o * 0.2 + Z * 0.03), (c, c + o * 0.2 + Z * 0.03, c + o * 0.3 + Z * 0.2 - t * 0.05),
                                                    (c + o * 0.3 + Z * 0.2 - t * 0.05, c + o * 0.2 + Z * 0.03, c + o * 0.24 + Z * 0.12 + t * 0.16))])


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    tronc(m)
    cage(m)
    graine(m)
    ruine(m)
    cou(m)
    tete(m)
    deplacer(m, ("Tete", "Machoire", "Barbe"), Matrix.Translation((0, -2.76, 10.8)) @ Matrix.Rotation(math.radians(4), 4, "X") @ Matrix.Translation((0, 2.65, -10.95)))
    ailes(m)
    pattes(m)
    queue(m)
    arbre(m)
    lucioles(m)

THEME = "nature"
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "souffle", "effet": "poison"}, "charge": {"variante": "ruee", "effet": "repousse"}}
