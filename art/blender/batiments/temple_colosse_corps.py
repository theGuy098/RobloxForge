"""Temple-Colosse : le grand colosse assis (peau extérieure) et la fabrique de gardiens (statues, ébauches).

Reprend les morceaux du Colosse du Val d'Aube (même famille de proportions), assis, sept fois plus grand :
main droite ouverte au sol, main gauche en coupe sur le genou, tête penchée vers celui qui entre.
"""
import hashlib
import pickle

from temple_colosse_base import *  # noqa: F401,F403  (règle aussi le chemin des modules)
import val_daube_nature_colosse as VC  # noqa: E402

S = 7.0
GENRE = {"Rock": "Peau", "RockB": "PeauB", "Trim": "Bronze", "Accent": "Poli"}
HANCHE = Vector((0, 480, 262))


def repere(a, b, avant):
    """Base orthonormée : z le long de b -> a, y opposé à `avant`."""
    z = (Vector(a) - Vector(b)).normalized()
    y = -Vector(avant)
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    return Matrix((x, y, z)).transposed()


def os_vers(a, b, A, B, avant, s=S, long_=True):
    """Matrice qui pose l'os (a -> b au repos, avant = -Y) sur A -> B, étiré en longueur seulement."""
    R0, R1 = repere(a, b, (0, -1, 0)), repere(A, B, avant)
    k = (Vector(A) - Vector(B)).length / (Vector(a) - Vector(b)).length if long_ else s
    return Matrix.Translation(A) @ R1.to_4x4() @ Matrix.Diagonal((s, s, k, 1)) @ R0.transposed().to_4x4() @ Matrix.Translation(-Vector(a))


def rot(rx=0, ry=0, rz=0):
    return Euler([math.radians(a) for a in (rx, ry, rz)]).to_matrix().to_4x4()


def autour_de(j, r):
    return Matrix.Translation(j) @ r @ Matrix.Translation(-Vector(j))


# articulations du géant assis, en studs (droite du colosse = -X). Bras droit franchement avancé, hors des jambes ;
# jambe droite repliée au sol ; main gauche à plat sur le genou levé.
SD, SG = 9.6, 8.4                                                # échelle des mains : l'entrée se lit de loin
COUDE_D, POIGNET_D = Vector((-392, 60, 440)), Vector((-96, -232, 42))
COUDE_G, POIGNET_G = Vector((662, 270, 556)), Vector((352, 196, 690))
CUISSE_D, GENOU_D, CHEVILLE_D = Vector((-147, 480, 262)), Vector((-590, 330, 262)), Vector((-330, 74, 104))
CUISSE_G, GENOU_G, CHEVILLE_G = Vector((147, 480, 262)), Vector((292, 128, 552)), Vector((306, 58, 132))
BASE = Matrix.Translation(HANCHE) @ rot(4) @ Matrix.Translation((0, 0, 20 * S)) @ rot(10, -7)


