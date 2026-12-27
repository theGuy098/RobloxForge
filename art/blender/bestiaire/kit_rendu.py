"""Kit du bestiaire, 3/6 : le rendu. Petit moteur en numpy, assez rapide pour l'aperçu et le film ; comme Roblox, il ne dessine pas l'envers
des faces (un trou se voit). Ombres portées, occlusion (visibilité du ciel), lueurs."""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import kit_matieres as mat

FOND_HAUT, FOND_BAS = np.array([0.30, 0.38, 0.47]), np.array([0.17, 0.22, 0.29])
SOLEIL = np.array([0.42, -0.62, 0.72]) / np.linalg.norm([0.42, -0.62, 0.72])


class Camera:
    """lacet 0 = de face, 90 = profil gauche du monstre (il regarde à droite... vu de sa gauche), 180 = dos ; tangage > 0 : vue de dessus."""

    def __init__(self, cible, lacet, tangage, W, H, taille, fov=None):
        a, e = math.radians(lacet), math.radians(tangage)
        self.d = np.array([math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)])      # du monstre vers l'œil
        self.u = np.array([math.cos(a), math.sin(a), 0.0])
        self.v = np.cross(self.d, self.u)
        self.c, self.W, self.H = np.asarray(cible, float), W, H
        self.persp = fov is not None
        if self.persp:
            self.f = H / 2 / math.tan(math.radians(fov) / 2)
            self.dist = taille / 2 / math.tan(math.radians(fov) / 2)
            self.oeil = self.c + self.d * self.dist
        else:
            self.f = H / taille

    def projeter(self, P):
        """-> x, y en pixels, profondeur (plus grand = plus près), w (pour les barycentriques)."""
        X = P - self.c
        x, y, z = X @ self.u, X @ self.v, X @ self.d
        if self.persp:
            w = np.maximum(self.dist - z, 0.05)
            return np.stack([self.W / 2 + x / w * self.f, self.H / 2 - y / w * self.f], -1), 1 / w, w
        return np.stack([self.W / 2 + x * self.f, self.H / 2 - y * self.f], -1), z, np.ones_like(z)

    def sol(self):
        """Point du sol (z = 0) vu par chaque pixel, ou NaN."""
        X, Y = np.meshgrid(np.arange(self.W) + 0.5, np.arange(self.H) + 0.5)
        a, b = (X - self.W / 2) / self.f, (self.H / 2 - Y) / self.f
        if self.persp:
            r = a[..., None] * self.u + b[..., None] * self.v - self.d
            o = self.oeil
            t = -o[2] / np.where(r[..., 2] < -1e-4, r[..., 2], np.nan)
            return o + r * t[..., None]
        o = self.c + a[..., None] * self.u + b[..., None] * self.v
        if self.d[2] < 0.02:
            return np.full(o.shape, np.nan)
        return o - self.d * (o[..., 2] / self.d[2])[..., None]


