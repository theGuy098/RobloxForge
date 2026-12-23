"""Membres réutilisables de bestiaire_c : pattes de bête à grosses griffes, jambes et bras d'humanoïde. Tout est paramétré :
chaque espèce choisit ses proportions, ses rayons et ses griffes."""
import math

import numpy as np

from sculpt_c import A, Sculpt, fusion, griffe, paire

AV = ("EpauleAv", "CoudeAv", "PatteAv")
AR = ("HancheAr", "GenouAr", "PatteAr")


def tourner(v, deg):
    a = math.radians(deg)
    x, y, z = v
    return A((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z))


def pied_bete(role, ongle, sol, cheville, r_chev, larg, long_, haut, n=3, griffes=0.4, r_g=0.12, ouv=10, tris=96, doigts=0.42, plonge=0.3,
              bord=0.0):
    """Grosse patte posée au sol en `sol` (centre de la patte), doigts vers l'avant tournés de `ouv` degrés vers l'extérieur."""
    c = A(sol)
    d, lat = tourner((0, -1, 0), ouv), tourner((1, 0, 0), ouv)
    s = Sculpt(k=haut * 0.5, sym=False)
    s.ell(c + A((0, 0, haut * 0.5)), (larg * 0.95, long_ * 0.72, haut * 0.62), rot=(0, 0, ouv))
    s.cap(c + A((0, 0, haut * 0.6)), cheville, r_chev * 1.15, r_chev)
    gs = []
    for i in range(n):
        f = (i / (n - 1) - 0.5) * 2 if n > 1 else 0
        rd = larg * doigts * (1.5 / max(n, 2)) * 1.25
        b = c + d * long_ * (0.62 - 0.14 * abs(f)) + lat * f * larg * 0.72 + A((0, 0, haut * 0.42))
        s.ell(b, (rd, rd * 1.35, haut * 0.46), rot=(0, 0, ouv + f * 12), k=haut * 0.16)
        if griffes:
            dg = tourner(d, f * 14)
            gs.append(griffe(ongle, b + dg * rd * 0.95 + A((0, 0, haut * 0.02)), dg, (0, 0, 1), griffes, r_g, plonge))
    s.raser((0, 0, c[2] + haut * 0.02 - 0.001), (0, 0, -1))
    return fusion(s.mailler(role, tris, res=40), *gs)


def patte_bete(m, noms, h, g, c, pied, r, roles=("corps", "corps", "bas", "griffe"), ecrase=None, tris=(76, 56), muscle=None, **kw):
    """h = hanche ou épaule, g = coude ou genou, c = cheville, pied = centre de la patte au sol (tous côté gauche, x > 0).
    r = (hanche, haut du genou, bas du genou, cheville). muscle = (centre, demi-axes) fondu dans le haut."""
    for nom, p in zip(noms, (h, g, c)):
        m.pivot2(nom, p)
    s = Sculpt(k=r[1] * 0.8, sym=False).cap(h, g, r[0], r[1], ecrase=ecrase)
    if muscle:
        s.ell(*muscle)
    paire(m, noms[0], s.mailler(roles[0], tris[0], res=34))
    s = Sculpt(k=r[2] * 0.6, sym=False).cap(g, c, r[2], r[3])
    paire(m, noms[1], s.mailler(roles[1], tris[1], res=30))
    paire(m, noms[2], pied_bete(roles[2], roles[3], pied, A(c) + (A(g) - A(c)) * 0.12, r[3], **kw))


def pivots_quadrupede(m, bassin, poitrine, cou, tete, machoire, q1, q2):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", bassin)
    m.pivot("Colonne", (A(bassin) * 0.55 + A(poitrine) * 0.45))
    for n, p in (("Poitrine", poitrine), ("Cou", cou), ("Tete", tete), ("Machoire", machoire), ("Queue1", q1), ("Queue2", q2)):
        m.pivot(n, p)


def lerp(a, b, t):
    return A(a) + (A(b) - A(a)) * t