def pose_assise():
    m = {"racine": Matrix.Identity(4)}
    m["bassin"] = Matrix.Translation(HANCHE) @ Matrix.Diagonal((S, S * 1.12, S, 1)) @ Matrix.Translation((0, 0, -140))
    m["buste"] = BASE @ Matrix.Diagonal((S, S * 1.18, S, 1)) @ Matrix.Translation((0, 0, -160))
    m["base_buste"] = base = BASE @ Matrix.Scale(S, 4) @ Matrix.Translation((0, 0, -160))
    ep_d, ep_g = base @ Vector((-55, 2, 219)), base @ Vector((55, 2, 219))
    m["tete"] = base @ autour_de((0, 2, 240), rot(7, 4, -4))
    m["nimbe"] = base @ autour_de((0, 24, 262), rot(-12, 122, 0))
    m["nimbe_c"] = Matrix.Translation((-560, 1010, 190)) @ rot(16, 0, 14) @ rot(0, -96, 0) @ Matrix.Scale(S, 4) @ Matrix.Translation((0, -24, -262))
    m["epaule_d"] = base @ autour_de((-55, 2, 219), rot(10, 14, 0))
    m["epaule_g"] = base @ autour_de((55, 2, 219), rot(4, -10, 0))
    m["bras_d"] = os_vers((-55, 2, 219), (-58, 2, 160), ep_d, COUDE_D, (-.3, -.8, .3))
    m["avant_d"] = os_vers((-58, 2, 160), (-58, 2, 104), COUDE_D, POIGNET_D, (0, -.35, 1))
    m["bras_g"] = os_vers((55, 2, 219), (58, 2, 160), ep_g, COUDE_G, (.2, -.9, 0))
    m["avant_g"] = os_vers((58, 2, 160), (58, 2, 104), COUDE_G, POIGNET_G, (0, -.3, 1))
    m["cuisse_d"] = os_vers((-21, 0, 140), (-23, 0, 78), CUISSE_D, GENOU_D, (0, -.5, 1))
    m["jambe_d"] = os_vers((-23, 0, 78), (-23, 2, 16), GENOU_D, CHEVILLE_D, (-.5, -.7, .6))
    m["pied_d"] = Matrix.Translation(CHEVILLE_D) @ rot(0, 0, 34) @ Matrix.Scale(S, 4) @ Matrix.Translation((23, -2, -16))
    m["cuisse_g"] = os_vers((21, 0, 140), (23, 0, 78), CUISSE_G, GENOU_G, (.1, -.3, 1))
    m["jambe_g"] = os_vers((23, 0, 78), (23, 2, 16), GENOU_G, CHEVILLE_G, (.05, -1, .1))
    m["pied_g"] = Matrix.Translation(CHEVILLE_G) @ rot(0, 0, 5) @ Matrix.Scale(S, 4) @ Matrix.Translation((-23, -2, -16))
    m["tablier"] = m["bassin"]
    m["main_d"] = os_vers((-58, 2, 104), (-58, 2, 60), POIGNET_D, POIGNET_D + Vector((.16, -1, -.05)) * 300, (0, -.05, 1), s=SD, long_=False)
    m["main_g"] = os_vers((58, 2, 104), (58, 2, 60), POIGNET_G, POIGNET_G + Vector((-.42, -.86, -.12)) * 300, (-.1, .1, -1), s=SG, long_=False)
    return m


