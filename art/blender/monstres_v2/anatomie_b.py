"""Morceaux d'anatomie réutilisables (bestiaire_b) : pattes de quadrupède, gueule ouverte avec dents, collerettes de mèches."""
import math

from mathutils import Matrix, Vector as V

from sculpture_b import courbe


def pivots_quadrupede(m, bassin, colonne, poitrine, cou, tete, machoire, queue1, queue2):
    for n, p in (("Bassin", bassin), ("Colonne", colonne), ("Poitrine", poitrine), ("Cou", cou), ("Tete", tete), ("Machoire", machoire),
                 ("Queue1", queue1), ("Queue2", queue2)):
        m.pivot(n, p)


def jambe_avant(m, epaule, coude, poignet, r, roles, pied, griffes=None, muscle=1.45):
    """Patte avant gauche + miroir. r = (épaule, coude, poignet). roles = (haut, milieu, pied). pied = (l, L, h, griffe[, doigts])."""
    e, c, p = V(epaule), V(coude), V(poignet)
    for n, q in (("EpauleAv", e), ("CoudeAv", c), ("PatteAv", p)):
        m.pivot2(n, q)
    with m.miroir():
        with m.art("EpauleAvG"):
            h = e + (e - c).normalized() * r[0] * 0.5
            m.loft([(h, r[0] * 0.75, r[0] * 0.95), (e + V((r[0] * 0.12, 0, 0)), r[0] * muscle * 0.8, r[0] * muscle), (e.lerp(c, 0.6), r[0] * 0.85, r[0] * 0.95), (c, r[1], r[1])],
                   roles[0], n=7, debut="rond", fin="rond", bruit=0.04)
        with m.art("CoudeAvG"):
            m.loft([(c + (c - p) * 0.12, r[1] * 0.9, r[1] * 0.9), (c.lerp(p, 0.35), r[1] * 1.12, r[1] * 1.12), (p, r[2], r[2])], roles[1], n=7, debut="rond", fin="rond", bruit=0.04)
        with m.art("PatteAvG"):
            l, L, hh, g = pied[:4]
            m.patte(roles[2], (p.x, p.y - L * 0.18, 0), l, L, hh, griffes=griffes or "ivoire", doigts=pied[4] if len(pied) > 4 else 3, gl=g)


def jambe_arriere(m, hanche, genou, jarret, cheville, r, roles, pied, griffes=None):
    """Patte arrière gauche + miroir. r = (cuisse, genou, jarret, cheville)."""
    h, g, j, p = V(hanche), V(genou), V(jarret), V(cheville)
    for n, q in (("HancheAr", h), ("GenouAr", g), ("PatteAr", p)):
        m.pivot2(n, q)
    with m.miroir():
        with m.art("HancheArG"):
            m.loft([(h + (h - g) * 0.35, r[0] * 0.55, r[0] * 0.8), (h, r[0] * 0.85, r[0] * 1.2), (h.lerp(g, 0.55), r[0] * 0.85, r[0] * 1.1), (g, r[1], r[1] * 1.1)],
                   roles[0], n=7, debut="rond", fin="rond", bruit=0.04)
        with m.art("GenouArG"):
            m.loft([(g, r[1] * 0.95, r[1]), (j, r[2], r[2] * 1.1), (p, r[3], r[3])], roles[1], n=7, debut="rond", fin="rond", bruit=0.04)
        with m.art("PatteArG"):
            l, L, hh, gl = pied[:4]
            m.patte(roles[2], (p.x, p.y - L * 0.18, 0), l, L, hh, griffes=griffes or "ivoire", doigts=pied[4] if len(pied) > 4 else 3, gl=gl)


def _sur(sec, t):
    """Section interpolée à t (0..1) d'une liste de sections."""
    q = t * (len(sec) - 1)
    i = min(int(q), len(sec) - 2)
    f = q - i
    a, b = [[*V(s[0]), s[1], s[2], s[3] if len(s) > 3 else s[2]] for s in (sec[i], sec[i + 1])]
    w = [x + (y - x) * f for x, y in zip(a, b)]
    return V(w[:3]), w[3], w[4], w[5]


