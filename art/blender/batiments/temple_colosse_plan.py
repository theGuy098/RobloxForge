"""Temple-Colosse : le plan en données (aucun Blender ici). Cases de 80 studs : la case (i, j) couvre x 80i..80(i+1), y 80j..80(j+1).

SALLES : tout ce qui suit la trame. LIEUX : les endroits du corps et du dehors, hors trame. OUVERTURES : portes entre salles.
Usages : H = chemin de l'histoire, C = aile de chasse, D = donjon (énigme, élite, trésor, repos, voies, secrets), P = passage.
"""
import math
import os

M = 80
BAS, NOBLE, GIRON, CIT = 6, 66, 192, -74
FORGE, COTES, EPAULES, GORGE, JARDIN, TETE, REGARD, COURONNE = 606, 690, 815, 923, 977, 1031, 1046, 1131

SALLES = {}


def salle(cle, nom, usage, cases, z=BAS, h=50, fam="v", murs="relief anneau niche", sols="sol_a", plafond="plafond_a", ouvert=False, piliers=0, trous=(), anneau=False, anneau_plafond=False, texte=""):
    SALLES[cle] = dict(cle=cle, nom=nom, usage=usage, cases=cases, z=z, h=h, fam=fam, murs=murs.split(), sols=sols.split(), plafond=plafond.split(),
                       ouvert=ouvert, piliers=piliers, trous=set(trous), anneau=anneau, anneau_plafond=anneau_plafond, texte=texte)