def bras_ouvert(C, s, c):
    """Bras du géant, sans parenté avec les grèves : lames superposées, bielles de bronze, large manchette."""
    b, av = f"bras_{c}", f"avant_{c}"
    X, e = s * 55, s * 58
    C.met(b, "Trim", tour([(12 * math.sin(a), 12 * -math.cos(a)) for a in np.linspace(0.3, 2.9, 9)], 20).place((X, 2, 219)))
    C.met(b, "Rock", fourreau([(214, 10.5, 11, X, 2), (206, 13.2, 13.8, X + s * .4, 2), (190, 14.4, 15.0, X + s, 2), (176, 12.6, 13.2, X + s * 1.5, 2), (166, 9.6, 10.2, X + s * 2, 2)],
                              72, 50, 2.3, lambda t, v: .9 * np.sin(t * 2 + 1.2) * bosse(v, .45, .3)), 1100, .35, 8, 1.1)
    C.met(b, "Trim", VC.anneau(170, 12.0, 12.6, X + s * 1.7, 2, 2.4, 1.6, 28), 220)
    # coude : grosse rotule nue entre deux joues de bronze
    C.met(av, "Rock", tour([(.01, -11.5), (7, -10.4), (11, -6), (12.4, 0), (11, 6), (7, 10.4), (.01, 11.5)], 28).place((e, 3, 160), ry=math.pi / 2), 420, .3, 6, .6)
    for sx in (-1, 1):
        k = Matrix.Translation((e + sx * 10.5, 2, 160)) @ Matrix.Rotation(sx * math.pi / 2, 4, "Y")
        C.met(av, "Trim", tour([(8.2, -1.6), (8.6, 0), (7.0, 1.4), (4.6, 1.8), (4.0, .8), (.01, 1.6)], 24).va(k), 300)
    # avant-bras : noyau de pierre galbé, lames qui se recouvrent du côté extérieur
    noyau = [(150, 9.5, 9.5, e, 2), (142, 11.6, 11.6, e, 2), (130, 11.4, 11.2, e, 2), (116, 9.4, 9.2, e, 2), (106, 9.6, 9.0, e, 2)]
    C.met(av, "Rock", fourreau(noyau, 72, 50, 2.2, lambda t, v: 1.1 * np.sin(2 * t) * bosse(v, .35, .25)), 900, .3, 7, 1.0)
    for i in range(5):
        z = 152 - i * 8.2
        r = 13.6 - .75 * i
        m = VC.arc_plaque([(z - 9.5, r + 1.9, r + 1.7, e, 2), (z - 6, r + 1.2, r + 1.0, e, 2), (z, r - .6, r - .6, e, 2)], VC.DOS - 1.75, VC.DOS + 1.75, 1.5, 44, 10, 2.4)
        C.met(av, "RockB" if i % 2 else "Rock", m, 360, .2, 6, .8)
        C.met(av, "Trim", tube([(e + (r + 2.0) * math.cos(a), 2 + (r + 1.8) * math.sin(a), z - 9.6) for a in np.linspace(VC.DOS - 1.75, VC.DOS + 1.75, 20)], .8, 6), 170)
    for q in (-.62, 0, .62):                       # trois bielles sur la face interne, visibles en montant
        a = VC.FACE + q
        P_ = [(e + (11.6 + (j == 1) * .6) * math.cos(a), 2 + (11.6 + (j == 1) * .6) * math.sin(a), z) for j, z in enumerate((150, 128, 108))]
        C.met(av, "Trim", tube(P_, 1.25, 10), 90)
        C.met(av, "Accent", tube([P_[0], tuple((np.array(P_[0]) + P_[1]) / 2)], 1.9, 10), 60)
    # manchette : grand entonnoir de pierre cerclé de bronze, qui s'ouvre vers la main
    C.met(av, "RockB", fourreau([(117, 10.6, 10.2, e, 2), (114, 12.6, 11.6, e, 2), (106, 14.6, 12.6, e, 2), (101, 16.4, 13.6, e, 2), (99.5, 15.4, 12.6, e, 2)], 80, 30, 2.8,
                                lambda t, v: .5 * np.abs(np.sin(t * 9)) * bosse(v, .5, .25)), 1000, .2, 6, .9)
    for z, rx, ry in ((115.5, 12.4, 11.6), (101.5, 16.6, 13.9)):
        C.met(av, "Trim", VC.anneau(z, rx, ry, e, 2, 2.8, 1.5, 32), 260)


def ferme(m):
    a = set()
    for f in m.F:
        for q in zip(f, f[1:] + f[:1]):
            a.add(q)
    return all((y, x) in a or (x, y) not in a for x, y in a)


def volume(m):
    T = np.array([(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)])
    W = m.V - m.V.mean(0)
    a, b, c = W[T[:, 0]], W[T[:, 1]], W[T[:, 2]]
    return float((a * np.cross(b, c)).sum() / 6)


class Corps:
    """Reçoit les morceaux décrits au repos, les pose, les range par région."""

    def __init__(self, mats, facteur=1.0, garde=None, genre=GENRE, use=1.0, sauf=()):
        self.mat, self.f, self.garde, self.genre, self.use, self.sauf = mats, facteur, garde, genre, use, sauf
        self.s, self.lots, self.cols = 0, {}, []

    def met(self, os_, piece, m, budget=None, use=0.0, ech=7.0, eclat=0.0):
        self.s += 1
        if (self.garde and os_ not in self.garde) or (os_, piece) in self.sauf:
            return m
        if use and self.use:
            m.bruite(use * self.use, ech, self.s, 3)
        if eclat and self.use:
            m.eclats(eclat * self.use, ech * 0.8, self.s + 50)
        if (ferme(m) or os_.startswith("pied")) and volume(m) < 0:
            m.F = [f[::-1] for f in m.F]
        n = m.triangles()
        cible = max(24, int((budget or n) * self.f))
        if cible < n:
            m.alleger(cible)
        self.lots.setdefault((os_, self.genre[piece]), []).append(m.va(self.mat[os_]))
        return m

    def col(self, os_, c, t):
        if self.garde and os_ not in self.garde:
            return
        self.cols.append((self.mat[os_] @ Matrix.Translation(c), t))

    def pt(self, os_, p):
        return self.mat[os_] @ Vector(p)


