"""Selvent complète : reprend le plan d'Atelier, assied chaque tente sur le terrain figé (RIEN n'est creusé ni remblayé),
ajoute cales, marches, brise-vent, lampes, feux, arbres et repères, contrôle tout, dessine la vue de dessus, écrit la pose.

    python3 tools/carte/selvent_ville.py        1 à 3 min ; demande lune, numpy, scipy, matplotlib

Sorties : docs/plans_villes/selvent/{pose.json, poser.luau}, art/preview/carte/selvent_plan.png.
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
import brechemoulin_ville as bm  # Rect, monde, rect_local, portes_de
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/selvent"
IMAGE = R / "art/preview/carte/selvent_plan.png"
GABARIT = pathlib.Path(__file__).resolve().parent / "selvent_poser.gabarit.luau"
X0, X1, Z0, Z1 = -15984, -14208, 10896, 12800  # relevé au pas de 4 ; grilles de travail au pas de 1
PLAFOND = 500_000
MAISONS_MIN = 250  # plan.json, fourchette_maisons
DOMAINES = {"mat_des_rubans": "reperes_villes", "mat_des_rubans_pied": "reperes_villes",
            "mat_des_rubans_rubans_bas": "reperes_villes", "mat_des_rubans_rubans_haut": "reperes_villes",
            "yourte_nomade_b": "aride", "tente_toile_b": "aride", "brise_vent_gauche": "ouvrages",
            "brise_vent_milieu": "ouvrages", "brise_vent_droit": "ouvrages", "cale_de_yourte": "ouvrages",
            "lanterne_bois": "mobilier_ville", "foyer_marmite": "meubles_villes", "Arbre_saule_tetard_02": "arbres_a",
            "acacia_parasol_a": "steppe_desert", "acacia_parasol_d": "steppe_desert"}
# data/ServicesVilleData.selvent (x, z) ; encombrements de data/MobilierServicesData.
SERVICES = {"coffre": (-14892.8, 11867.0), "passeur": (-15251.7, 11955.1), "poste": (-14998.6, 11308.5)}
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
CENTRE = (-15000.0, 11750.0)
MAT = (-15016.0, 11800.0)
# Manifeste ouvrages, `couleurs_clans` : voisins toujours différents.
TEINTES = {"brique": (165, 67, 47), "ocre": (201, 139, 74), "safran": (217, 164, 59), "indigo": (53, 80, 122),
           "olive": (111, 122, 58), "turquoise": (76, 140, 138), "prune": (110, 63, 92)}
CLANS = {"Clan de la Corne": "prune", "Clan du Lait": "ocre", "Clan des Poulains": "safran",
         "Clan des Tisserandes": "brique", "Clan du Milan": "indigo", "Clan des Roues": "brique",
         "Clan du Sel": "safran", "Clan des Longues-Nattes": "olive", "Clan du Loup maigre": "indigo",
         "Clan des Bergers": "ocre", "Clan de l'Herbe": "olive", "Clan des Archers montés": "turquoise",
         "Clan du Tambour": "prune", "Clan des Arrivants": "ocre"}


# La piste du cheval traverse la rivière d'Ocre (100 studs de nage) : la même piste, gardée sur la rive de la ville.
RIVE = {"traces_2": (-15390, 12190), "traces_3": (-15365, 12320), "herbe_haute": (-15340, 12440),
        "monture_sauvage": (-15325, 12458)}


def domaine_de(nom):
    return DOMAINES.get(nom, "selvent")


# ---------------------------------------------------------------------------------------- terrain
def relever():
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--",
                        *map(str, (X0, X1, Z0, Z1, f))], check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    h = np.array(r["hauteurs"], float).reshape(r["d"], r["w"]) / 10
    e = np.array(r["eaux"], float).reshape(r["d"], r["w"]) / 10
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    cases = [(z - Z0) / 4 - 0.5, (x - X0) / 4 - 0.5]
    sol = ndi.map_coordinates(h, cases, order=1, mode="nearest").astype(np.float32)
    eau = ndi.map_coordinates((e > h).astype(float), cases, order=1, mode="nearest") > 0.5
    return sol, eau


def ij(x, z):
    return (np.clip(np.rint(np.asarray(z) - Z0).astype(int), 0, Z1 - Z0),
            np.clip(np.rint(np.asarray(x) - X0).astype(int), 0, X1 - X0))


def cases_rect(r, marge=0.0):
    """Indices (j, i) des cases de 1 stud couvertes par un rectangle tourné."""
    rayon = math.hypot(r.a, r.b) + marge + 1
    xs = np.arange(math.floor(r.c[0] - rayon), math.ceil(r.c[0] + rayon) + 1)
    zs = np.arange(math.floor(r.c[1] - rayon), math.ceil(r.c[1] + rayon) + 1)
    x, z = np.meshgrid(xs, zs)
    dx, dz = x - r.c[0], z - r.c[1]
    d = (np.abs(dx * r.u[0] + dz * r.u[1]) <= r.a + marge) & (np.abs(dx * r.v[0] + dz * r.v[1]) <= r.b + marge)
    return ij(x[d], z[d])


# ---------------------------------------------------------------------------------------- modèles
FICHES = {}


def tourner(lacet):
    c, s = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rect_boite(x, z, lacet, boite):
    c, t, rot = boite[0], boite[1], boite[2]
    ux, uz = rot[0, 0], rot[2, 0]
    n = math.hypot(ux, uz)
    ux, uz = (ux / n, uz / n) if n > 0.2 else (1.0, 0.0)
    a = sum(abs(rot[0, k] * ux + rot[2, k] * uz) * t[k] / 2 for k in range(3))
    b = sum(abs(-rot[0, k] * uz + rot[2, k] * ux) * t[k] / 2 for k in range(3))
    wx, wz = bm.monde(x, z, lacet, c[0], c[2])
    vx, vz = bm.monde(0, 0, lacet, ux, uz)
    return bm.Rect(wx, wz, vx, vz, a, b)


def fiche(nom):
    if nom in FICHES:
        return FICHES[nom]
    d = domaine_de(nom)
    tous = {x["nom"]: x for x in imp.manifeste(d)["modeles"]}
    m = tous[nom]
    dedans = [tous[nom + "_interieur"]] if nom + "_interieur" in tous else []
    pieces = imp.pieces_glb(imp.CARTE / d / m["fichier"])[0]
    mn = np.min([p["centre"] - p["taille"] / 2 for p in pieces.values()], 0)
    mx = np.max([p["centre"] + p["taille"] / 2 for p in pieces.values()], 0)
    tris = [sum(p["triangles"] for p in pieces.values()), 0, 0]
    for k, suffixe in enumerate(("_LOD1", "_LOD2"), 1):
        f = imp.CARTE / d / m["fichier"].replace(".glb", suffixe + ".glb")
        tris[k] = (sum(p["triangles"] for p in imp.pieces_glb(f)[0].values()) if f.exists()
                   else round(tris[0] * (0.3 if k == 1 else 0.05)))
    boites = [b for x in [m, *dedans] for b in imp.boites(d, x)]
    if not boites and d == "aride":  # pas de collisions livrées : la toile entière compte comme mur
        boites = [(np.array([0.0, 3.0, 0.0]), np.array([(mx - mn)[0] * 0.7, 6.0, (mx - mn)[2] * 0.7]), np.eye(3),
                   "bloc")]
    portes = []
    for q in bm.portes_de(m):
        p = q.get("position")
        if p and p[2] < 3:
            a = math.radians(q.get("rot_z", 0))
            portes.append((p[0], -p[1], math.sin(a), math.cos(a), p[2]))
    murs = [b for b in boites if b[3] == "bloc" and b[0][1] + (np.abs(b[2]) @ (b[1] / 2))[1] > 1.5
            and b[0][1] - (np.abs(b[2]) @ (b[1] / 2))[1] < 5]
    interieur = sum(sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / x["fichier"])[0].values()) for x in dedans)
    FICHES[nom] = {"emprise": (float(mn[0]), float(mx[0]), float(mn[2]), float(mx[2])), "bas": float(mn[1]),
                   "boites": boites, "murs": murs, "portes": portes, "tris": tris, "dedans": interieur,
                   "pieces": len(pieces), "points": m.get("points") or {}}
    return FICHES[nom]


class Pose:
    def __init__(self, nom, x, z, lacet, cle, lot=None):
        self.nom, self.x, self.z, self.lacet, self.cle, self.lot = nom, float(x), float(z), lacet % 360, cle, lot or {}
        self.f = fiche(nom)
        self.emprise = bm.rect_local(self.x, self.z, self.lacet, *self.f["emprise"])
        self.murs = [rect_boite(self.x, self.z, self.lacet, b) for b in self.f["murs"]]
        self.y, self.teinte = 0.0, None
        self.devant, self.portes, self.marches, self.cales = [], [], [], []

    def monde(self, lx, lz):
        return bm.monde(self.x, self.z, self.lacet, lx, lz)

    def direction(self, lx, lz):
        return bm.monde(0, 0, self.lacet, lx, lz)


def bloc(cx, cy, cz, sx, sy, sz, lacet):
    return ("Marche", cx, cy, cz, sx, sy, sz, lacet)


def acces(p, sol):
    """Couloir libre devant chaque porte (4 x 8), marches de bois si le sol est plus bas que le seuil. Renvoie un motif
    de refus, ou None. Un abri ouvert s'aborde par sa façade."""
    p.portes, p.devant, p.marches = [], [], []
    a, b, c, d = p.f["emprise"]
    portes = p.f["portes"] or [((a + b) / 2, d - 1.0, 0.0, 1.0, 0.0)]
    for px, pz, nx, nz, h in portes:
        ox, oz = p.monde(px, pz)
        ux, uz = p.direction(nx, nz)
        seuil = p.y + h
        lacet = math.degrees(math.atan2(ux, uz))
        # Bord du plancher devant la porte : là où s'arrêtent les marches livrées (environ 1,5 stud).
        x, z = ox + 1.5 * ux, oz + 1.5 * uz
        haut, k = seuil, 0
        while haut - float(sol[ij(x + (1.2 * k + 0.6) * ux, z + (1.2 * k + 0.6) * uz)]) > 1.2 and k < 10:
            k += 1
            haut -= 1.0
            cx, cz = x + (1.2 * k - 0.6) * ux, z + (1.2 * k - 0.6) * uz
            larg = bm.Rect(cx, cz, uz, -ux, 3.0, 0.65)
            bas = float(sol[cases_rect(larg)].min()) - 0.5
            p.marches.append((bloc(cx, (haut + bas) / 2, cz, 6.0, haut - bas, 1.3, lacet), larg))
        if k >= 10:
            return "porte trop haute"
        for dist in (2.0, 4.0, 6.0, 8.0):
            if float(sol[ij(ox + dist * ux, oz + dist * uz)]) > seuil + 1.25:
                return "le terrain bouche la porte"
        p.portes.append(bm.Rect(ox + 4.5 * ux, oz + 4.5 * uz, uz, -ux, 2.0, 4.0))
        loin = max(9.0, 1.2 * k + 5)
        p.devant.append((ox + loin * ux, oz + loin * uz))
    return None


