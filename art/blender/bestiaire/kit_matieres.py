"""Kit du bestiaire, 2/6 : la peinture. `peindre(S, tri, bary, ...)` donne la couleur (sRGB 0..1) de n'importe quels points de la peau :
la même fonction sert à l'aperçu (un point par pixel) et à la cuisson (un point par texel). Tout part de la position en 3D, donc aucune couture.

Clés de MATIERES : hex, matiere ; facultatif : hex2 (couleur du bout de chaque pièce), force (motif, défaut 1), echelle (taille du motif, défaut 1),
degrade (dégradé haut-bas, défaut 1), arete (arêtes claires, défaut 1), variation (écart de ton d'une pièce à l'autre, défaut 1),
facette (écart de ton d'une face à l'autre, défaut 1), fibre (champignon : force des fibres, défaut 1), ombre (creux assombris, défaut 1),
lisse (vrai : ombrage continu, pour un ventre, une lentille, une moustache)."""
import numpy as np

_rng = np.random.default_rng(7)
_PERM = np.concatenate([_rng.permutation(1024)] * 3)
_VAL = _rng.random(1024)
_VEC = _rng.random((1024, 3))


def _h(x, y, z):
    return _PERM[(_PERM[(_PERM[x & 1023] + y) & 1023] + z) & 1023]


def bruit(p):
    """Bruit de valeur lissé, 0..1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        wx = f[:, 0] if dx else 1 - f[:, 0]
        for dy in (0, 1):
            wy = f[:, 1] if dy else 1 - f[:, 1]
            for dz in (0, 1):
                wz = f[:, 2] if dz else 1 - f[:, 2]
                r = r + wx * wy * wz * _VAL[_h(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz)]
    return r


def fbm(p, n=3):
    r, a, s = 0, 0.5, 0
    for k in range(n):
        r = r + a * bruit(p * 2 ** k + 17.3 * k)
        s += a
        a *= 0.55
    return r / s


def cellules(p):
    """Worley : distance au premier point, écart F2 - F1, hasard de la cellule."""
    i = np.floor(p).astype(np.int64)
    f1, f2 = np.full(len(p), 9.0), np.full(len(p), 9.0)
    ident = np.zeros(len(p), np.int64)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = i + (dx, dy, dz)
                h = _h(c[:, 0], c[:, 1], c[:, 2])
                d = ((c + _VEC[h] - p) ** 2).sum(1)
                m = d < f1
                f2 = np.where(m, f1, np.minimum(f2, d))
                f1 = np.where(m, d, f1)
                ident = np.where(m, h, ident)
    f1, f2 = np.sqrt(f1), np.sqrt(f2)
    return f1, f2 - f1, _VAL[ident]


def pas(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def contraste(a):
    """Étire un bruit (qui reste autour de 0,5) sur 0..1."""
    return pas(0.24, 0.76, a)


def clair(c, k):
    """k > 0 : vers la lumière en gardant la teinte ; k < 0 : vers l'ombre, plus saturée (une peinture ne fonce pas vers le gris)."""
    k = np.asarray(k)[:, None]
    haut = np.clip(c * (1 + 0.75 * k) + k * np.array([0.13, 0.11, 0.05]), 0, 1)
    bas = np.maximum(c, 1e-4) ** (1 - 0.75 * k) * (1 + 0.62 * k)
    return np.where(k > 0, haut, np.clip(bas, 0, 1))


# ------------------------------------------------------------------ motifs : x contient p, q, t, xn, W (demi-largeur), n, px (plus petit détail), rf, rs
def _etire(x, f, long):
    return np.stack([x.q[:, 0] * f, x.q[:, 1] * f, x.q[:, 2] * f * long], 1)


def bois(c, x, fort=0.8, f=5.0, long=0.13):
    f = min(f / x.e, 0.33 / x.px)
    tors = (bruit(x.q * 0.9 / x.e) - 0.5) * 1.6
    e = _etire(x, f, long) + tors[:, None]
    a = fbm(e, 2)
    fente = pas(0.80, 0.98, 1 - np.abs(2 * a - 1) * 2.2)
    fil = bruit(e * (2.1, 2.1, 1.0) + 9)
    c = clair(c, (0.20 * (contraste(fil) - 0.5) + 0.16 * (bruit(x.p * 1.1 / x.e) - 0.5)) * fort)
    return clair(c, -0.42 * fente * fort)


def ecorce(c, x):
    c = bois(c, x, 1.25, 3.6, 0.2)
    f1, bord, h = cellules(_etire(x, min(3.2 / x.e, 0.3 / x.px), 0.42))
    return clair(c, 0.16 * (h - 0.5) - 0.3 * (1 - pas(0.02, 0.16, bord)))