# --- soubassement, niveau bas
salle("contrepoids", "Salle des Contrepoids", "D", (-3, 3, 2, 4), fam="g", murs="tuyaux relief anneau", piliers=2, texte="Énigme : remettre trois contrepoids à la bonne hauteur pour lever la herse de la Fonderie.")
salle("moules", "Halle des Moules", "D", (-7, -3, 2, 5), murs="relief tuyaux ruine", sols="sol_a sol_use", piliers=2, texte="Combat : moules géants ouverts comme des sarcophages.")
salle("fonderie", "Fonderie basse", "D", (3, 7, 2, 5), fam="g", murs="tuyaux relief", sols="sol_c sol_a", piliers=2, texte="Combat : rigoles de métal froid, creusets renversés.")
salle("foyer", "Foyer des Compagnons", "D", (-7, -3, 5, 7), murs="scene1 relief niche", sols="sol_a sol_b", piliers=0, texte="Repos : feu, bancs, dernier repas laissé sur la table.")
salle("graine", "Chambre de la Graine", "D", (-7, -3, 7, 9), murs="ruine niche anneau", sols="sol_ronge", plafond="plafond_troue", texte="Voie de la Vie : une graine de l'âge des forgerons, que l'eau et la lumière réveillent.")
salle("pied", "Pied du Puits", "P", (-3, 3, 4, 8), fam="g", murs="relief tuyaux anneau", sols="sol_a", anneau_plafond=True, trous=[(-3, 6), (-3, 7), (2, 6), (2, 7)], texte="La cascade du puits tombe ici. Escaliers vers l'étage noble et vers les citernes.")
salle("chaines", "Salle des Chaînes", "D", (3, 7, 5, 7), fam="g", murs="tuyaux relief ruine", sols="sol_use sol_a", texte="Combat : les palans qui levaient les gardiens finis.")
salle("enclume", "L'Enclume muette", "D", (3, 7, 7, 9), fam="g", murs="scene2 anneau relief", sols="sol_c sol_b", texte="Voie de la Forge : frapper les trois notes du nom gravé sur l'enclume.")
salle("halle", "Halle des Enclumes", "D", (-3, 3, 8, 11), murs="scene0 relief scene2 anneau", sols="sol_a sol_b sol_c", piliers=2, texte="Élite : le contremaître de pierre tourne encore entre les enclumes.")
salle("alliages", "Réserve des Alliages", "D", (3, 7, 9, 11), fam="g", murs="niche relief", sols="sol_a", texte="Trésor : lingots rangés par couleur, coffres de voyage jamais partis.")
salle("serments", "Chambre des Serments", "D", (-7, -3, 9, 11), murs="scene0 anneau niche", sols="sol_b sol_a", texte="Voie du Pacte : les mains de bronze où l'on posait la sienne pour promettre.")
# --- soubassement, étage noble
salle("vestibule", "Vestibule des Géants", "H", (-3, 3, 2, 4), NOBLE, 110, murs="relief anneau", sols="sol_b sol_c", plafond="plafond_b plafond_a", piliers=0, texte="Quatre gardiens portent la voûte ; un cinquième socle est vide.")
salle("promesse", "Salle de la Promesse", "H", (-5, -3, 3, 6), NOBLE, 110, murs="scene0 relief scene1", sols="sol_b sol_a", texte="Scène : la fresque des enfants, et la même marque que celle du joueur dans la main du premier gardien.")
salle("petit", "Atelier du Petit", "H", (3, 7, 2, 5), NOBLE, 110, fam="g", murs="scene2 tuyaux niche", sols="sol_a sol_use", piliers=2, texte="Choix : donner la dernière braise au petit gardien inachevé, ou la garder pour les bassins de trempe.")
salle("galerie", "Galerie du Puits", "H", (-3, 3, 4, 8), NOBLE, 110, murs="relief niche anneau", sols="sol_a", trous=[(-3, 4), (-3, 5), (2, 4), (2, 5)], anneau=True, texte="Le tambour du puits monte dans le corps. Six portes donnent sur les salles des compagnons.")
salle("gabarits", "Bibliothèque des Gabarits", "D", (-7, -3, 6, 9), NOBLE, 110, murs="niche relief", sols="sol_a sol_b", piliers=2, texte="Les plans des gardiens, grandeur nature, roulés dans les murs. Secret : le rouleau trop lourd.")
salle("maitres", "Salle des Maîtres", "H", (-7, -3, 9, 11), NOBLE, 110, murs="scene2 anneau relief", sols="sol_c sol_b", texte="Scène : la dernière dispute, tasses et masques encore en place autour de la table.")
salle("refectoire", "Réfectoire", "D", (3, 7, 5, 8), NOBLE, 110, fam="g", murs="scene1 niche relief", sols="sol_a sol_use", piliers=2, texte="Longues tables, cuisines, un banc trop grand pour un homme.")
salle("dortoir", "Dortoir des Apprentis", "D", (3, 7, 8, 11), NOBLE, 110, fam="g", murs="niche relief tuyaux", sols="sol_a", piliers=2, texte="Petits lits, jouets sculptés. Secret : la planche qui sonne creux.")
salle("chapelle", "Chapelle des Outils", "H", (-3, 3, 8, 11), NOBLE, 110, murs="anneau scene1 relief scene0", sols="sol_b sol_c", plafond="plafond_b plafond_a", piliers=0, texte="Scène : chaque outil porte un nom. Une place attend un marteau.")
salle("genou", "Sous le Genou", "D", (-7, -5, 3, 6), NOBLE, 50, "ext", "ext", sols="sol_ronge", ouvert=True, texte="Terrasse abritée par la jambe du colosse. Secret : l'atelier d'un apprenti dans l'articulation.")
# --- citernes
salle("noire", "Citerne noire", "C", (-7, -2, 4, 11), CIT, 64, murs="relief ruine anneau", sols="sol_use sol_ronge", piliers=1, texte="Aile 8 : colonnes dans l'eau, champignons, serpents d'eau et mandragores égarées.")
salle("seuil", "Crypte du Seuil", "D", (-2, 2, 7, 11), CIT, 64, murs="niche scene0 anneau", sols="sol_b sol_c", piliers=0, texte="Secret : ceux qui n'ont pas voulu partir. Leurs outils sont posés à la place des noms.")
salle("vannes", "Salle des Vannes", "C", (2, 7, 4, 11), CIT, 64, fam="g", murs="tuyaux relief", sols="sol_use sol_a", piliers=1, texte="Aile 8, repaire : les vannes des bassins, grandes comme des maisons.")
# --- dehors de plain-pied
RONDE = dict(ouvert=True, fam="ext", murs="ext", sols="sol_ronge", h=50)
salle("ronde_o", "Chemin de Ronde, ouest", "P", (-8, -7, 2, 12), **RONDE)
salle("ronde_e", "Chemin de Ronde, est", "P", (7, 8, 2, 12), **RONDE)
salle("ronde_n", "Passage du Dos", "P", (-7, 7, 11, 12), **RONDE)
# --- aile 3, Atelier des Mains (ouest)
salle("mains", "Halle aux Mains", "C", (-15, -8, -6, -1), h=110, murs="relief ruine tuyaux relief", sols="sol_a sol_use", plafond="plafond_a plafond_a plafond_troue", piliers=2, texte="Aile 3 : des mains de pierre de vingt studs, ouvertes, fermées, levées. gardien_jade.")
salle("doigts", "Magasin des Doigts", "C", (-15, -11, -1, 3), h=64, murs="niche relief", sols="sol_use sol_a", piliers=2, texte="Aile 3 : phalanges rangées par taille sur des râteliers.")
salle("polissage", "Fosse de Polissage", "C", (-11, -8, -1, 3), h=64, murs="tuyaux relief ruine", sols="sol_c sol_use", piliers=0, texte="Aile 3, repaire : la grande meule tourne quand l'eau revient.")
# --- aile 4, Galerie des Visages (ouest)
salle("visages", "Grande Galerie des Visages", "C", (-12, -8, 3, 12), h=110, murs="relief anneau relief ruine", sols="sol_b sol_a sol_use", plafond="plafond_a plafond_b plafond_troue", piliers=2, texte="Aile 4 : les visages essayés avant de choisir celui du colosse. tete_de_pierre.")
salle("masques", "Cabinet des Masques", "D", (-15, -12, 3, 7), h=50, murs="niche scene2", sols="sol_a sol_b", texte="Énigme : tourner les masques vers celui qui parle.")
salle("voix", "Salle des Voix", "C", (-15, -12, 7, 12), h=64, murs="relief niche ruine", sols="sol_use sol_ronge", plafond="plafond_a plafond_troue", piliers=2, texte="Aile 4, repaire : une bouche de pierre murmure quand le vent tourne.")
# --- aile 5, Cour du Soleil (est)
salle("soleil", "Cour du Soleil", "C", (8, 15, -6, 1), h=64, ouvert=True, murs="relief anneau scene0 relief", sols="sol_b sol_c sol_use", texte="Aile 5, repaire du serpent_a_plumes_solaire : cadran de bronze de cent soixante studs.")
salle("zenith", "Portique du Zénith", "C", (8, 15, 1, 3), h=64, fam="g", murs="scene0 anneau scene1", sols="sol_a sol_b", piliers=1, texte="Aile 5 : miroirs de bronze qui renvoyaient le jour dans les ateliers.")
# --- aile 6, Halle des Inachevés (est)
salle("inacheves", "Halle des Inachevés", "C", (8, 15, 3, 9), h=150, fam="g", murs="relief ruine tuyaux relief", sols="sol_a sol_use", plafond="plafond_a plafond_troue plafond_a", piliers=2, texte="Aile 6 : les colosses commencés, encore pris dans leur bloc. golem_menhir.")
salle("ebauches", "Chambre des Ébauches", "C", (8, 11, 9, 12), h=50, murs="niche relief", sols="sol_use", texte="Aile 6 : modèles d'argile et de pierre, un par gardien.")
salle("genoux", "Dépôt des Genoux", "C", (11, 15, 9, 12), h=64, fam="g", murs="tuyaux relief ruine", sols="sol_use sol_ronge", piliers=2, texte="Aile 6, repaire : articulations de bronze empilées.")
# --- aile 2, Serre dévorée (sud-ouest)
salle("serre", "Serre dévorée", "C", (-15, -9, -15, -9), h=110, murs="ruine relief ruine", sols="sol_ronge", plafond="plafond_troue", piliers=2, texte="Aile 2 : la serre où poussaient les plantes à teinture. La jungle est partie d'ici.")
salle("nid", "Nid de l'Impératrice", "C", (-9, -6, -15, -9), h=64, ouvert=True, murs="ruine", sols="sol_ronge", texte="Aile 2, repaire de mandragore_imperatrice : une fosse de racines tressées.")
salle("pots", "Allée des Pots", "C", (-15, -6, -9, -6), h=64, ouvert=True, murs="ruine relief niche", sols="sol_ronge sol_use", texte="Aile 2 : jarres hautes comme des maisons.")
# --- aile 1, Bassins de Trempe (sud-est)
salle("bassins", "Grands Bassins de Trempe", "C", (9, 15, -15, -9), h=64, ouvert=True, fam="g", murs="relief tuyaux ruine", sols="sol_use sol_a", texte="Aile 1 : six bassins où l'on refroidissait les membres. lynx_mousseux.")
salle("vapeurs", "Salle des Vapeurs", "C", (6, 9, -15, -9), h=64, fam="g", murs="tuyaux relief", sols="sol_use", plafond="plafond_a plafond_troue", piliers=1, texte="Aile 1, repaire : la vapeur sort encore des grilles.")
salle("trempeurs", "Quai des Trempeurs", "C", (6, 15, -9, -6), h=64, ouvert=True, fam="g", murs="relief ruine anneau", sols="sol_a sol_use", texte="Aile 1 : grues, crochets, une jambe de bronze restée suspendue.")
# --- aile 7, Carrière avalée (nord)
salle("taille", "Front de Taille", "C", (-15, -5, 12, 15), h=64, ouvert=True, fam="ext", murs="ext", sols="sol_ronge", texte="Aile 7 : gradins et blocs numérotés. colosse_des_chenes.")
salle("bloc", "Fosse du Grand Bloc", "C", (-5, 5, 12, 15), h=64, ouvert=True, fam="ext", murs="ext", sols="sol_ronge", texte="Aile 7, repaire : le bloc d'où le colosse a été tiré, et un morceau de son nimbe.")
salle("gradins", "Gradins de l'Est", "C", (5, 15, 12, 15), h=64, ouvert=True, fam="ext", murs="ext", sols="sol_ronge", texte="Aile 7 : rampes, traîneaux, rouleaux de bronze.")

