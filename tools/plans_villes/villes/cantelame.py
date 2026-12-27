"""Cantelame : une ville posée comme un cadran solaire. La tour donne l'heure, son ombre entre dans une rue différente à chaque heure."""
import math

import numpy as np
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

from moteur import Ville, polygone, tache, troncon

TX, TZ = -1478, 20478  # pied de la Tour de Midi
MAISONS = {
    "cantelame_maison_cour": (36, 36, 26, "P1", "Quatre ailes autour d'un petit bassin, porte basse, galerie à l'étage. Habillages : volets verts ; volets violets"),
    "cantelame_maison_tour": (22, 22, 46, "P1", "Quatre étages d'une seule pièce, fenêtres de plus en plus grandes en montant"),
    "cantelame_maison_double": (42, 26, 28, "P1", "Deux familles, un arc de passage entre elles, escalier commun vers la terrasse"),
    "cantelame_maison_terrasse": (28, 26, 22, "P1", "Basse, terrasse meublée : tapis, jarres, linge, claies de dattes"),
    "cantelame_maison_moucharabieh": (26, 26, 34, "P1", "Grande loge de bois ajouré au-dessus de la ruelle, elle filtre la lumière"),
    "cantelame_maison_verrier": (32, 28, 32, "P1", "Coupole de verre turquoise, four dans la cour, tessons scellés dans le mur"),
    "cantelame_maison_graveur": (26, 24, 26, "P1", "Façade couverte de lignes gravées, établi sous l'arc, aucune ligne lisible en entier"),
    "cantelame_maison_badgir": (28, 28, 48, "P2", "Tour à vent à quatre bouches, chambre fraîche dessous"),
    "cantelame_maison_arcade": (36, 26, 30, "P2", "Trois arcs sur rue, boutique dedans, chambre au-dessus"),
    "cantelame_maison_angle": (30, 30, 28, "P2", "Coin arrondi, usé par les chameaux ; se pose aux carrefours"),
    "cantelame_maison_colombier": (24, 24, 42, "P2", "Haut de tour percé de trois cents trous à pigeons"),
    "cantelame_maison_porteur": (24, 24, 20, "P2", "Maison de porteur d'eau : outres pendues, perche, dalle mouillée"),
    "cantelame_maison_ecrasee": (32, 28, 18, "P3", "Moitié sous le sable ; on entre par ce qui était la fenêtre"),
    "cantelame_maison_marchand": (34, 32, 36, "P3", "Portail de cèdre, cour pavée de verre, deux étages de galeries"),
    "cantelame_echoppe": (18, 16, 16, "P1", "Échoppe d'une pièce, rideau épais. Habillages : lentilles ; encres et poinçons ; dattes ; sabliers"),
}
PALETTE = {n: {"cantelame_echoppe": 1.4, "cantelame_maison_ecrasee": .6, "cantelame_maison_marchand": .6, "cantelame_maison_cour": .8}.get(n, 1) for n in MAISONS}
HEURES = [  # nom de rue, cap de l'ombre, longueur, largeur
    ("Rue de l'Aube", 268, 470, 10), ("Rue du Lait", 291, 430, 9), ("Rue des Porteurs", 336, 235, 9), ("Rue de Midi", 2, 262, 14),
    ("Rue de la Sieste", 40, 330, 14), ("Rue des Lampes", 66, 400, 9), ("Rue du Soir", 92, 420, 10)]


def vers(cap, d, x=TX, z=TZ):
    a = math.radians(cap)
    return x + d * math.sin(a), z - d * math.cos(a)


