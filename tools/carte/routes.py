"""Habille les routes entre les villes. Les tracés sont FIGÉS (src/shared/data/carte/Routes.lua) : on ne les recalcule
pas, on les contrôle (pente, eau, ponts, entrée dans les villes prêtes à poser) et on pose le long : bornes, panneaux,
lanternes près des villes, haltes tous les 2 200 studs au plus, ponts d'Atelier. Le terrain n'est jamais creusé.

    python3 tools/carte/routes.py                 les routes du début de l'histoire
    python3 tools/carte/routes.py tous            les 19 routes
    python3 tools/carte/routes.py route_du_midi   une ou plusieurs routes

Sorties : docs/plans_routes/rte_<route>/{pose.json, poser.luau}, art/preview/carte/rte_<route>.png.
Rien n'est vérifié dans Studio : le sol est calculé.
"""
import json
import math
import pathlib
import re
import subprocess
import sys
import tempfile

import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import importer_modeles as imp
import selvent_ville as sv  # rect_boite

R = imp.RACINE
SORTIES = R / "docs/plans_routes"
GABARIT = pathlib.Path(__file__).resolve().parent / "rte_poser.gabarit.luau"
DEBUT = ["route_du_festival", "route_de_la_farine", "porte_sud", "route_de_l_ouest", "corniche_des_brisants"]
CARTE = json.loads((R / "docs/refonte/donnees/carte_orrevane.json").read_text(encoding="utf-8"))
# Lieu caché : (paysage de sa région, ce que dit le panneau avant). " / " sépare le français de l'anglais.
CACHES = {"dernier_feu": ("champ_bataille_ancien", "Sentier de cendre / Ash Trail")}
NOMS = {v["id"]: v["nom"] for v in CARTE["villes"]} | {"cathedrale": "La Cathédrale / The Cathedral", "val_daube": "Val d'Aube"}
CENTRES = {v["id"]: (v["x"], v["z"]) for v in CARTE["villes"]} | {"cathedrale": (9500, -16500)}
# Rayon bâti de chaque lieu (studs) : dedans, la route appartient à la ville et on n'y pose rien.
RAYONS = {"val_daube": 900, "aureval": 3300, "port_de_mareval": 1200, "vigile_sur_neige": 650, "cathedrale": 500,
          "hautepine": 900, "selvent": 800, "cantelame": 900, "croquevase": 900, "feuillancre": 800,
          "brasillon": 800, "cruxmont": 800, "dernier_feu": 300, "brechemoulin": 500, "anse_aux_mouettes": 450}
ENTRE_HALTES, HALTE_MAX, BORNE_TOUS = 2200, 2500, 500
PENTE_MAX = 0.6  # studs de haut par stud : environ 31°, à pied comme à cheval
# Ponts déjà posés dans la place (val_daube_route : pont du Festival, pont du Midi).
PONTS_POSES = ((-490, 6702), (-3364, 6356))
CHAUD = ("sable", "desert", "dune", "steppe", "ocre", "mer_de_sable", "sel")
# Largeur, profondeur au sol (manifestes mobilier_ville, meubles_villes, aride).
TAILLES = {"borne_pierre": (3.6, 3.1), "poteau_indicateur": (6.4, 6.0), "lanterne_bois": (2.2, 3.3),
           "abri_voyageur": (13.6, 8.7), "foyer_marmite": (5.0, 5.1), "banc_bois": (6.6, 2.5),
           "tas_de_bois": (10.0, 4.9), "abreuvoir": (8.9, 2.9), "charrette": (6.6, 11.7),
           "tonneaux_caisses": (7.1, 4.5), "tente_toile_b": (13.0, 13.0)}
# Une halte, vue depuis la route (x le long de la route, y vers le fond, face à la route).
HALTE = (("abri_voyageur", 0, 11), ("foyer_marmite", 0, 2), ("banc_bois", -10, 1), ("tas_de_bois", 13, 9))
PETITE = (("foyer_marmite", 0, 1), ("banc_bois", -8, 1))
RELAIS = HALTE + (("abreuvoir", -12, 8), ("charrette", 13, -1), ("tonneaux_caisses", -13, 15), ("lanterne_bois", 8, 0))


