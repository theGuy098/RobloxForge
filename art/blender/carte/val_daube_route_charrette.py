"""charrette_nell : charrette à farine sans sa mule, bâche rapiécée, sacs, roues cerclées séparées, une carotte au bout d'une canne.

Essieu le long de X, avant (brancards) vers -Y. Origine au sol, au centre de l'empattement. Le corps et la roue sont deux GLB :
`charrette_nell` (sans roues) et `charrette_nell_roue` (axe X, face extérieure vers +X, pivot au centre du moyeu = origine).
"""
from val_daube_route_socle import *  # noqa: F401,F403

R_ROUE, Z_ESSIEU, X_ROUE, Y_ESSIEU = 2.9, 2.9, 3.75, 0.8
Z_PLANCHER = 4.3

MATS = {
    "Wood": ((146, 110, 74), "Wood", "bois"),
    "Canvas": ((196, 184, 150), "Fabric", None),
    "Sack": ((226, 218, 196), "Fabric", None),
    "Trim": ((64, 58, 56), "Metal", "metal_martele"),
    "Accent": ((200, 98, 52), "Fabric", None),
    "Fanes_feuille": ((84, 126, 58), "Grass", None),
}
MATS_ROUE = {"Wood": MATS["Wood"], "Trim": MATS["Trim"]}


def volume(m):
    T = [(f[0], f[i], f[i + 1]) for f in m.F for i in range(1, len(f) - 1)]
    a = np.array(T)
    return float(np.einsum("ij,ij->", m.V[a[:, 0]], np.cross(m.V[a[:, 1]], m.V[a[:, 2]])) / 6)


def sain(m):
    """Retourne les faces si le volume signé est négatif (normales vers l'intérieur)."""
    if volume(m) < 0:
        m.F = [f[::-1] for f in m.F]
    return m


def anneau(r0, r1, z0, z1, n):
    """Couronne pleine (section rectangulaire) autour de Z."""
    prof = [(r0, z0), (r1, z0), (r1, z1), (r0, z1), (r0, z0)]
    P = np.empty((5, n, 3))
    t = np.arange(n) * TAU / n
    for j, (r, z) in enumerate(prof):
        P[j] = np.stack([r * np.cos(t), r * np.sin(t), np.full(n, z)], 1)
    return sain(grille_maille(P, True))


def roue(lod):
    M = Modele("charrette_nell_roue", MATS_ROUE)
    rng = M.rng
    n = (40, 22, 8)[lod]
    ra = []
    ra.append(anneau(R_ROUE - 0.5, R_ROUE, -0.45, 0.45, n))          # jante de bois
    tire = anneau(R_ROUE, R_ROUE + 0.2, -0.5, 0.5, n)                # cercle de fer
    moyeu = tour([(0.6, -0.9), (0.9, -0.55), (0.95, 0.0), (0.82, 0.6), (0.01, 0.6)], 14 if lod == 0 else 8)
    cote = tour([(0.01, 0.62), (0.5, 0.62), (0.52, 0.8), (0.3, 0.98), (0.01, 1.0)], 10)
    if lod == 2:
        M.met("Wood", sain(tour([(0.01, -0.4), (R_ROUE - 0.3, -0.4), (R_ROUE - 0.3, 0.4), (0.01, 0.4)], n)), *ra)
        M.met("Trim", tire)
    else:
        M.met("Wood", *ra, moyeu)
        for i in range(12 if lod == 0 else 6):
            a = TAU * i / (12 if lod == 0 else 6) + 0.2
            p0, p1 = (0.7 * math.cos(a), 0.7 * math.sin(a), 0.0), ((R_ROUE - 0.4) * math.cos(a), (R_ROUE - 0.4) * math.sin(a), 0.0)
            M.met("Wood", poutre(p0, p1, 0.42, 0.62, 0.06 if lod == 0 else 0.0))
        M.met("Trim", tire, cote)
        if lod == 0:
            M.met("Trim", anneau(0.8, 0.98, -0.45, -0.15, 14), anneau(0.84, 1.0, 0.1, 0.38, 14))     # frettes du moyeu
            for i in range(16):
                a = TAU * i / 16
                M.met("Trim", caisson(-0.16, 0.16, -0.16, 0.16, 0.0, 0.16).place(((R_ROUE + 0.18) * math.cos(a), (R_ROUE + 0.18) * math.sin(a), 0.5), a))
                M.met("Trim", caisson(-0.16, 0.16, -0.16, 0.16, 0.0, 0.16).place(((R_ROUE + 0.18) * math.cos(a + 0.2), (R_ROUE + 0.18) * math.sin(a + 0.2), -0.66), a))
    # l'axe de la roue passe de Z à X : face extérieure vers +X
    for p, l in M.g.items():
        for m in l:
            m.va(Matrix.Rotation(math.pi / 2, 4, "Y"))
    M.points["pivot"] = [0.0, 0.0, 0.0]
    M.info["axe"] = [1, 0, 0]
    M.info["pivot_note"] = "centre du moyeu = origine ; tourner autour de X ; roue gauche : poser avec rz = 180 degrés (face extérieure vers -X)"
    M.info["rayon"] = R_ROUE + 0.2
    return M


