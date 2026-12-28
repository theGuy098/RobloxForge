"""Rendus des arbres des villes : le moteur de regions_planche.py, adapté à ces géants (sans le modifier).

    sh tools/blender/file4.sh art/blender/vegetation/villes_planche.py -- <dossier_vues> <vue> ...
    vues : fiche:<nom> bosquet:<hautepine|croquevase> loin:pres loin:loin
    python3 art/blender/vegetation/villes_planche.py <dossier_vues> <sortie.png>
"""
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(ICI, "regions_planche.py"), encoding="utf-8").read().split("def assembler")[0]
for a, b in (
    ('os.path.join(VEG, "..", "carte", "arbres_regions")', 'os.path.join(VEG, "..", "carte", "arbres_villes")'),
    ('}.get(nom, 5.5)', ', "hautepine_grand_arbre_a": 9, "hautepine_grand_arbre_b": 9, "hautepine_grand_arbre_c": 9, "vieux_chene_hautepine": 7, "croquevase_aulne_noye": 7, "croquevase_aulne_noye_b": 7, "croquevase_aulne_noye_c": 9}.get(nom, 5.5)'),
    ('joueur(px, -6 if h > 9 else -3)', 'joueur(px, -24 if "chene" in nom else -9)'),
    ('next(k for k, r in REGIONS.items() if r[0] == m["region"])', 'm["ville"]'),
    ('lv = (m["emprise"][0][0] + m["emprise"][1][0]) / 2', 'lv = 0'),
    ('sols = decor("sable")', 'sols = decor("hautepine")'),
    ('if region == "fanges":', 'if region == "croquevase":'),
    ('elif genre == "loin":', 'elif genre == "loin":\n            lod = "_LOD2" if nom == "loin" else ""'),
    ('poser(n, (i - 7.5) * 13 + (6 if i > 7 else -6), r.uniform(-8, 8) + (25 if i % 2 else 0), r.uniform(0, 360), 1.0, "_LOD2")', 'poser(n, (i - (len(noms) - 1) / 2) * 50, 0, 20, 1.0, lod)'),
    ('vue("loin", (0, -200, 14), (0, 0, 20), math.degrees(2 * math.atan(math.tan(math.radians(35)) * 300 / 1080)), (1200, 300))',
     'vue(sortie_, (0, -330, 55), (0, 0, 60), 2 * math.degrees(math.atan(72 / 330)), (1200, 500))'),
    ('random.Random({"sable": 3, "steppes": 8, "verte": 5, "fanges": 12, "braise": 7, "confins": 2}[nom])', 'random.Random(5)'),
    ('larg = {"sable": 70, "steppes": 110, "verte": 150, "fanges": 74, "braise": 76, "confins": 80}[nom]', 'larg = {"hautepine": 230, "croquevase": 90}[nom]'),
    ('for n in sorted(liste, key=lambda n: -max(man[n]["taille"][:2])):', 'if nom == "hautepine":\n                poser("vieux_chene_hautepine", 0, 6, 0)\n                pris.append((0, 6, 36))\n            for n in liste:'),
    ('joueur(0, -larg * 0.30)', 'joueur(6, -larg * 0.30)'),
    ('max(10, H * 0.42)), (0, 2, H * 0.36), 40', 'max(10, H * 0.30) if nom == "croquevase" else 34), (0, 2, H * 0.42 if nom == "croquevase" else 52), 46 if nom == "croquevase" else 50'),
):
    assert src.count(a) == 1, a
    src = src.replace(a, b)
rp = {"__name__": "regions_planche_villes", "__file__": os.path.join(ICI, "regions_planche.py")}
exec(compile(src, "regions_planche", "exec"), rp)
REGIONS = {
    "hautepine": ("hautepine", (112, 90, 62), (176, 196, 204), [("hautepine_grand_arbre_a", 6), ("hautepine_grand_arbre_b", 2), ("hautepine_grand_arbre_c", 4)]),
    "croquevase": ("croquevase", (60, 62, 48), (150, 166, 168), [("croquevase_aulne_noye", 4), ("croquevase_aulne_noye_b", 4), ("croquevase_aulne_noye_c", 4)]),
}
rp["REGIONS"].clear()
rp["REGIONS"].update(REGIONS)


def assembler(dossier, sortie):
    from PIL import Image, ImageDraw, ImageFont

    def ouvrir(n):
        return Image.open(os.path.join(dossier, n + ".png")).convert("RGB")

    man = json.load(open(os.path.join(rp["D"], "manifeste.json")))["modeles"]
    man = [m for m in man if m["ville"] != "legendaire"]  # leur planche : legendaires_planche.py
    W = 1600
    cw, ch = W // 3, W // 3 * 4 // 3
    police = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    bandes = [("bosquet_hautepine", "Hautepine : le Vieux Chêne et ses géants"), ("bosquet_croquevase", "Croquevase : aulnes noyés"),
              ("loin_pres", "Comparaison : versions proches"), ("loin_loin", "Comparaison : versions lointaines (moins de 250 triangles)")]
    ims = [ouvrir(n) for n, _ in bandes]
    rangs = (len(man) + 2) // 3
    P = Image.new("RGB", (W, rangs * ch + sum(W * i.height // i.width + 4 for i in ims)), (24, 24, 28))
    dr = ImageDraw.Draw(P)

    def titre(x, y, t):
        dr.rectangle([x, y, x + 10 + dr.textlength(t, font=police), y + 22], fill=(20, 20, 24))
        dr.text((x + 5, y + 3), t, fill=(255, 255, 255), font=police)

    for i, m in enumerate(man):
        x, y = (i % 3) * cw, (i // 3) * ch
        P.paste(ouvrir("fiche_" + m["nom"]).resize((cw - 3, ch - 3), Image.LANCZOS), (x, y))
        t = m["triangles"]
        titre(x, y, f"{m['nom']}  {m['hauteur']:.0f} st")
        titre(x, y + 22, f"{t['proche']['total']} / {t['moyen']['total']} / {t['loin']['total']}")
    y = rangs * ch
    for im, (_, t) in zip(ims, bandes):
        h = W * im.height // im.width
        P.paste(im.resize((W, h), Image.LANCZOS), (0, y))
        titre(0, y, t)
        y += h + 4
    P.save(sortie, optimize=True)


if __name__ == "__main__":
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        rp["rendre"](a[0], a[1:])
    else:
        assembler(sys.argv[1], sys.argv[2])