# ---------------------------------------------------------------------------------------- données figées
def lire_routes():
    t = (R / "src/shared/data/carte/Routes.lua").read_text(encoding="utf-8")
    routes = {}
    # Routes.lua coupe une route là où elle en suit une autre : plusieurs morceaux portent le même nom.
    for ident, genre, points in re.findall(r'id = "(\w+)",\s*type = "(\w+)",\s*points = "([^"]*)"', t):
        p = np.array([[float(v) for v in q.split(",")] for q in points.split(";") if q])
        routes.setdefault(ident, {"type": genre, "morceaux": []})["morceaux"].append(p)
    figees = json.loads((R / "docs/carte/routes.json").read_text(encoding="utf-8"))
    for ident, q in routes.items():
        f = figees[ident]
        q["ponts"] = f.get("ponts", [])
        # Le trajet entier du voyageur (même tracé, sans les coupures) ; chaque morceau du jeu doit être dessus.
        p = np.array([v[:3] for v in f["points"]], float)
        q["p"] = np.c_[p, np.full(len(p), f["largeur"])]
        arbre = cKDTree(dense(q["p"][:, :2]))
        q["ecart"] = max(float(np.percentile(arbre.query(m[:, :2])[0], 95)) for m in q["morceaux"])
    return routes


def dense(p):
    long = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    s = np.arange(0, long[-1] + 2, 2.0)
    return np.stack([np.interp(s, long, p[:, 0]), np.interp(s, long, p[:, 1])], 1)


def releve(points):
    with tempfile.TemporaryDirectory() as t:
        t = pathlib.Path(t)
        (t / "e.json").write_text(json.dumps({"p": [round(float(v), 2) for q in points for v in q]}))
        subprocess.run(["lune", "run", str(R / "tools/carte/rte_releve.luau"), "--", str(t / "e.json"),
                        str(t / "s.json")], check=True, capture_output=True, cwd=R)
        s = json.loads((t / "s.json").read_text())
    h, e = np.array(s["h"]), np.array(s["e"])
    return h, e, [s["noms"][i] for i in s["b"]]


def batiments():
    """Boîtes de collision (au sol) des villes prêtes à poser : [(Rect, bas, haut, ville)], et leurs ponts."""
    domaines = {}
    for f in sorted(imp.CARTE.glob("*/manifeste.json")):
        for m in json.loads(f.read_text(encoding="utf-8"))["modeles"]:
            domaines.setdefault(m["nom"], f.parent.name)
    lignes = {}
    for f in sorted((R / "docs/plans_villes").glob("*/pose.json")):
        # Mareval existe déjà dans Studio : son pose.json ne porte que des déplacements, ses bâtiments ne sont pas contrôlés.
        lignes[f.parent.name] = json.loads(f.read_text(encoding="utf-8")).get("poses", [])
    f = R / "docs/plans_villes/brechemoulin/poses.txt"
    lignes["brechemoulin"] = f.read_text(encoding="utf-8").splitlines()
    cache, murs, ponts, inconnus = {}, [], [], set()
    for ville, liste in lignes.items():
        for ligne in liste:
            mots = ligne.split()
            if len(mots) < 4:
                continue
            nom, x, z, lacet = mots[0], float(mots[1]), float(mots[2]), float(mots[3])
            cles = dict(m.split("=", 1) for m in mots[4:] if "=" in m)
            if nom.startswith("pont"):
                ponts.append((x, z))
                continue
            d = domaines.get(nom)
            if not d:
                inconnus.add(nom)
                continue
            if nom not in cache:
                m = next(q for q in imp.manifeste(d)["modeles"] if q["nom"] == nom)
                cache[nom] = imp.boites(d, m)
            y = float(cles.get("y", "nan"))
            for b in cache[nom]:
                if b[3] != "bloc":
                    continue
                demi = float((np.abs(b[2]) @ (b[1] / 2))[1])
                bas, haut = b[0][1] - demi, b[0][1] + demi
                if haut - bas > 1.5:  # un plancher ou une dalle n'arrête personne
                    murs.append((sv.rect_boite(x, z, lacet, b), y + bas, y + haut, ville, nom))
    return murs, ponts, inconnus


