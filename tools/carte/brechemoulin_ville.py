"""Brèchemoulin complet : place les bâtiments (services compris), contrôle tout, dessine la vue de dessus.

    python3 tools/carte/brechemoulin_ville.py             contrôle, dessine, écrit les poses
    python3 tools/carte/brechemoulin_ville.py --relief    refait d'abord le relevé des hauteurs (lune)

Remplace plan_brechemoulin.py (antérieur aux services, et qui demande shapely). Sorties :
docs/plans_villes/brechemoulin/poses.txt (lignes du Poseur), art/preview/carte/brechemoulin_plan.png.
Le sol « fini » est calculé comme le fait tools/studio/poser_village.luau : rien n'est vérifié dans Studio.
"""
import json
import math
import pathlib
import subprocess
import sys
import tempfile
from collections import deque

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import importer_modeles as imp

R = imp.RACINE
RELEVE = R / "tools/plans_villes/releves/brechemoulin.npz"
DOSSIER = R / "docs/plans_villes/brechemoulin"
IMAGE = R / "art/preview/carte/brechemoulin_plan.png"
X0, X1, Z0, Z1, PAS = -3300, -2600, 4750, 5450, 5
CARREFOUR, PLACE = (-2938.0, 5062.0), 30.0
CAVE = (-2864.0, 4992.0)  # server/donjons/DungeonEntrees.lua
PLAFOND = 500_000  # triangles visibles (docs/reprise/05_CARTE.md, ligne 1)
JEU, DENIVELE_MAX = 4.0, 7.5
RUES = {  # axe, largeur ; les trois routes viennent de docs/carte/routes.json
    "montee": ([(-2936, 4925), (-2900, 4932), (-2872, 4950), (-2852, 4964)], 8),
    "cave": ([(-2926, 5044), (-2902, 5046), (-2884, 5034), (-2872, 5016), (-2866, 4996)], 9),
    "fleuve": ([(-2938, 5058), (-2966, 5046), (-3000, 5030), (-3040, 5028), (-3085, 5050)], 8),
}
# nom, x voulu, z voulu, lacet voulu, rayon de recherche. Ordre = priorité.
FIXES = [("cave_entree", -2867.4, 4999.2, -25, {}), ("grand_moulin", -2836, 4931, -25, {"y": 94, "raccord": 44})]
VOULUS = [
    ("halle_au_grain", -2959.6, 5135.5, -140.5, 60),
    ("ecurie_de_nell", -2984, 5018, 90, 70),
    ("poste_d_ulric", -2894, 5048, -90, 70),
    ("auberge_de_la_meule", -3010, 5075, 90, 90),
    ("forge_du_rhabilleur", -2910, 5120, 180, 90),
    ("moulin_brechemoulin", -3085, 4955, 45, 120),
    ("maison_du_four", -2976.5, 5013, 98.7, 90),
    ("maison_meuniere", -2913.6, 4957.4, -108.9, 70),
    ("maison_longue", -2973.6, 4959.3, 75.7, 70),
    ("maison_des_toiles", -2962.8, 4874.9, 93.7, 70),
    ("maison_charretier", -3023, 5163.7, -145.5, 70),
    ("maison_grainetiere", -2912.1, 5115.6, 149.7, 90),
    ("maison_haute", -2823.7, 5152.7, 156.5, 70),
    ("maison_des_girouettes", -2825.2, 5094.7, -26.9, 70),
    ("maison_du_tailleur_de_meules", -2774.8, 5167.3, 163.3, 70),
    ("maison_des_veilleurs", -2998.5, 5054.1, 154.8, 90),
    ("maison_au_pigeonnier", -3055.9, 5012.2, 26.1, 70),
    ("maison_ancien_moulin", -3050.1, 5124.3, 34.5, 70),
    ("grenier_sur_pilotis", -3049.8, 5178.1, -149, 70),
    ("bascule_a_grain", -2978, 5079.8, 42.7, 60),
    ("pile_de_sacs", -2887.3, 4923.9, -32.7, 60),
    ("girouette_coq", -2902, 5076.4, -34.5, 60),
    ("girouette_epi", -2930.1, 5021.8, -80.2, 60),
    ("girouette_chat", -2971.7, 5032.2, -25.2, 60),
    ("girouette_moulinet", -2919.4, 4918.4, -11, 60),
]
SERVICES_PLACE = {"ecurie_de_nell", "poste_d_ulric", "auberge_de_la_meule", "forge_du_rhabilleur"}
# data/ServicesVilleData : repères déjà écrits. La guérite est à déplacer près d'Ulric (voir la note).
COFFRE, PASSEUR, ANCIEN_POSTE = (-2972.0, 5120.0, 74.7), (-2956.0, 5022.0, 72.5), (-2992.0, 5041.0, 78.9)
# data/histoire (Gens.postes, Lieux.points) : personnages et objets que le récit pose ici.
# Positions du récit à corriger (lignes dans la note de branchement) : contrôlées à la place des anciennes.
CORRIGE = {"Jorna": (-2880.0, 5019.0)}
HISTOIRE = {
    "Jorna": (-2884.0, 5004.0), "Ulric": (-2912.0, 5062.0), "Nell": (-2962.0, 5018.0),
    "halle aux farines": (-2925.0, 5035.0), "porte de la cave": CAVE,
    "fond de la cave": (CAVE[0] - 8, CAVE[1] - 10), "le Dormeur": (CAVE[0] + 8, CAVE[1] - 10),
    "porte de Brèchemoulin": (-2782.0, 5138.0),
}


