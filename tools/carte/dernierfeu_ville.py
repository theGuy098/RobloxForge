"""Dernier-Feu : lit le plan d'Atelier, assied le camp sur le terrain figé (la forme du sol ne change JAMAIS), contrôle
par calcul, dessine la vue de dessus et écrit la pose.

    python3 tools/carte/dernierfeu_ville.py        environ 2 min ; demande lune, numpy, scipy, matplotlib

Sorties : docs/plans_villes/dernier_feu/{pose.json, poser.luau}, art/preview/carte/dernier_feu_plan.png.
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

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import couverture as cv
import croquevase_ville as cq  # fiches, accès des portes, marche en 3D (fichier lu, jamais modifié)
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/dernier_feu"
IMAGE = R / "art/preview/carte/dernier_feu_plan.png"
GABARIT = R / "tools/carte/dnf_poser.gabarit.luau"
X0, X1, Z0, Z1 = -10100, -9100, -9700, -8600
cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
ij, cases_rect = cq.ij, cq.cases_rect
CENTRE = (-9650.0, -9150.0)
RAYON_VILLE = 500  # data/RegionMap : dernier_feu
PLAFOND = 500_000
DOMAINES = {n: "ruines_bataille" for n in (
    "epee_geante_droite", "crane_titan_penche", "banniere_double_dechiree", "bouclier_geant_rond", "chariot_renverse",
    "cairn_tombe_epee", "lance_geante", "palissade_droite", "palissade_brisee")}
DOMAINES |= {"arbre_tordu_a": "terres_corrompues", "arbre_tordu_b": "terres_corrompues",
             "arbre_tordu_c": "terres_corrompues", "rocher_moyen_b": "rochers", "brasero": "mobilier"}
cq.domaine_de = lambda nom: DOMAINES.get(nom, "dernier_feu")
# data/MobilierServicesData : encombrements des meubles de service.
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
PALISSADE = ("palissade_droite", "palissade_brisee")
n3 = lambda v: f"{float(v):.2f}".rstrip("0").rstrip(".")


# ---------------------------------------------------------------------------------------- terrain et textes
def relever():
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--",
                        *map(str, (X0, X1, Z0, Z1, f))], check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    forme = (r["d"], r["w"])
    h = np.array(r["hauteurs"], float).reshape(forme) / 10
    e = np.array(r["eaux"], float).reshape(forme) / 10
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    cases = [(z - Z0) / 4 - 0.5, (x - X0) / 4 - 0.5]
    sol = ndi.map_coordinates(h, cases, order=1, mode="nearest").astype(np.float32)
    mouille = e > h
    lave = np.zeros(forme, bool)
    if r.get("sols") and r.get("noms"):
        chaudes = [k for k, n in enumerate(r["noms"]) if "lava" in str(n).lower() or "lave" in str(n).lower()]
        s = np.array(r["sols"]).reshape(forme)
        base = 0 if s.min() == 0 else 1
        lave = np.isin(s - base, chaudes)
    danger = ndi.map_coordinates((mouille | lave).astype(float), cases, order=0, mode="nearest") > 0.5
    return sol, danger


def services():
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc = re.search(r"\n\tdernier_feu = \{(.*?)\n\t\},", t, re.S).group(1)
    return {n: (float(a), float(b)) for n, a, b in
            re.findall(r"(\w+) = \{ (-?[\d.]+), -?[\d.]+, (-?[\d.]+) \}", bloc)}


def recit():
    """Positions de Chapitre8.lua dans la ville : {nom: (x, z)}."""
    t = (R / "src/server/histoire/Chapitre8.lua").read_text(encoding="utf-8")
    r = {m[0]: (float(m[1]), float(m[2])) for m in re.findall(r"(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),", t)}
    g = re.search(r'id = "dernier_feu_veuve".*?x = (-?[\d.]+),\s*y = (-?[\d.]+)|id = "dernier_feu_veuve".*?'
                  r"x = (-?[\d.]+),\s*z = (-?[\d.]+)", t, re.S)
    r["dernier_feu_veuve"] = tuple(float(v) for v in g.groups() if v is not None)
    return {n: p for n, p in r.items() if math.dist(p, CENTRE) < RAYON_VILLE}


# ---------------------------------------------------------------------------------------- modèles
BRUT = {}


def manifeste(nom):
    return next(m for m in imp.manifeste(cq.domaine_de(nom))["modeles"] if m["nom"] == nom)


def fiche(nom):
    """cq.fiche, plus l'entrée des abris ouverts (clé « porte » du manifeste) et les points qui font mur."""
    if nom in BRUT:
        return BRUT[nom]
    f = cq.fiche(nom)
    m = manifeste(nom)
    porte = m.get("porte")
    if not f["portes"] and porte and not isinstance(porte[0], dict):
        f["portes"] = [(porte[0], -porte[1], 0.0, 1.0, porte[2])]
    f["guerre"] = not f["boites"]
    if f["guerre"]:  # pièces de guerre : pas de boîtes livrées, le maillage fait mur
        alea = np.random.default_rng(1)
        pts = []
        for tri in cv.triangles(imp.CARTE / cq.domaine_de(nom) / m["fichier"]).values():
            a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
            aire = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
            n = np.minimum((aire * 2).astype(int) + 3, 400)
            k = np.repeat(np.arange(len(tri)), n)
            u, v = alea.random((2, len(k)))
            u, v = np.where(u + v > 1, 1 - u, u), np.where(u + v > 1, 1 - v, v)
            pts.append(a[k] + (b - a)[k] * u[:, None] + (c - a)[k] * v[:, None])
        p = np.concatenate(pts)
        f["mur_pts"] = p[(p[:, 1] > 1.2) & (p[:, 1] < 5.0)]
    BRUT[nom] = f
    return f


