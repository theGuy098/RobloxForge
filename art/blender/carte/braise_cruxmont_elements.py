"""Éléments partagés par les deux villes : murs, baies, toits, cheminées, mobilier. Tout s'écrit dans un Mo."""
from braise_cruxmont_kit import *  # noqa: F401,F403


# --- gros œuvre ------------------------------------------------------------------------------

def mur(m, a, b, z0, h, ep=1.6, trous=(), k="Stone", k2=None, pas=2.1, creux=0.8, fruit=0.0, bandeau="Trim", interieur=False):
    """Mur en orgues taillées de a vers b (extérieur à droite du chemin). trous = [(u centre, largeur, z bas, hauteur)]."""
    a, b = V((*a, 0)), V((*b, 0))
    d = b - a
    L = d.length
    if m.lod:
        pas *= 2.2 if m.lod == 1 else 5
    with m.at(a.x, a.y, z0, math.degrees(math.atan2(d.y, d.x))):
        bornes = [0.0, L]
        for u, w, zb, hh in trous:
            bornes += [u - w / 2, u + w / 2]
        bornes = sorted(set(round(q, 3) for q in bornes))
        for u0, u1 in zip(bornes, bornes[1:]):
            n = max(1, round((u1 - u0) / pas))
            ici = sorted((zb, zb + hh) for u, w, zb, hh in trous if u - w / 2 < (u0 + u1) / 2 < u + w / 2)
            z, morceaux = 0.0, []
            for zb, zh in ici:
                if zb > z + 0.05:
                    morceaux.append((z, zb))
                z = zh
            if h > z + 0.05:
                morceaux.append((z, h))
            for i in range(n):
                x0, x1 = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
                w = x1 - x0
                for za, zc in morceaux:
                    cr = creux * m.r.uniform(0.55, 1.25)
                    coupe = [za, zc]
                    if zc - za > 7 and not m.lod:
                        coupe.insert(1, melange(za, zc, m.r.uniform(0.25, 0.75)))
                    for q, (zz0, zz1) in enumerate(zip(coupe, coupe[1:])):
                        cc = cr * (1 if q == 0 else m.r.uniform(0.75, 1.1))
                        y0, y1 = fruit * zz0, fruit * zz1
                        pts = [(x0, ep / 2), (x1, ep / 2), (x1, -ep / 2), (x0 + w * .72, -ep / 2 - cc), (x0 + w * .28, -ep / 2 - cc), (x0, -ep / 2)]
                        base = [(px, py + (y0 if py < 0 else 0)) for px, py in pts]
                        kk = k2 if k2 and m.r.random() < 0.3 else k
                        P = [(px, py, zz0) for px, py in base] + [(px, py + (y1 if py < 0 else 0), zz1 - (0.05 if q == 0 and len(coupe) > 2 else 0)) for px, py in pts]
                        N = 6
                        m.faces(kk, P, [(j, (j + 1) % N, N + (j + 1) % N, N + j) for j in range(N)] + [tuple(range(N, 2 * N)), tuple(range(N - 1, -1, -1))])
        if bandeau:
            y = -ep / 2 + fruit * h - creux * 0.6
            m.bloc(bandeau, (L / 2, y / 2 + 0.2, h + 0.1), (L + 0.6, ep + creux * 1.6, 1.0), ch=0.15)
            nr = max(1, int(L / 4.6))
            for i in range(nr):
                m.rivet(bandeau, ((i + 0.5) * L / nr, y / 2 + 0.2 - (ep + creux * 1.6) / 2, h + 0.1), (0, -1, 0), 0.3, 4)


def enceinte(m, x0, y0, x1, y1, z0, h, trous=None, angle="Stone", **kw):
    """Quatre murs. trous = {'S': [...], 'E': [...], 'N': [...], 'O': [...]} ; u compté dans le sens du parcours."""
    trous = trous or {}
    C = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    for i, c in enumerate("SENO"):
        if trous.get(c, 0) is None:
            continue
        mur(m, C[i], C[(i + 1) % 4], z0, h, trous=trous.get(c, ()), **kw)
    if angle:
        for x, y in C:
            m.orgue(angle, x, y, z0, z0 + h + 0.9, 1.9, 6, 3, 0.15)


