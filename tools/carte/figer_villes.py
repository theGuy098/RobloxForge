"""Fige le terrain des villes et le tracé des routes, puis l'annonce dans .claude/branchement/relief.md.

Après une chaîne réussie (chaine.py), garde les hauteurs de chaque ville dans simulations/carte/villes_figees.npz : toute
exécution suivante de relief.py les reprend à l'identique et raccorde le pays autour. Les routes sont figées en entier.
Usage : python tools/carte/figer_villes.py aureval brechemoulin ...   (ajoute aux villes déjà figées)
"""
import json
import os
import sys

import numpy as np
from scipy import ndimage as ndi

RACINE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SIM, DOCS = os.path.join(RACINE, "simulations", "carte"), os.path.join(RACINE, "docs", "carte")
JEU, E = 0.5, 33000.0
FONDU = 700.0  # largeur du raccord autour d'un rectangle figé (studs)
# Rectangles (x0, x1, z0, z1) : tout ce que l'agent d'une ville écrit. Multiples de 128 studs, comme
# les morceaux du terrain écrit autour des joueurs et des couloirs de route : rien n'est écrit deux fois.
RECTANGLES = {
    "aureval": (-5120, 3072, -6400, 1652),  # au sud de z = 1652, le sol est déjà dans la place (Val d'Aube)
    "port_de_mareval": (-29696, -25600, -1024, 2944),
    "anse_aux_mouettes": (-26496, -24448, 11136, 12800),
    "vigile_sur_neige": (4096, 7680, -23680, -20096),
    "cathedrale": (7680, 12288, -20480, -14848),  # terrasse et versant des lacets
    "brasillon": (12160, 15232, 6784, 9984),
    "cruxmont": (15104, 18304, -6400, -3200),
    "hautepine": (-2816, 896, -12672, -8832),
    "croquevase": (15360, 19200, 14720, 18432),
    "selvent": (-16640, -13312, 10112, 13440),
    "cantelame": (-3328, 384, 18432, 22144),
    "feuillancre": (22912, 26496, -9984, -6528),
    "dernier_feu": (-10368, -8960, -9856, -8448),
}


# Mode d'emploi de l'outil installé dans Studio.
OUTIL = ["", "**Dans Studio**, plus simple, sans rien exporter : `ServerStorage._Outils_carte.Monde` contient la carte et l'écrivain.",
         "`return require(game.ServerStorage._Outils_carte.Monde.Ecrivain:Clone()).zone({ x0 = , x1 = , z0 = , z1 = , secondes = 100 })`, à relancer",
         "avec `debut` tant qu'il rend « à suivre ». Le sol écrit là n'est jamais réécrit en jeu par TerrainContinent."]


def main():
    demandes = [a for a in sys.argv[1:] if not a.startswith("--")]
    assert os.path.exists(os.path.join(DOCS, "etat_chaine.json")), "chaîne incomplète : lancer tools/carte/chaine.py"
    h = np.load(os.path.join(SIM, "sortie", "hauteur.npy"))
    n = h.shape[0]
    case = 2 * E / (n - 1)
    x = np.linspace(-E, E, n)
    X, Z = np.meshgrid(x, x)
    chemin = os.path.join(SIM, "villes_figees.npz")
    liste = os.path.join(SIM, "villes_figees.json")
    figees = json.load(open(liste, encoding="utf-8")) if os.path.exists(liste) else {}
    poids, garde = np.zeros((n, n), np.float32), h.copy()
    if os.path.exists(chemin):
        v = np.load(chemin)
        poids, garde = v["poids"].copy(), np.where(v["poids"] >= 1, v["hauteur"], h)
    for nom in demandes:
        if nom == "brechemoulin":
            continue  # dans le rectangle du Val d'Aube : figé depuis le 23 décembre
        x0, x1, z0, z1 = RECTANGLES[nom]
        # Deux cases de marge : la cubique du jeu lit les voisines.
        dehors = np.maximum(np.maximum(x0 - X, X - x1), np.maximum(z0 - Z, Z - z1)) - 2.2 * case
        poids = np.maximum(poids, np.clip(1 - dehors / FONDU, 0, 1).astype(np.float32))
        figees[nom] = list(RECTANGLES[nom])
    np.savez_compressed(chemin, hauteur=garde.astype(np.float32), poids=poids)
    json.dump(figees, open(liste, "w", encoding="utf-8"), indent=1)
    routes = json.load(open(os.path.join(DOCS, "routes.json"), encoding="utf-8"))
    json.dump(routes, open(os.path.join(SIM, "routes_figees.json"), "w", encoding="utf-8"), ensure_ascii=False)
    annoncer(h * JEU, figees, routes, X, Z, case)