def portes_de(m):  # comme couverture.portes (ce module demande scipy)
    x = m.get("portes") or m.get("porte") or []
    return [x] if isinstance(x, dict) else [q for q in x if isinstance(q, dict)]


def domaine_de(nom):
    return "val_daube_village" if nom == "moulin_brechemoulin" else "brechemoulin"


def modele(nom):
    return next(m for m in imp.manifeste(domaine_de(nom))["modeles"] if m["nom"] == nom)


def relever():
    with tempfile.TemporaryDirectory() as t:
        t = pathlib.Path(t)
        (t / "src").symlink_to(R / "src")
        (t / "e.luau").write_bytes((R / "tools/plans_villes/relief_ech.luau").read_bytes())
        subprocess.run(["lune", "run", "e.luau", *map(str, (X0, X1, Z0, Z1, PAS)), str(t / "r.bin")], cwd=t, check=True)
        g = np.frombuffer((t / "r.bin").read_bytes(), dtype=[("h", "<f4"), ("eau", "<f4"), ("a", "u1"), ("b", "u1")])
    n = (X1 - X0) // PAS + 1
    g = g.reshape(-1, n)
    RELEVE.parent.mkdir(exist_ok=True)
    np.savez_compressed(RELEVE, h=g["h"], eau=g["eau"] > -9000)


def interp(grille, x, z):
    i = np.clip((np.asarray(x, float) - X0) / PAS, 0, grille.shape[1] - 1.001)
    j = np.clip((np.asarray(z, float) - Z0) / PAS, 0, grille.shape[0] - 1.001)
    a, b = i.astype(int), j.astype(int)
    u, v = i - a, j - b
    return ((grille[b, a] * (1 - u) + grille[b, a + 1] * u) * (1 - v)
            + (grille[b + 1, a] * (1 - u) + grille[b + 1, a + 1] * u) * v)


def monde(x, z, lacet, lx, lz):
    """Repère du bâtiment (Roblox, façade +z) vers la carte, comme CFrame.Angles."""
    c, s = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
    return x + lx * c + lz * s, z - lx * s + lz * c


class Rect:
    def __init__(self, cx, cz, ux, uz, a, b):
        """Centre, axe x unitaire, demi-largeur a selon cet axe, demi-profondeur b."""
        self.c, self.u, self.a, self.b = np.array([cx, cz]), np.array([ux, uz]), a, b
        self.v = np.array([-uz, ux])

    def coins(self):
        return [self.c + i * self.a * self.u + j * self.b * self.v for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]

    def semis(self, pas=2.0):
        i = np.linspace(-self.a, self.a, max(2, int(2 * self.a / pas) + 1))
        j = np.linspace(-self.b, self.b, max(2, int(2 * self.b / pas) + 1))
        i, j = np.meshgrid(i, j)
        return self.c + i.reshape(-1, 1) * self.u + j.reshape(-1, 1) * self.v

    def touche(self, o, marge=0.0):
        d = o.c - self.c
        for axe in (self.u, self.v, o.u, o.v):
            r = sum(abs(axe @ q.u) * q.a + abs(axe @ q.v) * q.b for q in (self, o))
            if abs(d @ axe) > r + marge:
                return False
        return True


