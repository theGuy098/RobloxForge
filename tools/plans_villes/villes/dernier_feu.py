"""Dernier-Feu : un camp en anneau cassé autour d'un seul grand feu. Rien n'y est réparé : chaque abri s'appuie sur un débris de la guerre."""
import math

from shapely.geometry import Point, Polygon

from moteur import Ville, tache, troncon

CX, CZ = -9625, -9140  # le feu commun, au bout du sentier
MAISONS = {
    "dernier_feu_tente_rapiecee": (22, 20, 16, "P1", "Toile faite de dix toiles, les trous restent ouverts ; un brasero devant"),
    "dernier_feu_abri_bouclier": (28, 22, 18, "P1", "Un éclat de bouclier géant posé en toit sur deux perches, nattes dessous"),
    "dernier_feu_hutte_ossements": (24, 24, 20, "P1", "Côtes d'un titan plantées en arceaux, peaux tendues entre elles"),
    "dernier_feu_abri_chariot": (30, 18, 14, "P1", "Chariot de guerre sans roues, bâche d'un côté, linge de l'autre"),
    "dernier_feu_tente_longue": (36, 20, 16, "P2", "Dortoir de voyageurs : six paillasses, un seul pan relevé"),
    "dernier_feu_hutte_dalles": (24, 22, 16, "P2", "Murs de pierres de ruine empilées sans mortier, toit de bannière"),
    "dernier_feu_abri_lances": (26, 24, 24, "P2", "Faisceau de lances brisées, toile enroulée autour comme un cornet"),
    "dernier_feu_yourte_grise": (24, 24, 17, "P2", "Feutre gris de cendre, affaissé d'un côté et laissé ainsi", True),
}


def vers(cap, d, x=CX, z=CZ):
    a = math.radians(cap)
    return x + d * math.sin(a), z - d * math.cos(a)


