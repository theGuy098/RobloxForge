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


VUES = {k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == __name__ and not k.startswith("_")}


def faire(noms, dossier=None):
    import val_daube_nature_socle as S
    globals()['SORTIE'] = S.SORTIE
    os.makedirs(dossier or APERCU, exist_ok=True)
    for n in noms:
        scene_neuve()
        VUES[n](os.path.join(dossier or APERCU, f"val_daube_nature_{n}.png"))
