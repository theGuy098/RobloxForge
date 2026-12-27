"""Selvent : la caravane arrive par le nord, tourne autour du mât, et s'enroule sur elle-même. La ville est cette spirale ; le jour du départ, elle se déroule."""
import math

import numpy as np
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

from moteur import Ville, polygone, tache, troncon

MX, MZ = -15016, 11800
MAISONS = {
    "selvent_yourte_famille": (28, 28, 18, "P1", "Feutre écru, anneau de fumée, porte de bois peinte. Habillages : bandes ocre ; franges bleues ; pièces cousues", True),
    "selvent_yourte_aieule": (24, 24, 16, "P1", "Vieux feutre brun, rapiécé, murs doublés de tapis, la porte la plus basse", True),
    "selvent_yourte_chef": (40, 40, 27, "P1", "Double toit, lanterneau de bois, crins et corne au sommet ; une par clan", True),
    "selvent_yourte_double": (48, 28, 20, "P1", "Deux yourtes reliées par un couloir de tapis"),
    "selvent_yourte_auvent": (34, 34, 20, "P2", "Grand auvent relevé sur deux perches, cuisine dehors"),
    "selvent_chariot_maison": (30, 18, 24, "P1", "Maison sur quatre roues, toit de feutre en arc, marchepied, volets peints. Habillages : une couleur par clan"),
    "selvent_chariot_yourte": (34, 30, 28, "P1", "Une yourte entière sur un plateau à six roues ; elle voyage montée"),
    "selvent_tente_noire": (40, 24, 15, "P1", "Tente basse en laine noire, sept perches, murs qu'on relève au vent"),
    "selvent_tente_perches": (22, 22, 34, "P2", "Haute tente en cône, faisceau de perches, rubans au bout", True),
    "selvent_tente_longue": (46, 22, 17, "P2", "Dortoir des bergers, voûte de cerceaux"),
    "selvent_sellier": (36, 26, 22, "P2", "Atelier ouvert : selles sur chevalets, peaux tendues sur le côté"),
    "selvent_feutrier": (32, 26, 18, "P2", "Auvent à fouler la laine, rouleaux de feutre, cuves"),
    "selvent_yourte_guerrier": (30, 30, 22, "P3", "Toit pointu, lances en couronne, boucliers contre le mur", True),
    "selvent_enclos_clan": (42, 34, 7, "P1", "Enclos rond de branches tressées, un côté ouvert, râtelier, piquet d'attache"),
    "selvent_sechoir_viande": (20, 14, 15, "P3", "Claies à trois étages, cendres dessous"),
}
YOURTES = {"selvent_yourte_famille": 1.5, "selvent_yourte_aieule": 1.1, "selvent_yourte_double": .8, "selvent_yourte_auvent": 1, "selvent_chariot_yourte": .8, "selvent_tente_noire": .9,
           "selvent_tente_perches": .9, "selvent_tente_longue": .6, "selvent_sellier": .6, "selvent_feutrier": .6, "selvent_yourte_guerrier": .7, "selvent_chariot_maison": .7,
           "selvent_sechoir_viande": .5, "yourte_nomade_b": .5, "tente_toile_b": .5}
CLANS = [  # du plus proche du mât au plus loin : c'est l'ordre du départ, à l'envers
    ("Clan de la Corne", "selvent_yourte_guerrier"), ("Clan du Lait", "selvent_yourte_auvent"), ("Clan des Poulains", "selvent_sellier"), ("Clan des Tisserandes", "selvent_feutrier"),
    ("Clan du Milan", "selvent_tente_perches"), ("Clan des Roues", "selvent_chariot_yourte"), ("Clan du Sel", "selvent_tente_noire"), ("Clan des Longues-Nattes", "selvent_yourte_double"),
    ("Clan du Loup maigre", "selvent_tente_noire"), ("Clan des Bergers", "selvent_tente_longue"), ("Clan de l'Herbe", "selvent_yourte_famille"), ("Clan des Archers montés", "selvent_yourte_guerrier"),
    ("Clan du Tambour", "selvent_yourte_auvent"), ("Clan des Arrivants", "selvent_chariot_maison")]