# ---------------------------------------------------------------------------------------- une route
class Route:
    def __init__(self, ident, q):
        self.ident, self.genre, self.ponts_figes = ident, q["type"], q["ponts"]
        p = q["p"]
        long = np.r_[0, np.cumsum(np.hypot(*np.diff(p[:, :2], axis=0).T))]
        self.long = float(long[-1])
        self.s = np.arange(0, self.long, 4.0)
        self.xz = np.stack([np.interp(self.s, long, p[:, 0]), np.interp(self.s, long, p[:, 1])], 1)
        self.y = np.interp(self.s, long, p[:, 2])
        self.demi = np.interp(self.s, long, p[:, 3]) / 2
        d = np.gradient(self.xz, axis=0)
        self.u = d / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
        self.n = np.stack([-self.u[:, 1], self.u[:, 0]], 1)
        self.arbre = cKDTree(self.xz)
        self.bouts = [min(CENTRES, key=lambda k: math.dist(CENTRES[k], self.xz[i])) for i in (0, -1)]
        # La route part du Val d'Aube, qui n'est pas une « ville » de la carte.
        for k, i in enumerate((0, -1)):
            if math.dist(self.xz[i], CENTRES[self.bouts[k]]) > 2500:
                self.bouts[k] = None

    def k(self, s):
        return int(np.clip(round(s / 4.0), 0, len(self.s) - 1))

    def point(self, s, cote=0.0):
        k = self.k(s)
        return self.xz[k] + self.n[k] * cote

    def en_ville(self, s, marge=0.0):
        x = self.xz[self.k(s)]
        return any(math.dist(x, CENTRES[v]) < RAYONS.get(v, 600) + marge for v in CENTRES)


def lacet_vers(dx, dz):
    """Façade (+z du modèle) tournée vers (dx, dz)."""
    return math.degrees(math.atan2(dx, dz)) % 360


def lacet_axe(dx, dz):
    """Axe x du modèle le long de (dx, dz) : les ponts."""
    return math.degrees(math.atan2(-dz, dx)) % 360


def ponts(route, h, eau, murs_ponts, assemblages, faits):
    """(ponts à poser, intervalles de route portés, fautes, avis)."""
    poses, portes, fautes, avis, rampes = [], [], [], [], []
    for pont in route.ponts_figes:
        c = np.array([pont["x"], pont["z"]], float)
        k = int(route.arbre.query(c)[1])
        s = float(route.s[k])
        if any(math.dist(c, q) < 150 for q in PONTS_POSES):
            portes.append((s - pont["portee"] / 2 - 30, s + pont["portee"] / 2 + 30, "déjà posé"))
            continue
        if any(math.dist(c, q) < 60 for q in murs_ponts):
            portes.append((s - pont["portee"] / 2 - 15, s + pont["portee"] / 2 + 15, "dans la ville"))
            continue
        if any(math.dist(c, q[:2]) < 40 for q in faits):
            q = next(q for q in faits if math.dist(c, q[:2]) < 40)
            portes.append((s - q[2], s + q[2], "partagé"))
            continue
        famille = {"principale": "arc_pierre", "secondaire": "bois_couvert", "sentier": "suspendu"}[route.genre]
        # Longueur d'eau réellement rencontrée autour du milieu.
        pres = np.flatnonzero((np.abs(route.s - s) < pont["portee"] / 2 + 60) & eau)
        besoin = max(pont["portee"], 2 * float(np.abs(route.s[pres] - s).max()) + 4 if len(pres) else 0)
        # L'arche de pierre n'existe que par 40 : trop long de plus de 20, on prend le bois couvert (par 20).
        if famille == "arc_pierre" and not any(-2 <= int(t) - besoin <= 20 for t in assemblages[famille]):
            famille = "bois_couvert"
        tailles = sorted(int(t) for t in assemblages[famille])
        taille = next((t for t in tailles if t >= besoin - 2), None)
        if taille is None:
            fautes.append(f"pont ({c[0]:.0f}, {c[1]:.0f}) : {besoin:.0f} studs d'eau, aucune travée assez longue")
            taille = tailles[-1]
        u = route.u[k]
        lacet = lacet_axe(*u)
        for rang, piece in enumerate(assemblages[famille][str(taille)]):
            px = piece["position"][0]
            q = c + u * px
            poses.append((piece["piece"], float(q[0]), float(q[1]), (lacet + piece.get("rot_z", 0)) % 360,
                          float(pont["y"]), f"pont_{len(portes)}_{rang}"))
        portes.append((s - taille / 2 - 12, s + taille / 2 + 12, famille))
        faits.append((float(c[0]), float(c[1]), taille / 2 + 12))
        # Le tablier doit raccorder la rive : en l'air, une rampe de pierre ; enterré, on le signale.
        for sens in (-1, 1):
            bout = s + sens * (taille / 2 + 10)
            sol = float(h[route.k(bout)])
            ecart = sol - pont["y"]
            if ecart < -1.2:
                for longueur in range(6, 61, 2):
                    chute = pont["y"] - float(h[route.k(bout + sens * longueur)])
                    if chute <= 0.5 * longueur:
                        break
                else:
                    fautes.append(f"pont ({c[0]:.0f}, {c[1]:.0f}) : {-ecart:.0f} studs de vide, pas de rampe possible")
                    continue
                milieu = route.point(bout + sens * longueur / 2)
                monte = -sens * route.u[route.k(bout)]
                rampes.append((float(milieu[0]), float(pont["y"] - chute / 2), float(milieu[1]), 14.0,
                               float(max(chute, 0.4)), float(longueur), lacet_vers(*monte)))
                avis.append(f"pont ({c[0]:.0f}, {c[1]:.0f}) : rampe de pierre de {longueur} studs ({chute:.1f} de haut)")
            elif ecart > 3:
                avis.append(f"pont ({c[0]:.0f}, {c[1]:.0f}) : bout du tablier enterré de {ecart:.1f} studs, à regarder")
    return poses, portes, fautes, avis, rampes