def tramer(p, z, W, H, cull=True):
    """Rastérise n triangles : p (n, 3, 2) pixels, z (n, 3). -> (pixels, triangles, bary écran) du plus proche en chaque pixel."""
    a = (p[:, 1, 0] - p[:, 0, 0]) * (p[:, 2, 1] - p[:, 0, 1]) - (p[:, 2, 0] - p[:, 0, 0]) * (p[:, 1, 1] - p[:, 0, 1])
    lo = np.floor(p.min(1) - 0.5).astype(np.int64)
    hi = np.ceil(p.max(1) - 0.5).astype(np.int64)
    lo = np.maximum(lo, 0)
    hi = np.minimum(hi, (W - 1, H - 1))
    ok = (hi >= lo).all(1) & (np.abs(a) > 1e-9) & np.isfinite(a)
    if cull:
        ok &= a < 0                                              # y vers le bas : face avant = sens horaire à l'écran
    ids = np.flatnonzero(ok)
    pix_l, tri_l, z_l, b_l = [], [], [], []
    t = hi[ids] - lo[ids] + 1
    cl = np.maximum(np.ceil(np.log2(t)), 0).astype(int)
    for code in np.unique(cl[:, 0] * 64 + cl[:, 1]):
        sel = ids[cl[:, 0] * 64 + cl[:, 1] == code]
        w, h = 1 << (code // 64), 1 << (code % 64)
        gx, gy = (g.ravel() for g in np.meshgrid(np.arange(w), np.arange(h)))
        paquet = max(1, 3_000_000 // (w * h))
        for d in range(0, len(sel), paquet):
            s = sel[d:d + paquet]
            X, Y = lo[s, 0, None] + gx, lo[s, 1, None] + gy
            fx, fy = X + 0.5, Y + 0.5
            q, inv = p[s], 1 / a[s, None]
            w1 = ((fx - q[:, 0, 0, None]) * (q[:, 2, 1] - q[:, 0, 1])[:, None] - (q[:, 2, 0] - q[:, 0, 0])[:, None] * (fy - q[:, 0, 1, None])) * inv
            w2 = ((q[:, 1, 0] - q[:, 0, 0])[:, None] * (fy - q[:, 0, 1, None]) - (fx - q[:, 0, 0, None]) * (q[:, 1, 1] - q[:, 0, 1])[:, None]) * inv
            i, j = np.nonzero((w1 >= -1e-7) & (w2 >= -1e-7) & (w1 + w2 <= 1 + 1e-7) & (X < W) & (Y < H))
            if not len(i):
                continue
            b1, b2 = w1[i, j], w2[i, j]
            k = s[i]
            zz = z[k, 0] + b1 * (z[k, 1] - z[k, 0]) + b2 * (z[k, 2] - z[k, 0])
            pix_l.append(Y[i, j] * W + X[i, j])
            tri_l.append(k)
            z_l.append(zz)
            b_l.append(np.stack([1 - b1 - b2, b1, b2], 1))
    if not pix_l:
        return np.zeros(0, int), np.zeros(0, int), np.zeros((0, 3)), np.zeros(0)
    pix, tri, zz, b = np.concatenate(pix_l), np.concatenate(tri_l), np.concatenate(z_l), np.concatenate(b_l)
    fond = np.full(W * H, -np.inf)
    np.maximum.at(fond, pix, zz)
    g = np.flatnonzero(zz >= fond[pix])
    _, un = np.unique(pix[g], return_index=True)
    g = g[un]
    return pix[g], tri[g], b[g], zz[g]


class CarteOmbre:
    """Carte de profondeur orthographique vue de la direction d (du monstre vers la lumière)."""

    def __init__(self, P, d, n=256, marge=0.02):
        d = d / np.linalg.norm(d)
        a = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([0, 1.0, 0])
        self.u = np.cross(a, d)
        self.u /= np.linalg.norm(self.u)
        self.v, self.d, self.n = np.cross(d, self.u), d, n
        X = P.reshape(-1, 3)
        q = np.stack([X @ self.u, X @ self.v], 1)
        lo, hi = q.min(0), q.max(0)
        self.lo = lo - marge
        self.k = (n - 1) / max((hi - lo).max() + 2 * marge, 1e-6)
        pq = ((q - self.lo) * self.k).reshape(-1, 3, 2)
        z = (X @ d).reshape(-1, 3)
        pix, _, _, zz = tramer(pq, z, n, n, cull=False)
        self.z = np.full(n * n, -np.inf)
        self.z[pix] = zz

    def vu(self, p, biais, pcf=False):
        x = (p @ self.u - self.lo[0]) * self.k
        y = (p @ self.v - self.lo[1]) * self.k
        z = p @ self.d + biais
        r = 0
        dec = ((0, 0),) if not pcf else ((-0.7, -0.7), (0.7, -0.7), (-0.7, 0.7), (0.7, 0.7), (0, 0))
        for dx, dy in dec:
            i, j = np.floor(x + dx).astype(np.int64), np.floor(y + dy).astype(np.int64)
            dans = (i >= 0) & (j >= 0) & (i < self.n) & (j < self.n)
            zc = np.where(dans, self.z[np.clip(j, 0, self.n - 1) * self.n + np.clip(i, 0, self.n - 1)], -np.inf)
            r = r + (z >= zc)
        return r / len(dec)


class Occlusion:
    """Part de ciel visible, 0..1. Calculée une fois sur une grille de points par triangle (cartes d'ombre depuis `nb` directions), puis
    interpolée : `occ(tri, bary)`."""
    N = 4

    def __init__(self, S, nb=40, n=224):
        N = self.N
        ij = [(i, j) for i in range(N + 1) for j in range(N + 1 - i)]
        self.table = np.zeros((N + 2, N + 2), int)
        for k, (i, j) in enumerate(ij):
            self.table[i, j] = k
        b = np.array([[N - i - j, i, j] for i, j in ij], float) / N
        b = b * 0.88 + 0.04                                      # en retrait des arêtes : ne touche pas la face voisine
        P = S.P
        p = np.einsum("kc,tcx->tkx", b, P).reshape(-1, 3)
        nrm = np.repeat(S.nf, len(ij), 0)
        visible = P[~S.cache] if S.cache.any() else P              # pièces cachées (CACHEES) : ni ombre donnée, ni ombre reçue
        bi = 0.022 * np.ptp(P.reshape(-1, 3), axis=0).max() / 6
        r, s = np.zeros(len(p)), np.zeros(len(p))
        for i in range(nb):
            z = 1 - 2 * (i + 0.5) / nb
            h, a = math.sqrt(1 - z * z), i * 2.399963
            d = np.array([h * math.cos(a), h * math.sin(a), z])
            # la lumière du sol compte moins que celle du ciel ; le devant du monstre est un peu favorisé
            poids = (1.0 if z > -0.1 else 0.42) * (1.12 if d[1] < 0 else 0.95)
            c = CarteOmbre(visible, d, n)
            f = nrm @ d
            k = np.flatnonzero(f > 0.02)
            f = f[k] * poids
            r[k] += f * c.vu(p[k] + nrm[k] * (2.2 * bi), bi)
            s[k] += f
        self.v = (r / np.maximum(s, 1e-6)).reshape(len(P), -1)
        self.v[S.cache] = 1.0

    def __call__(self, tri, b):
        N = self.N
        u, v = np.clip(b[:, 1], 0, 1) * N, np.clip(b[:, 2], 0, 1) * N
        i, j = np.minimum(u.astype(int), N - 1), np.minimum(v.astype(int), N - 1)
        fu, fv = u - i, v - j
        haut = (fu + fv > 1) & (i + j + 2 <= N)
        T, G = self.table, self.v[tri]
        g = lambda a, c: G[np.arange(len(tri)), T[np.minimum(a, N), np.minimum(c, N - np.minimum(a, N))]]
        A, B, C = g(i, j), g(i + 1, j), g(i, j + 1)
        bas = A + (B - A) * fu + (C - A) * fv
        D = g(i + 1, j + 1)
        return np.where(haut, D + (C - D) * (1 - fu) + (B - D) * (1 - fv), bas)


def _lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def flou(im, r):
    """Flou gaussien approché (trois moyennes glissantes), image (H, W, 3)."""
    r = max(1, int(r))
    for axe in (0, 1):
        for _ in range(3):
            c = np.cumsum(np.concatenate([np.repeat(np.take(im, [0], axe), r + 1, axe), im, np.repeat(np.take(im, [-1], axe), r, axe)], axe), axe)
            n = c.shape[axe]
            im = (np.take(c, range(2 * r + 1, n), axe) - np.take(c, range(0, n - 2 * r - 1), axe)) / (2 * r + 1)
    return im


def echantillonner(img, uv):
    """Lecture bilinéaire, v vers le haut."""
    h, w = img.shape[:2]
    x, y = np.clip(uv[:, 0], 0, 1) * w - 0.5, (1 - np.clip(uv[:, 1], 0, 1)) * h - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    g = lambda i, j: img[np.clip(j, 0, h - 1), np.clip(i, 0, w - 1)]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def fond(cam):
    y = np.linspace(0, 1, cam.H)[:, None, None]
    return np.broadcast_to(FOND_HAUT * (1 - y) + FOND_BAS * y, (cam.H, cam.W, 3)).copy()


def dessiner(S, cam, ss=2, P=None, N=None, texture=None, occ=None, px=0.05, sol=True, ombre=None, dessus=None, uni=None, lueurs=True):
    """Image (H, W, 3) sRGB 0..1. texture : image (h, w, 3) lue par S.uv, sinon peinture directe (aperçu). dessus(cam, rgb) : effets.
    P, N : sommets et normales déplacés par l'animation."""
    P = S.P if P is None else P
    N = S.N if N is None else N
    grand = Camera.__new__(Camera)
    grand.__dict__.update(cam.__dict__)
    grand.W, grand.H, grand.f = cam.W * ss, cam.H * ss, cam.f * ss
    q, z, w = grand.projeter(P)
    pix, tri, b, _ = tramer(q, z, grand.W, grand.H)
    if grand.persp:
        b = b / w[tri]
        b /= b.sum(1, keepdims=True)
    p = np.einsum("ij,ijk->ik", b, P[tri])
    if sol and (cam.oeil[2] > 0 if cam.persp else cam.d[2] > 0):    # caméra au-dessus du sol : le plan z = 0 cache tout ce qui est dessous
        k = p[:, 2] > -0.01
        pix, tri, b, p = pix[k], tri[k], b[k], p[k]
    n = np.einsum("ij,ijk->ik", b, N[tri])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    ombre = ombre or CarteOmbre(P, SOLEIL, 768)
    biais = 0.012 * P[..., 2].max()
    lum = S.est_lueur[tri]
    if uni is not None:
        c = np.broadcast_to(np.asarray(uni, float), (len(tri), 3)).copy()
    elif texture is not None:
        c = echantillonner(texture, np.einsum("ij,ijk->ik", b, S.uv[tri]))
        c[lum] = np.stack([d["rgb"] for d in S.mat])[S.role[tri[lum]]]
    else:
        c = mat.peindre(S, tri, b, px, occ(tri, b) if occ else None)
    c = _lin(c)
    direct = np.maximum(n @ SOLEIL, 0) * ombre.vu(p + n * biais, biais * 0.5, True)
    ciel = 0.5 + 0.5 * n[:, 2]
    vue = cam.d if not cam.persp else None
    v = (cam.oeil - p) if vue is None else np.broadcast_to(vue, p.shape)
    v = v / np.linalg.norm(v, axis=1, keepdims=True)
    bord = (1 - np.clip((n * v).sum(1), 0, 1)) ** 3 * (0.35 + 0.65 * ciel)
    L = (direct[:, None] * np.array([0.98, 0.90, 0.79]) + (0.29 + 0.29 * ciel)[:, None] * np.array([0.97, 0.98, 1.02]) + bord[:, None] * 0.16)
    eclaire = c * L
    if lum.any():
        eclaire[lum] = c[lum] * (1.02 + 0.10 * np.clip((n[lum] * v[lum]).sum(1), 0, 1))[:, None]
    im = _lin(fond(grand)).reshape(-1, 3)
    if sol:
        g = grand.sol().reshape(-1, 3)
        k = np.isfinite(g[:, 0])
        gp = g[k]
        t = np.hypot(gp[:, 0], gp[:, 1]) / (0.62 * max(np.ptp(P[..., 0]), np.ptp(P[..., 1]), P[..., 2].max()))
        case = ((np.floor(gp[:, 0]) + np.floor(gp[:, 1])) % 2)[:, None] * 0.035
        s = ombre.vu(gp + (0, 0, biais), biais, True)[:, None]
        cs = np.array([0.105, 0.125, 0.145]) * (1 + case * 4) * (0.42 + 0.58 * s) * 1.25
        a = (1 - mat.pas(1.0, 1.6, t))[:, None]
        im[k] = im[k] * (1 - a) + cs * a
    im[pix] = eclaire
    im = im.reshape(grand.H, grand.W, 3)
    if lum.any() and lueurs:
        h = np.zeros_like(im).reshape(-1, 3)
        h[pix[lum]] = c[lum]
        h = h.reshape(grand.H, grand.W, 3)[::ss, ::ss]
        r = cam.H / 90
        h = flou(h, r) * 0.55 + flou(h, r * 3) * 0.6
        im = im + np.repeat(np.repeat(h, ss, 0), ss, 1) * 0.75
    im = im.reshape(cam.H, ss, cam.W, ss, 3).mean((1, 3))
    if dessus is not None:
        im = dessus(cam, im)
    return _srgb(im)


# ------------------------------------------------------------------ planches
def police(t):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "DejaVuSans-Bold.ttf", "arialbd.ttf"):
        try:
            return ImageFont.truetype(f, t)
        except OSError:
            pass
    return ImageFont.load_default(t)


def image(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))


def etiqueter(im, texte, t=15):
    d = ImageDraw.Draw(im)
    f = police(t)
    d.text((9, 7), texte, font=f, fill=(10, 14, 20))
    d.text((8, 6), texte, font=f, fill=(235, 240, 245))
    return im


def cadrer(S, lacet, tangage, W, H, fov=None, marge=1.10, zone=None):
    """Caméra qui cadre le monstre (ou les points `zone`) en entier."""
    X = (S.P if zone is None else zone).reshape(-1, 3)
    c = (X.min(0) + X.max(0)) / 2
    cam = Camera(c, lacet, tangage, W, H, 1.0)
    x, y = (X - c) @ cam.u, (X - c) @ cam.v
    c = c + cam.u * (x.min() + x.max()) / 2 + cam.v * (y.min() + y.max()) / 2
    t = max(np.ptp(y), np.ptp(x) * H / W) * marge
    if fov:
        t *= 1.10
    return Camera(c, lacet, tangage, W, H, t, fov)