def spirale(cx, cz, r0, pas, tours, phi0, ex=1.0, ez=1.0, n=40, onde=8, galbe=0):
    """Points d'une spirale d'Archimède un peu irrégulière ; angle compté dans le sens des aiguilles d'une montre sur la carte."""
    pts = []
    for i in range(int(tours * n) + 1):
        t = i / n
        a, r = phi0 + 2 * math.pi * t, r0 + pas * t + onde * math.sin(5.3 * t + 1) + onde * .6 * math.sin(13 * t)
        r *= 1 + galbe * (.13 * math.cos(2 * a - 1.05) + .055 * math.cos(3 * a + .6))  # étirée vers la colline, serrée côté rivière
        pts.append((cx + ex * r * math.cos(a), cz + ez * r * math.sin(a)))
    return pts


def dessiner():
    v = Ville("selvent", "Selvent", 58, flane=.35)
    v.fourchette = (250, 400)
    v.teintes = {"Fabric": [[222, 204, 172], [201, 139, 74], [184, 150, 112], [216, 72, 58], [120, 96, 78]], "Roof": [[214, 196, 164], [190, 160, 122], [168, 126, 86]]}
    for n, (a, b, h, pr, t, *rond) in MAISONS.items():
        v.proposer(n, a, b, h, "maison" if not any(k in n for k in ("enclos", "sechoir")) else "dépendance", t, pr, ronde=bool(rond))
    P = v.proposer
    P("mat_des_rubans", 44, 44, 190, "repère, centre de la ville", "Mât de douze troncs liés par des cercles de fer, haubans, huit cents rubans dont chacun porte le nom d'un camp ; on le démonte et on l'emporte", "P1", ronde=True)
    P("forge_de_la_khane", 48, 40, 44, "forge et maison du maître, cinquième feu", "Forge ouverte de la Khane Ouldane : mur courbe de pierre et de peaux dos au vent, trois grandes voiles qui attisent le feu, enclume sur un essieu", "P1", visitable=True)
    P("yourte_du_serment", 74, 74, 46, "grande salle du clan", "Yourte de cent perches, anneau de fumée de 14 studs, gradins de tapis, porte à deux battants ; tout le clan y tient", "P1", ronde=True, visitable=True)
    P("auberge_des_essieux", 66, 48, 34, "auberge et tableau de contrats", "Cinq chariots rangés en demi-cercle, une seule toile tendue dessus, feu au milieu", "P1", visitable=True)
    P("marche_sous_la_voile", 84, 50, 40, "halle et marché, coffre de ville", "Grande voile de feutre sur sept mâts, étals sur tapis, chariot-coffre ferré à l'entrée", "P1", visitable=True)
    P("haras_bairek", 72, 50, 24, "écurie du passeur et dresseur de montures", "Longue tente ouverte à dix stalles, rond de dressage, selles accrochées aux perches", "P1", visitable=True)
    P("yourte_blanche", 40, 40, 24, "guérisseuse", "Feutre blanc, trois lits, bouquets d'herbes pendus à l'anneau de fumée", "P2", ronde=True, visitable=True)
    P("tour_de_guet_pliante", 26, 26, 62, "poste de garde", "Tour de perches qui se replie sur son chariot, corne d'alerte, râtelier de lances", "P1", visitable=True)
    P("puits_a_sec", 26, 22, 18, "puits, histoire", "Margelle usée par les cordes, treuil, trente seaux alignés, pierre blanche gravée de trois saisons", "P1")
    P("chariot_cousu", 38, 20, 27, "porte fermée qui intrigue", "Chariot fermé, toile entièrement cousue, coutures refaites chaque année ; roues graissées, essieu neuf", "P1")
    P("tente_des_contes", 46, 34, 24, "conteuse Soliya", "Tente ouverte sur une aire de tapis, théâtre d'ombres en peau", "P2")

    v.definir_place("Rond du Serment", tache(MX, MZ, 98, 92, irr=.05, n=22, graine=4))
    tours, phi0 = 2.62, math.radians(100)
    sp = spirale(MX, MZ, 124, 170, tours, phi0, ex=.97, ez=1.0, galbe=1)
    rive = {}
    for z in range(11200, 12600, 10):  # la file suit la berge au lieu de la couper
        w = [x for x in range(-15900, -15300, 5) if v.R.mouille(np.array([x]), np.array([z]))[0]]
        rive[z] = max(w) if w else -15900
    sp = [(max(x, rive.get(round(z / 10) * 10, -15900) + 84), z) for x, z in sp]
    v.ajouter_rue("La Longue File", sp, 18, "principale", sol="herbe battue, ornières doubles")
    v.ajouter_rue("Entrée du Rond", [(MX + 88 * math.cos(phi0), MZ + 88 * math.sin(phi0)), sp[0]], 18, "principale", sol="herbe battue")
    v.ajouter_rue("Route des Caravanes", troncon("route_des_caravanes", (-14998, 11770), 1250, sens=-1), 20, "principale", exterieure=True)
    v.ajouter_rue("Route du Sel", troncon("route_du_sel", (-14998, 11770), 900), 12, "secondaire", exterieure=True)
    v.ajouter_rue("Piste du Sel brûlé", troncon("piste_du_sel_brule", (-14998, 11770), 1400), 10, "secondaire", exterieure=True)
    v.rue("Chemin de l'Eau", [(-15210, 11835), (-15360, 11850), (-15530, 11900)], 12, "secondaire", libre=True, sol="terre creusée par les seaux")
    fin = sp[-1]

    U = v.unique
    U("mat_des_rubans", MX, MZ, vers=0, raison="on le dresse le premier et on le couche le dernier ; la caravane tourne autour", titre="Mât des Rubans", recherche=0, sur_rue=True, isole=True)
    U("yourte_du_serment", MX + 40, MZ + 150, vers="place", raison="face au mât, porte au nord-est, dos au vent de l'ouest", titre="Yourte du Serment", recherche=90, sur_rue=False)
    U("forge_de_la_khane", fin[0] + 32, fin[1] + 30, vers=fin, raison="tout en haut, au bout de la file : la dernière arrivée, la première à voir venir", service="maitre", titre="Forge de la Khane", recherche=90, assise=12)
    v.services["forge"] = v.services["maitre"]
    f = v.lots[-1]
    v.perspective("Forge de la Khane", f["x"], f["z"], (MX + 40, MZ - 30), math.dist((f["x"], f["z"]), (MX + 40, MZ - 30)) - 45, 30, evase=.02)
    U("auberge_des_essieux", -15090, 11690, vers="rue", raison="là où la Route des Caravanes et la Route du Sel se rejoignent", service="auberge", titre="Auberge des Essieux", recherche=110)
    U("marche_sous_la_voile", -14880, 11830, vers="rue", raison="premier anneau, à côté du mât : la voile se voit de partout", service="halle", titre="Marché sous la Voile", recherche=130)
    v.services["coffre"] = v.services["halle"]
    U("haras_bairek", -15300, 12010, vers="rue", raison="côté rivière et herbe grasse, au calme", service="ecurie", titre="Haras de Baïrek", recherche=130)
    U("yourte_blanche", -14900, 11960, vers="rue", raison="loin des forges et des troupeaux", service="hospice", titre="Yourte blanche", recherche=110)
    U("tour_de_guet_pliante", -15010, 11300, vers="rue", raison="au bord de la Route des Caravanes, avant les premiers feux", service="garde", titre="Tour pliante", recherche=110)
    U("puits_a_sec", -15210, 11770, vers="rue", raison="le camp s'est posé ici pour lui ; il est à sec depuis trois saisons", titre="Puits à sec", recherche=90)
    U("tente_des_contes", -15140, 11930, vers="rue", raison="à une voix du mât, pas plus", titre="Tente des contes", recherche=120)
    U("chariot_cousu", -15330, 11560, vers="rue", raison="garé seul, à l'écart des feux ; il part toujours le dernier", service="porte_fermee", titre="Le chariot cousu", recherche=110, isole=True)

    # Les clans : un fer à cheval de yourtes ouvert sur la file, tous les 260 studs environ.
    file = LineString(sp)
    d, k, cercles = 250, 0, []
    while d < file.length - 60 and k < len(CLANS):
        for cote in (1, -1):
            a, b, c = file.interpolate(d), file.interpolate(d + 4), file.interpolate(d)
            L = math.dist((a.x, a.y), (b.x, b.y))
            nx, nz = -(b.y - a.y) / L * cote, (b.x - a.x) / L * cote
            r = 27 if k < 4 else 30
            g = tache(c.x + nx * (r + 5), c.y + nz * (r + 5), r, r - 3, irr=.05, n=16, graine=k + 3)
            loin = g.buffer(34)
            autres = [LineString(q["axe"]).buffer(q["largeur"] / 2 + 2) for n, q in v.rues.items() if n != "La Longue File"] + [f.buffer(4) for f in v.formes] + [c_["_p"] for c_ in v.perspectives] + [q.buffer(30) for q in cercles]
            if not any(loin.intersects(q) for q in autres) and loin.intersection(file.buffer(9)).area < 1900 and not v._eau_dans(loin) and loin.centroid.x > -15440:
                nom, vedette = CLANS[k]
                v.places_en_plus(nom, g)
                cercles.append(g)
                v.obstacle(LineString([(c.x, c.y), (c.x + nx * r, c.y + nz * r)]).buffer(12))
                k += 1
                d += 215
                break
        else:
            d += 25
    for i, g in enumerate(cercles):
        nom, vedette = CLANS[i]
        p = g.centroid
        proche = file.interpolate(file.project(p))
        ux, uz = p.x - proche.x, p.y - proche.y
        L = math.hypot(ux, uz)
        try:
            U("selvent_yourte_chef", p.x + ux / L * 54, p.y + uz / L * 54, vers=(p.x, p.y), raison="au fond du cercle, face à l'entrée", titre="Chef, " + nom, recherche=26, marge=2)
            v.lots[-1].pop("unique", None)
        except ValueError:
            pass
        v.couronner(nom, v.assortiment(YOURTES, 7, [vedette], nom), ecart=(3, 9), retrait=(2, 5), doublon=84, tourne=8, marge=2, essais=8)

    # La course sort de la spirale et fait le tour du camp.
    # Le long de la file : chariots pas encore dételés, tentes de passage, enclos entre deux tours.
    ville = Point(MX, MZ).buffer(640).intersection(Polygon([(-15640, 11100), (-14200, 11100), (-14200, 12600), (-15460, 12600)]))
    for r in ("La Longue File", "Entrée du Rond"):
        v.border([r], {**v.assortiment(YOURTES, 11, ["selvent_chariot_maison"], "file"), "selvent_enclos_clan": .9}, ecart=(5, 16), retrait=(3, 9), tourne=14, forme=ville, doublon=98, essais=9, quartier="La Longue File")
    v.border(["Route des Caravanes"], {"selvent_chariot_maison": 3, "selvent_chariot_yourte": 2, "selvent_tente_perches": 1, "selvent_enclos_clan": 1, "selvent_sechoir_viande": 1}, ecart=(8, 26), retrait=(3, 8), tourne=10,
             forme=Point(MX, MZ).buffer(690), doublon=88, essais=5, quartier="Les Dételés")
    v.border(["Route du Sel", "Piste du Sel brûlé", "Chemin de l'Eau"], v.assortiment(YOURTES, 10, graine="r"), ecart=(6, 20), retrait=(3, 9), tourne=14, forme=ville, doublon=92, essais=9, quartier="Les Bords")
    return finir(v, ville, rive)


