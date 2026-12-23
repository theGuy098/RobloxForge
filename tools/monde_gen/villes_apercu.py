"""Dessine vus du dessus les plans écrits par villes_plan.luau.
Usage : python tools/monde_gen/villes_apercu.py [dossier]"""
import json, math, pathlib, sys
from PIL import Image, ImageDraw, ImageFont

DOSSIER = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "art/preview/premium/villes")
TAILLE, SUR = 1500, 2
STYLES = {"vieille ville": "#b5563c", "quartier des marchands": "#c98a3a", "quartier haut": "#5f7fa8",
          "quartier des forges": "#7d5a4a", "faubourg nord": "#a8664f", "faubourg sud": "#94724a"}
CULTURES = {"ble": "#d9bd5a", "labour": "#94714c", "potager": "#7fa04c", "verger": "#6f9a55", "pature": "#a5be6d"}


def police(t):
    try:
        return ImageFont.truetype("arial.ttf", t)
    except OSError:
        return ImageFont.load_default()


def dessine(f):
    d = json.loads(f.read_text(encoding="utf8"))
    p, lieu, R = d["plan"], d["lieu"], d["demi"]
    T = TAILLE * SUR
    e = T / (2 * R)
    cx, cz = lieu["centre"]["x"], lieu["centre"]["z"]
    X = lambda x, z: ((x - cx + R) * e, (z - cz + R) * e)
    n = 96
    fond = Image.new("RGB", (n, n))
    px, H = fond.load(), d["relief"]
    for k in range(n):
        for i in range(n):
            h = H[k * n + i]
            g = H[k * n + min(i + 1, n - 1)] + H[min(k + 1, n - 1) * n + i] - 2 * h
            o = max(-26, min(26, g * 5))
            c = (96, 140, 156) if h < 1 else (214, 200, 160) if h < 4.5 else (150, 172, 112)
            px[i, k] = tuple(int(max(0, min(255, v - o))) for v in c)
    im = fond.resize((T, T), Image.BICUBIC)
    dr = ImageDraw.Draw(im)

    def rect(b, w=None, dd=None, dz=0.0):
        w, dd = w or b["w"], dd or b["d"]
        c, s = math.cos(b["yaw"]), math.sin(b["yaw"])
        coins = ((-w / 2, -dd / 2 + dz), (w / 2, -dd / 2 + dz), (w / 2, dd / 2 + dz), (-w / 2, dd / 2 + dz))
        return [X(b["x"] + c * lx + s * lz, b["z"] - s * lx + c * lz) for lx, lz in coins]

    def rond(x, z, r, c, o=None):
        a, b = X(x, z)
        dr.ellipse([a - r * e, b - r * e, a + r * e, b + r * e], fill=c, outline=o, width=3)

    for c in p["champs"]:
        dr.polygon(rect(c), fill=CULTURES[c["culture"]], outline="#5d6b3a", width=4)
        if c["culture"] in ("labour", "potager", "verger"):
            co, s = math.cos(c["yaw"]), math.sin(c["yaw"])
            for i in range(1, int(c["w"] // 5)):
                lx = -c["w"] / 2 + i * 5
                q = [X(c["x"] + co * lx + s * l, c["z"] - s * lx + co * l) for l in (-c["d"] / 2 + 2, c["d"] / 2 - 2)]
                dr.line(q, fill="#6d5a3a" if c["culture"] == "labour" else "#4f7a3a", width=3)
    for b in p["batiments"]:
        if b["jardin"]:
            dr.polygon(rect(b, None, b["jardin"], b["d"] / 2 + b["jardin"] / 2), fill="#8fb068", outline="#7a9657")
    for coul, plus in (("#7c7262", 2), ("#d8cdb6", 0)):
        for r in sorted(p["rues"], key=lambda r: -r["rang"]):
            q = [X(a["x"], a["z"]) for a in r["points"]]
            w = int((r["largeur"] + plus) * e)
            dr.line(q, fill=coul, width=w, joint="curve")
            for a, b in (q[0], q[-1]):
                dr.ellipse([a - w / 2, b - w / 2, a + w / 2, b + w / 2], fill=coul)
    rond(p["place"]["x"], p["place"]["z"], p["place"]["r"], "#e6dcc6")
    for v in p["rues"]:
        if v["nom"].startswith("Allée"):
            m = v["points"]
            gx, gz = sum(q["x"] for q in m) / len(m), sum(q["z"] for q in m) / len(m)
            dr.polygon([X(gx + (q["x"] - gx) * (1 - 6.5 / math.hypot(q["x"] - gx, q["z"] - gz)), gz + (q["z"] - gz) * (1 - 6.5 / math.hypot(q["x"] - gx, q["z"] - gz))) for q in m], fill="#6fa157")
    for q in p["parvis"]:
        dr.polygon(rect(q), fill="#efe3c4", outline="#8a2be2", width=5)
        dr.line(rect(q, q["w"] * 0.6, 8, q["d"] / 2 - 6)[:2], fill="#8a2be2", width=int(8 * e))
    for q in p["parcs"]:
        rond(q["x"], q["z"], q["r"], "#e6dcc6" if q.get("pave") else "#6fa157")
    for a in p["arbres"]:
        rond(a["x"], a["z"], 3.6, "#3f7038")
    enc = lieu.get("enceinte")
    if enc:
        a, b = X(enc["x"], enc["z"])
        r = (enc["r"] + 3.5) * e
        portes = [q for v in p["rues"] if v["rang"] == 1 for q in v["points"]]
        for k in range(180):
            t = k * 2 * math.pi / 180
            wx, wz = enc["x"] + enc["r"] * math.cos(t), enc["z"] + enc["r"] * math.sin(t)
            if all(math.hypot(wx - q["x"], wz - q["z"]) > 13 for q in portes):
                dr.arc([a - r, b - r, a + r, b + r], k * 2 - 1.2, k * 2 + 1.2, fill="#3d3a38", width=int(7 * e))
    for b in p["batiments"]:
        c = "#8a4fa0" if b["role"] == "moulin" else STYLES.get(b["quartier"], "#b5563c")
        public = b["role"] == "public"
        dr.polygon(rect(b), fill="#f2ead2" if public else c, outline="#c01f1f" if public else "#2f2622", width=6 if public else 3)
        co, s = math.cos(b["yaw"]), math.sin(b["yaw"])
        w = b["w"] / 2
        dr.line([X(b["x"] - co * w, b["z"] + s * w), X(b["x"] + co * w, b["z"] - s * w)], fill="#2f2622", width=2)
        lz = -b["d"] / 2
        a, z = X(b["x"] + co * b["porte"] + s * lz, b["z"] - s * b["porte"] + co * lz)
        r = 1.7 * e
        dr.ellipse([a - r, z - r, a + r, z + r], fill="#ffe14d" if b["role"] == "boutique" else "#ffffff")
    for x in lieu["fixes"]:
        dr.polygon(rect(dict(x, yaw=math.radians(x["yaw"]))), fill="#2a6f86", outline="#10333e", width=3)
    for q in lieu["camps"]:
        rond(q["x"], q["z"], q["r"], None, "#b01818")
    for q in lieu["points"]:
        rond(q["x"], q["z"], 1.6, "#e0218a")
    im = im.resize((TAILLE, TAILLE), Image.LANCZOS)
    dr = ImageDraw.Draw(im)
    dr.rectangle([0, 0, TAILLE, 34], fill="#201c18")
    dr.text((10, 7), f"{p['id']} : {len(p['batiments'])} bâtiments, {len(p['rues'])} rues, {len(p['parcs'])} parcs, "
            f"{len(p['champs'])} champs, {len(d['defauts'])} défaut(s) | trait = 100 studs, -Z en haut",
            fill="white", font=police(18))
    if p["genre"] == "ville":
        f2 = police(24)
        for nom, x, z in (("VIEILLE VILLE", 430, -812), ("MARCHANDS", 190, -482), ("QUARTIER HAUT", 200, -938), ("FORGES", 520, -420)):
            a, b = X(x, z)
            dr.text((a / SUR, b / SUR), nom, fill="white", stroke_width=4, stroke_fill="#201c18", font=f2, anchor="mm")
    dr.line([TAILLE - 30 - 100 * e / SUR, TAILLE - 20, TAILLE - 30, TAILLE - 20], fill="black", width=5)
    s = DOSSIER / f"plan_{p['id']}.png"
    im.save(s)
    print(s)


for f in sorted(DOSSIER.glob("plan_*.json")):
    dessine(f)
