"""Plan des Archives Ensablées : salles, portes, escaliers, apparitions, énigmes. Données pures, sans Blender.

Trame de 80 studs : la case c couvre [80c-40, 80c+40]. Une salle = (c0, r0, c1, r1), cases comprises.
Lancé seul (python3 archives_plan.py), il contrôle le plan et dessine les plans cotés de chaque niveau.
"""
import json
import math
import os
import sys

M = 80
Z = {0: 0, 1: -78, 2: -182, 3: -312, 4: -442}
H_NIV = {0: 60, 1: 60, 2: 92, 3: 118, 4: 118}
RP = 272.0          # rayon du Grand Puits
RG = 236.0          # bord intérieur de la galerie du puits
RL = 208.0          # bord intérieur de la voie des rampes
USAGES = {"histoire": ("Chemin de l'histoire", (62, 132, 178)), "chasse": ("Ailes de chasse", (214, 128, 58)),
          "donjon": ("Donjon", (150, 70, 128)), "secret": ("Secret", (92, 92, 104)), "passage": ("Raccourcis et repos", (92, 156, 108))}

# id : (nom, niveau, cases, usage, hauteur libre ou None, ce qu'on y voit)
SALLES = {
    # --- surface et chemin de l'histoire
    "porte_midi": ("Porte de Midi", 0, (-2, -15, 2, -14), "histoire", 60, "portail de faïence, deux Compteurs géants à demi enfouis"),
    "escalier_ombre": ("Escalier de l'Ombre", 1, (-1, -13, 1, -11), "histoire", 138, "grande descente, cascades de sable, puits de lumière"),
    "vestibule": ("Vestibule des Noms", 1, (-2, -10, 2, -6), "histoire", 60, "coupole ouverte, stèles gravées de milliers de noms, cadran au sol"),
    "loge": ("Loge du Portier", 1, (-4, -9, -3, -7), "passage", 60, "premier feu de repos, lit, clés de cuivre"),
    "gourdes": ("Salle des Gourdes", 1, (3, -9, 4, -7), "passage", 60, "fontaine presque sèche, jarres, marchand"),
    "premier_grain": ("Galerie du Premier Grain", 1, (-1, -5, 1, -4), "histoire", 60, "allée de sabliers, vue sur le Grand Puits"),
    "puits": ("Grand Puits", 4, (-3, -3, 3, 3), "histoire", 364, "abîme de 560 studs, sablier géant suspendu, quatre anneaux de rayonnages"),
    "copistes": ("Salle des Copistes", 2, (-3, -7, 3, -4), "histoire", 92, "quarante pupitres, encre sèche, une seule lampe allumée"),
    "eau_comptee": ("Salle de l'Eau Comptée", 2, (-3, -12, 3, -8), "histoire", 92, "plan-relief du désert et de la steppe, canaux de verre"),
    "reflux": ("Escalier du Reflux", 3, (4, -12, 6, -9), "histoire", 216, "escalier noyé de sable, marques de niveau d'eau"),
    "promesses": ("Salle des Promesses", 3, (-3, -12, 3, -9), "histoire", 118, "mur de fils de cuivre noués, un nœud par promesse"),
    "nef_penchee": ("Nef Penchée", 3, (-2, -8, 2, -4), "histoire", 118, "rayonnages géants tombés les uns sur les autres, passage dessous"),
    "serment": ("Salle du Serment", 4, (-1, 4, 1, 5), "histoire", 118, "autel de cuivre, dernier feu, porte du boss"),
    "dernier_rayon": ("Le Dernier Rayon", 4, (-3, 6, 3, 12), "histoire", 240, "arène de 500 studs, sablier brisé, huit abris de pierre, trône de tablettes"),
    "grand_livre": ("Chambre du Grand Livre", 4, (-1, 13, 1, 15), "histoire", 118, "le livre gardé, seul dans un rayon de jour"),
    "vannes": ("Salle des Vannes", 4, (2, 13, 4, 15), "histoire", 118, "trois roues de cuivre, bassin, plan d'eau"),
    "monte_charge": ("Monte-charge des Archivistes", 4, (-4, 13, -2, 15), "passage", 118, "cage de cuivre qui remonte à la surface"),
    # --- ailes de chasse, niveau 1
    "porche_a": ("Porche des Caravanes", 1, (-5, -1, -4, 1), "chasse", 60, "bornes de cuivre, traces de sabots"),
    "caravanserail": ("Grand Caravansérail", 1, (-10, -3, -6, 3), "chasse", 60, "cour couverte, puits de lumière, ballots, bâts, tentes"),
    "magasins": ("Magasins Scellés", 1, (-10, 4, -7, 6), "chasse", 60, "jarres et ballots jamais ouverts, balance géante"),
    "nid": ("Nid des Scorpions", 1, (-15, -2, -11, 2), "chasse", 60, "coupole crevée, dune intérieure, œufs de verre"),
    "porche_b": ("Porche des Potiers", 1, (4, -1, 5, 1), "chasse", 60, "tablettes d'essai scellées au mur"),
    "tablettes": ("Grande Salle des Tablettes", 1, (6, -3, 10, 3), "chasse", 60, "séchoirs, bassins d'argile, tablettes à moitié écrites"),
    "fours": ("Fours aux Tablettes", 1, (7, -6, 10, -4), "chasse", 60, "quatre fours ruches, cendre, bois pétrifié"),
    "fosse": ("Fosse des Sentinelles", 1, (11, -2, 15, 2), "chasse", 60, "arène creusée, niches de garde, os rongés"),
    # --- niveau 2
    "porche_c": ("Porche des Rouleaux", 2, (-5, -1, -4, 1), "chasse", 92, "échelles roulantes, rouleaux tombés"),
    "rouleaux": ("Nef des Rouleaux", 2, (-11, -2, -6, 2), "chasse", 92, "îlots de rayonnages de 80 studs, passerelles suspendues"),
    "echelles": ("Salle des Échelles", 2, (-10, -5, -7, -3), "chasse", 92, "forêt d'échelles, paniers à contrepoids"),
    "scribes": ("Tombeau des Scribes", 2, (-15, -2, -12, 2), "chasse", 92, "gisants assis, tablettes sur les genoux"),
    "porche_d": ("Porche des Verriers", 2, (4, -1, 5, 1), "chasse", 92, "éclats de verre rangés par couleur"),
    "verrerie": ("Grande Verrerie", 2, (6, -2, 11, 2), "chasse", 92, "deux fours géants, cannes, bulles de verre jamais finies"),
    "geants": ("Salle des Sabliers Géants", 2, (7, 3, 10, 6), "chasse", 92, "sabliers de 46 studs, un seul coule encore"),
    "silence": ("Chambre du Silence", 2, (12, -2, 15, 2), "chasse", 92, "sol de sable fin, coquilles de verre éclatées"),
    # --- niveau 3
    "porche_e": ("Porche des Eaux", 3, (-5, -1, -4, 1), "chasse", 118, "règle de cuivre qui mesurait l'eau"),
    "citerne": ("Grande Citerne", 3, (-11, -3, -6, 3), "chasse", 118, "forêt de colonnes, boue craquelée, traces d'eau datées"),
    "quai": ("Quai des Barques", 3, (-10, -6, -6, -4), "chasse", 118, "barques couchées, anneaux, filets"),
    "siphon": ("Le Siphon", 3, (-15, -2, -12, 2), "chasse", 118, "entonnoir de sable, galeries de vers"),
    "porche_f": ("Porche du Jardin", 3, (4, -1, 5, 1), "chasse", 118, "jardinières où tout est devenu verre"),
    "jardin_verre": ("Jardin de Verre", 3, (6, -3, 11, 3), "chasse", 118, "arbres foudroyés en verre, allées, kiosque"),
    "serre": ("Serre des Graines", 3, (7, -6, 10, -4), "chasse", 118, "casiers de graines, serres de cuivre crevées"),
    "oracle": ("Pavillon de l'Oracle", 3, (12, -2, 15, 2), "chasse", 118, "bassin rond, vapeurs, coussins, plaque de réponses"),
    # --- niveau 4
    "porche_g": ("Porche des Carriers", 4, (-5, -1, -4, 1), "chasse", 118, "traîneaux, cordes, coins de bois"),
    "carriere": ("Carrière des Colosses", 4, (-11, -3, -6, 3), "chasse", 118, "colosses à demi taillés, échafaudages, grue"),
    "visages": ("Atelier des Visages", 4, (-10, 4, -7, 6), "chasse", 118, "têtes géantes posées à terre, aucune n'est finie"),
    "couche": ("Le Colosse Couché", 4, (-15, -2, -12, 2), "chasse", 118, "un géant endormi dans sa fosse de sable"),
    "porche_h": ("Porche des Questions", 4, (4, -1, 5, 1), "chasse", 118, "sept questions gravées"),
    "enigmes": ("Galerie des Énigmes", 4, (6, -3, 11, 3), "chasse", 118, "chicanes de miroirs de cuivre, portes peintes"),
    "voix": ("Salle des Voix", 4, (7, -6, 10, -4), "chasse", 118, "cornets de cuivre qui répètent les mots"),
    "sphinge": ("Trône de la Sphinge", 4, (12, -2, 15, 2), "chasse", 118, "estrade, coussins, trophées de ceux qui ont mal répondu"),
    # --- donjon
    "seuil": ("Seuil des Scellés", 2, (-1, 4, 1, 5), "donjon", 92, "porte aux trois sceaux d'argile, choix de la difficulté"),
    "pupitres": ("Salle des Pupitres Renversés", 2, (-3, 6, 3, 9), "donjon", 92, "combat : barricade de pupitres, coulées de sable"),
    "neuf_sabliers": ("Salle des Neuf Sabliers", 2, (-2, 10, 2, 14), "donjon", 92, "énigme : neuf sabliers à retourner dans l'ordre des noms"),
    "contrepoids": ("Salle du Contrepoids", 2, (3, 10, 7, 14), "donjon", 92, "élite : plateaux de balance géante, blocs suspendus"),
    "mure": ("Atelier Muré", 2, (-6, 6, -4, 8), "donjon", 92, "voie de la Forge : un établi que personne n'a rouvert"),
    "dettes": ("Chambre des Dettes", 2, (4, 6, 6, 8), "donjon", 92, "voie du Pacte : contrats de cuivre, un mensonge parmi eux"),
    "scelles": ("Descente des Scellés", 3, (8, 10, 10, 14), "donjon", 216, "escalier de service, treuils, jarres brisées"),
    "effondree": ("Réserve Effondrée", 3, (4, 10, 7, 13), "donjon", 118, "combat : étages tombés, sable jusqu'aux genoux"),
    "clos": ("Jardin Clos", 3, (11, 9, 13, 11), "donjon", 118, "voie de la Vie : une seule plante verte"),
    "lampes": ("Puits aux Lampes", 3, (4, 7, 6, 9), "donjon", 118, "repos : cent lampes, une par gardien disparu"),
    "dernier_jour": ("Descente du Dernier Jour", 4, (7, 6, 9, 9), "donjon", 216, "escalier aux murs rayés d'un trait par jour"),
    "verrous": ("Galerie des Verrous", 4, (4, 6, 6, 9), "donjon", 118, "élite : quatre portes-herses de cuivre, deux gardes"),
    "cuivre": ("Chambre du Cuivre", 4, (4, 10, 6, 12), "donjon", 118, "trésor : plaques gravées, coffres, sabliers d'apparat"),
    "tribune": ("Tribune du Serment", 3, (-1, 4, 1, 5), "histoire", 118, "balcon vitré au-dessus de l'arène"),
    # --- secrets, raccourcis
    "ombres": ("Salle des Ombres", 1, (-1, 4, 1, 6), "passage", 60, "chambre noire : le soleil dessine l'heure au sol"),
    "lune": ("Crypte de la Lune", 1, (2, 4, 4, 6), "secret", 60, "le même cadran, pour la nuit"),
    "contrebandier": ("Cache du Contrebandier", 1, (-6, 4, -5, 5), "secret", 60, "marchandises jamais déclarées, lettre, tapis"),
    "cellule": ("Cellule du Copiste", 2, (-5, 11, -3, 13), "secret", 92, "un lit, dix mille fois la même phrase"),
    "page": ("Chambre de la Page", 3, (-5, -8, -3, -6), "secret", 118, "une page sous verre, des semelles d'enfant"),
    "compteurs": ("Crypte des Compteurs", 4, (-1, -6, 1, -4), "passage", 118, "feu de repos, gardiens assis en cercle"),
    "escalier_o": ("Escalier des Compteurs", 4, (-14, 3, -12, 5), "passage", 500, "vis carrée de la surface au fond, raccourcis de l'ouest"),
    "escalier_e": ("Escalier des Porteurs", 4, (12, 3, 14, 5), "passage", 500, "vis carrée de la surface au fond, raccourcis de l'est"),
}
# portes : (salle a, salle b, case le long du bord commun, niveau, genre) ; genre : p24, p40, secret, voie, arche
PORTES = [
    ("porte_midi", "escalier_ombre", 0, 0, "p40"), ("escalier_ombre", "vestibule", 0, 1, "p40"),
    ("vestibule", "loge", -8, 1, "p24"), ("vestibule", "gourdes", -8, 1, "p24"), ("vestibule", "premier_grain", 0, 1, "p40"),
    ("premier_grain", "puits", 0, 1, "p40"),
    ("puits", "copistes", 0, 2, "p40"), ("copistes", "eau_comptee", 0, 2, "p40"), ("eau_comptee", "reflux", -9, 2, "p24"),
    ("reflux", "promesses", -12, 3, "p24"), ("promesses", "nef_penchee", 0, 3, "p40"), ("nef_penchee", "puits", 0, 3, "p40"),
    ("puits", "serment", 0, 4, "p40"), ("serment", "dernier_rayon", 0, 4, "p40"), ("dernier_rayon", "grand_livre", 0, 4, "p40"),
    ("grand_livre", "vannes", 14, 4, "p24"), ("grand_livre", "monte_charge", 14, 4, "p24"), ("puits", "compteurs", 0, 4, "p24"),
    ("puits", "porche_a", 0, 1, "p40"), ("porche_a", "caravanserail", 0, 1, "p40"), ("caravanserail", "magasins", -8, 1, "p24"),
    ("caravanserail", "nid", 0, 1, "p24"), ("nid", "escalier_o", -14, 1, "p24"),
    ("puits", "porche_b", 0, 1, "p40"), ("porche_b", "tablettes", 0, 1, "p40"), ("tablettes", "fours", 8, 1, "p24"),
    ("tablettes", "fosse", 0, 1, "p24"), ("fosse", "escalier_e", 12, 1, "p24"),
    ("puits", "porche_c", 0, 2, "p40"), ("porche_c", "rouleaux", 0, 2, "p40"), ("rouleaux", "echelles", -8, 2, "p24"),
    ("rouleaux", "scribes", 0, 2, "p24"), ("scribes", "escalier_o", -14, 2, "p24"),
    ("puits", "porche_d", 0, 2, "p40"), ("porche_d", "verrerie", 0, 2, "p40"), ("verrerie", "geants", 8, 2, "p24"),
    ("verrerie", "silence", 0, 2, "p24"), ("silence", "escalier_e", 12, 2, "p24"),
    ("puits", "porche_e", 0, 3, "p40"), ("porche_e", "citerne", 0, 3, "p40"), ("citerne", "quai", -8, 3, "p24"),
    ("citerne", "siphon", 0, 3, "p24"), ("siphon", "escalier_o", -14, 3, "p24"),
    ("puits", "porche_f", 0, 3, "p40"), ("porche_f", "jardin_verre", 0, 3, "p40"), ("jardin_verre", "serre", 8, 3, "p24"),
    ("jardin_verre", "oracle", 0, 3, "p24"), ("oracle", "escalier_e", 12, 3, "p24"),
    ("puits", "porche_g", 0, 4, "p40"), ("porche_g", "carriere", 0, 4, "p40"), ("carriere", "visages", -8, 4, "p24"),
    ("carriere", "couche", 0, 4, "p24"), ("couche", "escalier_o", -14, 4, "p24"),
    ("puits", "porche_h", 0, 4, "p40"), ("porche_h", "enigmes", 0, 4, "p40"), ("enigmes", "voix", 8, 4, "p24"),
    ("enigmes", "sphinge", 0, 4, "p24"), ("sphinge", "escalier_e", 12, 4, "p24"),
    ("puits", "seuil", 0, 2, "p40"), ("seuil", "pupitres", 0, 2, "p24"), ("pupitres", "neuf_sabliers", 0, 2, "p24"),
    ("neuf_sabliers", "contrepoids", 12, 2, "p24"), ("pupitres", "mure", 7, 2, "voie"), ("pupitres", "dettes", 7, 2, "voie"),
    ("contrepoids", "scelles", 14, 2, "p24"), ("scelles", "effondree", 10, 3, "p24"), ("scelles", "clos", 10, 3, "voie"),
    ("effondree", "lampes", 5, 3, "p24"), ("lampes", "dernier_jour", 9, 3, "p24"), ("dernier_jour", "verrous", 6, 4, "p24"),
    ("verrous", "dernier_rayon", 9, 4, "p24"), ("verrous", "cuivre", 5, 4, "p24"), ("puits", "tribune", 0, 3, "p24"),
    ("tribune", "dernier_rayon", 0, 3, "baie"),
    ("puits", "ombres", 0, 1, "p24"), ("ombres", "lune", 5, 1, "secret"), ("magasins", "contrebandier", 5, 1, "secret"),
    ("neuf_sabliers", "cellule", 12, 2, "secret"), ("nef_penchee", "page", -7, 3, "secret"),
]
# escaliers droits : salle -> (sens de la descente, niveau haut, niveau bas)
ESCALIERS = {"escalier_ombre": ("N", 0, 1), "reflux": ("S", 2, 3), "scelles": ("S", 2, 3), "dernier_jour": ("S", 3, 4)}
VIS = ("escalier_o", "escalier_e")
# rampes du puits : (niveau haut, niveau bas, premier palier k, nombre de tronçons, sens) ; k = angle / 15 degrés
RAMPES = [(1, 2, 19, 4, 1), (2, 3, 17, 5, -1), (3, 4, 19, 5, 1)]
# apparitions : (salle, monstre, niveaux, [(dx, dy, nombre)], repaire)
AILES = [
    ("Aile des Caravanes", "scorpionceau_des_dunes", (70, 76), "caravanserail", [(-120, -190, 4), (120, -190, 4), (-120, 190, 4), (120, 190, 4)], "nid", "La dernière caravane a été déchargée en courant : les ballots sont ouverts, les bâts sont encore sanglés."),
    ("Aile des Potiers", "chacal_sentinelle", (74, 80), "tablettes", [(-110, -190, 4), (110, -190, 3), (-110, 190, 3), (110, 190, 4)], "fosse", "Le jour où l'argile a manqué d'eau, les potiers ont fini les tablettes avec leur salive, puis à sec."),
    ("Aile des Rouleaux", "momie_archiviste", (80, 86), "rouleaux", [(-170, -130, 3), (0, 140, 3), (170, -130, 3), (170, 130, 3)], "scribes", "Les derniers scribes se sont assis à leur place, une tablette sur les genoux, et n'ont pas arrêté d'écrire."),
    ("Aile des Verriers", "sablier_errant", (84, 90), "verrerie", [(-170, 120, 3), (-170, -120, 3), (170, 120, 3), (170, -120, 3)], "silence", "On soufflait ici le verre des sabliers. Les bulles sont restées au bout des cannes."),
    ("Aile des Citernes", "ver_fouisseur", (90, 95), "citerne", [(-160, -190, 2), (160, -190, 2), (-160, 190, 2), (160, 190, 2), (0, 0, 1)], "siphon", "Chaque colonne porte la date et la hauteur de l'eau. Les traits descendent, puis s'arrêtent."),
    ("Aile du Jardin", "cobra_oracle", (94, 99), "jardin_verre", [(-160, -190, 2), (160, -190, 2), (-160, 190, 2), (160, 190, 2)], "oracle", "La foudre est entrée par un puits de lumière : le jardin a fondu debout, avec ses fruits."),
    ("Aile des Carriers", "colosse_ensable", (98, 103), "carriere", [(-150, -180, 1), (150, -180, 1), (-150, 180, 1), (150, 180, 1)], "couche", "On taillait des gardiens pour remplacer les hommes. Le dernier s'est relevé avant d'avoir un visage."),
    ("Aile des Questions", "sphinge_des_enigmes", (101, 105), "enigmes", [(-160, -190, 1), (160, -190, 1), (0, 190, 1)], "sphinge", "On entrait ici avec une question. La réponse coûtait un souvenir."),
]
DONJON = [("pupitres", "momie_archiviste", (92, 96), [(-150, -60, 3), (150, -60, 3), (0, 90, 2)]),
          ("contrepoids", "colosse_ensable", (96, 98), [(0, 60, 1)]),
          ("effondree", "scorpionceau_des_dunes", (95, 98), [(-90, -90, 4), (90, 90, 4)]),
          ("verrous", "chacal_sentinelle", (98, 101), [(0, -60, 2), (0, 90, 2)])]


