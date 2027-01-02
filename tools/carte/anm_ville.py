"""Anse-aux-Mouettes prête à poser (préfixe anm_) : village de pêcheurs sur le terrain figé d'aujourd'hui.

Reprend le dessin du village (art/export/envoi/cote/anse_plan.json, villes/cote_plan_anse.py) sans son relief : ce
plan-là creusait une crique. Ici RIEN n'est creusé ni remblayé : les maisons s'assoient sur le sol (socles de pierre),
la jetée et les barques rejoignent le vrai rivage. Seule la matière des sentiers change.

    python3 tools/carte/anm_ville.py        demande lune, numpy, scipy, matplotlib

Sorties : docs/plans_villes/anse/{pose.json, poser.luau}, art/preview/carte/anse_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import heapq
import json
import math
import pathlib
import re
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import importer_modeles as imp
import routes as rt  # relevé du relief figé et tracés des routes
import selvent_ville as sv  # fiches, rectangles tournés, marche à pied, triangles vus

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/anse"
IMAGE = R / "art/preview/carte/anse_plan.png"
GABARIT = pathlib.Path(__file__).resolve().parent / "anm_poser.gabarit.luau"
PLAN = json.loads((R / "art/export/envoi/cote/anse_plan.json").read_text(encoding="utf-8"))["poses"]
PLAFOND = 500_000
sv.X0, sv.X1, sv.Z0, sv.Z1 = -25776, -25136, 11696, 12288
X0, X1, Z0, Z1 = sv.X0, sv.X1, sv.Z0, sv.Z1
ij, cases, Rect = sv.ij, sv.cases_rect, bm.Rect

PLACE = (-25325.0, 11962.0)        # les deux routes y finissent
CENTRE = (-25300.0, 11950.0)       # data/carte/CarteNoms
ARRIVEE = (-25395.0, 11745.0)      # sur la corniche, en venant de Port-de-Mareval
JETEE_Z = 11962.0
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
# Modèles ajoutés à ceux du plan : la vie du village. (nom, x, z, lacet) ; la place libre la plus proche est prise.
AJOUTS = [
    ("puits_couvert", -25345, 11972, 90), ("poteau_indicateur", -25312, 11950, 0),
    ("banc_bois", -25346, 11950, 0), ("banc_bois", -25468, 11948, 0), ("banc_bois", -25420, 12160, -30),
    ("foyer_forge", -25352, 11908, 0), ("bac_trempe", -25336, 11910, 0),
    ("tonneaux_caisses", -25506, 11962, 40), ("charrette", -25350, 11990, 110), ("abreuvoir", -25300, 11945, 0),
    ("ancre_12", -25556, 11990, 30), ("bouees_flotteurs", -25560, 11916, 0),
]
LAMPES = [(-25330, 11940), (-25304, 11978), (-25370, 11955), (-25424, 11930), (-25470, 11968), (-25515, 11950),
          (-25432, 11850), (-25428, 12010), (-25420, 12095), (-25310, 12045)]
DOMAINE = {"banc_bois": "mobilier_ville", "puits_couvert": "mobilier_ville", "poteau_indicateur": "mobilier_ville",
           "tonneaux_caisses": "mobilier_ville", "charrette": "mobilier_ville", "abreuvoir": "mobilier_ville",
           "lanterne_bois": "mobilier_ville", "foyer_forge": "mobilier_services", "bac_trempe": "mobilier_services", "ancre_12": "cotes", "bouees_flotteurs": "cotes", "bouee_cloche_15": "cotes"}
FLOTTE = ("barque", "ponton", "bouee_cloche_15")
PASSANT = ("ponton", "anse_dune_", "bouee_cloche_15")  # on marche dessus ou on passe : pas des murs
UNIQUES = ("anse_chapelle", "anse_fumoir")


def services():
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc = t[t.index("anse_aux_mouettes = {"):]
    bloc = bloc[: bloc.index("\n\t},")]
    return {n: (float(x), float(y), float(z))
            for n, x, y, z in re.findall(r"(coffre|passeur|poste) = \{ (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}", bloc)}


def histoire():
    """Habitants et points des chapitres écrits à l'Anse : {nom: (x, z)}."""
    trouves = {}
    for f in sorted((R / "src/server/histoire").glob("*.lua")):
        t = f.read_text(encoding="utf-8")
        motifs = (r'(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),',
                  r'person\(\s*"(\w+)",\s*"[^"]*",\s*"[^"]*",\s*"[^"]*",\s*(-?[\d.]+),\s*(-?[\d.]+),',
                  r'(c\d_\w+)\s*=\s*\{\s*\{ x = (-?[\d.]+), z = (-?[\d.]+)')
        for motif in motifs:
            for nom, x, z in re.findall(motif, t):
                if math.dist((float(x), float(z)), PLACE) < 420:
                    trouves[nom] = (float(x), float(z))
    return trouves