OUVERTURES = {}          # (z, axe, ligne, rang) -> type ; axe "y" : mur le long de X à y = 80 ligne ; axe "x" : mur le long de Y


def bords(s):
    i0, i1, j0, j1 = s["cases"]
    for i in range(i0, i1):
        yield ("y", j0, i), (i, j0), (i, j0 - 1), 180
        yield ("y", j1, i), (i, j1 - 1), (i, j1), 0
    for j in range(j0, j1):
        yield ("x", i0, j), (i0, j), (i0 - 1, j), 90
        yield ("x", i1, j), (i1 - 1, j), (i1, j), 270


def O(a, b, genre="porte", k=None):
    """Porte entre deux salles (ou « S », « N », « E », « O » pour le dehors). k = rang le long du mur commun, « tout » = mur absent."""
    A = {c for c, *_ in bords(SALLES[a])}
    if b in SALLES:
        com = sorted(A & {c for c, *_ in bords(SALLES[b])})
    else:
        r = {"S": 180, "N": 0, "O": 90, "E": 270}[b]
        com = sorted(c for c, _, _, q in bords(SALLES[a]) if q == r)
    assert com, (a, b)
    for c in (com if k == "tout" else [com[len(com) // 2 if k is None else k]]):
        OUVERTURES[(SALLES[a]["z"],) + c] = genre


# la Porte du Tablier : deux travées ouvertes
O("vestibule", "S", "libre", 2)
O("vestibule", "S", "libre", 3)
# bas
O("contrepoids", "moules")
O("contrepoids", "fonderie", "grande")
O("contrepoids", "pied", "grande", 2)
O("contrepoids", "pied", "grande", 3)
O("moules", "foyer", k=1)
O("moules", "pied", k=0)
O("fonderie", "pied", k=0)
O("fonderie", "chaines", "grande", 1)
O("foyer", "pied", k=0)
O("graine", "pied", "breche", 0)
O("chaines", "pied", "grande", 1)
O("chaines", "enclume", k=2)
O("enclume", "pied", k=0)
O("halle", "pied", "grande", 2)
O("halle", "pied", "grande", 3)
O("halle", "alliages", "porte", 1)
O("halle", "serments", "porte", 1)
O("halle", "ronde_n", "grande", 3)
O("moules", "ronde_o", k=1)
O("foyer", "ronde_o", "porte", 0)
O("fonderie", "ronde_e", "grande", 1)
O("graine", "serments", "breche", 1)
O("enclume", "alliages", "porte", 2)
# noble
O("vestibule", "galerie", "grande", 2)
O("vestibule", "galerie", "grande", 3)
O("vestibule", "petit", "grande", 0)
O("vestibule", "promesse", "grande", 0)
O("promesse", "galerie", "porte", 0)
O("promesse", "genou", "breche", 1)
O("promesse", "gabarits", "porte", 1)
O("petit", "galerie", "porte", 0)
O("petit", "refectoire", "porte", 2)
O("gabarits", "galerie", "porte", 1)
O("gabarits", "maitres", "grande", 1)
O("refectoire", "galerie", "porte", 1)
O("refectoire", "dortoir", "porte", 2)
O("galerie", "chapelle", "grande", 2)
O("galerie", "chapelle", "grande", 3)
O("chapelle", "maitres", "grande", 1)
O("chapelle", "dortoir", "porte", 1)
# citernes
O("noire", "seuil", "breche", 2)
O("seuil", "vannes", "porte", 2)
# ronde
O("ronde_o", "ronde_n", "libre", "tout")
O("ronde_e", "ronde_n", "libre", "tout")
O("ronde_o", "S", "libre", "tout")
O("ronde_e", "S", "libre", "tout")
O("ronde_n", "bloc", "grande", 3)
O("ronde_n", "bloc", "grande", 6)
O("ronde_o", "taille", "breche", 0)
O("ronde_e", "gradins", "breche", 0)
O("ronde_o", "visages", "grande", 2)
O("ronde_e", "inacheves", "grande", 2)
# aile 3
O("mains", "doigts", "porte", 1)
O("mains", "polissage", "grande", 1)
O("doigts", "polissage", "grande", 2)
O("mains", "E", "grande", 2)
O("polissage", "E", "porte", 1)
O("mains", "pots", "grande", 3)
# aile 4
O("visages", "polissage", "grande", 1)
O("visages", "masques", "porte", 1)
O("visages", "voix", "grande", 1)
O("visages", "voix", "porte", 4)
O("masques", "doigts", "porte", 1)
O("masques", "voix", "porte", 1)
O("visages", "taille", "grande", 1)
O("voix", "taille", "breche", 1)
# aile 5
O("soleil", "zenith", "grande", 1)
O("soleil", "zenith", "grande", 3)
O("soleil", "zenith", "grande", 5)
O("soleil", "O", "grande", 3)
O("zenith", "inacheves", "grande", 3)
O("zenith", "O", "porte", 0)
O("soleil", "trempeurs", "grande", 3)
# aile 6
O("inacheves", "ebauches", "porte", 1)
O("inacheves", "genoux", "grande", 1)
O("ebauches", "genoux", "porte", 1)
O("ebauches", "gradins", "porte", 1)
O("genoux", "gradins", "grande", 2)
O("ebauches", "ronde_e", "porte", 1)
# aile 2
O("serre", "nid", "breche", 1)
O("serre", "nid", "breche", 4)
O("serre", "pots", "breche", 1)
O("serre", "pots", "grande", 4)
O("nid", "pots", "breche", 1)
O("pots", "E", "grande", 1)
O("nid", "E", "breche", 3)
# aile 1
O("bassins", "vapeurs", "grande", 1)
O("bassins", "vapeurs", "porte", 4)
O("bassins", "trempeurs", "grande", 1)
O("bassins", "trempeurs", "grande", 4)
O("vapeurs", "trempeurs", "porte", 1)
O("trempeurs", "O", "grande", 1)
O("vapeurs", "O", "porte", 3)
# aile 7
O("taille", "bloc", "libre", "tout")
O("bloc", "gradins", "libre", "tout")

# --- lieux hors trame : (nom, usage, contour (cx, cy, rx, ry) ou rectangle, niveau, texte)
LIEUX = {
    "allee": ("Allée des Veilleurs", "H", ("r", -320, 320, -1200, -720), 0, "Douze gardiens debout, dont trois tombés. On voit déjà la main."),
    "main": ("La Main ouverte", "H", ("e", -30, -330, 100, 100), 92, "On monte par les doigts. La paume est une place ; le poignet a une porte."),
    "bassin": ("Bassin de la Main", "H", ("r", -480, 480, -720, -60), 0, "Eau claire, îlots, racines. On y passe à gué vers les quais des ailes."),
    "terrasses": ("Terrasses des Eaux", "H", ("r", -240, 240, -60, 160), NOBLE, "Trois gradins d'eau et la Porte du Tablier."),
    "poignet": ("Salle du Poignet", "D", ("e", -200, -120, 60, 60), 60, "Raccourci : la nacelle des bielles monte à l'épaule."),
    "puits": ("Puits des Racines", "H", ("e", 0, 480, 96, 96), NOBLE, "Rampe en hélice autour d'une racine géante et d'une cascade."),
    "giron": ("Jardin du Giron", "H", ("r", -560, 560, 160, 880), GIRON, "Le jardin a poussé dans les plis du tablier de pierre."),
    "rein_o": ("Rein d'Airain", "D", ("e", -142, 480, 50, 82), 282, "Combat : la pompe qui remuait les hanches."),
    "rein_e": ("Rein de Fonte", "D", ("e", 142, 480, 50, 82), 336, "Repos : la fonte garde encore un peu de tiédeur."),
    "cordages": ("Chambre des Cordages", "D", ("e", -140, 475, 48, 78), 390, "Énigme : tendre les câbles dans l'ordre où l'on se lève."),
    "soufflet_e": ("Soufflet du Levant", "D", ("e", 138, 465, 48, 90), 444, "Élite : un poumon de cuir et de bronze, encore à demi plein."),
    "soufflet_o": ("Soufflet du Couchant", "D", ("e", -160, 455, 62, 90), 498, "Trésor : ce que le dernier maître a caché dans le poumon vide."),
    "forge": ("Forge éteinte", "H", ("e", -30, 430, 235, 165), FORGE, "Salle du boss. Le cœur du colosse : un foyer froid sous un anneau ouvert."),
    "cotes": ("Galerie des Côtes", "H", ("e", -36, 407, 262, 175), COTES, "Balcon entre les côtes de pierre, au-dessus de la forge."),
    "epaules": ("Carrefour des Épaules", "H", ("e", -50, 375, 280, 150), EPAULES, "Énigme : deux miroirs de bronze à tourner vers le cœur."),
    "voliere": ("Volière des Augures", "C", ("r", -660, -330, 250, 530), GORGE, "Aile 9 : perchoirs sur l'épaule droite. hibou_augure."),
    "jardin": ("Jardin de l'Épaule", "D", ("r", 210, 460, 260, 500), JARDIN, "Repos et secret : l'arbre dont les racines tiennent tout le corps."),
    "gorge": ("La Gorge", "H", ("e", -58, 355, 96, 96), GORGE, "Tuyaux de voix : le colosse parlait par ici."),
    "regard": ("Salle du Regard", "H", ("e", -74, 300, 118, 130), TETE, "On ouvre les paupières : la région entière, et la lumière descend jusqu'à la forge."),
    "couronne": ("Sous la Couronne", "D", ("e", -80, 270, 90, 100), COURONNE, "Secret : le nom de celui qui a sculpté le visage."),
}

# --- monstres et rencontres : (lieu, monstre ou rôle, x, y, z)
RENCONTRES = []


def groupe(lieu, monstre, z, *xy):
    for n, (x, y) in enumerate(xy, 1):
        RENCONTRES.append((lieu, monstre, n, x, y, z))


groupe("mains", "gardien_jade", BAS, (-1080, -360), (-900, -200), (-1080, -160), (-760, -360))
groupe("doigts", "gardien_jade", BAS, (-1040, 120))
groupe("polissage", "repaire gardien_jade", BAS, (-760, 80))
groupe("visages", "tete_de_pierre", BAS, (-800, 360), (-800, 560), (-800, 760))
groupe("voix", "repaire tete_de_pierre", BAS, (-1080, 760))
groupe("soleil", "serpent_a_plumes_solaire (jeunes)", BAS, (760, -360), (1080, -360), (760, -80), (1080, -80))
groupe("soleil", "repaire serpent_a_plumes_solaire", BAS, (920, -200))
groupe("inacheves", "golem_menhir", BAS, (760, 360), (1080, 360), (920, 480), (760, 640), (1080, 640))
groupe("genoux", "repaire golem_menhir", BAS, (1040, 840))
groupe("serre", "mandragore (jeunes)", BAS, (-1080, -1080), (-840, -1080), (-1080, -840), (-840, -840))
groupe("nid", "repaire mandragore_imperatrice", BAS, (-600, -960))
groupe("pots", "mandragore (jeunes)", BAS, (-840, -600))
groupe("bassins", "lynx_mousseux", BAS, (800, -1120), (1120, -1120), (800, -800), (1120, -800))
groupe("trempeurs", "lynx_mousseux", BAS, (840, -600))
groupe("vapeurs", "repaire lynx_mousseux", BAS, (600, -960))
groupe("taille", "colosse_des_chenes", BAS, (-1040, 1080), (-760, 1080), (-560, 1100))
groupe("gradins", "colosse_des_chenes", BAS, (600, 1080), (960, 1080))
groupe("bloc", "repaire colosse_des_chenes", BAS, (0, 1040))
groupe("noire", "serpents d'eau", CIT, (-440, 440), (-440, 680), (-280, 800))
groupe("vannes", "repaire des citernes", CIT, (360, 600))
groupe("vannes", "serpents d'eau", CIT, (440, 440), (440, 760))
groupe("moules", "combat", BAS, (-400, 280))
groupe("fonderie", "combat", BAS, (400, 280))
groupe("chaines", "combat", BAS, (400, 480))
groupe("halle", "élite", BAS, (0, 760))
groupe("forge", "Dernier Colosse", FORGE, (-36, 470))
groupe("voliere", "hibou_augure", GORGE, (-420, 400), (-560, 330), (-560, 470))
groupe("voliere", "repaire hibou_augure", GORGE, (-620, 400))


def rectangle(s):
    i0, i1, j0, j1 = SALLES[s]["cases"]
    return i0 * M, i1 * M, j0 * M, j1 * M


def centre(s):
    x0, x1, y0, y1 = rectangle(s)
    return (x0 + x1) / 2, (y0 + y1) / 2


COULEURS = {"H": (232, 176, 92), "C": (196, 96, 84), "D": (104, 146, 186), "P": (176, 178, 166)}
LEGENDE = {"H": "Chemin de l'histoire", "C": "Aile de chasse", "D": "Donjon", "P": "Passage"}
NIVEAUX = [("citernes", "Citernes", CIT, CIT), ("bas", "Rez-de-jungle : ailes et niveau bas", 0, 92), ("noble", "Étage noble et terrasses", NOBLE, NOBLE),
           ("giron", "Jardin du Giron et chambres du puits", GIRON, 498), ("forge", "Forge éteinte et Galerie des Côtes", FORGE, COTES),
           ("epaules", "Épaules et tête", EPAULES, 1131)]


def dessiner(dossier, chemin=()):
    """Plans cotés, un par niveau, les trois usages en couleur."""
    from PIL import Image, ImageDraw, ImageFont
    F = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"

    def police(t, gras=False):
        try:
            return ImageFont.truetype(F % ("-Bold" if gras else ""), t)
        except OSError:
            return ImageFont.load_default(t)
    E, X0, Y0 = 0.62, 70, 110
    for n, (cle, titre, za, zb) in enumerate(NIVEAUX):
        zoom = 1 if cle in ("bas",) else 1.9 if cle in ("citernes", "noble", "giron") else 2.0
        cx, cy = (0, 0) if zoom == 1 else (0, 400)
        L = 2400 / zoom
        e = E * zoom
        img = Image.new("RGB", (2 * X0 + int(2400 * E), Y0 + int(2400 * E) + 150), (246, 243, 234))
        d = ImageDraw.Draw(img)

        def p(x, y):
            return X0 + (x - cx + L / 2) * e, Y0 + (cy + L / 2 - y) * e

        def texte(x, y, t, taille, gras=False, coul=(38, 36, 32), l=None):
            f = police(taille, gras)
            mots, lignes = t.split(), [""]
            for m_ in mots:
                if l and d.textlength((lignes[-1] + " " + m_).strip(), f) > l and lignes[-1]:
                    lignes.append("")
                lignes[-1] = (lignes[-1] + " " + m_).strip()
            for q, li in enumerate(lignes):
                d.text((x, y + (q - (len(lignes) - 1) / 2) * taille * 1.12), li, coul, f, "mm")
            return len(lignes)
        for g in range(-1200, 1201, 80):
            if abs(g - cx) <= L / 2:
                d.line([p(g, cy - L / 2), p(g, cy + L / 2)], (228, 223, 210))
            if abs(g - cy) <= L / 2:
                d.line([p(cx - L / 2, g), p(cx + L / 2, g)], (228, 223, 210))
        for s in SALLES.values():
            if not (za <= s["z"] <= zb) or (cle == "bas" and s["z"] == NOBLE):
                continue
            x0, x1, y0, y1 = rectangle(s["cle"])
            c = COULEURS[s["usage"]]
            if s["ouvert"]:
                c = tuple(int(v * .55 + 255 * .45) for v in c)
            d.rectangle([p(x0, y1), p(x1, y0)], c, (52, 50, 46), 4)
            for i, j in s["trous"]:
                a = -200 if i < 0 else 160
                d.rectangle([p(a, (j + 1) * M), p(a + 40, j * M)], (246, 243, 234), (120, 116, 108), 1)
                for q in range(8):
                    d.line([p(a, j * M + q * 10), p(a + 40, j * M + q * 10)], (150, 146, 138))
            a, b = p((x0 + x1) / 2, (y0 + y1) / 2)
            l = (x1 - x0) * e - 10
            t = 17 if l > 150 else 14
            texte(a, b - 8, s["nom"], t, True, l=l)
            texte(a, b + 24, f"{x1 - x0} x {y1 - y0}, h {s['h']}" + (" (ciel)" if s["ouvert"] else ""), 13, l=l)
        for nom, u, g, z, _ in LIEUX.values():
            if not (za <= z <= zb) or (cle == "bas" and z == NOBLE) or (cle == "noble" and z != NOBLE):
                continue
            c = COULEURS[u]
            r = (g[1] - g[3], g[1] + g[3], g[2] - g[4], g[2] + g[4]) if g[0] == "e" else g[1:]
            q = [p(r[0], r[3]), p(r[1], r[2])]
            if z == COTES:
                d.ellipse(q, None, (150, 100, 40), 10)
                texte(*p(r[1] - 40, r[3] + 26), nom, 15, True)
                continue
            (d.ellipse if g[0] == "e" else d.rectangle)(q, tuple(int(v * .7 + 77) for v in c), (52, 50, 46), 3)
            haut = nom in ("Jardin du Giron", "Bassin de la Main", "Carrefour des Épaules")
            x_, y_ = (r[0] + r[1]) / 2, r[3] - 34 / zoom if haut else (r[2] + r[3]) / 2
            texte(*p(x_, y_), nom, 15, True, l=max(80, (r[1] - r[0]) * e - 8))
            texte(p(x_, y_)[0], p(x_, y_)[1] + 26, f"{r[1] - r[0]:.0f} x {r[3] - r[2]:.0f}, sol {z}", 12, l=200)
        for (z, axe, li, k), genre in OUVERTURES.items():
            if not (za <= z <= zb) or (cle == "bas" and z == NOBLE):
                continue
            a, b = ((k * M + 40, li * M) if axe == "y" else (li * M, k * M + 40))
            w = {"porte": 13, "grande": 25, "breche": 23, "libre": 40}[genre]
            q = [p(a - w, b), p(a + w, b)] if axe == "y" else [p(a, b - w), p(a, b + w)]
            d.line(q, (250, 246, 236), 8)
            if genre != "libre":
                d.line(q, (178, 108, 40) if genre != "breche" else (74, 122, 58), 3)
        for lieu, m_, k, x, y, z in RENCONTRES:
            if za <= z <= zb and not (cle == "bas" and z == NOBLE):
                a, b = p(x, y)
                r = 9 if "repaire" in m_ or m_ in ("élite", "Dernier Colosse") else 5
                d.ellipse([a - r, b - r, a + r, b + r], (150, 26, 30), (255, 255, 255), 2)
        fl = [q for q in chemin if za <= q[2] <= zb + (30 if cle == "epaules" else 0)]
        fl = fl[:fl.index((-320, 280, 66))] if cle == "bas" else fl
        if len(fl) > 1:
            pts = [p(x, y) for x, y, _ in fl]
            d.line(pts, (120, 60, 0), 4, "curve")
            for (a, b), (c_, f_) in list(zip(pts, pts[1:])):
                h = math.hypot(c_ - a, f_ - b)
                if h > 40:
                    u, v = (c_ - a) / h, (f_ - b) / h
                    m0, m1 = (a + c_) / 2, (b + f_) / 2
                    d.polygon([(m0 + u * 9, m1 + v * 9), (m0 - u * 6 - v * 7, m1 - v * 6 + u * 7), (m0 - u * 6 + v * 7, m1 - v * 6 - u * 7)], (120, 60, 0))
        d.rectangle([0, 0, img.width, 92], (52, 62, 54))
        d.text((X0, 14), f"Temple-Colosse, niveau {n + 1}/{len(NIVEAUX)} : {titre}", (246, 243, 234), police(30, True))
        d.text((X0, 56), f"Façade vers le bas (-Y). Quadrillage de 80 studs. Hauteurs de sol : {za} à {zb}.", (206, 212, 196), police(17))
        y = img.height - 120
        for k, (u, t) in enumerate(LEGENDE.items()):
            d.rectangle([X0 + k * 300, y, X0 + 34 + k * 300, y + 24], COULEURS[u], (52, 50, 46))
            d.text((X0 + 44 + k * 300, y + 2), t, (38, 36, 32), police(17))
        for k, (r, t) in enumerate(((5, "apparition"), (9, "repaire, élite ou boss"))):
            a = X0 + 12 + k * 300
            d.ellipse([a - r, y + 50 - r, a + r, y + 50 + r], (150, 26, 30), (255, 255, 255), 2)
            d.text((a + 26, y + 40), t, (38, 36, 32), police(17))
        d.line([X0 + 600, y + 50, X0 + 660, y + 50], (120, 60, 0), 4)
        d.text((X0 + 672, y + 40), "chemin de l'histoire", (38, 36, 32), police(17))
        a, b = img.width - X0 - 200 * e, img.width - X0
        d.line([a, y + 40, b, y + 40], (38, 36, 32), 5)
        d.text(((a + b) / 2, y + 58), "200 studs", (38, 36, 32), police(17), "ma")
        img.save(os.path.join(dossier, f"plan_niveau_{n}_{cle}.png"))


CHEMIN = [(0, -1180, 0), (0, -760, 0), (-20, -700, 30), (-30, -330, 92), (90, -240, 80), (60, 0, 66), (0, 100, 66), (0, 240, 66), (-320, 280, 66), (-320, 360, 66), (-220, 360, 66),
          (-120, 350, 66), (0, 345, 66), (120, 350, 66), (240, 360, 66), (400, 240, 66), (240, 360, 66), (225, 480, 66), (130, 600, 66), (40, 640, 66), (0, 760, 66), (-240, 840, 66), (-400, 800, 66), (-360, 720, 66), (-340, 560, 66),
          (-220, 550, 66), (-130, 380, 66), (0, 385, 66),
          (0, 400, 192), (0, 260, 192), (-60, 300, 192), (0, 400, 193), (-75, 480, 282), (0, 555, 390), (0, 560, 606), (0, 460, 606), (160, 330, 606), (190, 480, 690), (-250, 480, 690), (-250, 340, 690),
          (-250, 520, 815), (-58, 440, 815), (-58, 280, 815), (0, 355, 923), (-60, 200, 1046), (-120, 180, 1046)]

if __name__ == "__main__":
    import sys
    d = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "art/preview/batiments/temple_colosse")
    dessiner(d, CHEMIN)
    print(len(SALLES), "salles,", len(LIEUX), "lieux,", len(OUVERTURES), "ouvertures,", len(RENCONTRES), "rencontres")