def mousse(c, x):
    f1, bord, h = cellules(x.p * min(6.5 / x.e, 0.3 / x.px))
    g, _, h2 = cellules(x.p * 2.1 / x.e + 4)
    c = clair(c, 0.34 * (0.55 - f1) + 0.22 * (0.6 - g) + 0.12 * (h - 0.5))
    jaune = pas(0.55, 0.8, bruit(x.p * 1.7 / x.e)) * 0.22
    return c * (1 + jaune[:, None] * np.array([0.6, 0.25, -0.4]))


def poil(c, x):
    f = min(8.0 / x.e, 0.40 / x.px)
    onde = (bruit(x.q * 1.3 / x.e) * 1.2)[:, None]
    a = bruit(_etire(x, f, 0.13) + onde)
    b = bruit(_etire(x, f * 0.42, 0.16) + 31)
    creux = pas(0.62, 0.95, 1 - np.abs(2 * bruit(_etire(x, f * 0.75, 0.12) + onde + 57) - 1) * 1.7)      # sillons sombres entre les mèches
    bout = 0.22 * (x.t - 0.45) * x.mince
    return clair(c, 0.22 * (contraste(a) - 0.5) + 0.20 * (contraste(b) - 0.5) - 0.24 * (creux - 0.3) + bout)


def _penne(c, x, n_nerv, creux, nervure, bord):
    a = np.abs(x.xn)
    s = x.q[:, 2]
    L = np.maximum(x.W * 2.2, 0.15)
    ph = (s / L * n_nerv / 2 - a * 0.9)
    ph = ph + 0.25 * (bruit(x.p * 3 / x.e) - 0.5)
    v = np.abs((ph % 1.0) - 0.5) * 2                              # 1 sur la nervure secondaire
    assez = pas(1.6, 3.0, L / (n_nerv / 2) / x.px)                # trop petit pour la texture : on s'abstient
    c = clair(c, (creux * (pas(0.55, 0.95, v) - 0.35)) * assez)
    r = 1 - pas(0.05, 0.05 + np.maximum(0.10, 0.9 * x.px / np.maximum(x.W, 1e-3)), a)
    c = clair(c, nervure * r * pas(1.2, 2.5, x.W / x.px))
    c = clair(c, bord * pas(0.72, 1.0, a))
    return clair(c, 0.30 * (x.t - 0.5))


def plume(c, x):
    return _penne(c, x, 9 / x.e, -0.24, 0.26, -0.10)


def feuille(c, x):
    c = _penne(c, x, 5 / x.e, 0.17, 0.30, 0.07)
    return clair(c, 0.14 * (bruit(x.p * 4 / x.e) - 0.5))


def ecaille(c, x):
    W = np.maximum(x.W, 0.05)
    h = np.maximum(0.26 * x.e, 5 * x.px)
    nb = np.maximum(4, np.round(np.pi * 2 * W / h))
    th = np.arctan2(x.q[:, 1], x.q[:, 0]) / (2 * np.pi)
    v = x.q[:, 2] / h * 1.25
    pire = np.full(len(v), -9.0)
    ton = np.zeros(len(v))
    pos = np.zeros(len(v))
    for k in (1, 0):                                             # deux rangs qui se recouvrent
        r = np.floor(v) + k
        u = th * nb + 0.5 * (r % 2)
        j = np.floor(u) % nb
        dx, dy = (u % 1.0) - 0.5, v - r + 0.05
        d = np.sqrt((dx * 1.75) ** 2 + (dy * 0.85) ** 2)
        dans = (d < 0.98) & (pire < 0)
        pire = np.where(dans, d, pire)
        ton = np.where(dans, _VAL[_h(j.astype(np.int64), r.astype(np.int64), np.zeros(len(v), np.int64) + 5)], ton)
        pos = np.where(dans, d, pos)
    bord = pas(0.70, 0.95, pos)
    return clair(c, 0.18 * (ton - 0.5) + 0.20 * pas(0.35, 0.72, pos) * (1 - bord) - 0.42 * bord - 0.12 * (1 - pas(0, 0.4, pos)))


def pierre(c, x):
    w = (np.stack([bruit(x.p * 2 / x.e + k * 9) for k in range(3)], 1) - 0.5) * 0.7
    f1, bord, h = cellules(x.p * 1.15 / x.e + w)
    fis = 1 - pas(0.0, 0.05 + 0.6 * x.px, bord)
    ou = pas(0.45, 0.62, bruit(x.p * 0.8 / x.e + 50))
    c = clair(c, 0.20 * (h - 0.5) + 0.24 * (fbm(x.p * 3.2 / x.e) - 0.5) + 0.12 * (x.rf - 0.5) - 0.45 * fis * ou)
    grain = bruit(x.p * min(16.0, 0.45 / x.px))
    return clair(c, 0.13 * (grain - 0.5))