def terrain():
    x, z = np.arange(X0, X1 + 1, 2.0), np.arange(Z0, Z1 + 1, 2.0)
    X, Z = np.meshgrid(x, z)
    h, e, _ = rt.releve(np.c_[X.ravel(), Z.ravel()])
    H, E = h.reshape(X.shape), e.reshape(X.shape)
    sol = ndi.zoom(H, ((Z1 - Z0 + 1) / H.shape[0], (X1 - X0 + 1) / H.shape[1]), order=1)
    eau = ndi.zoom((E > H).astype(float), ((Z1 - Z0 + 1) / H.shape[0], (X1 - X0 + 1) / H.shape[1]), order=1) > 0.5
    return sol.astype(np.float32), eau


class Scene:
    def __init__(self, sol, eau):
        self.sol, self.eau, self.poses = sol, eau, []
        self.route = np.zeros(sol.shape, bool)
        self.reserve = np.zeros(sol.shape, bool)
        for ident, q in rt.lire_routes().items():
            r = rt.Route(ident, q)
            for k, (x, z) in enumerate(r.xz):
                if X0 < x < X1 and Z0 < z < Z1:
                    self.route[cases(Rect(x, z, 1, 0, r.demi[k], r.demi[k]))] = True

    def pose(self, nom, x, z, lacet, cle):
        p = sv.Pose(nom, x, z, lacet, cle)
        p.flotte = nom.startswith(FLOTTE)
        if nom.startswith(PASSANT):
            p.murs = []
        p.couleurs, p.socle, p.chute = {}, None, 0.0
        return p

    def motif(self, p, marge, denivele):
        j, i = cases(p.emprise, 0.5)
        if len(j) == 0 or p.emprise.c[0] < X0 + 8 or p.emprise.c[0] > X1 - 8:
            return "hors carte"
        if self.eau[j, i].any():
            return "dans l'eau"
        if self.route[j, i].any() and not p.nom.startswith("anse_dune_"):
            return "sur la route"
        if not p.nom.startswith("anse_dune_"):
            if self.reserve[j, i].any():
                return "sur un point réservé"
            if any(p.emprise.touche(o.emprise, marge) for o in self.poses
                   if not o.flotte and not o.nom.startswith("anse_dune_")):
                return "chevauche"
        if float(np.ptp(self.sol[j, i])) > denivele:
            return "pente"
        return None

    def placer(self, nom, x, z, lacet, cle, rayon, marge, denivele):
        """La place libre la plus proche du point voulu."""
        decalages = sorted(((a, b) for a in range(-rayon, rayon + 1, 2) for b in range(-rayon, rayon + 1, 2)),
                           key=lambda o: (o[0] ** 2 + o[1] ** 2, o))
        motif = "?"
        for a, b in decalages:
            p = self.pose(nom, x + a, z + b, lacet, cle)
            motif = self.motif(p, marge, denivele)
            if not motif:
                j, i = cases(p.emprise, 0.5)
                haut, bas = float(self.sol[j, i].max()), float(self.sol[j, i].min())
                batiment = nom.startswith(("anse_maison", "anse_chapelle", "anse_fumoir"))
                p.y = round(haut if batiment else float(np.median(self.sol[j, i])), 2)
                p.chute = p.y - bas
                if batiment and p.chute > 0.4:  # socle de pierre sous le plancher : le terrain reste tel quel
                    a0, a1, b0, b1 = p.f["emprise"]
                    cx, cz = p.monde((a0 + a1) / 2, (b0 + b1) / 2)
                    p.socle = ("Socle", cx, p.y - (p.chute + 0.6) / 2, cz, (a1 - a0) * 0.86, p.chute + 0.6,
                               (b1 - b0) * 0.8, p.lacet)
                p.ecart = math.hypot(a, b)
                self.poses.append(p)
                return p, None
        return None, motif


def porte(p):
    """Point de sol devant la porte : les maisons de l'Anse ont leur façade vers +Z local."""
    a, b, c, d = p.f["emprise"]
    return p.monde((a + b) / 2, d + 3)