def gueule(m, haut, bas, charniere, angle, peintre_haut, peintre_bas, dents_haut=(), dents_bas=(), r_dent=0.08, n=8, langue="bouche", role_dent="ivoire",
           art_haut="Tete", art_bas="Machoire", bruit=0.03, exposant=0.85, fin="rond"):
    """Tête et mâchoire ouvertes. haut, bas : sections d'arrière en avant (bas décrit bouche fermée, puis tourné de `angle` à la charnière).
    dents_* : [(t le long, part de largeur, longueur)] ; posées des deux côtés dans la gencive."""
    c = V(charniere)
    R = Matrix.Rotation(angle, 3, "X")

    def tourne(p):
        return c + R @ (V(p) - c)
    m.pivot(art_bas, c)
    with m.art(art_haut):
        m.loft(haut, peintre_haut, n=n, phase=0.5, exposant=exposant, bruit=bruit, fin=fin)
        with m.miroir():
            for t, x, L in dents_haut:
                p, l, _, b = _sur(haut, t)
                m.crocs(role_dent, [p + V((l * x, 0, -b * 0.72))], (0.12, -0.12, -1), L, r_dent)
    sb = [(tourne(s[0]), *s[1:]) for s in bas]
    with m.art(art_bas):
        m.loft(sb, peintre_bas, n=n, phase=0.5, exposant=exposant, bruit=bruit)
        with m.miroir():
            for t, x, L in dents_bas:
                p, l, h, _ = _sur(bas, t)
                m.crocs(role_dent, [tourne(p + V((l * x, 0, h * 0.72)))], R @ V((0.12, -0.1, 1)), L, r_dent)
        if langue:
            a, la, ha, _ = _sur(bas, 0.35)
            b, lb, hb, _ = _sur(bas, 0.62)
            d, ld, hd, _ = _sur(bas, 0.86)
            m.loft([(tourne(a + V((0, 0, ha))), la * 0.5, 0.07), (tourne(b + V((0, 0, hb * 1.25))), lb * 0.55, 0.09), (tourne(d + V((0, 0, hd * 1.5))), ld * 0.4, 0.06)],
                   langue, n=6, debut="rien", fin="rond")
    return tourne


def meche(m, role, base, direction, L, l, ep, leve=0.0, cote=None, n=5):
    """Mèche de fourrure ou écaille : lame épaisse facettée qui s'affine, relevée au bout de `leve`."""
    b, d = V(base), V(direction).normalized()
    c = V(cote) if cote is not None else d.cross(V((0, 0, 1)))
    z = c.cross(d).normalized() if c.length > 0.01 else V((0, 0, 1))
    if z.z < 0:
        z = -z
    m.loft([(b - d * L * 0.12, l * 0.7, ep * 0.8), (b + d * L * 0.4 + z * ep * 0.5, l, ep), (b + d * L + z * L * leve, 0, 0)], role, n=n, debut="rien", fin="pointe",
           cote=c if c.length > 0.01 else (1, 0, 0))


def collerette(m, role, centre, axe, rx, rz, nb, L, l, ep, debut=0.0, fin=math.tau, ouverture=0.7, leve=0.0, L2=None, n=5):
    """Couronne de mèches autour d'un cou : centre, axe vers lequel elles se couchent, demi-axes, nombre, angles (0 = gauche, pi/2 = haut).
    L2 : longueur des mèches du bas. ouverture 0 = couchées, 1 = à 45 degrés."""
    c, a = V(centre), V(axe).normalized()
    x = V((1, 0, 0))
    z = x.cross(a)
    if z.z < 0:
        z = -z
    z.normalize()
    ferme = abs(fin - debut - math.tau) < 1e-3
    for k in range(nb):
        th = debut + (fin - debut) * (k / nb if ferme else k / max(1, nb - 1))
        o = x * math.cos(th) * rx + z * math.sin(th) * rz
        q = 0.5 - 0.5 * math.sin(th)
        LL = L + ((L2 or L) - L) * q
        t = V((-math.sin(th), 0, 0)) + z * math.cos(th)
        meche(m, role, c + o, a + o.normalized() * ouverture, LL, l, ep, leve, cote=t, n=n)


def plume(m, role, base, direction, L, l, ep, cote, tombe=0.0, n=4):
    """Plume large à bout effilé ; `role` peut être une fonction (f.i 0 base, 1 milieu, 2 bout). `tombe` : courbure vers le bas."""
    b, d, z = V(base), V(direction).normalized(), V((0, 0, 1))
    m.loft([(b - d * L * 0.08, l * 0.62, ep * 0.8), (b + d * L * 0.42, l, ep), (b + d * L * 0.78 - z * tombe * L * 0.3, l * 0.8, ep * 0.8), (b + d * L - z * tombe * L * 0.6, 0, 0)],
           role, n=n, debut="rien", fin="pointe", cote=cote)


def bras(m, c, epaule, coude, poignet, r, roles, evase=0.0, bord=None):
    """Bras d'humanoïde, côté c ("G" ou "D"), sans miroir. r = (épaule, coude, poignet). evase > 0 : manche qui s'ouvre au poignet, `bord` : rôle du revers."""
    e, k, p = V(epaule), V(coude), V(poignet)
    m.pivot("Epaule" + c, e)
    m.pivot("Coude" + c, k)
    m.pivot("Main" + c, p)
    with m.art("Epaule" + c):
        m.loft([(e + (e - k).normalized() * r[0] * 0.35, r[0] * 0.7, r[0] * 0.7), (e.lerp(k, 0.15), r[0] * 1.1, r[0] * 1.1), (e.lerp(k, 0.65), r[0] * 0.85, r[0] * 0.85), (k, r[1], r[1])],
               roles[0], n=7, bruit=0.04)
    with m.art("Coude" + c):
        q = r[2] + evase
        sec = [(k + (k - p) * 0.08, r[1] * 0.95, r[1] * 0.95), (k.lerp(p, 0.4), (r[1] + q) * 0.52, (r[1] + q) * 0.52), (k.lerp(p, 0.8), q, q)]
        if bord:
            sec.append((k.lerp(p, 0.95), q * 1.12, q * 1.12))
        m.loft(sec, lambda f: bord if bord and f.i == 2 else roles[1], n=8, fin="plat" if evase else "rond", bruit=0.03)


