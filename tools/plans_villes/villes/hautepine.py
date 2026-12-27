"""Hautépine : pas de rues bordées, mais un chapelet de clairières sous de très grands arbres, reliées par des passerelles."""
import math

from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union

from moteur import Ville, lisser, polygone, tache, troncon

# nom : largeur, profondeur, hauteur, priorité, description
MAISONS = {
    "hautepine_maison_racines": (36, 32, 38, "P1", "Maison prise dans les racines d'un arbre tombé : le tronc fait le faîte, porte entre deux racines"),
    "hautepine_maison_bucheron": (34, 28, 36, "P1", "Rondins, large auvent, tas de bois contre le mur, scie accrochée"),
    "hautepine_maison_bardeaux": (24, 28, 54, "P1", "Étroite et haute, toute en bardeaux gris-vert, fenêtre ronde sous le faîte"),
    "hautepine_maison_pilotis": (32, 26, 40, "P1", "Posée à 6 studs du sol, escalier de bois, plancher au niveau des passerelles"),
    "hautepine_maison_double": (44, 26, 38, "P1", "Deux logis sous un même toit cassé, deux portes, un seul perron"),
    "hautepine_maison_charbonnier": (30, 26, 30, "P1", "Basse, murs noircis, toit de mottes et de mousse, appentis à sacs"),
    "hautepine_maison_archer": (32, 26, 40, "P2", "Galerie à l'étage où sèchent des arcs, cible peinte sur le pignon"),
    "hautepine_maison_tonnelier": (36, 28, 36, "P2", "Façade ouverte en atelier, cercles et douves pendus à l'auvent"),
    "hautepine_maison_cordiere": (28, 26, 42, "P2", "Longue poutre sortie du pignon, cordes de liber qui en tombent"),
    "hautepine_maison_miel": (30, 28, 34, "P2", "Ruches de paille dans les niches du mur sud, toit à deux croupes"),
    "hautepine_maison_balcon": (34, 26, 48, "P2", "Balcon sur les trois côtés, garde-corps en branches tordues"),
    "hautepine_maison_apprentis": (56, 26, 34, "P2", "Dortoir long à six lucarnes, trois portes, banc continu"),
    "hautepine_maison_tanneur": (38, 30, 34, "P2", "Cadres à peaux contre le mur, cuves sous un auvent"),
    "hautepine_maison_cueilleuse": (26, 24, 34, "P2", "Petite, couverte de fougères sèches et de paniers"),
    "hautepine_maison_tronc": (26, 26, 46, "P3", "Creusée dans un tronc debout, toit rond de bardeaux"),
    "hautepine_maison_trois_toits": (44, 34, 44, "P3", "Trois petits toits qui montent en escalier autour d'une cheminée"),
    "hautepine_maison_vannier": (28, 24, 32, "P3", "Murs d'osier tressé et de torchis, porche en berceau"),
    "hautepine_maison_conteuse": (30, 30, 40, "P3", "Presque ronde, foyer au centre, banc tout autour"),
    "hautepine_maison_veilleur": (24, 24, 58, "P3", "Tour-logis de guetteur, lanterne verte au sommet"),
    "hautepine_maison_fougeres": (34, 28, 32, "P3", "Toit vert qui descend jusqu'au sol d'un côté"),
    "hautepine_fumoir": (18, 16, 26, "P2", "Fumoir à gibier, trois sorties de fumée"),
    "hautepine_remise": (22, 16, 18, "P2", "Remise à bois ouverte, mousse sur le toit"),
    "hautepine_etable": (40, 26, 28, "P2", "Étable à mules, foin sous le toit"),
}
POIDS = {"hautepine_maison_racines": .7, "hautepine_maison_tronc": .7, "hautepine_maison_veilleur": .5, "hautepine_maison_apprentis": .5,
         "hautepine_fumoir": .9, "hautepine_remise": 1.3, "hautepine_etable": .7}