def flotteurs(sc):
    """La jetée part du vrai rivage ; les barques à flot restent au large, les autres sur la grève."""
    rive = next(x for x in range(-25480, X0 + 10, -1) if sc.sol[ij(x, JETEE_Z)] < 2.0)  # le tablier est à 3
    k = 0

    def poser(nom, x, z, y, lacet, couleurs=None):
        nonlocal k
        p = sc.pose(nom, x, z, lacet, f"anm_eau_{k}")
        k += 1
        p.y, p.couleurs, p.ecart = y, couleurs or {}, 0
        sc.poses.append(p)
        sc.reserve[cases(p.emprise, 1)] = True
        return p

    for n in range(6):
        poser("ponton", rive - 6 - 16 * n, JETEE_Z, -1.2, 0 if n % 2 else 180)
    for signe in (-1, 1):
        poser("ponton", rive - 94, JETEE_Z + signe * 11.0, -1.2, 90)
    large, greve = [], []
    for q in PLAN:
        if q["cle"].endswith("/barque"):
            (large if q["y"] < 0 else greve).append(q)
    for q, (dx, dz, lac) in zip(large, ((-30, -14, 4), (-56, 13, 176), (-74, -17, 80), (-102, 15, 100), (-120, -62, 40),
                                        (-112, 86, 130))):
        poser("barque", rive + dx, JETEE_Z + dz, -1.5, lac, q.get("couleurs"))
    for n, (q, z) in enumerate(zip(greve, (11918, 11936, 12004, 12030))):
        x = next(x for x in range(rive - 40, rive + 160) if sc.sol[ij(x, z)] > 1.5) + 14
        p = poser("barque", x, z, round(float(sc.sol[ij(x, z)]) - 1.2, 2), q["lacet"], q.get("couleurs"))
        p.flotte = False
    poser("bouee_cloche_15", rive - 130, JETEE_Z + 40, -1.5, 0)
    return rive


def chemins(sc, vu_depart, buts):
    """Sentiers : de la place à chaque porte par le plus court trajet à pied (grille de 2 studs)."""
    ferme = sc.eau.copy()
    for p in sc.poses:
        for m in p.murs:
            ferme[cases(m, 1.5)] = True
    libre = ~ferme[::2, ::2]
    loin = ndi.distance_transform_edt(libre)
    nz, nx = libre.shape

    def case(x, z):
        return int(round((z - Z0) / 2)), int(round((x - X0) / 2))

    depart = case(*vu_depart)
    cout, avant, file = {depart: 0.0}, {}, [(0.0, depart)]
    while file:
        c, q = heapq.heappop(file)
        if c > cout[q]:
            continue
        for a, b, d in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.41), (1, -1, 1.41), (-1, 1, 1.41),
                        (-1, -1, 1.41)):
            v = (q[0] + a, q[1] + b)
            if not (0 <= v[0] < nz and 0 <= v[1] < nx) or not libre[v]:
                continue
            n = c + d * (1 + 2.0 / max(float(loin[v]), 1.0))  # loin des murs, et les sentiers se rejoignent
            if v in avant:
                pass
            if n < cout.get(v, 1e18):
                cout[v], avant[v] = n, q
                heapq.heappush(file, (n, v))
    sentiers = []
    for x, z in buts:
        q = case(x, z)
        if q not in cout:
            q = min(cout, key=lambda v: math.dist(v, q))
        trace = [q]
        while trace[-1] in avant:
            trace.append(avant[trace[-1]])
        pts = [(X0 + 2 * i, Z0 + 2 * j) for j, i in trace[::5]] + [(X0 + 2 * depart[1], Z0 + 2 * depart[0])]
        sentiers.append(pts)
    return sentiers