def rect_local(x, z, lacet, x0, x1, z0, z1):
    cx, cz = monde(x, z, lacet, (x0 + x1) / 2, (z0 + z1) / 2)
    ux, uz = monde(0, 0, lacet, 1, 0)
    return Rect(cx, cz, ux, uz, (x1 - x0) / 2, (z1 - z0) / 2)


FICHES = {}


def fiche(nom):
    if nom not in FICHES:
        d, m = domaine_de(nom), modele(nom)
        e = m["emprise"]
        tris = sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / m["fichier"])[0].values())
        suite = [x for x in imp.manifeste(d)["modeles"] if x["nom"].startswith(nom + "_") and not x.get("etat")]
        dedans = sum(sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / x["fichier"])[0].values()) for x in suite)
        boites = []
        for c, t, rot, genre in imp.boites(d, m):
            # Demi-étendues de la boîte dans le repère du bâtiment ; l'axe au sol est celui de la boîte.
            ux, uz = rot[0, 0], rot[2, 0]
            n = math.hypot(ux, uz)
            ux, uz = (ux / n, uz / n) if n > 0.2 else (1.0, 0.0)
            h = np.abs(rot) @ (t / 2)
            a = sum(abs(rot[0, k] * ux + rot[2, k] * uz) * t[k] / 2 for k in range(3))
            b = sum(abs(-rot[0, k] * uz + rot[2, k] * ux) * t[k] / 2 for k in range(3))
            boites.append((c, ux, uz, a, b, c[1] - h[1], c[1] + h[1], genre))
        portes = []
        for q in portes_de(m):
            p = q.get("position")
            if p and p[2] < 6:
                a = math.radians(q.get("rot_z", 0))
                portes.append((p[0], -p[1], math.sin(a), math.cos(a), float(q.get("largeur", 4.8))))
        FICHES[nom] = {"emprise": (e["min"][0], e["max"][0], -e["max"][1], -e["min"][1]), "boites": boites,
                       "portes": portes, "tris": tris, "dedans": dedans, "decor": m.get("type") == "decor"}
    return FICHES[nom]


class Pose:
    def __init__(self, nom, x, z, lacet, y, raccord=18):
        self.nom, self.x, self.z, self.lacet, self.y, self.raccord = nom, x, z, lacet, y, raccord
        f = self.f = fiche(nom)
        self.emprise = rect_local(x, z, lacet, *f["emprise"])
        # Au sol : ce qui arrête un joueur entre 1,5 et 5 studs au-dessus du plancher.
        self.murs = []
        for c, ux, uz, a, b, bas, haut, genre in f["boites"]:
            if genre == "bloc" and haut > 1.5 and bas < 5:
                wx, wz = monde(x, z, lacet, c[0], c[2])
                vx, vz = monde(0, 0, lacet, ux, uz)
                self.murs.append(Rect(wx, wz, vx, vz, a, b))
        self.portes, self.devant = [], []
        for px, pz, nx, nz, large in f["portes"]:
            wx, wz = monde(x, z, lacet, px + 4 * nx, pz + 4 * nz)
            ux, uz = monde(0, 0, lacet, nz, -nx)
            self.portes.append(Rect(wx, wz, ux, uz, 2.0, 4.0))
            self.devant.append(monde(x, z, lacet, px + 6 * nx, pz + 6 * nz))


def sol_de_pose(haut, nom, x, z, lacet):
    """Hauteur que le Poseur donnera : médiane de 25 points de l'emprise (débord de 2 retiré), et dénivelé."""
    a, b, c, d = fiche(nom)["emprise"]
    pts = [monde(x, z, lacet, a + 2 + (b - a - 4) * i / 4, c + 2 + (d - c - 4) * j / 4)
           for i in range(5) for j in range(5)]
    h = np.sort(interp(haut, *zip(*pts)))
    return float(h[12]), float(h[24] - h[0])


def meuble(cible_x, cible_z, emplace):
    """Emprise d'un meuble de service (data/MobilierServicesData.emplace), tourné vers le centre de la ville."""
    lacet = math.degrees(math.atan2(-2950 - cible_x, 5050 - cible_z))
    return rect_local(cible_x, cible_z, lacet, *emplace)


