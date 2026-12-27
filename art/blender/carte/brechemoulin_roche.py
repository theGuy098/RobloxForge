"""Rocher en strates de la bouche de la cave : champ de distance, maillage « surface nets », boîtes de collision par blocs."""
import math

import bpy
import numpy as np

A = (-32.0, -24.0, -4.0)          # coin du volume échantillonné
L = (64.0, 46.0, 42.0)
SOL = .15


def _bruit(P, f, graine):
    """Bruit de valeurs, continu, dans [-1, 1]. P : (..., 3)."""
    r = np.random.default_rng(graine).uniform(-1, 1, (32, 32, 32))
    q = P * f + 200.0
    i = np.floor(q).astype(int)
    t = q - i
    t = t * t * (3 - 2 * t)
    s = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = np.abs(1 - a - t[..., 0]) * np.abs(1 - b - t[..., 1]) * np.abs(1 - c - t[..., 2])
                s = s + w * r[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + c) % 32]
    return s


def couloir(P, marge=0.0):
    """Négatif dans le couloir : voûte de 14 de large et 15 de haut, qui se resserre vers le fond."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    k = np.clip((y + 2) / 14, 0, 1)
    cx = 1.6 * np.clip((y + 6) / 16, 0, 1) ** 2
    w, h = 7.3 - 1.6 * k, 15.0 - 3.6 * k
    ev = np.clip((-y - 14) / 8, 0, 1) ** 1.4           # la bouche s'évase vers dehors
    w, h = w + 2.4 * ev, h + 2.6 * ev
    q = np.sqrt((np.abs(x - cx) / w) ** 3.2 + (np.clip(z, 0, None) / h) ** 3.2 + 1e-9) ** (2 / 3.2)
    d = (q - 1) * 6.2
    return np.maximum(d, y - 10.5) - marge


# blocs du rocher : (centre, demi-tailles, rotation, bascule X, bascule Y) en degrés
BLOCS = [((-14.6, 0, 7), (6.6, 13.5, 11.5), 7, 3, -7), ((15.6, 1, 5.5), (7.2, 13, 9.8), -8, 2, 6), ((-.5, -8.6, 20.6), (13.5, 8.6, 4.2), -4, 5, 3), ((1, 10, 9), (16, 9, 13), 4, -8, 0),
         ((-6, 2, 27), (9.5, 9, 4.6), 16, 3, 5), ((7.5, 4.5, 24), (9, 9, 4.4), -14, -4, 8), ((-9, 5.5, 32), (5.6, 5.6, 2.6), 34, 5, 6),
         ((-22, -8.5, 2.6), (5, 5.6, 5.6), 28, 8, -10), ((22.4, -8.6, 1.6), (4.8, 4.6, 4.6), -24, 5, 12), ((-23, 6, 4.5), (5.4, 8, 8.4), -12, 0, -9), ((22.6, 7, 3), (5, 8, 7), 14, -5, 10),
         ((-11.8, -16.6, 1.2), (3.2, 3.2, 3.6), 40, 10, 6), ((12.6, -15.6, 2.6), (3.4, 3.6, 5.4), 22, 9, 5), ((0, 15, 5), (15, 4.5, 8), 0, -12, 0), ((17.4, -18.6, .2), (2.4, 2.0, 1.9), 15, 12, 8), ((-18.6, -17.4, .3), (2.8, 2.2, 2.2), 55, -9, 8)]


def _rot(rz, rx, ry):
    a, b, c = (math.radians(v) for v in (rz, rx, ry))
    Z = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    X = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    Y = np.array([[math.cos(c), 0, math.sin(c)], [0, 1, 0], [-math.sin(c), 0, math.cos(c)]])
    return Z @ X @ Y


def champ(P):
    """Négatif dans la roche : blocs taillés à facettes, bancs de strates, joints ouverts."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    zi = z + .10 * x - .05 * y + 1.4 * _bruit(P, .06, 3)
    bancs = np.array([-9, 1.4, 4.6, 6.4, 9.8, 12.8, 14.4, 18.4, 21.0, 22.6, 26, 28.2, 31, 40])
    k = np.clip(np.searchsorted(bancs, zi) - 1, 0, len(bancs) - 2)
    av = np.array([.5, -.25, -.7, .45, 0, -.6, .7, .1, -.6, .5, -.4, .3, 0])[k]
    joint = np.minimum(zi - bancs[k], bancs[k + 1] - zi)
    av = av - .6 * np.exp(-(joint / .32) ** 2)
    d = np.full(x.shape, 1e3)
    for n, (c, h, rz, rx, ry) in enumerate(BLOCS):
        q = (P - np.array(c)) @ _rot(rz, rx, ry)
        h = np.array(h)
        e = (np.abs(q) - h).max(-1)
        r = np.random.default_rng(100 + n)
        for i in range(12):                                                         # pans coupés : chaque bloc est unique
            v = np.array([(-1) ** (i & 1), (-1) ** ((i >> 1) & 1), (-1) ** ((i >> 2) & 1) if i < 8 else r.uniform(-.3, .3)]) * r.uniform(.35, 1, 3) / h
            v = v / np.linalg.norm(v)
            e = np.maximum(e, q @ v - np.abs(v) @ h * r.uniform(.62, .84))
        g = .9
        w = np.clip(.5 + .5 * (d - e) / g, 0, 1)                                    # jonction à peine adoucie
        d = d * (1 - w) + e * w - g * w * (1 - w) * .5
    d = d - av - .9 * _bruit(P, .17, 1) - .35 * _bruit(P, .5, 2)
    d = np.maximum(d, -(couloir(P) + .4 * _bruit(P, .28, 5)))
    base = np.maximum(np.maximum(np.sqrt((x / 23) ** 2 + ((y - 1) / 19.5) ** 2) * 14 - 14 + 1.4 * _bruit(P, .2, 6), z - SOL), -4 - z)   # semelle, plancher du couloir
    return np.maximum(np.minimum(d, base), -3.0 - z)