def main():
    sv.DOMAINES = {q["cle"].split("/")[1]: q["cle"].split("/")[0] for q in PLAN} | DOMAINE
    sol, eau = terrain()
    sc = Scene(sol, eau)
    serv, points = services(), histoire()
    meubles = {}
    # Mêmes places que MobilierServices : le meuble regarde le centre du village, le comptoir à 10 studs du coffre.
    for nom, (x, _, z) in serv.items():
        lac = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        meubles[nom] = (bm.rect_local(x, z, lac, *EMPLACE[nom]), lac)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lac, 10, 0)
            meubles["marche"] = (bm.rect_local(mx, mz, lac, *EMPLACE["marche"]), lac)
    for r, _ in meubles.values():
        sc.reserve[cases(r, 3)] = True
    for x, z in points.values():
        sc.reserve[cases(Rect(x, z, 1, 0, 3, 3))] = True
    rive = flotteurs(sc)

    retires, numero = [], 0
    ordre = sorted((q for q in PLAN if not q["cle"].endswith(("/barque", "/ponton"))),
                   key=lambda q: (not q["cle"].endswith(UNIQUES), "dune" in q["cle"], "maison" not in q["cle"]))
    for q in ordre:
        nom = q["cle"].split("/")[1]
        x, z = q["x"], q["z"]
        if nom == "anse_dune_a":  # elle coupait les sentiers : au bout ouest du village
            x, z = -25566, 12066
        if nom == "anse_chapelle":  # le tertre du vieux plan n'existe pas : la butte naturelle du sud-est
            x, z = -25335, 12185
        numero += 1
        p, motif = sc.placer(nom, x, z, q["lacet"], f"anm_{numero}", 60, 3.0 if "maison" in nom else 1.0,
                             4.0 if nom == "anse_chapelle" else 2.5)
        if p:
            p.couleurs = q.get("couleurs") or {}
        else:
            retires.append((nom, x, z, motif))
    for nom, x, z, lacet in AJOUTS + [("lanterne_bois", x, z, 0) for x, z in LAMPES]:
        numero += 1
        p, motif = sc.placer(nom, x, z, lacet, f"anm_{numero}", 24, 1.0, 2.5)
        if not p:
            retires.append((nom, x, z, motif))

    solides = [p for p in sc.poses if not p.flotte]
    vu = sv.marcher(sol, eau, solides, [], meubles, ARRIVEE)
    maisons = [p for p in sc.poses if p.nom.startswith(("anse_maison", "anse_chapelle", "anse_fumoir"))]
    fautes, avis = [], []
    for p in maisons:
        if not sv.proche(vu, *porte(p), 4):
            fautes.append(f"porte sans chemin : {p.cle} {p.nom} ({p.x:.0f}, {p.z:.0f})")
    for nom, (x, y, z) in serv.items():
        r = meubles[nom][0]
        if any(w.touche(r) for p in solides for w in p.murs):
            fautes.append(f"service {nom} contre un mur")
        if not sv.proche(vu, x, z, 7) or eau[ij(x, z)]:
            fautes.append(f"service {nom} inaccessible")
        if abs(float(sol[ij(x, z)]) - y) > 2:
            fautes.append(f"service {nom} : y {y} contre un sol à {float(sol[ij(x, z)]):.1f}")
    for nom, (x, z) in points.items():
        if eau[ij(x, z)] or not sv.proche(vu, x, z, 3):
            fautes.append(f"habitant ou point {nom} ({x:.0f}, {z:.0f}) inaccessible ou dans l'eau")
    for i, p in enumerate(solides):
        for o in solides[i + 1:]:
            if not (p.nom.startswith(("anse_dune", "ponton")) or o.nom.startswith(("anse_dune", "ponton"))) \
                    and p.emprise.touche(o.emprise, -0.2):
                fautes.append(f"chevauchement : {p.cle} {p.nom} et {o.cle} {o.nom}")
    for p in sc.poses:
        if p.flotte and p.nom != "ponton" and float(sol[cases(p.emprise, -1)].max()) > -0.5:
            avis.append(f"{p.cle} {p.nom} ({p.x:.0f}, {p.z:.0f}) : touche le fond")
    pires = {}
    for nom, oeil in (("arrivée", ARRIVEE), ("place", PLACE), ("jetée", (rive, JETEE_Z))):
        pires[nom] = max(sv.vus(sc.poses, [], oeil, c) for c in range(0, 360, 15))
        pires[nom] = int(pires[nom][0] if isinstance(pires[nom], tuple) else pires[nom])
        if pires[nom] > PLAFOND:
            fautes.append(f"{nom} : {pires[nom]} triangles")
    fautes += [f"lieu sans place : {r}" for r in retires if r[0] in UNIQUES or r[0].startswith("anse_maison")]

    sentiers = chemins(sc, PLACE, [porte(p) for p in maisons]
                       + [(rive + 8, JETEE_Z), serv["passeur"][::2], serv["poste"][::2]])
    n2 = sv.n2
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}" for p in sc.poses]
    l_pieces = [" ".join([p.socle[0], *map(n2, p.socle[1:])]) for p in sc.poses if p.socle]
    # Les pontons n'ont pas de collision livrée : un tablier invisible (dessus mesuré à 4,2 au-dessus de leur base).
    l_pieces += [" ".join(["Tablier", *map(n2, (p.x, p.y + 3.7, p.z, 16.2, 1.0, 5.4, p.lacet))])
                 for p in sc.poses if p.nom == "ponton"]
    l_teintes = [f"{p.cle} {role} {c[0]} {c[1]} {c[2]}" for p in sc.poses for role, c in sorted(p.couleurs.items())]
    l_reperes = [f"{n} {n2(float(r.c[0]))} {n2(float(sol[ij(*r.c)]))} {n2(float(r.c[1]))} 0"
                 for n, (r, _) in meubles.items()]
    l_reperes = ["service_" + ligne for ligne in l_reperes]
    l_axes = [" ".join(map(str, [6] + [round(v) for q in a for v in q])) for a in sentiers]
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@PIECES@", l_pieces), ("@TEINTES@", l_teintes), ("@REPERES@", l_reperes),
                   ("@AXES@", l_axes)):
        texte = texte.replace(cle, "\n".join(v))
    DOSSIER.mkdir(parents=True, exist_ok=True)
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "pieces": l_pieces, "teintes": l_teintes, "reperes": l_reperes, "rues": l_axes},
        ensure_ascii=False, indent=0))
    dessiner(sc, sentiers, meubles, points)

    compte = {}
    for p in sc.poses:
        compte[p.nom] = compte.get(p.nom, 0) + 1
    tout = [p.f for p in sc.poses]
    print(f"{len(sc.poses)} poses, {len(maisons)} bâtiments ; rivage à x = {rive} ; "
          f"{sum(f['pieces'] for f in tout)} maillages, {sum(len(f['boites']) for f in tout)} boîtes")
    print("modèles :", compte)
    print("socles :", sum(1 for p in sc.poses if p.socle), "; chute au plus", round(max(p.chute for p in sc.poses), 1),
          "; déplacés au plus", round(max(p.ecart for p in sc.poses)))
    print("points d'histoire :", sorted(points))
    print("triangles vus (pire cap) :", pires)
    for r in retires:
        print("  retiré :", r)
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:40]))
    return 1 if fautes else 0


