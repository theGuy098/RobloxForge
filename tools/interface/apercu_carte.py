#!/usr/bin/env python3
"""Dessine une scène de la carte telle que le code du jeu la dispose, sur une capture du jeu.

Usage : python tools/interface/apercu_carte.py <taille> <fr|en> <scène> <sortie.jpg> [fond.jpg]
Les positions viennent des vrais modules (apercu_carte.luau), les images de art/export/carte_ui. Les polices de Roblox
sont remplacées par des polices proches : c'est un aperçu, pas une capture.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RACINE = Path(__file__).resolve().parents[2]
IMAGES = RACINE / "art/export/carte_ui"
FOND = RACINE / "docs/captures/pose/9621_village_arrivee.jpg"
K = 3  # pixels dessinés par point de l'interface
POLICES = Path("C:/Windows/Fonts")


def police(nom, corps):
    fichier = "gabriola.ttf" if nom == "Fondamento" else "seguisb.ttf"
    echelle = 1.25 if nom == "Fondamento" else 0.78  # Segoe est plus large que Source Sans
    return ImageFont.truetype(str(POLICES / fichier), max(6, round(corps * echelle * K)))


def fichiers():
    """Numéro Roblox -> fichier local (registre écrit par vue_de_haut.py)."""
    registre = IMAGES / "ids.json"
    if not registre.exists():
        return {}
    ids = json.loads(registre.read_text(encoding="utf8"))
    return {f"rbxassetid://{e['id']}": IMAGES / f"{nom}.png" for nom, e in ids.items() if e.get("id")}


def masque(taille, rayon):
    m = Image.new("L", taille, 0)
    rayon = min(rayon, min(taille) / 2)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, taille[0] - 1, taille[1] - 1), rayon, fill=255)
    return m


def poser(toile, image, m, x, y, clip):
    """Colle `image` (masque `m`) sans sortir de `clip`."""
    x0, y0, x1, y1 = [round(v * K) for v in clip]
    gauche, haut = max(x0, x, 0), max(y0, y, 0)
    droite = min(x1, x + image.width, toile.width)
    bas = min(y1, y + image.height, toile.height)
    if gauche >= droite or haut >= bas:
        return
    zone = (gauche - x, haut - y, droite - x, bas - y)
    toile.paste(image.crop(zone), (gauche, haut), m.crop(zone))


def main():
    taille, langue, scene, sortie = sys.argv[1:5]
    fond = Image.open(sys.argv[5] if len(sys.argv) > 5 else FOND).convert("RGB")
    with tempfile.TemporaryDirectory() as dossier:
        fichier = Path(dossier) / "scene.json"
        subprocess.run(
            ["lune", "run", "tools/interface/apercu_carte", str(fichier), taille, langue, scene],
            cwd=RACINE, check=True)
        donnees = json.loads(fichier.read_text(encoding="utf8"))
    l, h = donnees["w"] * K, donnees["h"] * K
    e = max(l / fond.width, h / fond.height)
    toile = fond.resize((round(fond.width * e), round(fond.height * e))).crop((0, 0, l, h))
    connus, ouvertes = fichiers(), {}
    for o in donnees["objets"]:
        if o["alpha"] < 0.02:
            continue
        x0, y0, x1, y1 = [v * K for v in o["rect"]]
        w, t = round(x1 - x0), round(y1 - y0)
        if w < 1 or t < 1:
            continue
        # Un très grand objet (image du continent de près) : on ne garde que la part visible.
        geant = w > 4 * l
        if o["vide"] < 0.98 and not geant:
            trait = o.get("trait")
            bord = round(trait[1] * K) if trait else 0
            m = masque((w, t), o["rond"] * K)
            aplat = Image.new("RGB", (w, t), tuple(o["fond"]))
            m = m.point(lambda v, a=1 - o["vide"]: round(v * a))
            if bord:
                grand = masque((w + 2 * bord, t + 2 * bord), o["rond"] * K + bord if o["rond"] else 0)
                grand.paste(0, (bord, bord), masque((w, t), o["rond"] * K))
                cadre = Image.new("RGB", grand.size, tuple(trait[0]))
                if o["tourne"]:
                    cadre, grand = cadre.rotate(-o["tourne"], expand=True), grand.rotate(-o["tourne"], expand=True)
                poser(toile, cadre, grand, round((x0 + x1 - cadre.width) / 2), round((y0 + y1 - cadre.height) / 2), o["clip"])
            if o["tourne"]:
                aplat, m = aplat.rotate(-o["tourne"], expand=True), m.rotate(-o["tourne"], expand=True)
            poser(toile, aplat, m, round((x0 + x1 - aplat.width) / 2), round((y0 + y1 - aplat.height) / 2), o["clip"])
        if o.get("image") in connus:
            source = ouvertes.setdefault(o["image"], Image.open(connus[o["image"]]).convert("RGBA"))
            zx, zy, zw, zh = o["zone"]
            if zw == 0:
                zx, zy, zw, zh = 0, 0, source.width, source.height
            cx0, cy0, cx1, cy1 = [v * K for v in o["clip"]]
            vx0, vy0, vx1, vy1 = max(x0, cx0), max(y0, cy0), min(x1, cx1), min(y1, cy1)
            if vx1 <= vx0 or vy1 <= vy0:
                continue
            boite = (zx + (vx0 - x0) / w * zw, zy + (vy0 - y0) / t * zh, zx + (vx1 - x0) / w * zw, zy + (vy1 - y0) / t * zh)
            dims = (max(1, round(vx1 - vx0)), max(1, round(vy1 - vy0)))
            image = source.transform(dims, Image.Transform.EXTENT, boite, Image.Resampling.BICUBIC)
            m = image.getchannel("A")
            if o["rond"]:
                m = Image.composite(m, Image.new("L", dims, 0), masque(dims, o["rond"] * K))
            if o["tourne"]:
                image, m = image.rotate(-o["tourne"], Image.Resampling.BICUBIC), m.rotate(-o["tourne"], Image.Resampling.BICUBIC)
            poser(toile, image.convert("RGB"), m, round(vx0), round(vy0), o["clip"])
        texte = o.get("texte")
        if texte and texte["vide"] < 0.9:
            f = police(texte["police"], texte["corps"])
            calque = Image.new("RGBA", toile.size, (0, 0, 0, 0))
            d = ImageDraw.Draw(calque)
            tx0, ty0, tx1, ty1 = [v * K for v in texte["rect"]]
            lignes, courante = [], ""
            for mot in texte["contenu"].split(" "):
                essai = (courante + " " + mot).strip()
                if courante and d.textlength(essai, f) > max(w, tx1 - tx0) + 2:
                    lignes.append(courante)
                    courante = mot
                else:
                    courante = essai
            lignes.append(courante)
            pas = (ty1 - ty0) / len(lignes)
            for rang, ligne in enumerate(lignes):
                large = d.textlength(ligne, f)
                px = {"Left": tx0, "Right": tx1 - large}.get(texte["x"], (tx0 + tx1 - large) / 2)
                bord = tuple(texte["bord"]) if texte.get("bord") else None
                d.text((px, ty0 + pas * (rang + 0.5)), ligne, tuple(texte["couleur"]), f, anchor="lm",
                       stroke_width=K if bord else 0, stroke_fill=bord)
            m = calque.getchannel("A")
            poser(toile, calque.convert("RGB"), m, 0, 0, o["clip"])
    Path(sortie).parent.mkdir(parents=True, exist_ok=True)
    toile.thumbnail((1600, 1600), Image.Resampling.LANCZOS)
    toile.save(sortie, quality=90)
    print(sortie, toile.size)


if __name__ == "__main__":
    main()
