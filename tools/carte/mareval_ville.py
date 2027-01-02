"""Port-de-Mareval est déjà posée (v2, 400 poses) : ce script ne repose et ne remplace rien. Il contrôle la ville telle
qu'elle a été écrite (art/export/envoi/cote : relief et poses), les positions des chapitres et des services, et prépare
seulement ce qui manque : repères invisibles, talus et arrière-cours repeints, SLIM sur les maisons.

    python3 tools/carte/mareval_ville.py        demande numpy, scipy, shapely, matplotlib

Sorties : docs/plans_villes/mareval/{pose.json, poser.luau}, art/preview/carte/mareval_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import json
import math
import pathlib
import re
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "villes"))
import brechemoulin_ville as bm
import cote_plan as cp  # courbe du quai (Q), terrasses et rues du plan posé
import importer_modeles as imp
import selvent_ville as sv  # fiches des modèles, rectangles tournés, marche à pied, triangles vus

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/mareval"
IMAGE = R / "art/preview/carte/mareval_plan.png"
GABARIT = pathlib.Path(__file__).resolve().parent / "mareval_poser.gabarit.luau"
ENVOI = R / "art/export/envoi/cote"
CENTRE = (-27450.0, 1000.0)
PLAFOND = 500_000
sv.X0, sv.X1, sv.Z0, sv.Z1 = -28340, -27060, 520, 1700
X0, X1, Z0, Z1 = sv.X0, sv.X1, sv.Z0, sv.Z1
ij, cases = sv.ij, sv.cases_rect
Rect = bm.Rect

PLAN = json.loads((ENVOI / "mareval_plan.json").read_text(encoding="utf-8"))["poses"]
sv.DOMAINES = {}
for q in PLAN:
    for cle in (q["cle"], q.get("interieur")):
        if cle:
            d, n = cle.split("/")
            sv.DOMAINES[n] = d

# On marche dessus (quais, pont, volées) : leur dessus est le sol, leurs boîtes ne sont pas des murs.
PASSANTS = ("quai_", "pont_festival", "escalier_")
# Encombrements de data/MobilierServicesData ; x et z de data/ServicesVilleData.port_de_mareval.
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}


def services():
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc = t[t.index("port_de_mareval = {"):]
    trouves = {}
    for n, x, y, z in re.findall(r"(coffre|passeur|poste) = \{ (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}", bloc):
        trouves.setdefault(n, (float(x), float(y), float(z)))  # la première de chaque : celle de Mareval
    return trouves


def histoire():
    """Positions des chapitres écrits dans la ville : {nom: (x, z, genre, fichier)}."""
    trouves = {}
    for f in sorted((R / "src/server/histoire").glob("*.lua")):
        t = f.read_text(encoding="utf-8")
        for genre, motif in (("point", r'(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),'),
                             ("personne", r'person\(\s*"(\w+)",\s*"[^"]*",\s*"[^"]*",\s*"[^"]*",\s*(-?[\d.]+),\s*(-?[\d.]+),'),
                             ("retour", r'(c\d_\w+)\s*=\s*\{[^\n]*?\{ x = (-?[\d.]+), z = (-?[\d.]+)'),
                             ("retour", r'(c\d_\w+)\s*=\s*\{\s*\{[^}]*\},\s*\{ x = (-?[\d.]+), z = (-?[\d.]+)')):
            for nom, x, z in re.findall(motif, t):
                x, z = float(x), float(z)
                if math.dist((x, z), CENTRE) < 900:
                    trouves[f"retour_{nom}" if genre == "retour" else nom] = (x, z, genre, f.name)
    return trouves


# ---------------------------------------------------------------------------------------- ville posée
def charger():
    t = np.load(ENVOI / "mareval.npz")
    H, niveau, x0, z0 = t["H"], t["niveau"], int(t["x0"]), int(t["z0"])
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    ou = [(z - z0) / 4 - 0.5, (x - x0) / 4 - 0.5]
    sol = ndi.map_coordinates(H, ou, order=1, mode="nearest").astype(np.float32)
    mer = np.where(np.isnan(niveau), -999.0, niveau)
    eau = ndi.map_coordinates((mer > H).astype(float), ou, order=1, mode="nearest") > 0.5
    return sol, eau, t


def poses():
    liste = []
    for q in PLAN:
        nom = q["cle"].split("/")[1]
        p = sv.Pose(nom, q["x"], q["z"], q["lacet"], f"{nom}_{round(q['x'])}_{round(q['z'])}")
        p.y, p.flotte, p.domaine = q["y"], bool(q.get("flotte")), q["cle"].split("/")[0]
        p.passant = nom.startswith(PASSANTS)
        if p.passant or p.flotte or "roulis" in q:
            p.murs = []
        dedans = q.get("interieur")
        if dedans:  # les murs de l'intérieur (cloisons, meubles) arrêtent aussi
            p.murs += [sv.rect_boite(p.x, p.z, p.lacet, b) for b in imp.boites(p.domaine, next(
                m for m in imp.manifeste(p.domaine)["modeles"] if m["nom"] == dedans.split("/")[1]))
                if b[3] == "bloc" and 1.5 < b[0][1] + (np.abs(b[2]) @ (b[1] / 2))[1] and b[0][1] - (np.abs(b[2]) @ (b[1] / 2))[1] < 5]
        liste.append(p)
    return liste


def dalles(sol, eau, liste):
    """Sol où l'on marche : dessus des quais et du pont."""
    plancher, mouille = sol.copy(), eau.copy()
    for p in liste:
        if p.nom.startswith(("quai_", "pont_festival")):
            j, i = cases(p.emprise, 0.5)
            haut = cp.NIVEAUX[0]
            plancher[j, i] = haut if p.nom.startswith("quai_") else np.maximum(plancher[j, i], haut)
            mouille[j, i] = False
    return plancher, mouille