def main(C, s, c, angles, ecarts, pouce, creux_=2.0):
    """Main ouverte : paume vers -Y, doigts vers -Z. angles[doigt] = flexion des trois phalanges (degrés, > 0 = vers la paume)."""
    L = Matrix.Translation((s * 58, 2, 104))
    FACE = VC.FACE

    def met(p, m, b=None, use=0.0, ecl=0.0):
        return C.met(c, p, m.va(L), b, use, 5, ecl)

    def creux(t, v):
        a = np.angle(np.exp(1j * (t - FACE)))
        return -creux_ * np.exp(-(a / 0.75) ** 2) * bosse(v, 0.45, 0.3) + 0.8 * np.exp(-((np.abs(a) - 1.05) / 0.18) ** 2) * lisse(0.0, 0.3, v)
    met("Rock", fourreau([(-24, 12.4, 5.2, 0, 0.6), (-22, 13.4, 6.2, 0, 0.4), (-12, 13.6, 7.2, 0, 0.3), (-3, 11, 7.0, 0, 0), (1, 9.4, 6.4, 0, 0)], 90, 46, 3.2, creux), 950, 0.2, 0.7)
    met("Trim", VC.anneau(0.5, 10.2, 8.4, 0, 0, 2.8, 1.5, 24), 200)
    q = [(9.4, 11.0, 4.6), (3.2, 12.4, 4.9), (-3.2, 11.6, 4.7), (-9.2, 9.4, 4.3)]
    for i, (fx, l1, w) in enumerate(q):
        l = (l1, l1 * 0.74, l1 * 0.62)
        m = Matrix.Translation((s * fx, 0.6, -23.4)) @ Matrix.Rotation(-s * ecarts[i], 4, "Y")
        for j in range(3):
            m = m @ Matrix.Rotation(math.radians(-angles[i][j]), 4, "X")
            r = w / 2 * (1 - 0.09 * j) + 0.25
            met("Trim", tour([(0.01, -r * 1.02), (r * 0.8, -r * 1.02), (r * 0.94, -r * 0.8), (r * 0.94, r * 0.8), (r * 0.8, r * 1.02), (0.01, r * 1.02)], 14).va(m @ Matrix.Rotation(math.pi / 2, 4, "Y")))
            b = j == 2
            ph = fourreau([(-l[j] + (0.0 if b else 0.8), r * (0.55 if b else 0.98), r * (0.6 if b else 1.0), 0, 0), (-l[j] + 2.0, r, r * 1.05, 0, 0.1),
                           (-l[j] * 0.5, r * 1.02, r * 1.1, 0, 0.2), (-1.2, r * 1.06, r * 1.12, 0, 0.2), (-0.4, r * 0.95, r, 0, 0)], 28, 14, 3.4)
            met("Rock" if (i + j) % 3 else "RockB", ph.va(m), 150, 0.1, 0.35)
            m = m @ Matrix.Translation((0, 0, -l[j]))
    m = Matrix.Translation((s * 11.5, -1.5, -7)) @ Euler((math.radians(-pouce[0]), math.radians(-s * pouce[1]), 0)).to_matrix().to_4x4()
    for j, (l, w, a) in enumerate(((10.5, 6.2, 0), (9.0, 5.4, pouce[2]), (6.6, 4.8, pouce[2]))):
        m = m @ Matrix.Rotation(math.radians(-a), 4, "X")
        r = w / 2
        met("Trim", tour([(0.01, -r * 1.05), (r * 0.94, -r * 0.9), (r * 0.94, r * 0.9), (0.01, r * 1.05)], 14).va(m @ Matrix.Rotation(math.pi / 2, 4, "Y")))
        ph = fourreau([(-l, r * (0.55 if j == 2 else 0.95), r * 0.7, 0, 0), (-l + 2, r * 1.02, r * 1.05, 0, 0), (-1.0, r * 1.08, r * 1.12, 0, 0), (-0.3, r * 0.95, r, 0, 0)], 28, 12, 3.2)
        met("Rock", ph.va(m), 170, 0.1, 0.35)
        m = m @ Matrix.Translation((0, 0, -l))


# yeux : fentes ouvertes sous des paupières lourdes (repère de la tête au repos, u et v de VC.tete)
YEUX = [(s * 0.42 * 16.2, 262 + 0.115 * 21) for s in (-1, 1)]