def caler(p, sol):
    """Cales de bois sous les bords où le terrain descend plus bas que le pied du modèle (jamais de pierre)."""
    p.cales = []
    pied = max(p.f["bas"], -3.0)
    pied = min(pied, -0.2)
    a, b, c, d = p.f["emprise"]
    mx, mz, ra, rb = (a + b) / 2, (c + d) / 2, (b - a) / 2, (d - c) / 2
    trous = []
    bords = [(lx, lz) for lx in (-1, -0.5, 0, 0.5, 1) for lz in (-1, -0.5, 0, 0.5, 1) if max(abs(lx), abs(lz)) == 1]
    for lx, lz in bords:
        x, z = p.monde(mx + lx * (ra - 1), mz + lz * (rb - 1))
        g = float(sol[ij(x, z)])
        if p.y + pied > g + 0.8 and not any(r.touche(bm.Rect(x, z, 1, 0, 3, 3)) for r in p.portes):
            ux, uz = p.direction(lx, lz)
            cx, cz = p.monde(mx + lx * (ra - 3), mz + lz * (rb - 3))
            # Dessus de la cale à 3 : sous le pied du modèle ; ses propres pieds descendent à -3.
            trous.append((cx, cz, round(p.y + pied - 2.9, 2), round(math.degrees(math.atan2(ux, uz)), 1) % 360, g))
    for c in sorted(trous, key=lambda c: c[4]):  # les plus bas d'abord, quatre au plus, sans se toucher
        if len(p.cales) < 4 and all(math.dist(c[:2], o[:2]) > 7 for o in p.cales):
            p.cales.append(c)