def dessiner(sc, sentiers, meubles, points):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon
    fig, ax = plt.subplots(figsize=(13, 12))
    x, z = np.arange(X0, X1 + 1), np.arange(Z0, Z1 + 1)
    ax.contourf(x, z, sc.sol, levels=20, cmap="YlOrBr", alpha=0.6)
    ax.contourf(x, z, sc.eau.astype(float), levels=[0.5, 1.5], colors=["#4a86b8"])
    ax.contourf(x, z, sc.route.astype(float), levels=[0.5, 1.5], colors=["#a89070"])
    for a in sentiers:
        ax.plot(*np.array(a).T, color="#d8c49a", lw=3)
    for p in sc.poses:
        nom = p.nom
        couleur = ("#b5533c" if "maison" in nom else "#2b6f88" if nom in UNIQUES else "#c9b27a" if "dune" in nom else
                   "#7a5a3a" if nom in ("ponton", "barque") else "#6b6b6b")
        ax.add_patch(Polygon(p.emprise.coins(), color=couleur))
        if nom.startswith("anse_"):
            ax.text(p.x, p.z, nom[5:].replace("sechoir_", "séchoir ").replace("_", " "), fontsize=6, ha="center")
        if "maison" in nom or nom in UNIQUES:
            ax.plot(*porte(p), "w.", ms=6)
    for n, (r, _) in meubles.items():
        ax.add_patch(Polygon(r.coins(), color="#e0b000"))
        ax.text(*r.c, n, fontsize=7)
    for n, q in points.items():
        ax.plot(*q, "g*", ms=9)
    ax.set_xlim(X0, X1)
    ax.set_ylim(Z1, Z0)
    ax.set_aspect("equal")
    ax.set_title("Anse-aux-Mouettes (z croît vers le bas). Rouge : maisons ; bleu : chapelle et fumoir ; jaune : "
                 "services ; étoiles : habitants ; points blancs : portes", fontsize=9)
    fig.tight_layout()
    fig.savefig(IMAGE, dpi=130)
    plt.close(fig)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