def ouvrir_yeux(m):
    """Découpe deux amandes dans la face (repère de repos)."""
    c = np.array([m.V[list(f)].mean(0) for f in m.F])
    dedans = np.zeros(len(m.F), bool)
    for x, z in YEUX:
        dedans |= (((c[:, 0] - x) / 3.7) ** 2 + np.abs((c[:, 2] - z) / 1.35) ** 1.6 < 1) & (c[:, 1] < 0)
    m.F = [f for f, d in zip(m.F, dedans) if not d]
    return compacter(m)


def geant():
    """Toute la peau du colosse : {(os, matière): [mailles]} en studs, mise en cache."""
    src = open(__file__, encoding="utf-8").read() + open(VC.__file__, encoding="utf-8").read()
    deb, fin = src.index("S = 7.0"), src.index("# --- fin du corps")
    cle = hashlib.md5((src[deb:fin] + src[len(src) // 2:]).encode()).hexdigest()[:12]
    f = os.path.join(SCRATCH, f"geant_{cle}.pkl")
    if os.path.exists(f):
        lots, cols = pickle.load(open(f, "rb"))
        return {k: [Maille(*m) for m in l] for k, l in lots.items()}, [(Matrix(a), t) for a, t in cols]
    C_ = Corps(pose_assise(), 4.2, sauf={("tablier", "Rock"), ("tablier", "Trim")})
    # tête : la face est la première maille ; le noyau de métal est retiré (la tête est une salle)
    orig, n = C_.met, [0]

    def met_tete(os_, piece, m, *a, **k):
        n[0] += 1
        z = m.V[:, 2].mean()
        if n[0] == 1:
            m = ouvrir_yeux(m)
        elif n[0] == 2:                            # noyau de métal, vu par la tempe arrachée ; percé devant les yeux
            m.V[:, :2] *= 1.04
            c = np.array([m.V[list(f)].mean(0) for f in m.F])
            m.F = [f for f, q in zip(m.F, c) if not (q[1] < -6 and abs(q[2] - 264.4) < 5)]
            return orig(os_, piece, compacter(m), None)
        elif piece == "Trim" and os_ == "tete":    # ni cimier, ni liserés, ni cocardes : une tête de pierre sous un capuchon
            if m.triangles() < 640 or np.abs(m.V[:, 0]).min() > 18:
                return m
            piece = "RockB"
            m.V += (m.V - m.V.mean(0)) * (.004, .004, 0)
        elif piece == "RockB" and z > 275:         # lames de côté
            return m
        elif piece == "RockB":                     # capuchon : épais, tassé, bord mangé
            m.V[:, 2] = np.where(m.V[:, 2] > 268, 268 + (m.V[:, 2] - 268) * .86, m.V[:, 2])
            k["eclat"], k["use"], k["ech"] = 2.6, .8, 9
        k["eclat"], k["use"], k["ech"] = max(k.get("eclat", 0), 1.1), max(k.get("use", 0), .26), 7.5
        return orig(os_, piece, m, (a[0] if a and a[0] else 1200), **k)
    C_.met = met_tete
    VC.tete(C_)
    del C_.met
    for g in (VC.nimbe, VC.buste, VC.bassin):
        g(C_)
    orig = C_.met
    C_.met = lambda os_, p, m, *a, **k: orig(os_, p, m, *a, **k) if os_.startswith("epaule") else m
    for s in (-1, 1):                              # épaulières seulement : les bras sont refaits
        VC.bras(C_, s)
    del C_.met
    for s in (-1, 1):
        bras_ouvert(C_, s, "g" if s > 0 else "d")
        VC.jambe(C_, s)
    main(C_, -1, "main_d", ((9, 12, 18), (-1, 1, 1), (-1, 2, 3), (7, 14, 20)), (.24, .07, -.08, -.24), (10, 56, 14), 2.6)
    main(C_, 1, "main_g", ((22, 38, 22), (20, 40, 20), (20, 42, 20), (22, 44, 24)), (.10, .03, -.04, -.11), (18, 40, 16), 1.0)
    pickle.dump(({k: [(m.V, m.F) for m in l] for k, l in C_.lots.items()}, [([list(r) for r in a], t) for a, t in C_.cols]), open(f, "wb"))
    return C_.lots, C_.cols
# --- fin du corps