def main_ouverte(m, role, p, direction, dos, k, ongles=None, ecart=0.9, plie=0.35, doigts=4, longueur=1.0):
    """Main griffue ouverte au poignet p : `direction` des doigts, `dos` normale du dos de la main, k taille de la paume."""
    p, d, z = V(p), V(direction).normalized(), V(dos).normalized()
    z = (z - d * z.dot(d)).normalized()
    x = d.cross(z)
    m.loft([(p - d * k * 0.35, k * 0.5, k * 0.4), (p + d * k * 0.45, k * 0.85, k * 0.42), (p + d * k * 0.95, k * 0.8, k * 0.34)], role, n=6, cote=x, haut=z)
    for i in range(doigts + 1):
        if i < doigts:
            t = i / (doigts - 1) * 2 - 1
            b, e, L = p + d * k * 0.95 + x * t * k * 0.6, (d + x * t * ecart * 0.45 + z * 0.12).normalized(), k * (1.25 - 0.2 * abs(t)) * longueur
        else:
            b, e, L = p + d * k * 0.25 + x * k * 0.6, (d * 0.35 + x * 0.9 - z * 0.15).normalized(), k * 0.95 * longueur
        g = b + e * L * 0.55
        h = g + (e - z * plie * 1.6).normalized() * L * 0.5
        m.loft([(b - e * k * 0.2, k * 0.24, k * 0.24), (g, k * 0.23, k * 0.23), (h, k * 0.17, k * 0.17)], role, n=5, debut="rien", fin="rond", cote=x)
        if ongles:
            u = (e - z * plie * 2.4).normalized()
            m.loft([(h - u * k * 0.1, k * 0.17, k * 0.17), (h + u * k * 0.55, 0, 0)], ongles, n=4, debut="rien", fin="pointe", cote=x)


def poing(m, role, p, axe, avant, k):
    """Poing fermé sur un manche passant par p, de direction `axe` ; `avant` : direction de l'avant-bras vers la main."""
    p, a, d = V(p), V(axe).normalized(), V(avant)
    d = (d - a * d.dot(a)).normalized()
    x = a.cross(d)
    m.loft([(p - d * k * 1.1, k * 0.5, k * 0.6), (p - d * k * 0.55, k * 0.6, k * 0.85), (p - d * k * 0.12, k * 0.45, k * 0.8)], role, n=6, cote=x, haut=a)
    for i in range(4):
        o = p + a * k * (0.62 - i * 0.42)
        m.loft([(o - d * k * 0.45 + x * k * 0.5, k * 0.22, k * 0.24), (o + d * k * 0.35 + x * k * 0.5, k * 0.22, k * 0.24), (o + d * k * 0.55 - x * k * 0.1, k * 0.2, k * 0.23), (o + d * k * 0.1 - x * k * 0.5, k * 0.17, k * 0.2)],
               role, n=5, cote=a, debut="rien", fin="rond")


def jambe(m, c, hanche, genou, cheville, r, roles, pied, pointe=(0, -1, 0)):
    """Jambe d'humanoïde côté c. r = (cuisse, genou, cheville). pied = (demi-largeur, longueur, hauteur)."""
    h, g, p = V(hanche), V(genou), V(cheville)
    for n, q in (("Hanche", h), ("Genou", g), ("Pied", p)):
        m.pivot(n + c, q)
    with m.art("Hanche" + c):
        m.loft([(h + (h - g) * 0.12, r[0] * 0.8, r[0] * 0.8), (h.lerp(g, 0.3), r[0], r[0]), (g, r[1], r[1])], roles[0], n=7, bruit=0.04)
    with m.art("Genou" + c):
        m.loft([(g + (g - p) * 0.08, r[1] * 0.95, r[1] * 0.95), (g.lerp(p, 0.35), r[1] * 1.1, r[1] * 1.15), (p, r[2], r[2])], roles[1], n=7, bruit=0.04)
    with m.art("Pied" + c):
        d = V(pointe).normalized()
        l, L, hh = pied
        b = V((p.x, p.y, 0))
        lat = d.cross(V((0, 0, 1)))
        z = V((0, 0, 1))
        m.loft([(b - d * L * 0.28 + z * hh * 0.5, l * 0.75, hh * 0.55, hh * 0.5), (b + z * hh * 0.5, l * 0.85, hh * 0.75, hh * 0.5), (b + d * L * 0.4 + z * hh * 0.4, l, hh * 0.45, hh * 0.4),
                (b + d * L * 0.68 + z * hh * 0.34, l * 0.7, hh * 0.3, hh * 0.34)], roles[2], n=8, phase=0.5, exposant=0.8, cote=lat)