def main_griffue(role, ongle, c, d, haut, larg, L, n=3, r=0.09, ouvert=0.8, plonge=0.55, pouce=1, tris=44):
    """Main ouverte : paume en `c`, doigts vers `d` qui plongent, écartés ; pouce du côté `pouce` (signe sur l'axe latéral)."""
    from sculpt_c import lame
    c, d, h = A(c), A(d) / np.linalg.norm(d), A(haut) / np.linalg.norm(haut)
    lat = np.cross(h, d)
    s = Sculpt(k=larg * 0.4, sym=False).ell(c, (L * 0.42, larg * 0.62, larg * 0.36), axe=d, haut=h)
    s.cap(c - d * L * 0.6, c, larg * 0.36, larg * 0.4)
    ps = [s.mailler(role, tris, res=28)]
    for i in range(n):
        f = (i / (n - 1) - 0.5) * 2 if n > 1 else 0
        dd = d + lat * f * 0.35 * ouvert
        b = c + d * L * 0.25 + lat * f * larg * 0.45
        k1, k2 = b + dd * L * 0.45 + h * L * 0.14, b + dd * L * 0.85 - h * L * 0.05
        ps.append(lame(role, [b, k1, k2, k2 + dd * L * 0.05 - h * L * 0.12], [r, r * 1.1, r * 0.95], [r, r * 1.1, r * 0.95], lat, cotes=5))
        if ongle:
            ps.append(lame(ongle, [k2 - dd * L * 0.08, k2 + dd * L * 0.12 - h * L * 0.08, k2 + dd * L * 0.35 - h * L * plonge], [r * 0.8, r], [r * 0.8, r], lat, cotes=4))
    b = c - d * L * 0.05 + lat * pouce * larg * 0.45
    k = b + d * L * 0.25 + lat * pouce * larg * 0.55
    ps.append(lame(role, [b, k, k + d * L * 0.3 - h * L * 0.15], [r, r * 1.05], [r, r * 1.05], h, cotes=5))
    return fusion(*ps)


def poing(role, c, axe, r, dev=(0, -1, 0), tris=60):
    """Poing fermé autour d'une hampe d'axe `axe` : paume et quatre doigts en gros boudins."""
    c, a, f = A(c), A(axe) / np.linalg.norm(axe), A(dev) / np.linalg.norm(dev)
    s = Sculpt(k=r * 0.25, sym=False).ell(c - f * r * 0.15, (r * 0.95, r * 0.85, r * 0.95), axe=a, haut=f)
    lat = np.cross(a, f)
    for i in range(3):
        o = c + a * r * (i - 1) * 0.62 + f * r * 0.62
        s.cap(o - lat * r * 0.6, o + lat * r * 0.6, r * 0.33, k=r * 0.08)
    return s.mailler(role, tris, res=30)


def pivots_bipede(m, bassin, poitrine, cou, tete, epaule, coude, main, hanche, genou, pied):
    m.pivot("Racine", (0, 0, 0))
    for n, p in (("Bassin", bassin), ("Poitrine", poitrine), ("Cou", cou), ("Tete", tete)):
        m.pivot(n, p)
    for n, p in (("Epaule", epaule), ("Coude", coude), ("Main", main), ("Hanche", hanche), ("Genou", genou), ("Pied", pied)):
        m.pivot2(n, p)


def rang(role, surf, n, z, L, W, dec=0.0, ray=1.0, leve=0.2, dirz=-1.0, evase=0.35, ep=0.09, cy=0.0, garde=None, alterne=0.18):
    """Rang de plaques tout autour d'un volume (jupe, pèlerine, collerette). garde(angle) : filtre, 0 = devant, pi = dos."""
    from sculpt_c import meches
    li = []
    for i in range(n):
        a = (i + dec) / n * 2 * math.pi
        if garde and not garde((a + math.pi) % (2 * math.pi) - math.pi):
            continue
        x, y = math.sin(a), -math.cos(a)
        li.append(((x * ray, y * ray + cy, z), (x * evase, y * evase, dirz), L * (1 + alterne * (-1) ** i), W))
    return meches(role, surf, li, leve=leve, ep=ep)


def pencher(m, arts, centre, angle):
    """Tourne des articulations entières de `angle` degrés autour de X (positif = museau vers le bas), pivots compris."""
    a, c = math.radians(angle), A(centre)

    def tour(p):
        y, z = p[1] - c[1], p[2] - c[2]
        return (p[0], c[1] + y * math.cos(a) - z * math.sin(a), c[2] + y * math.sin(a) + z * math.cos(a))
    for (x, _), bm in m.groupes.items():
        if x in arts:
            for v in bm.verts:
                v.co = tour(v.co)
    for x in arts:
        if x in m.pivots:
            m.pivot(x, tour(m.pivots[x]))




def grossir(m, arts, centre, k):
    """Agrandit des articulations entières (tête et mâchoire) autour d'un point du cou, pivots compris."""
    c = A(centre)
    for (art, _), bm in m.groupes.items():
        if art in arts:
            for v in bm.verts:
                v.co = c + (A(v.co) - c) * k
    for a in arts:
        if a in m.pivots:
            m.pivot(a, c + (A(m.pivots[a]) - c) * k)