# ---------------------------------------------------------------------------------------- pose
def mobilier():
    r = {}
    for nom, (x, z) in SERVICES.items():
        lacet = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        r[nom] = (bm.rect_local(x, z, lacet, *EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, 10, 0)
            r["marche"] = (bm.rect_local(mx, mz, lacet, *EMPLACE["marche"]), lacet)
    return r


def grille_rues(plan, forme, retrait):
    """Cases que les murs et les troncs laissent libres : cœur des rues."""
    g = np.zeros(forme, bool)
    for r in plan["rues"].values():
        demi = max(r["largeur"] / 2 - retrait, 3.0)
        for a, b in zip(r["axe"], r["axe"][1:]):
            a, b = np.array(a, float), np.array(b, float)
            u = b - a
            L = np.linalg.norm(u)
            if L > 0.1:
                u /= L
                g[cases_rect(bm.Rect(*((a + b) / 2), u[0], u[1], L / 2 + 0.5, demi))] = True
    return g


def histoire():
    """Positions de src/server/histoire/Chapitre4.lua : {id: (x, z)} des points et des personnages."""
    t = (R / "src/server/histoire/Chapitre4.lua").read_text(encoding="utf-8")
    points = {m[0]: (float(m[1]), float(m[2])) for m in
              re.findall(r'(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),', t)}
    gens = {m[0]: (float(m[1]), float(m[2])) for m in
            re.findall(r'person\(\s*"(\w+)",\s*"[^"]*",\s*"[^"]*",\s*(-?[\d.]+),\s*(-?[\d.]+),', t)}
    return points, gens


def dans_ville(x, z):
    return X0 + 20 < x < X1 - 20 and Z0 + 20 < z < Z1 - 20


def reserves(plan):
    """Ce qu'aucun mur ne doit couvrir : histoire, personnages, services."""
    points, gens = histoire()
    r = {n: q for n, q in (points | gens).items() if dans_ville(*q) and n not in RIVE}
    r |= {q["nom"]: (q["x"], q["z"]) for q in plan["points"] if q["genre"] == "pnj"}
    r |= RIVE
    return r


def placer(plan, sol, eau, rues, meubles):
    occupe = np.zeros(sol.shape, bool)
    for r, _ in meubles.values():
        occupe[cases_rect(r, 2)] = True
    gardes = np.zeros(sol.shape, bool)  # points réservés : seuls les murs les refusent
    for x, z in reserves(plan).values():
        gardes[cases_rect(bm.Rect(x, z, 1, 0, 2, 2))] = True
    poses, retirees, deplacees = [], [], []
    lots = sorted(plan["lots"], key=lambda q: (not q.get("sur_rue"), not q.get("service"), not q.get("unique"), q["n"]))
    offsets = sorted(((dx, dz) for dx in range(-40, 41, 2) for dz in range(-40, 41, 2) if dx * dx + dz * dz <= 1600),
                     key=lambda o: (o[0] ** 2 + o[1] ** 2, o))
    for lot in lots:
        rayon = 40 if lot.get("service") or lot.get("unique") else 22
        motifs, trouve = {}, None
        lacet = lot["lacet"] + (180 if lot.get("avant_modele") == "-z" else 0)
        for dx, dz in offsets:
            if dx * dx + dz * dz > rayon * rayon:
                break
            p = Pose(lot["nom"], lot["x"] + dx, lot["z"] + dz, lacet, f"lot_{lot['n']}", lot)
            j, i = cases_rect(p.emprise)
            motif = None
            if occupe[j, i].any():
                motif = "chevauche"
            elif eau[cases_rect(p.emprise, 4)].any():
                motif = "eau"
            elif any(gardes[cases_rect(m, 1)].any() for m in p.murs):
                motif = "sur un point de l'histoire ou un personnage"
            elif not lot.get("sur_rue") and any(rues[cases_rect(m)].any() for m in p.murs):
                motif = "sur une rue"
            elif any(math.dist((o.x, o.z), (p.x, p.z)) < 110 and p.emprise.touche(o.emprise) for o in poses):
                motif = "chevauche"
            else:
                p.y = round(float(sol[j, i].max()) + 0.1, 2)
                motif = acces(p, sol)
                if not motif:
                    couloirs = p.portes + [r for _, r in p.marches]
                    if any(occupe[cases_rect(r)].any() for r in couloirs):
                        motif = "porte contre un voisin"
                    elif not lot.get("sur_rue") and any(rues[cases_rect(r)].any() for _, r in p.marches):
                        motif = "marches sur une rue"
                    elif any(eau[cases_rect(r)].any() for r in couloirs):
                        motif = "eau"
            if not motif:
                trouve = p
                break
            motifs[motif] = motifs.get(motif, 0) + 1
        if not trouve:
            retirees.append((lot, motifs))
            continue
        occupe[cases_rect(trouve.emprise, 0.5)] = True
        for r in trouve.portes + [r for _, r in trouve.marches]:
            occupe[cases_rect(r)] = True
        if (trouve.x, trouve.z) != (lot["x"], lot["z"]):
            deplacees.append((lot["n"], math.dist((trouve.x, trouve.z), (lot["x"], lot["z"]))))
        caler(trouve, sol)
        clan, d = min(((n, math.dist((trouve.x, trouve.z), np.mean(q, 0))) for n, q in plan["places"].items()),
                      key=lambda t: t[1])
        if d < 110:
            trouve.teinte = CLANS[clan]
        poses.append(trouve)
    poses.sort(key=lambda p: p.lot["n"])
    return poses, retirees, deplacees, occupe, gardes


def libre(occupe, gardes, eau, rues, r, marge=0.0):
    j, i = cases_rect(r, marge)
    return not (occupe[j, i].any() or gardes[j, i].any() or eau[j, i].any() or (rues is not None and rues[j, i].any()))


def pres(sol, eau, occupe, gardes, rues, x, z, a, b, portee=16):
    """La place libre la plus proche de (x, z) pour un petit objet, ou None."""
    for dx, dz in sorted(((dx, dz) for dx in range(-portee, portee + 1, 2) for dz in range(-portee, portee + 1, 2)),
                         key=lambda o: (o[0] ** 2 + o[1] ** 2, o)):
        r = bm.Rect(x + dx, z + dz, 1, 0, a, b)
        if libre(occupe, gardes, eau, rues, r, 0.5):
            return x + dx, z + dz, r
    return None


def decor(plan, sol, eau, rues, occupe, gardes):
    """Mât, feux de clan, brise-vent, lampes. Renvoie (poses, omis)."""
    objets, omis = [], []

    def poser(nom, x, z, lacet, cle, y=None, teinte=None, marque=True):
        p = Pose(nom, x, z, lacet, cle)
        p.y = round(float(sol[cases_rect(p.emprise)].mean() if y is None else y), 2)
        p.teinte = teinte
        objets.append(p)
        if marque:
            for m in p.murs:
                occupe[cases_rect(m)] = True
        return p

    feux = [q for q in plan["points"] if q["nom"] == "feu de clan"]
    for k, q in enumerate(feux, 1):
        t = pres(sol, eau, occupe, gardes, rues, q["x"], q["z"], 3, 3, 24)
        if not t:
            omis.append(f"feu {k}")
            continue
        x, z, _ = t
        poser("foyer_marmite", x, z, 0, f"feu_{k}", y=float(sol[ij(x, z)]))
        clan = min(plan["places"], key=lambda n: math.dist((x, z), np.mean(plan["places"][n], 0)))
        # Brise-vent à l'ouest (-x), concave vers le feu ; rayon livré 45, rapproché ou tourné tant qu'un voisin gêne.
        meilleur = []
        for ecart, rayon in ((e, r) for e in (0, -20, 20, -35, 35) for r in (34, 30, 38, 26, 42, 45)):
            face = 90 + ecart
            ux, uz = bm.monde(0, 0, face, 0, 1)
            cx, cz = x - rayon * ux, z - rayon * uz
            essai = []
            for nom, dx, dy, rot in (("brise_vent_milieu", 0, 0, 0), ("brise_vent_gauche", -20.25, -4.81, 26.74),
                                     ("brise_vent_droit", 20.25, -4.81, -26.74)):
                # Repère Blender du milieu (x, y), feu vers -Y : x local = x, z local = -y.
                bx, bz = bm.monde(cx, cz, face, dx, -dy)
                p = Pose(nom, bx, bz, face + rot, f"brise_{k}_{nom.split('_')[-1]}")
                if all(libre(occupe, gardes, eau, rues, m, 1.0) for m in p.murs):
                    essai.append((nom, bx, bz, face + rot, p.cle))
            if len(essai) > len(meilleur):
                meilleur = essai
            if len(essai) == 3:
                break
        if len(meilleur) < 3:
            omis.append(f"brise-vent du feu {k} : {3 - len(meilleur)} panneau(x) sur 3")
        for nom, bx, bz, lacet, cle in meilleur:
            poser(nom, bx, bz, lacet, cle, y=float(sol[ij(bx, bz)]), teinte=CLANS[clan])
    for k, q in enumerate((q for q in plan["points"] if q["nom"] == "lanterne_rue"), 1):
        t = pres(sol, eau, occupe, gardes, rues, q["x"], q["z"], 1.3, 2.4, 12)
        if not t:
            omis.append(f"lampe {k}")
            continue
        x, z, r = t
        poser("lanterne_bois", x, z, 0, f"lampe_{k}", y=float(sol[ij(x, z)]), marque=False)
        occupe[cases_rect(r)] = True
    return objets, omis


def planter(plan, sol, eau, occupe, gardes, rues):
    arbres, total = [], 0
    for nom, liste in plan["arbres"].items():
        for x, z, lacet, ech in liste:
            total += 1
            r = bm.Rect(x, z, 1, 0, 2.5 * ech, 2.5 * ech)
            if not libre(occupe, gardes, eau, rues, r, 1):
                continue
            j, i = cases_rect(r, 1)
            arbres.append((nom, float(x), float(z), lacet, ech, round(float(sol[j, i].min()) - 0.3, 1)))
    return arbres, total


# ---------------------------------------------------------------------------------------- contrôles
def marcher(sol, eau, batis, arbres, meubles, depart):
    """Cases de 1 stud atteintes à pied depuis `depart` (rayon du joueur 1, marche de 1,2 au plus)."""
    ferme = eau.copy()

    def fermer(r):
        ferme[cases_rect(r, 0.8)] = True

    for p in batis:
        for m in p.murs:
            fermer(m)
    for r, _ in meubles.values():
        fermer(r)
    for a in arbres:
        fermer(bm.Rect(a[1], a[2], 1, 0, 1.2 * a[4], 1.2 * a[4]))
    nz, nx = sol.shape
    ok = (~ferme).ravel().tolist()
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
    j, i = ij(x, z)
    return bool(vu[max(j - rayon, 0):j + rayon + 1, max(i - rayon, 0):i + rayon + 1].any())


def vus(objets, arbres, oeil, cap):
    """Triangles vus d'un point : cône de 108°, entier sous 150 studs, LOD1 sous 350, LOD2 sous 768."""
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    liste = [(p.x, p.z, math.hypot(p.emprise.a, p.emprise.b), p.f["tris"], p.f["dedans"]) for p in objets]
    liste += [(a[1], a[2], 8 * a[4], fiche(a[0])["tris"], 0) for a in arbres]
    liste += [(c[0], c[1], 6, fiche("cale_de_yourte")["tris"], 0) for p in objets for c in p.cales]
    for x, z, r, tris, dedans in liste:
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > 768 or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += tris[0 if d < 150 else 1 if d < 350 else 2] + (dedans if d < 80 else 0)
    return total


VUES = {"arrivée, Route des Caravanes": (-15045, 11082), "Rond du Serment": (-14950, 11815),
        "Longue File ouest": (-15190, 11737), "colline de la Khane": (-14660, 11500), "haras": (-15255, 11955)}
PORTEURS = ("foyer_marmite", "lanterne_bois")  # petits : jamais sur le chemin


def controler(plan, poses, retirees, objets, arbres, sol, eau, meubles, rues):
    fautes, avis = [], []
    if len(poses) < MAISONS_MIN:
        fautes.append(f"{len(poses)} bâtiments, {MAISONS_MIN} au moins")
    for lot, motifs in retirees:
        if lot.get("service") or lot.get("unique"):
            fautes.append(f"service ou lieu sans place : {lot['nom']} {motifs}")
    tout = poses + objets
    for k, p in enumerate(tout):
        for o in tout[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) > 110 or p.nom[:9] == o.nom[:9] == "brise_ven":
                continue
            if any(m.touche(n, -0.2) for m in p.murs for n in o.murs):
                fautes.append(f"se traversent : {p.cle} {p.nom} / {o.cle} {o.nom}")
            elif p in poses and o in poses and p.emprise.touche(o.emprise, -1.0):
                fautes.append(f"débords mêlés : {p.cle} {p.nom} / {o.cle} {o.nom}")
    reserve = reserves(plan)
    for p in tout:
        if eau[cases_rect(p.emprise)].any():
            fautes.append(f"dans l'eau : {p.cle} {p.nom}")
        for nom, (x, z) in reserve.items():
            if any(m.touche(bm.Rect(x, z, 1, 0, 1, 1)) for m in p.murs):
                fautes.append(f"{nom} dans un mur de {p.cle} {p.nom}")
        for nom, (r, _) in meubles.items():
            if any(r.touche(m) for m in p.murs):
                fautes.append(f"meuble {nom} dans un mur de {p.cle}")
    for p in poses:
        j, i = cases_rect(p.emprise)
        if (sol[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.cle} {p.nom}")
        # Rien ne flotte : pied du modèle ou cale jusqu'au sol (jeu d'un stud).
        trou = p.y + max(p.f["bas"], -3.0) - float(sol[j, i].min())
        if trou > 1.0 and not p.cales:
            avis.append(f"bord à {trou:.1f} du sol sans cale : {p.cle} {p.nom}")
        for porte in p.portes:
            for o in tout:
                if o is not p and math.dist((p.x, p.z), (o.x, o.z)) < 90 and any(porte.touche(m) for m in o.murs):
                    fautes.append(f"porte bouchée : {p.cle} {p.nom} par {o.cle} {o.nom}")
            for a in arbres:
                if porte.touche(bm.Rect(a[1], a[2], 1, 0, 1.2 * a[4], 1.2 * a[4])):
                    fautes.append(f"porte bouchée : {p.cle} par un arbre")
    # Rues : jamais dans l'eau hors piste ; pas de marche de plus de 1,2 d'un stud au suivant.
    for n, r in plan["rues"].items():
        pts = [np.array(r["axe"][0], float)]
        for a, b in zip(r["axe"], r["axe"][1:]):
            a, b = np.array(a, float), np.array(b, float)
            k = max(1, int(math.ceil(np.linalg.norm(b - a))))
            pts += [a + (b - a) * q / k for q in range(1, k + 1)]
        pts = np.array([q for q in pts if dans_ville(*q)])
        j, i = ij(pts[:, 0], pts[:, 1])
        pente = np.abs(np.diff(sol[j, i])).max()
        if pente > 1.2:
            fautes.append(f"rue trop raide : {n} ({pente:.1f})")
        if eau[j, i].sum() > 0 and n != "Chemin de l'Eau":
            fautes.append(f"rue dans l'eau : {n}")
    # Chemins à pied entre tous les lieux.
    murs = [p for p in tout if p.nom not in PORTEURS]
    vu = marcher(sol, eau, murs, arbres, meubles, (-15045, 11082))
    for p in poses:
        if p.nom != "mat_des_rubans" and not any(proche(vu, *d) for d in p.devant):
            fautes.append(f"pas accessible à pied : {p.cle} {p.nom}")
    for nom, (x, z) in reserve.items():
        if not proche(vu, x, z, 5):
            fautes.append(f"pas accessible à pied : {nom} ({x:.0f}, {z:.0f})")
    for nom, (r, lacet) in meubles.items():
        if not proche(vu, *r.c, 9):
            fautes.append(f"repère pas atteint à pied : {nom}")
    pires = {n: max(vus(tout, arbres, o, c) for c in range(0, 360, 45)) for n, o in VUES.items()}
    for n, t in pires.items():
        if t > PLAFOND:
            avis.append(f"triangles vus ({n}) : {t}, au-dessus de {PLAFOND}")
    return fautes, avis, vu, pires


def examiner_histoire(poses, objets, arbres, sol, eau, vu):
    """État de chaque position du chapitre 4 : (id, x, z, état, valeur proposée, état de la valeur proposée)."""
    points, gens = histoire()
    par_nom = {p.nom: p for p in poses}
    forge, puits = par_nom.get("forge_de_la_khane"), par_nom.get("puits_a_sec")
    tout = poses + objets

    def etat(x, z):
        r = []
        if eau[ij(x, z)]:
            r.append("dans l'eau")
        pt = bm.Rect(x, z, 1, 0, 1, 1)
        mur = next((p for p in tout if any(m.touche(pt) for m in p.murs)), None)
        if mur:
            r.append(f"dans un mur de {mur.nom}")
        if any(math.hypot(x - a[1], z - a[2]) < 2 * a[4] for a in arbres):
            r.append("dans un tronc")
        if not proche(vu, x, z, 4):
            r.append("pas atteint à pied")
        return ", ".join(r)

    def voisin(x, z):
        """La place saine la plus proche de (x, z)."""
        for dx, dz in sorted(((a, b) for a in range(-16, 17) for b in range(-16, 17)),
                             key=lambda o: (o[0] ** 2 + o[1] ** 2, o)):
            if not etat(round(x + dx), round(z + dz)):
                return round(x + dx), round(z + dz)
        return None

    # Décors livrés avec les modèles. Repère Blender (x, y) -> local Roblox (x, -y).
    decors = {}
    if forge:
        for n, (x, y) in {"voile_du_feu_1": (-14.0, 4.0), "voile_du_feu_2": (-6.0, 2.0),
                          "voile_du_feu_3": (4.0, 5.0), "enclume_du_vent": (-3.6, -6.6)}.items():
            decors[n] = forge.monde(x, -y)
    if puits:
        decors["puits_de_selvent"] = puits.monde(-7.6, -2.4)
    lignes = []
    for n, (x, z) in (points | gens).items():
        if not dans_ville(x, z):
            lignes.append((n, x, z, "autre lieu que Selvent, non contrôlé ici", None, ""))
            continue
        e, mieux = etat(x, z), None
        if n in RIVE:
            mieux = RIVE[n]
        elif n in decors and math.dist((x, z), decors[n]) > 12:
            e = ", ".join(filter(None, [e, f"à {math.dist((x, z), decors[n]):.0f} studs de son décor"]))
            mieux = voisin(*decors[n])
        elif e:
            mieux = voisin(x, z)
        lignes.append((n, x, z, e or "bon", mieux, etat(*mieux) if mieux else ""))
    return lignes


# ---------------------------------------------------------------------------------------- sorties
def dessiner(plan, poses, retirees, objets, arbres, sol, eau, meubles, recit):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(16, 20))
    ax.imshow(sol, extent=(X0, X1, Z1, Z0), cmap="YlOrBr", vmin=0, vmax=140)
    ax.imshow(np.where(eau, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="Blues", vmin=0, vmax=1.5)
    for r in plan["rues"].values():
        a = np.array(r["axe"])
        ax.plot(a[:, 0], a[:, 1], color="#a58a5c", lw=r["largeur"] * 0.45, solid_capstyle="round", zorder=1)
    piste = next(z for z in plan["zones"] if z["genre"] == "piste")
    ax.add_patch(plt.Polygon(piste["forme"], color="#c0392b", alpha=0.15, lw=0))
    ax.add_patch(plt.Polygon(plan["place"], color="#8d7a52", alpha=0.4, lw=0))
    for p in poses + objets:
        if p.nom == "lanterne_bois":
            ax.plot(p.x, p.z, ".", color="#ffcc33", ms=5, zorder=6)
            continue
        if p.nom == "foyer_marmite":
            ax.plot(p.x, p.z, "*", color="#ff5500", ms=9, zorder=6)
            continue
        if p.nom.startswith("brise"):
            for m in p.murs:
                ax.add_patch(plt.Polygon(m.coins(), color="#333333", zorder=5, lw=0))
            continue
        service = p.lot.get("service") or p.lot.get("unique")
        couleur = "#5b2d86" if service else np.array(TEINTES.get(p.teinte, (130, 120, 105))) / 255
        ax.add_patch(plt.Polygon(p.emprise.coins(), color=couleur, alpha=0.75, zorder=3, lw=0))
        for m in p.murs:
            ax.add_patch(plt.Polygon(m.coins(), color="#1d120c", zorder=4, lw=0))
        for r in p.portes:
            ax.add_patch(plt.Polygon(r.coins(), color="#00d0ff", zorder=5, lw=0, alpha=0.6))
        for x, z, *_ in p.cales:
            ax.plot(x, z, "s", color="#6b4a1f", ms=2.5, zorder=6)
        if service:
            ax.text(p.x, p.z, p.nom.replace("selvent_", "").replace("_", " "), color="w", fontsize=8, ha="center",
                    zorder=9, bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    for lot, _ in retirees:
        ax.plot(lot["x"], lot["z"], "x", color="red", ms=8, zorder=7)
    ax.scatter([a[1] for a in arbres], [a[2] for a in arbres], s=18, c="#2f6b2f", zorder=6)
    for n, x, z, _, mieux, _ in recit:
        if dans_ville(x, z):
            x, z = mieux or (x, z)  # la valeur proposée, quand il y en a une
            ax.plot(x, z, "o", color="red", ms=4, zorder=8)
            ax.text(x + 4, z, n, fontsize=6, color="#800000", zorder=9)
    for nom, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=8))
    ax.plot(-15045, 11082, "*", color="yellow", ms=16, mec="black", zorder=9)
    ax.set_xlim(-15960, -14560)
    ax.set_ylim(12420, 11040)
    ax.set_aspect("equal")
    ax.set_title("Selvent, vue de dessus calculée (z croît vers le bas). Violet : lieux ; couleurs : clans ; bleu : "
                 "devant les portes ; rouge : histoire ; x : lot retiré", fontsize=10)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    f.savefig(IMAGE, dpi=100, bbox_inches="tight")


def n2(v):
    return f"{float(v):.2f}".rstrip("0").rstrip(".")


def ecrire(plan, poses, retirees, objets, arbres, sol, meubles, recit):
    l_poses, l_teintes = [], []
    for p in poses + objets:
        l_poses.append(f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}")
        if p.teinte:
            l_teintes.append(" ".join([p.cle, *map(str, TEINTES[p.teinte])]))
    # Le mât se pose avec son pied et ses deux jeux de rubans, au même point.
    mat = next(p for p in poses if p.nom == "mat_des_rubans")
    for nom in ("mat_des_rubans_pied", "mat_des_rubans_rubans_bas", "mat_des_rubans_rubans_haut"):
        l_poses.append(f"{nom} {mat.x:.1f} {mat.z:.1f} {mat.lacet:g} y={mat.y:.2f} sol=garder cle={nom}")
    for p in poses:
        for k, (x, z, y, lacet, _) in enumerate(p.cales, 1):
            l_poses.append(f"cale_de_yourte {x:.1f} {z:.1f} {lacet:g} y={y:.2f} sol=garder cle={p.cle}_cale{k}")
    l_pieces = [" ".join([b[0], *map(n2, b[1:])]) for p in poses for b, _ in p.marches]
    # Échelle de la tour pliante (manifeste : bas, haut, largeur 2,5).
    for p in poses:
        if p.nom == "tour_de_guet_pliante":
            x, z = p.monde(0, 5.3)
            l_pieces.append(" ".join(["Echelle", *map(n2, (x, p.y + 25.5, z, 2, 40, 2, p.lacet))]))
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g}" for n, x, z, lac, e, y in arbres]
    reperes = []
    for nom, (r, lacet) in meubles.items():
        x, z = (float(v) for v in r.c)
        reperes.append((nom, x, z, lacet))
    for p in poses:
        s = p.lot.get("service")
        if s and p.devant:
            reperes.append((f"porte_{s}", *p.devant[0], p.lacet))
    for q in plan["points"]:
        if q["genre"] in ("pnj", "arrivee"):
            reperes.append((q["nom"].replace(" ", "_").replace("'", ""), q["x"], q["z"], 0))
    for n, x, z, _, mieux, _ in recit:
        if dans_ville(x, z):
            reperes.append(("c4_" + n, *(mieux or (x, z)), 0))
    l_reperes = [f"{n} {n2(x)} {n2(sol[ij(x, z)])} {n2(z)} {n2(a)}" for n, x, z, a in reperes]
    axes = [[r["largeur"], *(round(float(v)) for q in r["axe"] for v in q)] for r in plan["rues"].values()]
    l_axes = [" ".join(map(str, a)) for a in axes]
    c = np.mean(plan["place"], 0)
    rayon = float(np.mean([math.dist(c, q) for q in plan["place"]]))
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@TEINTES@", l_teintes), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres),
                   ("@REPERES@", l_reperes), ("@AXES@", l_axes),
                   ("@ROND@", [f"{c[0]:.0f} {c[1]:.0f} {rayon:.0f}"])):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "teintes": l_teintes, "pieces": l_pieces, "arbres": l_arbres, "reperes": l_reperes,
         "retires": [{"n": q["n"], "nom": q["nom"]} for q, _ in retirees]}, ensure_ascii=False, indent=0))
    return l_poses, l_pieces


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    sol, eau = relever()
    meubles = mobilier()
    rues = grille_rues(plan, sol.shape, 4.0)
    poses, retirees, deplacees, occupe, gardes = placer(plan, sol, eau, rues, meubles)
    objets, omis = decor(plan, sol, eau, grille_rues(plan, sol.shape, 3.0), occupe, gardes)
    arbres, total_arbres = planter(plan, sol, eau, occupe, gardes, rues)
    fautes, avis, vu, pires = controler(plan, poses, retirees, objets, arbres, sol, eau, meubles, rues)
    recit = examiner_histoire(poses, objets, arbres, sol, eau, vu)
    l_poses, l_pieces = ecrire(plan, poses, retirees, objets, arbres, sol, meubles, recit)
    dessiner(plan, poses, retirees, objets, arbres, sol, eau, meubles, recit)

    print(f"{len(poses)} bâtiments posés sur {len(plan['lots'])} ; {len(deplacees)} déplacés "
          f"(au plus {max((d for _, d in deplacees), default=0):.0f} studs)")
    for lot, motifs in retirees:
        print(f"  retiré : {lot['n']} {lot['nom']} {motifs}")
    compte = {}
    for p in objets:
        compte[p.nom] = compte.get(p.nom, 0) + 1
    print(f"décor : {compte} ; cales {sum(len(p.cales) for p in poses)} ; marches "
          f"{sum(len(p.marches) for p in poses)} ; {len(arbres)} arbres sur {total_arbres}")
    for x in omis:
        print("  omis :", x)
    tout = [fiche(q.split()[0]) for q in l_poses]
    print(f"{len(l_poses)} poses ; environ {sum(f['pieces'] for f in tout)} maillages, "
          f"{sum(len(f['boites']) for f in tout)} boîtes, {len(l_pieces)} pièces ajoutées, {len(arbres)} arbres")
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    print("histoire du chapitre 4 :")
    for n, x, z, etat, mieux, apres in recit:
        print(f"  {n} ({x:.0f}, {z:.0f}) : {etat}" + (f" ; proposer {mieux} -> {apres or 'bon'}" if mieux else ""))
    fautes += [f"histoire, valeur proposée mauvaise : {n} {apres}" for n, _, _, _, _, apres in recit if apres]
    fautes += [f"histoire sans valeur saine : {n}" for n, _, _, e, m, _ in recit
               if m is None and e not in ("bon",) and not e.startswith("autre lieu")]
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis[:25]))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:60]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