def rect(s):
    c0, r0, c1, r1 = SALLES[s][2]
    return c0 * M - 40, r0 * M - 40, c1 * M + 40, r1 * M + 40


def centre(s):
    x0, y0, x1, y1 = rect(s)
    return (x0 + x1) / 2, (y0 + y1) / 2


def sol(s):
    return Z[SALLES[s][1]]


def haut(s):
    return SALLES[s][4] or H_NIV[SALLES[s][1]]


def porte_xy(p):
    """(x, y, rot) du milieu de la porte ; rot = sens de a vers b en degrés (0 = +X, 90 = +Y)."""
    a, b, c, niv, genre = p
    A, B = rect(a), rect(b)
    if A[2] == B[0]:
        return A[2], c * M, 0
    if A[0] == B[2]:
        return A[0], c * M, 180
    if A[3] == B[1]:
        return c * M, A[3], 90
    if A[1] == B[3]:
        return c * M, A[1], 270
    raise AssertionError(f"{a} et {b} ne se touchent pas")


def controler():
    noms = list(SALLES)
    for i, a in enumerate(noms):
        A = rect(a)
        assert abs(A[0]) <= 1240 and abs(A[1]) <= 1240 and abs(A[2]) <= 1240 and abs(A[3]) <= 1240, a
        for b in noms[i + 1:]:
            B = rect(b)
            if A[0] < B[2] and B[0] < A[2] and A[1] < B[3] and B[1] < A[3]:
                za, zb = sol(a), sol(b)
                assert za + haut(a) + 4 <= zb or zb + haut(b) + 4 <= za, f"{a} et {b} se chevauchent"
    for p in PORTES:
        x, y, rot = porte_xy(p)
        for s in p[:2]:
            X = rect(s)
            if rot in (0, 180):
                assert X[1] + 30 <= y <= X[3] - 30, p
            else:
                assert X[0] + 30 <= x <= X[2] - 30, p
            assert sol(s) <= Z[p[3]] <= sol(s) + haut(s), p
    cases = sum((r[2] - r[0] + 1) * (r[3] - r[1] + 1) for r in (v[2] for v in SALLES.values()))
    print(len(SALLES), "salles,", cases, "cases,", len(PORTES), "portes")