def finir(v, ville, rive):
    # La Course des Mille : départ au mât, la spirale à l'envers, puis le grand tour ; l'arrivée est dans la rivière.
    arc = []
    for i in range(0, 101):
        a = math.radians(203 + 300 * i / 100)
        r = 672 + 26 * math.sin(3.1 * a) + 60 * max(0, math.cos(a + .75))
        x, z = MX + r * math.cos(a), MZ + r * math.sin(a)
        if math.hypot(x - MX, z - MZ) > 0 and x > rive.get(round(z / 10) * 10, -15900) - 45:
            arc.append((x, z))
    course = LineString(arc).buffer(13, cap_style=2).difference(unary_union([f.buffer(4) for f in v.formes]))
    course = max(getattr(course, "geoms", [course]), key=lambda g: g.area)
    v.zone("Course des Mille", "piste", course, note="terre battue, jalons à rubans tous les 40 studs ; 2 900 studs, ou 4 500 depuis le mât par la Longue File")
    # Les anciens camps : la même spirale, effacée, un peu plus loin.
    for nom, cx, cz, r0, t, a in (("Camp de l'an dernier", -14620, 12590, 40, 1.7, 30), ("Camp d'avant", -15190, 12640, 30, 1.2, 200)):
        q = LineString(spirale(cx, cz, r0, 70, t, math.radians(a), n=24, onde=4)).buffer(6).simplify(1.5)
        q = q.difference(course.buffer(5)).difference(v.voirie.buffer(6)).difference(unary_union([f.buffer(5) for f in v.formes]))
        for i, g in enumerate(sorted(getattr(q, "geoms", [q]), key=lambda s: -s.area)):
            if g.area > 500 and not v._eau_dans(g):
                v.zone(nom if i == 0 else "", "trace", Polygon(g.exterior), note="herbe plus claire, pierres de foyer, trous de piquets")
        for i in range(9):
            w = 2 * math.pi * i / 9 + .3
            x, z = cx + (r0 + 100) * math.cos(w), cz + (r0 + 95) * math.sin(w)
            c = Point(x, z).buffer(13)
            if not v._eau_dans(c) and c.distance(v.voirie) > 6 and c.distance(course) > 3 and not any(c.intersects(f) for f in v.formes):
                v.zone("", "trace", c, note="rond d'une yourte absente")

    dehors = Polygon([(-15800, 10900), (-14000, 10900), (-14000, 12900), (-15800, 12900)]).difference(Point(MX, MZ).buffer(600))
    v.semer(dehors, {"acacia_parasol_a": 3, "acacia_parasol_d": 1}, pas=120, tronc=18)
    v.semer(Polygon([(-15560, 11980), (-15430, 11980), (-15360, 12900), (-15520, 12900)]), {"Arbre_saule_tetard_02": 1}, pas=60, tronc=10)

    v.eclairer(["La Longue File"], 95)
    v.eclairer(["Route des Caravanes", "Route du Sel", "Piste du Sel brûlé"], 130)
    for nom, _ in CLANS:
        if nom in v.places:
            c = v.places[nom].centroid
            v.point("lumiere", c.x, c.y, "feu de clan")
    v.pnj("forge_de_la_khane", "Khane Ouldane", "maître du cinquième feu", "jour à la forge, soir au feu")
    v.pnj("haras_bairek", "Dresseur Baïrek", "montures, écurie du passeur", "aube et jour")
    v.pnj("tente_des_contes", "Conteuse Soliya", "contes et bruits qui courent", "soir")
    v.pnj("auberge_des_essieux", "aubergiste", "tableau de contrats", "toujours")
    v.pnj("marche_sous_la_voile", "marchande de selles", "marché, coffre", "jour")
    v.pnj("yourte_blanche", "guérisseur", "soins", "toujours")
    v.pnj("tour_de_guet_pliante", "sonneur de corne", "garde", "jour et nuit")
    v.pnj("puits_a_sec", "enfants aux seaux", "ils attendent quand même", "matin")
    v.histoire("tour_de_guet_pliante", "c4_01 La ville qui marche", "les deux derniers tours de la file qui s'enroule", 14, 10)
    v.histoire("puits_a_sec", "c4_01 Le puits", "trois encoches sur la pierre", 12, 8)
    v.histoire("forge_de_la_khane", "c4_02 Le feu du vent", "lever les voiles au bon moment", 14, 12)
    v.histoire("haras_bairek", "c4_03 Un cheval sans nom", "rond de dressage", 16, 14)
    v.histoire((MX - 46, MZ + 40), "c4_05 L'eau revient", "la danse, autour du mât")
    v.histoire("yourte_du_serment", "c4_07 Le serment", "devant tout le clan", 14, 0)
    v.repere_local("mat_des_rubans")
    v.repere_local("forge_de_la_khane")
    v.point("arrivee", *v.devant("haras_bairek", 14, 14), "arrivée du passeur")
    v.arrivee = {"x": -15045, "z": 11082, "par": "Route des Caravanes, depuis Auréval"}
    v.infos["ouvrages"] = [{"nom": "Course des Mille", "genre": "piste jalonnée de rubans", "largeur": 26, "note": "départ au mât ; zone `piste` du plan ; l'arrivée se fait dans l'eau"},
                           {"nom": "Brise-vent", "genre": "panneaux de feutre sur perches", "largeur": 6, "note": "à poser à l'ouest de chaque feu de clan, courbés, 60 studs de long et 16 de haut ; modèle à fabriquer"},
                           {"nom": "Escalier de l'Eau", "genre": "descente à la rivière", "largeur": 12, "note": "au bout du Chemin de l'Eau : on y mène les bêtes, l'eau est trop salée pour les gens"}]
    v.infos.update({
        "calage": "un plancher de voyage sur cales, jamais de pierre",
        "sous_titre": "La caravane enroulée autour de son mât : la ville se défait en un matin",
        "croquis": {"x": MX - 72, "z": MZ + 52, "cap": 47, "haut": 58, "titre": "Depuis le Rond du Serment, vers le mât et la colline de la Khane"},
        "formes": {"mat_des_rubans": {"forme": [(-1.6, 0), (-.05, .88), (-.05, 1), (.05, 1), (.05, .88), (1.6, 0), (.09, .72), (.11, 0), (-.11, 0), (-.09, .72)]}},
        "couleurs": {"sol": ["#c9b272", "#d3b071", "#cf9f61", "#b98a55"], "eau": "#7a9690", "rive": "#5d4a35", "ciel": ["#7fa9bf", "#f1ddb8"],
                     "murs": ["#d9c6a2", "#c98b4a", "#b89a74", "#8d6f52"], "toits": ["#e3d3b2", "#c7a273", "#a5714a", "#7a5a43"]},
        "cadre": [-15740, 11020, -14210, 12790]})
    v.textes = {
        "pourquoi": "Un puits profond, une herbe rase, une colline pour couper le vent : le camp s'est posé ici il y a trois saisons, et depuis le puits est à sec. La rivière coule tout près, mais elle vient des salines : les bêtes la boivent, pas les enfants. La ville attend de savoir si elle repart.",
        "arrivee": "On voit le mât de très loin, puis les rubans qui bougent, puis seulement les tentes. La Route des Caravanes coupe la file trois fois : à chaque passage, les toits sont plus serrés et les feux plus vieux. La corne sonne deux coups depuis la tour pliante.",
        "place": "Le Rond du Serment est une aire d'herbe battue autour du mât, sans un seul pavé. À la **Course des Mille**, les cavaliers partent du mât, remontent la file à l'envers entre deux haies de familles, sortent dans la plaine et finissent dans la rivière.",
        "quartiers": ["**La Longue File** : une seule rue, qui tourne deux fois et demie. Près du mât, les vieux clans ; au bout, les derniers arrivés, qui n'ont pas dételé.",
                      "**Les cercles de clan** : un fer à cheval de yourtes ouvert sur la file, la yourte du chef au fond, un feu au milieu. Chaque clan a son métier et sa bande de couleur.",
                      "**Les Dételés**, le long de la route du nord : chariots-maisons, bêtes à la corde.",
                      "**La colline de la Khane**, tout au bout : la forge, trois voiles, et la vue sur tout le monde."],
        "matieres": "Feutre écru, laine noire, cuir, cordes, bois peint sur roues. Aucun mur de pierre, aucune fondation : tout se plie ou roule. Le seul rouge vif est celui des rubans.",
        "porte_fermee": "Le chariot cousu. Sa toile n'a plus d'ouverture, on refait les coutures chaque année, et il part toujours le dernier. Personne ne dit ce qu'on y transporte ; les chevaux le tirent sans effort.",
        "histoire": ["`c4_01` : l'arrivée par la file, puis le puits à sec.", "`c4_02` : la forge du vent, au bout de la spirale.", "`c4_03` : le rond de dressage de Baïrek, côté rivière.",
                     "`c4_05` : la danse autour du mât.", "`c4_07` : le serment, dans la grande yourte, face au Rond."],
        "lumieres": "Des feux au sol, pas de lanternes hautes : un par clan, plus une lampe tous les 95 studs sur la file. La nuit, vue de la colline, la ville dessine sa spirale."}
    return v
