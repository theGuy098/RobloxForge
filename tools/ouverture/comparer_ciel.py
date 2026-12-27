"""Compare les techniques du ciel fendu et dessine ce que le joueur verrait (hors Studio, estimation).

Usage : python tools/ouverture/comparer_ciel.py -> docs/captures/ouverture/ciel_*.jpg et un tableau.
Les rubans viennent du vrai calcul du jeu (rubans.luau). Le fond est un dégradé simple : ni brume, ni nuage, ni halo du
moteur ; la netteté et la forme sont justes, la couleur finale se juge dans Studio.
"""
import json
import math
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "docs/captures/ouverture"
FOV = 70  # degrés, vertical, comme la caméra de Roblox
SUR = 3  # suréchantillonnage du dessin
CIELS = {0: ((9, 14, 38), (30, 40, 78)), 13: ((84, 142, 214), (190, 214, 236)), 19: ((34, 38, 84), (206, 128, 98))}


def rubans(palier, x, y, z, heure):
    sortie = subprocess.run(
        ["lune", "run", "tools/ouverture/rubans.luau", palier, str(x), str(y), str(z), str(heure)],
        cwd=RACINE, capture_output=True, text=True, check=True).stdout
    return json.loads(sortie)


def camera(lacet, site):
    a, b = math.radians(lacet), math.radians(site)  # lacet 0 = nord (-z), positif vers l'est
    avant = np.array([math.sin(a) * math.cos(b), math.sin(b), -math.cos(a) * math.cos(b)])
    droite = np.array([math.cos(a), 0, math.sin(a)])
    return droite, np.cross(droite, avant), avant


def dessiner(d, taille, lacet, site, heure, flou=0.0):
    L, H = taille[0] * SUR, taille[1] * SUR
    haut, bas = CIELS[heure]
    t = np.linspace(0, 1, H)[:, None, None]
    fond = np.repeat((np.array(haut) * (1 - t) + np.array(bas) * t), L, axis=1)
    droite, dessus, avant = camera(lacet, site)
    f = H / 2 / math.tan(math.radians(FOV / 2))
    couleur, lum = np.array(d["lumiere"]["color"]), d["lumiere"]

    def couche(segments, facteur, opacite, brouille):
        masque = Image.new("L", (L, H), 0)
        trait = ImageDraw.Draw(masque)
        for s in segments:
            pts = []
            for i in "01":
                p = np.array([s["x" + i], s["y" + i], s["z" + i]])
                prof = p @ avant
                if prof <= 1:
                    break
                pts.append((L / 2 + f * (p @ droite) / prof, H / 2 - f * (p @ dessus) / prof))
            if len(pts) < 2:
                continue
            w = facteur * f * (s["width0"] + s["width1"]) / 2 / d["rayon"]
            a = int(255 * (s["alpha0"] + s["alpha1"]) / 2)
            trait.line(pts, fill=a, width=max(1, round(w)))
        if brouille > 0:
            masque = masque.filter(ImageFilter.GaussianBlur(brouille))
        return np.asarray(masque, float)[:, :, None] / 255 * opacite

    a = couche(d["halo"], d["largeurHalo"] * 0.45, d["opaciteHalo"] * 1.6 * lum["opacity"], 5 * SUR)
    fond = fond * (1 - a * (1 - lum["emission"])) + couleur * a * lum["brightness"]
    a = couche(d["coeur"], 1, lum["opacity"], flou * SUR)
    fond = fond * (1 - a * (1 - lum["emission"])) + couleur * a * lum["brightness"]
    return Image.fromarray(np.clip(fond, 0, 255).astype(np.uint8)).resize(taille, Image.LANCZOS)


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    tel, ordi = (844, 390), (1600, 900)
    village, port = (-250, 80, 7150), (-27450, 60, 1000)
    vues = [("village_nuit_telephone", "bas", tel, village, 5, 30, 0), ("village_midi_telephone", "bas", tel, village, 5, 30, 13),
            ("village_couchant_ordinateur", "haut", ordi, village, 5, 30, 19), ("village_nuit_ordinateur", "haut", ordi, village, 5, 30, 0),
            ("cote_ouest_nuit_telephone", "bas", tel, port, 95, 18, 0)]
    for nom, palier, taille, lieu, lacet, site, heure in vues:
        d = rubans(palier, *lieu, heure)
        dessiner(d, taille, lacet, site, heure).save(SORTIE / f"ciel_{nom}.jpg", quality=92)
        print(f"{nom:32} {len(d['coeur']):3} rubans + {len(d['halo']):2} de halo, calcul {d['ms']:.2f} ms sous Lune")
    # Même trait passé par une image du ciel de 1 024 px par face (90 degrés) : un pixel d'image y couvre 0,088 degré.
    d = rubans("haut", *village, 0)
    d["halo"] = []
    net = dessiner(d, ordi, 5, 30, 0).crop((560, 0, 1040, 300))
    flou = dessiner(d, ordi, 5, 30, 0, flou=0.088 * ordi[1] / FOV * 0.7).crop((560, 0, 1040, 300))
    planche = Image.new("RGB", (970, 300))
    planche.paste(net, (0, 0)), planche.paste(flou, (490, 0))
    planche.save(SORTIE / "ciel_comparaison_beams_image.jpg", quality=92)
    px = ordi[1] / FOV
    print(f"\nNetteté (ordinateur, {px:.1f} px par degré) : image du ciel 1 024 px = {90 / 1024 * px:.1f} px d'écran par pixel d'image")
    print(f"maillage + image de 2 048 px pour 25 600 studs de tronc : {25600 / 2048:.0f} studs par pixel, "
          f"{math.degrees(12.5 / 9000) * px:.1f} px d'écran au-dessus du village, et 9 pièces à refaire à chaque point de vue")
    print(f"mémoire : image du ciel 6 x 1 024² = {6 * 1024**2 * 4 / 2**20:.0f} Mo sans compression ; maillage 2 048² = 16 Mo ; Beams = 0,02 Mo (halo 128 x 32)")


if __name__ == "__main__":
    main()
