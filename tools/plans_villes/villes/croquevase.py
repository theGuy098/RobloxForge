"""Croquevase : une levée entre deux eaux dormantes, une souche grande comme une colline, et derrière, une ville d'îlots où l'on vit en barque."""
import heapq
import math

import numpy as np
import shapely
from shapely.geometry import LineString, MultiPoint, Point, Polygon
from shapely.geometry.polygon import orient
from shapely.ops import nearest_points, unary_union

from moteur import Ville, polygone, tache, troncon

EAU = 16.5  # le marais ; le fleuve coule 1,5 stud plus bas
MAISONS = {
    "croquevase_maison_pilotis": (28, 24, 32, "P1", "Sur six pieux, galerie devant, trappe à barque dessous. Habillages : nasses ; lanternes et bols"),
    "croquevase_maison_haute": (22, 24, 46, "P1", "Étroite, trois niveaux qui débordent l'un sur l'autre, échelle de crue peinte sur l'angle"),
    "croquevase_maison_barque": (36, 22, 26, "P1", "Une grande barque retournée sert de toit, quille en faîtage, hublots dans la coque"),
    "croquevase_maison_double": (44, 24, 30, "P1", "Deux logis reliés par un porche où l'on amarre"),
    "croquevase_maison_vannier": (28, 24, 28, "P1", "Murs d'osier et de vase séchée, toit de roseau qui descend bas. Habillages : paniers ; bottes de roseau"),
    "croquevase_maison_anguilles": (30, 24, 30, "P1", "Cheminée large en brique noire, perches d'anguilles sous l'auvent"),
    "croquevase_maison_souche": (28, 28, 34, "P2", "Taillée dans une petite souche, toit de bardeaux en spirale", True),
    "croquevase_maison_champignon": (26, 26, 38, "P2", "Ronde, chapeau de champignon séché en guise de toit, œil-de-bœuf vert", True),
    "croquevase_maison_alambic": (30, 28, 42, "P2", "Trois cheminées de cuivre, serre d'herbes contre le mur sud, tuyaux sur la façade"),
    "croquevase_maison_equerre": (38, 32, 32, "P2", "En L autour d'un petit bassin à lotus"),
    "croquevase_maison_penchee": (24, 24, 40, "P2", "Elle s'enfonce d'un côté depuis cent ans ; étais, cales, porte refaite droite"),
    "croquevase_maison_tourbier": (32, 26, 24, "P2", "Basse, murs de tourbe, toit d'herbe. Habillages : briques de tourbe ; cages à grenouilles"),
    "croquevase_maison_galerie": (34, 28, 36, "P3", "Galerie couverte sur trois côtés, rideaux de perles contre les vapeurs"),
    "croquevase_maison_noyee": (30, 26, 30, "P3", "L'ancien rez-de-chaussée est sous l'eau : on entre par l'étage, marches qui descendent dans le noir"),
    "croquevase_hangar_barque": (20, 26, 18, "P2", "Hangar ouvert à une barque, rames pendues"),
    "croquevase_sechoir": (22, 14, 20, "P2", "Séchoir. Habillages : anguilles ; lotus ; tourbe"),
}
PALETTE = {n: {"croquevase_maison_noyee": .6, "croquevase_maison_galerie": .7, "croquevase_hangar_barque": .9, "croquevase_sechoir": .8}.get(n, 1) for n in MAISONS}
PALETTE["cabane_marais_pilotis"] = .5
METIERS = {  # îlot : (point près de son milieu, vedettes)
    "Île aux Alambics": ((17870, 16600), ("alambic", "champignon")), "Île aux Draps": ((17840, 16420), ("galerie", "equerre")),
    "Île aux Anguilles": ((17800, 16880), ("anguilles", "sechoir")), "Île aux Vanniers": ((17960, 16330), ("vannier", "pilotis")),
    "Île aux Lotus": ((18020, 16560), ("equerre", "haute")), "Île de la Tourbe": ((18100, 16760), ("tourbier", "sechoir")),
    "Île des Calfats": ((17940, 16900), ("barque", "hangar")), "Île Penchée": ((17720, 16300), ("penchee", "noyee")),
    "Île des Souches": ((17990, 16740), ("souche", "double")), "Île aux Grenouilles": ((18120, 16420), ("tourbier", "vannier")),
}


