"""Liste des modèles du domaine cote_port : une ligne par modèle."""
import cote_port_interieurs as I
import cote_port_anse as N
import cote_port_lieux as L
import cote_port_mareval as M
import cote_port_quai as Q

COTE = ["cote_rocheuse", "falaises_calcaires"]
MODELES = []


def m(nom, titre, lot, cat, fn, notes, lod=True, biomes=COTE, **k):
    MODELES.append(dict(nom=nom, titre=titre, lot=lot, cat=cat, fn=fn, notes=notes, lod=lod, biomes=biomes, **k))


BOIS_P = {"Accent": "bois"}
_mais = dict(alias=M.MAISON)
m("mareval_maison_1_redents", "Maison du négociant", 1, "maison", M.maison_1, "Largeur 20. Pignon à redents, porte haute et palan.", **_mais)
m("mareval_maison_2_ardoise", "Maison d'ardoise", 1, "maison", M.maison_2, "Largeur 16. Façade d'ardoise, oriel de cuivre, pignon très pointu.", **_mais)
m("mareval_maison_3_accastilleur", "L'accastilleur", 1, "maison", M.maison_3, "Largeur 20, visitable. Pans de bois à deux encorbellements, étal.", plus={"interieur": "mareval_maison_3_interieur"}, alias=M.MAISON_V)
m("mareval_maison_4_poupe", "Le château de poupe", 1, "maison", M.maison_4, "Largeur 24. Façade faite de l'arrière d'un vaisseau.", alias=M.MAISON_N)
m("mareval_maison_5_tilda", "Maison de Tilda", 1, "maison", M.maison_5, "Largeur 20, visitable. Pignon en cloche, balcon et filet.", plus={"interieur": "mareval_maison_5_interieur"}, alias=M.MAISON_VP)
m("mareval_maison_6_vigie", "La vigie", 1, "maison", M.maison_6, "Largeur 16. Belvédère de cuivre au-dessus des toits.", **_mais)
m("mareval_maison_7_passage", "La maison du passage", 1, "maison", M.maison_7, "Largeur 24. Passage voûté de 8 studs vers la rue de derrière, toit brisé.", **_mais)
m("mareval_maison_8_flotte", "La maison de bois flotté", 1, "maison", M.maison_8, "Largeur 16. Planches de naufrage, faîte affaissé.", coul={"Accent": (96, 128, 140)}, alias=M.MAISON_F)

_quai = dict(max_pieces=8, alias={"WoodB": "Wood"})
_tex_q = {"Stone": "pierre_lisse"}                                  # blocs en relief : texture sans joints
m("quai_droit", "Quai droit", 1, "quai", Q.quai_droit, "Module 24 x 16, dessus à z 12, mer en -Y.", tex=_tex_q, **_quai)
m("quai_coin", "Quai d'angle", 1, "quai", Q.quai_coin, "Module 16 x 16, mer en -Y et +X, borne-lanterne.", tex=_tex_q, **_quai)
m("quai_escalier", "Escalier d'embarquement", 1, "quai", Q.quai_escalier, "Module 24 x 16, marches jusqu'à z 2,4.", tex=_tex_q, **_quai)
m("quai_cale", "Cale de halage", 1, "quai", Q.cale, "Module de 24 de large, pente de 28 studs vers la mer, cabestan.", tex=_tex_q, **_quai)
m("mareval_entrepot", "Entrepôt à palan", 1, "entrepot", Q.entrepot, "Bâtiment unique, 44 x 34, trois portes hautes sous guérite de levage.", max_pieces=8, alias={"WoodB": "Wood", "Moss": "Accent"})
m("mareval_grande_grue", "La grande grue", 1, "grue", Q.grande_grue, "Grue à deux roues de marche, volée de 27 studs au-delà du socle.", max_pieces=8, tex=_tex_q, alias={"WoodB": "Wood"})
m("chaine_tour_treuil", "Tour du Treuil", 1, "chaine", Q.tour_treuil, "Tour ouest : la chaîne sort en +X à z 14 et finit en x 22, z 5,4.", max_pieces=8, tex=_tex_q, alias={"WoodB": "Wood"})
m("chaine_tour_cloche", "Tour de la Cloche", 1, "chaine", Q.tour_cloche, "Tour est en ruine : la chaîne sort en -X et finit en x -21,4, z 5,4.", max_pieces=8, tex=_tex_q, alias={"WoodB": "Wood"})
m("chaine_travee", "Chaîne du port", 1, "chaine", Q.chaine, "Travée de 48 studs sur flotteurs, à répéter suivant X ; chaîne à z 5,4 (poser à la hauteur de l'eau moins 2).", max_pieces=5)

