#!/usr/bin/env python3
"""Planche de contrôle : tous les rigs au repos, couleurs réelles et couleurs par articulation (cap, affectation)."""
import json, subprocess, pathlib, os, sys
from PIL import Image, ImageDraw
R = pathlib.Path(__file__).resolve().parents[2]
tmp = pathlib.Path("/tmp/claude-0/s/968063736133/scratchpad/prev"); tmp.mkdir(exist_ok=True, parents=True)
ids = sys.argv[1:] or [p.stem for p in sorted((R/"art/export/rigs_fiches").glob("*.json"))]
ids = sorted(ids, key=lambda i: json.loads((R/f"art/export/rigs_fiches/{i}.json").read_text())["numero"])
(tmp/"repos.jsonl").write_text('{"anim":"repos","i":0,"pose":{}}\n')
cells = []
for i in ids:
    for mode, vue in (("0", "cote"), ("1", "cote"), ("1", "dessus")):
        out = tmp/"qa"/f"{i}_{mode}_{vue}"
        subprocess.run([str(R/"tools/blender/blender"), "--background", "--python", str(R/"tools/monstres/preview_rig_blender.py"), "--", i, str(tmp/"repos.jsonl"), str(out), vue],
                       check=True, capture_output=True, env={**os.environ, **({"DEBUG_BONES": "1"} if mode == "1" else {})})
    cells.append((i, [Image.open(tmp/"qa"/f"{i}_{m}_{v}"/"repos_00.png") for m, v in (("0","cote"),("1","cote"),("1","dessus"))]))
per = 6
for k in range(0, len(cells), per):
    lot = cells[k:k+per]
    w, h = lot[0][1][0].size
    f = Image.new("RGB", (w*3, h*len(lot)), "white")
    for r, (i, ims) in enumerate(lot):
        for c, im in enumerate(ims): f.paste(im, (c*w, r*h))
        ImageDraw.Draw(f).text((6, r*h+4), i, fill=(0,0,0))
    (R/"art/export/rigs_fiches"/f"qa_{k//per+1}.png").parent.mkdir(exist_ok=True)
    f.save(R/"art/export/rigs_fiches"/f"qa_{k//per+1}.png")
print("ok")