def palette(*metiers):
    """Toutes les maisons, avec trois fois plus de celles du métier de la clairière."""
    return {n: POIDS.get(n, 1) * (3 if any(k in n for k in metiers) else 1) for n in MAISONS}


CLAIRIERES = {  # nom : (centre x, z, demi-axes, angle, métiers)
    "Clairière des Scieurs": (-1470, -10775, 62, 46, 70, ("bucheron", "remise", "tonnelier")),
    "Clairière des Chasseurs": (-1330, -10985, 52, 40, -20, ("archer", "fumoir", "tanneur")),
    "Clairière des Peaux": (-1290, -10560, 46, 34, 30, ("tanneur", "cordiere", "vannier")),
    "Clairière des Archers": (-745, -10940, 56, 36, -35, ("archer", "cordiere", "balcon")),
    "Clairière des Ruches": (-760, -10590, 44, 38, 10, ("miel", "cueilleuse", "fougeres")),
    "Clairière du Charbon": (-1080, -11180, 46, 32, 15, ("charbonnier", "remise", "racines")),
    "Clairière des Conteuses": (-1010, -10480, 38, 30, 60, ("conteuse", "trois_toits", "vannier")),
    "Clairière des Dix": (-500, -10760, 34, 28, 0, ("double", "pilotis")),
}


