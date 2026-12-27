"""Phase 2 de Yggdrakhan : la même texture, feuilles rougies (fiche : « les feuilles rougissent et tombent »). À lancer après
kit.py --texture ou --tout ; écrit art/export/bestiaire/dragon_coeur_racine/dragon_coeur_racine_colere.png (mêmes UV : il suffit de changer
le TextureID des pièces `peau`) et l'aperçu art/preview/bestiaire/dragon_coeur_racine_colere.png.
    sh tools/blender/file4.sh art/blender/bestiaire/dragon_coeur_racine_colere.py --"""
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.normpath(os.path.join(ICI, "..", "..", ".."))
sys.path[:0] = [os.path.normpath(os.path.join(ICI, "..", "monstres_v2")), ICI]
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import dragon_coeur_racine as mod  # noqa: E402
import kit_export  # noqa: E402
import kit_rendu as rendu  # noqa: E402
import kit_sculpture as sculpture  # noqa: E402

FEUILLES = ("feuille_sombre", "feuille", "feuille_claire", "pousse")
# du creux à la lumière : pourpre éteint, rouge de phase 2, rouille, ocre
RAMPE = np.array([[0.00, 34, 16, 16], [0.22, 92, 28, 24], [0.42, 158, 48, 32], [0.62, 190, 66, 38], [0.85, 216, 112, 62], [1.00, 228, 160, 100]], float)


def dire(genre, texte):
    print(f"  [{genre}] {texte}")


morphos = json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"), encoding="utf-8"))
m, S, squelette, _ = sculpture.construire(mod, morphos)
kit_export.relire(mod, S, RACINE, dire)
base = os.path.join(RACINE, "art", "export", "bestiaire", mod.ID, mod.ID)
im = np.asarray(Image.open(base + ".png").convert("RGB"), float)
cote = im.shape[0]
masque = Image.new("L", (cote, cote), 0)
trait = ImageDraw.Draw(masque)
cachees = [S.arts.index(a) for a in getattr(mod, "CACHEES", ()) if a in S.arts]      # l'arbre paisible, lui, reste vert
roles = [i for i, r in enumerate(S.roles) if r in FEUILLES]
for t in np.flatnonzero(np.isin(S.role, roles) & ~np.isin(S.art, cachees)):
    q = [(float(u) * cote - 0.5, (1 - float(v)) * cote - 0.5) for u, v in S.uv[t]]
    trait.polygon(q, fill=255)
    trait.line(q + q[:1], fill=255, width=3)
g = np.asarray(masque) > 0
lum = (im @ [0.30, 0.59, 0.11]) / 255
x = np.clip(lum * 1.25, 0, 1)
rouge = np.stack([np.interp(x, RAMPE[:, 0], RAMPE[:, k]) for k in (1, 2, 3)], -1)
res = np.where(g[..., None], rouge * 0.94 + im * 0.06, im)
Image.fromarray(res.round().astype(np.uint8)).save(base + "_colere.png", optimize=True)
S.texture = res / 255
omb = rendu.CarteOmbre(S.P, rendu.SOLEIL, 768)
vues = [rendu.image(rendu.dessiner(S, rendu.cadrer(S, a, e, 400, 400, fov=26, marge=1.02), texture=S.texture, ombre=omb)) for a, e in ((32, 8), (215, 20))]
P = Image.new("RGB", (800, 400))
for i, v in enumerate(vues):
    P.paste(rendu.etiqueter(v, ("PHASE 2 : FEUILLES ROUGIES", "DOS")[i], 14), (i * 400, 0))
P.save(os.path.join(RACINE, "art", "preview", "bestiaire", mod.ID + "_colere.png"))
print("feuilles rougies :", int(g.sum()), "texels")
