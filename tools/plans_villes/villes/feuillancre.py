"""Feuillancre : une feuille posée dans les arbres. Une grande nervure, des nervures de côté, des planchers autour des troncs ; on arrive par en dessous."""
import math

import numpy as np
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

from moteur import Ville, lisser, tache, troncon

CX, CZ = 24690, -8238  # la fleur, au bout de la Route des Racines
SOL = 12.0
PLACE = 52.0  # plancher de la place : 40 studs au-dessus du sol
AXE = 299  # cap de la grande nervure : la Cathédrale est au bout
MAISONS = {
    "feuillancre_maison_nid": (26, 26, 24, "P1", "Ronde, tressée de branches vivantes, porte ovale. Habillages : mousse ; fleurs ; plumes", True),
    "feuillancre_maison_feuille": (28, 26, 26, "P1", "Une seule feuille géante sert de toit, l'eau coule le long de la nervure jusqu'à une jarre"),
    "feuillancre_maison_goutte": (24, 24, 34, "P1", "En forme de goutte, pendue à une branche, le bas touche à peine le plancher", True),
    "feuillancre_maison_bambou": (28, 24, 28, "P1", "Bambou fendu, volets qui se lèvent, galerie devant. Habillages : nattes ; lanternes"),
    "feuillancre_maison_etages": (24, 24, 42, "P1", "Trois petits étages décalés autour d'une branche, échelle dehors et escalier dedans"),
    "feuillancre_maison_soie": (30, 24, 26, "P1", "Fils de soie tendus entre toit et garde-corps, cocons en grappes"),
    "feuillancre_maison_teinturier": (30, 26, 24, "P1", "Cuves dans le plancher, étoffes qui gouttent de toutes les couleurs"),
    "feuillancre_maison_cosse": (30, 26, 22, "P2", "Moitié de cosse géante retournée, vernie à l'intérieur"),
    "feuillancre_maison_double": (42, 24, 26, "P2", "Deux maisons, un auvent commun, un hamac au milieu"),
    "feuillancre_maison_cordier": (34, 22, 22, "P2", "Longue et basse : on y tresse la liane d'acier, câbles enroulés sur le toit"),
    "feuillancre_maison_ruche": (26, 26, 30, "P2", "Alvéoles de cire et de bois, miel derrière une vitre de résine", True),
    "feuillancre_maison_serre": (28, 26, 28, "P2", "Verrière de résine jaune pleine d'orchidées"),
    "feuillancre_maison_champignon": (26, 26, 30, "P3", "Bâtie sur une console de champignon qui dépasse du plancher", True),
    "feuillancre_maison_racine": (30, 28, 24, "P1", "Au sol : glissée entre deux racines, porte ronde, mousse jusqu'au toit"),
    "feuillancre_appentis": (18, 14, 16, "P2", "Appentis. Habillages : encres ; cordes ; paniers"),
}
HAUTES = {n: {"feuillancre_appentis": .8, "feuillancre_maison_champignon": .7, "feuillancre_maison_double": .7}.get(n, 1) for n in MAISONS if "racine" not in n}


def vers(cap, d, x=CX, z=CZ):
    a = math.radians(cap)
    return x + d * math.sin(a), z - d * math.cos(a)


def nervure(s):
    """Point de la grande nervure à la distance s de la place (négatif : vers la tige)."""
    x, z = vers(AXE, s)
    k = 34 * math.sin(max(0, abs(s) - 150) / 260) ** 2 * (1 if s < 0 else -1)
    return x + k * math.sin(math.radians(AXE + 90)), z - k * math.cos(math.radians(AXE + 90))