def portes(liste):
    """(pose, x, z, ux, uz) de chaque porte de façade."""
    sortie = []
    for p in liste:
        if p.domaine in ("cote_port", "mareval_ville") and "maison" in p.nom or p.nom in (
                "auberge_ancre", "capitainerie", "mareval_entrepot", "mareval_forge", "mareval_ecurie", "mareval_hospice",
                "mareval_poste_de_garde", "mareval_criee"):
            for a, b, _ in cp.portes_de(f"{p.domaine}/{p.nom}") or [(0.0, p.f["emprise"][3] - 1, 0.5)]:
                x, z = p.monde(a, max(b, p.f["emprise"][3]) + 3)
                sortie.append((p, x, z))
    return sortie


# ---------------------------------------------------------------------------------------- positions d'histoire
def par_nom(liste, nom):
    return next(p for p in liste if p.nom == nom)


NATUREL = json.loads((ENVOI / "mareval_nat.json").read_text(encoding="utf-8"))


def eau_naturelle(x, z):
    """Eau du relief d'avant la ville : les tests de l'histoire (CarteRelief) ne connaissent que celui-là."""
    i, j = int((x - NATUREL["x0"]) // 4), int((z - NATUREL["z0"]) // 4)
    return NATUREL["eaux"][j * NATUREL["w"] + i] != -99999


def libre(x, z, L, sol, eau, vu, marge, pris):
    j, i = ij(x, z)
    if eau_naturelle(x, z) or eau[j, i] or not vu[j, i] or any(math.dist((x, z), q) < 9 for q in pris):
        return False
    coin = sol[j - 2:j + 3, i - 2:i + 3]
    if coin.max() - coin.min() > 1.0:
        return False
    r = Rect(x, z, 1, 0, marge, marge)
    return not any(math.dist((x, z), (p.x, p.z)) < 70 and any(w.touche(r) for w in p.murs) for p in L)


def autour(cible, L, sol, eau, vu, pris, niveau=None):
    """Point libre et accessible le plus proche de la cible (au même niveau si demandé)."""
    for rayon in range(0, 60):
        for k in range(max(1, rayon * 6)):
            a = k * math.tau / max(1, rayon * 6)
            x, z = round(cible[0] + rayon * math.cos(a)), round(cible[1] + rayon * math.sin(a))
            if niveau is not None and abs(float(sol[ij(x, z)]) - niveau) > 0.8:
                continue
            if libre(x, z, L, sol, eau, vu, 2.5, pris):
                return (x, z)
    raise SystemExit(f"aucune place près de {cible}")


def propositions(L, sol, eau, vu):
    """Les points et les gens du port, là où la ville posée les montre (criée, capitainerie, maison d'Oreline, quais).
    Ronan, qui descend de la voiture (histoire/Presences), attend à côté d'elle."""
    criee = par_nom(L, "mareval_criee")
    porte = {p.nom: (x, z) for p, x, z in portes(L)}
    capitainerie = par_nom(L, "capitainerie")
    oreline = par_nom(L, "mareval_maison_oreline")
    cibles = [
        ("criee_de_mareval", criee.monde(-6, criee.f["emprise"][3] + 5), 5),
        ("port_de_mareval_marchand", porte.get("mareval_maison_oreline", oreline.monde(0, 20)), 5),
        ("port_de_mareval_capitaine", porte.get("capitainerie", capitainerie.monde(0, 20)), 5),
        ("voiture_du_quai", criee.monde(34, criee.f["emprise"][3] + 2), 5),
        ("port_marin", criee.monde(-40, criee.f["emprise"][3] + 12), 5),
        ("port_de_mareval_pecheuse", (-27712, 976), 5),  # au sud : le quai plus près de la passe est dans l'eau d'avant la ville
        ("port_de_mareval_gardien", criee.monde(48, criee.f["emprise"][3] + 2), 5),  # il descend de la voiture
    ]
    sortie, pris = {}, []
    for nom, cible, niveau in cibles:
        sortie[nom] = autour(cible, L, sol, eau, vu, pris, niveau)
        pris.append(sortie[nom])
    return sortie


# ---------------------------------------------------------------------------------------- finitions du sol
def finitions(t, L):
    """Cases de 4 studs à repeindre (la forme ne change pas) : {genre: [(x, z, hauteur)]}."""
    H, mat, x0, z0 = t["H"], t["sol"], int(t["x0"]), int(t["z0"])
    gz, gx = np.gradient(H, 4.0)
    pente = np.hypot(gx, gz)
    base = np.char.rstrip(mat, "@")
    batis = [p for p in L if not p.passant and not p.flotte and ("maison" in p.nom or p.domaine == "mareval_ville")]
    sortie = {"talus": [], "rues": []}
    for j in range(max((Z0 - z0) // 4, 0), (Z1 - z0) // 4):
        for i in range(max((X0 - x0) // 4, 0), (X1 - x0) // 4):
            x, z, h = x0 + i * 4 + 2, z0 + j * 4 + 2, float(H[j, i])
            if base[j, i] == "Cobblestone" and pente[j, i] > 1.0 and h > 6:
                sortie["talus"].append((x, z, round(h, 1)))
            elif base[j, i] in ("Grass", "LeafyGrass") and h > 40 and pente[j, i] < 0.45:
                r = Rect(x, z, 1, 0, 2, 2)
                if any(math.dist((x, z), (p.x, p.z)) < 45 and p.emprise.touche(r, 9.0) for p in batis):
                    sortie["rues"].append((x, z, round(h, 1)))
    return sortie


# ---------------------------------------------------------------------------------------- triangles
def triangles(L, oeil, cap, lointaines):
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    for p in L:
        dx, dz = p.x - oeil[0], p.z - oeil[1]
        d, r = math.hypot(dx, dz), math.hypot(p.emprise.a, p.emprise.b)
        if d > r and (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r:
            continue
        k = 0 if not lointaines or d < 150 else 1 if d < 350 else 2
        total += p.f["tris"][k] + (p.f["dedans"] if d < (80 if lointaines else 120) else 0)
    return total


VUES = {"quai devant la criée": (-27730, 1040), "arrivée par la route": (-27450, 998), "quai sud": (-27790, 875),
        "quai nord": (-27850, 1290), "rue haute": (-27470, 1064)}


# ---------------------------------------------------------------------------------------- image
def dessiner(sol, eau, L, fin, avant, apres, serv):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon
    fig, ax = plt.subplots(figsize=(16, 13), dpi=110)
    fond = plt.cm.YlOrBr(np.clip(sol / 130 + 0.08, 0, 1))
    fond[eau] = (0.45, 0.65, 0.85, 1)
    ax.imshow(fond, extent=(X0, X1, Z1, Z0))
    for p in L:
        r = p.emprise
        coins = [tuple(c) for c in r.coins()]
        couleur = ("#8a8a8a" if p.passant else "#6d4c8f" if p.flotte else "#b5523b" if "maison" in p.nom
                   else "#3b6d5a" if p.f["tris"][0] > 1500 else "#444444")
        ax.add_patch(Polygon(coins, closed=True, color=couleur, alpha=0.85, lw=0))
    for genre, marque in (("talus", "#ffffff"), ("rues", "#1a1a1a")):
        if fin[genre]:
            c = np.array(fin[genre])
            ax.scatter(c[:, 0], c[:, 1], s=3, c=marque, marker="s")
    for nom, (x, z) in avant.items():
        ax.plot(x, z, "x", color="red", ms=9, mew=2)
    for nom, (x, z) in apres.items():
        ax.plot(x, z, "o", color="#0040ff", ms=8)
        ax.annotate(nom.replace("port_de_mareval_", ""), (x, z), fontsize=9, color="#001a80",
                    bbox={"fc": "white", "alpha": 0.8, "lw": 0}, xytext=(6, -4), textcoords="offset points")
        if nom in avant:
            ax.plot([avant[nom][0], x], [avant[nom][1], z], color="red", lw=0.6, ls="--")
    for nom, (x, y, z) in serv.items():
        ax.plot(x, z, "D", color="#ffd000", mec="black", ms=9)
        ax.annotate(nom, (x, z), fontsize=9, xytext=(6, 8), textcoords="offset points")
    ax.set_title("Port-de-Mareval posée. Croix rouge : position d'histoire actuelle ; rond bleu : proposée ; "
                 "losange : service ; blanc : talus à passer en craie ; noir : herbe à paver")
    ax.set_xlim(X0, X1)
    ax.set_ylim(Z1, Z0)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    fig.tight_layout()
    fig.savefig(IMAGE)


def main():
    sol, eau, t = charger()
    L = poses()
    plancher, mouille = dalles(sol, eau, L)
    serv, ecrits = services(), histoire()
    meubles = {n: (Rect(x, z, 1, 0, 3.5, 3.0), 0) for n, (x, _, z) in serv.items()}
    solides = [p for p in L if p.nom != "lampadaire_pierre_fer"]
    vu = sv.marcher(plancher, mouille, solides, [], {}, (-27450.0, 998.0))
    neufs = propositions(L, plancher, mouille, vu)
    fautes, avis = [], []
    # Meuble de service (MobilierServices) contre les murs posés : proposer la place libre la plus proche.
    deplaces = {}
    for nom, (x, y, z) in serv.items():
        E = EMPLACE[nom]
        demi = max(-E[0], E[1], -E[2], E[3])
        r = Rect(x, z, 1, 0, demi, demi)
        genes = [p.cle for p in L if math.dist((x, z), (p.x, p.z)) < 70 and any(w.touche(r) for w in p.murs)]
        if genes:
            for rayon in range(1, 40):
                tour = [(round(x + rayon * math.cos(k * math.tau / (rayon * 8))),
                         round(z + rayon * math.sin(k * math.tau / (rayon * 8)))) for k in range(rayon * 8)]
                bons = [q for q in tour if abs(float(plancher[ij(*q)]) - y) < 1
                        and libre(*q, L, plancher, mouille, vu, demi + 0.5, [])]
                if bons:
                    deplaces[nom] = {"avant": (x, y, z), "apres": bons[0], "gene": genes}
                    break
            else:
                fautes.append(f"service {nom} : meuble contre {genes}, aucune place")
    # Rien dans l'eau hors quais et navires.
    for p in L:
        if p.passant or p.flotte or p.nom.startswith(("chaine_", "chantier_naval", "semaphore", "grue")):
            continue
        j, i = cases(p.emprise, -1.0)
        part = float(mouille[j, i].mean()) if len(j) else 0.0
        if part > 0.25:
            avis.append(f"{p.cle} : {round(100 * part)} % de l'emprise sur l'eau")
    for nom, (x, _, z) in serv.items():
        if not sv.proche(vu, x, z, 4):
            fautes.append(f"service {nom} sans chemin")
    for p, x, z in portes(L):
        if not sv.proche(vu, x, z, 4):
            fautes.append(f"porte sans chemin : {p.cle}")
    actuels = {n: (v[0], v[1]) for n, v in ecrits.items()}
    for nom, (x, z) in {**actuels, **neufs}.items():
        j, i = ij(x, z)
        if mouille[j, i] or not sv.proche(vu, x, z, 2):
            fautes.append(f"{nom} ({x}, {z}) : inaccessible ou dans l'eau")
    dedans = [n for n, (x, z) in actuels.items()
              if any(math.dist((x, z), (p.x, p.z)) < 60 and any(w.touche(Rect(x, z, 1, 0, 0.8, 0.8)) for w in p.murs)
                     for p in L)]
    # Les positions proposées remplacent les actuelles : les anciennes ne comptent plus comme fautes.
    fautes = [f for f in fautes if not any(f.startswith(n + " (" + str(actuels[n][0])) for n in neufs if n in actuels)]
    for nom, (x, y, z) in serv.items():
        if abs(float(plancher[ij(x, z)]) - y) > 2:
            fautes.append(f"service {nom} : y {y} contre un sol à {round(float(plancher[ij(x, z)]), 1)}")
    pire = {}
    for nom, oeil in VUES.items():
        pire[nom] = (max(triangles(L, oeil, c, False) for c in range(0, 360, 15)),
                     max(triangles(L, oeil, c, True) for c in range(0, 360, 15)))
        if pire[nom][1] > PLAFOND:
            fautes.append(f"{nom} : {pire[nom][1]} triangles avec versions lointaines")
    fin = finitions(t, L)
    DOSSIER.mkdir(parents=True, exist_ok=True)
    (DOSSIER / "pose.json").write_text(json.dumps({
        "positions": {n: {"avant": actuels.get(n), "apres": p, "sol": round(float(plancher[ij(*p)]), 1)}
                      for n, p in neufs.items()},
        "dans_un_mur_aujourd_hui": dedans, "services_a_decaler": deplaces, "triangles": {n: {"entiers": a, "lointaines": b} for n, (a, b) in pire.items()},
        "finitions": fin, "fautes": fautes, "avis": avis}, ensure_ascii=False, indent=1), encoding="utf-8")
    lignes = "\n".join(f"{g} {x} {z} {h}" for g, liste in fin.items() for x, z, h in liste)
    (DOSSIER / "poser.luau").write_text(GABARIT.read_text(encoding="utf-8").replace("@CASES@", lignes), encoding="utf-8")
    dessiner(plancher, mouille, L, fin, {n: actuels[n] for n in neufs if n in actuels}, neufs, serv)
    print("positions", neufs)
    print("dans un mur :", dedans)
    print("services à décaler", deplaces)
    print("talus", len(fin["talus"]), "rues", len(fin["rues"]))
    print("triangles", pire)
    print("fautes", len(fautes), fautes[:20])
    print("avis", len(avis), avis[:20])


if __name__ == "__main__":
    main()
