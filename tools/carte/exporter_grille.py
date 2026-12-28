"""Exporte la carte dessinée (simulations/carte) vers des ModuleScripts lisibles par le jeu.

Entrées : simulations/carte/sortie/{hauteur,biomes}.npy, plan_champs.npz, docs/carte/{rivieres,lacs,routes}.json.
Sorties : src/shared/data/carte/{init,Hauteur1..N,Biomes,Eaux,Routes}.lua, lues par src/shared/logic/CarteRelief.lua.
Les régions ont leur propre grille (src/shared/data/RegionMap.lua, tools/gen/gen_regions.py).
La carte est dessinée à l'échelle double : positions ET hauteurs sont multipliées par 0,5 ici, une fois pour toutes.

Codage (texte, un symbole = un caractère parmi 93, sans guillemet ni barre oblique inverse) :
- hauteur : écart à la prédiction plane (ouest + nord - nord-ouest), en pas de 0,5 stud.
  0..88 : écart - 44 ; 89 : suite d'écarts nuls, longueur dans le symbole suivant ; 90 : valeur absolue sur 2 symboles.
- biomes : valeur seule (v), ou v + 46 suivi de la longueur de la suite.

Usage : python tools/carte/exporter_grille.py [--mesures]
        python tools/carte/exporter_grille.py --zone X0 X1 Z0 Z1 FICHIER   (extrait seul, pour un essai dans Studio)
"""
import json
import os
import re
import sys

import numpy as np
from scipy import ndimage as ndi

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SORTIE = os.path.join(RACINE, "simulations", "carte", "sortie")
DOCS = os.path.join(RACINE, "docs", "carte")
DEST = os.path.join(RACINE, "src", "shared", "data", "carte")
JEU = 0.5            # échelle du jeu / échelle du dessin
PAS = 0.5            # précision des hauteurs (studs)
BASE_H = -400.0      # hauteur du code 0 (studs)
PAS_HORIZON = 64     # précision des reliefs lointains (studs) : 45 niveaux jusqu'à 2 800
MAX_CAR = 175_000    # Roblox refuse un script de plus de 200 000 caractères
ALPHABET = "".join(chr(c) for c in range(32, 127) if chr(c) not in '"\\')
ZERO, SUITE, ABSOLU, SAUT = 44, 89, 90, 46
ENTETE = "--!strict\n-- GÉNÉRÉ par tools/carte/exporter_grille.py : ne pas éditer à la main (relancer le script).\n"


