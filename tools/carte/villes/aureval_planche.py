"""Planche vue de haut des quartiers d'Auréval, d'après les JSON d'aureval_plan.luau.
Usage : python tools/carte/villes/aureval_planche.py <dossier des JSON> <dossier de sortie>"""
import json, math, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ENTREE, SORTIE = map(pathlib.Path, sys.argv[1:3])
T, SUR = 1400, 2
TITRES = {"portes": "Quartier des Portes", "grand_marche": "Grand Marché", "enclumes": "Quartier des Enclumes", "faubourg_sud": "Faubourg de la Halte", "faubourg_nord": "Faubourg des Tilleuls"}
TOITS = {"colombage": "#b5563c", "marchand": "#3f8f7c", "forge": "#6b5a6e", "noble": "#4d6fb0"}
STYLE = {b["id"]: b["style"] for b in json.load(open("art/export/premium/villes/ville.json", encoding="utf8"))["batiments"]}


def police(t):
    try:
        return ImageFont.truetype("arial.ttf", t)
    except OSError:
        return ImageFont.load_default()


for f in sorted(ENTREE.glob("plan_*.json")):
    d = json.loads(f.read_text(encoding="utf8"))
    p, lieu, R, n = d["plan"], d["lieu"], d["demi"], d["grille"]
    e, cx, cz = T * SUR / (2 * R), lieu["centre"]["x"], lieu["centre"]["z"]
    X = lambda x, z: ((x - cx + R) * e, (z - cz + R) * e)
    h = np.array(d["relief"]).reshape(n, n)
    pas = 2 * R / (n - 1)
    gz, gx = np.gradient(h, pas)
    raide = np.hypot(gx, gz)
    c = np.stack([148 + 0 * h, 170 + 0 * h, 112 + 0 * h], -1) - (gx + gz)[..., None] * 90
    c[raide > 0.6] = c[raide > 0.6] * 0.35 + np.array([128, 118, 110]) * 0.65
    im = Image.fromarray(np.clip(c, 0, 255).astype("u1")).resize((T * SUR, T * SUR), Image.BICUBIC)
    dr = ImageDraw.Draw(im)
    niveaux = np.floor(np.asarray(Image.fromarray(h.astype("f4")).resize((700, 700), Image.BICUBIC)) / 10)
    q = T * SUR / 700
    for i, j in zip(*np.where((niveaux != np.roll(niveaux, 1, 0)) | (niveaux != np.roll(niveaux, 1, 1)))):
        if i and j:
            dr.rectangle([j * q, i * q, j * q + 2, i * q + 2], fill="#75805e")

    def rect(b, w=None, dd=None, dz=0.0):
        w, dd = w or b["w"], dd or b["d"]
        co, s = math.cos(b["yaw"]), math.sin(b["yaw"])
        return [X(b["x"] + co * a + s * v, b["z"] - s * a + co * v)
                for a, v in ((-w / 2, -dd / 2 + dz), (w / 2, -dd / 2 + dz), (w / 2, dd / 2 + dz), (-w / 2, dd / 2 + dz))]

    def rond(x, z, r, coul, bord=None):
        a, b = X(x, z)
        dr.ellipse([a - r * e, b - r * e, a + r * e, b + r * e], fill=coul, outline=bord, width=3)

    for b in p["batiments"]:
        if b["jardin"]:
            dr.polygon(rect(b, None, b["jardin"], b["d"] / 2 + b["jardin"] / 2), fill="#88a862")
    for coul, plus in (("#6f6657", 2), ("#d8cdb6", 0)):
        for r in sorted(p["rues"], key=lambda r: -r["rang"]):
            pts = [X(a["x"], a["z"]) for a in r["points"]]
            w = int((r["largeur"] + plus) * e)
            dr.line(pts, fill=coul, width=w, joint="curve")
            for a, b in (pts[0], pts[-1]):
                dr.ellipse([a - w / 2, b - w / 2, a + w / 2, b + w / 2], fill=coul)
    # Pente des rues : tronçons de plus de 0,25 en rouge.
    alt = lambda x, z: h[min(n - 1, max(0, round((z - cz + R) / pas))), min(n - 1, max(0, round((x - cx + R) / pas)))]
    for r in p["rues"]:
        g = r["points"]
        for i in range(0, len(g) - 6, 6):
            a, b = g[i], g[i + 6]
            if abs(alt(a["x"], a["z"]) - alt(b["x"], b["z"])) / max(math.hypot(a["x"] - b["x"], a["z"] - b["z"]), 8) > 0.25:
                dr.line([X(a["x"], a["z"]), X(b["x"], b["z"])], fill="#d0422c", width=int(4 * e))
    rond(p["place"]["x"], p["place"]["z"], p["place"]["r"], "#efe3c8", "#8d8068")
    for q_ in p["parcs"]:
        rond(q_["x"], q_["z"], q_["r"], "#efe3c8" if q_.get("pave") else "#6fa157")
    for a in p["arbres"]:
        rond(a["x"], a["z"], 4, "#3f7038")
    for b in p["batiments"]:
        public = b["role"] == "public"
        coul = TOITS[STYLE[b["modele"]]]
        dr.polygon(rect(b), fill="#f6d873" if public else coul, outline="#2f2622", width=5 if public else 3)
        co, s, w = math.cos(b["yaw"]), math.sin(b["yaw"]), b["w"] / 2
        dr.line([X(b["x"] - co * w, b["z"] + s * w), X(b["x"] + co * w, b["z"] - s * w)], fill="#2f2622", width=2)
    for x in lieu["fixes"]:
        dr.polygon(rect(dict(x, yaw=math.radians(x["yaw"]))), fill="#e9b7ff", outline="#7a2aa0", width=6)
    im = im.resize((T, T), Image.LANCZOS)
    dr = ImageDraw.Draw(im)
    dr.rectangle([0, 0, T, 36], fill="#201c18")
    dr.text((10, 8), f"{TITRES[lieu['id']]} : {len(p['batiments'])} bâtiments, {len(p['rues'])} rues, {len(d['defauts'])} défaut | "
            f"jaune : public ; violet : réservé à Atelier ; rouge : rue raide | sol {h.min():.0f} à {h.max():.0f} | trait 100 studs, nord en haut", fill="white", font=police(17))
    for v in p["rues"]:
        if v["rang"] == 1 and not v["nom"].startswith(("Rue ", "Impasse")) or v["rang"] == 1:
            g = v["points"][len(v["points"]) * 2 // 3]
            a, b = X(g["x"], g["z"])
            dr.text((a / SUR, b / SUR), v["nom"], fill="white", stroke_width=3, stroke_fill="#201c18", font=police(17), anchor="mm")
    k = 100 * e / SUR
    dr.line([T - 30 - k, T - 20, T - 30, T - 20], fill="black", width=5)
    SORTIE.mkdir(parents=True, exist_ok=True)
    im.save(SORTIE / f"plan_{lieu['id']}.jpg", quality=88)
    print(SORTIE / f"plan_{lieu['id']}.jpg")