def dessiner():
    v = Ville("feuillancre", "Feuillancre", 29, flane=.4)
    v.fourchette = (200, 400)
    v.teintes = {"Wood": [[110, 82, 54], [92, 74, 52], [128, 98, 66]], "Leaf": [[47, 107, 62], [78, 128, 70], [120, 140, 74], [150, 96, 84]]}
    for n, (a, b, h, pr, t, *rond) in MAISONS.items():
        v.proposer(n, a, b, h, "maison" if "maison" in n else "dépendance", t, pr, ronde=bool(rond))
    P = v.proposer
    P("arbre_pilier_a", 28, 28, 168, "arbre porteur", "Tronc droit de 28 de large, sans branche jusqu'à 95 studs, douze consoles de bois vivant à une hauteur réglable (24 à 64) ; couronne de 130 de large", "P1", ronde=True)
    P("arbre_pilier_b", 34, 34, 190, "arbre porteur", "Tronc à contreforts, creux au pied : une porte ronde, une réserve dedans", "P1", ronde=True)
    P("arbre_pilier_c", 24, 24, 150, "arbre porteur", "Deux troncs tressés, un trou de lumière entre eux", "P1", ronde=True)
    P("fleur_mere", 40, 40, 68, "repère, Grande Floraison", "Fleur géante enracinée au sol : tige de 12 de large, bouton rose orchidée au niveau de la place ; quatre états, du bouton fermé à la fleur ouverte de 90 studs", "P1", ronde=True)
    P("auberge_feuillancre", 52, 38, 40, "auberge et tableau de contrats", "Trois toits de feuilles l'un sur l'autre, chambres-hamacs, balcon au-dessus du vide", "P1", visitable=True)
    P("halle_aux_encres", 62, 36, 36, "halle et marché, coffre de ville", "Halle ouverte sous une nervure de feuille géante, flacons pendus qui colorent la lumière, coffre dans une cosse de fer", "P1", visitable=True)
    P("atelier_ombeline", 44, 38, 52, "encrière Ombeline", "Atelier rond autour d'un tronc creux, presses à feuilles, murs couverts de dessins, grande table face au vide", "P1", visitable=True)
    P("maison_des_baumes", 40, 32, 30, "guérisseuse", "Lits suspendus, rideaux de mousse, gouttières qui chantent", "P2", visitable=True)
    P("guet_de_la_tige", 28, 26, 48, "poste de garde", "Guet au sommet du Tronc Couché, treuil, corne de bois", "P1", visitable=True)
    P("forge_du_sol", 42, 34, 30, "forge", "La seule maison de pierre : dalle, bassin d'eau, cheminée coudée loin des feuilles", "P1", visitable=True)
    P("ecurie_des_racines", 60, 38, 26, "écurie du passeur", "Stalles entre des racines arquées ; les bêtes ne montent pas", "P1", visitable=True)
    P("maison_etreinte", 34, 32, 36, "porte fermée qui intrigue", "Maison entière serrée par une liane vivante ; la porte est derrière les nœuds, une lampe brûle dedans", "P1")
    P("tribune_floraison", 40, 16, 14, "fête", "Gradins de branches face à la fleur", "P3")

    # --- Au sol : la route figée passe sous la ville et finit au pied de la fleur. ---
    v.monter(0)
    v.ajouter_rue("Route des Racines", troncon("route_des_racines", (24684, -8230), 1100, sens=-1), 10, "secondaire", exterieure=True, etage=0)
    v.places_en_plus("Le Pied de la Fleur", tache(CX, CZ, 46, 44, irr=.05, n=18, graine=2))
    v.places_au_sol = {"Le Pied de la Fleur"}

    # --- Dans les arbres. ---
    v.monter(1)
    cour = tache(CX, CZ, 112, 104, AXE - 90, irr=.06, n=26, graine=6)
    v.definir_place("La Corolle", cour)
    vide = tache(CX, CZ, 55, 53, irr=.03, n=22, graine=3)
    v.obstacle(vide)
    planchers = [("La Corolle", cour, PLACE)]

    U = v.unique
    v.lots_decor = 0

    def tronc(nom, x, z, r=0):
        lot = v.poser(nom, x, z, r, None, SOL, SOL, decor=True, tronc=True, sur_rue=True, etage=2, sur_pilotis=True)
        return lot
    tour = [t for t in range(0, 360, 45)]
    for i, c in enumerate(tour):  # huit piliers sous le bord de la place
        x, z = vers(c + 11, 96)
        if abs((c + 11 - AXE + 180) % 360 - 180) > 16 and abs((c + 11 - 224 + 180) % 360 - 180) > 14:
            tronc(("arbre_pilier_a", "arbre_pilier_c")[i % 2], x, z, c)

    v.perspective("Cathédrale", 9500, -16500, vers(AXE - 1, 60), 420, 26, evase=.02)
    v.perspective("Temple-Colosse", 22500, -6000, vers(224, 70), 330, 24, evase=.03)

    # Planchers : un arbre au milieu, un chemin de ronde, les maisons au bord.
    noeuds = {}  # nom : (x, z, y, rayon)

    def noeud(nom, x, z, y, r=27, pilier=None, long=1.0):
        g = tache(x, z, r * long, r, AXE - 90, irr=.05, n=16, graine=len(noeuds) + 11)
        noeuds[nom] = (x, z, round(y, 1), g)
        v.places_en_plus(nom, g)
        tronc(pilier or ("arbre_pilier_a", "arbre_pilier_b", "arbre_pilier_c")[(len(noeuds) * 5) % 3], x, z, (len(noeuds) * 40) % 360)
        return nom

    def pont(nom, a, b, larg, genre="passerelle", courbe=8):
        """Passerelle de bord à bord ; la flèche du câble descend d'un stud au milieu."""
        pa, ya, ga = ((CX, CZ), PLACE, cour) if a is None else (noeuds[a][:2], noeuds[a][2], noeuds[a][3])
        pb, yb, gb = ((CX, CZ), PLACE, cour) if b is None else (noeuds[b][:2], noeuds[b][2], noeuds[b][3])
        l = LineString([pa, pb]).difference(ga.buffer(-5)).difference(gb.buffer(-5))
        l = max(getattr(l, "geoms", [l]), key=lambda q: q.length)
        (xa, za), (xb, zb) = l.coords[0], l.coords[-1]
        L = math.dist((xa, za), (xb, zb))
        nx, nz = -(zb - za) / L, (xb - xa) / L
        axe, hh, n = [], [], max(4, int(L / 9))
        for i in range(n + 1):
            t = i / n
            k = courbe * math.sin(math.pi * t)
            axe.append((xa + (xb - xa) * t + nx * k, za + (zb - za) * t + nz * k))
            hh.append(round(ya + (yb - ya) * t - 1.2 * math.sin(math.pi * t), 1))
        v.ajouter_rue(nom, axe, larg, genre, "planches, garde-corps de 5, filet dessous", etage=1, hauteurs=hh)

    # La grande nervure.
    tige = [("Plancher de la Tige", -395, 38), ("Plancher des Porteurs", -238, 45)]
    pointe = [("Plancher des Copistes", 246, 57), ("Plancher du Vent", 392, 60), ("La Pointe", 528, 62)]
    for nom, s, y in tige + pointe:
        noeud(nom, *nervure(s), y, 30, "arbre_pilier_b", 1.15)
    pont("Grande Nervure, la Tige", "Plancher de la Tige", "Plancher des Porteurs", 18, "principale")
    pont("Grande Nervure, l'Arrivée", "Plancher des Porteurs", None, 18, "principale", 5)
    pont("Grande Nervure, les Copistes", None, "Plancher des Copistes", 18, "principale", 0)
    pont("Grande Nervure, le Vent", "Plancher des Copistes", "Plancher du Vent", 18, "principale")
    pont("Grande Nervure, la Pointe", "Plancher du Vent", "La Pointe", 18, "principale")

    # Nervures de côté : (départ sur la nervure, cap, planchers, nom)
    ailes = [
        ("Nervure des Soies", "Plancher de la Tige", -395, 342, [128]), ("Nervure des Cuves", "Plancher de la Tige", -395, 218, [130, 255]),
        ("Nervure du Miel", "Plancher des Porteurs", -238, 350, [132, 262]), ("Nervure des Cordes", "Plancher des Porteurs", -238, 213, [138, 268, 396]),
        ("Nervure des Orchidées", None, 0, 8, [192, 322, 448]), ("Nervure des Baumes", None, 0, 196, [190, 322, 450]),
        ("Nervure des Plumes", "Plancher des Copistes", 246, 4, [130, 260, 384]), ("Nervure des Encres", "Plancher des Copistes", 246, 203, [138, 270, 396]),
        ("Nervure des Oiseaux", "Plancher du Vent", 392, 350, [128, 252]), ("Nervure de la Pluie", "Plancher du Vent", 392, 226, [132, 256]),
        ("Nervure du Silence", "La Pointe", 528, 268, [130])]
    petits = iter(["des Cocons", "du Bleu", "du Rouge", "de la Cire", "des Abeilles", "des Nœuds", "des Longues-Lianes", "du Bout de Corde", "des Serres", "des Pétales", "du Pollen", "des Rideaux", "de la Mousse",
                   "du Remède amer", "des Pinceaux", "du Duvet", "du Perroquet", "du Noir de feuille", "des Presses", "du Buvard", "du Nid vide", "de l'Œuf", "des Gouttières", "de l'Averse", "de l'Étreinte"])
    cotes = {}
    for k, (nom, dep, s, cap, dist) in enumerate(ailes):
        x0, z0 = nervure(s) if dep else (CX, CZ)
        y0 = noeuds[dep][2] if dep else PLACE
        av = dep
        for i, L in enumerate(dist):
            c = cap + 5 * math.sin(k * 1.7 + i)
            x, z = vers(c + (i * 3 if cap < 180 or cap > 330 else -i * 3), L, x0, z0)
            y = y0 - 4.2 * (i + 1) + 3 * math.sin(k * 2.3 + i * 1.9)
            n = noeud("Plancher " + next(petits), x, z, y, 24 + 3 * ((k + i) % 3), None, 1.0 + .16 * ((k * 3 + i) % 3))
            pont(nom if i == 0 else f"{nom}, {('', 'la suite', 'le bout')[i]}", av, n, 10, "secondaire", 7 * (1 if (k + i) % 2 else -1))
            cotes.setdefault(k, []).append(n)
            av = n
    # Fils fins entre nervures voisines : on fait le tour sans repasser par la place.
    fils = [(1, 1, 3, 1), (3, 2, 5, 1), (5, 2, 7, 1), (7, 1, 9, 1), (2, 1, 4, 1), (4, 1, 6, 1), (6, 1, 8, 1), (0, 0, 2, 0), (9, 1, 10, 0)]
    noms = ["Fil des Teinturiers", "Fil du Funambule", "Fil des Herboristes", "Fil de l'Encre", "Fil des Abeilles", "Fil du Pollen", "Fil des Plumes", "Fil des Cocons", "Fil de l'Orage"]
    for nom, (a, i, b, j) in zip(noms, fils):
        pont(nom, cotes[a][i], cotes[b][j], 6, "passerelle", 12)

    return bâtir(v, noeuds, cotes, planchers, vide, pont)


