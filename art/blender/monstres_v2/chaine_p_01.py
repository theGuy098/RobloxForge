"""Chaîne bestiaire_premium, lot p_01 (sculpture_b + anatomie_b). Une fonction par monstre ; description dans descriptions/<id>.md."""
import math

from mathutils import Vector as V

from sculpture_b import courbe

IVOIRE = (250, 240, 214)
SOMBRE = (46, 30, 52)


def teintes(m, neon=("oeil", "cristal"), **roles):
    m.couleur("ivoire", IVOIRE, "SmoothPlastic")
    m.couleur("sombre", SOMBRE, "SmoothPlastic")
    for r, c in roles.items():
        m.couleur(r, c, "Neon" if r in neon else "SmoothPlastic")


def crystal(m, base, d, h, r, plat=0.55, cote=(0, 1, 0), role="cristal"):
    """Éclat de glace : s'élargit un peu au-dessus de la base puis finit en pointe. La base est DANS le volume qui le porte."""
    b, d = V(base), V(d).normalized()
    m.corne(role, [b, b + d * h * 0.45, b + d * h], r, n=5, plat=plat, cote=cote, renfle=1.25)


def crapaud_cristallin(m):
    from anatomie_b import collerette, gueule, jambe_arriere, jambe_avant, pivots_quadrupede
    teintes(m, corps=(214, 108, 60), dos=(92, 44, 74), ventre=(252, 230, 176), pied=(246, 190, 64), cristal=(150, 228, 255), bouche=(214, 64, 92), oeil=(255, 208, 52))
    pivots_quadrupede(m, (0, 1.2, 1.2), (0, 0.4, 1.35), (0, -0.5, 1.35), (0, -1.1, 1.4), (0, -1.5, 1.6), (0, -1.5, 1.32), (0, 1.9, 0.9), (0, 2.1, 0.85))

    # tronc : massif, large, dos sombre, flancs terre cuite, ventre clair ; bandes sombres qui descendent un segment sur deux
    def peau(f):
        if f.h < -0.55:
            return "ventre"
        return "dos" if f.h > (0.35 if f.i % 2 == 0 else 0.75) else "corps"
    m.loft([((0, 2.05, 0.95), 0.5, 0.45), ((0, 1.4, 1.15), 1.35, 1.0, 0.8), ((0, 0.4, 1.25), 1.5, 1.05, 0.85), ((0, -0.6, 1.3), 1.35, 1.0, 0.8), ((0, -1.2, 1.35), 0.95, 0.75, 0.65)],
           peau, n=9, arts=["Bassin", "Bassin", "Poitrine", "Poitrine"], bruit=0.04)
    jambe_avant(m, (1.0, -0.7, 1.35), (1.5, -0.75, 0.8), (1.55, -1.15, 0.3), (0.55, 0.42, 0.38), ("corps", "ventre", "pied"), (0.55, 1.0, 0.35, 0.3, 4), "pied")
    jambe_arriere(m, (1.15, 1.35, 1.25), (2.05, 0.5, 0.95), (1.75, 1.5, 0.55), (1.5, 1.15, 0.3), (0.8, 0.5, 0.4, 0.33), ("corps", "dos", "pied"), (0.6, 1.3, 0.3, 0.35, 4), "pied")
    # carapace : quatre rangs de plaques sombres qui se recouvrent, de la croupe vers la nuque ; éclats de glace entre les rangs
    for art, y, z, rx, rz, nb, L, l in (("Bassin", 1.35, 1.15, 1.3, 0.98, 6, 0.95, 0.5), ("Bassin", 0.6, 1.22, 1.45, 1.02, 6, 1.0, 0.55),
                                         ("Poitrine", -0.15, 1.28, 1.42, 1.02, 6, 1.0, 0.55), ("Poitrine", -0.8, 1.32, 1.1, 0.85, 5, 0.85, 0.5)):
        with m.art(art):
            collerette(m, "dos", (0, y, z), (0, 1, 0.05), rx, rz, nb, L, l, 0.16, debut=-0.1, fin=math.pi + 0.1, ouverture=0.5, leve=0.3)
    for art, y, x, h in (("Bassin", 1.35, 0.0, 1.0), ("Bassin", 0.9, 0.55, 1.15), ("Bassin", 0.85, -0.55, 0.95), ("Poitrine", 0.1, 0.0, 1.6), ("Poitrine", -0.35, 0.6, 1.2),
                         ("Poitrine", -0.4, -0.6, 1.1), ("Poitrine", -0.95, 0.0, 0.85)):
        with m.art(art):
            zt = 2.15 + 0.25 * (1 - abs(x))
            crystal(m, (x, y, zt - 0.2), (x * 0.25, 0.28, 1.0), h, 0.26)
    with m.art("Poitrine"):                                                       # gorge : plaques claires qui se recouvrent
        from anatomie_b import meche
        for x, z in ((0, 0.95), (0.4, 1.05), (-0.4, 1.05), (0.8, 1.15), (-0.8, 1.15)):
            meche(m, "ventre", (x, -1.05, z), (x * 0.3, -0.5, -1), 0.7, 0.34, 0.16)
    # tête énorme, aussi large que le tronc, gueule ouverte à 25 degrés
    haut = [((0, -1.1, 1.75), 1.15, 0.85, 0.55), ((0, -1.7, 1.85), 1.7, 0.95, 0.55), ((0, -2.4, 1.8), 1.55, 0.78, 0.44), ((0, -2.95, 1.7), 1.0, 0.5, 0.3), ((0, -3.25, 1.62), 0.6, 0.34, 0.22)]
    bas = [((0, -1.5, 1.32), 1.1, 0.18, 0.35), ((0, -2.1, 1.3), 1.45, 0.16, 0.36), ((0, -2.6, 1.3), 1.15, 0.14, 0.32), ((0, -3.1, 1.34), 0.6, 0.12, 0.2)]
    gueule(m, haut, bas, (0, -1.5, 1.32), 0.45,
           lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "dos" if f.h > 0.5 else "ventre" if f.i >= 3 and f.h < 0.1 else "corps",
           lambda f: "bouche" if f.h > 0.62 else "ventre",
           dents_haut=((0.97, 0.72, 0.55), (0.86, 0.92, 0.28), (0.74, 0.95, 0.24), (0.6, 0.95, 0.2), (0.46, 0.95, 0.18), (0.99, 0.25, 0.24)),
           dents_bas=((0.92, 0.7, 0.42), (0.75, 0.88, 0.24), (0.58, 0.92, 0.2), (0.42, 0.92, 0.18)), r_dent=0.13)
    with m.art("Tete"):
        with m.miroir():
            m.bloc("corps", (0.95, -2.05, 2.6), (0.58, 0.58, 0.48), n=8)                     # bosse oculaire
        with m.miroir():
            m.oeil((1.15, -2.3, 2.95), (0.5, -0.55, 0.65), 0.46, 0.46, incl=0.4, fente=False)
            m.loft([((0.2, -2.55, 3.0), 0.16, 0.12), ((0.85, -2.45, 3.32), 0.34, 0.2), ((1.55, -1.95, 3.3), 0.18, 0.12)], "dos", n=6, cote=(0.3, 1, 0))      # arcade lourde
            c = courbe([((1.05, -1.7, 2.9), 0.22, 0.22), ((1.4, -1.55, 3.45), 0.18, 0.18), ((1.7, -1.35, 3.95), 0.0, 0.0)], 2)
            m.loft(c, "ivoire", n=5, debut="rien", fin="pointe")                                 # corne
        for x, y, h in ((0.0, -2.1, 1.15), (0.45, -1.8, 0.95), (-0.45, -1.8, 0.95)):             # couronne de glace entre les yeux
            crystal(m, (x, y, 2.5), (x * 0.3, 0.35, 1.0), h, 0.22)
    return m