def meubles(poste):
    coffre = meuble(COFFRE[0], COFFRE[1], (-2.6, 2.6, -2.0, 2.0))
    lac = math.degrees(math.atan2(-2950 - COFFRE[0], 5050 - COFFRE[1]))
    comptoir = meuble(*monde(COFFRE[0], COFFRE[1], lac, 10, 0), (-5.05, 5.04, -2.25, 2.3))
    return {"coffre": coffre, "comptoir": comptoir, "passeur": meuble(PASSEUR[0], PASSEUR[1], (-4.7, 4.7, -3.94, 2.42)),
            "guérite": meuble(poste[0], poste[1], (-2.74, 3.65, -2.78, 2.68))}


def axes():
    routes = json.loads((R / "docs/carte/routes.json").read_text(encoding="utf-8"))
    sortie = {n: ([(q[0], q[1]) for q in routes[n]["points"] if math.dist(q[:2], CARREFOUR) < 420],
                  routes[n]["largeur"]) for n in ("route_de_la_farine", "route_du_festival", "route_du_midi")}
    return sortie | RUES


def vers_voie(pts, a):
    """Distance de chaque point à l'axe, et point de l'axe le plus proche du premier point."""
    a = np.array(a, float)
    p0, d = a[:-1], a[1:] - a[:-1]
    t = np.clip(((pts[:, None] - p0) * d).sum(2) / (d * d).sum(1), 0, 1)
    proche = p0 + t[..., None] * d
    ecart = np.linalg.norm(pts[:, None] - proche, axis=2)
    return ecart.min(1), proche[0, ecart[0].argmin()]


def placer(haut, eau):
    voies, poses = axes(), []
    reserves = meubles((-2913.0, 5036.0))
    del reserves["guérite"]
    for nom, x, z, lacet, opt in FIXES:
        poses.append(Pose(nom, x, z, lacet, opt.get("y", sol_de_pose(haut, nom, x, z, lacet)[0]), opt.get("raccord", 18)))
    points = [np.array(p) for p in (HISTOIRE | CORRIGE).values()]
    for nom, vx, vz, vl, rayon in VOULUS:
        f, trouve = fiche(nom), None
        service = nom in SERVICES_PLACE
        offsets = sorted(((dx, dz) for dx in range(-rayon, rayon + 1, 3) for dz in range(-rayon, rayon + 1, 3)
                          if dx * dx + dz * dz <= rayon * rayon), key=lambda o: o[0] ** 2 + o[1] ** 2)
        essais = []
        for dx, dz in offsets:
            x, z = vx + dx, vz + dz
            # Lacets : celui voulu, puis façade vers la voie la plus proche (pénalisée : on tourne en dernier).
            centre = np.array([[x, z]])
            q = min((vers_voie(centre, a) for a, _ in voies.values()), key=lambda r: r[0][0])[1]
            face = round(math.degrees(math.atan2(q[0] - x, q[1] - z)), 1)
            d = math.hypot(dx, dz)
            essais += [(d, x, z, vl), (d + 30, x, z, face)]
        for _, x, z, lacet in sorted(essais, key=lambda e: e[0]):
            p = Pose(nom, x, z, lacet, 0)
            if any(p.emprise.touche(o.emprise, JEU) for o in poses):
                continue
            semis = p.emprise.semis(2.0)
            place = PLACE - 8 if service or f["decor"] else PLACE
            if np.linalg.norm(semis - CARREFOUR, axis=1).min() < place:
                continue
            if any(vers_voie(semis, a)[0].min() < w / 2 + 1 for a, w in voies.values()):
                continue
            if interp(eau, semis[:, 0], semis[:, 1]).max() > 0.01:
                continue
            y, d = sol_de_pose(haut, nom, x, z, lacet)
            if d > DENIVELE_MAX:
                continue
            p.y = y
            # La halle est ouverte : le coffre et le comptoir tiennent sous ses auvents, pas dans ses murs.
            if any(r.touche(m, 2) for r in reserves.values() for m in p.murs):
                continue
            if nom != "halle_au_grain" and any(p.emprise.touche(r, 1) for r in reserves.values()):
                continue
            if any(m.touche(Rect(*s, 1, 0, 1.5, 1.5)) for m in p.murs for s in points):
                continue
            if any(o.emprise.touche(v) for v in p.portes for o in poses):
                continue
            if any(p.emprise.touche(v) for o in poses for v in o.portes):
                continue
            if any(v.touche(r) for v in p.portes for r in reserves.values()):
                continue
            # Marche entre deux terrasses voisines : pas plus raide qu'un talus.
            if any(abs(o.y - y) > 1.5 + 0.6 * max(0, math.dist((o.x, o.z), (x, z)) - 45) and
                   o.nom != "grand_moulin" for o in poses if math.dist((o.x, o.z), (x, z)) < 70):
                continue
            trouve = p
            break
        if not trouve:
            sys.exit(f"PAS DE PLACE : {nom}")
        poses.append(trouve)
    return poses