def bâtir(v, noeuds, cotes, planchers, vide, pont):
    U = v.unique
    v.dernier_y = PLACE

    def en_haut(nom, x, z, y, **k):
        U(nom, x, z, denivele=60, eau=True, sur_pilotis=True, **k)
        v.lots[-1].update(sol=y, denivele=0)

    en_haut("auberge_feuillancre", *vers(262, 140), PLACE, vers="place", raison="balcon au-dessus du vide, entre les deux vues", service="auberge", titre="Auberge de la Goutte", recherche=70, marge=1)
    en_haut("halle_aux_encres", *vers(62, 140), PLACE, vers="place", raison="au bord de la Corolle, en face de l'auberge ; un treuil monte les ballots du sol", service="halle", titre="Halle aux Encres", recherche=70, marge=1)
    v.services["coffre"] = v.services["halle"]
    x, z, y, _ = noeuds["Plancher des Copistes"]
    en_haut("atelier_ombeline", x + 40, z + 40, y, vers=(x, z), raison="premier plancher après la place, sur l'axe de la Cathédrale", titre="Atelier d'Ombeline", service="maitre", recherche=60, marge=1)
    n = cotes[5][0]
    x, z, y, _ = noeuds[n]
    en_haut("maison_des_baumes", x + 45, z, y, vers=(x, z), raison="premier plancher de la nervure des Baumes", service="hospice", titre="Maison des Baumes", recherche=60, marge=1)
    x, z, y, _ = noeuds["Plancher de la Tige"]
    en_haut("guet_de_la_tige", x + 30, z - 40, y, vers=(x, z), raison="au sommet du Tronc Couché : tout ce qui monte passe devant", service="garde", titre="Guet de la Tige", recherche=60, marge=1)
    n = cotes[10][0]
    x, z, y, _ = noeuds[n]
    en_haut("maison_etreinte", x - 44, z, y, vers=(x, z), raison="tout au bout du dernier plancher, seule", service="porte_fermee", titre="La Maison étreinte", recherche=60, marge=1)
    en_haut("tribune_floraison", *vers(150, 94), PLACE, vers=(CX, CZ), raison="face à la fleur", titre="Gradins de la Floraison", recherche=20, sur_rue=True, isole=True, marge=0)

    # Les rampes : placées avant les maisons, pour garder leur passage.
    base, y = noeuds["Plancher de la Tige"], noeuds["Plancher de la Tige"][2]
    route = LineString(v.rues["Route des Racines"]["axe"])
    d0 = min((d for d in range(260, 900, 10)), key=lambda d: abs(math.dist(route.interpolate(d).coords[0], base[:2]) - 215))
    pied = route.interpolate(d0)
    haut = base[3].exterior.interpolate(base[3].exterior.project(Point(pied.x, pied.y)))
    rampe = [(pied.x, pied.y), (pied.x + (haut.x - pied.x) * .35 + 14, pied.y + (haut.y - pied.y) * .35 + 14), (haut.x, haut.y), (haut.x + (base[0] - haut.x) * .2, haut.y + (base[1] - haut.y) * .2)]
    rampe = lisser(rampe, 1.5, 9)
    L = LineString(rampe)
    v.ajouter_rue("Le Tronc Couché", rampe, 14, "rampe", "tronc aplani, lattes tous les 4 studs", etage=2, hauteurs=[round(SOL + (y - SOL) * min(1, L.project(Point(q)) / (L.length - 8)), 1) for q in rampe])
    # la spirale autour de la fleur : un tour, 40 studs de haut, 16 % de pente
    sp = []
    for i in range(0, 41):  # le rayon grandit : le haut du tour ne repasse pas sur le bas
        a = 160 + 372 * i / 40
        sp.append(vers(a, 34 + 14 * i / 40 + (10 if i == 40 else 0)))
    Ls = LineString(sp)
    v.ajouter_rue("La Vrille", sp, 11, "rampe", "rampe de bois vivant autour de la fleur", etage=2, hauteurs=[round(SOL + (PLACE - SOL) * min(1, i / 39), 1) for i in range(41)])
    n = cotes[6][2]
    x, z, y, g = noeuds[n]
    bas = vers(20, 175, x, z)
    q = g.exterior.interpolate(g.exterior.project(Point(bas)))
    r3 = lisser([bas, vers(8, 110, x, z), (q.x, q.y), (q.x + (x - q.x) * .2, q.y + (z - q.y) * .2)], 1.5, 9)
    L = LineString(r3)
    v.ajouter_rue("La Racine aux Marches", r3, 10, "rampe", "racine taillée en marches basses", etage=2, hauteurs=[round(SOL + (y - SOL) * min(1, L.project(Point(c)) / (L.length - 6)), 1) for c in r3])
    v.monter(1)

    # Maisons : une couronne par plancher.
    def garnir(nom, y, vedettes=(), ecart=(2, 7)):
        avant = len(v.lots)
        v.couronner(nom, v.assortiment(HAUTES, 8, vedettes, nom), ecart=ecart, retrait=(.6, 2.5), doublon=66, tourne=6, marge=1.2, denivele=60, essais=9, eau=True)
        for l in v.lots[avant:]:
            l.update(sol=y, denivele=0, sur_pilotis=True)
            l.pop("eau", None)
    metiers = {0: ("soie",), 1: ("teinturier",), 2: ("ruche",), 3: ("cordier",), 4: ("serre",), 5: ("feuille",), 6: ("nid",), 7: ("etages",), 8: ("nid",), 9: ("goutte",), 10: ("goutte",)}
    for k, l in cotes.items():
        for n in l:
            garnir(n, noeuds[n][2], [m for m in HAUTES if any(q in m for q in metiers[k])])
    for n in ("Plancher de la Tige", "Plancher des Porteurs", "Plancher des Copistes", "Plancher du Vent", "La Pointe"):
        garnir(n, noeuds[n][2])
    garnir("La Corolle", PLACE, ecart=(5, 14))

    # Les planchers débordent de 5 studs derrière les maisons.
    P = []
    for n, (x, z, y, g) in noeuds.items():
        q = unary_union([g.buffer(2)] + [f.buffer(4.5) for f, l in zip(v.formes, v.lots) if l.get("etage") == 1 and abs(l["sol"] - y) < .05 and math.dist((l["x"], l["z"]), (x, z)) < 82])
        q = q.buffer(7).buffer(-7)
        P.append((n, max(getattr(q, "geoms", [q]), key=lambda s: s.area), y))
    q = unary_union([v.place.buffer(2)] + [f.buffer(4.5) for f, l in zip(v.formes, v.lots) if l.get("etage") == 1 and l["sol"] == PLACE and math.dist((l["x"], l["z"]), (CX, CZ)) < 190]).buffer(7).buffer(-7)
    P.insert(0, ("La Corolle", max(getattr(q, "geoms", [q]), key=lambda s: s.area), PLACE))
    v.infos["planchers"] = [{"nom": n, "y": y, "au_dessus_du_sol": round(y - SOL), "forme": [[round(a), round(b)] for a, b in Polygon(g.exterior).simplify(.8).exterior.coords[:-1]]} for n, g, y in P]
    v.infos["planchers_y"] = [min(p[2] for p in P), max(p[2] for p in P)]
    v.infos["plancher_place"] = PLACE
    v.infos["vides"] = [{"nom": "Le Puits de lumière", "forme": [[round(a), round(b)] for a, b in vide.exterior.coords[:-1]], "couleur": "#38593c"}]
    v.infos["places_au_sol"] = ["Le Pied de la Fleur"]
    v.poser("fleur_mere", CX, CZ, 0, None, SOL, SOL, titre="La Fleur-Mère", unique=True, sur_rue=True, isole=True, etage=2, sur_pilotis=True, raison="elle pousse du sol et s'ouvre à la hauteur de la place")

    # --- Au sol : ce qui est trop lourd, trop chaud ou trop bête pour monter. ---
    v.monter(0)
    for n, g, y in P:
        v.zone("", "ombre_bois", Polygon(g.exterior), ferme=True)
    for nom in list(v.rues):
        if v.rues[nom].get("etage") in (1, 2):
            v.zone("", "ombre_bois", LineString(v.rues[nom]["axe"]).buffer(v.rues[nom]["largeur"] / 2 + 4), ferme=True)
    U("ecurie_des_racines", pied.x + 40, pied.y + 60, vers="rue", raison="au pied du Tronc Couché : on laisse sa monture ici", service="ecurie", titre="Écurie des Racines", recherche=150)
    U("forge_du_sol", pied.x - 60, pied.y + 60, vers="rue", raison="au sol, près de la route : pas de feu dans les arbres", service="forge", titre="Forge du Sol", recherche=170)
    ici = Point(CX, CZ).buffer(900)
    v.border(["Route des Racines"], PALETTE_SOL, ecart=(4, 18), retrait=(3, 9), tourne=14, forme=ici, doublon=70, essais=7, quartier="Le Dessous", limite=108)
    # Sous les planchers hauts, on peut bâtir ; sous les bas, non.
    v.zones = [z for z in v.zones if z["genre"] != "ombre_bois"]
    for n, g, y in P:
        if y < SOL + 32:
            v.zone("", "ombre_bois", Polygon(g.exterior), ferme=True)
    for r in list(v.rues.values()):
        if r.get("etage") == 1 and min(r.get("hauteurs") or [99]) < SOL + 32:
            v.zone("", "ombre_bois", LineString(r["axe"]).buffer(r["largeur"] / 2 + 4), ferme=True)
    hameaux(v, pied, bas)
    v.zones = [z for z in v.zones if z["genre"] != "ombre_bois"]
    return finir(v, noeuds, cotes, pied, P)


