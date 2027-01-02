"""Construit une monture avec le kit du bestiaire, sans rien écrire dans art/export/bestiaire.
    bash tools/verrou_blender.sh blender -b -P art/blender/montures/kit_montures.py -- <id> [--vues "90,3 0,3"] [--exporter]
Sans --exporter : planche d'aperçu dans RF_MONTURES_ESSAIS. Avec : GLB, texture et rig.json (assise du cavalier comprise) dans art/export/montures/<id>/."""
import importlib
import json
import os
import shutil
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.normpath(os.path.join(ICI, "..", "..", ".."))
ESSAIS = os.environ.get("RF_MONTURES_ESSAIS") or os.path.join(RACINE, "art", "blender", "montures", "_essais")
os.environ["RF_BESTIAIRE_ESSAIS"] = ESSAIS
for d in (os.path.join(ICI, "..", "monstres_v2"), os.path.join(ICI, "..", "bestiaire"), ICI):
    sys.path.insert(0, os.path.normpath(d))
import bpy  # noqa: E402
import numpy as np  # noqa: E402

import kit  # noqa: E402
import kit_export  # noqa: E402
import kit_rendu as rendu  # noqa: E402
import kit_sculpture as sculpture  # noqa: E402


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    ident = a[0]
    dire = kit.Rapport()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mod = importlib.import_module(ident)
    mod.MATIERES["joint"] = {**mod.MATIERES["robe"], "ombre": 0, "arete": 0}      # replis du dos : couleur de la robe, sans ombre peinte
    morphos = json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"), encoding="utf-8"))
    m, S, sq, msg = sculpture.construire(mod, morphos)
    for g, t in msg:
        if not any(x in t for x in ("Assise", "Garrot", "Etrier", "Mors")):
            dire(g, t)
    pieces = kit.controle_modele(mod, S, m, sq, dire)
    os.makedirs(os.path.join(ESSAIS, ident), exist_ok=True)
    cote = 1024
    px = float(np.sqrt(S.aire[~S.est_lueur].sum() / (0.55 * cote ** 2)))
    if "--exporter" not in a:
        occ = rendu.Occlusion(S, 40, 192)
        if "--vues" in a:
            kit.vues_libres(mod, S, a[a.index("--vues") + 1], os.path.join(ESSAIS, ident, "vues.png"), occ, px, 480)
        else:
            kit.planche(mod, S, m, os.path.join(ESSAIS, ident, "apercu.png"), occ=occ, taille=1000, px=px)
        return
    # racine provisoire : le kit y écrit comme dans le bestiaire, seul le résultat est copié chez les montures
    prov = os.path.join(ESSAIS, "racine")
    os.makedirs(prov, exist_ok=True)
    if not os.path.exists(os.path.join(prov, "tools")):
        os.symlink(os.path.join(RACINE, "tools"), os.path.join(prov, "tools"))
    kit_export.exporter(mod, S, m, sq, pieces, cote, px, prov, dire, kit.etape)
    src, dst = os.path.join(prov, "art", "export", "bestiaire", ident), os.path.join(RACINE, "art", "export", "montures", ident)
    os.makedirs(dst, exist_ok=True)
    rig = json.load(open(os.path.join(src, "rig.json"), encoding="utf-8"))
    pivots = {x["nom"]: x["pivot"] for x in rig["articulations"]}
    p = kit_export.vers_jeu(m.pivots["Assise"])
    rig["cavalier"] = {"articulation": "Colonne", "assise": p, "c0": [round(u - v, 4) for u, v in zip(p, pivots["Colonne"])],
                       "note": "dessus du siège, repère du jeu ; y poser le bas du LowerTorso d'un avatar R15 de 5 studs, assis, jambes de part et d'autre"}
    rig["harnais"] = {n: [round(abs(v), 4) if k == 0 else v for k, v in enumerate(kit_export.vers_jeu(m.pivots[q]))] for n, q in (("pied", "Etrier"), ("mors", "Mors"))}   # côté droit, repère du jeu ; pied : dessus de la planche
    rig["garrot"] = round(float(m.pivots["Garrot"].z), 3)
    kit_export.ecrire(os.path.join(dst, "rig.json"), rig)
    for f in (f"{ident}.glb", f"{ident}.png"):
        shutil.copy(os.path.join(src, f), dst)
    print(f"== {ident} : {len(dire.erreurs)} erreur(s)", dire.erreurs, "assise", p, "garrot", rig["garrot"])


main()