def sol_fini(haut, poses):
    """Grille au pas de 1 stud du terrain après pose (même formule que le Poseur)."""
    gx, gz = np.arange(-3170, -2740 + 1), np.arange(4830, 5260 + 1)
    x, z = np.meshgrid(gx.astype(float), gz.astype(float))
    h = interp(haut, x, z)
    fort, somme, poids = np.zeros_like(h), np.zeros_like(h), np.zeros_like(h)
    for p in poses:
        a, b, c, d = p.f["emprise"]
        co, si = math.cos(math.radians(p.lacet)), math.sin(math.radians(p.lacet))
        lx, lz = (x - p.x) * co - (z - p.z) * si, (x - p.x) * si + (z - p.z) * co
        ecart = np.hypot(np.maximum.reduce([a + 2 - lx, 0 * lx, lx - (b - 2)]),
                         np.maximum.reduce([c + 2 - lz, 0 * lz, lz - (d - 2)]))
        t = 1 - np.clip((ecart - 3) / p.raccord, 0, 1)
        t = t * t * (3 - 2 * t)
        w = np.where(t >= 1, 1000.0, t)
        fort, somme, poids = np.maximum(fort, t), somme + w * p.y, poids + w
    return gx, gz, np.where(fort > 0, h + (somme / np.maximum(poids, 1e-9) - h) * fort, h)


def marcher(gx, gz, h, eau, poses, mobilier):
    """Cases atteintes à pied depuis le carrefour (pas de 1 stud, rayon du personnage 1)."""
    x, z = np.meshgrid(gx.astype(float), gz.astype(float))
    libre = interp(eau, x, z) < 0.5
    obstacles = [m for p in poses for m in p.murs] + list(mobilier.values())
    for r in obstacles:
        dx, dz = x - r.c[0], z - r.c[1]
        libre &= ~((np.abs(dx * r.u[0] + dz * r.u[1]) <= r.a + 0.9) & (np.abs(dx * r.v[0] + dz * r.v[1]) <= r.b + 0.9))
    vu = np.zeros_like(libre)
    depart = (int(CARREFOUR[1] - gz[0]), int(CARREFOUR[0] - gx[0]))
    vu[depart] = True
    file = deque([depart])
    while file:
        j, i = file.popleft()
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= b < len(gz) and 0 <= a < len(gx) and libre[b, a] and not vu[b, a] and abs(h[b, a] - h[j, i]) <= 1.2:
                vu[b, a] = True
                file.append((b, a))
    return vu


def atteint(vu, gx, gz, x, z, rayon=2):
    i, j = int(round(x - gx[0])), int(round(z - gz[0]))
    return bool(vu[max(j - rayon, 0):j + rayon + 1, max(i - rayon, 0):i + rayon + 1].any())