def dessiner():
    v = Ville("cantelame", "Cantelame", 73, maille=16, flane=.5, noms_rues=[
        "Ruelle du Sable fin", "Ruelle de la Loupe", "Ruelle des Dattes", "Ruelle du Poinçon", "Ruelle sans Soleil", "Ruelle de l'Outre", "Ruelle des Sabliers", "Ruelle du Chat gravé",
        "Ruelle des Mots perdus", "Ruelle de la Natte", "Ruelle du Rideau", "Ruelle des Pigeons", "Ruelle du Sel", "Ruelle du Verre bleu", "Ruelle de l'Aveu", "Ruelle du Thé",
        "Ruelle aux Marches", "Ruelle du Puits bouché", "Ruelle de la Cendre", "Ruelle du Conteur", "Ruelle des Jarres", "Ruelle du Scorpion", "Ruelle du Vent", "Ruelle de la Lentille",
        "Ruelle du Cèdre", "Ruelle de la Dernière Marche", "Ruelle du Fennec", "Ruelle du Tapis", "Ruelle des Clous", "Ruelle du Miel", "Ruelle de l'Encoche", "Ruelle du Silence",
        "Ruelle aux Lézards", "Ruelle de l'Ardoise", "Ruelle du Safran", "Ruelle du Grain", "Ruelle de la Clé", "Ruelle du Bol", "Ruelle du Fil", "Ruelle de la Braise",
        *("Ruelle " + n for n in ("du Coussin", "des Deux Sœurs", "du Gecko", "de la Gourde", "du Henné", "du Tambourin", "des Noyaux", "de l'Écharpe", "du Peigne", "du Pain plat", "de la Mule", "du Plafond bas",
                                  "des Bracelets", "du Cumin", "de l'Orage", "du Vieux Gond", "de la Chouette", "des Amandes", "du Marteau de verre", "du Rire", "de la Sandale", "du Voile", "des Craies", "du Tamis",
                                  "de l'Ambre", "du Bourricot", "de la Virgule", "des Trois Chats", "du Réchaud", "de la Paume", "du Couteau rond", "des Lettres", "du Repos", "de la Marche usée"))])
    v.fourchette = (250, 400)
    v.teintes = {"Plaster": [[227, 193, 136], [214, 176, 122], [236, 208, 160], [206, 160, 112]], "Trim": [[127, 196, 192], [110, 88, 114], [160, 96, 64]]}
    for n, (a, b, h, pr, t) in MAISONS.items():
        v.proposer(n, a, b, h, "maison" if "maison" in n else "échoppe", t, pr, mitoyen=True)
    P = v.proposer
    P("tour_de_midi", 34, 34, 168, "repère, aiguille du cadran", "Tour carrée qui s'amincit, lame de cuivre au sommet, lentille de verre qui jette un point de lumière au sol ; escalier intérieur, balcon à 120", "P1", visitable=True)
    P("atelier_mina", 56, 44, 40, "maison du maître, sixième feu", "Atelier de l'archiviste Mina : four à sable à gueule de verre, tables de gravure, murs de tablettes de cuivre", "P1", visitable=True)
    P("caravanserail_cantelame", 80, 60, 32, "auberge et tableau de contrats", "Cour carrée à deux étages de galeries, bassin au milieu, grande porte pour les bêtes", "P1", visitable=True)
    P("souk_des_lentilles", 74, 40, 28, "halle et marché, coffre de ville", "Halle à sept petites coupoles de verre, une couleur par allée, coffre dans la salle du fond", "P1", visitable=True)
    P("forge_cantelame", 38, 34, 30, "forge", "Forge enterrée d'un demi-étage pour garder le frais, cheminée double", "P1", visitable=True)
    P("parc_des_dromadaires", 66, 44, 22, "écurie du passeur", "Enclos couvert de palmes, abreuvoir long, selles hautes sur le mur", "P1", visitable=True)
    P("maison_des_ombres", 44, 38, 30, "guérisseuse", "Maison de soins où il fait toujours nuit : on y soigne les yeux et la soif", "P2", visitable=True)
    P("porte_du_pont", 46, 24, 44, "porte de la ville, poste de garde", "Porte à deux tours, passage de 18, chaîne pour le péage d'eau", "P1", porte=(0, 12), visitable=True)
    P("porte_des_dunes", 40, 22, 38, "porte de la ville", "Porte à moitié ensablée, un battant coincé ouvert", "P2", porte=(0, 11))
    P("citerne_aux_marches", 62, 52, 16, "eau, histoire", "Grand bassin élevé : douze studs de marches pour monter, quatorze marches pour redescendre vers l'eau. Les plus basses sont neuves : elles étaient sous l'eau", "P1")
    P("comptoir_de_l_eau", 40, 32, 34, "négociant Sef Alir", "Façade étroite et riche, balance à eau, outres scellées de cire", "P2", visitable=True)
    P("maison_de_la_huitieme_heure", 30, 26, 38, "porte fermée qui intrigue", "Façade sans fenêtre. Au-dessus de la porte, une huitième heure est gravée ; il n'y a que sept rues", "P1")

    # La place : un demi-cadran au pied de la tour, tourné vers le nord et vers l'eau.
    cadran = Polygon([vers(c, r) for c, r in ((262, 96), (280, 104), (300, 100), (320, 108), (342, 102), (2, 110), (22, 103), (44, 107), (66, 98), (86, 102), (98, 90), (118, 44), (180, 34), (242, 44))])
    v.terrasser(cadran, 42, 26, "Sol du cadran, à plat : on déblaie 4 studs au sud, on remblaie 3 studs au nord.")
    v.definir_place("Place du Cadran", cadran)
    v.unique("tour_de_midi", TX, TZ, vers=2, raison="aiguille du cadran, en haut de la pente : on la voit depuis les dunes et depuis le pont", titre="Tour de Midi", recherche=0, sur_rue=True, isole=True)

    # Routes figées, puis les rues des heures.
    midi = troncon("route_du_midi", (-1520, 20289), 900, sens=-1)
    v.ajouter_rue("Route du Midi", midi, 12, "secondaire", exterieure=True)
    v.ajouter_rue("Piste du Mirage", troncon("piste_du_mirage", (-1523, 20287), 1000), 10, "secondaire", exterieure=True)
    for i, (nom, cap, L, larg) in enumerate(HEURES):
        pts = [vers(cap, 92)]
        for k in range(1, 6):
            pts.append(vers(cap + (0 if nom == "Rue de la Sieste" else 5.5) * math.sin(k * 1.9 + i * 2.3) * (k < 5), 92 + (L - 92) * k / 5))
        v.rue(nom, pts, larg, "secondaire" if larg > 9 else "ruelle", libre=True, sigma=1.2, sol="dalles claires, un trait de cuivre au milieu")
    v.rue("Rue des Dunes", [vers(180, 24), vers(196, 120), vers(186, 230)], 10, "secondaire", libre=True)

    berge = [(-2010, 20330), (-1860, 20268), (-1740, 20218), (-1640, 20152), (-1530, 20082), (-1420, 20012), (-1310, 19965), (-1205, 19980)]
    murs = Polygon(berge + [(-1085, 20090), (-1010, 20230), (-985, 20400), (-1010, 20560), (-1090, 20690), (-1230, 20765), (-1400, 20790), (-1580, 20770), (-1740, 20710), (-1880, 20620), (-1980, 20490)])
    murs = murs.buffer(-20).buffer(20)
    v.perspective("Mont Ardent", 11000, 5250, vers(40, 70), 330, 24, evase=.03)

    U = v.unique
    U("porte_du_pont", -1662, 20200, vers=330, raison="au bout du pont figé : on paie l'eau avant d'entrer", service="garde", titre="Porte du Pont", recherche=36, sur_rue=True, isole=True, denivele=10)
    U("citerne_aux_marches", -1500, 20180, vers="rue", raison="au bout de la Rue de Midi, là où l'ombre s'arrête le jour le plus long", titre="Citerne aux Marches", recherche=90)
    U("souk_des_lentilles", -1590, 20400, vers="place", raison="les porteurs arrivent du pont, les coupoles éclairent la place le soir", service="halle", titre="Souk des Lentilles", recherche=100, assise=11)
    v.services["coffre"] = v.services["halle"]
    U("caravanserail_cantelame", -1600, 20270, vers="rue", raison="première grande porte après le pont, assez large pour les bêtes", service="auberge", titre="Caravansérail des Trois Soifs", recherche=120, assise=11)
    U("atelier_mina", -1358, 20520, vers="place", raison="au bord du cadran, côté du soir : le verre refroidit à l'ombre de la tour", service="maitre", titre="Atelier de Mina", recherche=100, assise=14)
    U("comptoir_de_l_eau", -1450, 20340, vers="rue", raison="sur la Rue de Midi, entre la citerne et la place", titre="Comptoir de l'Eau", recherche=110, assise=11)
    U("forge_cantelame", -1330, 20300, vers="rue", raison="près de la piste, sous le vent des maisons", service="forge", titre="Forge du Demi-Jour", recherche=110, assise=11)
    U("parc_des_dromadaires", -1290, 20110, vers="rue", raison="à la sortie de la Piste du Mirage, près de l'eau", service="ecurie", titre="Parc des dromadaires", recherche=110, assise=11)
    U("maison_des_ombres", -1700, 20420, vers="rue", raison="rue étroite, jamais de soleil", service="hospice", titre="Maison des Ombres", recherche=120, assise=11)
    U("porte_des_dunes", -1500, 20770, vers=186, raison="elle regarde les dunes ; plus personne ne la ferme", titre="Porte des Dunes", recherche=40, sur_rue=True, isole=True, denivele=12)
    v.rue("Ruelle de la Huitième Heure", [vers(128, 36), vers(126, 120), vers(122, 175)], 6, "ruelle", libre=True)
    x8, z8 = vers(121, 196)
    U("maison_de_la_huitieme_heure", x8, z8, vers=(vers(122, 160)), raison="au bout du seul trait du cadran que l'ombre ne touche jamais", service="porte_fermee", titre="La Huitième Heure", recherche=40, denivele=10)

    ville = murs.buffer(-16).difference(cadran.buffer(4))
    noms = ["Cour du Citronnier", "Cour des Sept Seaux", "Cour du Bassin fendu", "Cour des Tisserands", "Cour de la Lune", "Cour des Orphelins", "Cour du Figuier", "Cour des Poissons gravés",
            "Cour du Muet", "Cour de l'Eau basse", "Cour des Hirondelles", "Cour du Safran", "Cour des Jarres", "Cour du Vieux Four", "Cour des Aveux", "Cour du Colombier"]
    simples = {n: p for n, p in PALETTE.items() if n not in ("cantelame_maison_cour", "cantelame_maison_marchand", "cantelame_echoppe", "cantelame_maison_double")}

    def garnir(liste, rayon, **k):
        """Les cours d'abord, les ruelles ensuite : elles passent où les cours les laissent passer."""
        faites = v.cours(liste, ville, rayon, sol="galets", libre=30, **k)
        for c in faites:
            v.couronner(c, v.assortiment(simples, 8, graine=c), ecart=(0, 1), retrait=(.3, 1.2), doublon=84, tourne=3, marge=.4, essais=9, denivele=9)
            q = v.places[c].centroid
            v.point("bassin", q.x, q.y, "bassin de cour, niveau bas")
            v.obstacle(v.places[c].buffer(33))
        return faites
    n = len(garnir(noms, 19, recul=84, ecart=118))
    ruelles = v.tisser(ville, 54, 6, "ruelle", kp=1.0, boucles=.6, nombre=95, sol="terre battue, voiles tendues entre les terrasses", prefixe="Ruelle")
    garnir(noms[n:], 15, ecart=90)
    v.obstacle(murs.exterior.buffer(9))
    grandes = [h[0] for h in HEURES] + ["Route du Midi", "Piste du Mirage", "Rue des Dunes", "Ruelle de la Huitième Heure"]
    for r in grandes + ruelles:
        v.border([r], v.assortiment(PALETTE, 10, ["cantelame_echoppe"] if r in ("Rue de Midi", "Rue des Porteurs") else (), graine=r), ecart=(0, 3), retrait=(1.2, 2.4), tourne=3, marge=.8, forme=ville, doublon=104, essais=12, denivele=9,
                 quartier=quartier_de(r))
    v.elaguer(ruelles)

    # Rempart : fermé au sud et à l'ouest contre le sable, absent côté rivière.
    ligne = LineString(murs.exterior.coords)
    mur = ligne.buffer(4.5).difference(unary_union([v.voirie.buffer(4)] + [f.buffer(1.5) for f in v.formes] + [LineString(berge).buffer(26)]))
    for i, g in enumerate(sorted(getattr(mur, "geoms", [mur]), key=lambda q: -q.area)):
        if g.area > 220:
            v.zone("", "rempart", Polygon(g.exterior), ferme=True, note="mur de 18 de haut, chemin de ronde de 7, sable appuyé dehors jusqu'à mi-hauteur au sud")
    return finir(v, murs, ville)


