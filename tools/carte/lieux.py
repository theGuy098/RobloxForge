"""Les petits lieux le long des routes (préfixe lieu_) : jamais plus d'une minute de marche sans rien à voir.

    python3 tools/carte/lieux.py        demande lune, numpy, scipy, matplotlib ; lance d'abord routes.py

1. Pose une mise en scène à chaque lieu de data/DecouvertesData (son fichier n'est pas touché).
2. Mesure, sur chaque route, les trous entre deux choses à voir : ville, halte, pont, trouvaille proche, entrée de donjon.
3. Comble les trous avec des lieux de la région.

Sorties : docs/plans_lieux/<groupe>/{pose.json, poser.luau}, docs/plans_lieux/trous.json, art/preview/carte/lieu_*.png.
Terrain figé : rien n'est creusé, rien n'est vérifié dans Studio.
"""
import json
import math
import pathlib
import re
import sys

import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import importer_modeles as imp
import routes as rt
import selvent_ville as sv
from lieu_compositions import DECOUVERTES, DOMAINES, PETITS, REGIONS

R = imp.RACINE
SORTIES = R / "docs/plans_lieux"
GABARIT = pathlib.Path(__file__).resolve().parent / "lieu_poser.gabarit.luau"
UNE_MINUTE = 960.0     # 16 studs par seconde (marche)
VISIBLE = 220.0        # une trouvaille à cette distance de la route se voit en passant
BUDGET_LIEU = 80_000   # triangles d'un lieu
BUDGET_VUE = 500_000   # triangles à moins de 768 studs d'un point
COTE, PAS = 420.0, 5.0  # carré de relief relevé autour d'un emplacement
N = int(COTE / PAS) + 1
sv.DOMAINES = DOMAINES
Rect = bm.Rect


def fiche(nom):
    return sv.fiche(nom)


def decouvertes():
    t = (R / "src/shared/data/DecouvertesData.lua").read_text(encoding="utf-8")
    motif = r'id = "(\w+)",\s*genre = "(\w+)",\s*region = "(\w+)",\s*x = (-?[\d.]+),\s*z = (-?[\d.]+)'
    return [(i, g, r, float(x), float(z)) for i, g, r, x, z in re.findall(motif, t)]


class Monde:
    def __init__(self):
        self.routes = {i: rt.Route(i, q) for i, q in rt.lire_routes().items()}
        self.axes = np.vstack([r.xz for r in self.routes.values()])
        self.demis = np.concatenate([r.demi for r in self.routes.values()])
        self.arbre_routes = cKDTree(self.axes)
        murs, _, _ = rt.batiments()
        self.murs = [m[0] for m in murs]
        self.arbre_murs = cKDTree([m.c for m in self.murs])
        self.occupe = []  # rectangles déjà pris : objets des routes puis lieux
        self.haltes, self.ponts = [], []
        figees = json.loads((R / "docs/carte/routes.json").read_text(encoding="utf-8"))
        for ident, r in self.routes.items():
            self.ponts += [(p["x"], p["z"]) for p in figees[ident].get("ponts", [])]
            poses = json.loads((R / f"docs/plans_routes/rte_{ident}/pose.json").read_text(encoding="utf-8"))["poses"]
            for ligne in poses:
                nom, x, z = ligne.split()[:3]
                self.occupe.append(Rect(float(x), float(z), 1, 0, 7, 7))
                if "cle=halte_" in ligne and nom == "foyer_marmite":
                    self.haltes.append((float(x), float(z)))
        carte = json.loads((R / "docs/refonte/donnees/carte_orrevane.json").read_text(encoding="utf-8"))
        self.donjons = [(d["x"], d["z"]) for d in carte["donjons"]]
        self.interdits = self.donjons + [(q["x"], q["z"]) for q in carte["lieux"]]  # gardés pour leurs auteurs
        self.villes = [(v["x"], v["z"], rt.RAYONS.get(v["id"], 600)) for v in carte["villes"]]
        self.nouveaux = []

    def en_ville(self, x, z):
        return any(math.dist((x, z), (a, b)) < rayon for a, b, rayon in self.villes)

    def libre(self, r, marge=1.0):
        x, z = r.c
        rayon = math.hypot(r.a, r.b)
        for k in self.arbre_routes.query_ball_point((x, z), rayon + 30):
            if r.touche(Rect(*self.axes[k], 1, 0, self.demis[k], self.demis[k])):
                return False
        if any(r.touche(self.murs[k], 3) for k in self.arbre_murs.query_ball_point((x, z), rayon + 80)):
            return False
        if any(math.dist((x, z), q) < rayon + 130 for q in self.interdits):
            return False
        return not any(abs(o.c[0] - x) < 90 and abs(o.c[1] - z) < 90 and r.touche(o, marge) for o in self.occupe)


