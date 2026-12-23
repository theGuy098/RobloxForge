"""Écrit docs/chantiers/SUIVI_3D.md à partir de docs/chantiers/suivi_3d.json (un lot par entrée) et des contrôles.

python3 tools/blender/suivi_3d.py
Un lot marqué PRÊT dont un modèle a encore une erreur au contrôle Studio est refusé.
"""
import json, os
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
lots = json.load(open(R + "/docs/chantiers/suivi_3d.json")); lignes, refus = [], []
for l in lots:
    d = f"art/export/carte/{l['domaine']}"; chemin = f"{R}/{d}/controle_studio.json"
    c = json.load(open(chemin)) if os.path.exists(chemin) else {}
    pre = tuple(l.get("prefixes", [])); exacts = set(l.get("modeles", []))
    noms = [f[:-4] for f in sorted(os.listdir(f"{R}/{d}")) if f.endswith(".glb") and (f[:-4].split("_LOD")[0] in exacts or (pre and f.startswith(pre)))]
    pleins = [n for n in noms if "_LOD" not in n]
    if l["statut"] == "PRÊT":
        refus += [f"{l['lot']} : {n} {c.get(n, {}).get('erreurs', 'jamais contrôlé')}" for n in noms if c.get(n, {"erreurs": ["x"]})["erreurs"]]
    tri = sum(c.get(n, {}).get("triangles", 0) for n in pleins)
    apercus = ", ".join(f"[{i + 1}](../../art/preview/carte/{a})" for i, a in enumerate(l.get("apercus", [])))
    mods = ", ".join([f"`{p}*`" for p in l.get("prefixes", [])] + [f"`{m}`" for m in l.get("modeles", [])])
    lignes.append(f"| **{l['statut']}** | {l['lot']} | `{l['domaine']}/` : {mods} | {len(pleins)} | {tri // 1000} k | {apercus} | {l['date']} | {l.get('note', '')} |")
open(R + "/docs/chantiers/SUIVI_3D.md", "w").write("""# Suivi des lots 3D (session Atelier)

Fichier écrit par `tools/blender/suivi_3d.py` depuis `suivi_3d.json` : ne pas le modifier à la main.
Studio importe seulement les lots `PRÊT` : regardés en image, puis passés au contrôle des règles de Studio (envers des faces, pièces, poids, matériaux) sans erreur. **Rien n'a été essayé dans Roblox Studio ici.** Les réponses vont dans `RETOURS_STUDIO.md`.

Dossier : `art/export/carte/`. Triangles : somme des modèles complets, sans les versions lointaines (`_LOD1`, `_LOD2`).

| État | Lot | Fichiers | Modèles | Triangles | Aperçus | Date | Note |
|---|---|---|---|---|---|---|---|
""" + "\n".join(lignes) + "\n")
print("\n".join(refus) or "suivi écrit, aucun refus"); raise SystemExit(bool(refus))