def annoncer(h, figees, routes, X, Z, case):
    officiel = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
    eau = np.load(os.path.join(SIM, "sortie", "eau.npy"))
    rivieres = json.load(open(os.path.join(DOCS, "rivieres.json"), encoding="utf-8"))
    lacs = json.load(open(os.path.join(DOCS, "lacs.json"), encoding="utf-8"))
    pente = np.hypot(*np.gradient(h, case))
    t = ["# Relief : ce qui est FIGÉ (écrit par tools/carte/figer_villes.py)", "",
         "Studs du jeu. Tableau en tête, détail ensuite. Un lieu marqué FIGÉ ne bougera plus : terrain, eau et routes dans son rectangle. Lire le sol exact avec",
         "`CarteRelief` (`src/shared/data/carte`), jamais les altitudes de `carte_orrevane.json`. Le bruit du sol est presque effacé",
         "(22 %) dans une ville. Écrire le terrain : `python tools/carte/exporter_grille.py --zone X0 X1 Z0 Z1 FICHIER`, puis",
         "`tools/monde_gen/40_zone_terrain.luau` avec les mêmes bords (épaisseur : 24 cases). `pose` : au Val d'Aube, rien à réécrire.", *OUTIL, ""]
    resume = ["| Lieu | État | x | z | centre | altitude | écart dans le rayon | pente médiane | pente à 95 % |", "|---|---|---|---|---|---|---|---|---|"]
    tete = len(t)
    for nom, (x0, x1, z0, z1) in {"brechemoulin": (-4900, -2252, 4300, 6100), **figees}.items():
        v = next((q for q in officiel["villes"] if q["id"] == nom), None)
        dans = (X >= x0) & (X <= x1) & (Z >= z0) & (Z <= z1) & (eau == 0) & (h > 1)
        cx, cz, r = (v["x"], v["z"], v["rayon"]) if v else (9500, -16500, 1100)
        disque = dans & (np.hypot(X - cx, Z - cz) < r * 0.9)
        y = float(ndi.map_coordinates(h, [[(cz + E) / case], [(cx + E) / case]], order=3)[0])
        resume.append(f"| {nom} | FIGÉ | {x0} à {x1} | {z0} à {z1} | {cx}, {cz} | {y:.0f} | {h[disque].min():.0f} à {h[disque].max():.0f} | {np.median(pente[disque]):.2f} | {np.percentile(pente[disque], 95):.2f} |")
        t += [f"## {nom} : FIGÉ", f"- rectangle x [{x0}, {x1}], z [{z0}, {z1}] ; centre ({cx}, {cz}), rayon {r}, altitude au centre {y:.0f}, "
              f"de {h[disque].min():.0f} à {h[disque].max():.0f} dans le rayon",
              f"- pente dans le rayon : médiane {np.median(pente[disque]):.2f}, {(pente[disque] <= 0.15).mean() * 100:.0f} % du sol à 0,15 ou moins, 99 % sous {np.percentile(pente[disque], 99):.2f}"]
        portes, ponts = [], []
        for route, q in routes.items():
            p = np.array(q["points"])
            d = np.hypot(p[:, 0] - cx, p[:, 1] - cz) - r * 0.95
            for k in np.flatnonzero(np.diff(np.sign(d))):
                a = p[min(k + 3, len(p) - 1)] - p[max(k - 3, 0)]
                portes.append(f"{route} ({p[k, 0]:.0f}, {p[k, 1]:.0f}), y {p[k, 2]:.0f}, largeur {q['largeur']:g}, cap {np.degrees(np.arctan2(a[0], -a[1])) % 360:.0f}°")
            for b in (0, -1):
                if d[b] < 0:
                    portes.append(f"{route} finit en ville ({p[b, 0]:.0f}, {p[b, 1]:.0f}), y {p[b, 2]:.0f}")
            ponts += [f"({b['x']}, {b['z']}) y {b['y']}, portée {b['portee']} [{route}]" for b in q["ponts"] if x0 < b["x"] < x1 and z0 < b["z"] < z1]
        t.append("- portes : " + (" ; ".join(portes) or "aucune route"))
        if ponts:
            t.append("- ponts : " + " ; ".join(ponts))
        eaux = []
        for k, q in rivieres.items():
            p, w = np.array(q["points"]) * JEU, np.array(q["largeurs"]) * JEU
            m = np.flatnonzero((p[:, 0] > x0) & (p[:, 0] < x1) & (p[:, 1] > z0) & (p[:, 1] < z1))
            if m.size:
                a, b = m[0], m[-1]
                eaux.append(f"{k} de ({p[a, 0]:.0f}, {p[a, 1]:.0f}) surface {p[a, 2] - 1:.0f} à ({p[b, 0]:.0f}, {p[b, 1]:.0f}) surface {max(p[b, 2] - 1, 0):.0f}, large de {w[a]:.0f} à {w[b]:.0f}")
        for k, q in lacs.items():
            c = np.array(q["c"]) * JEU
            if x0 - q["r"] * JEU < c[0] < x1 + q["r"] * JEU and z0 - q["r"] * JEU < c[1] < z1 + q["r"] * JEU:
                eaux.append(f"{k} centre ({c[0]:.0f}, {c[1]:.0f}), rayon moyen {q['r'] * JEU:.0f}, surface {q['niveau'] * JEU:.0f}")
        if ((eau == 1) & (X >= x0) & (X <= x1) & (Z >= z0) & (Z <= z1)).any():
            bord = dans & (h < 9)
            eaux.append(f"mer, surface 0 ; {int(bord.sum() * case * case / 1e4)} ha de rivage sous 9 studs, bons pour des quais")
        if eaux:
            t.append("- eau : " + " ; ".join(eaux))
        t.append("")
    attendent = [n for n in RECTANGLES if n not in figees]
    t[tete:tete] = [*resume, "", "Pas encore figés : " + (", ".join(attendent) or "aucun") + ".", ""]
    t += ["## La Cave qui respire", "Entrée tranchée par le pilote : (-2864, 4992), sous le grand moulin de Brèchemoulin (sol du Val d'Aube, inchangé). "
          "La position (-3150, 5300) de `carte_orrevane.json` est périmée.", ""]
    t += ["## Routes", "Les 18 routes et la bretelle `porte_sud` sont figées : `docs/carte/routes.json` (`points` : x, z, y du sol fini tous les 14 studs ;",
          "`ponts` : milieu, tablier, portée ; `largeur`). Le même tracé est dans `src/shared/data/carte/Routes.lua`.", ""]
    for chemin in ((".claude", "branchement", "relief.md"), ("docs", "refonte", "RELIEF_VILLES.md")):  # Atelier lit le second
        with open(os.path.join(RACINE, *chemin), "w", encoding="utf-8", newline="") as f:
            f.write("\n".join(t))
    print("\n".join(t))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