def _nets(pas):
    n = [int(math.ceil(l / pas)) + 1 for l in L]
    g = np.stack(np.meshgrid(*[A[i] + pas * np.arange(n[i]) for i in range(3)], indexing="ij"), -1)
    F = champ(g)
    s = F < 0
    ed = [((0, 0, 0), (1, 0, 0)), ((0, 1, 0), (1, 1, 0)), ((0, 0, 1), (1, 0, 1)), ((0, 1, 1), (1, 1, 1)), ((0, 0, 0), (0, 1, 0)), ((1, 0, 0), (1, 1, 0)), ((0, 0, 1), (0, 1, 1)), ((1, 0, 1), (1, 1, 1)),
          ((0, 0, 0), (0, 0, 1)), ((1, 0, 0), (1, 0, 1)), ((0, 1, 0), (0, 1, 1)), ((1, 1, 0), (1, 1, 1))]
    c = tuple(k - 1 for k in n)

    def coin(T, o):
        return T[o[0]:o[0] + c[0], o[1]:o[1] + c[1], o[2]:o[2] + c[2]]
    som, nb = np.zeros((*c, 3)), np.zeros(c)
    for a, b in ed:
        fa, fb = coin(F, a), coin(F, b)
        ch = (fa < 0) != (fb < 0)
        t = np.where(ch, fa / np.where(np.abs(fa - fb) < 1e-9, 1, fa - fb), 0)
        som += ch[..., None] * (np.array(a) + t[..., None] * (np.array(b) - np.array(a)))
        nb += ch
    act = nb > 0
    idx = -np.ones(c, int)
    idx[act] = np.arange(act.sum())
    V = np.array(A) + pas * (np.stack(np.nonzero(act), -1) + som[act] / nb[act][:, None])
    Q = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        sl = [slice(1, k) for k in c]
        sl[ax] = slice(0, c[ax])
        s0 = s[tuple(sl)]
        sl2 = list(sl)
        sl2[ax] = slice(1, c[ax] + 1)
        s1 = s[tuple(sl2)]
        for sens in (0, 1):
            w = np.stack(np.nonzero(s0 & ~s1 if sens == 0 else ~s0 & s1), -1)
            w[:, u] += 1
            w[:, v] += 1
            f = []
            for du, dv in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                q = w.copy()
                q[:, u] += du
                q[:, v] += dv
                f.append(idx[q[:, 0], q[:, 1], q[:, 2]])
            f = np.stack(f, -1)
            Q.append(f if sens == 0 else f[:, ::-1])
    return V, np.concatenate(Q)