_int = dict(lod=False, max_pieces=8)
m("mareval_maison_3_interieur", "L'accastilleur, intérieur", 1, "interieur", I.accastilleur, "Même origine que la maison 3. À charger à moins de 120 studs.", **_int)
m("mareval_maison_5_interieur", "Maison de Tilda, intérieur", 1, "interieur", I.tilda, "Même origine que la maison 5. Table mise pour deux, second bol retourné.", **_int)

_uni_b = dict(max_pieces=8, alias={"Rope": "Wood", "Moss": "Accent", "Sail": "Wall", "Trim": "Roof"})
m("capitainerie", "Capitainerie et bureau du passeur", 2, "lieu", L.capitainerie, "Visitable, deux portes : la capitainerie à gauche, le passeur à droite. Tour des marées à cadrans.", plus={"interieur": "capitainerie_interieur"}, **_uni_b)
m("capitainerie_interieur", "Capitainerie, intérieur", 2, "interieur", L.capitainerie_int, "Douanes, bureau d'Orsa Venn (trappe), salle des cartes à l'étage.", **_int)
m("auberge_ancre", "Auberge de l'Ancre dormante", 2, "lieu", L.auberge, "Visitable. Rez de craie, étage à pans de bois, proue sculptée en enseigne à l'angle sud-est.", plus={"interieur": "auberge_ancre_interieur"}, **_uni_b)
m("auberge_ancre_interieur", "Auberge, intérieur", 2, "interieur", L.auberge_int, "Grande salle à galerie, bar en flanc de barque, tableau de contrats, estrade, trois couchettes.", **_int)
m("chantier_naval_halle", "Halle du chantier naval", 2, "lieu", L.chantier, "Halle ouverte de 68 x 34 ; poser la coque au même point.", max_pieces=8)
m("chantier_naval_coque", "Coque en construction", 2, "lieu", L.coque, "Coque de 54 studs sur tins, bordé inachevé.", max_pieces=3, ratio2=0.16)
m("semaphore_tour", "Sémaphore de Haut-Vent", 2, "lieu", L.semaphore, "Tour à escalier extérieur ; plate-forme à z 44. Poser le régulateur sur le point pivot_regulateur.", max_pieces=8, alias={"WoodB": "Wood"})
_bras = dict(max_pieces=5, base=False, fin=True, ratio2=0.3, plus={"base_libre": True})
m("semaphore_regulateur", "Grand bras du sémaphore", 2, "lieu", L.regulateur, "Origine au pivot ; tourne autour de Y. Indicateurs aux points pivot_gauche et pivot_droit.", **_bras)
m("semaphore_indicateur", "Petit bras du sémaphore", 2, "lieu", L.indicateur, "Origine au pivot ; à poser deux fois.", **_bras)

_an = dict(repare=True, max_pieces=6, tex={"Stone": "pierre_lisse"}, alias={"Trim": "Roof", "Rope": "Wood", "Sail": "Stone", "Wall": "Stone", "Moss": "Accent"})
for _i, (_f, _t, _n) in enumerate((
        (N.anse_1, "la Barque retournée", "Coque de 30 studs retournée, porte percée dans le tableau arrière."),
        (N.anse_2, "les Jumelles", "Deux petites coques côte à côte sur un mur de bois flotté."),
        (N.anse_3, "la Haute-Paille", "Cabane sur pilotis (plancher à z 9), séchoir à poissons dessous."),
        (N.anse_4, "la Courbée", "Craie et ardoise, très penchée, étayée de côtes de baleine ; poser anse_dune_a contre le mur -X."),
        (N.anse_5, "le Château-de-poupe", "Arrière de navire redressé en maison, mât scié et vigie.")), 1):
    m(f"anse_maison_{_i}", f"Anse-aux-Mouettes, {_t}", 3, "maison", _f, _n + " Vent venant de -X.", **_an)
m("anse_fumoir", "Fumoir à poisson", 3, "lieu", N.fumoir, "Porte ouverte sur les rangs de poissons, braises, lanterneau à abat-son.", **_an)
m("anse_chapelle", "Chapelle des marins", 3, "lieu", N.chapelle, "Clocher-mur à deux cloches, porche en étraves, ex-voto, rames des disparus. Non visitable.", repare=True, max_pieces=8, alias={"Trim": "Roof", "Rope": "Wood", "Moss": "Accent"})
m("anse_sechoir_poisson", "Séchoir à poissons", 3, "petit", N.sechoir_poisson, "", ratio=9, ratio2=9, max_pieces=5)
m("anse_sechoir_filets", "Séchoir à filets", 3, "petit", N.sechoir_filets, "", ratio=9, ratio2=9, max_pieces=5)
m("anse_dune_a", "Dune adossée, grande", 3, "petit", N.dune_a, "26 x 9, haute de 6 : poser le dos (+Y) contre un mur, côté vent.", repare=True, max_pieces=2)
m("anse_dune_b", "Dune adossée, petite", 3, "petit", N.dune_b, "15 x 6, haute de 3.", repare=True, ratio2=.16, max_pieces=2)