class Terrain:
    """Relief relevé par carrés autour des emplacements voulus (un seul appel à lune)."""

    def __init__(self, centres):
        g = np.linspace(-COTE / 2, COTE / 2, N)
        X, Z = np.meshgrid(g, g)
        xz = np.concatenate([np.c_[X.ravel() + x, Z.ravel() + z] for x, z in centres])
        h, e, biomes = [], [], []
        for a in range(0, len(xz), 300_000):
            hh, ee, bb = rt.releve(xz[a:a + 300_000])
            h.append(hh), e.append(ee)
        self.centres = centres
        self.h = np.concatenate(h).reshape(len(centres), N, N)
        self.e = np.concatenate(e).reshape(len(centres), N, N)

    def lire(self, k, pts):
        cx, cz = self.centres[k]
        c = [(pts[:, 1] - cz + COTE / 2) / PAS, (pts[:, 0] - cx + COTE / 2) / PAS]
        if min(c[0].min(), c[1].min()) < 0 or max(c[0].max(), c[1].max()) > N - 1:
            return None, True
        h = map_coordinates(self.h[k], c, order=1)
        e = map_coordinates(self.e[k], c, order=0)
        return h, bool((e > h - 0.3).any())


def poser_lieu(monde, terrain, k, ancre, u, n, elements, cle):
    """Les éléments autour de `ancre` (u le long, n vers le fond). Rend la liste posée, ou None sans la pièce principale."""
    poses, pris = [], []
    regard = rt.lacet_vers(*-n)
    for i, (nom, dx, dz, tour) in enumerate(elements):
        f = fiche(nom)
        a, b, c, d = f["emprise"]
        grand = max(b - a, d - c)
        pose = None
        # La place voulue, puis un peu à côté : le terrain ne bouge pas, c'est l'objet qui bouge.
        for ex, ez in ((0, 0), (0, 5), (5, 0), (-5, 0), (0, 11), (9, 9), (-9, 9), (0, -5)):
            p = ancre + u * (dx + ex) + n * (dz + ez)
            lacet = (regard + tour) % 360
            r = bm.rect_local(float(p[0]), float(p[1]), lacet, a, b, c, d)
            sol, mouille = terrain.lire(k, r.semis(3.0))
            if sol is None or mouille or not monde.libre(r, -0.5):
                continue
            if any(r.touche(o, -0.5) for o in pris):
                continue
            # Maison : presque à plat. Meuble : 1,6 stud. Roche ou ruine : elle s'enfonce un peu dans la pente.
            maison = nom.startswith(("maison_", "cabane_trappeur"))
            rocheux = f["murs"] == [] or nom.startswith(("rocher", "mur_eboule", "arche", "ruine", "colonne", "menhir", "cairn", "charrette"))
            limite = 2.2 if maison else min(1.6 + 0.08 * grand, 5.0) if rocheux else 1.6
            if float(np.ptp(sol)) > limite:
                continue
            y = float(sol.max()) if maison else float(np.percentile(sol, 25 if rocheux else 60))
            pose = (nom, float(p[0]), float(p[1]), round(lacet, 1), round(y, 2), f"{cle}_{i}", r)
            break
        if pose:
            poses.append(pose)
            pris.append(pose[6])
        elif i == 0:
            return None
    return poses


def triangles(poses):
    return sum(fiche(p[0])["tris"][0] for p in poses)


def trouvailles(monde):
    """Une mise en scène sur chaque lieu de DecouvertesData. Le point du lieu reste libre (rayon 4)."""
    liste = decouvertes()
    terrain = Terrain([(x, z) for _, _, _, x, z in liste])
    faits, rates = [], []
    for k, (ident, genre, region, x, z) in enumerate(liste):
        _, j = monde.arbre_routes.query((x, z))
        vers_route = monde.axes[j] - (x, z)
        meilleur = None
        elements = DECOUVERTES.get(ident)
        if not elements:
            rates.append(f"{ident} : pas de mise en scène écrite")
            continue
        monde.occupe.append(Rect(x, z, 1, 0, 3, 3))  # le point lui-même
        for ecart in (0, 45, -45, 90, -90, 135, -135, 180):
            ang = math.atan2(*vers_route[::-1]) + math.pi + math.radians(ecart)
            n = np.array([math.cos(ang), math.sin(ang)])
            u = np.array([n[1], -n[0]])
            essai = poser_lieu(monde, terrain, k, np.array([x, z]), u, n, elements, f"lieu_{ident}")
            if essai and (meilleur is None or len(essai) > len(meilleur)):
                meilleur = essai
            if meilleur and len(meilleur) == len(elements):
                break
        if not meilleur:
            rates.append(f"{ident} ({x:.0f}, {z:.0f}) : la pièce principale ne tient pas ({elements[0][0]})")
            continue
        monde.occupe += [p[6] for p in meilleur]
        faits.append({"id": ident, "genre": genre, "region": region, "x": x, "z": z, "poses": meilleur,
                      "manque": len(elements) - len(meilleur)})
    return liste, faits, rates