def dessiner():
    v = Ville("dernier_feu", "Dernier-Feu", 81, releve="dernier_feu", flane=.45)
    v.fourchette = (50, 110)
    v.teintes = {"Fabric": [[150, 138, 122], [118, 108, 100], [164, 128, 96], [96, 88, 92]]}
    for n, (a, b, h, pr, t, *rond) in MAISONS.items():
        v.proposer(n, a, b, h, "abri", t, pr, ronde=bool(rond))
    P = v.proposer
    P("dernier_feu_foyer_commun", 26, 26, 8, "le feu du camp", "Grand foyer de pierres de ruine, bancs de troncs en anneau ; la flamme ne s'éteint jamais", "P1", ronde=True)
    P("dernier_feu_tente_de_tarn", 36, 30, 22, "maison de la Veuve Tarn", "Tente sombre sous une bannière déchirée, objets cassés rangés sur des étagères, aucun outil", "P1", visitable=True)
    P("dernier_feu_marmite_commune", 46, 34, 20, "auberge et tableau de contrats", "Auvent ouvert, marmite sur trépied, paillasses au fond ; on paie en bois pour le feu", "P1", visitable=True)
    P("dernier_feu_etal_des_reliques", 40, 26, 18, "troc et coffre de camp", "Table longue sous bâche, reliques étiquetées, coffre cerclé enchaîné à un os", "P1", visitable=True)
    P("dernier_feu_piquet_des_montures", 46, 28, 12, "écurie du passeur", "Cordes tendues entre des lames plantées, auge de bouclier retourné", "P1", visitable=True)
    P("dernier_feu_tente_des_blesses", 36, 26, 18, "guérisseur", "Toile claire, trois lits, eau qui chauffe", "P2", visitable=True)
    P("dernier_feu_tour_de_guet", 22, 22, 56, "poste de garde", "Tour de hampes de lances liées, plate-forme couverte, cloche fêlée", "P1", visitable=True)
    P("dernier_feu_forge_bachee", 30, 26, 18, "porte fermée qui intrigue", "Forge entière sous une bâche cordée, soufflet et enclume en relief ; la suie dessous est tiède", "P1")
    P("dernier_feu_enclos_sans_poids", 40, 36, 14, "objets instables", "Enclos de chaînes où des pierres flottent à hauteur d'homme, chacune tenue par une corde", "P2", porte=(0, 18))

    place = tache(CX, CZ, 58, 54, irr=.07, n=22, graine=7)
    v.definir_place("Le Rond du Feu", place)
    v.ajouter_rue("Sentier du Dernier Feu", troncon("sentier_du_dernier_feu", (-9650, -9130), 520, sens=-1), 6, "sentier", "terre tassée", exterieure=True)
    v.poser("dernier_feu_foyer_commun", CX, CZ, 0, None, v.R.h(CX, CZ), v.R.h(CX, CZ), titre="Le Foyer commun", unique=True, sur_rue=True, isole=True, decor=True)

    # L'anneau cassé : un grand C ouvert à l'est, puis des rayons vers le feu.
    anneau = [vers(c, 148 + 10 * math.sin(c / 37)) for c in range(115, 426, 15)]
    v.rue("La Ronde", anneau, 8, "ruelle", libre=True, sigma=1.0, sol="terre et cendre")
    for nom, cap in (("Allée de la Bannière", 345), ("Allée des Os", 250), ("Allée des Lances", 160), ("Allée du Matin", 55)):
        v.rue(nom, [vers(cap, 46), vers(cap + 6, 100), vers(cap, 148 + 10 * math.sin((cap if cap > 114 else cap + 360) / 37))], 8, "ruelle", libre=True, sigma=1.0)

    # Les petits feux : un cercle d'abris autour de chacun.
    feux = [("Feu des Anciens", 292, 236), ("Feu des Chasseurs", 212, 240), ("Feu des Muets", 340, 250), ("Feu des Nouveaux", 128, 232)]
    for nom, cap, d in feux:
        x, z = vers(cap, d)
        v.rue("Trace du " + nom, [vers(cap, 148 + 10 * math.sin(cap / 37)), (x, z)], 6, "ruelle", libre=True)
        v.places_en_plus(nom, tache(x, z, 24, 22, cap, n=14, irr=.08, graine=int(cap)))

    U = v.unique
    U("dernier_feu_tente_de_tarn", *vers(315, 102), vers="place", raison="face au feu, dos au vent", service="maitre", titre="Tente de la Veuve Tarn", recherche=70)
    U("dernier_feu_marmite_commune", *vers(105, 100), vers="place", raison="premier abri que voit celui qui arrive", service="auberge", titre="La Marmite commune", recherche=70)
    U("dernier_feu_etal_des_reliques", *vers(25, 100), vers="place", raison="on troque à la lumière du feu", service="halle", titre="Étal des Reliques", recherche=70)
    v.services["coffre"] = v.services["halle"]
    U("dernier_feu_tente_des_blesses", *vers(215, 100), vers="place", raison="au chaud, près du feu", service="hospice", titre="Tente des Blessés", recherche=70)
    U("dernier_feu_piquet_des_montures", -9500, -8900, vers="rue", raison="à l'entrée : les bêtes n'aiment pas le feu ni les os", service="ecurie", titre="Piquet des Montures", recherche=120)
    U("dernier_feu_tour_de_guet", *vers(20, 215), vers="rue", raison="au nord-est, vers la forêt renversée", service="garde", titre="Tour de Guet", recherche=80)
    U("dernier_feu_forge_bachee", *vers(275, 310), vers=(CX, CZ), raison="à l'écart, sous la pente : personne ne la découvre", service="porte_fermee", titre="La Forge bâchée", recherche=80, sur_rue=True, isole=True)
    U("dernier_feu_enclos_sans_poids", *vers(72, 225), vers=(CX, CZ), raison="loin des tentes, au cas où une corde cède", titre="Enclos des Pierres sans poids", recherche=60, sur_rue=True, isole=True)

    for nom, *_ in feux:
        v.couronner(nom, v.assortiment(dict.fromkeys(MAISONS, 1), 6, graine=nom), ecart=(2, 8), retrait=(1, 4), doublon=76, tourne=8, marge=1.5, essais=6)
        c = v.places[nom].centroid
        v.point("lumiere", c.x, c.y, "petit feu")
    v.border(["La Ronde", "Allée de la Bannière", "Allée des Os", "Allée des Lances", "Allée du Matin"], dict.fromkeys(MAISONS, 1), ecart=(8, 24), retrait=(2, 8), tourne=14, marge=2.5, doublon=88, essais=8)

    # Les débris de la guerre : modèles déjà livrés, posés en décor (ils servent aussi de repères).
    def debris(nom, cap, d, lacet=None, titre=None):
        x, z = vers(cap, d)
        for r in range(0, 90, 6):
            for a in range(0, 360, 30):
                px, pz = x + r * math.cos(math.radians(a)), z + r * math.sin(math.radians(a))
                ry = round(lacet if lacet is not None else math.degrees(math.atan2(CX - px, CZ - pz)))
                ok = v.libre(nom, px, pz, ry, 3, denivele=8)
                if ok:
                    return v.poser(nom, px, pz, ry, *ok, decor=True, titre=titre)
        raise ValueError(f"pas de place pour {nom}")

    debris("epee_geante_droite", 300, 345, titre="L'Épée plantée")
    debris("crane_titan_penche", 130, 400, titre="Le Crâne penché")
    debris("banniere_double_dechiree", 352, 195)
    debris("bouclier_geant_rond", 190, 345)
    debris("chariot_renverse", 90, 300)
    debris("cairn_tombe_epee", 150, 320)
    debris("lance_geante", 30, 380)
    for cap in (262, 275, 288, 314, 327, 340, 353, 6):
        debris("palissade_brisee" if cap % 2 else "palissade_droite", cap, 300, lacet=-cap)

    dehors = Point(CX, CZ).buffer(520).difference(Point(CX, CZ).buffer(130))
    v.semer(dehors, {"arbre_tordu_a": 2, "arbre_tordu_b": 2, "arbre_tordu_c": 1}, pas=75, tronc=8)
    v.semer(dehors, {"rocher_moyen_a": 1, "rocher_moyen_b": 1, "rocher_gros_a": 1}, pas=85, tronc=12)

    v.eclairer(["La Ronde"], 90)
    v.pnj("dernier_feu_tente_de_tarn", "Veuve Tarn", "maîtresse du camp ; elle ne répare rien", "toujours")
    v.pnj("dernier_feu_marmite_commune", "cuisinier du camp", "tableau de contrats", "toujours")
    v.pnj("dernier_feu_etal_des_reliques", "troqueur", "reliques, coffre", "jour")
    v.pnj("dernier_feu_tente_des_blesses", "guérisseur", "soins", "toujours")
    v.pnj("dernier_feu_tour_de_guet", "guetteuse", "garde", "jour et nuit")
    v.pnj("dernier_feu_piquet_des_montures", "passeur", "voyages", "aube et soir")
    v.histoire("dernier_feu_tente_de_tarn", "c8_01 Le dernier camp", "« Ici, on regarde ce que ça donne. »", 10, 8)
    v.histoire((CX + 22, CZ + 18), "Veillée", "partager son feu")
    v.repere_local("dernier_feu_tour_de_guet")
    v.repere_local("epee_geante_droite", "L'Épée plantée", 140)
    v.point("arrivee", *v.devant("dernier_feu_piquet_des_montures", 12, 14), "arrivée du passeur")
    v.arrivee = {"x": -9476, "z": -8695, "par": "Sentier du Dernier Feu, depuis Auréval"}
    v.infos.update({
        "services_attendus": ["auberge", "halle", "coffre", "ecurie", "hospice", "garde", "maitre", "porte_fermee"],
        "sous_titre": "Un anneau cassé autour d'un seul feu : ici, on ne répare pas",
        "calage": "des pierres de calage sous les piquets",
        "croquis": {"x": vers(110, 46)[0], "z": vers(110, 46)[1], "cap": 292, "haut": 20, "titre": "Depuis le Rond du Feu, vers la tente de Tarn et l'Épée plantée"},
        "couleurs": {"sol": ["#8d8478", "#857b72", "#776d68", "#665e5e"], "eau": "#6c7480", "rive": "#4a4248", "ciel": ["#5d5a72", "#c9a58c"],
                     "murs": ["#9a8d7c", "#7d726c", "#a4805f", "#63595e"], "toits": ["#b3a390", "#8a7b6c", "#9a6b4e", "#5b5058"]},
        "cadre": [CX - 440, CZ - 440, CX + 440, CZ + 470],
        "ouvrages": [{"nom": "Palissade cassée", "genre": "pieux et débris", "largeur": 30, "note": "huit pièces déjà livrées (palissade_droite, palissade_brisee) au nord-ouest ; les trous restent, personne ne les bouche"}]})
    v.textes = {
        "pourquoi": "Le dernier endroit où le sol tient avant les Confins. On s'y arrête parce qu'on ne peut pas aller plus loin sans avoir dormi, et certains ne repartent pas. La guerre a laissé des os, des boucliers et des lames : on s'abrite dessous sans rien remettre debout.",
        "arrivee": "Le sentier monte longtemps sans rien montrer. Puis l'épée plantée, puis la fumée, puis le cercle de toiles. Personne ne demande d'où l'on vient.",
        "place": "Le Rond du Feu : un foyer, des troncs pour s'asseoir. À la **Veillée**, chacun ajoute une bûche et dit ce qu'il ne réparera pas. La réputation se gagne en partageant son feu.",
        "quartiers": ["**La Ronde** : un anneau ouvert vers l'est, d'où l'on arrive ; les abris tournent le dos au vent.", "**Les petits feux** : Anciens, Chasseurs, Muets et Nouveaux, chacun son cercle.",
                      "**La palissade cassée** au nord-ouest, et l'Épée plantée au-dessus."],
        "matieres": "Toile rapiécée, feutre gris, os, métal de guerre, pierres de ruine sans mortier. Rien de neuf, rien de réparé.",
        "porte_fermee": "La Forge bâchée. Tarn a toute une forge sous une toile cordée. Elle dit qu'elle ne s'en sert pas. La suie dessous est tiède.",
        "histoire": ["`c8_01` : la tente de la Veuve Tarn."],
        "lumieres": "Le grand feu, quatre petits, et quelques lanternes sur la Ronde. Au-delà de la palissade, rien."}
    return v