def toile(lod):
    """Maille de la bâche : arche de 3 studs de rayon sur les cerceaux, bombée entre eux."""
    ny, na = (15, 14) if lod == 0 else (7, 8)
    ys = np.linspace(-3.0, 4.6, ny)
    t = np.linspace(0.03, math.pi - 0.03, na)
    P = np.empty((ny, na, 3))
    for j, y in enumerate(ys):
        ph = (y + 2.5) / 2.5 * math.pi
        r = 3.18 + 0.12 * math.cos(ph) * (1 if lod == 0 else 0) - 0.05 * (y > 3.5)
        for i, a in enumerate(t):
            P[j, i] = (-r * math.cos(a), y, 6.0 + (r - 0.1) * math.sin(a))
    return P


def corps(lod):
    M = Modele("charrette_nell", MATS)
    rng = M.rng
    b = 0.06 if lod == 0 else 0.0
    if lod == 2:
        M.met("Wood", caisson(-3.2, 3.2, -5.2, 6.7, 3.8, 6.0), caisson(-0.3, 0.3, -13.0, -12.6, 0.0, 3.2), caisson(-1.9, -1.5, -13.8, 6.0, 3.0, 3.6),
              caisson(1.5, 1.9, -13.8, 6.0, 3.0, 3.6))
        M.met("Canvas", hexa([(-3.1, -3.0, 6.0), (3.1, -3.0, 6.0), (3.1, 4.6, 6.0), (-3.1, 4.6, 6.0), (-1.6, -3.0, 8.9), (1.6, -3.0, 8.9), (1.6, 4.6, 8.9), (-1.6, 4.6, 8.9)]))
        return M
    # plancher et côtés
    for i in range(5):
        M.met("Wood", boite((6.2, 2.3, 0.42), b).place((0, -4.6 + i * 2.35 + 1.2 - 0.05, Z_PLANCHER - 0.21)))
    for sx in (-1, 1):
        for k, z in enumerate((4.7, 5.4, 6.1)):
            M.met("Wood", boite((0.38, 11.4, 0.62), b).bruite(0.02, 3, k + 3 * (sx > 0), 2).place((sx * 3.1, 0.8, z)))
        for y in (-5.0, 0.8, 6.4):
            M.met("Wood", caisson(sx * 3.1 - 0.3, sx * 3.1 + 0.3, y - 0.3, y + 0.3, Z_PLANCHER - 0.4, 6.5))        # montants
            M.met("Trim", caisson(sx * 3.1 - 0.34, sx * 3.1 + 0.34, y - 0.34, y + 0.34, 5.2, 5.4))
    for y, z0 in ((6.5, 4.3),):
        for k in range(3):
            M.met("Wood", boite((6.2, 0.38, 0.62), b).place((0, y, 4.7 + 0.7 * k)))                                    # hayon
    for k in range(2):
        M.met("Wood", boite((6.2, 0.38, 0.62), b).place((0, -5.1, 4.7 + 0.7 * k)))                                    # devant
    # banc du conducteur
    M.met("Wood", boite((5.0, 1.5, 0.45), b).place((0, -3.9, 6.55)))
    M.met("Wood", boite((5.0, 0.4, 1.1), b).place((0, -4.6, 7.2)))
    # essieu, brancards, béquille
    M.met("Wood", boite((9.6, 0.8, 0.8), b).place((0, Y_ESSIEU, Z_ESSIEU)))
    for sx in (-1, 1):
        M.met("Trim", caisson(sx * 4.65 - 0.2, sx * 4.65 + 0.2, Y_ESSIEU - 0.5, Y_ESSIEU + 0.5, Z_ESSIEU - 0.5, Z_ESSIEU + 0.5))   # clavette
        M.met("Wood", poutre((sx * 1.7, 6.2, 3.55), (sx * 1.7, -13.8, 3.0), 0.55, 0.7, 0.08 if lod == 0 else 0))
        M.met("Wood", caisson(sx * 1.7 - 0.28, sx * 1.7 + 0.28, -13.0 - 0.28, -13.0 + 0.28, 0.0, 3.0))               # béquille
        M.met("Trim", caisson(sx * 1.7 - 0.34, sx * 1.7 + 0.34, -13.4, -12.6, 2.7, 3.3))
        M.met("Trim", poutre((sx * 3.1, -4.6, 5.1), (sx * 3.1, 5.5, 5.1), 0.12, 0.5))                               # ceinture de fer
    M.met("Wood", boite((4.4, 0.5, 0.5), b).place((0, -12.2, 3.35)))                                                # palonnier
    if lod < 2:
        for y in (-2.0, 3.4):
            M.met("Wood", boite((7.0, 0.5, 0.45), b).place((0, y, Z_PLANCHER - 0.65)))                              # traverses
    # cerceaux et bâche
    arc = toile(lod)
    for j in (0, (len(arc) - 1) // 3, 2 * (len(arc) - 1) // 3, len(arc) - 1):
        y = arc[j, 0, 1]
        pts = [(arc[j, i, 0] * 0.985, y, 6.0 + (arc[j, i, 2] - 6.0) * 0.985 - 0.02) for i in range(len(arc[j]))]
        M.met("Wood", tube([(-3.15, y, 6.0)] + pts + [(3.15, y, 6.0)], 0.2, 5 if lod == 0 else 4))
    m = sain(coque(arc, 0.1))
    M.met("Canvas", m)
    # rapiéçages : plaques cousues, couleur différente
    if lod == 0:
        for (j0, i0, h, w) in ((3, 2, 3, 3), (9, 8, 3, 4), (6, 10, 2, 3), (11, 3, 2, 3), (2, 7, 2, 2)):
            sub = arc[j0:j0 + h, i0:i0 + w].copy()
            c = np.array([0.0, sub[:, :, 1].mean(), 6.0])
            nrm = sub - c
            nrm[:, :, 1] = 0
            nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
            sub = sub + nrm * 0.12
            M.met("Accent", sain(coque(sub, 0.06)))
    # sacs
    pos = [(-1.9, 3.2, 0.0, 0.2), (0.0, 3.4, 0.0, -0.1), (1.9, 3.1, 0.0, 0.3), (-1.8, 5.0, 0.0, 0.0), (0.2, 5.2, 0.0, 0.4), (1.9, 5.0, 0.0, -0.2),
           (-0.8, 1.0, 0.0, 0.1), (1.3, 1.1, 0.0, 0.2)]
    n_s, nz_s = (12, 8) if lod == 0 else (7, 4)
    for x, y, z, r in pos:
        cles = [(0.0, 0.62, 0.45, 0, 0), (0.45, 1.0, 0.66, 0, 0), (1.5, 1.08, 0.72, 0, 0.02), (2.3, 0.85, 0.56, 0, 0), (2.75, 0.3, 0.26, 0.1, 0), (3.1, 0.34, 0.3, 0.1, 0.0), (3.3, 0.01, 0.01, 0.1, 0)]
        sac = fourreau(cles, n_s, nz_s, 2.2)
        sac.V[:, 2] += Z_PLANCHER
        M.met("Sack", sac.place((x, y, 0.0), r))
    # sac couché sur le banc, avec le cordon de la bâche
    M.met("Sack", fourreau([(-1.2, 0.5, 0.5, 0, 0), (-0.5, 0.9, 0.7, 0, 0), (0.6, 0.95, 0.72, 0, 0), (1.2, 0.5, 0.5, 0, 0)], 10 if lod == 0 else 6, 5, 2.2).place((1.5, -3.9, 7.2), 0.0, 0.0, math.pi / 2 * 0 + 0.3))
    # la canne à carotte : le détail personnel (pas de mule, alors Nell lui fait croire qu'elle est là)
    rod = [(2.3, -4.1, 6.9), (2.5, -7.0, 8.3), (2.3, -10.0, 9.6), (1.9, -12.6, 10.0)]
    M.met("Wood", tube(rod, [0.17, 0.13, 0.09, 0.06], 5 if lod == 0 else 4))
    if lod < 2:
        M.met("Trim", tube([(1.9, -12.6, 10.0), (1.9, -12.62, 8.6)], 0.025, 3, True))
        cx, cy, cz = 1.9, -12.62, 8.55
        M.met("Accent", tour([(0.01, 0.0), (0.36, 0.12), (0.34, 0.5), (0.22, 1.2), (0.12, 1.75), (0.01, 2.05)], 8 if lod == 0 else 5).place((cx, cy, cz - 0.05), 0, math.pi, 0, 1.0))
        for i in range(4):
            M.met("Fanes_feuille", feuille(0.85, 0.3, 0.2, 0.5).place((cx, cy, cz + 0.05), TAU * i / 4 + 0.4, 0.0, -0.5))
    # collisions, points
    if lod == 0:
        M.col((0, 0.8, 4.6), (6.4, 11.6, 2.6))
        M.col((0, 0.7, 7.5), (6.0, 7.6, 3.0))
        M.col((0, -3.9, 6.9), (5.2, 1.6, 1.0))
        for sx in (-1, 1):
            M.col((sx * 1.7, -3.9, 3.3), (0.7, 20.0, 0.8), 0.0, 0.0, 0.0)
            M.col((sx * 1.7, -13.0, 1.5), (0.6, 0.6, 3.0))
        M.points.update({"siege": [0.0, -3.9, 6.8], "attelage": [0.0, -13.8, 3.0], "pivot_roue_droite": [X_ROUE, Y_ESSIEU, Z_ESSIEU],
                         "pivot_roue_gauche": [-X_ROUE, Y_ESSIEU, Z_ESSIEU], "carotte": [1.9, -12.62, 8.6]})
        M.info["niveau_sol"] = 0.0
        M.info["roues"] = [dict(modele="charrette_nell_roue", cote="droite", pos=[X_ROUE, Y_ESSIEU, Z_ESSIEU], rz_deg=0, axe=[1, 0, 0]),
                           dict(modele="charrette_nell_roue", cote="gauche", pos=[-X_ROUE, Y_ESSIEU, Z_ESSIEU], rz_deg=180, axe=[1, 0, 0])]
        M.info["attelage_note"] = "point d'attelage au bout des brancards ; une béquille de bois porte l'avant tant que la mule est absente"
        M.info["detail"] = "carotte au bout d'une canne, devant le siège : Nell a sa méthode pour faire avancer la mule"
        M.info["orientation"] = "avant (brancards, siège) vers -Y ; roues posées par le manifeste (rayon 3,1 avec le cercle de fer)"
    return M


def exporter():
    R_ = __import__("val_daube_route_socle")
    R_.exporter3("charrette_nell_roue", roue, usage="x2 (deux roues par charrette), tourne autour de X",
                 notes="Roue cerclée de fer, moyeu fretté, douze rayons ; modèle unique pour les deux côtés.")
    R_.exporter3("charrette_nell", corps, usage="unique, Brèchemoulin", notes="Charrette à farine de Nell : bâche rapiécée, huit sacs, banc, canne à carotte. Sans roues ni mule.")