def baie(m, x, y, z, larg, haut, rz=0.0, porte=None, seuil=True, k=None, ep=2.6, rideau=None):
    """Encadrement de porte (jambages, linteau en trois claveaux) ; porte = None, 'fermee' ou 'ouverte'. Face vers -Y local."""
    k = k or m.cadre
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            nb = 3 if not m.lod else 1
            for i in range(nb):
                h = haut / nb
                m.bloc(k, (s * (larg / 2 + 0.75), -0.3, h * (i + 0.5)), (1.6 + m.j(0.18), ep + m.j(0.2), h - 0.06), ch=0.18)
        H = 1.9
        for i, q in enumerate((-1, 0, 1) if not m.lod else (0,)):
            w = (larg + 3.4) / (3 if not m.lod else 1)
            m.bloc(k, (q * w, -0.35 - (0.25 if q == 0 else 0), haut + H / 2 + (0.35 if q == 0 else 0)), (w - 0.06, ep + 0.3, H + (0.7 if q == 0 else 0)), (0, 0, 0), ch=0.2)
        if seuil:
            m.bloc(k, (0, -0.8, 0.12), (larg + 2.6, ep + 1.4, 0.45), ch=0.12)
        if porte:
            ang = 0 if porte == "fermee" else 104
            with m.at(-larg / 2, 0.2, 0.3, ang):
                m.planches("Wood", (0, 0.2, 0), (1, 0, 0), (0, 0, 1), larg, haut - 0.35, 5, 0.32, bout=0.0)
                for zz in (haut * 0.2, haut * 0.76):
                    m.bloc("Trim", (larg * 0.46, -0.22, zz), (larg * 0.88, 0.2, 0.55), ch=0.05)
                    for i in range(4):
                        m.rivet("Trim", (larg * (0.12 + 0.22 * i), -0.33, zz), (0, -1, 0), 0.17)
                if not m.lod:
                    m.tube("Trim", [(larg * 0.84 + 0.42 * math.cos(t), -0.45, haut * 0.46 + 0.42 * math.sin(t)) for t in [TAU * i / 8 for i in range(9)]], 0.09, 4)
        if rideau:
            n = 4
            for i in range(n):
                w = larg / n
                if m.lod and i:
                    continue
                w = larg if m.lod else w
                m.drap(rideau, (-larg / 2 + w * i + 0.05, 0.75, haut - 0.1), (-larg / 2 + w * (i + 1) + (0.0 if m.lod else 0.25), 0.75 + (i % 2) * 0.14, haut - 0.1),
                       haut * (0.55 if i % 2 else 0.4), 0.14, 0.7, 4, 3, 0.1, creux=0.0)


def fenetre(m, x, y, z, larg, haut, rz=0.0, k=None, volets=False, croix=(1, 1), allumee=True):
    """Fenêtre habitée : appui, encadrement, croisillons de métal, vitre allumée en retrait."""
    k = k or m.cadre
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            m.bloc(k, (s * (larg / 2 + 0.35), -0.5, haut / 2), (0.8, 1.6, haut + 0.2), ch=0.14)
        m.bloc(k, (0, -0.75, -0.3), (larg + 2.0, 2.1, 0.65), ch=0.15)
        m.bloc(k, (0, -0.6, haut + 0.45), (larg + 1.9, 1.8, 1.0), ch=0.18, haut=0.86)
        m.bloc("Glow" if allumee else "Roof", (0, 0.25, haut / 2), (larg + 0.1, 0.25, haut + 0.1))
        if not m.lod:
            nx, nz = croix
            for i in range(nx):
                m.bloc("Trim", (-larg / 2 + larg * (i + 1) / (nx + 1), 0.2, haut / 2), (0.26, 0.75, haut))
            for i in range(nz):
                m.bloc("Trim", (0, 0.2, haut * (i + 1) / (nz + 1)), (larg, 0.69, 0.26))
        if volets and m.lod < 2:
            for s in (-1, 1):
                with m.at(s * (larg / 2 + 0.8), -0.95, 0, s * 14):
                    x0 = 0 if s > 0 else -larg * 0.55
                    m.planches("Wood", (x0, 0.1, 0), (1, 0, 0), (0, 0, 1), larg * 0.55, haut, 3, 0.22, bout=0.12)
                    if not m.lod:
                        for zz in (0.22, 0.78):
                            m.bloc("Trim", (x0 + larg * 0.275, -0.2, haut * zz), (larg * 0.5, 0.12, 0.28))


def plancher(m, k, x0, y0, x1, y1, z, n=10, ep=0.5, trou=None, sens="x"):
    """Plancher (dessus à z). trou = (x0, y0, x1, y1) pour l'escalier."""
    zones = [(x0, y0, x1, y1)]
    if trou:
        a, b, c, d = trou
        zones = [z_ for z_ in ((x0, y0, x1, b), (x0, d, x1, y1), (x0, b, a, d), (c, b, x1, d)) if z_[2] - z_[0] > 0.1 and z_[3] - z_[1] > 0.1]
    for a, b, c, d in zones:
        nn = max(1, round(n * ((d - b) / (y1 - y0) if sens == "x" else (c - a) / (x1 - x0))))
        if sens == "x":
            m.planches(k, (a, d, z - ep), (0, -1, 0), (1, 0, 0), d - b, c - a, nn, ep, 0.05, 0.04, 0.0)
        else:
            m.planches(k, (a, b, z - ep), (1, 0, 0), (0, 1, 0), c - a, d - b, nn, ep, 0.05, 0.04, 0.0)
        m.col(((a + c) / 2, (b + d) / 2, z - 0.5), (c - a, d - b, 1))


def dallage(m, k, x0, y0, x1, y1, z, pas=4.0, ep=0.5, k2=None):
    if m.lod:
        return m.bloc(k, ((x0 + x1) / 2, (y0 + y1) / 2, z - ep / 2), (x1 - x0, y1 - y0, ep))
    nx, ny = max(1, round((x1 - x0) / pas)), max(1, round((y1 - y0) / pas))
    dx, dy = (x1 - x0) / nx, (y1 - y0) / ny
    for j in range(ny):
        for i in range(nx):
            kk = k2 if k2 and m.r.random() < 0.25 else k
            m.bloc(kk, (x0 + dx * (i + 0.5), y0 + dy * (j + 0.5), z - ep / 2 + m.j(0.05)), (dx - 0.1, dy - 0.1, ep))


