"""Outils de l'agent bestiaire_e : panneaux fins (membranes, voiles), facettes, collerettes.
Tout passe par les primitives de noyau.Modele (`_bm`) : aucun fichier d'un autre agent n'est touché."""
import math

from noyau import V


def panneau(m, role, pts, epaisseur=0.07, plat=True, tranche=False):
    """Polygone épais (membrane, plume, plaque) : deux faces en polygone plein (triangulé par Blender), tranche optionnelle.
    Sans tranche (défaut) : 2 x (n - 2) triangles au lieu de 4 n ; l'épaisseur ne sert qu'à séparer les couches qui se recouvrent."""
    bm = m._bm(role)
    pts = [V(p) for p in pts]
    c = sum(pts, V((0, 0, 0))) / len(pts)
    n = V((0, 0, 0))
    for i in range(len(pts)):
        n += (pts[i] - c).cross(pts[(i + 1) % len(pts)] - c)
    n.normalize()
    off = n * epaisseur / 2
    haut = [bm.verts.new(p + off) for p in pts]
    bas = [bm.verts.new(p - off) for p in pts]
    faces = [bm.faces.new(haut), bm.faces.new(list(reversed(bas)))]
    if tranche:
        k = len(pts)
        for i in range(k):
            j = (i + 1) % k
            faces.append(bm.faces.new((haut[i], bas[i], bas[j], haut[j])))
    for f in faces:
        f.smooth = not plat


def collerette(m, role, centre, rayon_x, rayon_y, n, longueur, largeur, pente=-0.55, z_haut=0.0, depart=0.0):
    """Couronne de n pointes (cônes plats) autour de `centre`, inclinées vers l'extérieur et le bas (fraise, crinière)."""
    for k in range(n):
        a = depart + k / n * math.tau
        dx, dy = math.cos(a), math.sin(a)
        base = V(centre) + V((dx * rayon_x, dy * rayon_y, z_haut))
        d = V((dx, dy, pente)).normalized()
        m.cone(role, base, base + d * longueur, largeur, cotes=4, plat=True)


def lame(m, role, base, axe, longueur, largeur, epaisseur=0.09, haut=(1, 0, 0), u=6, v=4, plat=True):
    """Lame / plume plate (ellipsoïde aplati) partant de `base` vers `axe`."""
    d = V(axe).normalized()
    m.ell(role, V(base) + d * longueur * 0.5, (longueur * 0.5, largeur * 0.5, epaisseur), axe=d, haut=haut, u=u, v=v, plat=plat)


def plaque(m, role, c, X, D, w, L, evase=0.0, sortie=(0, 0, 0), ep=0.06):
    """Plaque en écu (plume, écaille, pièce d'armure) : bord haut centré en c, largeur 2w le long de X, pointe à L le long de D.
    `evase` + `sortie` (direction) écartent la pointe du volume : les plaques se recouvrent comme des tuiles."""
    c, X, D, o = V(c), V(X).normalized(), V(D).normalized(), V(sortie)
    if o.length > 0:
        o = o.normalized()
    pts = [c - X * w, c + X * w, c + X * w * 0.92 + D * L * 0.45 + o * evase * 0.45, c + D * L + o * evase,
           c - X * w * 0.92 + D * L * 0.45 + o * evase * 0.45]
    panneau(m, role, pts, epaisseur=ep)


def lanceolee(m, role, base, d, long, larg, haut=(0, 0, 1), t0=0.0, t1=1.0, ep=0.07):
    """Segment [t0, t1] d'une plume lancéolée (largeur maximale à mi-longueur) : permet une plume bicolore sans pièce détachée."""
    d, h = V(d).normalized(), V(haut)
    lat = h.cross(d).normalized()

    def larg_a(t):
        return larg * 0.5 * (math.sin(math.pi * min(1.0, max(0.0, t))) ** 0.6)
    tm = (t0 + t1) / 2
    pts_g = [V(base) + d * long * t + lat * larg_a(t) for t in (t0, tm, t1)]
    pts_d = [V(base) + d * long * t - lat * larg_a(t) for t in (t1, tm, t0)]
    if t1 >= 0.999:
        pts_g = pts_g[:2] + [V(base) + d * long]
        pts_d = pts_d[1:]
    panneau(m, role, pts_g + pts_d, epaisseur=ep)