class Pose(cq.Pose):
    def __init__(self, lot, x, z):
        fiche(lot["nom"])
        super().__init__(lot, x, z)
        self.cle = f"lot_{self.n}"
        self.guerre = self.f["guerre"]

    def murs(self):
        """Cases de 1 stud prises par les murs (ce qui arrête un joueur)."""
        m = np.zeros((Z1 - Z0 + 1, X1 - X0 + 1), bool)
        if self.guerre:
            p = self.f["mur_pts"] @ cq.tourner(self.lacet).T
            m[ij(p[:, 0] + self.x, p[:, 2] + self.z)] = True
            return ndi.binary_closing(m, np.ones((3, 3))) | m
        for b in self.f["boites"]:
            c, t, rot, genre = b
            h = float((np.abs(rot) @ (t / 2))[1])
            if genre == "bloc" and c[1] + h > 1.6 and c[1] - h < 4:
                m[cases_rect(cq.rect_boite(self.x, self.z, self.lacet, b))] = True
        return m

    def prise(self):
        """Cases réservées : toute l'emprise d'une tente, les murs seuls d'une pièce de guerre."""
        if self.guerre:
            return ndi.binary_dilation(self.murs())
        m = np.zeros((Z1 - Z0 + 1, X1 - X0 + 1), bool)
        m[cases_rect(self.emprise)] = True
        return m


def asseoir_guerre(p, sol):
    """Rien ne flotte : le pied le plus bas du maillage touche le point le plus bas du sol sous la pièce."""
    j, i = np.nonzero(p.murs())
    g = sol[j, i] if len(j) else sol[cases_rect(p.plancher)]
    p.y = round(float(g.min()) - min(p.f["bas"], 0.0) - 0.2, 1)
    p.escaliers, p.appuis, p.degagements, p.acces, p.facade = [], [], [], [], (0.0, 1.0)