PALETTE_SOL = {"feuillancre_maison_racine": 3, "feuillancre_maison_cosse": 1.4, "feuillancre_appentis": 1, "feuillancre_maison_nid": 1,
               "feuillancre_maison_cordier": 1, "feuillancre_maison_bambou": 1, "feuillancre_maison_teinturier": 1, "feuillancre_maison_double": .7}


def hameaux(v, pied, bas):
    """Au sol : de petites cours entre les racines, sous les planchers, chacune reliée à une montée par une ruelle."""
    troncs = [f for f, l in zip(v.formes, v.lots) if l.get("decor")] + [v.forme("fleur_mere", CX, CZ, 0)]

    def libre(axe):
        b = LineString(axe).buffer(4)
        return not any(b.intersects(f) for f in troncs) and not any(b.intersects(f) for f, l in zip(v.formes, v.lots) if l.get("etage") == 0)

    def cases():
        """Au sol, on peut bâtir sous une maison perchée assez haut : elle ne compte pas."""
        v._cases = {}
        for i, (f, l) in enumerate(zip(v.formes, v.lots)):
            if l.get("etage") != 1 or l["sol"] < SOL + 32:
                v._inscrire(i, f)

    def couronne(nom, x, z, limite):
        """Les maisons en rond autour de la cour, façade vers elle."""
        faites = 0
        for cap in range(0, 360, 6):
            ordre = sorted(PALETTE_SOL, key=lambda n: (sum(l["nom"] == n for l in v.lots if l.get("etage") == 0) + 1) / PALETTE_SOL[n] * v.alea.uniform(.7, 1.4))
            for m, d in ((m, d) for m in ordre for d in (25, 28, 32)):
                hx, hz = vers(cap, d + v.M[m].z1, x, z)
                if any(l["nom"] == m and math.dist((l["x"], l["z"]), (hx, hz)) < 56 for l in v.lots):
                    continue
                lacet = math.degrees(math.atan2(x - hx, z - hz))
                ok = v.libre(m, hx, hz, lacet, .8, eau=True)
                if ok:
                    lot = v.poser(m, hx, hz, lacet, *ok, rue=nom, quartier="Le Dessous")
                    v._teinter(lot)
                    v._doubles.setdefault(m, []).append(lot)
                    faites += 1
                    break
            if faites >= limite:
                return

    cases()
    reseau = []  # points au sol d'où l'on rejoint une montée

    def relier(nom, x, z):
        cibles = sorted(reseau, key=lambda q: math.dist(q, (x, z)))
        for q in cibles:
            for k in (0, 30, -30, 60, -60, 110, -110):
                L = math.dist(q, (x, z)) or 1
                m = ((q[0] + x) / 2 - (z - q[1]) / L * k, (q[1] + z) / 2 + (x - q[0]) / L * k)
                axe = lisser([(x, z), m, q], 1.2, 9)
                if libre(axe):
                    v.ajouter_rue(nom, axe, 6, "sentier", "terre, racines et mousse", etage=0)
                    l = LineString(axe)
                    reseau.extend(l.interpolate(d).coords[0] for d in range(0, int(l.length), 25))
                    return True
        return False

    route = LineString(v.rues["Route des Racines"]["axe"])
    reseau += [route.interpolate(d).coords[0] for d in range(0, 700, 20)]
    reseau += [vers(c, 36) for c in range(0, 360, 30)]
    assert relier("Sente de la Racine", *bas), "La Racine aux Marches n'est pas reliée"
    ancres = [("Hameau du Tronc", (pied.x + 70, pied.y - 30)), ("Hameau des Lattes", (pied.x - 110, pied.y - 20)),
              ("Hameau de la Vrille", vers(262, 150)), ("Hameau de la Fleur", vers(55, 150)), ("Hameau des Rideaux", vers(188, 260)),
              ("Hameau du Miel", vers(350, 270)), ("Hameau des Marches", (bas[0] + 30, bas[1] + 70)), ("Hameau des Copistes", vers(300, 320))]
    for k, (nom, (ax, az)) in enumerate(ancres):
        fait = False
        for r, a in ((r, a) for r in range(0, 200, 10) for a in range(0, 360, 30)):
            x, z = vers(a, r, ax, az)
            cour = tache(x, z, 26, 24, a, n=14, irr=.06, graine=k + 40)
            tour = Point(x, z).buffer(48)
            if any(tour.intersects(f) for f, l in zip(v.formes, v.lots) if l.get("etage") == 0) or any(cour.buffer(4).intersects(f) for f in troncs):
                continue
            if cour.distance(v.voirie) < 6:
                continue
            v.refus = {}
            avant = len(reseau)
            if not relier("Ruelle du " + nom, x, z):
                continue
            v.places_en_plus(nom, cour)
            v.places_au_sol.add(nom)
            v._voirie = None
            debut = len(v.lots)
            couronne(nom, x, z, 12)
            v.border(["Ruelle du " + nom], PALETTE_SOL, ecart=(1, 8), retrait=(1.5, 4), tourne=8, marge=1, doublon=52, essais=8, eau=True, debut=4, limite=max(0, 11 - (len(v.lots) - debut)), quartier="Le Dessous")
            n = len(v.lots) - debut
            if n < 7:  # trop serré ici : on défait et on cherche à côté
                del v.lots[len(v.lots) - n:], v.formes[len(v.formes) - n:]
                v.places.pop(nom)
                v.places_au_sol.discard(nom)
                v.rues.pop("Ruelle du " + nom)
                del reseau[avant:]
                v._voirie, v._doubles_init = None, None
                cases()
                for l in v.lots:
                    if not l.get("unique") and not l.get("decor"):
                        v._doubles.setdefault(l["nom"], []).append(l)
                continue
            fx, fz = next(q for q in (vers(c, d, x, z) for d in range(0, 30, 4) for c in range(0, 360, 30)) if not any(f.buffer(1).contains(Point(q)) for f in v.formes))
            v.point("lumiere" if k % 2 == 0 else "bassin", fx, fz, "feu de hameau" if k % 2 == 0 else "bassin de hameau")
            v.infos["places_au_sol"].append(nom)
            fait = True
            break
        print("  ", nom, n if fait else "pas de place")
    v._cases = {}
    for i, f in enumerate(v.formes):
        v._inscrire(i, f)