def a_voir(monde, route, lieux):
    """Abscisses (le long de la route) où il y a quelque chose à voir."""
    s = set()
    for points, portee in ((monde.haltes, 60), (monde.ponts, 60), (monde.donjons, 250), (lieux, VISIBLE)):
        if points:
            d, k = route.arbre.query(points)
            s |= {round(float(route.s[j])) for dist, j in zip(np.atleast_1d(d), np.atleast_1d(k)) if dist < portee}
    ville = [monde.en_ville(*p) for p in route.xz]
    s |= {round(float(a)) for a, v in zip(route.s, ville) if v}
    s |= {0, round(route.long)}  # le départ et l'arrivée : on y voit le lieu d'où l'on vient
    return np.array(sorted(s), float)


def trous(s):
    return [(float(a), float(b)) for a, b in zip(s[:-1], s[1:]) if b - a > UNE_MINUTE]


def region_de(x, z, liste):
    return min(liste, key=lambda q: math.dist((x, z), (q[3], q[4])))[2]


def combler(monde, liste, faits):
    """Les lieux ajoutés le long des routes, route par route ; un lieu sert à toutes les routes qui le voient."""
    centres = [(f["x"], f["z"]) for f in faits]
    avant, voulus = {}, []
    for ident, route in monde.routes.items():
        avant[ident] = trous(a_voir(monde, route, centres))
        for a, b in avant[ident]:
            nb = math.ceil((b - a) / (UNE_MINUTE * 0.92)) - 1
            for i in range(nb):
                voulus.append((ident, a + (b - a) * (i + 1) / (nb + 1)))
    # Relevé autour de chaque emplacement voulu.
    terrain = Terrain([tuple(monde.routes[i].point(s)) for i, s in voulus])
    numero, ajoutes, rang = 0, [], {}

    def essayer(ident, s, k):
        nonlocal numero
        route = monde.routes[ident]
        x0, z0 = route.point(s)
        region = region_de(x0, z0, liste)
        menu = REGIONS[region]
        depart = rang.get(region, 0)
        for ds in (0, 60, -60, 120, -120, 170, -170):
            j = route.k(s + ds)
            if monde.en_ville(*route.xz[j]):
                continue
            for m in range(len(menu)):
                genre, raison, elements = menu[(depart + m) % len(menu)]
                for recul in (7, 22, 45):
                    for cote in ((1, -1) if numero % 2 else (-1, 1)):
                        n = route.n[j] * cote
                        u = route.u[j] * cote
                        ancre = route.xz[j] + n * (route.demi[j] + recul)
                        poses = poser_lieu(monde, terrain, k, ancre, u, n, elements, f"lieu_r{numero}")
                        if not poses or len(poses) < min(2, len(elements)) or triangles(poses) > BUDGET_LIEU:
                            continue
                        monde.occupe += [p[6] for p in poses]
                        lieu = {"id": f"r{numero}", "genre": genre, "raison": raison, "region": region, "route": ident,
                                "x": round(float(ancre[0])), "z": round(float(ancre[1])), "s": float(route.s[j]),
                                "poses": poses}
                        ajoutes.append(lieu)
                        rang[region] = depart + m + 1
                        numero += 1
                        return True
        for ds in range(0, 481, 30):
            for signe in (1, -1):
                j = route.k(s + ds * signe)
                if monde.en_ville(*route.xz[j]):
                    continue
                for genre, raison, elements in PETITS:
                    for recul in (2, 5, 9, 15):
                        for cote in (1, -1):
                            n, u = route.n[j] * cote, route.u[j] * cote
                            ancre = route.xz[j] + n * (route.demi[j] + recul)
                            poses = poser_lieu(monde, terrain, k, ancre, u, n, elements, f"lieu_r{numero}")
                            if poses:
                                monde.occupe += [p[6] for p in poses]
                                ajoutes.append({"id": f"r{numero}", "genre": genre, "raison": raison, "region": region,
                                                "route": ident, "x": round(float(ancre[0])),
                                                "z": round(float(ancre[1])), "s": float(route.s[j]), "poses": poses})
                                numero += 1
                                return True
        return False

    for k, (ident, s) in enumerate(voulus):
        route = monde.routes[ident]
        vus = a_voir(monde, route, centres + [(q["x"], q["z"]) for q in ajoutes])
        # Déjà comblé par un lieu d'une autre route (tronçon commun) ?
        avant_s, apres_s = vus[vus <= s].max(), vus[vus >= s].min()
        if apres_s - avant_s <= UNE_MINUTE:
            continue
        essayer(ident, s, k)
    # Seconde passe : les trous qui restent (un emplacement n'a rien donné), mesurés à nouveau.
    restants = []
    for ident, route in monde.routes.items():
        for a, b in trous(a_voir(monde, route, centres + [(q["x"], q["z"]) for q in ajoutes])):
            nb = math.ceil((b - a) / (UNE_MINUTE * 0.75)) - 1
            restants += [(ident, a + (b - a) * (i + 1) / (nb + 1)) for i in range(nb)]
    if restants:
        terrain = Terrain([tuple(monde.routes[i].point(s)) for i, s in restants])
        for k, (ident, s) in enumerate(restants):
            essayer(ident, s, k)
    return avant, ajoutes


