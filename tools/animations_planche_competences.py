"""Planche filaire des gestes de compétence (JSON de tools/lune/planche_competences.luau -> PNG)."""
import json
import sys

from PIL import Image, ImageDraw, ImageFont

TAILLES = {
    "Head": (1.1, 1.15, 1.1), "UpperTorso": (1.7, 1.55, 0.9), "LowerTorso": (1.6, 0.5, 0.9),
    "UpperArm": (0.6, 1.1, 0.65), "LowerArm": (0.55, 1.05, 0.6), "Hand": (0.5, 0.35, 0.55),
    "UpperLeg": (0.75, 1.35, 0.8), "LowerLeg": (0.7, 1.25, 0.75), "Foot": (0.72, 0.35, 1.1),
}
W, H, E = 150, 156, 17
try:
    POLICE = ImageFont.truetype("DejaVuSans.ttf", 10)
except OSError:
    POLICE = ImageFont.load_default(10)
COULEURS = {"Right": (214, 120, 60), "Left": (70, 130, 190), "": (150, 150, 158)}
SOL = -3.733


def projette(p):
    # Vue de trois quarts avant : le personnage regarde vers la gauche de l'image.
    ca, sa = 0.62, 0.785
    x, y, z = p
    droite = x * ca + z * sa
    prof = -x * sa + z * ca
    return (droite * E, -(y - SOL) * E * 0.97 - prof * E * 0.22, prof)


def enveloppe(pts):
    pts = sorted(set(pts))

    def demi(liste):
        h = []
        for p in liste:
            while len(h) > 1 and (h[-1][0]-h[-2][0])*(p[1]-h[-2][1]) - (h[-1][1]-h[-2][1])*(p[0]-h[-2][0]) <= 0:
                h.pop()
            h.append(p)
        return h[:-1]
    return demi(pts) + demi(pts[::-1])


def main():
    donnees = json.load(open(sys.argv[1]))
    colonnes = 2
    lignes = (len(donnees) + 1) // 2
    img = Image.new("RGB", (W * 6 * colonnes + 20, (H + 14) * lignes), (246, 245, 241))
    d = ImageDraw.Draw(img)
    for n, geste in enumerate(donnees):
        ox, oy = (n % 2) * (W * 6 + 20), (n // 2) * (H + 14)
        d.text((ox + 4, oy + 1), f"{geste['id']}  ({geste['nom']})", font=POLICE, fill=(30, 30, 30))
        for i, im in enumerate(geste["images"]):
            cx, cy = ox + W * i + W // 2 + 8, oy + H - 8
            if i == 3:
                d.rectangle((ox + W * i, oy + 13, ox + W * (i + 1), oy + H + 10), fill=(252, 232, 214))
            d.line((ox + W * i + 6, cy, ox + W * (i + 1) - 6, cy), fill=(200, 196, 186))
            d.text((ox + W * i + 4, oy + H), f"{im['t']:.2f}s", fill=(120, 120, 120))
            formes = []
            for nom, f in im["pieces"].items():
                cote = "Right" if nom.startswith("Right") else "Left" if nom.startswith("Left") else ""
                t = TAILLES.get(nom[len(cote):])
                if not t:
                    continue
                pts, prof = [], 0
                for a in (-.5, .5):
                    for b in (-.5, .5):
                        for c in (-.5, .5):
                            q = projette([f["p"][k] + f["x"][k]*a*t[0] + f["y"][k]*b*t[1] + f["z"][k]*c*t[2] for k in range(3)])
                            pts.append((cx + q[0], cy + q[1]))
                            prof += q[2] / 8
                formes.append((prof, enveloppe(pts), COULEURS[cote]))
                if nom == geste["cote"] + "Hand":
                    bout = [f["p"][k] - f["z"][k] * geste["longueur"] for k in range(3)]
                    dos = [f["p"][k] + f["z"][k] * (1.2 if geste["famille"] == "staff" else 0.5) for k in range(3)]
                    A, B = projette(dos), projette(bout)
                    formes.append(((A[2] + B[2]) / 2, [(cx + A[0], cy + A[1]), (cx + B[0], cy + B[1])], None))
                if nom == "Head":
                    nez = projette([f["p"][k] - f["z"][k] * 0.75 for k in range(3)])
                    formes.append((nez[2] - .3, [(cx + nez[0], cy + nez[1])], None))
            for _, pts, couleur in sorted(formes, key=lambda x: -x[0]):
                if len(pts) == 1:
                    x, y = pts[0]
                    d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(200, 40, 40))
                elif couleur is None:
                    d.line(pts, fill=(40, 40, 46), width=3)
                else:
                    d.polygon(pts, fill=couleur, outline=(60, 60, 66))
    img.quantize(48).save(sys.argv[2], optimize=True)


main()