def reparer(v):
    """Un même modèle deux fois côte à côte, ou une maison qui mord un passage : on met un autre modèle qui tient dans la même place."""
    maisons = [n for n in MAISONS if "racine" not in n]
    perdues = []
    for k, l in enumerate(v.lots):
        if l.get("unique") or l.get("decor"):
            continue
        def voisins(forme):
            x0, z0, x1, z1 = forme.buffer(30).bounds
            boite = Polygon([(x0, z0), (x1, z0), (x1, z1), (x0, z1)])
            return [j for j in v._voisins(boite) if j != k and not v.lots[j].get("decor") and v.formes[j].envelope.intersects(boite)]
        def mauvais(nom, forme):
            if any(v.lots[j]["nom"] == nom for j in voisins(forme)):
                return True
            return any(r.get("etage", 0) in (l.get("etage"), 2) and LineString(r["axe"]).buffer(r["largeur"] / 2).intersection(forme.buffer(.8)).area > 1 for r in v.rues.values())
        if not mauvais(l["nom"], v.formes[k]):
            continue
        ancien = v.M[l["nom"]]
        choix = [l["nom"]] + [n for n in (PALETTE_SOL if l.get("etage") == 0 else maisons) if n != l["nom"]]
        for nom, (dx, dz) in ((n, d) for d in ((0, 0), (3, 0), (-3, 0), (0, 3), (0, -3), (5, 5), (-5, -5), (5, -5), (-5, 5)) for n in choix):
            m = v.M[nom]
            if m.largeur > ancien.largeur + 2 or m.profondeur > ancien.profondeur + 2:
                continue
            f = v.forme(nom, l["x"] + dx, l["z"] + dz, l["lacet"])
            if mauvais(nom, f) or any(v.formes[j].intersects(f) for j in voisins(f) if v.lots[j].get("etage") == l.get("etage") and abs(v.lots[j]["sol"] - l["sol"]) < 25):
                continue
            if l.get("etage") == 0 and any(v.lots[j].get("etage") == 1 and v.lots[j]["sol"] - l["sol"] < m.h + 4.5 and v.formes[j].intersects(f) for j in voisins(f)):
                continue
            l.update(nom=nom, x=round(l["x"] + dx, 1), z=round(l["z"] + dz, 1))
            v.formes[k] = f
            break
        else:
            perdues.append(k)
    for k in reversed(perdues):  # aucune place : on retire la maison, et les numéros des services suivent
        del v.lots[k], v.formes[k]
        v.services = {s: [i - (i > k) for i in l] for s, l in v.services.items()}
    v._cases = {}
    for k, f in enumerate(v.formes):
        v._inscrire(k, f)


