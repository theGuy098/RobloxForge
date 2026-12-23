"""Vues de contrôle et planches du domaine val_daube_nature (rendues depuis les GLB écrits)."""
from val_daube_nature_socle import *  # noqa: F401,F403


RES, ECH = ((1280, 720), 20) if "--final" in sys.argv else ((960, 540), 8)


def _colosse(z=-5.0, main="fermee", o=(0, 0), rz=0.0, lod=False):
    for n in ("haut", "bas", "tete", f"main_{main}"):
        poser(f"colosse_{n}", (*o, z), rz, 1, lod)


def _c(f, cam, cible, focale=32, joueurs=(), main="fermee", **k):
    _colosse(main=main)
    sol(900)
    for p in joueurs:
        joueur((*p, 0), 0.5)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def colosse(f):
    _c(f, (-250, 190, 60), (-55, 60, 14), 32, ((-150, 120), (-120, 110)))


def colosse_haut(f):
    _c(f, (-260, -250, 260), (-20, 10, 10), 34)


def colosse_visage(f):
    _c(f, (-92, 128, 24), (-8, 106, 24), 34, ((-52, 118),))


def colosse_montee(f):
    _c(f, (-190, -60, 30), (-110, 60, 14), 30, ((-120, 10), (-150, 20)))


def colosse_poing(f):
    _c(f, (-235, 30, 32), (-170, 72, 14), 34, ((-190, 40),))


def colosse_paume(f):
    _c(f, (-225, 30, 62), (-172, 72, 10), 30, ((-190, 40),), "ouverte")


def debout(f):
    for n in ("haut", "bas", "tete", "main"):
        poser(f"colosse_debout_{n}")
    sol(900)
    joueur((-60, -90, 0))
    rendre(f, (-170, -430, 60), (0, 0, 150), 30, (720, 720), 8)


def relais(f):
    _v(f, "relais_cloches_brume", (-34, -74, 24), (0, 0, 11), 32, ((-10, -12, 0),))


def relais_abri(f):
    _v(f, "relais_cloches_brume", (3, -24, 7), (13, 4, 6), 26, ((8, -4, 0),))


def balises(f):
    _v(f, "balise_brume_c", (-6, -34, 9), (3, 0, 5), 32, ((0, -3, 0),), autres=(("balise_brume_a", (12, -2, 0)), ("balise_brume_b", (-13, -2, 0))))


def scierie(f):
    _v(f, "scierie_noire", (-58, -98, 38), (4, -4, 11), 30, ((0, -30, 0),))


def scierie_dedans(f):
    _v(f, "scierie_noire", (-19, -10.4, 8), (6, 0, 7), 20, ((-2, -7, 2),), lampes=[((-4, -4, 14), (255, 220, 170), 6000)])


def scierie_roue(f):
    _v(f, "scierie_noire", (72, -44, 24), (24, 6, 13), 30, ((30, -20, 0),))


def souche(f):
    _v(f, "souche_apprentie", (-22, -58, 24), (0, 0, 8), 34, ((-12, -30, 0),))


def souche_lame(f):
    _v(f, "souche_apprentie", (-7, -13.5, 16.2), (-1.6, -3.6, 13.2), 34, ())


VUES = {k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == __name__ and not k.startswith("_")}


def faire(noms, dossier=None):
    import val_daube_nature_socle as S
    globals()['SORTIE'] = S.SORTIE
    os.makedirs(dossier or APERCU, exist_ok=True)
    for n in noms:
        scene_neuve()
        VUES[n](os.path.join(dossier or APERCU, f"val_daube_nature_{n}.png"))