def habiller(ident, q, tous_arbres, murs, murs_ponts, assemblages, deja):
    route = Route(ident, q)
    propre_arbre = cKDTree(np.vstack([dense(m[:, :2]) for m in q["morceaux"]]))

    def propre(s):
        return propre_arbre.query(route.point(s))[0] < 20

    off = route.n * (route.demi * 0.8)[:, None]
    n = len(route.s)
    h, e, biomes = releve(np.r_[route.xz, route.xz + off, route.xz - off])
    eau = (e.reshape(3, n) > h.reshape(3, n) + 0.3).any(0)
    h, biome = h[:n], biomes[:n]
    p_ponts, portes, fautes, avis, rampes = ponts(route, h, eau, murs_ponts, assemblages, deja["ponts"])
    porte = np.zeros(n, bool)
    for a, b, _ in portes:
        porte |= (route.s >= a) & (route.s <= b)

    # --- contrôles du tracé
    pente = np.zeros(n)
    pente[2:-2] = np.abs(h[4:] - h[:-4]) / 16
    pente[porte] = 0
    for nom, masque in (("eau sans pont ni gué", eau & ~porte), (f"pente de plus de {PENTE_MAX}", pente > PENTE_MAX)):
        ks = np.flatnonzero(masque)
        for groupe in np.split(ks, np.flatnonzero(np.diff(ks) > 6) + 1) if len(ks) else []:
            x, z = route.xz[groupe[len(groupe) // 2]]
            detail = f" (max {pente[groupe].max():.2f})" if "pente" in nom else ""
            fautes.append(f"{nom} : ({x:.0f}, {z:.0f}), sur {4 * len(groupe)} studs{detail}")
    # Bâtiments des villes prêtes : rien à moins de 3 studs de l'axe, à hauteur de cavalier.
    gros = cKDTree([m[0].c for m in murs])
    touches = {}
    for k in range(0, n, 2):
        for j in gros.query_ball_point(route.xz[k], 40):
            r, bas, haut, ville, nom = murs[j]
            if not math.isnan(bas) and (haut < h[k] + 1.2 or bas > h[k] + 9):
                continue
            if r.touche(bm.Rect(*route.xz[k], 1, 0, 3, 3), -0.5):
                touches.setdefault((ville, nom), route.xz[k])
    for (ville, nom), (x, z) in touches.items():
        au_bout = min(math.dist((x, z), route.xz[0]), math.dist((x, z), route.xz[-1]))
        message = f"la route traverse {nom} ({ville}) vers ({x:.0f}, {z:.0f})"
        # Au bout même de la route, c'est le lieu où l'on arrive (le grand chêne de Hautépine) : à contourner à pied.
        (avis if au_bout < 60 else fautes).append(message)

    # --- ce qu'on pose : candidats, puis relevé d'un coup
    demandes = []  # (groupe, [essais], contrôle de platitude) ; un essai = [(modèle, x, z, lacet, clé)]

    def meuble(modele, s, cote, cle, regard=True):
        c = route.point(s, cote)
        u = route.u[route.k(s)]
        nn = route.n[route.k(s)] * (1 if cote >= 0 else -1)
        lacet = lacet_vers(*-nn) if regard else lacet_vers(*u)
        return (modele, float(c[0]), float(c[1]), round(lacet, 1), cle)

    def essais_meuble(modele, s, marge, cle, cote=1):
        d = route.demi[route.k(s)] + marge
        return [[meuble(modele, s + ds, sens * (d + dd), cle)] for ds in (0, 12, -12, 28, -28)
                for sens in (cote, -cote) for dd in (0, 4)]

    for i, s in enumerate(np.arange(BORNE_TOUS, route.long, BORNE_TOUS)):
        if not route.en_ville(s) and propre(s):
            if not any(math.dist(route.point(s), q) < 220 for q in deja["bornes"]):
                deja["bornes"].append(route.point(s))
                demandes.append(("borne", essais_meuble("borne_pierre", s, 3.5, f"borne_{i}", 1 if i % 2 else -1), 2.5))
    lampe = 0
    for s in np.arange(0, route.long, 60.0):
        if not route.en_ville(s) and route.en_ville(s, 500) and propre(s):
            demandes.append(("lanterne", essais_meuble("lanterne_bois", s, 2.5, f"lampe_{lampe}",
                                                       1 if lampe % 2 else -1), 2.5))
            lampe += 1
    # Tronçons hors des villes : panneaux aux sorties, haltes entre deux.
    dehors = np.array([not route.en_ville(s) for s in route.s])
    ks = np.flatnonzero(dehors)
    troncons = [(float(route.s[g[0]]), float(route.s[g[-1]])) for g in
                (np.split(ks, np.flatnonzero(np.diff(ks) > 1) + 1) if len(ks) else [])]
    # Un lieu qu'on ne doit pas nommer avant d'être dans sa région (son paysage).
    entrees = {v: float(route.s[max([k for k, n in enumerate(biome) if n != sol], default=0)])
               for v, (sol, _) in CACHES.items() if v in route.bouts}

    def libelle(vers, s, distance):
        if vers in CACHES and s <= entrees.get(vers, 0):
            return (CACHES[vers][1], "")
        return (NOMS.get(vers, vers), int(round(distance / 100) * 100))

    panneaux = {}
    haltes = []
    numero = 0
    for a, b in troncons:
        if b - a < 150:
            continue
        for bout, s, vers, dist in ((0, a + 30, route.bouts[1], route.long - a), (1, b - 30, route.bouts[0], b)):
            if vers and propre(s):
                cle = f"panneau_{len(panneaux)}"
                panneaux[cle] = (*libelle(vers, s, dist), bout)
                demandes.append(("panneau", essais_meuble("poteau_indicateur", s, 5.5, cle, 1 if bout else -1), 2.5))
        nb = max(0, math.ceil((b - a) / ENTRE_HALTES) - 1)
        for i in range(nb):
            s = a + (b - a) * (i + 1) / (nb + 1)
            if any(math.dist(route.point(s), q) < 600 for q in deja["haltes"]):
                continue  # halte d'une route qui passe au même endroit
            relais = numero % 3 == 1
            essais = []
            # La grande halte d'abord ; sur un versant, un feu et un banc suffisent.
            compositions = [RELAIS if relais else HALTE, PETITE]
            for composition, ds in ((c, d) for c in compositions
                                    for d in (0, 60, -60, 120, -120, 180, -180, 260, -260, 340, -340)):
                for cote, recul in ((1, 4), (-1, 4), (1, 14), (-1, 14), (1, 28), (-1, 28)):
                    k = route.k(s + ds)
                    u, nn = route.u[k], route.n[k] * cote
                    base = route.xz[k] + nn * (route.demi[k] + recul)
                    lot = []
                    for m, (modele, lx, ly) in enumerate(composition):
                        if modele == "abri_voyageur" and any(mot in biome[k].lower() for mot in CHAUD):
                            modele = "tente_toile_b"
                        c = base + u * lx + nn * ly
                        lot.append((modele, float(c[0]), float(c[1]), round(lacet_vers(*-nn), 1),
                                    f"halte_{numero}_{m}"))
                    essais.append(lot)
            demandes.append(("halte", essais, 3.5))
            vers = route.bouts[1] or route.bouts[0]
            if vers:
                cle = f"panneau_{len(panneaux)}"
                dist = route.long - s if vers == route.bouts[1] else s
                panneaux[cle] = (*libelle(vers, s - 40, dist), 0)
                demandes.append(("panneau", essais_meuble("poteau_indicateur", s - 40, 5.5, cle), 2.5))
            haltes.append((numero, s, relais))
            numero += 1

    def semis(modele, x, z, lacet):
        w, d = TAILLES[modele]
        r = bm.rect_local(x, z, lacet, -w / 2, w / 2, -d / 2, d / 2)
        return r, [r.c + i * r.a * r.u + j * r.b * r.v for i in (-1, 0, 1) for j in (-1, 0, 1)]

    points, index = [], []
    for _, essais, _ in demandes:
        for lot in essais:
            for modele, x, z, lacet, _ in lot:
                r, pts = semis(modele, x, z, lacet)
                index.append((len(points), r))
                points += pts
    sh, se, _ = releve(points) if points else (np.zeros(0), np.zeros(0), [])
    mouille = se > sh + 0.1
    pris, poses, manques, it = deja.setdefault("objets", []), [], [], iter(index)
    for groupe, essais, tolerance in demandes:
        places = [[(m, next(it)) for m in lot] for lot in essais]
        for lot in places:
            ok, bas, haut, faits = True, 1e9, -1e9, []
            for (modele, x, z, lacet, cle), (i0, r) in lot:
                hs = sh[i0:i0 + 9]
                bas, haut = min(bas, hs.min()), max(haut, hs.max())
                rayon = math.hypot(r.a, r.b)
                if mouille[i0:i0 + 9].any() or route.en_ville((route.s[route.arbre.query(r.c)[1]])):
                    ok = False
                # Aucune chaussée (celle-ci ni une autre) sous l'objet.
                elif any(len(arbre.query_ball_point(q, demi + 0.4)) for arbre, demi in tous_arbres
                         for q in points[i0:i0 + 9]):
                    ok = False
                elif any(r.touche(o, 0.5) for o in pris if math.dist(o.c, r.c) < 30):
                    ok = False
                elif any(r.touche(murs[j][0]) for j in gros.query_ball_point(r.c, rayon + 30)):
                    ok = False
                elif hs.max() - hs.min() > (tolerance if groupe == "halte" else 4):
                    ok = False
                if not ok:
                    break
                y = float(hs.max()) if groupe == "halte" else float(np.median(hs))
                faits.append((modele, x, z, lacet, round(y + 0.05, 2), cle, r))
            if ok and (groupe != "halte" or haut - bas <= tolerance + 1.5):
                pris += [f[6] for f in faits]
                poses += [f[:6] for f in faits]
                break
        else:
            manques.append((groupe, essais[0][0][1], essais[0][0][2]))
    poses += p_ponts
    for groupe, x, z in manques:
        (fautes if groupe == "halte" else avis).append(f"pas de place pour : {groupe} vers ({x:.0f}, {z:.0f})")
    # --- écart entre deux lieux sûrs (ville ou halte)
    mes = [(x, z) for m, x, z, _, _, c in poses if m == "foyer_marmite" and c.startswith("halte_")]
    deja["haltes"] += mes
    surs = sorted(float(route.s[k]) for d, k in (route.arbre.query(q) for q in deja["haltes"]) if d < 600)
    pire = 0.0
    for a, b in troncons:
        jalons = [a, *[s for s in surs if a <= s <= b], b]
        pire = max(pire, float(np.max(np.diff(jalons))))
    if pire > HALTE_MAX:
        fautes.append(f"{pire:.0f} studs sans halte ni ville")
    bilan = {"longueur": round(route.long), "de": route.bouts[0], "vers": route.bouts[1], "haltes": len(surs),
             "écart max": round(pire), "pente max": round(float(pente.max()), 2), "ponts": [p[2] for p in portes],
             "poses": len(poses)}
    return route, h, e[:n], porte, poses, panneaux, rampes, fautes, avis, bilan


# ---------------------------------------------------------------------------------------- sorties
def ecrire(route, poses, panneaux, rampes):
    dossier = SORTIES / f"rte_{route.ident}"
    dossier.mkdir(parents=True, exist_ok=True)
    l_poses = [f"{m} {x:.1f} {z:.1f} {lac:g} y={y:.2f} sol=garder cle={c}" for m, x, z, lac, y, c in poses]
    l_rampes = [" ".join(f"{v:.2f}" for v in r) for r in rampes]
    l_pan = [f"{c}|{nom}|{dist}" for c, (nom, dist, _) in panneaux.items()]
    pas = route.xz[::8]
    l_axe = [f"{x:.0f} {z:.0f} {d:g}" for (x, z), d in zip(pas, route.demi[::8])]
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@ROUTE@", [f"rte_{route.ident}"]), ("@POSES@", l_poses), ("@PANNEAUX@", l_pan), ("@RAMPES@", l_rampes),
                   ("@AXE@", l_axe)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(dossier / "poser.luau", texte)
    imp.ecrire(dossier / "pose.json", json.dumps({"poses": l_poses, "panneaux": l_pan, "rampes": l_rampes}, ensure_ascii=False, indent=0))


def dessiner(route, h, e, porte, poses):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, (ax, prof) = plt.subplots(2, 1, figsize=(14, 12), gridspec_kw={"height_ratios": [3, 1]})
    ax.plot(*route.xz.T, color="#a8906a", lw=3)
    eau = e > h + 0.3
    ax.plot(*route.xz[eau].T, ".", color="#2a6fd0", ms=6)
    formes = {"halte_": ("s", "#c0392b", 9), "borne": ("o", "#444444", 3), "lampe": (".", "#e0a000", 6),
              "panneau": ("^", "#1d7a3a", 8), "pont": ("D", "#5b2d86", 6)}
    for m, x, z, _, _, c in poses:
        for debut, (forme, couleur, taille) in formes.items():
            if c.startswith(debut) and (debut != "halte_" or c.endswith("_1")):
                ax.plot(x, z, forme, color=couleur, ms=taille)
    for v, (x, z) in CENTRES.items():
        if np.min(np.hypot(*(route.xz - (x, z)).T)) < 1500:
            ax.add_patch(plt.Circle((x, z), RAYONS.get(v, 600), fill=False, color="#888888", ls="--"))
            ax.text(x, z, NOMS[v], fontsize=11, ha="center")
    ax.set_aspect("equal", adjustable="datalim")
    ax.invert_yaxis()
    ax.set_title(f"{route.ident} ({route.long:.0f} studs). Carré rouge : halte ; triangle vert : panneau ; rond : borne ; "
                 "jaune : lanterne ; losange : pont posé ; bleu : eau sous la route ; cercle : ville", fontsize=10)
    prof.plot(route.s, h, color="#5b6e86", lw=1)
    prof.plot(route.s, np.where(eau, e, np.nan), color="#2a6fd0", lw=2)
    prof.plot(route.s, np.where(porte, route.y, np.nan), color="#5b2d86", lw=3)
    prof.set_title("profil : sol (gris), eau (bleu), ponts (violet)", fontsize=10)
    image = R / f"art/preview/carte/rte_{route.ident}.png"
    f.savefig(image, dpi=80, bbox_inches="tight")
    plt.close(f)


def main():
    routes = lire_routes()
    voulues = list(routes) if sys.argv[1:] == ["tous"] else sys.argv[1:] or DEBUT
    assemblages = imp.lire_json(imp.CARTE / "ponts_route/manifeste.json", {})["assemblages"]
    murs, murs_ponts, inconnus = batiments()
    arbres = []
    for q in routes.values():
        r = Route("", q)
        arbres.append((r.arbre, float(r.demi.max())))
    inconnue = [v for v in voulues if v not in routes]
    assert not inconnue, f"route inconnue : {inconnue}"
    ordre = DEBUT + [k for k in routes if k not in DEBUT]
    deja = {"ponts": [], "bornes": [], "haltes": []}
    total = 0
    for ident in ordre:
        route, h, e, porte, poses, panneaux, rampes, fautes, avis, bilan = habiller(
            ident, routes[ident], arbres, murs, murs_ponts, assemblages, deja)
        if ident not in voulues:
            continue
        if routes[ident]["ecart"] > 20:
            fautes.append(f"Routes.lua s'écarte de routes.json de {routes[ident]['ecart']:.0f} studs")
        ecrire(route, poses, panneaux, rampes)
        dessiner(route, h, e, porte, poses)
        total += len(fautes)
        print(f"== {ident} : {bilan}")
        for x in avis:
            print("   avis :", x)
        for x in fautes:
            print("   FAUTE :", x)
    if inconnus:
        print("modèles de ville sans manifeste (non contrôlés) :", sorted(inconnus))
    print(f"{total} faute(s) sur {len(voulues)} route(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