def coder_hauteurs(q):
    p = np.zeros_like(q)
    p[1:, 1:] = q[1:, :-1] + q[:-1, 1:] - q[:-1, :-1]
    p[0, 1:] = q[0, :-1]
    p[1:, 0] = q[:-1, 0]
    ecarts, valeurs, out, i = (q - p).ravel(), q.ravel(), [], 0
    while i < len(ecarts):
        e = int(ecarts[i])
        if e == 0:
            j = i
            while j < len(ecarts) and ecarts[j] == 0 and j - i < 92:
                j += 1
            if j - i >= 3:
                out.append(ALPHABET[SUITE] + ALPHABET[j - i])
                i = j
                continue
        if abs(e) <= ZERO:
            out.append(ALPHABET[e + ZERO])
        else:
            out.append(ALPHABET[ABSOLU] + ALPHABET[int(valeurs[i]) // 93] + ALPHABET[int(valeurs[i]) % 93])
        i += 1
    return "".join(out)


def coder_suites(v):
    v, out, i = v.ravel(), [], 0
    while i < len(v):
        j = i
        while j < len(v) and v[j] == v[i] and j - i < 92:
            j += 1
        if j - i >= 2:
            out.append(ALPHABET[int(v[i]) + SAUT] + ALPHABET[j - i])
        else:
            out.append(ALPHABET[int(v[i])])
        i = j
    return "".join(out)


def ecrire(nom, texte):
    with open(os.path.join(DEST, nom), "w", encoding="utf-8", newline="") as f:
        f.write(texte)
    print(f"{nom:14} {len(texte):>8} caractères")


def reduire(points, tol):
    """Douglas-Peucker sur (x, z, niveau, largeur) : retire les points inutiles d'un tracé."""
    garde, pile = {0, len(points) - 1}, [(0, len(points) - 1)]
    while pile:
        a, b = pile.pop()
        if b - a < 2:
            continue
        t = np.linspace(0, 1, b - a + 1)[1:-1, None]
        d = np.abs(points[a + 1:b] - (points[a] + (points[b] - points[a]) * t)) / tol
        k = int(np.argmax(d.max(axis=1)))
        if d.max() > 1:
            garde.add(a + 1 + k)
            pile += [(a, a + 1 + k), (a + 1 + k, b)]
    return points[sorted(garde)]


def lire_biomes():
    source = open(os.path.join(RACINE, "simulations", "carte", "biomes.py"), encoding="utf-8").read()
    slugs = re.findall(r'^    \("([a-z_]+)", "', source, re.M)
    biomes = np.load(os.path.join(SORTIE, "biomes.npy")).astype(int)
    return slugs, np.where(biomes == 255, 0, biomes + 1)  # 0 = mer, sinon numéro Lua


def lire_rivieres():
    for nom, r in json.load(open(os.path.join(DOCS, "rivieres.json"), encoding="utf-8")).items():
        p = np.column_stack([np.array(r["points"]), np.array(r["largeurs"])]) * JEU
        yield nom, reduire(p, np.array([1.5, 1.5, 0.25, 3.0]))


def reduire_route(points, largeur):
    return reduire(np.column_stack([np.array(points), np.full(len(points), largeur)]), np.array([1.6, 1.6, 0.5, 1.0]))


def lire_routes():
    """Type, largeur et tracé (x, z, altitude du sol fini) de chaque route, réduit par tracer_routes.py : la réduction
    des tronçons du Val d'Aube reste celle qui a servi à les sculpter."""
    for nom, r in json.load(open(os.path.join(DOCS, "routes.json"), encoding="utf-8")).items():
        for suite in r["reduit"]:
            yield nom, r["type"], np.array(suite)


def lire_calmes():
    """Rectangles à bâtir (villes, bâtiments géants) : les petites bosses du sol y sont effacées. Jamais au Val d'Aube."""
    officiel = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
    for v in officiel["villes"]:
        if v["id"] in ("val_daube", "brechemoulin"):
            continue
        r = v["rayon"] + 100
        yield v["x"] - r, v["x"] + r, v["z"] - r, min(v["z"] + r, 1652) if v["id"] == "aureval" else v["z"] + r
    for b in officiel["batiments_geants"]:
        a, c = b["emprise"][0] / 2 + 400, b["emprise"][1] / 2 + 400
        yield b["x"] - a, b["x"] + a, b["z"] - c, b["z"] + c


def lire_figes():
    """Rectangles au sol définitif et bords de route : la rive d'un lac n'y change plus (simulations/carte/rives.py)."""
    sys.path.insert(0, os.path.join(RACINE, "simulations", "carte"))
    import rives
    lacs = json.load(open(os.path.join(DOCS, "lacs.json"), encoding="utf-8")).values()
    return rives.rectangles([(v["c"][0] * JEU, v["c"][1] * JEU, v["r"] * JEU) for v in lacs])


def texte_rects(liste):
    return "{" + ",".join(f"{{x0={a:g},x1={b:g},z0={c:g},z1={d:g}}}" for a, b, c, d in liste) + "}"


def texte_calmes():
    return "{" + ",".join(f"{{x0={a:g},x1={b:g},z0={c:g},z1={d:g}}}" for a, b, c, d in lire_calmes()) + "}"


def ecrire_points(p):
    return ";".join(f"{x:.0f},{z:.0f},{y:.1f},{w:.0f}" for x, z, y, w in p)


def exporter_zone(q, etendue, x0, x1, z0, z1, fichier):
    """Extrait rectangulaire de la grille, au même format : largeurX et largeurZ cases à partir de (gauche, haut)."""
    n = q.shape[0]
    case = 2 * etendue / (n - 1)
    marge = 200  # cubique et frontières dentelées
    j0, i0 = (int((v + etendue - marge) // case) for v in (x0, z0))
    j1, i1 = (int(-(-(v + etendue + marge) // case)) for v in (x1, z1))
    s = np.s_[i0:i1 + 1, j0:j1 + 1]
    slugs, biomes = lire_biomes()
    pb = np.unique(np.concatenate([[0], biomes[s].ravel()]))

    def morceaux(p):
        """Portions d'un tracé qui passent dans la zone, avec un point de plus à chaque bout."""
        dans = (p[:, 0] > x0 - 130) & (p[:, 0] < x1 + 130) & (p[:, 1] > z0 - 130) & (p[:, 1] < z1 + 130)
        k = np.where(dans)[0]
        for g in np.split(k, np.where(np.diff(k) > 1)[0] + 1):
            if g.size:
                yield ecrire_points(p[max(g[0] - 1, 0):g[-1] + 2])

    rivieres = [f'{{id="{nom}",points="{m}"}}' for nom, p in lire_rivieres() for m in morceaux(p)]
    routes = [f'{{id="{nom}",type="{t}",points="{m}"}}' for nom, t, p in lire_routes() for m in morceaux(p)]
    lacs = [f'{{id="{k}",x={v["c"][0] * JEU:g},z={v["c"][1] * JEU:g},r={v["r"] * JEU:g},y={v["niveau"] * JEU:g}}}'
            for k, v in json.load(open(os.path.join(DOCS, "lacs.json"), encoding="utf-8")).items()
            if x0 - v["r"] < v["c"][0] * JEU < x1 + v["r"] and z0 - v["r"] < v["c"][1] * JEU < z1 + v["r"]]
    ch = coder_hauteurs(q[s])
    texte = (f'return{{taille={j1 - j0 + 1},lignes={i1 - i0 + 1},case={case:.6f},gauche={-etendue + j0 * case:.4f},haut={-etendue + i0 * case:.4f},'
             f'etendue={etendue:g},pas={PAS:g},base={BASE_H:g},\nhauteurs={{\n' + "".join(f'"{ch[i:i + 200]}",\n' for i in range(0, len(ch), 200)) + '},\n'
             f'biomes="{coder_suites(np.searchsorted(pb, biomes[s]))}",\n'
             f'eaux={{rivieres={{{",".join(rivieres)}}},lacs={{{",".join(lacs)}}}}},\nroutes={{{",".join(routes)}}},\ncalmes={texte_calmes()},figes={texte_rects(lire_figes())},\n'
             f'nomsBiomes={{{",".join(chr(34) + slugs[b - 1] + chr(34) for b in pb[1:])}}}}}\n')
    with open(fichier, "w", encoding="utf-8", newline="") as f:
        f.write(texte)
    print(f"extrait {j1 - j0 + 1} x {i1 - i0 + 1} cases : {len(texte)} caractères")


def main():
    os.makedirs(DEST, exist_ok=True)
    champs = np.load(os.path.join(SORTIE, "plan_champs.npz"))
    h = np.load(os.path.join(SORTIE, "hauteur.npy")).astype(np.float64) * JEU
    n, etendue = h.shape[0], float(champs["ext"][0]) * JEU
    q = np.round((h - BASE_H) / PAS).astype(np.int64)
    assert q.min() >= 0 and q.max() < 93 * 93

    if "--zone" in sys.argv:
        i = sys.argv.index("--zone")
        return exporter_zone(q, etendue, *map(float, sys.argv[i + 1:i + 5]), sys.argv[i + 5])

    texte = coder_hauteurs(q)
    morceaux = [texte[i:i + MAX_CAR] for i in range(0, len(texte), MAX_CAR)]
    for i, m in enumerate(morceaux, 1):
        ecrire(f"Hauteur{i}.lua", f'{ENTETE}return "{m}"\n')

    slugs, biomes = lire_biomes()
    texte_b = coder_suites(biomes)
    assert len(texte_b) < 180_000 and biomes.max() < SAUT
    ecrire("Biomes.lua", f'{ENTETE}return "{texte_b}"\n')

    # Horizon lointain (logic/Horizon) : le point haut de chaque bloc de 4 x 4 cases, en pas de 64 studs.
    m = n // 4
    hauts = h[:m * 4, :m * 4].reshape(m, 4, m, 4).max(axis=(1, 3))
    niveaux = np.clip(np.round(hauts / PAS_HORIZON), 0, SAUT - 1).astype(np.int64)
    ecrire("Horizon.lua", ENTETE + f'return {{\n\ttaille = {m},\n\tetendue = {etendue:g},\n\tpas = {PAS_HORIZON},\n\tbase = 0,\n\ttexte = "{coder_suites(niveaux)}",\n}}\n')

    lignes = [f'\t{{ id = "{nom}", points = "{ecrire_points(p)}" }},' for nom, p in lire_rivieres()]
    lacs = [f'\t{{ id = "{k}", x = {v["c"][0] * JEU:g}, z = {v["c"][1] * JEU:g}, r = {v["r"] * JEU:g}, y = {v["niveau"] * JEU:g} }},'
            for k, v in json.load(open(os.path.join(DOCS, "lacs.json"), encoding="utf-8")).items()]
    ecrire("Eaux.lua", ENTETE + "-- Rivières : suite de « x,z,altitude du lit,largeur » (studs du jeu), de la source à l'embouchure.\n"
           "return {\n\trivieres = {\n" + "\n".join("\t" + x for x in lignes) + "\n\t},\n\tlacs = {\n"
           + "\n".join("\t" + x for x in lacs) + "\n\t},\n}\n")
    ecrire("Routes.lua", ENTETE + "-- Suite de « x,z,altitude du sol fini,largeur » (studs du jeu). Tracés : tools/carte/tracer_routes.py.\nreturn {\n"
           + "\n".join(f'\t{{ id = "{n}", type = "{t}", points = "{ecrire_points(p)}" }},' for n, t, p in lire_routes()) + "\n}\n")

    liste = "\n".join(f'\t\t"{s}",' for s in slugs)
    ecrire("init.lua", "--!nocheck\n" + ENTETE.split("\n", 1)[1]
           + "-- Grille du premier continent : ligne = z (du nord au sud), colonne = x (d'ouest en est).\n"
           "-- À lire avec src/shared/logic/CarteRelief.lua ; format décrit dans le script.\nreturn {\n"
           f"\ttaille = {n},\n\tetendue = {etendue:g}, -- la grille couvre de -etendue à +etendue (studs)\n"
           f"\tpas = {PAS:g},\n\tbase = {BASE_H:g},\n\thauteurs = {{\n"
           + "\n".join(f'\t\trequire("./carte/Hauteur{i}"),' for i in range(1, len(morceaux) + 1))
           + '\n\t},\n\tbiomes = require("./carte/Biomes"),\n'
           "\teaux = require(\"./carte/Eaux\"),\n\troutes = require(\"./carte/Routes\"),\n"
           "\t-- Terrains à bâtir : le détail fin du sol s'y efface.\n\tcalmes = {\n"
           + "".join(f"\t\t{{ x0 = {a:g}, x1 = {b:g}, z0 = {c:g}, z1 = {d:g} }},\n" for a, b, c, d in lire_calmes()) + "\t},\n"
           "\t-- Sol définitif : villes figées et Val d'Aube.\n\tfiges = {\n"
           + "".join(f"\t\t{{ x0 = {a:g}, x1 = {b:g}, z0 = {c:g}, z1 = {d:g} }},\n" for a, b, c, d in lire_figes()) + "\t},\n"
           f"\tnomsBiomes = {{\n{liste}\n\t}},\n}}\n")
    # Un ancien morceau en trop serait envoyé aux joueurs pour rien.
    for f in os.listdir(DEST):
        m = re.fullmatch(r"Hauteur(\d+)\.lua", f)
        if m and int(m[1]) > len(morceaux):
            os.remove(os.path.join(DEST, f))
    total = sum(os.path.getsize(os.path.join(DEST, f)) for f in os.listdir(DEST))
    print(f"total {total / 1e6:.2f} Mo, {len(morceaux)} morceaux de hauteur, case de {2 * etendue / (n - 1):.1f} studs")

    if "--mesures" in sys.argv:
        terre = champs["land"]
        for m in (n, 683, 512, 341):
            c = np.linspace(0, n - 1, m)
            ii, jj = np.meshgrid(c, c, indexing="ij")
            g = ndi.map_coordinates(h if m == n else ndi.gaussian_filter(h, 0.35 * (n - 1) / (m - 1)), [ii, jj], order=1)
            g = np.round((g - BASE_H) / PAS)
            f = np.arange(n) * (m - 1) / (n - 1)
            a, b = np.meshgrid(f, f, indexing="ij")
            e = np.abs(ndi.map_coordinates(g * PAS + BASE_H, [a, b], order=3, mode="nearest") - h)[terre]
            print(f"{m:5} cases ({2 * etendue / (m - 1):.0f} studs) : {len(coder_hauteurs(g.astype(np.int64))):>7} caractères, "
                  f"{m * m * 2 / 2**20:.2f} Mo en mémoire, écart moyen {e.mean():.2f}, 95 % {np.percentile(e, 95):.1f}, max {e.max():.0f}")


if __name__ == "__main__":
    main()
