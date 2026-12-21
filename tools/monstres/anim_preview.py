#!/usr/bin/env python3
"""Aperçu des animations d'un monstre riggé : planche-contact par animation.

python3 tools/monstres/anim_preview.py <id> [--anims marche,course,m1,...] [--images 6] [--vue cote]
Pose = module Luau du morphotype (src/shared/logic/monstres/poses), exécuté avec le CLI Luau ;
rendu = Blender (tools/monstres/preview_rig_blender.py). Sortie : art/export/rigs_fiches/apercus/<id>/<anim>.png
"""
import argparse, json, pathlib, subprocess, sys, os
from PIL import Image, ImageDraw

RACINE = pathlib.Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument("id")
ap.add_argument("--anims", default="repos,marche,course,m1,charge_prepare,charge,cone_prepare,cone_frappe,reaction,mort")
ap.add_argument("--images", type=int, default=6)
ap.add_argument("--vue", default="cote")
a = ap.parse_args()
LUAU = os.environ.get("LUAU", "/tmp/claude-0/s/968063736133/scratchpad/luaubin/luau")
rig = json.loads((RACINE / "art/export/rigs_fiches" / f"{a.id}.json").read_text())
cfg = json.loads((RACINE / "tools/monstres/rig_config.json").read_text()).get(f"{rig['numero']:02d}", {})
anims = a.anims.split(",")
lua = RACINE / "tools/monstres/lua"
(lua / "dump_params.luau").write_text(
    "return {\n morphotype = %r, images = %d, amplitude = 1, posture = %s,\n style = %s, allure = %s,\n anims = {%s},\n duree = {},\n variante = {},\n}\n"
    % (rig["morphotype"], a.images, cfg.get("posture", 0), json.dumps(cfg.get("style")).replace("null", "nil"),
       json.dumps(cfg.get("allure")).replace("null", "nil"), ",".join(json.dumps(x) for x in anims)))
tmp = pathlib.Path("/tmp/claude-0/s/968063736133/scratchpad/prev")
tmp.mkdir(parents=True, exist_ok=True)
poses = tmp / f"{a.id}_poses.jsonl"
r = subprocess.run([LUAU, str(lua / "dump_poses.luau")], capture_output=True, text=True, cwd=str(RACINE))
if r.returncode:
    sys.exit(r.stdout + r.stderr)
poses.write_text(r.stdout)
sortie = tmp / a.id
for f in sortie.glob("*.png") if sortie.exists() else []:
    f.unlink()
subprocess.run([str(RACINE / "tools/blender/blender"), "--background", "--python", str(RACINE / "tools/monstres/preview_rig_blender.py"),
                "--", a.id, str(poses), str(sortie), a.vue], check=True, capture_output=True)
final = RACINE / "art/export/rigs_fiches/apercus" / a.id
final.mkdir(parents=True, exist_ok=True)
for anim in anims:
    imgs = [Image.open(sortie / f"{anim}_{i:02d}.png") for i in range(a.images)]
    w, h = imgs[0].size
    cols = min(3, a.images)
    rows = (a.images + cols - 1) // cols
    feuille = Image.new("RGB", (w * cols, h * rows))
    for i, im in enumerate(imgs):
        feuille.paste(im, ((i % cols) * w, (i // cols) * h))
    ImageDraw.Draw(feuille).text((6, 4), f"{a.id} {anim}", fill=(0, 0, 0))
    feuille.save(final / f"{anim}.png")
print("ok", final)