def dessiner():
    v = Ville("hautepine", "Hautépine", 17, noms_rues=[
        "Sente des Écureuils", "Sente du Bois Mort", "Sente aux Bogues", "Sente des Geais", "Sente du Lichen", "Sente des Fougères", "Sente du Pivert",
        "Sente aux Cèpes", "Sente du Hérisson", "Sente des Copeaux", "Sente de la Résine", "Sente du Loir", "Sente des Aiguilles", "Sente du Houx",
        "Sente de l'Aubier", "Sente du Gland", "Sente des Lucioles", "Sente du Sureau", "Sente de la Hulotte", "Sente du Lierre", "Sente des Faînes",
        "Sente du Chevreuil", "Sente de l'Écorce", "Sente du Merle", "Sente du Terrier", "Sente des Baies", "Sente du Faucon", "Sente du Genêt",
        "Sente des Mousserons", "Sente du Putois", "Sente des Orties", "Sente du Frêne creux", "Sente aux Myrtilles", "Sente de la Martre", "Sente du Champignon",
        "Sente des Ronces", "Sente du Hibou", "Sente de la Bruyère", "Sente du Marcassin", "Sente du Campagnol", "Sente du Tilleul", "Sente du Sabot perdu"], flane=.62)
    v.fourchette = (250, 400)
    v.teintes = {"Wood": [[96, 84, 66], [84, 90, 70], [112, 94, 70], [74, 78, 66]], "Roof": [[86, 104, 72], [104, 112, 78], [98, 88, 70], [74, 92, 78]]}
    for n, (a, b, h, pr, t) in MAISONS.items():
        v.proposer(n, a, b, h, "maison" if "maison" in n else "dépendance", t, pr)
    P = v.proposer
    P("hautepine_grand_arbre_a", 44, 44, 96, "arbre géant", "Chêne de futaie, tronc nu de 10 de large jusqu'à 45 studs, couronne plate ; on marche dessous", "P1")
    P("hautepine_grand_arbre_b", 38, 38, 112, "arbre géant", "Sapin géant à écorce rouge, branches tombantes chargées de lichen", "P1")
    P("hautepine_grand_arbre_c", 36, 36, 74, "arbre géant", "Hêtre tordu à deux troncs, couronne claire qui laisse passer la brume", "P2")
    P("vieux_chene_hautepine", 46, 46, 128, "repère, arbre de la place", "Le chêne que Maëlis ne veut plus couper : tronc de 26 de large, coup de hache ancien, rubans et lanternes, branches à partir de 40 studs", "P1")
    P("forge_seve", 44, 36, 42, "forge", "Forge du feu vert : bain de sève au milieu, cheminée de pierre, bûches de bois-cerf", "P1", visitable=True)
    P("halle_aux_bois", 66, 38, 42, "halle et marché, coffre de ville", "Halle ouverte sur douze troncs entiers, balance à planches, guichet du coffre au fond", "P1", visitable=True)
    P("ecurie_brume", 56, 36, 34, "écurie du passeur", "Écurie longue, attelage couvert, cloche à main pour partir dans la brume", "P1", visitable=True)
    P("hospice_mousses", 46, 34, 40, "guérisseuse", "Maison de soins couverte de mousse, serre d'herbes d'ombre contre le mur sud", "P2", visitable=True)
    P("poste_forestiers", 34, 28, 56, "poste de garde", "Tour de guet carrée et corps de garde, râteliers d'arcs, avis de disparition cloués", "P1", visitable=True)
    P("maison_des_dix_lits", 54, 30, 38, "porte fermée qui intrigue", "Dortoir de rondins à dix fenêtres étroites ; dix paires de sabots alignées dehors ; porte barrée d'un ruban", "P1")
    P("porte_hautepine", 46, 18, 44, "porte de la ville", "Deux troncs penchés qui se rejoignent, passage de 22, cloche au milieu ; prévue au lot 4", "P1", porte=(0, 9))
    P("tribune_grande_chasse", 40, 18, 22, "fête de la Grande Chasse", "Tribune de rondins, trophées et bannières vertes", "P3")

    # Deux routes réelles : la Sylve arrive du sud dans l'axe de la Tour, le Gel repart au nord et passe la rivière.
    v.definir_place("Place du Vieux-Chêne", [(-1052, -10722), (-1014, -10712), (-976, -10722), (-950, -10760), (-946, -10810), (-968, -10850), (-1012, -10868),
                                              (-1064, -10870), (-1100, -10850), (-1112, -10802), (-1092, -10752)])
    v.ajouter_rue("Route de la Sylve", [(-1030, -10722)] + troncon("route_de_la_sylve", (-1046, -10653), 1050, sens=-1), 20, "principale", exterieure=True)
    v.ajouter_rue("Route du Gel", [(-998, -10862)] + troncon("route_du_gel", (-997, -10890), 960), 18, "principale", exterieure=True)
    v.ajouter_rue("Allée de la Grande Chasse", [(-1092, -10818), (-1180, -10872), (-1250, -10918), (-1310, -10958)], 18, "principale")
    for n, (x, z, a, b, ang, _) in CLAIRIERES.items():
        v.places_en_plus(n, tache(x, z, a, b, ang, graine=abs(x) % 97))

    # Couloirs de vue : aucun toit, aucun arbre haut.
    v.perspective("Tour de la Guilde", -3800, -5400, (-1040, -10780), 300, 30)
    v.perspective("Cime des Hérons", -3000, -12000, (-1040, -10780), 300, 30)
    v.perspective("Cathédrale", 9500, -16500, (-1090, -10800), 330, 26)

    # Bâtiments uniques
    v.unique("vieux_chene_hautepine", -1000, -10780, vers=0, raison="au milieu de la place, laissé debout : la ville a poussé autour", titre="Le Vieux Chêne", recherche=0, sur_rue=True, isole=True)
    v.unique("auberge_hautepine", -1108, -10900, vers=0, raison="en face quand on arrive du sud, derrière le chêne ; sa terrasse rejoint le clocher", service="auberge", titre="Auberge des Trois Troncs", recherche=40, marge=2)
    v.unique("halle_aux_bois", -1150, -10730, vers="place", raison="les planches arrivent de la scierie par la Rue des Grumes", service="halle", titre="Halle aux bois", recherche=90)
    v.services["coffre"] = v.services["halle"]
    v.unique("clocher_brume", -1038, -10910, vers=0, raison="au nord de la place : on l'entend de toutes les clairières quand la brume tombe", titre="Clocher à brume", recherche=40, marge=2)
    v.unique("fourreur_osvin", -905, -10800, vers="place", raison="en face du chêne, la meilleure vitrine", titre="Fourrures Osvin", recherche=90)
    v.unique("scierie_maelis", -1552, -10800, vers=90, raison="sur la berge : la roue prend l'eau du bief, les planches partent par la clairière", service="maitre", titre="Scierie de Maëlis", recherche=60)
    v.unique("pavillon_chasse", -1385, -11040, vers=(-1330, -10985), raison="au bout de l'allée, la forêt commence derrière lui", titre="Pavillon de chasse", recherche=70)
    v.rue("Rue des Grumes", [(-1096, -10776), (-1300, -10752), (-1430, -10770)], 14, "secondaire")
    v.unique("forge_seve", -940, -10705, vers="place", raison="au bord de la route : on entend le marteau avant de voir la place", service="forge", titre="Forge à la sève", recherche=80)
    v.unique("ecurie_brume", -1080, -10590, vers="rue", raison="au bord de la Route de la Sylve, avant la foule", service="ecurie", titre="Écurie de la Brume", recherche=70)
    v.unique("poste_forestiers", -1210, -10350, vers="rue", raison="tient l'entrée sud et regarde la route", service="garde", titre="Poste des forestiers", recherche=70)
    v.unique("hospice_mousses", -720, -10680, vers=(-760, -10590), raison="au calme, près des ruches et des herbes", service="hospice", titre="Maison des Mousses", recherche=90)
    v.unique("maison_des_dix_lits", -470, -10800, vers=(-500, -10760), raison="dernière clairière avant la forêt : dix lits vides", service="porte_fermee", titre="Maison des dix lits", recherche=70)
    v.unique("tribune_grande_chasse", -1300, -10925, vers=(-1330, -10985), raison="départ de la Grande Chasse", titre="Tribune de la Grande Chasse", recherche=80, isole=True)
    v.unique("porte_hautepine", -1245, -10288, vers=208, raison="la route passe entre les deux troncs", titre="Porte de la Sylve", recherche=0, sur_rue=True, isole=True)

    # Les grands bosquets restent debout : c'est eux qui tracent la ville.
    bois = [(-1210, -10650, 40, 30, 20), (-1210, -11060, 62, 42, 40), (-900, -11030, 48, 62, 10), (-880, -10660, 34, 30, 0), (-640, -10780, 44, 62, 20),
            (-1440, -10880, 44, 38, 30), (-1430, -10660, 48, 34, -20), (-905, -10500, 40, 52, 10), (-1160, -10480, 34, 44, 30), (-600, -10600, 50, 38, 0),
            (-600, -10930, 36, 44, 0), (-1230, -10790, 22, 16, 0), (-880, -10900, 26, 30, 0)]
    voies = unary_union([LineString(r["axe"]).buffer(r["largeur"] / 2 + 9) for r in v.rues.values()] + [p.buffer(8) for p in v.places.values()] + [v.place.buffer(8)]
                        + [f.buffer(12) for f in v.formes] + [c["_p"] for c in v.perspectives])
    for i, (x, z, a, b, ang) in enumerate(bois):
        g = tache(x, z, a, b, ang, graine=i + 40, irr=.2).difference(voies)
        g = max(getattr(g, "geoms", [g]), key=lambda q: q.area)
        if g.area > 700:
            v.zone("", "arbre_geant", g, ferme=True, note="arbres de 60 à 110 studs, à garder debout")
            v.obstacle(g)

    # Chemins de clairière en clairière, jamais droits : ils contournent les bosquets.
    R = v.rue
    R("Chemin des Ruches", [(-955, -10768), (-880, -10738), (-790, -10620)], 10, "secondaire", kp=.4)
    R("Chemin des Archers", [(-948, -10815), (-860, -10850), (-790, -10915)], 10, "secondaire", kp=.4)
    R("Chemin des Dix", [(-720, -10580), (-620, -10680), (-528, -10750)], 8, "ruelle", kp=.4)
    R("Chemin du Tir", [(-700, -10910), (-560, -10860), (-505, -10785)], 8, "ruelle", kp=.4)
    R("Chemin des Tanneurs", [(-1140, -10500), (-1200, -10550), (-1255, -10560)], 10, "secondaire", kp=.4)
    R("Chemin des Peaux", [(-1310, -10590), (-1360, -10680), (-1395, -10756)], 8, "ruelle", kp=.4)
    R("Chemin des Conteuses", [(-1100, -10560), (-1040, -10500)], 8, "ruelle", kp=.4)
    R("Chemin du Tilleul", [(-985, -10470), (-880, -10560), (-795, -10585)], 8, "ruelle", kp=.4)
    R("Chemin des Meules noires", [(-1000, -11100), (-1050, -11160)], 9, "ruelle", kp=.4)
    R("Chemin de Halage", [(-1490, -10735), (-1560, -10620), (-1640, -10500)], 8, "ruelle", kp=.4)
    R("Chemin des Radeaux", [(-1480, -10825), (-1470, -10950), (-1410, -11090)], 8, "ruelle", kp=.4)
    R("Chemin des Affûts", [(-1115, -11190), (-1260, -11190), (-1360, -11150), (-1410, -11090)], 9, "ruelle", kp=.4)
    R("Chemin du Gué", [(-1360, -11010), (-1440, -11060)], 8, "ruelle", kp=.4)

    # Passerelles à 6 studs : on passe au-dessus du sol mouillé sans quitter les branches.
    a, b = v.raccord("auberge_hautepine", 0), v.raccord("clocher_brume", 2)
    v.ajouter_rue("Galerie des Cloches", [a, b], 6, "passerelle", niveau=6)
    a, b = v.raccord("clocher_brume", 1), v.raccord("pavillon_chasse", 0)
    v.ajouter_rue("Passerelle des Geais", [a, *lisser([(a[0], a[1] - 12), (a[0] - 14, a[1] - 34), (-1120, -10975), (-1215, -11040), (-1290, -11085), (b[0] + 10, b[1] - 10)], 1.2, 7), b], 6, "passerelle", niveau=6)
    for r in ("Galerie des Cloches", "Passerelle des Geais"):
        v.obstacle(LineString(v.rues[r]["axe"]).buffer(8))
    est = Polygon([(-1920, -10150), (-1700, -10500), (-1560, -10780), (-1520, -10900), (-1350, -11180), (-1200, -11330), (-1010, -11480), (0, -11600), (0, -10000), (-1900, -10000)])
    ville = polygone(tache(-1060, -10790, 640, 520, 0, n=22, irr=.10, graine=7)).intersection(est)  # la rive ouest reste à la forêt
    sentes = v.tisser(ville, 96, 6, "sentier", kp=1.0, boucles=.75, nombre=34, sol="aiguilles et copeaux", prefixe="Sente")
    for n, c in CLAIRIERES.items():
        v.couronner(n, palette(*c[5]), ecart=(6, 18), doublon=105, tourne=9)
    axes = ["Rue des Grumes", "Allée de la Grande Chasse", "Route du Gel", "Route de la Sylve"] + [r for r in v.rues if r.startswith("Chemin")]
    v.border(axes, palette("bucheron", "balcon"), ecart=(6, 26), retrait=(3, 14), tourne=12, forme=ville, doublon=125)
    v.border(sentes, palette("cueilleuse", "fougeres", "tronc", "pilotis"), ecart=(6, 24), retrait=(3, 12), tourne=16, forme=ville, doublon=115, limite=330 - len(v.lots))

    v.elaguer(sentes)
    # Eau : le bief en bois prend la source sur le versant ouest et passe au-dessus de la rivière.
    s = next(l for l in v.lots if l["nom"] == "scierie_maelis")
    v.infos["ouvrages"] = [{"nom": "Bief des Hérons", "genre": "aqueduc de bois sur pieux", "largeur": 4, "eau": round(s["sol"] + 14.7, 1),
                            "axe": [[round(s["x"] - 30), round(s["z"] - 18)], [round(s["x"] - 150), round(s["z"] - 40)], [-1872, -10877]],
                            "note": "part d'une source à créer sur le versant, sol à 60, passe la rivière et arrive au chenal de la scierie (`eau` du manifeste)"},
                           {"nom": "Pont du Gel", "genre": "pont de bois couvert", "largeur": 18, "axe": [[-979, -11550], [-998, -11650]], "note": "Route du Gel ; la rivière fait 60 studs de large ici, vers (-990, -11600)"}]

    v.zone("Pré du Tir", "piste", tache(-680, -11020, 34, 58, 20, graine=4), ferme=False, note="cibles d'écorce, concours de la Grande Chasse")
    v.parcelles("Coupes replantées", tache(-1180, -10290, 190, 60, -20, graine=9), ["bosquet", "bosquet", "tourbe"], 46, 90)
    v.parcelles("Jardins d'ombre", tache(-620, -10480, 110, 60, 10, graine=5), ["potager", "verger"], 30, 60, mini=500)

    # La forêt : géants dans les bosquets gardés, chênes et pins partout ailleurs, plus serrés en s'éloignant.
    geants = {"hautepine_grand_arbre_a": 3, "hautepine_grand_arbre_b": 2, "hautepine_grand_arbre_c": 2}
    communs = {"Arbre_chataignier_01": 3, "Arbre_chataignier_02": 3, "Arbre_orme_03": 2, "Arbre_pin_noir_v2_02": 3, "Arbre_frene_01": 2, "hautepine_grand_arbre_c": 1}
    for z in [z for z in v.zones if z["genre"] == "arbre_geant"]:
        v.semer(z["_p"], geants, pas=36, tronc=14)
    v.semer(ville.buffer(-20), communs, pas=38, tronc=17)
    v.semer(Polygon([(-1950, -11600), (-150, -11600), (-150, -10000), (-1950, -10000)]).difference(ville.buffer(-20)), {**communs, "hautepine_grand_arbre_a": 2}, pas=40, tronc=17)

    v.eclairer(["Route de la Sylve", "Allée de la Grande Chasse", "Rue des Grumes", "Route du Gel"], 90)
    v.eclairer([r for r in v.rues if r.startswith("Chemin")], 120)
    v.pnj("scierie_maelis", "Maëlis", "maître du deuxième feu", "jour à la scie, soir sous le chêne", cote=10)
    v.pnj("pavillon_chasse", "Chasseuse Rédan", "contrats de chasse", "aube et nuit")
    v.pnj("fourreur_osvin", "Fourreur Osvin", "marchand", "jour")
    v.pnj("auberge_hautepine", "aubergiste", "tableau de contrats", "toujours")
    v.pnj("ecurie_brume", "passeuse", "voyages, mules et cloches", "jour")
    v.pnj("poste_forestiers", "forestier de garde", "avis de disparition", "jour et nuit")
    v.pnj("hospice_mousses", "guérisseuse", "soins, herbes d'ombre", "jour")
    v.pnj("clocher_brume", "sonneur de brume", "sonne quand la brume tombe", "nuit")
    v.pnj((-775, -10580), "apicultrice", "miel noir", "jour")
    v.pnj((-1085, -11175), "charbonniers", "meules noires", "nuit")
    v.histoire("poste_forestiers", "c1_02 Les cloches à brume", "fin de la route dans le brouillard", 10, 10)
    v.histoire("maison_des_dix_lits", "c1_03 Dix lits vides", "les dix lits et les traces vers la forêt")
    v.histoire("scierie_maelis", "c1_04 Le feu de sève", "leçon du deuxième feu, lanterne à brume", 12, -8)
    v.histoire("pavillon_chasse", "c1_05 Le cerf qu'on ne chasse pas", "départ de nuit", 12, 10)
    v.histoire("auberge_hautepine", "c1_07 La dame en blanc", "une voiture arrêtée devant l'auberge", 14, 12)
    v.repere_local("clocher_brume")
    v.repere_local("vieux_chene_hautepine", hauteur=120)
    v.point("arrivee", *v.devant("ecurie_brume", 14, 14), "arrivée du passeur")
    v.arrivee = {"x": -1245, "z": -10288, "par": "Route de la Sylve, depuis Auréval"}
    v.infos.update({
        "sous_titre": "La ville qui parle bas : huit clairières sous les grands arbres",
        "couleurs": {"sol": ["#7e9a6a", "#93a874", "#a9b283", "#b5ac86"], "eau": "#4f8a86", "rive": "#234f4c"},
        "cadre": [-1790, -11400, -340, -10130]})
    v.textes = {
        "pourquoi": "Une cuvette abritée, une rivière lente pour flotter les troncs, et les plus grands arbres des Marches. La ville vit du bois sans avoir rasé la forêt : elle s'est glissée dans les trouées laissées par les arbres tombés.",
        "arrivee": "La Route de la Sylve descend du sud, dans la brume. On entend une cloche avant de voir un toit. On passe entre les deux troncs penchés de la Porte de la Sylve, puis le poste des forestiers ; les arbres s'écartent, et le Vieux Chêne apparaît seul, couvert de lanternes vertes. Derrière lui, la façade éclairée de l'auberge et le clocher, reliés par une galerie en l'air. En se retournant, la Tour de la Guilde est pile dans l'axe de la route.",
        "place": "La Place du Vieux-Chêne n'a pas été dessinée : c'est l'ombre de l'arbre. Pas de pavés, un sol d'aiguilles et de grosses racines où l'on s'assoit. À la **Grande Chasse**, la foule remonte l'Allée jusqu'à la Clairière des Chasseurs ; le départ se donne au cor, dans l'axe de la Cime des Hérons.",
        "quartiers": ["**Scieurs**, à l'ouest : la scierie, le bief en bois au-dessus de la rivière, le bruit et l'odeur de sève.",
                      "**Chasseurs** et **Charbon**, au nord : fumoirs et meules noires. Une passerelle de 6 studs de haut va de l'auberge au pavillon de chasse par le clocher, sans toucher terre.",
                      "**Peaux** et **Conteuses**, au sud : tanneurs près de la route, veillées autour des petites maisons rondes.",
                      "**Archers** et **Ruches**, à l'est : pré de tir, miel noir, maison des soins.",
                      "**La Clairière des Dix**, tout au bout : calme, trop calme."],
        "matieres": "Rondins, bardeaux gris-vert, mousse, torchis brun. Toits très pentus, presque jusqu'au sol, aucun plâtre blanc, aucune tuile. Lumière verte des lanternes à brume, orange des foyers.",
        "porte_fermee": "La Maison des dix lits. Dix paires de sabots attendent dehors, un ruban barre la porte. Par la fenêtre, on voit des lits faits.",
        "histoire": ["`c1_02` finit au poste des forestiers.", "`c1_03` : la Clairière des Dix, d'où les traces partent vers l'est.", "`c1_04` : la leçon de Maëlis, à la scierie.",
                     "`c1_05` : départ de nuit du pavillon, par la Clairière des Chasseurs.", "`c1_07` : la voiture s'arrête devant l'auberge.",
                     "Si la cachette est dite, dix habitants reviennent dans leur clairière ; sinon, elle reste vide et les prix montent."],
        "lumieres": "Une lanterne verte tous les 90 studs sur les routes, tous les 120 sur les chemins, aucune sur les sentes : la nuit, on suit les cloches."}
    return v
