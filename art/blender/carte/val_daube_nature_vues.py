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


def _tour(f, cam, cible, focale=30, joueurs=(), lod=0, **k):
    poser("tour_haute_garde", (0, 0, -_niveau("tour_haute_garde")), 0, 1, lod)
    sol(900)
    for p in joueurs:
        joueur(p, 0.6)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def _niveau(nom):
    import val_daube_nature_socle as S
    return {x["nom"]: x for x in json.load(open(os.path.join(S.SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}[nom].get("niveau_sol", 0.0)


def tour_a(f):
    _tour(f, (82, -142, 24), (0, 0, 52), 27, ((4, -26, 0),))


def tour_b(f):
    _tour(f, (-150, 50, 70), (0, 0, 50), 29, ((-44, 16, 0),))


def tour_c(f):
    _tour(f, (-34, 34, 80), (1, -5, 66), 22, ((-1, 1, 60), (0, -14, 60)))


def tour_d(f):
    _tour(f, (8, -9, 5.5), (-6, 8, 11), 15, ((-3, 2, 0.3),), lampes=[((0, 0, 20), (255, 235, 205), 9000)])


def tour_porte(f):
    _tour(f, (-16, -44, 7), (-3, -18, 5), 32, ((4, -26, 0),))


def tour_loin(f):
    """Les trois distances : complet, LOD1, LOD2."""
    for i in range(3):
        poser("tour_haute_garde", (i * 75 - 75, 0, -2), 0.0, 1, i)
    sol(900)
    rendre(f, (0, -260, 40), (0, 0, 52), 33, RES, ECH)


def _ferme(f, cam, cible, focale=30, joueurs=(), **k):
    z = _niveau("ferme_brulee")
    poser("ferme_brulee", (0, 0, -z))
    sol(500)
    for p in joueurs:
        joueur(p, 0.6)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def ferme_a(f):
    _ferme(f, (-46, -74, 26), (-6, 0, 9), 29, ((-2, -20, 0),))


def ferme_b(f):
    _ferme(f, (66, 52, 24), (2, 0, 11), 29, ((28, 14, 0),))


def ferme_c(f):
    _ferme(f, (0, 8.5, 6), (16, -3, 5.4), 18, ((4, -5, 0.3),))


def ferme_forge(f):
    _ferme(f, (-30, -22, 9), (-31, 4, 3.5), 24, ((-37, -5, 0),))


def ferme_montant(f):
    _ferme(f, (2.8, -8.2, 4.2), (-4.4, -11.2, 3.0), 26)


def ferme_haut(f):
    _ferme(f, (-20, -46, 62), (-4, 0, 2), 28, ((-1.5, -16, 0),))


PLANCHES = {"ferme_brulee": ("ferme_a", "ferme_b", "ferme_c", "ferme_forge", "ferme_montant", "ferme_haut"),
            "tour_haute_garde": ("tour_a", "tour_b", "tour_c", "tour_d", "tour_porte", "tour_loin")}


def planche_vues(noms, dossier=None, colonnes=2):
    """Réunit plusieurs vues en une image : val_daube_nature_<planche>.png."""
    global RES
    RES = (640, 432)
    tmp = os.environ.get("RF_TMP", "/tmp")
    for n in noms:
        faire(PLANCHES[n], tmp)
        im = []
        for v in PLANCHES[n]:
            x = bpy.data.images.load(os.path.join(tmp, f"val_daube_nature_{v}.png"))
            w, h = x.size
            im.append(np.array(x.pixels[:], np.float32).reshape(h, w, 4))
        lignes = -(-len(im) // colonnes)
        p = np.ones((h * lignes, w * colonnes, 4), np.float32)
        for i, x in enumerate(im):
            li, co = lignes - 1 - i // colonnes, i % colonnes
            p[li * h:(li + 1) * h, co * w:(co + 1) * w] = x
        o = bpy.data.images.new("planche", w * colonnes, h * lignes)
        o.pixels.foreach_set(p.ravel())
        o.filepath_raw, o.file_format = os.path.join(dossier or APERCU, f"val_daube_nature_{n}.png"), "PNG"
        o.save()


VUES = {k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == __name__ and not k.startswith("_")}


def faire(noms, dossier=None):
    import val_daube_nature_socle as S
    globals()['SORTIE'] = S.SORTIE
    os.makedirs(dossier or APERCU, exist_ok=True)
    for n in noms:
        scene_neuve()
        VUES[n](os.path.join(dossier or APERCU, f"val_daube_nature_{n}.png"))