def dessiner():
    v = Ville("croquevase", "Croquevase", 41, maille=20, flane=.45, noms_rues=[
        "Ruelle des Raquettes", "Ruelle du Masque", "Ruelle aux Lampes", "Ruelle du Sec", "Ruelle de la Louche", "Ruelle des Vapeurs", "Ruelle du Vieux Pieu",
        "Ruelle des Bottes", "Ruelle du Héron", "Ruelle de l'Osier", "Ruelle du Dernier Étage", "Ruelle de la Crue", "Ruelle des Sangsues", "Ruelle du Fond", "Ruelle aux Joncs", "Ruelle du Crapaud", "Ruelle de la Marmite", "Ruelle du Sac", "Ruelle des Pieds secs", "Ruelle du Tamis"])
    v.fourchette = (250, 400)
    v.teintes = {"Wood": [[74, 66, 54], [90, 81, 64], [66, 72, 62], [98, 84, 70]], "Roof": [[70, 78, 66], [92, 84, 62], [58, 66, 64], [106, 92, 72]]}
    for n, (a, b, h, pr, t, *rond) in MAISONS.items():
        v.proposer(n, a, b, h, "maison" if "maison" in n else "dépendance", t, pr, ronde=bool(rond))
    P = v.proposer
    P("auberge_croquevase", 54, 36, 46, "auberge et tableau de contrats", "Auberge sur pieux, salle au-dessus de l'eau, plancher de verre épais au milieu ; fumée verte", "P1", visitable=True)
    P("halle_aux_remedes", 62, 36, 38, "halle et marché, coffre de ville", "Halle basse à toit de roseau en vagues, étals d'herbes et de fioles, coffre dans une cuve de cuivre", "P1", visitable=True)
    P("officine_ysme", 46, 38, 56, "maison du maître, quatrième feu", "Officine de l'apothicaire Ysmé : grand alambic au milieu, trois étages d'étagères, feu de vase vert au sous-sol", "P1", visitable=True)
    P("forge_croquevase", 40, 32, 34, "forge", "Forge sur la terre sèche, soufflet mû par une roue à tourbe, porte en fer rouillé", "P1", visitable=True)
    P("embarcadere_passeur", 48, 34, 26, "écurie du passeur : barques et mules", "Hangar à barques d'un côté, trois stalles à mules de l'autre, cloche de brume", "P1", visitable=True)
    P("maison_des_draps", 44, 32, 36, "guérisseuse", "Maison de soins : draps qui sèchent sur le toit plat, lits visibles par les fenêtres, encens contre les vapeurs", "P2", visitable=True)
    P("poste_de_la_levee", 30, 26, 48, "poste de garde", "Corps de garde sur pieux et guet à lanterne, raquettes à prêter", "P1", visitable=True)
    P("maison_sans_pont", 34, 30, 40, "porte fermée qui intrigue", "Seule sur son îlot, aucun pont, aucune barque ; un bol propre et plein sur la marche", "P1")
    P("tour_aux_roseaux", 24, 24, 96, "repère, mesure de l'eau", "Tour de perches liées, règle de crue haute de 40, lanterne rose lotus au sommet, escalier en colimaçon", "P1", ronde=True)

    # La souche borde le fleuve sans le toucher ; la place est une digue entre son bassin et le marais.
    sx, sz = 17436, 16634
    R = v.R
    lit = []
    for i in range(0, len(R.Z), 3):  # le fleuve figé, tel que relevé : on n'y touche pas
        w = np.where(R.eau[i])[0]
        if len(w) and abs(R.Z[i] - sz) < 520:
            lit.append((float(R.X[w].min()), float(R.X[w].max()), float(R.Z[i])))
    fleuve = Polygon([(a, z) for a, b, z in lit] + [(b, z) for a, b, z in lit[::-1]]).buffer(6)
    assise = tache(sx, sz, 156, 156, irr=.03, n=24).difference(fleuve.buffer(10))
    v.terrasser(assise, 17, 30, "Assise de la Souche : creuser la rive est de 5 à 11 studs. Une berge de 10 studs reste entre elle et le fleuve, qui ne bouge pas.")
    levee = Polygon([(17522, 16452), (17552, 16512), (17578, 16580), (17592, 16655), (17600, 16740), (17656, 16752), (17654, 16660), (17636, 16580), (17612, 16504), (17586, 16432)])
    v.terrasser(levee, 21.5, 30, "Dessus de la levée, en pente douce vers les deux eaux.")
    v.creuser("Bassin de la Souche", max((lambda g: getattr(g, "geoms", [g]))(tache(sx, sz, 146, 142, irr=.05, n=26, graine=3).difference(Point(sx, sz).buffer(100)).difference(levee.buffer(3)).difference(fleuve.buffer(20))), key=lambda q: q.area), 6, EAU, "Eau immobile au pied du tronc, au même niveau que le marais ; elle ne rejoint pas le fleuve.")
    v.definir_place("Levée aux Bols", levee)
    miroir = tache(17740, 16590, 92, 128, 6, n=18, irr=.10, graine=5)

    # Les îlots : cellules irrégulières, séparées par les canaux.
    T = Polygon([(17600, 16340), (17700, 16240), (17830, 16190), (17970, 16210), (18090, 16300), (18170, 16440), (18200, 16610), (18160, 16790), (18060, 16930), (17920, 17010),
                 (17800, 16985), (17720, 16900), (17672, 16790)])
    germes = [p for p, _ in METIERS.values()] + [(17730, 16415), (17730, 16770), (17860, 16250), (17890, 16740), (18140, 16590), (17920, 16480), (18050, 16880), (18030, 16240), (18030, 16440)]
    cellules = [c for c in shapely.voronoi_polygons(MultiPoint(germes), extend_to=T.envelope).geoms]
    bord = T.buffer(-30).buffer(48).buffer(-18)
    ilots = []
    for c in cellules:
        g = c.intersection(bord).difference(miroir.buffer(6)).buffer(-26).buffer(15.5)  # 21 studs d'eau entre deux îlots, angles ronds
        g = max(getattr(g, "geoms", [g]), key=lambda q: q.area)
        if g.area > 2500:
            ilots.append(g.simplify(1.2))
    seul = min(ilots, key=lambda g: g.distance(Point(18140, 16590)))
    ilots[ilots.index(seul)] = petit = seul.centroid.buffer(1).union(tache(seul.centroid.x + 8, seul.centroid.y, 40, 34, 20, graine=8))
    petit = max(getattr(petit, "geoms", [petit]), key=lambda q: q.area)
    ilots = [petit if g.contains(petit.centroid) else g for g in ilots]
    marais = unary_union([bord, miroir.buffer(2)]).difference(unary_union(ilots)).difference(levee)
    marais = max(getattr(marais, "geoms", [marais]), key=lambda q: q.area)
    v.creuser("Canaux et Miroir aux Bols", marais, 5, EAU, "Sol naturel de 16 à 22 : on creuse peu, les îlots restent à leur hauteur.")

    # Terre ferme : trois routes figées se rejoignent au pied de la souche.
    v.ajouter_rue("Route des Roseaux", troncon("route_des_roseaux", (17272, 16607), 640, sens=-1), 12, "secondaire", exterieure=True)
    v.ajouter_rue("Route de Braise", troncon("route_de_braise", (17261, 16613), 640), 12, "secondaire", exterieure=True)
    v.ajouter_rue("Piste du Mirage", troncon("piste_du_mirage", (17225, 16634), 560, sens=-1), 10, "secondaire", exterieure=True)
    v.rue("Chaussée de la Levée", [(17252, 16570), (17292, 16494), (17384, 16462), (17532, 16458)], 18, "principale", libre=True)
    noms_ilots, iles = {}, {}
    for nom, (pt, _) in METIERS.items():
        k = min(range(len(ilots)), key=lambda i: ilots[i].distance(Point(pt)) + (1e6 if i in noms_ilots or ilots[i] is petit else 0))
        noms_ilots[k] = nom
    reste = iter(["Île aux Lampes", "Île du Sel perdu", "Île des Filets", "Île aux Prunes", "Île du Pieu noir", "Île Basse", "Île des Rameurs", "Île aux Canards", "Île du Vieux Bac"])
    for k, g in enumerate(ilots):
        if g is petit:
            continue
        nom = noms_ilots.get(k) or next(reste)
        iles[nom] = g
        axe = list(orient(g.buffer(-4), 1.0).simplify(1).exterior.coords)
        v.ajouter_rue("Ponton de l'" + nom, axe, 8, "ruelle", sol="planches sur pieux")

    # Ponts en dos d'âne : assez pour circuler, jamais assez pour se passer de barque.
    def relier(a, b, i, nom=None):
        p, q = nearest_points(a, b)
        ux, uz = q.x - p.x, q.y - p.y
        L = math.hypot(ux, uz)
        ux, uz = ux / L, uz / L
        v.ajouter_rue(nom or f"Pont {i}", [(p.x - ux * 4, p.y - uz * 4), (q.x + ux * 4, q.y + uz * 4)], 7, "pont", pont=True, sol="dos d'âne, 7 studs libres au-dessus de l'eau")
    noms = list(iles)
    paires = sorted((iles[a].distance(iles[b]), a, b) for i, a in enumerate(noms) for b in noms[i + 1:] if iles[a].distance(iles[b]) < 26)
    groupe = {n: n for n in noms}

    def chef(n):
        while groupe[n] != n:
            n = groupe[n]
        return n
    v.alea.shuffle(paires)
    k = 0
    for d, a, b in paires:
        neuf = chef(a) != chef(b)
        if neuf or v.alea.random() < .22:
            groupe[chef(a)] = chef(b)
            k += 1
            relier(iles[a], iles[b], k)
    nord, sud = min(noms, key=lambda n: iles[n].distance(Point(17650, 16420))), min(noms, key=lambda n: iles[n].distance(Point(17670, 16770)))
    v.rue("Passage du Nord", [(17596, 16474), tuple(nearest_points(iles[nord].buffer(-4), Point(17596, 16474))[0].coords[0])], 8, "pont", libre=True, pont=True)
    v.rue("Passage du Sud", [(17648, 16738), tuple(nearest_points(iles[sud].buffer(-4), Point(17648, 16738))[0].coords[0])], 8, "pont", libre=True, pont=True)

    v.rue("Ponton de la Souche", [(17546, sz), (17592, sz)], 18, "pont", libre=True, pont=True, sol="ponton du modèle souche_noyee")
    v.perspective("Mont Ardent", 11000, 5250, (17592, 16560), 330, 26)
    U = v.unique
    U("souche_noyee", sx, sz, vers=90, raison="elle a retenu l'eau des crues dans le creux de l'est ; son ponton arrive sur la levée", titre="La Souche", recherche=0, eau=True, sur_rue=True, isole=True, sur_pilotis=True, marge=0, denivele=40)
    v.lots[-1]["sol"] = EAU + .5
    U("auberge_croquevase", 17612, 16396, vers="place", raison="au bout de la chaussée, premier plancher sec", service="auberge", titre="Auberge du Plancher", recherche=70)
    U("halle_aux_remedes", 17600, 16795, vers="place", raison="les barques déchargent derrière, le marché ouvre sur la levée", service="halle", titre="Halle aux Remèdes", recherche=70, eau=True, sur_pilotis=True)
    v.services["coffre"] = v.services["halle"]
    U("officine_ysme", 17860, 16600, vers=(17740, 16590), raison="en face de la levée, de l'autre côté du Miroir ; son feu se reflète dans l'eau", service="maitre", titre="Officine d'Ysmé", recherche=70)
    U("tour_aux_roseaux", 17840, 16480, vers="rue", raison="on lit la crue de toute la ville", titre="Tour aux Roseaux", recherche=80)
    U("forge_croquevase", 17350, 16440, vers="rue", raison="seul endroit assez sec pour un foyer", service="forge", titre="Forge du Sec", recherche=70)
    U("embarcadere_passeur", 17680, 16430, vers="rue", raison="entre la terre et l'eau : on change de monture ici", service="ecurie", titre="Embarcadère du passeur", recherche=90, eau=True, sur_pilotis=True)
    U("poste_de_la_levee", 17300, 16550, vers="rue", raison="tient les trois routes et le pont", service="garde", titre="Poste de la Levée", recherche=60)
    U("maison_des_draps", 17840, 16420, vers="rue", raison="îlot calme, l'air y est le moins chargé", service="hospice", titre="Maison des Draps", recherche=90)
    U("maison_sans_pont", petit.centroid.x, petit.centroid.y, vers=270, raison="on n'y va qu'en barque, et personne ne vous y mène", service="porte_fermee", titre="Maison sans pont", recherche=20, isole=True, marge=2)

    # Terre ferme : la Rive Haute sur la levée, et le Faubourg d'en Face de l'autre côté du fleuve.
    haute = Polygon([(17175, 16150), (17330, 16110), (17520, 16120), (17600, 16190), (17590, 16290), (17530, 16400), (17430, 16440), (17300, 16500), (17215, 16470), (17165, 16330)])
    enface = Polygon([(17180, 16690), (17262, 16770), (17290, 16880), (17150, 16900), (17030, 16880), (16880, 16880), (16860, 16790), (16990, 16700), (17090, 16650)])
    rh = v.tisser(haute, 84, 8, "ruelle", kp=1.0, boucles=.8, nombre=12, prefixe="Ruelle")
    rh += v.tisser(enface, 82, 8, "ruelle", kp=1.4, boucles=.7, nombre=6, prefixe="Ruelle")
    # Maisons
    for nom, g in iles.items():
        vedettes = [m for m in MAISONS if any(q in m for q in METIERS.get(nom, (0, ()))[1])]
        v.border(["Ponton de l'" + nom], v.assortiment(PALETTE, 9, vedettes, nom), ecart=(3, 9), retrait=(1, 4), tourne=5, cotes=(1,), forme=g, doublon=84, quartier=nom, marge=1.8, essais=9)
    dehors = bord.buffer(46).difference(bord.buffer(-9)).difference(miroir.buffer(20)).difference(Polygon([(17500, 16100), (17690, 16100), (17690, 17000), (17500, 17000)]))
    for nom in iles:
        v.border(["Ponton de l'" + nom], v.assortiment({n: p for n, p in PALETTE.items() if n not in ("croquevase_maison_tourbier", "croquevase_maison_souche")}, 9, graine=nom + "x"),
                 ecart=(4, 14), retrait=(0, 2), tourne=5, cotes=(-1,), forme=dehors, doublon=92, essais=9, eau=True, quartier="La Frange", pilotis=EAU + 3)
    terre = haute.union(enface).buffer(26)
    for r in ["Chaussée de la Levée", "Route de Braise", "Route des Roseaux", "Piste du Mirage"] + rh:
        v.border([r], v.assortiment(PALETTE, 10, graine=r), ecart=(5, 16), retrait=(2, 8), tourne=9, forme=terre, doublon=96, essais=9, quartier="Rive Haute")
    v.elaguer(rh)

    # Les barques : elles suivent les canaux, donc les bords des cellules.
    aretes = {}
    for c in cellules:
        l = [tuple(np.round(q)) for q in c.exterior.coords]
        for a, b in zip(l, l[1:]):
            m = LineString([a, b]).intersection(bord.buffer(-6).difference(miroir))
            for s in getattr(m, "geoms", [m]):
                if s.geom_type == "LineString" and s.length > 8:
                    a2, b2 = (tuple(np.round(q)) for q in (s.coords[0], s.coords[-1]))
                    aretes.setdefault(a2, {})[b2] = aretes.setdefault(b2, {})[a2] = s.length
    centre = (17740.0, 16590.0)
    for n in list(aretes):
        if miroir.distance(Point(n)) < 14:
            aretes.setdefault(centre, {})[n] = aretes[n][centre] = math.dist(n, centre)
    cles = list(aretes)
    for i, a in enumerate(cles):  # deux bouts presque confondus sont le même carrefour
        for b in cles[i + 1:]:
            if 0 < math.dist(a, b) < 16:
                aretes[a][b] = aretes[b][a] = math.dist(a, b)

    def voguer(a, b):
        a, b = (min(aretes, key=lambda n: math.dist(n, q)) for q in (a, b))
        vu, tas = {}, [(0, a, None)]
        while tas:
            d, n, av = heapq.heappop(tas)
            if n in vu:
                continue
            vu[n] = av
            if n == b:
                break
            for m, w in aretes[n].items():
                heapq.heappush(tas, (d + w, m, n))
        r, n = [], b
        while n is not None and n in vu:
            r.append(n)
            n = vu[n]
        return r[::-1]
    petit_c = (petit.centroid.x - 60, petit.centroid.y)
    lignes = []
    for nom, etapes in (("Ligne des Lotus", [(17680, 16480), centre, (17940, 16540), petit_c, (18080, 16660)]),
                        ("Ligne des Anguilles", [centre, (17820, 16800), (17860, 16960), (17990, 16860)]),
                        ("Ligne des Vanniers", [centre, (17800, 16350), (17940, 16270), (18070, 16360), (18080, 16480)])):
        axe = []
        for a, b in zip(etapes, etapes[1:]):
            axe += voguer(a, b)[0 if not axe else 1:]
        if len(axe) > 1:
            lignes.append({"nom": nom, "axe": [[int(q[0]), int(q[1])] for q in axe], "arrets": [[int(axe[0][0]), int(axe[0][1])], [int(axe[-1][0]), int(axe[-1][1])]]})
    v.infos["lignes_eau"] = lignes

    # Végétation, lumière, habitants
    roseaux = bord.buffer(104).difference(bord.buffer(50)).intersection(Polygon([(17870, 16080), (18450, 16080), (18450, 17000), (18000, 17070)]))
    v.zone("La Roselière", "roseliere", max(getattr(roseaux, "geoms", [roseaux]), key=lambda q: q.area), note="roseaux de 8 à 12 studs, sentiers de planches cachés")
    arbres = {"Arbre_saule_tetard_01": 3, "Arbre_saule_tetard_02": 3, "Arbre_saule_tetard_03": 2, "arbre_tordu_c": 2, "croquevase_aulne_noye": 3, "champi_cloche_geant": .5}
    P("croquevase_aulne_noye", 24, 24, 52, "arbre mort debout", "Aulne mort blanchi, branches cassées, mousse pendante ; trois formes ; fait les murs du paysage", "P1")
    v.semer(unary_union(list(iles.values())).buffer(-34), {"Arbre_saule_tetard_01": 2, "Arbre_saule_tetard_03": 2, "croquevase_aulne_noye": 1}, pas=30, tronc=13)
    v.semer(Polygon([(16750, 15950), (18400, 15950), (18400, 17250), (16750, 17250)]).difference(bord.buffer(56)).difference(Point(sx, sz).buffer(190)).difference(levee.buffer(70)), arbres, pas=44, tronc=15)
    v.eclairer(["Chaussée de la Levée", "Route de Braise", "Route des Roseaux"], 80)
    v.eclairer([r for r in v.rues if r.startswith("Ponton")], 105, 1)
    for i in range(9):  # les bols du soir, sur les deux bords de la levée
        a = LineString([(17548, 16500), (17574, 16580), (17588, 16660), (17598, 16726)]).interpolate(i / 8, normalized=True)
        v.point("bol", a.x + 3, a.y, "bol propre et plein")
    v.pnj("officine_ysme", "Apothicaire Ysmé", "maître du quatrième feu", "nuit et soir")
    v.pnj((17586, 16634), "Mère Corvane", "elle parle sans vous regarder", "à la tombée du jour")
    v.pnj("auberge_croquevase", "aubergiste", "tableau de contrats", "toujours")
    v.pnj("embarcadere_passeur", "passeuse", "barques et mules", "jour")
    v.pnj("forge_croquevase", "forgeronne", "réparations, raquettes ferrées", "jour")
    v.pnj("poste_de_la_levee", "garde de la levée", "prête masques et raquettes", "toujours")
    v.pnj("maison_des_draps", "guérisseuse", "soins", "toujours")
    v.pnj("halle_aux_remedes", "marchande de fioles", "marché, coffre", "jour")
    v.pnj((17628, 16690), "porteur de bols", "remplit les bols chaque soir, ne répond pas", "soir")
    v.histoire("poste_de_la_levee", "c3_02 La ville dans la souche", "on entre sans être regardé")
    v.histoire("officine_ysme", "c3_03 Le feu de vase", "masque contre les vapeurs, haute alchimie", 14, 10)
    v.histoire((17652, 16600), "c3_04 Des noms sur l'eau", "les lanternes partent du bord du Miroir")
    v.histoire("maison_sans_pont", "c3_07 Prêter l'oreille", "on vient vous chercher en barque", 12, 6)
    v.histoire("maison_des_draps", "c3_08 La même brûlure", "un bandage que l'on change", 12, 10)
    v.reperes_locaux += [{"nom": "La Souche", "x": sx, "z": sz, "hauteur": 200}]
    v.repere_local("tour_aux_roseaux", hauteur=94)
    v.point("arrivee", 17246, 16590, "arrivée du passeur")
    v.arrivee = {"x": 17133, "z": 16136, "par": "Route de Braise au nord, Route des Roseaux à l'ouest, Piste du Mirage au sud"}
    v.infos.update({
        "reperes_absents": ["Souche Noyée"],
        "sous_titre": f"La ville que la souche a retenue : {len(ilots)} îlots, trois lignes de barques",
        "croquis": {"x": 17644, "z": 16690, "cap": 298, "haut": 52, "titre": "Depuis la Levée aux Bols, dos au marais, face à la Souche"},
        "couleurs": {"sol": ["#6f7a52", "#8a8a5e", "#a39a70", "#b5a887"], "eau": "#4c6a63", "rive": "#26352f", "ciel": ["#7f949b", "#d9cfc0"],
                     "murs": ["#6e6250", "#7d705a", "#5f6353"], "toits": ["#4b5145", "#6a5d46", "#3f4a47"]},
        "cadre": [16790, 16060, 18330, 17110],
        "ouvrages": [{"nom": "Barques", "genre": "trois lignes, barque plate de 6 × 16 pour quatre", "largeur": 16, "note": "tracés dans `lignes_eau` ; un départ par minute, ou barque louée"},
                     {"nom": "Ponts des îlots", "genre": "dos d'âne en bois", "largeur": 7, "note": "7 studs libres au milieu, pour laisser passer une barque et un rameur assis"},
                     {"nom": "Pont des Roseaux", "genre": "pont figé par Studio", "largeur": 12, "note": "(17223, 16635), tablier à 22, portée 70"}]})
    v.textes = {
        "pourquoi": "Il y a mille ans, l'arbre est tombé au bord du fleuve. Sa souche a retenu l'eau des crues derrière elle, dans le creux de l'est, et l'eau n'est jamais repartie. On est venu pour la tourbe et les lotus, puis on est resté : ici, dit-on, on ne meurt pas tout à fait.",
        "arrivee": "Trois routes se rejoignent au pied de la souche, haute de 220 studs. Le fleuve frotte ses racines d'un côté ; de l'autre, l'eau ne bouge plus. On longe le bassin par la Chaussée, on débouche sur la levée, et là seulement on découvre l'autre moitié : de l'eau plate, des îlots, des dizaines de lampes à hauteur de barque.",
        "place": "La Levée aux Bols est une digue longue et courbe, entre le bassin de la Souche et l'eau du marais. Le ponton qui sort du tronc arrive au milieu. Ce n'est pas une place où l'on se tient au milieu : on s'assoit sur les bords. À la **Nuit des Murmures**, chacun pose un bol éclairé sur le Miroir ; la foule tient sur la levée, les barques ferment le cercle.",
        "quartiers": ["**La Rive Haute**, sur la terre sèche, au nord : forge, auberge, maisons serrées. On y dort avec ses chaussures.",
                      "**Les Îlots** : un métier par île (alambics, draps, anguilles, vannerie, lotus, tourbe, calfats, souches). Le ponton fait le tour, les jardins sont au milieu, à l'abri des vapeurs.",
                      "**La Frange**, au bord extérieur : maisons sur pieux, face à la ville, dos à la roselière.",
                      "**Le Faubourg d'en Face**, rive ouest : ceux qui n'aiment pas l'eau."],
        "matieres": "Planches noircies, osier, vase séchée, roseau. Toits bas, gris-vert, souvent faits d'autre chose : une coque, un champignon, une souche. Lampes rose lotus sur l'eau, vert de vase aux fenêtres d'Ysmé.",
        "porte_fermee": "La Maison sans pont, seule sur son îlot de l'est. Aucune barque ne s'y arrête. Sur la marche, un bol propre, toujours plein.",
        "histoire": ["`c3_02` : l'entrée par la Chaussée, Mère Corvane au bout du ponton de la Souche.", "`c3_03` : l'Officine d'Ysmé, de l'autre côté du Miroir ; on y va en barque ou par trois ponts.",
                     "`c3_04` : les lanternes partent du bord de la levée.", "`c3_07` : une barque vient vous chercher, et s'arrête à la Maison sans pont.", "`c3_08` : à la Maison des Draps."],
        "lumieres": "Une lampe tous les 105 studs autour de chaque îlot, posée bas : elle éclaire l'eau, pas le ciel. Neuf bols sur la levée, remplis chaque soir."}
    return v
