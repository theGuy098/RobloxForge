#!/usr/bin/env python3
"""Assemble art/export/rigs_fiches/*.json en src/shared/data/monstres/rigs_fiches.lua (ne pas modifier à la main)."""
import json, pathlib
R = pathlib.Path(__file__).resolve().parents[2]
cfg = json.loads((R / "tools/monstres/rig_config.json").read_text())
L = ["--!strict",
     "-- Généré par tools/monstres/gen_rigs_fiches.py : ne pas modifier à la main.",
     "-- Rigs des 38 monstres modélisés d'après les fiches : morphotype (squelettes.lua), pivots des articulations",
     "-- et centres des maillages « Monstre_<id>__<Articulation>__<rôle> » (art/export/rigs_fiches/<id>.glb).",
     "-- Repère de Blender, comme rigs.lua : 1 unité = 1 mètre du modèle, Z haut, le monstre regarde vers -Y,",
     "-- sa gauche est +X, origine = Racine (au sol, au centre du tronc). Vers le repère du jeu : Vector3.new(-x, z, y).",
     "-- `style` et `allure` : réglages conseillés du M1 et de la marche (styles.lua).",
     "", "export type Point = { number }",
     "export type RigFiche = {",
     "\tmorphotype: string,", "\thauteur: number,", "\tstyle: string,", "\tallure: string,",
     "\tpivots: { [string]: Point },", "\tparties: { [string]: { [string]: Point } },", "}", "",
     "local RigsFiches: { [string]: RigFiche } = {"]
def pt(p): return "{ " + ", ".join(f"{x:g}" for x in p) + " }"
for f in sorted((R / "art/export/rigs_fiches").glob("*.json"), key=lambda p: json.loads(p.read_text())["numero"]):
    d = json.loads(f.read_text()); c = cfg[f"{d['numero']:02d}"]
    L.append(f"\t{d['id']} = {{")
    L.append(f"\t\tmorphotype = \"{d['morphotype']}\", hauteur = {d['hauteur']:g}, style = \"{c['style']}\", allure = \"{c['allure']}\",")
    L.append("\t\tpivots = {")
    for b, p in d["pivots"].items(): L.append(f"\t\t\t{b} = {pt(p)},")
    L.append("\t\t},"); L.append("\t\tparties = {")
    for b, roles in d["parties"].items():
        L.append(f"\t\t\t{b} = {{ " + ", ".join(f"{r} = {pt(p)}" for r, p in roles.items()) + " },")
    L.append("\t\t},"); L.append("\t},")
L += ["}", "", "return RigsFiches", ""]
out = R / "src/shared/data/monstres/rigs_fiches.lua"
out.write_text("\n".join(L))
print(out, len(L), "lignes")