def controler(poses, poste, gx, gz, h, haut, eau):
    fautes, voies = [], axes()
    mobilier = meubles(poste)
    for k, p in enumerate(poses):
        for o in poses[k + 1:]:
            # La cave est creusée sous la butte du moulin : leurs débords de toit et de rocher se frôlent.
            if p.emprise.touche(o.emprise, 0 if "cave_entree" in (p.nom, o.nom) else JEU - 0.01):
                fautes.append(f"chevauchement : {p.nom} / {o.nom}")
            for v in p.portes:
                if any(v.touche(m) for m in o.murs):
                    fautes.append(f"porte bouchée : {p.nom} par {o.nom}")
            for v in o.portes:
                if any(v.touche(m) for m in p.murs):
                    fautes.append(f"porte bouchée : {o.nom} par {p.nom}")
        for nom, r in mobilier.items():
            if any(r.touche(m, 1) for m in p.murs) or any(r.touche(v) for v in p.portes):
                fautes.append(f"meuble {nom} contre {p.nom}")
        if p.nom != "cave_entree":
            semis = p.emprise.semis(1.5)
            for v, (a, w) in voies.items():
                if vers_voie(semis, a)[0].min() < w / 2 and (p.nom, v) != ("grand_moulin", "montee"):
                    fautes.append(f"rue {v} mordue par {p.nom}")
        for nom, (x, z) in (HISTOIRE | CORRIGE).items():
            if "cave" in nom or nom == "le Dormeur":
                continue  # joués dans le donjon ou devant sa porte
            if any(m.touche(Rect(x, z, 1, 0, 1, 1)) for m in p.murs):
                fautes.append(f"{nom} dans un mur de {p.nom}")
    vu = marcher(gx, gz, h, eau, poses, mobilier)
    buts = {"entrée de la Cave": CAVE} | (HISTOIRE | CORRIGE)
    buts |= {f"porte de {p.nom}": d for p in poses for d in p.devant}
    buts |= {f"devant {n}": tuple(r.c + 5 * np.array([-2950 - r.c[0], 5050 - r.c[1]]) /
                                  math.dist(r.c, (-2950, 5050))) for n, r in mobilier.items()}
    for nom, (x, z) in buts.items():
        # Le fond et le Dormeur sont au fond du rocher : on les touche à Lieux.reach (14) depuis le couloir.
        if not atteint(vu, gx, gz, x, z, 10 if nom in ("fond de la cave", "le Dormeur") else 2):
            fautes.append(f"pas accessible à pied : {nom} ({x:.0f}, {z:.0f})")
    return fautes, vu, mobilier


def dessiner(poses, mobilier, gx, gz, h, vu, eau):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(13, 13))
    ax.imshow(h, extent=(gx[0], gx[-1], gz[-1], gz[0]), cmap="YlGn_r", vmin=55, vmax=105)
    ax.contour(gx, gz, h, levels=np.arange(50, 110, 4), colors="#556b2f", linewidths=0.4)
    x, z = np.meshgrid(gx.astype(float), gz.astype(float))
    ax.contourf(gx, gz, interp(eau, x, z), levels=[0.5, 2], colors=["#3070c0"])
    for nom, (a, w) in axes().items():
        a = np.array(a)
        ecart = np.full(x.shape, np.inf)
        for p0, p1 in zip(a[:-1], a[1:]):
            v = p1 - p0
            t = np.clip(((x - p0[0]) * v[0] + (z - p0[1]) * v[1]) / (v @ v), 0, 1)
            ecart = np.minimum(ecart, np.hypot(x - p0[0] - t * v[0], z - p0[1] - t * v[1]))
        ax.contourf(gx, gz, ecart, levels=[0, w / 2], colors=["#d8c7a0"])
    ax.add_patch(plt.Circle(CARREFOUR, PLACE, color="#d8c7a0", zorder=1))
    for p in poses:
        couleur = ("#7a4fa3" if p.nom in SERVICES_PLACE else "#555555" if p.nom == "cave_entree" else
                   "#c98a1b" if "moulin_b" in p.nom or p.nom == "grand_moulin" else
                   "#777755" if p.f["decor"] else "#8a3c2c")
        ax.add_patch(plt.Polygon(p.emprise.coins(), color=couleur, alpha=0.45, zorder=2))
        for m in p.murs:
            ax.add_patch(plt.Polygon(m.coins(), color="#1d120c", zorder=3, lw=0))
        for v in p.portes:
            ax.add_patch(plt.Polygon(v.coins(), color="#00d0ff", zorder=4, lw=0))
        nom = p.nom.replace("maison_", "").replace("_", " ")
        ax.text(p.x, p.z, nom, ha="center", va="center", fontsize=7.5, color="w", zorder=6,
                bbox=dict(boxstyle="round,pad=0.15", fc="#000000aa", lw=0))
    for nom, r in mobilier.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=4))
        ax.text(r.c[0], r.c[1] - 6, nom, ha="center", fontsize=7, zorder=6)
    for nom, (px, pz) in (HISTOIRE | CORRIGE).items():
        ax.plot(px, pz, "o", color="red", ms=4, zorder=5)
        if "Dormeur" not in nom and "fond" not in nom:
            ax.text(px + 3, pz + 1, nom, fontsize=7, color="#a00000", zorder=6)
    ax.plot(*CAVE, "*", color="yellow", ms=14, mec="black", zorder=7)
    ax.set_xlim(-3140, -2750)
    ax.set_ylim(5220, 4860)
    ax.set_aspect("equal")
    ax.set_title("Brèchemoulin, vue de dessus (nord en haut). Violet : services ; bleu : devant les portes ; "
                 "étoile : entrée de la Cave", fontsize=10)
    f.savefig(IMAGE, dpi=100, bbox_inches="tight")