# ---------------------------------------------------------------------------------------- pose
def mobilier(serv):
    r = {}
    for nom, (x, z) in serv.items():
        lacet = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        r[nom] = (bm.rect_local(x, z, lacet, *EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, 10, 0)
            r["marche"] = (bm.rect_local(mx, mz, lacet, *EMPLACE["marche"]), lacet)
    return r


def decalages(rayon, pas=1):
    return sorted(((a, b) for a in range(-rayon, rayon + 1, pas) for b in range(-rayon, rayon + 1, pas)
                   if a * a + b * b <= rayon * rayon), key=lambda o: (o[0] ** 2 + o[1] ** 2, o))


def placer(plan, sol, danger, rues, meubles):
    occupe = np.zeros(sol.shape, bool)
    palis = np.zeros(sol.shape, bool)  # les travées de palissade se touchent entre elles, exprès
    for r, _ in meubles.values():
        occupe[cases_rect(r, 2)] = True
    for q in plan["points"]:
        if q["genre"] in ("pnj", "histoire", "arrivee"):
            occupe[cases_rect(bm.Rect(q["x"], q["z"], 1, 0, 1.5, 1.5))] = True
    poses, retirees, deplacees = [], [], []
    lots = sorted(plan["lots"], key=lambda q: (not q.get("service"), not q.get("unique"), not q.get("titre"), q["n"]))
    for lot in lots:
        rayon = 30 if lot.get("service") or lot.get("unique") else 20
        motifs, trouve = {}, None
        for dx, dz in decalages(rayon, 2):
            p = Pose(lot, lot["x"] + dx, lot["z"] + dz)
            prise = p.prise()
            libre = occupe & ~palis if p.nom in PALISSADE else occupe
            if (prise & libre).any():
                motif = "chevauche"
            elif (prise & danger).any():
                motif = "eau ou lave"
            elif not lot.get("sur_rue") and (p.murs() & rues).any():
                motif = "sur une rue"
            elif p.guerre:
                asseoir_guerre(p, sol)
                motif = None
            else:
                p.y = round(float(sol[cases_rect(p.plancher)].max()) + 0.1, 1)
                motif = cq.acces_de(p, sol)
                if not motif and any(occupe[cases_rect(r)].any() for r in p.degagements + [r for _, r in p.escaliers]):
                    motif = "porte ou marches contre un voisin"
                voisines = [o for o in poses if math.dist((o.x, o.z), (p.x, p.z)) < 70]
                if not motif and cq.porte_bouchee(p):
                    motif = "porte bouchée"
                if not motif and cq.verifier_marche(p, sol, voisines):
                    motif = "porte pas atteinte à pied"
            if not motif:
                trouve = p
                break
            motifs[motif] = motifs.get(motif, 0) + 1
        if not trouve:
            retirees.append((lot, motifs))
            continue
        prise = trouve.prise()
        if trouve.nom in PALISSADE:
            palis |= prise
        occupe |= prise
        for r in trouve.degagements + [r for _, r in trouve.escaliers]:
            occupe[cases_rect(r)] = True
        if (trouve.x, trouve.z) != (lot["x"], lot["z"]):
            deplacees.append((lot["n"], math.dist((trouve.x, trouve.z), (lot["x"], lot["z"]))))
        poses.append(trouve)
    poses.sort(key=lambda p: p.n)
    return poses, retirees, deplacees, occupe


def place_libre(x, z, demi, occupe, interdit, rayon=16):
    for dx, dz in decalages(rayon):
        r = bm.Rect(x + dx, z + dz, 1, 0, demi, demi)
        j, i = cases_rect(r)
        if not occupe[j, i].any() and not interdit[j, i].any():
            return x + dx, z + dz, r
    return None


def feux(plan, sol, danger, rues, occupe):
    """Petits feux : brasero du dépôt et quatre rondins ; lanternes de la Ronde : un pieu et sa lampe."""
    braseros, pieces, omis = [], [], []
    interdit = rues | danger
    for q in plan["points"]:
        if q["genre"] != "lumiere":
            continue
        petit = q["nom"] == "petit feu"
        demi = 3.6 if petit else 0.8
        lieu = place_libre(q["x"], q["z"], demi, occupe, interdit)
        if not lieu:
            omis.append(f"{q['nom']} ({q['x']:.0f}, {q['z']:.0f})")
            continue
        x, z, r = lieu
        occupe[cases_rect(r)] = True
        g = float(sol[cases_rect(r)].min())
        if not petit:
            pieces.append(("Pieu", x, g + 2.6, z, 0.6, 6.4, 0.6, 0.0))
            pieces.append(("Lampe", x, g + 6.3, z, 1.0, 1.2, 1.0, 0.0))
            continue
        braseros.append((x, z, round(g - 0.1, 2)))
        pieces.append(("Lueur", x, g + 6.4, z, 1, 1, 1, 0.0))  # la flamme du brasero éclaire
        for k in range(4):
            a = math.radians(45 + 90 * k)
            cx, cz = x + 8 * math.sin(a), z + 8 * math.cos(a)
            lacet = math.degrees(a)
            u = bm.monde(0, 0, lacet, 1, 0)
            rond = bm.Rect(cx, cz, *u, 2.8, 0.9)
            j, i = cases_rect(rond, 0.5)
            if occupe[j, i].any() or interdit[j, i].any():
                continue
            occupe[j, i] = True
            pieces.append(("Tronc", cx, float(sol[cases_rect(rond)].min()) + 0.8, cz, 5.6, 1.8, 1.8, lacet % 360))
    return braseros, pieces, omis


def planter(plan, sol, danger, occupe, rues):
    arbres, total = [], 0
    for nom, liste in plan["arbres"].items():
        for x, z, lacet, ech in liste:
            total += 1
            r = bm.Rect(x, z, 1, 0, 2.5 * ech, 2.5 * ech)
            j, i = cases_rect(r, 1)
            if occupe[j, i].any() or rues[j, i].any() or danger[j, i].any():
                continue
            arbres.append((nom, float(x), float(z), lacet, ech, round(float(sol[j, i].min()) - 0.3, 1)))
    return arbres, total


# ---------------------------------------------------------------------------------------- contrôles
def marcher(sol, ferme, depart):
    """Cases de 1 stud atteintes à pied (joueur de rayon 1, marche de 1,2 au plus)."""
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


def vus(poses, arbres, braseros, oeil, cap):
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    liste = [(p.x, p.z, math.hypot(p.emprise.a, p.emprise.b), p.f["tris"], p.f["dedans"]) for p in poses]
    liste += [(a[1], a[2], 8 * a[4], fiche(a[0])["tris"], 0) for a in arbres]
    liste += [(b[0], b[1], 5, fiche("brasero")["tris"], 0) for b in braseros]
    for x, z, r, tris, dedans in liste:
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > 768 or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += tris[0 if d < 150 else 1 if d < 350 else 2] + (dedans if d < 80 else 0)
    return total


def densifier(axe):
    return cq.densifier(axe, 1.0)


def controler(plan, poses, retirees, arbres, braseros, pieces, sol, danger, meubles, rues):
    fautes, avis = [], []
    mini = plan["fourchette_maisons"][0]
    if len(poses) < mini:
        fautes.append(f"{len(poses)} bâtiments, {mini} au moins")
    for lot, motifs in retirees:
        (fautes if lot.get("service") or lot.get("unique") else avis).append(
            f"sans place : {lot['n']} {lot['nom']} {motifs}")
    murs = {p.n: p.murs() for p in poses}
    for k, p in enumerate(poses):
        for o in poses[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) > 150 or (p.nom in PALISSADE and o.nom in PALISSADE):
                continue
            if (murs[p.n] & murs[o.n]).any():
                fautes.append(f"se traversent : {p.n} {p.nom} / {o.n} {o.nom}")
            elif not p.guerre and not o.guerre and p.emprise.touche(o.emprise, -1.0):
                fautes.append(f"débords mêlés : {p.n} {p.nom} / {o.n} {o.nom}")
    for p in poses:
        if (p.prise() & danger).any():
            fautes.append(f"dans l'eau ou la lave : {p.n} {p.nom}")
        for nom, (r, _) in meubles.items():
            if murs[p.n][cases_rect(r)].any():
                fautes.append(f"repère {nom} dans {p.n} {p.nom}")
        if p.guerre:
            j, i = np.nonzero(murs[p.n])
            if len(j) and p.y + min(p.f["bas"], 0) > float(sol[j, i].min()) + 0.1:
                fautes.append(f"flotte : {p.n} {p.nom}")
            continue
        j, i = cases_rect(p.plancher)
        if (sol[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.n} {p.nom}")
        if p.y + max(p.f["bas"], -1.0) > float(sol[j, i].min()) + 0.1 and not p.appuis:
            fautes.append(f"flotte : {p.n} {p.nom}")
        voisines = [o for o in poses if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 70]
        if cq.verifier_marche(p, sol, voisines):
            fautes.append(f"porte pas atteinte à pied : {p.n} {p.nom}")
        if cq.porte_bouchee(p):
            fautes.append(f"porte bouchée : {p.n} {p.nom}")
        for r in p.degagements:
            for o in poses:
                if o is not p and murs[o.n][cases_rect(r)].any():
                    fautes.append(f"porte bouchée : {p.n} {p.nom} par {o.n} {o.nom}")
            for a in arbres:
                if r.touche(bm.Rect(a[1], a[2], 1, 0, 1.2 * a[4], 1.2 * a[4])):
                    fautes.append(f"porte bouchée par un arbre : {p.n} {p.nom}")
    # Rues : à sec, sans marche de plus de 1,2 d'un stud au suivant.
    pente_max = 0.0
    for n, r in plan["rues"].items():
        pts = densifier(r["axe"])
        j, i = ij(pts[:, 0], pts[:, 1])
        d = np.abs(np.diff(sol[j, i])).max()
        pente_max = max(pente_max, float(d))
        if d > 1.2:
            fautes.append(f"rue trop raide : {n} ({d:.1f})")
        if danger[j, i].any():
            fautes.append(f"rue dans l'eau ou la lave : {n}")
    # Chemin à pied depuis l'arrivée jusqu'à chaque porte, personnage, service, feu et point.
    ferme = danger.copy()
    for m in murs.values():
        ferme |= m
    for r, _ in meubles.values():
        ferme[cases_rect(r)] = True
    for a in arbres:
        ferme[cases_rect(bm.Rect(a[1], a[2], 1, 0, 1.2 * a[4], 1.2 * a[4]))] = True
    for x, z, _ in braseros:
        ferme[cases_rect(bm.Rect(x, z, 1, 0, 2.5, 2.5))] = True
    for q in pieces:
        if q[0] in ("Tronc", "Pieu"):
            u = bm.monde(0, 0, q[7], 1, 0)
            ferme[cases_rect(bm.Rect(q[1], q[3], *u, q[4] / 2, q[6] / 2))] = True
    vu = marcher(sol, ferme, (plan["arrivee"]["x"], plan["arrivee"]["z"]))
    for p in poses:
        if p.acces and not any(proche(vu, *a["pied"], 4) for a in p.acces):
            fautes.append(f"pas accessible à pied : {p.n} {p.nom}")
    for q in plan["points"]:
        if q["genre"] in ("pnj", "histoire", "arrivee") and not proche(vu, q["x"], q["z"], 5):
            fautes.append(f"pas accessible à pied : {q['nom']} ({q['x']:.0f}, {q['z']:.0f})")
    for nom, (r, _) in meubles.items():
        if not proche(vu, *r.c, 9):
            fautes.append(f"repère pas atteint à pied : {nom}")
    for x, z, _ in braseros:
        if not proche(vu, x, z, 6):
            fautes.append(f"feu pas atteint à pied ({x:.0f}, {z:.0f})")
    oeils = {"arrivée": (plan["arrivee"]["x"], plan["arrivee"]["z"]), "Rond du Feu": CENTRE,
             "Feu des Anciens": (-9840, -9228), "Feu des Nouveaux": (-9442, -8998)}
    pires = {n: max(vus(poses, arbres, braseros, o, c) for c in range(0, 360, 45)) for n, o in oeils.items()}
    for n, t in pires.items():
        if t > PLAFOND:
            fautes.append(f"budget : {t} triangles vus ({n}), plafond {PLAFOND}")
    return fautes, avis, vu, pires, ferme, pente_max


DEBOUT = ("habitant", "aubergiste", "marchand", "guerisseur", "veuve", "passeur", "veillee", "veilleur")


def dedans(poses, sol):
    """Les places debout livrées avec les modèles (habitant, marchand, veuve...) se rejoignent à pied, en 3D."""
    rates, n = [], 0
    for p in poses:
        if p.guerre:
            continue
        points = dict(p.f["points"] or {})
        if p.nom + "_interieur" in {m["nom"] for m in imp.manifeste("dernier_feu")["modeles"]}:
            points |= manifeste(p.nom + "_interieur").get("points") or {}
        buts = {k: v for k, v in points.items() if k in DEBOUT and v[2] < 1}
        if not buts:
            continue
        boites = p.boites_monde() + [b for b, _ in p.escaliers + p.appuis]
        r = math.hypot(p.emprise.a, p.emprise.b) + 12
        x0, x1, z0, z1 = p.x - r, p.x + r, p.z - r, p.z + r
        vu = cq.marcher3d(boites, sol, x0, x1, z0, z1,
                          [(x0 + 1, z0 + 1), (x1 - 1, z0 + 1), (x0 + 1, z1 - 1), (x1 - 1, z1 - 1)])
        for k, v in buts.items():
            n += 1
            x, z = bm.monde(p.x, p.z, p.lacet, v[0], -v[1])
            # Devant l'abri, la place est sur le sol, parfois un peu plus bas que le plancher.
            hauteurs = (p.y + v[2], float(sol[ij(x, z)]))
            if not any(cq.touche_point(vu, x, h, z, 2.4) for h in hauteurs):
                rates.append(f"place « {k} » pas atteinte à pied : {p.n} {p.nom}")
    return rates, n


def examiner(points, sol, danger, ferme, vu):
    """Chaque position : (nom, x, z, état, valeur proposée ou None)."""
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
            mieux = next(((x + a, z + b) for a, b in decalages(20) if not etat(x + a, z + b, 2.0)), None)  # la valeur proposée a de l'air autour
        lignes.append((nom, x, z, e or "bon", mieux))
    return lignes


# ---------------------------------------------------------------------------------------- sorties
def dessiner(plan, poses, retirees, arbres, braseros, pieces, sol, danger, meubles, juges):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(16, 16))
    ax.imshow(sol, extent=(X0, X1, Z1, Z0), cmap="copper", vmin=40, vmax=140)
    x, z = np.arange(X0, X1 + 1, 4.0), np.arange(Z0, Z1 + 1, 4.0)
    ax.contour(x, z, sol[::4, ::4], levels=range(60, 130, 4), colors="#ffffff", linewidths=0.3, alpha=0.4)
    for r in plan["rues"].values():
        a = np.array(r["axe"])
        ax.plot(a[:, 0], a[:, 1], color="#d8c7a0", lw=r["largeur"] * 0.7, solid_capstyle="round", zorder=1)
    murs = np.zeros(sol.shape, bool)
    for p in poses:
        if not p.guerre:
            service = p.lot.get("service") or p.lot.get("unique")
            ax.add_patch(plt.Polygon(p.emprise.coins(), color="#9a6fd0" if service else "#b9b3a8", zorder=3, lw=0,
                                     alpha=0.8))
        murs |= p.murs()
        for _, r in p.escaliers:
            ax.add_patch(plt.Polygon(r.coins(), color="#f0e0a0", zorder=5, lw=0))
        for r in p.degagements:
            ax.add_patch(plt.Polygon(r.coins(), color="#00d0ff", zorder=2, lw=0, alpha=0.35))
        if p.lot.get("service") or p.lot.get("unique") or p.lot.get("titre"):
            nom = p.lot.get("titre") or p.nom
            ax.text(p.x, p.z, f"{p.n} {nom}", color="w", fontsize=7.5, ha="center", zorder=8,
                    bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
        else:
            ax.text(p.x, p.z, str(p.n), color="black", fontsize=6, ha="center", zorder=8)
    ax.imshow(np.where(murs, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="bone", vmin=0, vmax=4, zorder=4)
    for lot, _ in retirees:
        ax.plot(lot["x"], lot["z"], "x", color="red", ms=10, zorder=9)
    ax.scatter([a[1] for a in arbres], [a[2] for a in arbres], s=30, c="#1f5b2a", zorder=5)
    ax.scatter([b[0] for b in braseros], [b[1] for b in braseros], s=60, c="#ff7a20", zorder=7)
    for q in pieces:
        if q[0] == "Lampe":
            ax.plot(q[1], q[3], "o", color="#ffd040", ms=5, zorder=7)
        elif q[0] == "Tronc":
            ax.plot(q[1], q[3], "s", color="#7a4a20", ms=4, zorder=7)
    for nom, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=7))
        ax.text(r.c[0], r.c[1] - 7, nom, fontsize=7, ha="center", zorder=8, bbox=dict(fc="#ffd400", lw=0, pad=1))
    for q in plan["points"]:
        if q["genre"] in ("pnj", "histoire", "arrivee"):
            ax.plot(q["x"], q["z"], "*", color="#ff4040", ms=9, zorder=9)
    for nom, x0, z0, etat, mieux in juges:
        if mieux:
            ax.plot([x0, mieux[0]], [z0, mieux[1]], "-o", color="#00ffff", ms=3, zorder=9)
    ax.set_xlim(-10080, -9280)
    ax.set_ylim(-8650, -9500)
    ax.set_aspect("equal")
    ax.set_title("Dernier-Feu, vue de dessus calculée (nord en haut). Violet : lieux ; gris : abris ; bleu : devant les "
                 "entrées ; orange : feux ; étoiles : habitants et histoire ; cyan : valeur proposée ; x : lot retiré",
                 fontsize=9)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    f.savefig(IMAGE, dpi=100, bbox_inches="tight")


def ecrire(plan, poses, retirees, arbres, braseros, pieces, sol, meubles, juges):
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}" for p in poses]
    l_poses += [f"brasero {x:.1f} {z:.1f} 0 y={y:.2f} sol=garder cle=feu_{k}" for k, (x, z, y) in enumerate(braseros, 1)]
    tout = list(pieces)
    for p in poses:
        for b, _ in p.escaliers:
            tout.append(("Marche", *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])) % 360))
        for b, genre in p.appuis:
            tout.append((genre, *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])) % 360))
        if p.nom == "dernier_feu_tour_de_guet":  # échelle droite, juste devant la plate-forme (6,1 de côté, à 38)
            x, z = bm.monde(p.x, p.z, p.lacet, 0, 7.1)
            tout.append(("Echelle", x, p.y + 20, z, 2, 40, 2, p.lacet))
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in tout]
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g}" for n, x, z, lac, e, y in arbres]
    reperes = []
    for nom, (r, lacet) in meubles.items():
        x, z = (float(v) for v in r.c)
        reperes.append((nom, x, float(sol[ij(x, z)]), z, lacet))
    for p in poses:
        s = p.lot.get("service")
        if s and p.acces:
            a = p.acces[0]
            ox, h, oz = a["porte"]
            ux, uz = a["normale"]
            reperes.append((f"porte_{s}", ox + 2 * ux, h, oz + 2 * uz, math.degrees(math.atan2(ux, uz))))
    propre = lambda n: n.replace(" ", "_").replace("'", "")
    for q in plan["points"]:
        if q["genre"] in ("pnj", "histoire", "arrivee"):
            reperes.append((propre(q["nom"]), q["x"], float(sol[ij(q["x"], q["z"])]), q["z"], 0))
    for nom, x, z, _, mieux in juges:
        x, z = mieux or (x, z)
        reperes.append(("c8_" + nom, x, float(sol[ij(x, z)]), z, 0))
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    l_axes = [" ".join(map(str, [r["largeur"], *(round(v) for q in r["axe"] for v in q)])) for r in plan["rues"].values()]
    l_ronds = []
    for poly in [plan["place"], *plan["places"].values()]:
        c = np.mean(poly, 0)
        l_ronds.append(f"{c[0]:.0f} {c[1]:.0f} {np.mean([math.dist(c, q) for q in poly]):.0f}")
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres), ("@REPERES@", l_reperes),
                   ("@AXES@", l_axes), ("@RONDS@", l_ronds)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "pieces": l_pieces, "arbres": l_arbres, "reperes": l_reperes, "ronds": l_ronds,
         "retires": [{"n": q["n"], "nom": q["nom"]} for q, _ in retirees]}, ensure_ascii=False, indent=0))
    return l_poses, l_pieces


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    sol, danger = relever()
    meubles = mobilier(services())
    rues = cq.grille_rues(plan, sol.shape)
    poses, retirees, deplacees, occupe = placer(plan, sol, danger, rues, meubles)
    braseros, pieces, omis = feux(plan, sol, danger, rues, occupe)
    arbres, total_arbres = planter(plan, sol, danger, occupe, rues)
    fautes, avis, vu, pires, ferme, pente = controler(plan, poses, retirees, arbres, braseros, pieces, sol, danger,
                                                      meubles, rues)
    rates, places = dedans(poses, sol)
    fautes += rates
    juges = examiner(recit(), sol, danger, ferme, vu)
    l_poses, l_pieces = ecrire(plan, poses, retirees, arbres, braseros, pieces, sol, meubles, juges)
    dessiner(plan, poses, retirees, arbres, braseros, pieces, sol, danger, meubles, juges)

    print(f"{len(poses)} bâtiments et pièces de guerre posés sur {len(plan['lots'])} ; {len(deplacees)} déplacés : "
          + ", ".join(f"{n} ({d:.0f})" for n, d in deplacees))
    print(f"{len(arbres)} arbres sur {total_arbres} ; {len(braseros)} feux ; lumières omises : {omis}")
    tout = [fiche(q.split()[0]) for q in l_poses]
    genres = {}
    for q in l_pieces:
        genres[q.split()[0]] = genres.get(q.split()[0], 0) + 1
    print(f"pièces : {len(l_poses)} poses, environ {sum(f['pieces'] for f in tout)} maillages, "
          f"{sum(len(f['boites']) for f in tout)} boîtes, {len(l_pieces)} pièces ajoutées {genres}")
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    print(f"rues : marche la plus forte {pente:.2f} par stud ; sol sous l'eau ou la lave : {int(danger.sum())} cases")
    print("repères de service : " + " ; ".join(f"{n} {r.c[0]:.1f} {float(sol[ij(*r.c)]):.1f} {r.c[1]:.1f}"
                                               for n, (r, _) in meubles.items()))
    for nom, x, z, etat, mieux in juges:
        print(f"  Chapitre8 {nom} ({x:.0f}, {z:.0f}) : {etat}" + (f" ; proposer {mieux}" if mieux else ""))
    fautes += [f"histoire sans valeur saine : {n}" for n, _, _, e, m in juges if e != "bon" and m is None]
    print(f"places debout des modèles atteintes : {places - len(rates)} sur {places}")
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:60]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
