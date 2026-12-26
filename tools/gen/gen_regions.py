#!/usr/bin/env python3
"""Génère src/shared/data/RegionMap.lua (les dix régions, leurs villes, leurs lieux et leurs frontières).

Entrées, jamais modifiées :
  docs/plan_directeur/donnees/carte_orrevane.json  noms, niveaux, villes, lieux (échelle 1) ;
  simulations/carte/sortie/plan_champs.npz         grille des régions du plan dessiné (échelle 2) ;
  docs/carte/plan_regions.json                     ordre des régions dans cette grille.
Sortie toujours identique pour les mêmes entrées. Lancer : python3 tools/gen/gen_regions.py
"""
import json
import os

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")

# Secret d'auteur (plan directeur §3) : identifiant et nom complets de la carte -> version que le joueur peut voir.
NOMS_PUBLICS = {"ferme_des_sorel": ("ferme_brulee", "Ferme brûlée")}
# Table de correspondance (REFONTE_CARTE §9.3). La Côte des Brisants n'a pas d'ancienne région.
OLD = {
    "val_d_aube": "rives", "marches_sylvestres": "sylve_grise", "basses_fanges": "brume_noire",
    "steppes_d_ocre": "champs_de_sel", "mer_de_sable": "sablerune", "terres_de_braise": "cendres_vives",
    "couronne_blanche": "couronne_blanche", "verte_demesure": "col_noir", "confins_brises": "antique_couronne",
}


def load(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as f:
        return json.load(f)


def q(text):
    return json.dumps(text, ensure_ascii=False)


def main():
    carte = load("docs", "plan_directeur", "donnees", "carte_orrevane.json")
    ids = [r["id"] for r in load("docs", "carte", "plan_regions.json")["regions"]]
    champs = np.load(os.path.join(ROOT, "simulations", "carte", "sortie", "plan_champs.npz"))
    reg = champs["region_idx"]
    scale = carte["echelle_du_plan_dessine"]
    half = float(champs["ext"][0]) * scale
    n = reg.shape[0]
    step = 2 * half / (n - 1)
    axis = np.linspace(-half, half, n)
    x, z = np.meshgrid(axis, axis)
    # Même correction que simulations/carte/villes_routes.py : la crête de la Dorsale Boréale est la frontière.
    crest = np.interp(x, [-18000, -9000, 0, 9000, 16500], [-15000, -16500, -16000, -17000, -14500])
    reg = np.where((reg == ids.index("marches_sylvestres")) & (z < crest), ids.index("couronne_blanche"), reg)

    order = [r["id"] for r in carte["regions"]]
    out = [
        "--!strict",
        "-- FICHIER GÉNÉRÉ par tools/gen/gen_regions.py : ne pas modifier à la main.",
        "-- Les dix régions du premier continent, leurs villes, leurs lieux et leurs frontières (échelle 1).",
        "",
        "-- stylua: ignore",
        "export type Region = { id: string, name: string, minLevel: number, maxLevel: number, oldId: string? }",
        "-- stylua: ignore",
        "export type Town = { id: string, name: string, kind: string, x: number, z: number, radius: number, region: string }",
        "export type Place = { id: string, name: string, kind: string, x: number, z: number, region: string }",
        "",
        "local RegionMap = {}",
        "",
        "-- Ordre des régions : les numéros de la grille (1 à 10) renvoient à cette liste.",
        "-- stylua: ignore",
        "RegionMap.regions = {",
    ]
    for r in carte["regions"]:
        old = q(OLD[r["id"]]) if r["id"] in OLD else "nil"
        out.append("\t{ id = %s, name = %s, minLevel = %d, maxLevel = %d, oldId = %s }," % (
            q(r["id"]), q(r["nom"]), r["niveaux"][0], r["niveaux"][1], old))
    out += ["} :: { Region }", "", "-- stylua: ignore", "RegionMap.towns = {"]
    for t in carte["villes"]:
        out.append("\t{ id = %s, name = %s, kind = %s, x = %d, z = %d, radius = %d, region = %s }," % (
            q(t["id"]), q(t["nom"]), q(t["type"]), t["x"], t["z"], t["rayon"], q(t["region"])))
    out += ["} :: { Town }", "", "-- stylua: ignore", "RegionMap.places = {"]
    for p in carte["lieux"]:
        # Ce fichier part chez les joueurs : un nom que le récit garde pour plus tard y prend son nom public.
        if p["id"] in NOMS_PUBLICS:
            p = dict(p, id=NOMS_PUBLICS[p["id"]][0], name=NOMS_PUBLICS[p["id"]][1], nom=NOMS_PUBLICS[p["id"]][1])
        out.append("\t{ id = %s, name = %s, kind = %s, x = %d, z = %d, region = %s }," % (
            q(p["id"]), q(p["nom"]), q(p["categorie"]), p["x"], p["z"], q(p["region"])))
    out += [
        "} :: { Place }", "",
        "-- Grille : case (colonne, ligne) centrée sur (origin + colonne * cell, origin + ligne * cell), base 0.",
        "RegionMap.origin = %d" % round(-half),
        "RegionMap.cell = %.6f" % step,
        "RegionMap.size = %d" % n,
        "",
        "-- Une ligne par rangée, en suites : { dernière colonne, numéro de région (0 = mer), ... }.",
        "-- stylua: ignore",
        "RegionMap.rows = {",
    ]
    for i in range(n):
        row = [(order.index(ids[v]) + 1) if v >= 0 else 0 for v in reg[i]]
        runs = []
        for j in range(n):
            if j == n - 1 or row[j + 1] != row[j]:
                runs += [j, row[j]]
        out.append("\t{%s}," % ",".join(map(str, runs)))
    out += ["} :: { { number } }", "", "return RegionMap", ""]
    with open(os.path.join(ROOT, "src", "shared", "data", "RegionMap.lua"), "w", encoding="utf-8", newline="") as f:
        f.write("\n".join(out))
    print("RegionMap.lua écrit : %d villes, %d lieux, grille %d" % (len(carte["villes"]), len(carte["lieux"]), n))


if __name__ == "__main__":
    main()