def quartier_de(r):
    return {"Rue de l'Aube": "Quartier de l'Aube", "Rue du Lait": "Quartier de l'Aube", "Rue des Porteurs": "Les Porteurs", "Rue de Midi": "Les Porteurs", "Route du Midi": "Les Porteurs",
            "Rue de la Sieste": "Quartier des Verriers", "Piste du Mirage": "Quartier des Verriers", "Rue des Lampes": "Quartier du Soir", "Rue du Soir": "Quartier du Soir",
            "Rue des Dunes": "La Ville Haute"}.get(r)


def finir(v, murs, ville):
    v.combler(ville, "clos", "cour murée de 9 de haut, une porte basse côté maison, palmier ou citronnier dedans")
    v.zone("", "dalle", murs.buffer(-5), note="sol de la ville : terre claire battue, dalles aux carrefours")
    v.zones.insert(0, v.zones.pop())
    # Dehors : la palmeraie au bord de l'oued, puis les dunes.
    autour = Polygon([(-2400, 19700), (-600, 19700), (-600, 21050), (-2400, 21050)])
    X = np.arange(-2300, -650, 25)
    rives = []
    for x in X:
        zs = [z for z in range(19600, 20500, 10) if v.R.mouille(np.array([x]), np.array([z]))[0]]
        if zs:
            rives.append((float(x), float(min(zs)), float(max(zs))))
    nord = Polygon([(x, a - 10) for x, a, b in rives] + [(x, a - 95) for x, a, b in rives[::-1]])
    sud = Polygon([(x, b + 8) for x, a, b in rives] + [(x, b + 62) for x, a, b in rives[::-1]]).difference(murs.buffer(-14))
    v.parcelles("Jardins de l'Oued", max(getattr(nord.buffer(0), "geoms", [nord.buffer(0)]), key=lambda g: g.area), ["potager", "verger", "potager", "lin"], 26, 62, mini=450)
    for i, g in enumerate(sorted(getattr(sud.buffer(0), "geoms", [sud.buffer(0)]), key=lambda q: -q.area)[:4]):
        v.semer(g, {"palmier_droit": 3, "palmier_penche": 2, "palmier_bouquet": 1}, pas=24, tronc=7)
    v.semer(nord.buffer(0), {"palmier_droit": 3, "palmier_penche": 2, "palmier_bouquet": 1}, pas=40, tronc=7)
    v.semer(ville, {"palmier_jeune": 2, "palmier_droit": 1}, pas=46, tronc=6)
    v.semer(autour.difference(murs.buffer(60)), {"cactus_raquettes": 1, "palmier_mort": 1, "cactus_candelabre": 1}, pas=150, tronc=8)

    v.eclairer([h[0] for h in HEURES], 70)
    v.eclairer(["Route du Midi", "Piste du Mirage", "Rue des Dunes"], 100)
    v.pnj("atelier_mina", "Archiviste Mina", "maître du sixième feu, gravure", "soir et nuit")
    v.pnj("comptoir_de_l_eau", "Négociant Sef Alir", "vend l'eau, contrats", "jour")
    v.pnj("caravanserail_cantelame", "aubergiste", "tableau de contrats", "toujours")
    v.pnj("souk_des_lentilles", "tailleuse de lentilles", "marché, coffre", "jour")
    v.pnj("forge_cantelame", "forgeron de nuit", "réparations", "soir et nuit")
    v.pnj("parc_des_dromadaires", "chamelier", "voyages", "aube et soir")
    v.pnj("maison_des_ombres", "guérisseuse", "soins", "toujours")
    v.pnj("porte_du_pont", "garde du péage", "compte les outres", "jour et nuit")
    v.pnj("citerne_aux_marches", "porteuse d'eau", "montre les marches neuves", "matin")
    v.pnj((TX - 30, TZ - 60), "enfant à l'ombre", "il marche dans l'ombre de la tour sans jamais en sortir", "jour")
    v.histoire("citerne_aux_marches", "c5_02 L'oasis qui baisse", "compter les marches sorties de l'eau", 10, 12)
    v.histoire("atelier_mina", "c5_03 Le feu de sable", "sixième feu et gravure", 12, 12)
    v.histoire("porte_des_dunes", "c5_05 L'ombre de midi", "départ vers les obélisques", 14, 0)
    v.histoire("comptoir_de_l_eau", "c5_08 La clé de l'eau", "le choix", 12, 10)
    v.repere_local("tour_de_midi", hauteur=165)
    v.point("arrivee", *v.devant("parc_des_dromadaires", 12, 14), "arrivée du passeur")
    v.arrivee = {"x": -1661, "z": 20197, "par": "Route du Midi et Piste du Sel brûlé par le pont ; Piste du Mirage au nord-est"}
    v.infos.update({
        "calage": "une ou deux marches à la porte et un soubassement de grès",
        "toits": "plat",
        "sous_titre": "Une ville posée comme un cadran solaire : sept rues, sept heures",
        "croquis": {"x": vers(322, 106)[0], "z": vers(322, 106)[1], "cap": 142, "haut": 64, "titre": "Depuis la Place du Cadran, vers la Tour de Midi et l'Atelier de Mina"},
        "formes": {"tour_de_midi": {"forme": [(-1, 0), (-.72, .66), (-.98, .68), (-.98, .73), (-.62, .74), (-.5, .9), (-.13, .92), (0, 1), (.13, .92), (.5, .9), (.62, .74), (.98, .73), (.98, .68), (.72, .66), (1, 0)]}},
        "couleurs": {"special": "#c8925a", "sol": ["#dcc08a", "#e3c188", "#dba970", "#c98f62"], "eau": "#6aa9a4", "rive": "#5b4a4a", "ciel": ["#7fb0c4", "#f6dfb4"],
                     "murs": ["#e6c792", "#d9b27a", "#edd7ab", "#cf9f70"], "toits": ["#d3ae78", "#c79a66", "#e0c594"]},
        "cadre": [-2090, 19870, -900, 20850],
        "ouvrages": [{"nom": "Traits du cadran", "genre": "filets de cuivre dans le sol", "largeur": 1, "traits": [[[round(a), round(b)] for a, b in (vers(h[1], 20), vers(h[1], 92))] for h in HEURES] + [[[round(a), round(b)] for a, b in (vers(128, 26), vers(126, 100), vers(122, 172))]], "note": "un par rue, du pied de la tour jusqu'au bout de la rue, chiffres gravés tous les 60 studs ; un huitième trait part vers le sud-est"},
                     {"nom": "Voiles d'ombre", "genre": "toiles tendues de terrasse à terrasse", "largeur": 8, "note": "sur deux tiers des ruelles, à 16 studs de haut ; brun, violet pâle, turquoise ; à fabriquer en trois longueurs"},
                     {"nom": "Rempart", "genre": "mur de grès", "largeur": 9, "note": "haut de 18, chemin de ronde de 7 ; ouvert côté oued ; pièces droites de 40, angles et trois tours à fabriquer"}]})
    v.textes = {
        "pourquoi": "Un seul endroit, sur des kilomètres, où l'oued passe au pied d'une pente assez haute pour ne pas être avalé par les dunes. On a d'abord bâti la tour, pour que les caravanes sachent l'heure et la direction. Les rues ont suivi son ombre.",
        "arrivee": "La tour se voit une heure avant la ville. On descend vers l'oued, on passe le pont, on paie l'eau à la porte. Puis tout se resserre : des ruelles de 6 studs, des voiles au-dessus de la tête, des portes basses d'où sort de l'air frais. La Rue de Midi débouche d'un coup sur le grand cadran vide, en pleine lumière.",
        "place": "La Place du Cadran est un demi-cercle irrégulier au pied de la tour. Sept traits de cuivre y partent vers sept rues : quand l'ombre entre dans une rue, ses échoppes ouvrent et les autres ferment. À la **Nuit des Mirages**, on éteint toutes les lampes et la lentille de la tour projette des images sur les façades.",
        "quartiers": ["**L'Aube**, à l'ouest : porteurs, familles, cours à bassin. Le plus ancien.",
                      "**Les Porteurs**, entre le pont et la place : caravansérail, citerne, comptoir. Le plus bruyant.",
                      "**Les Verriers**, au nord-est, le long de la Rue de la Sieste : coupoles turquoise, fours, vue droite sur le Mont Ardent.",
                      "**Le Soir**, à l'est, en montant : graveurs et colombiers.",
                      "**La Ville Haute**, contre le rempart sud : maisons à moitié mangées par le sable, une porte que plus personne ne ferme."],
        "matieres": "Terre et grès couleur sable, bois de cèdre, cuivre, verre turquoise. Tous les toits sont des terrasses, où l'on vit le soir. Les murs sont gravés de lignes : ce qu'on ne veut pas oublier.",
        "porte_fermee": "La Huitième Heure. Le cadran a huit traits pour sept rues. Le huitième suit une ruelle que l'ombre ne touche jamais et s'arrête contre une porte sans poignée.",
        "histoire": ["`c5_02` : la Citerne, au bout de la Rue de Midi. Les marches du bas sont neuves.", "`c5_03` : l'Atelier de Mina, au bord du cadran.", "`c5_05` : on part par la Porte des Dunes.", "`c5_08` : le Comptoir de l'Eau, puis la Citerne, dont le niveau dépend du choix."],
        "lumieres": "Le jour, l'ombre guide. Le soir, une lampe de verre tous les 70 studs dans les rues des heures ; les ruelles n'ont que la lumière des portes et des bassins."}
    return v