def ecrire(groupe, lieux):
    dossier = SORTIES / groupe
    dossier.mkdir(parents=True, exist_ok=True)
    l_poses, l_reperes = [], []
    for q in lieux:
        for nom, x, z, lacet, y, cle, _ in q["poses"]:
            l_poses.append(f"{nom} {x:.1f} {z:.1f} {lacet:g} y={y:.2f} sol=garder cle={cle}")
        y = q["poses"][0][4]
        l_reperes.append(f"{q['id']} {q['genre']} {q.get('raison', q['genre'])} {q['x']:.0f} {y:.1f} {q['z']:.0f}")
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@GROUPE@", groupe), ("@POSES@", "\n".join(l_poses)), ("@REPERES@", "\n".join(l_reperes))):
        texte = texte.replace(cle, v)
    imp.ecrire(dossier / "poser.luau", texte)
    imp.ecrire(dossier / "pose.json", json.dumps({"poses": l_poses, "reperes": l_reperes}, ensure_ascii=False, indent=0))


def dessiner(monde, faits, ajoutes, restes):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon

    fig, ax = plt.subplots(figsize=(16, 14))
    for r in monde.routes.values():
        ax.plot(*r.xz.T, color="#a89070", lw=1)
    for x, z, rayon in monde.villes:
        ax.add_patch(plt.Circle((x, z), rayon, fill=False, color="grey", lw=0.6))
    ax.plot(*np.array(monde.haltes).T, "s", color="#c0392b", ms=2.5, label="halte")
    ax.plot([f["x"] for f in faits], [f["z"] for f in faits], "*", color="#2b6f88", ms=7, label="trouvaille")
    ax.plot([f["x"] for f in ajoutes], [f["z"] for f in ajoutes], "o", color="#2e7d32", ms=3.5, label="lieu ajouté")
    for ident, a, b in restes:
        r = monde.routes[ident]
        g = (r.s >= a) & (r.s <= b)
        ax.plot(*r.xz[g].T, color="red", lw=2.5)
    ax.set_aspect("equal")
    ax.invert_yaxis()
    ax.legend()
    ax.set_title("Petits lieux le long des routes ; en rouge épais : les trous de plus d'une minute qui restent")
    fig.tight_layout()
    fig.savefig(R / "art/preview/carte/lieu_carte.png", dpi=110)
    plt.close(fig)
    # Planche des mises en scène : un exemplaire de chaque (région, genre), puis les trouvailles.
    exemples = list({(q["region"], q["genre"]): q for q in ajoutes}.values())
    for fichier, liste in (("lieu_planche_routes", exemples), ("lieu_planche_trouvailles", faits)):
        colonnes = 8
        rangs = max(1, math.ceil(len(liste) / colonnes))
        fig, axes = plt.subplots(rangs, colonnes, figsize=(20, 2.6 * rangs), squeeze=False)
        for a in axes.flat:
            a.axis("off")
        for a, q in zip(axes.flat, sorted(liste, key=lambda q: (q["region"], q["genre"]))):
            for nom, x, z, lacet, y, cle, r in q["poses"]:
                a.add_patch(Polygon([c - (q["x"], q["z"]) for c in r.coins()], color="#b5533c", alpha=0.6))
                a.text(*(r.c - (q["x"], q["z"])), nom, fontsize=4.5, ha="center")
            a.plot(0, 0, "k+")
            a.set_xlim(-60, 60), a.set_ylim(60, -60), a.set_aspect("equal")
            a.set_title(f"{q['region']} : {q['genre']} ({q['id']})", fontsize=7)
        fig.tight_layout()
        fig.savefig(R / f"art/preview/carte/{fichier}.png", dpi=85)
        plt.close(fig)