def metal(c, x):
    f = min(11.0 / x.e, 0.4 / x.px)
    raye = bruit(np.stack([x.q[:, 0] * f, x.q[:, 1] * f, x.q[:, 2] * f * 0.08], 1))
    reflet = 0.5 + 0.5 * x.n[:, 2]
    use = pas(0.56, 0.75, fbm(x.p * 1.8 / x.e))
    c = clair(c, 0.12 * (contraste(raye) - 0.5) + 0.30 * (reflet - 0.5) - 0.24 * use)
    return clair(c, 0.10 * (x.rf - 0.5))


def tissu(c, x):
    f = min(9.0 / x.e, 0.33 / x.px)
    trame = np.sin(x.q[:, 2] * f * 6.28) * np.sin((x.q[:, 0] + x.q[:, 1]) * f * 6.28)
    pli = bruit(np.stack([x.q[:, 0] * 2.4, x.q[:, 1] * 2.4, x.q[:, 2] * 0.35], 1) / x.e)
    use = pas(0.62, 0.8, fbm(x.p * 2.4 / x.e + 80))
    return clair(c, 0.05 * trame + 0.26 * (contraste(pli) - 0.5) + 0.12 * use - 0.16 * pas(0.75, 1.0, x.t))


def cuir(c, x):
    f1, bord, h = cellules(x.p * min(5.5 / x.e, 0.26 / x.px))
    return clair(c, 0.26 * (fbm(x.p * 1.6 / x.e) - 0.5) - 0.20 * (1 - pas(0.0, 0.14, bord)) + 0.08 * (h - 0.5))


def os(c, x):
    c = clair(c, 0.16 * (fbm(x.p * 2.2 / x.e) - 0.5))
    fente = pas(0.86, 1.0, 1 - np.abs(2 * bruit(_etire(x, 4.5 / x.e, 0.16)) - 1) * 2)
    c = c * (1 - (0.20 * fente)[:, None] * np.array([0.8, 1.0, 1.3]))
    ocre = pas(0.5, 0.8, bruit(x.p * 1.3 / x.e + 12)) * 0.12
    return c * (1 - ocre[:, None] * np.array([0.35, 0.8, 1.6]))


def peau(c, x):
    c = clair(c, 0.18 * (contraste(fbm(x.p * 1.5 / x.e)) - 0.5) + 0.10 * (bruit(x.p * min(9 / x.e, 0.4 / x.px)) - 0.5))
    rouge = pas(0.55, 0.85, bruit(x.p * 1.1 / x.e + 33)) * 0.10
    return c * (1 + rouge[:, None] * np.array([0.6, -0.5, -0.5]))


def champignon(c, x):
    """Chair de champignon : marbrures douces, fibres le long de la pièce, petits points clairs."""
    c = clair(c, 0.26 * (fbm(x.p * 1.25 / x.e) - 0.5) + 0.12 * (x.rf - 0.5))
    fibre = bruit(_etire(x, min(6 / x.e, 0.36 / x.px), 0.12))
    c = clair(c, x.fibre * (0.16 * (contraste(fibre) - 0.5) - 0.20 * pas(0.72, 0.95, fibre)))
    f1, _, h = cellules(x.p * 3.0 / x.e)
    return clair(c, 0.13 * (1 - pas(0.10, 0.10 + 1.5 * x.px, f1)) * (h > 0.45))


def cristal(c, x):
    f1, bord, h = cellules(x.p * 1.5 / x.e)
    c = clair(c, 0.30 * (x.rf - 0.5) + 0.34 * (h - 0.5) + 0.36 * (x.t - 0.5) * x.mince)
    return clair(c, 0.28 * (1 - pas(0, 0.07 + x.px, bord)))


def ecume(c, x):
    return c


MOTIFS = {k: v for k, v in globals().items() if k in ("bois", "ecorce", "mousse", "poil", "plume", "feuille", "ecaille", "pierre", "metal", "tissu", "cuir",
                                                       "os", "peau", "champignon", "cristal")}
ARETE = {"pierre": 1.2, "metal": 1.5, "cristal": 1.6, "bois": 1.1, "ecorce": 0.9, "os": 0.9, "cuir": 0.9, "ecaille": 0.6, "poil": 0.45, "mousse": 0.45,
         "plume": 0.6, "feuille": 0.8, "tissu": 0.8, "peau": 0.6, "champignon": 0.8}