def rainette_cristalline(m):
    from anatomie_b import collerette, gueule, jambe_arriere, jambe_avant, meche, pivots_quadrupede
    teintes(m, corps=(124, 208, 86), dos=(30, 104, 96), ventre=(248, 250, 214), pied=(255, 168, 52), cristal=(110, 232, 240), bouche=(232, 70, 104), oeil=(255, 204, 48))
    pivots_quadrupede(m, (0, 1.3, 1.2), (0, 0.4, 1.45), (0, -0.45, 1.85), (0, -0.95, 2.15), (0, -1.3, 2.4), (0, -1.3, 2.15), (0, 1.9, 0.95), (0, 2.1, 0.9))

    def peau(f):
        if f.h < -0.5:
            return "ventre"
        return "dos" if f.h > (0.0 if f.i % 2 == 0 else 0.55) else "corps"
    m.loft([((0, 1.9, 0.95), 0.35, 0.32), ((0, 1.3, 1.15), 0.8, 0.7, 0.55), ((0, 0.4, 1.45), 0.9, 0.75, 0.6), ((0, -0.45, 1.85), 0.8, 0.7, 0.55), ((0, -0.95, 2.15), 0.55, 0.5, 0.45)],
           peau, n=10, arts=["Bassin", "Bassin", "Poitrine", "Poitrine"], bruit=0.04)
    jambe_avant(m, (0.7, -0.5, 1.8), (1.35, -0.2, 1.0), (0.95, -1.0, 0.28), (0.36, 0.27, 0.24), ("corps", "dos", "pied"), (0.42, 0.8, 0.28, 0.2, 4), "pied")
    jambe_arriere(m, (0.75, 1.4, 1.2), (1.45, 0.2, 1.6), (1.3, 1.6, 0.75), (1.15, 1.2, 0.28), (0.5, 0.32, 0.26, 0.22), ("corps", "dos", "pied"), (0.4, 1.3, 0.22, 0.22, 4), "pied")
    # lames de glace cyan le long de l'échine, de la croupe à la nuque ; plaques sombres entre elles
    for art, y, z, rx, rz, nb, L, l in (("Bassin", 1.15, 1.2, 0.75, 0.62, 5, 0.7, 0.36), ("Bassin", 0.55, 1.4, 0.85, 0.7, 5, 0.75, 0.38), ("Poitrine", -0.1, 1.65, 0.85, 0.7, 5, 0.75, 0.38)):
        with m.art(art):
            collerette(m, "dos", (0, y, z), (0, 1, 0.1), rx, rz, nb, L, l, 0.12, debut=0.2, fin=math.pi - 0.2, ouverture=0.45, leve=0.3)
    for art, y, z, h in (("Bassin", 1.5, 1.7, 0.9), ("Bassin", 1.05, 1.88, 1.05), ("Bassin", 0.6, 2.12, 1.2), ("Poitrine", 0.15, 2.32, 1.25), ("Poitrine", -0.3, 2.5, 1.1), ("Poitrine", -0.7, 2.62, 0.9)):
        with m.art(art):
            crystal(m, (0, y, z - 0.2), (0, 0.45, 1.0), h, 0.34, plat=0.4, cote=(0, 1, 0))
    with m.art("Poitrine"):
        for x, z in ((0, 1.6), (0.3, 1.75), (-0.3, 1.75)):
            meche(m, "ventre", (x, -0.9, z + 0.2), (x * 0.3, -0.4, -1), 0.6, 0.26, 0.14)
    haut = [((0, -0.95, 2.45), 0.85, 0.62, 0.4), ((0, -1.5, 2.55), 1.35, 0.75, 0.42), ((0, -2.05, 2.5), 1.2, 0.58, 0.33), ((0, -2.5, 2.4), 0.8, 0.4, 0.25), ((0, -2.75, 2.34), 0.45, 0.26, 0.18)]
    bas = [((0, -1.3, 2.12), 0.9, 0.14, 0.28), ((0, -1.8, 2.1), 1.12, 0.13, 0.28), ((0, -2.25, 2.1), 0.82, 0.12, 0.22), ((0, -2.6, 2.12), 0.45, 0.1, 0.14)]
    gueule(m, haut, bas, (0, -1.3, 2.12), 0.45,
           lambda f: "sombre" if f.h < -0.62 and f.i >= 1 else "dos" if f.h > 0.55 else "ventre" if f.i >= 3 and f.h < 0.1 else "corps",
           lambda f: "bouche" if f.h > 0.62 else "ventre",
           dents_haut=((0.96, 0.7, 0.5), (0.85, 0.9, 0.24), (0.72, 0.94, 0.2), (0.58, 0.94, 0.18), (0.98, 0.22, 0.2)),
           dents_bas=((0.9, 0.66, 0.36), (0.72, 0.86, 0.2), (0.54, 0.9, 0.18)), r_dent=0.1)
    with m.art("Tete"):
        with m.miroir():
            m.bloc("corps", (0.8, -1.6, 3.05), (0.52, 0.52, 0.5), n=8)
        with m.miroir():
            m.oeil((0.95, -1.85, 3.45), (0.45, -0.55, 0.7), 0.5, 0.52, incl=0.4, fente=True)
            m.loft([((0.14, -2.1, 3.3), 0.14, 0.1), ((0.62, -2.0, 3.65), 0.3, 0.18), ((1.25, -1.5, 3.65), 0.16, 0.1)], "dos", n=6, cote=(0.3, 1, 0))
            # joues en ailerons : lames sombres qui partent vers l'arrière et le côté
            m.loft([((0.9, -1.15, 2.75), 0.34, 0.08), ((1.55, -0.85, 2.85), 0.36, 0.08), ((2.25, -0.3, 2.78), 0, 0)], "dos", n=4, debut="rien", fin="pointe", cote=(0, 1, 0))
            m.loft([((0.9, -1.15, 2.45), 0.3, 0.07), ((1.5, -0.8, 2.5), 0.3, 0.07), ((2.05, -0.25, 2.4), 0, 0)], "corps", n=4, debut="rien", fin="pointe", cote=(0, 1, 0))
    return m