def main():
    if "--relief" in sys.argv or not RELEVE.exists():
        relever()
    d = np.load(RELEVE)
    haut, eau = d["h"].astype(float), d["eau"].astype(float)
    poses = placer(haut, eau)
    par_nom = {p.nom: p for p in poses}
    # La guérite d'Ulric : devant son poste, à côté de sa porte (point garde_barriere du manifeste).
    u = par_nom["poste_d_ulric"]
    poste = None
    gx, gz, h = sol_fini(haut, poses)
    for lx, lz in ((14, 16), (-14, 16), (14, 19), (-14, 19), (20, 12), (-20, 12), (14, 23)):
        essai = monde(u.x, u.z, u.lacet, lx, lz)
        r = meubles(essai)["guérite"]
        if not any(r.touche(m, 2) for p in poses for m in p.murs) and not any(
                r.touche(v, 1) for p in poses for v in p.portes) and math.dist(essai, HISTOIRE["Ulric"]) > 6:
            poste = essai
            break
    poste = poste or monde(u.x, u.z, u.lacet, 14, 16)
    fautes, vu, mobilier = controler(poses, poste, gx, gz, h, haut, eau)
    total = sum(p.f["tris"] for p in poses)
    dedans = sum(p.f["dedans"] for p in poses)
    if total > PLAFOND:
        fautes.append(f"{total} triangles dehors, plafond {PLAFOND}")
    DOSSIER.mkdir(parents=True, exist_ok=True)
    # « y= » partout : le Poseur donne alors les mêmes hauteurs que celles contrôlées ici.
    lignes = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.1f}" + (" raccord=44" if p.nom == "grand_moulin" else "")
              for p in poses]
    imp.ecrire(DOSSIER / "poses.txt", "\n".join(lignes) + "\n")
    couloirs = "".join("\n\t\t{ " + f"{w / 2 + 2:g}, " + ", ".join(f"{x:.0f}, {z:.0f}" for x, z in a) + " },"
                       for a, w in axes().values())
    imp.ecrire(DOSSIER / "poser.luau", "-- Écrit par tools/carte/brechemoulin_ville.py. Tout en UN appel, sinon un talus peut "
               "déchausser un voisin.\n-- Arbres à dégager : ajouter arbres = <leur dossier>, s'il y en a autour du bourg.\n"
               "return require(game.ServerStorage._Outils_carte.Poseur:Clone())({\n\tdossier = \"Brechemoulin\",\n"
               "\tbib = \"ModelesBrechemoulin\",\n\tcouloirs = {" + couloirs + "\n\t},\n\tposes = [[\n"
               + "\n".join(lignes) + "\n\t]],\n})\n")
    dessiner(poses, mobilier, gx, gz, h, vu, eau)
    print("\n".join(f"{p.nom:30s} {p.x:8.1f} {p.z:8.1f} {p.lacet:7g}  y {p.y:5.1f}" for p in poses))
    print(f"{len(poses)} poses ; triangles dehors {total}, avec intérieurs, vantaux et ailes {total + dedans}, "
          f"plafond {PLAFOND}")

    def y(q):
        return float(h[int(round(q[1] - gz[0])), int(round(q[0] - gx[0]))])

    for nom, q in (("coffre", COFFRE), ("passeur", PASSEUR)):
        print(f"repère {nom} : y écrit {q[2]}, sol après pose {y(q):.1f}")
    print(f"guérite proposée : {{ {poste[0]:.0f}, {y(poste):.1f}, {poste[1]:.0f} }}")
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


if __name__ == "__main__":
    raise SystemExit(main())