def main():
    monde = Monde()
    liste, faits, rates = trouvailles(monde)
    # Les trous avant tout ajout (même les trouvailles) : pour mesurer ce qu'on apporte.
    nus = {i: trous(a_voir(monde, r, [])) for i, r in monde.routes.items()}
    avant, ajoutes = combler(monde, liste, faits)
    centres = [(f["x"], f["z"]) for f in faits + ajoutes]
    apres = {i: a_voir(monde, r, centres) for i, r in monde.routes.items()}
    restes = [(i, a, b) for i, s in apres.items() for a, b in trous(s)]

    # Contrôles : chevauchements, routes, bâtiments, budget de triangles.
    fautes = list(rates)
    tous = [(q["id"], p) for q in faits + ajoutes for p in q["poses"]]
    arbre = cKDTree([(p[1], p[2]) for _, p in tous])
    for a, b in arbre.query_pairs(120):
        if tous[a][1][6].touche(tous[b][1][6], -1.5):
            fautes.append(f"chevauchement : {tous[a][0]} {tous[a][1][0]} et {tous[b][0]} {tous[b][1][0]}")
    for ident, p in tous:
        r = p[6]
        for k in monde.arbre_routes.query_ball_point(r.c, math.hypot(r.a, r.b) + 30):
            if r.touche(Rect(*monde.axes[k], 1, 0, monde.demis[k] - 0.5, monde.demis[k] - 0.5)):
                fautes.append(f"sur la route : {ident} {p[0]}")
                break
    tris = np.array([fiche(p[0])["tris"][0] for _, p in tous])
    pire_vue = max(float(tris[v].sum()) for v in arbre.query_ball_point(arbre.data, 768))
    if pire_vue > BUDGET_VUE:
        fautes.append(f"{pire_vue:.0f} triangles à moins de 768 studs d'un lieu")

    for f in SORTIES.glob("*/*"):
        f.unlink()
    for ident in monde.routes:
        lieux = [q for q in ajoutes if q["route"] == ident]
        if lieux:
            ecrire(f"lieu_{ident}", lieux)
    for region in REGIONS:
        lieux = [q for q in faits if q["region"] == region]
        if lieux:
            ecrire(f"lieu_trouvailles_{region}", lieux)
    dessiner(monde, faits, ajoutes, restes)

    plus_long = {i: float(np.max(np.diff(s))) for i, s in apres.items()}
    bilan = {i: {"longueur": round(monde.routes[i].long), "trous_avant": len(nus[i]),
                 "pire_avant": round(max((b - a for a, b in nus[i]), default=0)),
                 "lieux_ajoutes": sum(q["route"] == i for q in ajoutes),
                 "pire_apres": round(plus_long[i]), "trous_apres": [(round(a), round(b)) for j, a, b in restes if j == i]}
             for i in monde.routes}
    imp.ecrire(SORTIES / "trous.json", json.dumps(bilan, ensure_ascii=False, indent=1))
    for i, q in bilan.items():
        print(f"{i:28s} {q['longueur']:6d} : trous {q['trous_avant']:2d} (pire {q['pire_avant']}) -> "
              f"{len(q['trous_apres'])} (pire {q['pire_apres']}), {q['lieux_ajoutes']} lieux ajoutés")
    modeles = sorted({p[0] for _, p in tous})
    genres = {}
    for q in ajoutes:
        genres[q["genre"]] = genres.get(q["genre"], 0) + 1
    print(f"{len(faits)}/{len(liste)} trouvailles habillées ({sum(f['manque'] for f in faits)} petits objets omis), "
          f"{len(ajoutes)} lieux ajoutés {genres}, {len(tous)} poses, {len(modeles)} modèles")
    print(f"triangles : lieu le plus lourd {max(triangles(q['poses']) for q in faits + ajoutes):.0f}, "
          f"pire vue {pire_vue:.0f}")
    (SORTIES / "modeles.json").write_text(json.dumps([f"{DOMAINES[m]}/{m}" for m in modeles]), encoding="utf-8")
    print(f"{len(restes)} trou(s) restant(s)")
    for x in restes:
        print("  trou :", x[0], round(x[1]), round(x[2]), "au", monde.routes[x[0]].point((x[1] + x[2]) / 2).round())
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:40]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