def escalier(m, x, y, z, larg, course, haut, rz=0.0, n=None, k="Wood", limon="Trim", plein=False, garde=True):
    """Escalier montant vers +Y local, départ en (x, y, z). Pente à garder sous 42 degrés."""
    n = n or max(4, round(haut / 1.15))
    with m.at(x, y, z, rz):
        q = n if not m.lod else max(3, n // 3)
        for i in range(q):
            zz, yy = haut * (i + 1) / q, course * (i + 0.5) / q
            if plein:
                m.bloc(k, (0, yy, zz / 2), (larg, course / q + 0.02, zz))
            else:
                m.bloc(k, (0, yy, zz - 0.2), (larg, course / q + 0.35, 0.4), ch=0.08)
        if not plein:
            for s in (-1, 1):
                m.poutre(limon, (s * larg / 2, 0, 0.3), (s * larg / 2, course, haut - 0.3), 0.4, 1.3)
        if garde and not m.lod:
            for s in (-1, 1):
                for i in range(0, n + 1, 3):
                    t = i / n
                    m.poutre(limon, (s * larg / 2, course * t, haut * t), (s * larg / 2, course * t, haut * t + 3.3), 0.28)
                m.poutre(limon, (s * larg / 2, 0, 3.3), (s * larg / 2, course, haut + 3.3), 0.36, 0.36)
        m.rampe((0, 0, 0), (0, course, haut), larg)


# --- toits --------------------------------------------------------------------------------------

class Casque:
    """Toit à deux pans courbes, faîte le long de X, relevé aux deux bouts comme une enclume."""

    def __init__(self, lx, ly, h, deb=3.0, bout=2.6, lift=2.2, creux=1.35, bas=1.0, chute=0.0):
        self.lx, self.ly, self.h, self.deb, self.bout, self.lift, self.creux, self.bas, self.chute = lx, ly, h, deb, bout, lift, creux, bas, chute

    def z(self, x, y):
        """Hauteur du toit (0 au nu du mur) en (x, y)."""
        Y = self.ly / 2 + self.deb
        v = max(0.0, 1 - abs(y) / Y)
        return -self.bas + (self.h + self.bas) * v ** self.creux + self.lift * abs(2 * x / (self.lx + 2 * self.bout)) ** 3

    def pan(self, s):
        X, Y = self.lx / 2 + self.bout, self.ly / 2 + self.deb

        def f(u, v):
            x, y = (2 * u - 1) * X * (1 - self.chute * v), s * Y * (1 - v)
            return (x, y, self.z(x, y))
        return f

    def couvrir(self, m, nu, nv, k="Roof", sous="Wood", ep=0.45, corne=True, crete="Trim"):
        for s in (-1, 1):
            m.ecailles(k, self.pan(s), nu, nv, ep, sous=sous, ep_sous=0.55)
        X = (self.lx / 2 + self.bout) * (1 - self.chute)
        n = 12 if not m.lod else 4
        P = [(-X + 2 * X * i / n, 0, self.z(-X + 2 * X * i / n, 0) + 0.35) for i in range(n + 1)]
        m.tube(crete, P, 0.75, 6)
        if not m.lod:
            for i in range(1, 2 * n):
                x = -X + X * i / n
                m.bloc(crete, (x, 0, self.z(x, 0) + 1.25), (0.5, 0.35, 1.0), haut=0.3)
        if corne:   # une corne d'enclume d'un côté, un talon de l'autre
            z = self.z(X, 0)
            m.tube(crete, [(X - 0.8, 0, z + 0.4), (X + 1.2, 0, z + 1.1), (X + 3.2, 0, z + 2.6), (X + 4.6, 0, z + 5.0)], lambda t: 1.05 * (1 - t) ** 0.8 + 0.06, 8)
            m.bloc(crete, (-X - 0.6, 0, z + 1.0), (2.8, 2.0, 2.4), (0, 14, 0), ch=0.25, haut=1.25)

    def pignon(self, m, x, k="Stone", dehors=1, n=9, ep=1.4, trou=None, z0=0.0, k2=None):
        """Remplit le mur sous le toit, au plan X = x. trou = (y, z, larg, haut)."""
        L = self.ly
        if m.lod:
            n = max(3, n // 2)
        for i in range(n):
            y0, y1 = -L / 2 + L * i / n, -L / 2 + L * (i + 1) / n
            a, b = self.z(x, y0) - 0.5, self.z(x, y1) - 0.5
            c = 0.35 * m.r.uniform(0.3, 1.2) * dehors
            zs = [(z0, a, b)]
            if trou and y1 > trou[0] - trou[2] / 2 + 0.05 and y0 < trou[0] + trou[2] / 2 - 0.05:
                zs = [(z0, trou[1], trou[1]), (trou[1] + trou[3], a, b)]
            for zb, za, zc in zs:
                if min(za, zc) < zb:
                    za, zc = max(za, zb + 0.01), max(zc, zb + 0.01)
                x0, x1 = x - ep / 2 * dehors, x + ep / 2 * dehors + c
                kk = k2 if k2 and m.r.random() < .3 else k
                m.hexa(kk, [(x0, y0, zb), (x1, y0 + .12, zb), (x1, y1 - .12, zb), (x0, y1, zb)], [(x0, y0, za), (x1, y0 + .12, za), (x1, y1 - .12, zc), (x0, y1, zc)])

    def rive(self, m, x, k="Trim", l=0.7, h=1.1):
        """Planche de rive le long du bord du toit."""
        n = 8 if not m.lod else 3
        for s in (-1, 1):
            f = self.pan(s)
            u = 0.5 + x / (self.lx + 2 * self.bout)
            P = [V(f(u, i / n)) - V((0, 0, 0.35)) for i in range(n + 1)]
            for a, b in zip(P, P[1:]):
                m.poutre(k, a, b + (b - a) * 0.04, l, h)


def cheminee(m, x, y, z0, h, r=2.2, feu=True, k="Stone", chapeau=True, tors=0.0):
    """Souche d'orgues cerclée de cuivre, mitre de métal et braise au fond."""
    n = 6
    for i in range(n):
        a = TAU * i / n
        m.orgue(k, x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), z0, z0 + h + .1, r * 0.66, 6, 3 if h > 12 else 2, 0.0, dt=(tors, 0), k2="Wall")
    for f in (0.35, 0.78):
        m.tour("Trim", [(r * 1.28, -0.45), (r * 1.36, 0), (r * 1.28, 0.45)], 10, (x + tors * f, y, z0 + h * f))
    x += tors
    if chapeau:
        zz = z0 + h
        m.tour("Trim", [(r * 1.3, -1.0), (r * 1.45, -0.2), (r * 1.35, 0.4), (r * 0.95, 0.9)], 10, (x, y, zz))
        if feu:
            m.tour("Glow", [(r * 0.9, 0.7), (0.01, 1.3)], 8, (x, y, zz), bouchons=False)
        for i in range(4):
            a = TAU * (i + .5) / 4
            m.poutre("Trim", (x + r * math.cos(a), y + r * math.sin(a), zz + 0.6), (x + r * 0.9 * math.cos(a), y + r * 0.9 * math.sin(a), zz + 2.6), 0.32)
        m.tour("Trim", [(r * 1.55, 2.5), (r * 1.6, 2.8), (r * 0.7, 4.0), (r * 0.25, 5.2), (0.05, 5.6)], 10, (x, y, zz))
    m.point("fumee", x, y, z0 + h + 3)


def tuyau(m, pts, r=0.8, k="Trim"):
    """Conduit de cuivre coudé avec brides boulonnées."""
    m.tube(k, pts, r, 10)
    if m.lod:
        return
    for a, b in zip(pts[1:], pts[2:]):
        d = (V(b) - V(a)).normalized()
        m.cyl(k, V(a) - d * 0.18, V(a) + d * 0.18, r * 1.32, 10)


# --- extérieur -----------------------------------------------------------------------------------

def corde_linge(m, a, b, nb=4, h=4.2, k="Accent", corde="Trim", mou=1.0):
    a, b = V(a), V(b)
    P = [a.lerp(b, i / 8) - V((0, 0, 4 * mou * (i / 8) * (1 - i / 8))) for i in range(9)]
    m.tube(corde, P, 0.07 if not m.lod else 0.14, 4 if not m.lod else 3)
    for i in range(nb):
        t0, t1 = (i + 0.12) / nb, (i + 0.86) / nb
        p, q = [a.lerp(b, t) - V((0, 0, 4 * mou * t * (1 - t) + 0.05)) for t in (t0, t1)]
        m.drap(k, p, q, h * m.r.uniform(0.6, 1.1), 0.22, m.r.choice((1, 1.5, 2)), 7, 3, 0.1, m.r.uniform(0, 0.25), creux=0.1)


def tonneau(m, x, y, z=0.0, r=1.25, h=2.9, couche=False):
    M = Matrix.Rotation(rad(90), 4, "X") @ Matrix.Translation((0, 0, -h / 2)) if couche else None
    with m.at(x, y, z + (r if couche else 0), mat=M):
        m.tour("Wood", [(r * .8, 0), (r * .95, h * .25), (r, h * .5), (r * .95, h * .75), (r * .8, h)], 12)
        if not m.lod:
            for f, q in ((0.12, .9), (0.36, 1.0), (0.64, 1.0), (0.88, .9)):
                m.tour("Trim", [(r * q * 1.01, -0.13), (r * q * 1.04, 0), (r * q * 1.01, 0.13)], 12, (0, 0, h * f), bouchons=False)


def caisse(m, x, y, z=0.0, s=2.4, rz=0.0):
    with m.at(x, y, z, rz):
        if m.lod:
            return m.bloc("Wood", (0, 0, s / 2), (s, s, s))
        for q in range(4):
            with m.at(rz=90 * q):
                m.planches("Wood", (-s / 2, -s / 2 + 0.16, 0.05), (1, 0, 0), (0, 0, 1), s, s - 0.1, 3, 0.16, bout=0.0)
                m.bloc("Trim", (-s / 2, -s / 2, s / 2), (0.3, 0.3, s + 0.1))
        m.planches("Wood", (-s / 2, -s / 2, s - 0.2), (1, 0, 0), (0, 1, 0), s, s, 3, 0.18, bout=0.0)


def banc(m, x, y, z=0.0, L=6.0, rz=0.0):
    with m.at(x, y, z, rz):
        m.bloc("Wood", (0, 0, 1.75), (L, 1.4, 0.35), ch=0.1)
        for s in (-1, 1):
            m.bloc("Wood", (s * L * 0.38, 0, 0.8), (0.4, 1.2, 1.6), (0, s * 8, 0), ch=0.06)
        if not m.lod:
            m.poutre("Trim", (-L * 0.38, 0, 0.7), (L * 0.38, 0, 0.7), 0.22)


def table(m, x, y, z=0.0, L=7.0, P=3.6, rz=0.0, couverts=3, h=3.0):
    with m.at(x, y, z, rz):
        for i in range(3 if not m.lod else 1):
            q = 3 if not m.lod else 1
            m.bloc("Wood", (m.j(0.12), P * ((i + 0.5) / q - 0.5), h - 0.2), (L, P / q - 0.04, 0.42), ch=0.08)
        for s in (-1, 1):
            m.poutre("Wood", (s * L * .36, -P * .36, 0), (s * L * .36, P * .28, h - 0.4), 0.45)
            m.poutre("Wood", (s * L * .36, P * .36, 0), (s * L * .36, -P * .28, h - 0.4), 0.45)
        if m.lod:
            return
        m.poutre("Trim", (-L * .36, 0, h * .5), (L * .36, 0, h * .5), 0.3)
        for i in range(couverts):
            px, py = m.r.uniform(-L * .42, L * .42), m.r.uniform(-P * .34, P * .34)
            chope(m, px, py, h)
            m.tour("Trim", [(0.25, 0.02), (0.6, 0.16), (0.58, 0.2), (0.2, 0.08)], 10, (px + 0.9, py + m.j(0.4), h))


def chope(m, x, y, z, k="Trim"):
    m.tour(k, [(0.3, 0), (0.27, 0.3), (0.31, 0.72), (0.24, 0.72), (0.22, 0.2)], 8, (x, y, z))
    if not m.lod:
        m.tube(k, [(x + 0.28, y, z + 0.6), (x + 0.5, y, z + 0.52), (x + 0.5, y, z + 0.26), (x + 0.28, y, z + 0.16)], 0.05, 4)


def tabouret(m, x, y, z=0.0):
    m.tour("Wood", [(0.75, 1.6), (0.85, 1.7), (0.85, 1.9), (0.7, 1.95)], 10, (x, y, z))
    for i in range(3):
        a = TAU * i / 3 + 0.4
        m.poutre("Wood", (x + 0.85 * math.cos(a), y + 0.85 * math.sin(a), z), (x + 0.4 * math.cos(a), y + 0.4 * math.sin(a), z + 1.65), 0.24)


def enclume(m, x, y, z=0.0, rz=0.0, s=1.0, k="Trim", billot="Wood"):
    with m.at(x, y, z, rz, e=s):
        m.tour(billot, [(1.45, 0), (1.35, 0.4), (1.3, 1.5), (1.2, 1.7)], 10)
        m.bloc(k, (0, 0, 1.95), (2.4, 1.7, 0.5), ch=0.12, haut=0.8)
        m.bloc(k, (0, 0, 2.45), (1.3, 0.9, 0.7), haut=1.15)
        m.bloc(k, (0.1, 0, 3.05), (2.9, 1.25, 0.72), ch=0.1)
        m.tube(k, [(1.5, 0, 3.05), (2.2, 0, 3.15), (2.9, 0, 3.32)], lambda t: 0.5 * (1 - t) ** 0.8 + 0.03, 8)
        if not m.lod:
            m.cyl("Wood", (-0.9, -0.5, 3.5), (0.9, 0.35, 3.62), 0.1, 6)
            m.bloc(k, (0.85, 0.33, 3.68), (0.55, 1.1, 0.5), (0, 0, 25), ch=0.08)


def outils(m, x, y, z, L=6.0, rz=0.0, nb=6):
    """Râtelier mural de marteaux et de pinces ; face vers -Y local."""
    with m.at(x, y, z, rz):
        m.bloc("Wood", (0, 0, 0), (L, 0.4, 0.5), ch=0.06)
        if m.lod:
            return
        for i in range(nb):
            u = -L / 2 + L * (i + 0.5) / nb
            m.tube("Trim", [(u, -0.2, 0.05), (u, -0.5, 0.05), (u, -0.55, 0.25)], 0.06, 4)
            if i % 2:
                for s in (-1, 1):
                    m.tube("Trim", [(u + s * .05, -0.42, 0.1), (u + s * .14, -0.42, -1.6), (u - s * .1, -0.42, -2.0), (u + s * .16, -0.42, -2.5), (u, -0.42, -2.85)], 0.07, 4)
            else:
                m.cyl("Wood", (u, -0.42, 0.3), (u, -0.42, -2.3), 0.09, 6)
                m.bloc("Trim", (u, -0.42, -2.4), (1.0, 0.5, 0.5), ch=0.07)


def etagere(m, x, y, z, L=5.0, H=6.0, rz=0.0, niveaux=3, contenu="pots"):
    """Meuble adossé, face vers -Y local, profondeur 1,3."""
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            m.bloc("Wood", (s * L / 2, 0, H / 2), (0.3, 1.3, H), ch=0.05)
        for i in range(niveaux + 1):
            zz = 0.4 + (H - 0.6) * i / niveaux
            m.bloc("Wood", (0, 0, zz), (L, 1.25, 0.24))
            if i == niveaux or m.lod:
                continue
            u = -L / 2 + 0.6
            while u < L / 2 - 0.5:
                r = m.r.uniform(0.26, 0.44)
                k = m.r.choice(("Trim", "Wall", "Wall"))
                h = m.r.uniform(0.6, 1.15)
                if m.r.random() < 0.72:
                    m.tour(k, [(r * .7, 0), (r, h * .4), (r * .9, h * .7), (r * .5, h * .86), (r * .62, h)], 8, (u, m.j(0.2), zz + 0.12))
                else:
                    m.bloc("Accent", (u, 0, zz + 0.12 + h * .3), (r * 1.7, 0.8, h * .6), (0, 0, m.j(10)), ch=0.08)
                u += 2 * r + m.r.uniform(0.1, 0.4)


def lit(m, x, y, z, rz=0.0, L=7.0, l=4.4):
    """Tête en +Y local."""
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            for yy, h in ((-L / 2, 2.4), (L / 2, 4.2)):
                m.bloc("Wood", (s * l / 2, yy, h / 2), (0.5, 0.5, h), ch=0.08)
                m.tour("Trim", [(0.3, 0), (0.42, 0.25), (0.1, 0.6)], 8, (s * l / 2, yy, h))
            m.bloc("Wood", (s * l / 2, 0, 1.3), (0.35, L, 0.7), ch=0.05)
        m.bloc("Wood", (0, L / 2, 2.6), (l, 0.35, 2.2), ch=0.08)
        m.bloc("Wood", (0, -L / 2, 1.6), (l, 0.35, 1.2), ch=0.08)

        def couette(u, v):
            a, b = 2 * u - 1, v
            return (a * l * 0.5, -L / 2 + 0.3 + b * (L - 2.4), 2.15 + 0.32 * (1 - a ** 4) + 0.09 * math.sin(9 * u + 5 * v) + (0.12 if b > .9 else 0) - 0.9 * max(0, abs(a) - 0.88) / 0.12)
        m.grille("Accent", couette, 12, 10)
        m.bloc("Wood", (0, 0, 1.6), (l - 0.4, L - 0.6, 0.5))
        for s in (-1, 1):
            m.bloc("Accent", (s * l * 0.22, L / 2 - 1.25, 2.4), (l * 0.4, 1.4, 0.7), (18, 0, m.j(5)), ch=0.26)


def coffre(m, x, y, z, rz=0.0, L=3.6):
    with m.at(x, y, z, rz):
        m.bloc("Wood", (0, 0, 0.85), (L, 2.0, 1.7), ch=0.08)
        m.grille("Wood", lambda u, v: ((u - .5) * L, -math.cos(math.pi * v) * 1.05, 1.7 + 0.75 * math.sin(math.pi * v)), 1, 8)
        for s in (-1, 1):
            m.grille("Wood", lambda u, v: (s * L / 2, -math.cos(math.pi * v) * 1.05 * u, 1.7 + 0.75 * math.sin(math.pi * v) * u), 1, 8)
        if not m.lod:
            for u in (-0.42, 0, 0.42):
                m.grille("Trim", lambda a, v: (u * L + (a - .5) * 0.4, -math.cos(math.pi * v) * 1.12, 1.7 + 0.82 * math.sin(math.pi * v)), 1, 8)
                m.bloc("Trim", (u * L, -1.02, 0.85), (0.4, 0.1, 1.7))
            m.bloc("Trim", (0, -1.12, 1.6), (0.7, 0.25, 0.8), ch=0.06)


def tapis(m, x, y, z, L=8.0, l=5.0, rz=0.0):
    with m.at(x, y, z, rz):
        m.grille("Accent", lambda u, v: ((u - .5) * L, (v - .5) * l, 0.1 + 0.05 * math.sin(u * 9) * math.sin(v * 7)), 8, 5)
        m.moulure("Trim", [(0, 0.02), (0.22, 0.1), (0, 0.16)], [(-L / 2, -l / 2, 0), (L / 2, -l / 2, 0), (L / 2, l / 2, 0), (-L / 2, l / 2, 0)], True)


def atre(m, x, y, z, larg=7.0, haut=6.0, rz=0.0, k="Stone", conduit=6.0):
    """Cheminée d'intérieur adossée, face vers -Y local."""
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            for i in range(3):
                m.bloc(k, (s * (larg / 2 - 0.7), 0, haut * (i + 0.5) / 3 * 0.8), (1.5 + m.j(.12), 2.8 + m.j(.15), haut * 0.8 / 3 - 0.05), ch=0.16)
        m.bloc("Trim", (0, -0.25, haut * 0.86), (larg + 0.7, 3.4, 0.9), ch=0.2)
        m.bloc(k, (0, 0.2, haut * 0.9 + conduit / 2), (larg - 0.5, 2.3, conduit), ch=0.2, haut=0.62)
        m.bloc(k, (0, 0.9, haut * 0.4), (larg - 2, 0.8, haut * 0.8))
        m.bloc(k, (0, -0.6, 0.25), (larg + 0.6, 4.4, 0.5), ch=0.12)
        for i in range(5):
            m.cyl("Wood", (m.r.uniform(-1.6, 0), m.j(0.5), 0.7 + 0.16 * i), (m.r.uniform(0.2, 1.7), m.j(0.5), 0.75 + 0.2 * i), 0.25, 6)
        m.flamme("Glow", (0, 0.1, 0.8), 2.7, 1.2, 5)
        m.point("feu", 0, -0.2, 1.6)
        m.chaine("Trim", (0, -0.2, haut * 0.8), (0, -0.2, 3.7), pas=0.5, r=0.06)
        m.tour("Trim", [(0.3, 2.3), (0.75, 2.5), (0.85, 3.0), (0.7, 3.4), (0.78, 3.5), (0.6, 3.5)], 10, (0, -0.2, 0))


def canal(m, L, larg=5.0, k="Stone", ep=1.7, h=2.4, plein=True, sens="y"):
    """Canal de lave contenu dans la pierre, le long de Y, centré ; niveau de lave h - 0,7."""
    n = max(2, round(L / 3.4))
    if m.lod:
        n = max(1, n // 3)
    for s in (-1, 1):
        for i in range(n):
            y = -L / 2 + L * (i + 0.5) / n
            m.bloc(k if i % 3 else "Wall", (s * (larg / 2 + ep / 2), y, h / 2 + 0.05), (ep + m.j(0.14), L / n - 0.08, h + m.j(0.16)), ch=0.2)
        if not m.lod:
            for i in range(0, n, 2):
                y = -L / 2 + L * (i + 1) / n
                if y < L / 2 - 0.5:
                    m.bloc("Trim", (s * (larg / 2 + ep / 2), y, h / 2 + 0.2), (ep + 0.5, 0.55, h + 0.35), ch=0.08)
    m.bloc(k, (0, 0, 0.35), (larg + 0.4, L, 0.7))
    z = h - 0.75
    nn = max(4, int(L / 2))
    m.grille("Glow", lambda u, v: ((u - .5) * larg, (v - .5) * L, z + 0.13 * math.sin(v * nn * 1.3) * math.sin(u * 5) * math.sin(math.pi * v)), 4, nn)
    if m.lod < 2:
        for i in range(int(L * 0.7) if not m.lod else 2):   # croûtes sombres qui dérivent
            a = m.r.uniform(0.35, 1.0)
            m.roc("Roof", ((m.r.random() - .5) * (larg - 1.4), (m.r.random() - .5) * (L - 2), z), (a, a * m.r.uniform(1, 2), 0.2), 8)


def mur_bois(m, a, b, z0, h, trous=(), ep=0.9, k="Wood", os_="Wood", pas=1.5, croix=True, plaques=False):
    """Pan de charpente : poteaux, sablières, écharpes et bardage de planches ; extérieur à droite de a vers b."""
    a, b = V((*a, 0)), V((*b, 0))
    d = b - a
    L = d.length
    if m.lod:
        pas *= 2.5 if m.lod == 1 else 6
    with m.at(a.x, a.y, z0, math.degrees(math.atan2(d.y, d.x))):
        bornes = sorted({0.0, round(L, 3)} | {round(u + s * w / 2, 3) for u, w, _, _ in trous for s in (-1, 1)})
        for u0, u1 in zip(bornes, bornes[1:]):
            n = max(1, round((u1 - u0) / pas))
            for i in range(n):
                x0, x1 = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n
                z = 0.0
                mor = []
                for zb, zh in sorted((zb, zb + hh) for u, w, zb, hh in trous if u - w / 2 < (x0 + x1) / 2 < u + w / 2):
                    if zb > z + 0.05:
                        mor.append((z, zb))
                    z = zh
                if h > z + 0.05:
                    mor.append((z, h))
                for za, zc in mor:
                    e = ep * m.r.uniform(0.55, 0.8)
                    m.bloc(k, ((x0 + x1) / 2, m.j(0.05), (za + zc) / 2), (x1 - x0 + 0.02, e, zc - za), (0, 0, m.j(0.9)))
        for z in (0.35, h - 0.35):
            if z < 1 and any(zb < 0.5 for _, _, zb, _ in trous):
                for u0, u1 in zip(bornes, bornes[1:]):
                    if not any(u - w / 2 < (u0 + u1) / 2 < u + w / 2 and zb < 0.5 for u, w, zb, _ in trous):
                        m.bloc(os_, ((u0 + u1) / 2, -0.1, z), (u1 - u0, ep + 0.5, 0.8), ch=0.1)
            else:
                m.bloc(os_, (L / 2, -0.1, z), (L + 0.6, ep + 0.5, 0.8), ch=0.1)
        N = max(1, round(L / 9))
        for i in range(N + 1):
            u = L * i / N
            if any(abs(u - q[0]) < q[1] / 2 for q in trous):
                continue
            m.bloc(os_, (u, -0.12, h / 2), (1.0, ep + 0.6, h), ch=0.12)
            if not m.lod:
                for z in (0.9, h - 0.9):
                    m.rivet("Trim", (u, -0.12 - (ep + 0.6) / 2, z), (0, -1, 0), 0.26, 4)
            if croix and i < N and m.lod < 2:
                u1 = L * (i + 1) / N
                libre = [q for q in trous if q[0] + q[1] / 2 > u and q[0] - q[1] / 2 < u1]
                if not libre:
                    s = 1 if i % 2 else -1
                    m.poutre(os_, (melange(u, u1, 0.5 - 0.45 * s), -ep * 0.55, 0.8), (melange(u, u1, 0.5 + 0.45 * s), -ep * 0.55, h - 0.8), 0.7, 0.4)


def toit_pointe(m, cx, cy, z, r, h, n=8, nu=4, nv=7, exp=1.2, k="Roof", sous="Wood", ep=0.45, fleche=True, rot=None, deb=0.0):
    """Toit en casque pointu à n pans ; r = rayon à l'égout (au milieu d'un pan)."""
    ta = math.tan(math.pi / n)
    with m.at(cx, cy, z, math.degrees(math.pi / n) if rot is None else rot):
        for i in range(n):
            with m.at(mat=Matrix.Rotation(TAU * i / n, 4, "Z")):
                R = lambda v: r * (1 - v) ** 0.78 + 0.12  # noqa: E731
                f = lambda u, v: (R(v), (u - 0.5) * 2 * R(v) * ta, h * v ** exp)  # noqa: E731
                if m.lod < 2:
                    m.ecailles(k, f, nu, nv, ep, sous=sous, ep_sous=0.45)
                else:
                    m.nappe(k, f, 2, 4, lambda u, v: (1, 0, .4))
                if not m.lod:
                    P = [V((R(t), R(t) * ta, h * t ** exp + 0.25)) for t in (0, .2, .4, .6, .8, 1)]
                    m.tube("Trim", P, lambda t: 0.42 - 0.2 * t, 5)
        if fleche:
            m.tour("Trim", [(0.9, h - 0.9), (1.1, h - 0.3), (0.5, h + 0.4), (0.75, h + 0.9), (0.3, h + 1.5)], 8)
            m.tube("Trim", [(0, 0, h + 1.2), (0.1, 0, h + 2.8), (0.7, 0, h + 4.3), (1.7, 0, h + 5.2)], lambda t: 0.34 * (1 - t) + 0.05, 6)


def ratelier(m, x, y, z=0.0, rz=0.0, nb=5, L=6.5, mural=False):
    """Présentoir d'armes lourdes : masses, haches, espadons."""
    with m.at(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Wood", (s * L / 2, 0.9, 0), (s * L / 2, 0.1, 5.4), 0.45)
            m.poutre("Wood", (s * L / 2, -1.1, 0), (s * L / 2, 0.2, 3.4), 0.4)
        for zz, yy in ((1.0, -0.6), (4.4, 0.0)):
            m.bloc("Wood", (0, yy, zz), (L + 0.7, 0.45, 0.5), ch=0.08)
        if m.lod:
            return
        for i in range(nb):
            u = -L / 2 + L * (i + 0.5) / nb
            a, b = V((u, -0.95, 0.35)), V((u, -0.35, 5.2))
            g = i % 3
            if g == 0:     # masse-enclume
                m.cyl("Wood", a, b + V((0, 0, 0.4)), 0.13, 6)
                m.bloc("Trim", b + V((0, 0, 0.6)), (1.5, 0.95, 0.95), (7, 0, 0), ch=0.14)
                m.tube("Trim", [b + V((0.7, 0, 0.6)), b + V((1.15, 0, 0.7))], lambda t: 0.3 * (1 - t) + 0.02, 6)
            elif g == 1:   # hache
                m.cyl("Wood", a, b + V((0, 0, 0.8)), 0.12, 6)
                q = b + V((0, 0.02, 0.1))
                P = [(0.1, -.5), (0.75, -.95), (1.05, 0), (0.75, .95), (0.1, .5)]
                m.faces("Trim", [q + V((px, -.12 if j < 2 or j > 2 else 0, pz)) for j, (px, pz) in enumerate(P)] + [q + V((px, .12 if j != 2 else 0, pz)) for j, (px, pz) in enumerate(P)],
                        [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9)])
            else:          # espadon, pointe en bas
                d = b - a
                m.hexa("Trim", [a + V((-.05, 0, 0)), a + V((0, -.05, 0)), a + V((.05, 0, 0)), a + V((0, .05, 0))],
                       [a + d * .74 + V((-.34, 0, 0)), a + d * .74 + V((0, -.12, 0)), a + d * .74 + V((.34, 0, 0)), a + d * .74 + V((0, .12, 0))])
                m.bloc("Trim", a + d * .75, (1.5, 0.3, 0.26), (7, 0, 0), ch=0.06)
                m.cyl("Accent", a + d * .75, a + d * 1.02, 0.12, 6)
                m.rivet("Trim", a + d * 1.02, (0, 0, 1), 0.22, 6)


def ventilo(m, x, y, z, r=3.0, rz=0.0, n=8):
    """Roue à aubes de cuivre."""
    with m.at(x, y, z, rz, mat=Matrix.Rotation(rad(90), 4, "X")):
        m.tour("Trim", [(r, -0.35), (r + 0.25, 0), (r, 0.35), (r - 0.35, 0.3), (r - 0.35, -0.3), (r, -0.35)], 20, bouchons=False)
        m.tour("Trim", [(0.6, -0.8), (0.7, 0.6), (0.3, 0.9)], 8)
        for i in range(n):
            a = TAU * i / n
            m.poutre("Trim" if i % 2 else "Wood", (0.4 * math.cos(a), 0.4 * math.sin(a), 0), (r * .96 * math.cos(a), r * .96 * math.sin(a), 0), 0.38, 0.38)
