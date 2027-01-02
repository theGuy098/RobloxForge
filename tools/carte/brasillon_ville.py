"""Brasillon : reprend le plan d'Atelier (villes/braise_plan.py), assied chaque bâtiment sur le terrain figé (RIEN n'est
creusé ni remblayé : les terrasses et les mares de lave du plan sont abandonnées, les canaux suivent la pente), ajoute
mobilier, lumières, décor du volcan et repères, contrôle tout par calcul, dessine la vue de dessus et écrit la pose.

    python3 tools/carte/brasillon_ville.py        environ 5 min ; demande lune, numpy, scipy, shapely, matplotlib

Sorties : docs/plans_villes/brasillon/{pose.json, poser.luau}, art/preview/carte/brasillon_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import json
import math
import pathlib
import re
import subprocess
import sys
import tempfile
from collections import deque

import numpy as np
from scipy import ndimage as ndi

ICI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
sys.path.insert(0, str(ICI / "villes"))
import brechemoulin_ville as bm
import braise_lots as bl  # manifeste d'Atelier traduit (lu, jamais modifié)
import braise_plan as bp  # rues, place et axe du plan (rien n'est réécrit : main() n'est pas appelé)
import couverture as cv
import croquevase_ville as cq  # fiches, accès des portes, marche en 3D
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/brasillon"
PLAN = R / "art/export/envoi/braise/brasillon_plan.json"
IMAGE = R / "art/preview/carte/brasillon_plan.png"
GABARIT = ICI / "brs_poser.gabarit.luau"
X0, X1, Z0, Z1 = 12848, 14152, 7440, 8960
cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
ij, cases_rect = cq.ij, cq.cases_rect
CENTRE, RAYON_VILLE = (13700.0, 8350.0), 1300
PLAFOND = 500_000
LACET = bp.LACET
DECOR_VOLCAN = ("basalte_colonnes_a", "basalte_colonnes_b", "basalte_bloc", "fumerolle_cheminee", "fumerolle_double",
                "tronc_calcine_a", "tronc_calcine_b", "obsidienne_eclats", "ossements_brules")
DOMAINES = {n: "volcan" for n in DECOR_VOLCAN}
DOMAINES |= {n: "arbres_regions" for n in ("arbre_brule", "souche_brulee")}
DOMAINES |= {n: "mobilier" for n in ("lampadaire_fer", "brasero", "banc_pierre", "tonneaux_pile", "caisses_pile")}
cq.domaine_de = lambda nom: DOMAINES.get(nom, bl.DOMAINE)
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
# NpcData « brasillon » : quatre habitants de ville, posés en repères près de leur lieu.
HABITANTS = {"habitant_Cendrier_Yuu": bp.monde(16.0, 30.0), "marchand_Cyra": bp.monde(-30.0, 40.0),
             "passeur_Brasc": bp.monde(84.0, 44.0)}
# Bains, forge et maison du forgeron ont un vide entre l'entrée et leur plancher (1 à 3 studs sans rien sous le pied) :
# un seuil de pierre le couvre. (x, z, largeur, hauteur du dessus, profondeur) en repère du modèle.
SEUILS = {"brasillon_bains": (0.0, 25.4, 14.0, 2.0, 3.4), "brasillon_forge_kolven": (0.0, 33.0, 62.0, 1.7, 2.8),
          "brasillon_maison_forgeron": (-8.5, 12.8, 5.6, 0.55, 2.4)}
n3 = lambda v: f"{float(v):.2f}".rstrip("0").rstrip(".")


# ---------------------------------------------------------------------------------------- terrain, textes, fiches
def relever():
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--",
                        *map(str, (X0, X1, Z0, Z1, f))], check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    forme = (r["d"], r["w"])
    h = np.array(r["hauteurs"], float).reshape(forme) / 10
    e = np.array(r["eaux"], float).reshape(forme) / 10
    noms = np.array(r["noms"])[np.array(r["sols"]).reshape(forme)]
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    cases = [(z - Z0) / 4 - 0.5, (x - X0) / 4 - 0.5]
    sol = ndi.map_coordinates(h, cases, order=1, mode="nearest").astype(np.float32)
    danger = ndi.map_coordinates(((e > h) | np.isin(noms, ["CrackedLava"])).astype(float), cases, order=0,
                                 mode="nearest") > 0.5
    return sol, danger, r["routes"]


def services():
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc = re.search(r"\n\tbrasillon = \{(.*?)\n\t\},", t, re.S).group(1)
    return {n: (float(a), float(y), float(b)) for n, a, y, b in
            re.findall(r"(\w+) = \{ (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}", bloc)}


def recit():
    """Positions des chapitres dans la ville (Chapitre7.lua)."""
    t = (R / "src/server/histoire/Chapitre7.lua").read_text(encoding="utf-8")
    r = {n: (float(a), float(b)) for n, a, b in re.findall(r"(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),", t)}
    g = re.search(r'"brasillon_donneur",\s*"cite_brasillon",\s*"[^"]*",\s*"[^"]*",\s*(-?[\d.]+),\s*(-?[\d.]+)', t)
    r["brasillon_donneur"] = (float(g.group(1)), float(g.group(2)))
    return {n: p for n, p in r.items() if math.dist(p, CENTRE) < 600}


def manifeste(nom):
    return next(m for m in imp.manifeste(cq.domaine_de(nom))["modeles"] if m["nom"] == nom)


def hautes(m):
    """Boîtes hautes de braise_lots, sans celles du bas : l'une d'elles barrait le porche de la maison à la tablée."""
    return [q for q in bl.boites_hautes(m) if q[2] - q[5] / 2 > 6.0]


BRUT = {}


def fiche(nom):
    if nom in BRUT:
        return BRUT[nom]
    f = cq.fiche(nom)
    m = manifeste(nom)
    if m.get("visitable"):  # boîtes hautes ajoutées au lot (cheminées, pignons), comme braise_lots
        f["boites"] = f["boites"] + [b for b in imp.boites(bl.DOMAINE, {**m, "collisions": hautes(m)})]
    f["guerre"] = not f["boites"]
    if nom in SEUILS:
        x, z, large, haut, long_ = SEUILS[nom]
        f["boites"] = f["boites"] + [(np.array([x, haut - 1.0, z]), np.array([large, 2.0, long_]), np.eye(3), "bloc")]
        f["portes"] = [(px, pz, nx, nz, min(h, 1.0)) for px, pz, nx, nz, h in f["portes"]]
    if nom.startswith("brasillon_") and f["boites"]:
        # Le socle ajouté à la pose fait plancher sur toute l'emprise : les marches partent de son bord.
        a, b, c, d = f["plancher"]
        f["boites"] = f["boites"] + [(np.array([(a + b) / 2, 0.0, (c + d) / 2]), np.array([b - a - 1, 0.2, d - c - 1]),
                                     np.eye(3), "bloc")]
    if f["guerre"]:
        alea = np.random.default_rng(1)
        pts = []
        for tri in cv.triangles(imp.CARTE / cq.domaine_de(nom) / m.get("fichier", nom + ".glb")).values():
            a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
            n = np.minimum((np.linalg.norm(np.cross(b - a, c - a), axis=1)).astype(int) + 3, 300)
            k = np.repeat(np.arange(len(tri)), n)
            u, v = alea.random((2, len(k)))
            u, v = np.where(u + v > 1, 1 - u, u), np.where(u + v > 1, 1 - v, v)
            pts.append(a[k] + (b - a)[k] * u[:, None] + (c - a)[k] * v[:, None])
        p = np.concatenate(pts)
        f["mur_pts"] = p[(p[:, 1] > 1.2) & (p[:, 1] < 5.0)]
    BRUT[nom] = f
    return f


class Pose(cq.Pose):
    def __init__(self, nom, x, z, lacet, cle, rang):
        fiche(nom)
        super().__init__({"n": cle, "nom": nom, "lacet": lacet}, float(x), float(z))
        self.cle, self.rang, self.tangage, self.teintes = cle, rang, 0.0, None

    def murs(self):
        """Indices (j, i) des cases prises par les murs."""
        if self.f["guerre"]:
            p = self.f["mur_pts"] @ cq.tourner(self.lacet).T
            c = np.unique(np.stack(ij(p[:, 0] + self.x, p[:, 2] + self.z), 1), axis=0)
            return c[:, 0], c[:, 1]
        jj, ii = [], []
        for b in self.f["boites"]:
            c, t, rot, genre = b
            h = float((np.abs(rot) @ (t / 2))[1])
            if genre == "bloc" and c[1] + h > 1.6 and c[1] - h < 4:
                j, i = cases_rect(cq.rect_boite(self.x, self.z, self.lacet, b))
                jj.append(j)
                ii.append(i)
        if not jj:
            return np.array([], int), np.array([], int)
        return np.concatenate(jj), np.concatenate(ii)


def sans_acces(p):
    p.escaliers, p.appuis, p.degagements, p.acces, p.facade = [], [], [], [], (0.0, 1.0)


# ---------------------------------------------------------------------------------------- canaux et ponts
def canal(p, sol):
    """Un module suit la pente : posé sur ses deux bouts, penché (tangage positif = le bout +z descend)."""
    if p.nom == "canal_droit":
        g = []
        for lz in (-12.0, 12.0):
            g.append(max(float(sol[ij(*bm.monde(p.x, p.z, p.lacet, lx, lz))]) for lx in (-4.2, 0.0, 4.2)))
        p.y = round((g[0] + g[1]) / 2 - 0.25, 2)
        p.tangage = round(math.degrees(math.atan2(g[0] - g[1], 24.0)), 2)
    else:
        p.y = round(float(np.median(sol[cases_rect(p.plancher)])), 2)
    sans_acces(p)


def traversee(pont, sol, canaux):
    """Le pont se franchit à pied, d'un bord à l'autre du canal (collisions livrées, en 3D)."""
    boites = pont.boites_monde()
    for c in canaux:
        if math.dist((c.x, c.z), (pont.x, pont.z)) < 40:
            boites += c.boites_monde()
    a, b = bm.monde(pont.x, pont.z, pont.lacet, -15, 0), bm.monde(pont.x, pont.z, pont.lacet, 15, 0)
    res = cq.marcher3d(boites, sol, pont.x - 20, pont.x + 20, pont.z - 20, pont.z + 20, [a])
    return cq.touche_point(res, b[0], float(sol[ij(*b)]), b[1], 2.0)


# ---------------------------------------------------------------------------------------- pose
def decalages(rayon, pas=2):
    return sorted(((a, b) for a in range(-rayon, rayon + 1, pas) for b in range(-rayon, rayon + 1, pas)
                   if a * a + b * b <= rayon * rayon), key=lambda o: (o[0] ** 2 + o[1] ** 2, o))


def bande(masque, axe, demi):
    for a, b in zip(axe, axe[1:]):
        a, b = np.array(a, float), np.array(b, float)
        u = b - a
        L = np.linalg.norm(u)
        if L > 0.1:
            u /= L
            masque[cases_rect(bm.Rect(*((a + b) / 2), u[0], u[1], L / 2 + 0.5, demi))] = True


def voies(routes):
    """Cœur des rues (rien de bâti dessus) et axes à peindre {nom: (largeur, points)}."""
    axes = {f"{g}_{k}": (w, [tuple(map(float, q)) for q in pts]) for k, (g, pts, w) in enumerate(bp.RUES)}
    for r in routes:
        if "braise" in r["id"] or "fer" in r["id"]:
            pts = [(float(q[0]), float(q[1])) for q in r["points"] if X0 < q[0] < X1 and Z0 < q[1] < Z1]
            if len(pts) > 1:
                axes[r["id"]] = (12.0, pts)
    coeur = np.zeros((Z1 - Z0 + 1, X1 - X0 + 1), bool)
    for w, pts in axes.values():
        bande(coeur, pts, max(w / 2 - 2.5, 3.0))
    return coeur, axes


def reserver(masque, x, z, a, b=None, lacet=0.0):
    u = bm.monde(0, 0, lacet, 1, 0)
    masque[cases_rect(bm.Rect(x, z, *u, a, b or a))] = True


def essai_maison(p, sol, occupe, poses, relief_max):
    j, i = cases_rect(p.emprise)
    if occupe[j, i].any():
        return "chevauche"
    j, i = cases_rect(p.plancher)
    g = sol[j, i]
    if g.max() - g.min() > relief_max:
        return "pente"
    p.y = round(float(g.max()) + 0.1, 1)
    motif = cq.acces_de(p, sol)
    if motif:
        return motif
    if any(occupe[cases_rect(r)].any() for r in p.degagements + [r for _, r in p.escaliers]):
        return "porte ou marches contre un voisin"
    if cq.porte_bouchee(p):
        return "porte bouchée"
    voisines = [o for o in poses if o.rang in ("Maisons", "Lieux") and math.dist((o.x, o.z), (p.x, p.z)) < 80]
    if cq.verifier_marche(p, sol, voisines):
        return "porte pas atteinte à pied"
    return None


def inscrire(p, occupe):
    occupe[cases_rect(p.emprise, 0.5)] = True
    for r in p.degagements + [r for _, r in p.escaliers]:
        occupe[cases_rect(r)] = True


def placer(plan, sol, danger, coeur, meubles, points):
    poses, retirees, deplacees, notes = [], [], [], []
    occupe = coeur.copy() | danger
    for nom, (r, _) in meubles.items():
        occupe[cases_rect(r, 2)] = True
    for x, z in points:
        reserver(occupe, x, z, 3)
    liste = [dict(q, cle=f"brs_{k}") for k, q in enumerate(plan["poses"])]
    # Les chutes du plan demandent des terrasses de 10 studs : remplacées par des modules droits penchés. La mare de
    # lave derrière la forge demande de creuser : le canal finit sur une tête.
    mare = max((q for q in liste if q["nom"] == "canal_droit"), key=lambda q: math.dist((q["x"], q["z"]), CENTRE))
    for q in liste:
        if q["nom"] == "canal_chute":
            q["nom"], q["y"] = "canal_droit", 0
    mare["nom"], mare["lacet"] = "canal_tete", LACET % 360

    # 1. Canaux (positions du plan, hauteur et pente du terrain).
    for q in (q for q in liste if q["rang"] == "Canaux"):
        p = Pose(q["nom"], q["x"], q["z"], q["lacet"], q["cle"], "Canaux")
        if danger[cases_rect(p.emprise, 8)].any():
            notes.append(f"canal non posé près de l'eau : {p.cle} ({p.x:.0f}, {p.z:.0f})")
            continue
        canal(p, sol)
        poses.append(p)
    canaux = list(poses)
    dur = np.zeros(sol.shape, bool)
    for p in canaux:
        j, i = p.murs()
        dur[j, i] = True

    # 2. Ponts : à la place prévue, glissés le long du canal s'il le faut, jusqu'à ce qu'on les franchisse.
    for q in (q for q in liste if q["rang"] == "Ponts"):
        u = bm.monde(0, 0, q["lacet"], 0, 1)
        for d in (0, 4, -4, 8, -8, 12, -12, 16, -16, 20, -20):
            p = Pose(q["nom"], q["x"] + d * u[0], q["z"] + d * u[1], q["lacet"], q["cle"], "Ponts")
            p.y = round(float(sol[ij(p.x, p.z)]) - 0.25, 2)
            sans_acces(p)
            if traversee(p, sol, canaux):
                poses.append(p)
                occupe[cases_rect(p.emprise, 1)] = True
                break
        else:
            notes.append(f"pont infranchissable, non posé : {q['nom']} ({q['x']:.0f}, {q['z']:.0f})")
    for p in canaux:
        occupe[cases_rect(p.emprise, 1)] = True

    # 3. Muraille : au pied du sol le plus bas, sans rien aplanir.
    for q in (q for q in liste if q["rang"] == "Muraille"):
        for dx, dz in decalages(80, 4):  # hors des champs de lave naturels du nord
            p = Pose(q["nom"], q["x"] + dx, q["z"] + dz, q["lacet"], q["cle"], "Muraille")
            j, i = p.murs()
            if not danger[cases_rect(p.emprise)].any():  # ni le mur ni ses débords
                break
        else:
            retirees.append((q, {"eau ou lave": 1}))
            continue
        if dx or dz:
            notes.append(f"muraille glissée de {math.hypot(dx, dz):.0f} studs hors de l'eau et de la lave : {q['cle']}")
        p.y = round(float(sol[j, i].min()) - 0.5, 1)
        sans_acces(p)
        poses.append(p)
        occupe[j, i] = True

    # 4. Lieux puis maisons.
    for q in sorted((q for q in liste if q["rang"] in ("Lieux", "Maisons")), key=lambda q: q["rang"] != "Lieux"):
        lieu = q["rang"] == "Lieux"
        libre = occupe
        if lieu or q["nom"] == "brasillon_maison_canal":
            # Les lieux touchent le canal et les rues : la place du plan fait foi, seuls les bâtis comptent.
            libre = danger.copy()
            for o in poses:
                if o.rang in ("Lieux", "Maisons"):
                    inscrire(o, libre)
        trouve, motifs = None, {}
        for relief_max in ((20.0,) if lieu else (5.0, 8.0)):
            for dx, dz in decalages(8 if lieu else 24 if q["nom"] != "brasillon_maison_canal" else 4):
                p = Pose(q["nom"], q["x"] + dx, q["z"] + dz, q["lacet"], q["cle"], q["rang"])
                motif = essai_maison(p, sol, libre, poses, relief_max)
                if not motif:
                    trouve = p
                    break
                motifs[motif] = motifs.get(motif, 0) + 1
                if motif == "porte pas atteinte à pied" and motifs[motif] > 12:
                    break
            if trouve:
                break
        if not trouve and (lieu or q["nom"] == "brasillon_maison_canal"):
            trouve = Pose(q["nom"], q["x"], q["z"], q["lacet"], q["cle"], q["rang"])
            trouve.y = round(float(sol[cases_rect(trouve.plancher)].max()) + 0.1, 1)
            if cq.acces_de(trouve, sol):
                sans_acces(trouve)
            notes.append(f"posé à la place du plan, à contrôler : {q['nom']} {motifs}")
        if not trouve:
            retirees.append((q, motifs))
            continue
        trouve.teintes = q.get("couleurs")
        inscrire(trouve, occupe)
        if (trouve.x, trouve.z) != (q["x"], q["z"]):
            deplacees.append(math.dist((trouve.x, trouve.z), (q["x"], q["z"])))
        poses.append(trouve)

    # 5. Chariots de minerai.
    for q in (q for q in liste if q["rang"] == "Decor"):
        p = libre_pres(q["nom"], q["x"], q["z"], q["lacet"], q["cle"], "Decor", sol, occupe, 40)
        if p:
            poses.append(p)
        else:
            notes.append(f"sans place : {q['nom']}")
    return poses, retirees, deplacees, notes, occupe


def libre_pres(nom, x, z, lacet, cle, rang, sol, occupe, rayon=12, marge=0.5):
    """Objet posé à la place libre la plus proche, au plus bas du sol sous lui ; None s'il n'y en a pas."""
    for dx, dz in decalages(rayon):
        p = Pose(nom, x + dx, z + dz, lacet, cle, rang)
        j, i = cases_rect(p.emprise, marge)
        if occupe[j, i].any():
            continue
        g = sol[j, i]
        p.y = round(float(g.min()) - min(p.f["bas"], 0.0) - 0.15, 2)
        sans_acces(p)
        occupe[j, i] = True
        return p
    return None


def degager(meubles, poses, occupe, sol, danger):
    """Un meuble de service pris dans un mur glisse à la place libre la plus proche (valeur à reporter dans
    ServicesVilleData) ; le comptoir suit."""
    murs = danger.copy()
    for p in poses:
        murs[p.murs()] = True
    changes = []
    for nom, (r, lacet) in list(meubles.items()):
        if not murs[cases_rect(r, 1)].any():
            continue
        autres = murs.copy()
        for n, (o, _) in meubles.items():
            if n != nom:
                autres[cases_rect(o, 1)] = True
        for dx, dz in decalages(40, 1):
            q = bm.Rect(r.c[0] + dx, r.c[1] + dz, *r.u, r.a, r.b)
            if not autres[cases_rect(q, 2)].any():
                meubles[nom] = (q, lacet)
                occupe[cases_rect(q, 2)] = True
                changes.append(nom)
                break
    return changes


def mobilier(poses, sol, occupe, axes):
    """Lampadaires le long des quais et de la route, braseros et bancs sur la place, tonneaux sous la halle."""
    omis = 0
    k = 0

    def mettre(nom, x, z, lacet, rayon=8):
        nonlocal k, omis
        k += 1
        p = libre_pres(nom, x, z, lacet, f"mob_{k}", "Mobilier", sol, occupe, rayon)
        if p:
            poses.append(p)
        else:
            omis += 1

    for u in (-35, 35):
        for v in range(-60, -420, -60):
            q = bp.monde(float(u), float(v))
            mettre("lampadaire_fer", *q, LACET)
    route = next(pts for n, (w, pts) in axes.items() if "braise" in n)
    d = 0.0
    for a, b in zip(route, route[1:]):
        a, b = np.array(a), np.array(b)
        L = np.linalg.norm(b - a)
        d += L
        if d >= 70 and math.dist(b, CENTRE) < 420:
            d = 0.0
            u = (b - a) / max(L, 1e-6)
            q = b + 9 * np.array([-u[1], u[0]])
            mettre("lampadaire_fer", *q, 0.0)
    for u, v in ((-22, 20), (24, 24), (-14, -455), (20, -455)):
        mettre("brasero", *bp.monde(float(u), float(v)), 0.0)
    for u, v, t in ((-24, 2, 90), (38, 10, -90), (-10, 52, 180)):
        mettre("banc_pierre", *bp.monde(float(u), float(v)), LACET + t)
    for nom, u, v in (("tonneaux_pile", -100, 60), ("caisses_pile", -104, 78), ("tonneaux_pile", -46, -440),
                      ("caisses_pile", 56, -446)):
        mettre(nom, *bp.monde(float(u), float(v)), LACET, 24)
    return omis


def decor(poses, sol, occupe, axes):
    """Décor du volcan et arbres brûlés autour de la ville, hors des rues et des lieux."""
    alea = np.random.default_rng(13)
    noms = list(DECOR_VOLCAN) + ["arbre_brule"] * 6 + ["souche_brulee"] * 3
    centre = bp.monde(-60.0, -220.0)
    interdit = occupe.copy()
    for w, pts in axes.values():
        bande(interdit, pts, w / 2 + 6)
    n, essais = 0, 0
    while n < 70 and essais < 1500:
        essais += 1
        a, r = alea.uniform(0, math.tau), alea.uniform(330, 620)
        x, z = centre[0] + r * math.cos(a), centre[1] + r * math.sin(a)
        if not (X0 + 60 < x < X1 - 60 and Z0 + 60 < z < Z1 - 60):
            continue
        p = libre_pres(noms[int(alea.integers(len(noms)))], x, z, float(alea.integers(0, 360)), f"dec_{n}", "Region",
                       sol, interdit, 2, 4.0)
        if p:
            j, i = p.murs()
            g = sol[cases_rect(p.emprise)]
            if g.max() - g.min() > 9:
                continue
            poses.append(p)
            occupe[cases_rect(p.emprise)] = True
            n += 1


def lumieres(poses, sol):
    """Pièces ajoutées : lueur des lampadaires et des braseros (les modèles de Braise ont leurs propres lampes)."""
    pieces = []
    for p in poses:
        if p.nom == "lampadaire_fer":
            pieces.append(("Lueur", p.x, p.y + 14.5, p.z, 1, 1, 1, 0.0))
        elif p.nom == "brasero":
            pieces.append(("Lueur", p.x, p.y + 6.4, p.z, 1, 1, 1, 0.0))
    for p in poses:
        if p.nom == "canal_droit" or p.nom == "canal_tete":
            # Soutien de pierre si le sol se creuse sous le module.
            trou = 0.0
            for lz in np.linspace(-11, 11, 9):
                x, z = bm.monde(p.x, p.z, p.lacet, 0, lz)
                bas = p.y - lz * math.tan(math.radians(p.tangage))
                trou = max(trou, bas - float(sol[ij(x, z)]))
            if trou > 0.4:
                g = float(sol[cases_rect(p.emprise)].min()) - 0.5
                haut = p.y - 12 * abs(math.tan(math.radians(p.tangage))) + 0.1
                if haut > g:
                    pieces.append(("Socle", p.x, (g + haut) / 2, p.z, 7.0, haut - g, 22.0, p.lacet % 360))
    return pieces


# ---------------------------------------------------------------------------------------- contrôles
def marcher(sol, ferme, depart):
    nz, nx = sol.shape
    ok = (~ndi.binary_dilation(ferme)).ravel().tolist()
    h = sol.ravel().tolist()
    vu = bytearray(nx * nz)
    j, i = ij(*depart)
    d = int(j) * nx + int(i)
    vu[d] = 1
    file = deque([d])
    while file:
        c = file.popleft()
        x = c % nx
        for v, dedans in ((c - 1, x > 0), (c + 1, x < nx - 1), (c - nx, c >= nx), (c + nx, c < nx * (nz - 1))):
            if dedans and not vu[v] and ok[v] and -1.2 <= h[v] - h[c] <= 1.2:
                vu[v] = 1
                file.append(v)
    return np.frombuffer(bytes(vu), np.uint8).reshape(nz, nx).astype(bool)


def proche(vu, x, z, rayon=3):
    j, i = (int(v) for v in ij(x, z))
    return bool(vu[max(j - rayon, 0):j + rayon + 1, max(i - rayon, 0):i + rayon + 1].any())


def vus(poses, oeil, cap):
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    for p in poses:
        x, z, r = p.x, p.z, math.hypot(p.emprise.a, p.emprise.b)
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > 768 or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += p.f["tris"][0 if d < 150 else 1 if d < 350 else 2] + (p.f["dedans"] if d < 80 else 0)
    return total


def places_debout(poses, sol):
    """Habitants livrés avec les lieux et maisons visitables (points « pnj ») : atteints à pied, en 3D."""
    rates, n = [], 0
    for p in poses:
        if p.rang not in ("Lieux", "Maisons"):
            continue
        pts = [q for q in (p.f["points"] or []) if isinstance(q, dict) and q.get("genre") == "pnj"]
        if not pts:
            continue
        boites = p.boites_monde() + [b for b, _ in p.escaliers + p.appuis]
        r = math.hypot(p.emprise.a, p.emprise.b) + 20
        x0, x1, z0, z1 = p.x - r, p.x + r, p.z - r, p.z + r
        reste = [(q, *bm.monde(p.x, p.z, p.lacet, q["pos"][0], -q["pos"][1])) for q in pts]
        n += len(reste)
        # Les rampes intérieures sont étroites pour une grille de 0,6 : plusieurs calages avant de conclure.
        for marge, pas in ((0.0, 0.6), (18.3, 0.6), (0.2, 0.6), (0.0, 0.5), (0.4, 0.45)):
            if not reste:
                break
            a0, a1, b0, b1 = x0 - marge, x1 + marge, z0 - marge, z1 + marge
            departs = [a["pied"] for a in p.acces] + [(a0 + 1, b0 + 1), (a1 - 1, b0 + 1), (a0 + 1, b1 - 1),
                                                      (a1 - 1, b1 - 1)]
            vu = cq.marcher3d(boites, sol, a0, a1, b0, b1, departs, pas=pas)
            reste = [(q, x, z) for q, x, z in reste if not any(
                cq.touche_point(vu, x, h, z, 2.4) for h in (p.y + q["pos"][2], float(sol[ij(x, z)]))
                if q["pos"][2] < 1 or h == p.y + q["pos"][2])]
        rates += [(p, x, z, q["pos"]) for q, x, z in reste]
    return rates, n


def controler(poses, retirees, pieces, sol, danger, meubles, coeur, axes, points, arrivee):
    fautes, avis = [], []
    batis = [p for p in poses if p.rang in ("Lieux", "Maisons")]
    mini = 70
    if sum(p.rang == "Maisons" for p in poses) < mini:
        fautes.append(f"moins de {mini} maisons")
    for q, motifs in retirees:
        (fautes if q["rang"] == "Lieux" else avis).append(f"sans place : {q['nom']} {motifs}")
    murs = {p.cle: p.murs() for p in poses}
    pris = np.zeros(sol.shape, np.int16)
    solides = [p for p in poses if p.rang not in ("Canaux", "Ponts", "Muraille")]
    for k, p in enumerate(solides):
        j, i = murs[p.cle]
        if pris[j, i].any():
            autre = solides[int(pris[j, i].max()) - 1]
            fautes.append(f"se traversent : {autre.cle} {autre.nom} / {p.cle} {p.nom}")
        pris[j, i] = k + 1
    for k, p in enumerate(batis):
        for o in batis[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) < 150 and p.emprise.touche(o.emprise, -1.5):
                fautes.append(f"débords mêlés : {p.cle} {p.nom} / {o.cle} {o.nom}")
    for p in poses:
        j, i = cases_rect(p.emprise)
        if danger[j, i].any():
            fautes.append(f"dans l'eau ou la lave : {p.cle} {p.nom}")
        if p.rang in ("Lieux", "Maisons"):
            j, i = cases_rect(p.plancher)
            if (sol[j, i] > p.y + 0.05).any():
                fautes.append(f"enfoncé : {p.cle} {p.nom}")
            if p.y + max(p.f["bas"], -1.0) > float(sol[j, i].min()) + 0.15 and not p.appuis:
                fautes.append(f"flotte : {p.cle} {p.nom}")
            voisines = [o for o in batis if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 80]
            if p.acces and cq.verifier_marche(p, sol, voisines):
                fautes.append(f"porte pas atteinte à pied : {p.cle} {p.nom}")
            if p.acces and cq.porte_bouchee(p):
                fautes.append(f"porte bouchée : {p.cle} {p.nom}")
            for r in p.degagements:
                for o in solides:
                    if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 120:
                        a = np.zeros(sol.shape, bool)
                        a[murs[o.cle]] = True
                        if a[cases_rect(r)].any():
                            fautes.append(f"porte bouchée : {p.cle} {p.nom} par {o.cle} {o.nom}")
        for nom, (r, _) in meubles.items():
            m = np.zeros(sol.shape, bool)
            if math.dist((p.x, p.z), r.c) < 150:
                m[murs[p.cle]] = True
                if m[cases_rect(r)].any():
                    fautes.append(f"repère {nom} dans {p.cle} {p.nom}")
    # Rues : ni eau, ni lave, ni marche de plus de 1,2 d'un stud au suivant (la route a son pont figé sur la rivière).
    pente = 0.0
    for n, (w, axe) in axes.items():
        pts = cq.densifier(axe, 1.0)
        j, i = ij(pts[:, 0], pts[:, 1])
        d = np.abs(np.diff(sol[j, i]))
        sec = ~ndi.binary_dilation(danger, iterations=1)[j, i] if "route" not in n else ~danger[j, i]
        if "route" not in n:
            pente = max(pente, float(d.max()))
            if d.max() > 1.2:
                fautes.append(f"rue trop raide : {n} ({d.max():.1f})")
            if danger[j, i].any():
                fautes.append(f"rue dans l'eau ou la lave : {n}")
        elif len(d) and (sec[1:] & sec[:-1]).any():
            pente = max(pente, float(d[sec[1:] & sec[:-1]].max()))
    # Chemin à pied depuis l'arrivée jusqu'à chaque porte, service, personnage et point.
    ferme = danger.copy()
    for p in poses:
        if p.rang != "Ponts":
            ferme[murs[p.cle]] = True
    for p in poses:
        if p.rang == "Ponts":  # pont vérifié en 3D : on passe par-dessus le canal
            ferme[cases_rect(bm.rect_local(p.x, p.z, p.lacet, -11.4, 11.4, -2.5, 2.5))] = False
    for r, _ in meubles.values():
        ferme[cases_rect(r)] = True
    for q in pieces:
        if q[0] == "Socle" and q[4] == 7.0:
            ferme[cases_rect(bm.Rect(q[1], q[3], *bm.monde(0, 0, q[7], 1, 0), 3.5, 11.0))] = True
    vu = marcher(sol, ferme, arrivee)
    for p in batis:
        if p.acces and not any(proche(vu, *a["pied"], 4) for a in p.acces):
            fautes.append(f"coupé de la ville : {p.cle} {p.nom}")
        if not p.acces:
            if not any(proche(vu, *bm.monde(p.x, p.z, p.lacet, dx, dz), 4)
                       for dx, dz in ((0, p.emprise.b + 3), (0, -p.emprise.b - 3), (p.emprise.a + 3, 0),
                                      (-p.emprise.a - 3, 0), (0, 0))):
                fautes.append(f"coupé de la ville : {p.cle} {p.nom}")
    for nom, (x, z) in points.items():
        if not proche(vu, x, z, 5):
            avis.append(f"à vérifier, pas atteint à pied : {nom} ({x:.0f}, {z:.0f})")
    for nom, (r, _) in meubles.items():
        if not proche(vu, *r.c, 9):
            fautes.append(f"repère pas atteint à pied : {nom}")
    oeils = {"arrivée": arrivee, "place": tuple(bp.monde(0.0, 10.0)), "quai, mi-pente": tuple(bp.monde(28.0, -210.0)),
             "forge": tuple(bp.monde(0.0, -420.0)), "bains": tuple(bp.monde(-100.0, -20.0))}
    pires = {n: max(vus(poses, o, c) for c in range(0, 360, 45)) for n, o in oeils.items()}
    for n, t in pires.items():
        if t > PLAFOND:
            fautes.append(f"budget : {t} triangles vus ({n}), plafond {PLAFOND}")
    return fautes, avis, vu, pires, ferme, pente


def examiner(points, sol, danger, ferme, vu):
    def etat(x, z, demi=1.0):
        r = []
        if math.dist((x, z), CENTRE) > RAYON_VILLE:
            r.append("hors de la ville")
        if danger[ij(x, z)]:
            r.append("dans l'eau ou la lave")
        if ferme[cases_rect(bm.Rect(x, z, 1, 0, demi, demi))].any():
            r.append("dans un mur ou un objet")
        if not proche(vu, x, z, 2):
            r.append("pas atteint à pied")
        return ", ".join(r)

    lignes = []
    for nom, (x, z) in points.items():
        e, mieux = etat(x, z), None
        if e:
            mieux = next(((round(x + a), round(z + b)) for a, b in decalages(30, 1) if not etat(x + a, z + b, 2.0)), None)
        lignes.append((nom, x, z, e or "bon", mieux))
    return lignes


# ---------------------------------------------------------------------------------------- sorties
def dessiner(poses, retirees, pieces, sol, danger, axes, meubles, juges):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(17, 19))
    ax.imshow(sol, extent=(X0, X1, Z1, Z0), cmap="copper", vmin=580, vmax=700)
    ax.imshow(np.where(danger, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="Blues", vmin=0, vmax=1.4)
    x, z = np.arange(X0, X1 + 1, 4.0), np.arange(Z0, Z1 + 1, 4.0)
    ax.contour(x, z, sol[::4, ::4], levels=range(560, 760, 5), colors="#ffffff", linewidths=0.3, alpha=0.35)
    lieux = [p.emprise for p in poses if p.rang == "Lieux"]
    for w, pts in ((w, b) for w, axe in axes.values() for b in hors_des_lieux(axe, lieux)):
        a = np.array(pts)
        ax.plot(a[:, 0], a[:, 1], color="#d8c7a0", lw=w * 0.5, solid_capstyle="round", zorder=1)
    teinte = {"Maisons": "#b9b3a8", "Lieux": "#9a6fd0", "Canaux": "#ff6a2b", "Ponts": "#f4e4b0", "Muraille": "#26232a",
              "Decor": "#ffffff", "Mobilier": "#ffd040", "Region": "#3c3438"}
    for p in poses:
        ax.add_patch(plt.Polygon(p.emprise.coins(), color=teinte[p.rang], zorder=4 if p.rang == "Ponts" else 3, lw=0,
                                 alpha=0.9))
        for _, r in p.escaliers:
            ax.add_patch(plt.Polygon(r.coins(), color="#f0e0a0", zorder=5, lw=0))
        if p.rang in ("Maisons", "Lieux"):
            for r in p.degagements:
                ax.add_patch(plt.Polygon(r.coins(), color="#00d0ff", zorder=5, lw=0, alpha=0.35))
        if p.rang == "Lieux" or p.nom == "brasillon_maison_canal":
            ax.text(p.x, p.z, p.nom.replace("brasillon_", ""), color="w", fontsize=8, ha="center", zorder=8,
                    bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    for q, _ in retirees:
        ax.plot(q["x"], q["z"], "x", color="red", ms=10, zorder=9)
    for nom, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=7))
        ax.text(r.c[0], r.c[1] - 8, nom, fontsize=7, ha="center", zorder=8, bbox=dict(fc="#ffd400", lw=0, pad=1))
    for nom, x0, z0, etat, mieux in juges:
        ax.plot(x0, z0, "*", color="#ff3030", ms=10, zorder=9)
        ax.text(x0, z0 + 9, nom, color="#ff9090", fontsize=7, ha="center", zorder=9)
        if mieux:
            ax.plot([x0, mieux[0]], [z0, mieux[1]], "-o", color="#00ffff", ms=3, zorder=9)
    ax.set_xlim(12880, 14100)
    ax.set_ylim(8850, 7500)
    ax.set_aspect("equal")
    ax.set_title("Brasillon, vue de dessus calculée (nord en haut). Violet : lieux ; gris : maisons ; orange : canaux de "
                 "lave ; crème : ponts ; noir : muraille ; bleu : eau ; étoiles : histoire et habitants ; x : lot retiré",
                 fontsize=9)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    f.savefig(IMAGE, dpi=90, bbox_inches="tight")


def hors_des_lieux(pts, lieux):
    """Tronçons d'un axe qui ne passent pas sous un lieu : la rue s'arrête à ses murs, on le contourne."""
    bouts, courant = [], []
    for q in cq.densifier(pts, 4.0):
        d = [np.array(q) - r.c for r in lieux]
        if any(abs(v @ r.u) <= r.a and abs(v @ r.v) <= r.b for v, r in zip(d, lieux)):
            bouts.append(courant)
            courant = []
        else:
            courant.append((float(q[0]), float(q[1])))
    return [b for b in [*bouts, courant] if len(b) > 1]


def ecrire(poses, retirees, pieces, sol, axes, meubles, juges):
    DOSSIER.mkdir(parents=True, exist_ok=True)
    l_poses, l_teintes, l_tangages = [], [], []
    for p in poses:
        l_poses.append(f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}")
        if p.tangage:
            l_tangages.append(f"{p.cle} {n3(p.tangage)}")
        for role, c in (p.teintes or {}).items():
            l_teintes.append(" ".join([p.cle, role, *map(str, c)]))
    tout = list(pieces)
    for p in poses:
        if p.nom in SEUILS:
            x, z, large, haut, long_ = SEUILS[p.nom]
            wx, wz = bm.monde(p.x, p.z, p.lacet, x, z)
            tout.append(("Socle", wx, p.y + haut - 1.0, wz, large, 2.0, long_, p.lacet))
    for p in poses:
        for b, _ in p.escaliers:
            tout.append(("Marche", *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])) % 360))
        for b, genre in p.appuis:
            tout.append((genre, *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])) % 360))
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in tout]
    reperes = []
    for nom, (r, lacet) in meubles.items():
        x, z = (float(v) for v in r.c)
        reperes.append((nom, x, float(sol[ij(x, z)]), z, lacet))
    noms = {"brasillon_forge_kolven": "porte_forge", "brasillon_bains": "porte_bains"}
    for p in poses:
        if p.nom in noms and p.acces:
            a = p.acces[len(p.acces) // 2]
            ox, h, oz = a["porte"]
            ux, uz = a["normale"]
            reperes.append((noms[p.nom], ox + 2 * ux, h, oz + 2 * uz, math.degrees(math.atan2(ux, uz))))
    for nom, x, z, _, mieux in juges:
        x, z = mieux or (x, z)
        reperes.append((nom, x, float(sol[ij(x, z)]), z, 0))
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    l_axes = []
    lieux = [p.emprise for p in poses if p.rang == "Lieux"]
    for w, pts in ((w, b) for w, axe in axes.values() for b in hors_des_lieux(axe, lieux)):
        garde = pts[::3] + ([pts[-1]] if (len(pts) - 1) % 3 else [])
        l_axes.append(" ".join(map(str, [round(w), *(round(v) for q in garde for v in q)])))
    c = np.mean(np.array(bp.PLACE.exterior.coords), 0)
    ronds = [f"{c[0]:.0f} {c[1]:.0f} 48"]
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@TEINTES@", l_teintes), ("@TANGAGES@", l_tangages), ("@PIECES@", l_pieces),
                   ("@REPERES@", l_reperes), ("@AXES@", l_axes), ("@RONDS@", ronds)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "teintes": l_teintes, "tangages": l_tangages, "pieces": l_pieces, "reperes": l_reperes,
         "ronds": ronds, "retires": [q["nom"] for q, _ in retirees]}, ensure_ascii=False, indent=0))
    return l_poses, l_pieces


def main():
    plan = json.loads(PLAN.read_text(encoding="utf-8"))
    sol, danger, routes = relever()
    coeur, axes = voies(routes)
    serv = services()
    meubles = {}
    for nom, (x, _, z) in serv.items():
        lacet = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        meubles[nom] = (bm.rect_local(x, z, lacet, *EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, 10, 0)
            meubles["marche"] = (bm.rect_local(mx, mz, lacet, *EMPLACE["marche"]), lacet)
    points = recit()
    points |= {k: (float(v[0]), float(v[1])) for k, v in HABITANTS.items()}
    arrivee = tuple(map(float, plan["arrivee"]))
    poses, retirees, deplacees, notes, occupe = placer(plan, sol, danger, coeur, meubles, points.values())
    changes = degager(meubles, poses, occupe, sol, danger)
    omis = mobilier(poses, sol, occupe, axes)
    decor(poses, sol, occupe, axes)
    pieces = lumieres(poses, sol)
    fautes, avis, vu, pires, ferme, pente = controler(poses, retirees, pieces, sol, danger, meubles, coeur, axes,
                                                      points, arrivee)
    rates, n_places = places_debout(poses, sol)
    fautes += [f"habitant livré pas atteint à pied : {p.cle} {p.nom} point {q}" for p, _, _, q in rates]
    juges = examiner(points, sol, danger, ferme, vu)
    l_poses, l_pieces = ecrire(poses, retirees, pieces, sol, axes, meubles, juges)
    dessiner(poses, retirees, pieces, sol, danger, axes, meubles, juges)

    compte = {}
    for p in poses:
        compte[p.rang] = compte.get(p.rang, 0) + 1
    print(f"{len(poses)} poses {compte} ; {len(deplacees)} déplacées (au plus {max(deplacees, default=0):.0f} studs) ; "
          f"mobilier omis {omis}")
    for x in notes:
        print("  note :", x)
    print("meubles de service déplacés :", changes)
    genres = {}
    for q in l_pieces:
        genres[q.split()[0]] = genres.get(q.split()[0], 0) + 1
    print(f"pièces : environ {sum(p.f['pieces'] for p in poses)} maillages, {sum(len(p.f['boites']) for p in poses)} "
          f"boîtes, {len(l_pieces)} pièces ajoutées {genres}")
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    print(f"rues : marche la plus forte {pente:.2f} par stud ; habitants livrés {n_places - len(rates)} sur {n_places}")
    print("repères de service : " + " ; ".join(f"{n} {r.c[0]:.1f} {float(sol[ij(*r.c)]):.1f} {r.c[1]:.1f}"
                                               for n, (r, _) in meubles.items()))
    for nom, x, z, etat, mieux in juges:
        print(f"  point {nom} ({x:.0f}, {z:.0f}) sol {float(sol[ij(x, z)]):.1f} : {etat}"
              + (f" ; proposer {mieux}" if mieux else ""))
    fautes += [f"point sans valeur saine : {n}" for n, _, _, e, m in juges if e != "bon" and m is None]
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis[:40]))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:60]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