def dessiner(dossier):
    from PIL import Image, ImageDraw, ImageFont
    F = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"
    e, L, marge = 0.6, 2480, 70
    T = int(L * e) + 2 * marge
    fo = {n: ImageFont.truetype(F % b, n) for n, b in ((13, ""), (12, ""), (15, "-Bold"), (26, "-Bold"), (11, ""))}
    titres = {0: "Surface (0)", 1: "Niveau 1 : les Combles (-78)", 2: "Niveau 2 : les Rayons (-182)", 3: "Niveau 3 : les Citernes (-312)", 4: "Niveau 4 : le Fond (-442)"}

    def pt(x, y):
        return marge + (x + L / 2) * e, 60 + marge + (L / 2 - y) * e
    for niv in range(5):
        im = Image.new("RGB", (T, T + 60 + 50), (238, 226, 200))
        d = ImageDraw.Draw(im)
        d.text((marge, 18), "Archives Ensablées - " + titres[niv], (70, 48, 40), fo[26])
        for q in range(-15, 17):
            v = q * M - 40
            for a, b in ((pt(v, -1240), pt(v, 1240)), (pt(-1240, v), pt(1240, v))):
                d.line([a, b], (226, 212, 182))
        for s, (nom, n, _, usage, h, _d) in SALLES.items():
            touche = n == niv or s in VIS or s == "puits" or (s in ESCALIERS and niv in ESCALIERS[s][1:]) or (s == "dernier_rayon" and niv == 3)
            if not touche:
                continue
            x0, y0, x1, y1 = rect(s)
            coul = USAGES[usage][1]
            fond = tuple(int(c * 0.55 + 245 * 0.45) for c in coul)
            box = [*pt(x0, y1), *pt(x1, y0)]
            if s == "puits":
                if niv == 0:
                    d.ellipse([*pt(-RP, RP), *pt(RP, -RP)], outline=(40, 90, 140), width=3)
                    d.text(pt(0, 0), "coupole\ndu Grand Puits", (40, 90, 140), fo[15], anchor="mm", align="center")
                    continue
                d.rectangle(box, outline=(70, 48, 40), fill=(206, 190, 160), width=2)
                d.ellipse([*pt(-RP, RP), *pt(RP, -RP)], fill=fond, outline=(70, 48, 40), width=2)
                if niv < 4:
                    d.ellipse([*pt(-RG, RG), *pt(RG, -RG)], fill=(60, 48, 58))
                d.ellipse([*pt(-62, 62), *pt(62, -62)], fill=(214, 164, 90), outline=(120, 80, 50), width=3)
                for hz, bz, k0, nb, sens in RAMPES:
                    if niv == hz:
                        for q in range(nb):
                            a0 = (k0 + sens * (q + 1)) * 15
                            d.arc([*pt(-222, 222), *pt(222, -222)], -a0 - 7.5, -a0 + 7.5, (250, 220, 120), 12)
                if niv in (2, 3):
                    d.line([pt(-RG, 0), pt(-62, 0)] if niv == 2 else [pt(0, -RG), pt(0, -62)], (230, 200, 140), 8)
                    d.line([pt(62, 0), pt(RG, 0)] if niv == 2 else [pt(0, 62), pt(0, RG)], (230, 200, 140), 8)
            else:
                d.rectangle(box, fill=fond, outline=(70, 48, 40), width=3)
            if s in ESCALIERS:
                sens = ESCALIERS[s][0]
                for q in range(1, 10):
                    yy = y0 + (y1 - y0) * q / 10
                    d.line([pt(x0 + 30, yy), pt(x1 - 30, yy)], (120, 90, 70), 1)
            if s in VIS:
                d.rectangle([*pt(x0 + 44, y1 - 44), *pt(x1 - 44, y0 + 44)], outline=(120, 90, 70), width=2)
            cx, cy = pt((x0 + x1) / 2, (y0 + y1) / 2)
            large = (x1 - x0) * e
            mots, lignes = nom.split(), [""]
            for m in mots:
                if d.textlength((lignes[-1] + " " + m).strip(), fo[15]) > large - 8 and lignes[-1]:
                    lignes.append("")
                lignes[-1] = (lignes[-1] + " " + m).strip()
            if s == "dernier_rayon" and niv == 3:
                lignes = ["(vide de", "l'arène)"]
            if s == "puits":
                cy += 80
            d.multiline_text((cx, cy - 6), "\n".join(lignes), (40, 26, 26) if s != "puits" or niv == 4 else (250, 236, 206), fo[15], anchor="mm", align="center")
            d.text((cx, cy + 9 * len(lignes) + 4), f"{x1 - x0:.0f} x {y1 - y0:.0f}, h {h}", (70, 50, 46) if s != "puits" or niv == 4 else (230, 210, 180), fo[11], anchor="mm")
        for p in PORTES:
            if p[3] != niv:
                continue
            x, y, rot = porte_xy(p)
            l = {"p40": 20, "p24": 12, "voie": 12, "secret": 8, "baie": 30}[p[4]]
            a, b = ((x, y - l), (x, y + l)) if rot in (0, 180) else ((x - l, y), (x + l, y))
            d.line([pt(*a), pt(*b)], {"voie": (230, 60, 160), "secret": (40, 40, 40), "baie": (120, 190, 200)}.get(p[4], (255, 250, 236)), 9)
        for nom, mons, niveaux, halle, pts, rep, _t in AILES:
            if SALLES[halle][1] == niv:
                cx, cy = centre(halle)
                for q, (a, b, n) in enumerate(pts):
                    X, Y = pt(cx + a, cy + b)
                    d.ellipse([X - 11, Y - 11, X + 11, Y + 11], fill=(150, 40, 30), outline=(255, 240, 210), width=2)
                    d.text((X, Y), str(n), (255, 245, 225), fo[13], anchor="mm")
                X, Y = pt(cx, cy)
                d.text((X, Y + 42), f"{mons}\nniv. {niveaux[0]}-{niveaux[1]}", (130, 30, 24), fo[13], anchor="mm", align="center")
        for s, mons, niveaux, pts in DONJON:
            if SALLES[s][1] == niv:
                cx, cy = centre(s)
                for a, b, n in pts:
                    X, Y = pt(cx + a, cy + b)
                    d.ellipse([X - 11, Y - 11, X + 11, Y + 11], fill=(90, 20, 90), outline=(255, 240, 210), width=2)
                    d.text((X, Y), str(n), (255, 245, 225), fo[13], anchor="mm")
        # cotes
        for x0, x1, t in ((-1240, 1240, "2 480 studs (694 m)"),):
            a, b = pt(x0, -1240), pt(x1, -1240)
            d.line([(a[0], a[1] + 14), (b[0], b[1] + 14)], (70, 48, 40), 2)
            d.text(((a[0] + b[0]) / 2, a[1] + 26), t, (70, 48, 40), fo[13], anchor="mm")
        x = marge
        for u, (t, c) in USAGES.items():
            d.rectangle([x, T + 60, x + 22, T + 78], fill=tuple(int(v * 0.55 + 245 * 0.45) for v in c), outline=(70, 48, 40))
            d.text((x + 28, T + 61), t, (70, 48, 40), fo[13])
            x += 60 + d.textlength(t, fo[13])
        d.ellipse([x, T + 60, x + 18, T + 78], fill=(150, 40, 30))
        d.text((x + 24, T + 61), "apparition (nombre) ; trait rose : porte de voie ; noir : passage caché ; jaune : rampe", (70, 48, 40), fo[13])
        im = im.resize((int(im.width * 0.8), int(im.height * 0.8)), Image.LANCZOS)
        im.save(os.path.join(dossier, f"plan_niveau_{niv}.png"), optimize=True)


if __name__ == "__main__":
    controler()
    ici = os.path.dirname(os.path.abspath(__file__))
    d = os.path.join(ici, "../../preview/batiments/archives_ensablees")
    os.makedirs(d, exist_ok=True)
    dessiner(sys.argv[1] if len(sys.argv) > 1 else d)