def rocher(lod=0):
    """Rend (sommets, faces, boîtes de collision)."""
    V, Q = _nets((.75, 1.3, 2.2)[lod])
    me = bpy.data.meshes.new("roche")
    me.from_pydata(V.tolist(), [], Q.tolist())
    o = bpy.data.objects.new("roche", me)
    bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = min(1, (9300, 2600, 700)[lod] / (2 * len(Q)))
    bpy.context.view_layer.update()
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V2, F2 = [tuple(v.co) for v in ev.vertices], [tuple(p.vertices) for p in ev.polygons]
    bpy.data.objects.remove(o)
    return V2, F2, [] if lod else boites()


def boites(pas=2.0):
    """Pavage glouton de la roche en boîtes : les cellules dont le centre est dans la pierre, réunies par grands blocs."""
    n = [int(L[i] / pas) for i in range(3)]
    g = np.stack(np.meshgrid(*[A[i] + pas * (np.arange(n[i]) + .5) for i in range(3)], indexing="ij"), -1)
    z0 = SOL - 4.0                                                    # une arase tombe juste sur le plancher du couloir
    g[..., 2] += z0 - A[2]
    m = champ(g) < 0
    plein = m.copy()
    r = []
    while m.any():
        i, j, k = (int(v[0]) for v in np.nonzero(m))
        a = [i, j, k]
        b = [i + 1, j + 1, k + 1]
        for _ in range(60):
            fait = False
            for ax in (0, 1, 2):
                if b[ax] < n[ax]:
                    s = [slice(a[q], b[q]) for q in range(3)]
                    s[ax] = slice(b[ax], b[ax] + 1)
                    if plein[tuple(s)].all() and m[tuple(s)].mean() > .12:
                        b[ax] += 1
                        fait = True
            if not fait:
                break
        m[a[0]:b[0], a[1]:b[1], a[2]:b[2]] = False
        o = (A[0], A[1], z0)
        t = [(b[q] - a[q]) * pas for q in range(3)]
        c = [o[q] + (a[q] + b[q]) / 2 * pas for q in range(3)]
        if min(b[q] - a[q] for q in range(3)) >= 1 and np.prod([b[q] - a[q] for q in range(3)]) > 2:
            r.append((tuple(c), tuple(t)))
    return r


def teinte(P):
    """Facteurs de couleur : le couloir s'assombrit jusqu'au noir, les bancs alternent, le dessus est poudré de farine."""
    P = np.array(P)
    dans = np.clip(1 - couloir(P) / 1.6, 0, 1) * (P[:, 2] > -1)
    k = np.clip((P[:, 1] + 17) / 22, 0, 1) * dans
    f = 1 - .97 * k ** .75
    zi = P[:, 2] + .10 * P[:, 0] - .05 * P[:, 1] + 1.6 * _bruit(P, .06, 3)
    f = f * (1 + .07 * np.sin(zi * 1.55) * (1 - k))
    c = np.stack([f, f * (1 - .02 * k), f * (1 + .10 * k)], -1)
    return c


def brume(m, x, y, z, rx, ry, h, a):
    """Coulée de brume : fuseau bas, effilé, ondulé, allongé dans le sens du souffle (-Y)."""
    n = 14 if not m.lod else 6
    ph = m.u(0, 6)
    P, F, c = [], [], 8
    with m.a(x, y, z, a):
        for i in range(n + 1):
            t = i / n
            w = math.sin(math.pi * min(1, t * .96 + .02)) ** .7 * (1 + .22 * math.sin(ph + t * 11)) + .03
            ox, oz = rx * .35 * math.sin(ph + t * 5), h * .25 * math.sin(ph * 2 + t * 7)
            P += [(ox + rx * w * math.cos(math.tau * j / c), ry * (1 - 2 * t), oz + h * .5 * w * math.sin(math.tau * j / c)) for j in range(c)]
        for i in range(n):
            F += [(i * c + j, i * c + (j + 1) % c, (i + 1) * c + (j + 1) % c, (i + 1) * c + j) for j in range(c)]
        F += [tuple(range(c))[::-1], tuple(n * c + j for j in range(c))]
        m.ajoute("Brume", P, F)