VARIE = {"feuille": 0.26, "plume": 0.14, "poil": 0.14, "ecaille": 0.14, "pierre": 0.16, "mousse": 0.14, "os": 0.08}


class _Points:
    pass


def peindre(S, tri, b, px, ao=None):
    """S : Soupe, tri (n,) triangle de chaque point, b (n, 3) barycentriques, px : taille d'un détail minimal en studs. -> (n, 3) sRGB 0..1."""
    x = _Points()
    x.p = np.einsum("ij,ijk->ik", b, S.P[tri])
    x.q = np.einsum("ij,ijk->ik", b, S.Q[tri])
    u = np.einsum("ij,ijk->ik", b, S.U[tri])
    x.t, x.xn, x.W = u[:, 0], u[:, 1], u[:, 2]
    x.n = S.nf[tri]
    x.px = px
    x.rf = _VAL[_h(tri.astype(np.int64) // 2, S.serie[tri], S.role[tri])]
    x.rs = _VAL[_h(S.serie[tri], S.serie[tri] * 0 + 3, S.serie[tri] * 0 + 1)]
    H = S.bornes()[1][2]
    r = S.role[tri]
    c = np.stack([d["rgb"] for d in S.mat])[r]
    d_ar = b * S.haut[tri]                                       # distance à chaque arête, en studs
    larg = max(0.045 * (H / 6.5) ** 0.5, 1.1 * px)
    ang = S.arete[tri]
    vif = (pas(0.42, 1.15, ang) * (1 - pas(0.15, 1.0, d_ar / larg))).max(1)
    creux = (pas(0.35, 1.1, -ang) * (1 - pas(0.1, 1.0, d_ar / (1.6 * larg)))).max(1)
    haut = pas(0, 1, x.p[:, 2] / H) - 0.5
    for i, d in enumerate(S.mat):
        k = np.flatnonzero(r == i)
        if not len(k) or d["lueur"]:
            continue
        y = _Points()
        for n in ("p", "q", "t", "xn", "W", "n", "rf", "rs"):
            setattr(y, n, getattr(x, n)[k])
        y.px, y.e, y.fibre = px, float(d.get("echelle", 1.0)), float(d.get("fibre", 1.0))
        L = y.q[:, 2] / np.maximum(y.t, 0.02)
        y.mince = pas(1.2, 2.6, L / np.maximum(2 * y.W, 1e-3))      # 1 pour une mèche, 0 pour un gros volume
        base = c[k]
        if "hex2" in d:
            h2 = np.array([int(d["hex2"].lstrip("#")[j:j + 2], 16) for j in (0, 2, 4)]) / 255
            f = (pas(0.35, 1.0, y.t) * d.get("force2", 0.85))[:, None]
            base = base * (1 - f) + h2 * f
        mat = d.get("matiere", "peau")
        fn = MOTIFS.get(mat, peau)
        v = fn(base, y)
        g = float(d.get("force", 1.0))
        v = base + (v - base) * g * 1.45
        va = VARIE.get(mat, 0.05) * float(d.get("variation", 1.0))
        v = clair(v, va * (y.rs - 0.5) + 0.05 * float(d.get("facette", 1.0)) * (y.rf - 0.5))
        v = clair(v, float(d.get("degrade", 1.0)) * 0.26 * haut[k])
        v = clair(v, 0.30 * vif[k] * ARETE.get(mat, 0.7) * float(d.get("arete", 1.0)))
        v = clair(v, -0.24 * creux[k])
        # jamais plus vif que la palette, ni noir ni blanc pur
        mx, mn = v.max(1), v.min(1)
        sat = (mx - mn) / np.maximum(mx, 1e-6)
        b0 = np.maximum(base.max(1), 1e-6)
        s0 = (b0 - base.min(1)) / b0
        lim = np.minimum(1, (s0 * 1.08 + 0.03) / np.maximum(sat, 1e-6))[:, None]
        v = mx[:, None] - (mx[:, None] - v) * lim
        c[k] = v
    if ao is not None:
        a = np.clip(ao, 0, 1)
        k = ~S.est_lueur[tri]
        om = np.array([float(d.get("ombre", 1.0)) for d in S.mat])[r[k]]
        f = (om * (1 - a[k] ** 0.85))[:, None]                            # l'ombre est plus saturée, plus chaude, jamais noire
        c[k] = np.maximum(c[k], 1e-4) ** (1 + 0.55 * f) * (1 - f * np.array([0.54, 0.62, 0.66]))
    return np.clip(c, 0.045, 0.965)