def finir(v, noeuds, cotes, pied, P):
    reparer(v)
    v.repere_local("fleur_mere", hauteur=66)
    v.pnj("atelier_ombeline", "Encrière Ombeline", "maîtresse de l'encre-feuille", "jour")
    v.pnj("auberge_feuillancre", "aubergiste", "tableau de contrats", "toujours")
    v.pnj("halle_aux_encres", "marchande d'encres", "marché, coffre", "jour")
    v.pnj("maison_des_baumes", "guérisseuse", "soins", "toujours")
    v.pnj("guet_de_la_tige", "guetteur", "surveille ce qui monte", "jour et nuit")
    v.pnj("ecurie_des_racines", "palefrenier", "voyages", "aube et soir")
    v.pnj("forge_du_sol", "forgeron du sol", "réparations", "jour")
    v.histoire("atelier_ombeline", "c7_02 L'encre vivante", "le dessin des géants aux bras ouverts", 10, 8)
    v.point("arrivee", *v.devant("ecurie_des_racines", 12, 14), "arrivée du passeur")
    v.arrivee = {"x": round(pied.x), "z": round(pied.y), "par": "Route des Racines, au sol ; on laisse sa monture et on monte à pied par le Tronc Couché"}
    v.infos.update({
        "sous_titre": "Une feuille posée dans les arbres : une grande nervure, des nervures de côté, des planchers autour des troncs",
        "toits": "pointu",
        "ouvrages": [
            {"nom": "Ce qui porte les planchers", "genre": "arbres porteurs (arbre_pilier_a, b, c)", "largeur": 28, "note": "un tronc au milieu de chaque plancher, consoles de bois vivant sous le tablier, à la hauteur `y` de `planchers` ; six à huit troncs sous le bord de la Corolle. Aucun plancher ne flotte : poser le tronc avant le plancher"},
            {"nom": "Passerelles", "genre": "tabliers de planches sur deux câbles de liane d'acier", "largeur": 18, "note": "nervures de 6 à 18 de large, ancrées de plancher à plancher ; flèche de 1 stud au milieu, garde-corps de 5, filet dessous ; au-delà de 150 studs, ajouter un tronc ou une liane de suspension au milieu"},
            {"nom": "Le Tronc Couché (montée principale)", "genre": "rampe sur un tronc abattu", "largeur": 14, "note": "de la Route des Racines au Plancher de la Tige, à pied, sans saut ni échelle"},
            {"nom": "La Vrille", "genre": "rampe de bois vivant en spirale", "largeur": 11, "note": "un tour autour de la Fleur-Mère, du Pied de la Fleur à la Corolle, 40 studs de haut"},
            {"nom": "La Racine aux Marches", "genre": "racine taillée", "largeur": 10, "note": "troisième montée, au nord, au bout de la Sente de la Racine"}]})
    v.textes = {
        "pourquoi": "Au sol, la forêt noie tout et les bêtes rôdent. Quarante studs plus haut, l'air est sec, les feuilles sèchent, l'encre prend. La ville s'est posée autour de la Fleur-Mère, qui s'ouvre à cette hauteur une fois l'an.",
        "arrivee": "On arrive par en dessous : la Route des Racines, les maisons entre les racines, puis les planchers qui cachent le ciel et la montée par le Tronc Couché. En haut, la fleur est au milieu d'un puits de lumière.",
        "place": "La Corolle est un anneau de planches autour de la Fleur-Mère. À la **Grande Floraison**, la fleur s'ouvre face aux gradins et les nervures s'allument.",
        "quartiers": ["**La grande nervure** : de la Tige à la Pointe, l'axe de la ville.", "**Les nervures de côté** : un métier chacune (soie, teintures, miel, cordes, orchidées, plumes, encres).", "**Le Dessous** : au sol, forge, écurie, la route et huit hameaux entre les racines, chacun avec sa cour, son feu ou son bassin, et une ruelle vers une montée."],
        "matieres": "Bois vivant, bambou, soie, feuilles géantes en guise de toits, liane d'acier. Pas de pierre ni de feu en haut.",
        "porte_fermee": "La Maison étreinte, seule au bout du dernier plancher : une liane la serre tout entière et une lampe brûle dedans.",
        "histoire": ["`c7_02` : l'Atelier d'Ombeline, sur le Plancher des Copistes."],
        "lumieres": "Des lampes de résine aux bouts des passerelles ; pas de flamme nue en haut."}
    return v
