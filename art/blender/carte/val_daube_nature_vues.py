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
    _ferme(f, (-3, -5, 8.5), (18, 2.5, 5), 20, ((4.5, 5.5, 0.3),))


def ferme_forge(f):
    _ferme(f, (-30, -22, 9), (-31, 4, 3.5), 24, ((-37, -5, 0),))


def ferme_montant(f):
    _ferme(f, (2.8, -8.2, 4.2), (-4.4, -11.2, 3.0), 26)


def ferme_haut(f):
    _ferme(f, (-20, -46, 62), (-4, 0, 2), 28, ((-1.5, -16, 0),))


def _pont(f, nom, cam, cible, focale=30, joueurs=(), **k):
    """Berges et eau d'aperçu seulement : le relief vient de Studio."""
    poser(nom, (0, 0, -2.6))
    for s in (-1, 1):
        g = np.linspace(0, 1, 40)
        P = np.array([[(s * (46 + 260 * a ** 1.6), y, 14 - 15 * (1 - lisse(0, 0.09, a)) + 1.2 * float(bruit([[a * 60, y, s]], 16)[0]) * lisse(0.05, 0.2, a)) for a in g] for y in np.linspace(-260, 260, 60)])
        m = grille_maille(P)
        ajouter(m if m.normales()[:, 2].mean() > 0 else Maille(m.V, [q[::-1] for q in m.F]), (122, 140, 78), "Grass", "gazon")
    ajouter(grille_maille(np.array([[(x, y, 4.0) for x in (-60, 60)] for y in (-260, 260)])), (62, 96, 104), "SmoothPlastic")
    for p in joueurs:
        joueur(p, 1.4)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def pont_a(f):
    _pont(f, "pont_casse", (-52, -92, 40), (0, 0, 9), 28, ((-20, 0, 17.6),))


def pont_b(f):
    _pont(f, "pont_casse_chantier", (-52, -92, 40), (0, 0, 9), 28, ((-20, 0, 17.6),))


def pont_c(f):
    _pont(f, "pont_casse_repare", (-52, -92, 40), (0, 0, 9), 28, ((-20, 0, 17.6),))


def pont_d(f):
    _pont(f, "pont_casse_chantier", (-24, 3.4, 24), (4, 2, 17.5), 24, ((-14, 3, 18),))


def pont_e(f):
    _pont(f, "pont_casse_repare", (-66, -9, 21), (-20, -1, 18), 26, ((-40, 2, 15.4),))


def pont_f(f):
    _pont(f, "pont_casse", (-30, 2, 24), (6, 0, 14), 24, ((-15, 3, 18),))


def _lueurs(f, poses, cam, cible, focale=30, joueurs=(), soir=False, **k):
    for nom, x, y, rz in poses:
        poser("lueurs_" + nom, (x, y, -_niveau("lueurs_" + nom)), math.radians(rz))
    sol(400)
    for p in joueurs:
        joueur(p, 0.5)
    if soir:
        k.update(soleil=0.5, couleur=(0.75, 0.8, 1), ciel=((0.10, 0.14, 0.27), (0.42, 0.34, 0.36)), ambiance=0.55)
    rendre(f, cam, cible, focale, RES, ECH, **k)


CHAMP = [("porte_pierres", 0, 26, 0), ("autel", 16, 34, -20), ("pierre_levee", -14, 30, 15), ("pierres_trio", 27, 14, 20), ("passerelle_droite", -18, 8, 0), ("passerelle_coude", -2, 8, 0), ("lanternes_tombees", 9, 8, 0),
         ("fleurs", -10, 18, 0), ("fleurs", 14, 18, 90), ("fleurs", 4, 14, 45), ("fleurs", -22, 0, 160), ("fleurs", 20, 5, 20)]


def lueurs_champ(f):
    _lueurs(f, CHAMP, (-14, -34, 17), (3, 16, 5), 27, ((-1, 16, 1.4), (12, 14, 0)))


def lueurs_soir(f):
    _lueurs(f, CHAMP, (-10, -12, 7), (2, 22, 6), 25, ((3.6, 18, 0),), True, lampes=[((9, 6, 2.5), (255, 190, 110), 900), ((0, 24, 9), (255, 190, 110), 1500), ((-18, 9.7, 5.5), (255, 190, 110), 700)])


def lueurs_pierres(f):
    _lueurs(f, [("pierre_levee", -13, 0, 0), ("pierres_trio", 4, 0, 0)], (-10, -32, 9), (-1, 0, 6.5), 30, ((-5.5, -6, 0),))


def lueurs_autel(f):
    _lueurs(f, [("autel", 0, 0, 0)], (-9, -17, 8.5), (0.3, 0.5, 4.2), 30, ((7.5, -5, 0),))


def lueurs_tombees(f):
    _lueurs(f, [("lanternes_tombees", 0, 0, 0), ("fleurs", 8, 6, 0)], (-5, -11, 5), (0.4, 0, 1.2), 30)


def lueurs_passerelle(f):
    _lueurs(f, [("passerelle_droite", -8, 0, 0), ("passerelle_coude", 8, 0, 0), ("fleurs", -4, -6, 0)], (-13, -17, 9), (0, 1.5, 2.5), 28, ((-6, 0, 1.4),))


def _voiture(f, cam, cible, focale=30, joueurs=(), ouverte=0.0, rz=0.0, soir=False, **k):
    poser("voiture_blanche", (0, 0, 0))
    fiche = {x["nom"]: x for x in json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}["voiture_blanche"]
    for i, p in enumerate(fiche["portes"]):
        poser("voiture_blanche_porte", p["pivot"], math.radians(p["vantail_rot_z"] - (ouverte if i == 0 else 0)))
    ajouter(grille_maille(np.array([[(x, y, 0.0) for x in np.linspace(-300, 300, 20)] for y in np.linspace(-300, 300, 20)])), (150, 142, 128), "Limestone", "pierre_lisse")
    for p in joueurs:
        joueur(p, 0.5)
    if soir:
        k.update(soleil=0.7, couleur=(0.8, 0.85, 1), ciel=((0.16, 0.2, 0.3), (0.5, 0.5, 0.52)), ambiance=0.6)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def voiture_a(f):
    _voiture(f, (21, -25, 9), (0, -2.5, 6), 32, ((8.5, 2, 0),))


def voiture_b(f):
    _voiture(f, (30, 0, 7), (0, -2.8, 6.2), 34, ((7.5, -9, 0),))


def voiture_c(f):
    _voiture(f, (-17, 22, 11), (0, 0, 6), 31)


def voiture_d(f):
    _voiture(f, (12, -7.5, 8), (1.5, 0.6, 6.6), 27, (), 95)


def voiture_e(f):
    _voiture(f, (9.5, 3.6, 6.8), (3.2, 0, 7), 30)


def voiture_f(f):
    _voiture(f, (7, -30, 5), (0, 0, 7), 34, (), 0, 0, True)


def voiture_g(f):
    _voiture(f, (1.6, -2.3, 8.9), (-0.6, 4.0, 6.0), 18, (), 95)


PLANCHES = {"voiture_blanche": ("voiture_a", "voiture_b", "voiture_c", "voiture_d", "voiture_g", "voiture_f"),
            "lueurs": ("lueurs_champ", "lueurs_soir", "lueurs_pierres", "lueurs_autel", "lueurs_tombees", "lueurs_passerelle"),
            "pont_casse": ("pont_a", "pont_b", "pont_c", "pont_d", "pont_e", "pont_f"),
            "ferme_brulee": ("ferme_a", "ferme_b", "ferme_c", "ferme_forge", "ferme_montant", "ferme_haut"),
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