def ouvrir(m, angle, art="Machoire"):
    """Ouvre la mâchoire de `angle` degrés de plus autour de sa charnière."""
    a, p = math.radians(angle), m.pivots[art]
    for (x, _), bm in m.groupes.items():
        if x == art:
            for v in bm.verts:
                y, z = v.co.y - p.y, v.co.z - p.z
                v.co.y, v.co.z = p.y + y * math.cos(a) - z * math.sin(a), p.z + y * math.sin(a) + z * math.cos(a)


class Corde:
    """Corps de serpent le long d'une ligne P (rayons R) : tronçons par articulation, dos et ventre peints, points de surface."""

    def __init__(self, P, R, plat=None):
        self.P, self.R, self.plat = [A(p) for p in P], R, plat
        n = len(P)
        self.t = []
        for i in range(n):
            t = self.P[min(i + 1, n - 1)] - self.P[max(i - 1, 0)]
            self.t.append(t / np.linalg.norm(t))
        self.dos = [np.cross((1, 0, 0), t) for t in self.t]           # vers l'extérieur (dessus quand le corps file vers l'arrière)
        self.dos = [d / np.linalg.norm(d) for d in self.dos]

    def en(self, u, cote=0.0, r=1.0):
        """Point de la peau à l'abscisse u (indice réel) ; cote en radians depuis le dos (positif = gauche). Renvoie (point, normale, tangente)."""
        i = min(int(u), len(self.P) - 2)
        f = u - i
        p, d, t = lerp(self.P[i], self.P[i + 1], f), lerp(self.dos[i], self.dos[i + 1], f), lerp(self.t[i], self.t[i + 1], f)
        d, t = d / np.linalg.norm(d), t / np.linalg.norm(t)
        g = np.cross(t, d)
        g = g if g[0] > 0 else -g
        n = d * math.cos(cote) + g * math.sin(cote)
        return p + n * (self.R[i] * (1 - f) + self.R[i + 1] * f) * r, n, t

    def troncon(self, m, art, i, j, tris, corps="corps", ventre="ventre", dos=None, res=42, largeur=0.72, haut=0.62):
        from sculpt_c import d_cap, d_ou, poser
        s = Sculpt(k=0.1, sym=False).chaine(self.P[i:j + 1], self.R[i:j + 1], ecrase=self.plat)
        p = s.mailler(corps, tris, res=res)
        a, b = max(i - 1, 0), min(j + 1, len(self.P) - 1)

        def bande(sens, dec, ray):
            return d_ou(*[d_cap(self.P[n] + sens * self.dos[n] * self.R[n] * dec, self.P[n + 1] + sens * self.dos[n + 1] * self.R[n + 1] * dec,
                                self.R[n] * ray, self.R[n + 1] * ray) for n in range(a, b)])
        if dos:
            p.peindre(dos, bande(1, 0.8, haut))
        if ventre:
            p.peindre(ventre, bande(-1, 0.82, largeur))
        poser(m, art, p)
        return p


def patte_sabot(m, noms, h, g, c, pied, r, roles, muscle=None, sabot=(0.15, 0.26, 0.2), tris=(76, 54)):
    """Patte d'ongulé trapue : cuisse, canon, sabot fendu (deux onglons). r = (hanche, genou, cheville) ; roles = (haut, canon, sabot)."""
    for nom, q in zip(noms, (h, g, c)):
        m.pivot2(nom, q)
    s = Sculpt(k=r[1], sym=False).cap(h, g, r[0], r[1])
    if muscle:
        s.ell(*muscle)
    paire(m, noms[0], s.mailler(roles[0], tris[0], res=34))
    s = Sculpt(k=0.12, sym=False).cap(g, c, r[1] * 0.94, r[2])
    paire(m, noms[1], s.mailler(roles[1], tris[1], res=30))
    x, y, _ = pied
    w, L, H = sabot
    ps = []
    for e in (-1, 1):
        s = Sculpt(k=0.06, sym=False).box((x + e * w * 1.02, y - L * 0.15, H * 0.7), (w, L * 0.85, H * 0.8), 0.05)
        s.cap((x + e * w * 0.95, y - L * 0.95, H * 0.45), (x + e * w * 0.8, y - L * 1.4, H * 0.4), w * 0.85, w * 0.45)
        s.cap(A(c) + (e * w * 0.3, 0, 0.06), (x + e * w * 0.8, y, H), r[2] * 0.75, w).raser((0, 0, 0.005), (0, 0, -1))
        ps.append(s.mailler(roles[2], 42, res=26))
    paire(m, noms[2], fusion(*ps))


__all__ = ["pencher", "Corde", "patte_sabot", "AV", "AR", "patte_bete", "pied_bete", "pivots_quadrupede", "pivots_bipede", "main_griffue", "poing", "rang", "grossir", "ouvrir", "lerp", "tourner", "np"]
