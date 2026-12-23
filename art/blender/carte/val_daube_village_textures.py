"""Textures propres au village du Val d'Aube : chaume, torchis, poutre, pierre des champs, terre foulée.

Usage : python3 art/blender/carte/val_daube_village_textures.py [noms]
Écrit art/export/carte/val_daube_village/textures/<nom>_{couleur,relief,rugosite,hauteur}.png (512 px, raccordables).
Même règle que art/blender/batiments/textures.py : couleur presque neutre, multipliée par la couleur de la pièce ;
`relief` = normales OpenGL ; `hauteur` ne sert qu'à l'aperçu Blender et ne s'envoie pas.
"""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(ICI), "batiments"))
SORTIE = os.path.join(os.path.dirname(os.path.dirname(ICI)), "export", "carte", "val_daube_village", "textures")
TAILLE = 512
# nom : (matière Roblox de base, studs par carreau, force du relief)
TEXTURES = {
    "chaume": ("Grass", 9, 7.0), "torchis": ("Plaster", 15, 2.6), "poutre": ("Wood", 7, 1.7),
    "pierre_champs": ("Cobblestone", 14, 7.0), "terre": ("Ground", 18, 3.5),
}


def fabriquer(noms):
    import numpy as np
    import textures as T
    from PIL import Image
    U, V, N = T.U, T.V, T.N

    def chaume(r):
        brins = T.bruit(r, 6, 0.75, ax=0.16, ay=2.6)       # tiges presque verticales
        fins = T.bruit(r, 30, 0.6, ax=0.25, ay=2.2)
        paquets = T.bruit(r, 3, 1.3, ax=0.5, ay=1.4)
        lit = (V * 3 + 0.035 * T.bruit(r, 4, 1.2)) % 1       # trois lits de paille par carreau
        ombre = T.lisse(0.78, 0.99, lit)
        h = 0.5 * brins + 0.25 * fins + 0.5 * paquets * 0.4 + 0.55 * lit
        v = 0.80 + 0.085 * brins + 0.05 * fins + 0.045 * paquets - 0.15 * ombre
        gris = T.lisse(0.2, 1.8, T.bruit(r, 3))
        c = np.stack([v + 0.03 - 0.03 * gris, v, v - 0.055 + 0.05 * gris], -1)
        return c, h, 0.92 + 0 * h

    def torchis(r):
        large, moyen, fin = T.bruit(r, 2, 1.9), T.bruit(r, 6, 1.5), T.bruit(r, 40, 0.8)
        truelle = T.bruit(r, 5, 1.6, ax=0.5, ay=1.6)
        x = T.tordre(T.bruit(r, 9, 1.1), 0.02 * large, 0.02 * moyen)
        fente = T.lisse(0.93, 0.99, 1 - np.abs(x)) * T.lisse(0.2, 1.0, T.bruit(r, 2, 1.6))
        paille = np.zeros((N, N))
        for _ in range(520):  # brins de paille pris dans la terre
            x0, y0, a, lg = r.uniform(0, N), r.uniform(0, N), r.uniform(-1.2, 1.2), r.uniform(12, 34)
            t = np.arange(int(lg))
            i, j = (y0 + np.sin(a) * t).astype(int) % N, (x0 + np.cos(a) * t).astype(int) % N
            paille[i, j] = paille[(i + 1) % N, j] = 1
        coups = T.bruit(r, 11, 1.3, ax=1.5, ay=0.6)
        tache = T.lisse(0.6, 2.2, T.bruit(r, 4, 1.5))
        h = 0.5 * moyen + 0.3 * truelle + 0.35 * coups + 0.07 * fin - 2.2 * fente + 0.45 * paille
        v = 0.90 + 0.012 * large + 0.018 * truelle + 0.028 * coups + 0.014 * fin - 0.30 * fente + 0.05 * paille - 0.09 * tache
        c = np.stack([v + 0.014, v, v - 0.026 - 0.02 * tache], -1)
        return c, h * 0.35, 0.93 + 0 * h

    def poutre(r):
        d, bord, num = T.cellules(r, 9)                      # coups d'herminette, sans sens du fil marqué
        fil = T.bruit(r, 10, 0.9, ax=0.7, ay=1.5)
        fin = T.bruit(r, 34, 0.8)
        large = T.bruit(r, 2, 1.8)
        gerce = T.lisse(1.5, 2.3, T.bruit(r, 7, 0.8, ax=0.5, ay=2.2)) + T.lisse(1.7, 2.4, T.bruit(r, 7, 0.8, ax=2.2, ay=0.5))
        ton = T.par_bloc(r, num)
        h = 0.35 * d + 0.10 * fil + 0.04 * fin - 0.45 * np.clip(gerce, 0, 1)
        v = 0.84 + 0.045 * ton * T.lisse(0, 0.25, bord) + 0.04 * fil + 0.025 * fin + 0.04 * large - 0.28 * np.clip(gerce, 0, 1)
        c = np.stack([v + 0.02, v, v - 0.03], -1)
        return c, h, 0.85 + 0 * h

    def pierre_champs(r):
        d, bord, num = T.cellules(r, 8, 0.82)
        gx, gy = T.bruit(r, 5, 2.6), T.bruit(r, 5, 2.6)
        d, bord, num = (T.tordre(a, 0.009 * gx, 0.009 * gy) for a in (d, bord, num))
        dedans = T.lisse(0.05, 0.24, bord)
        gros, fin = T.bruit(r, 6, 1.4), T.bruit(r, 36, 0.9)
        ton, teinte = T.par_bloc(r, num), T.par_bloc(r, num)
        trous = T.lisse(1.5, 2.3, T.bruit(r, 16, 0.9))
        h = dedans * (0.62 + 0.22 * T.lisse(0.05, 0.7, bord) + 0.10 * ton) + 0.045 * gros + 0.02 * fin - 0.12 * trous * dedans
        pierre = 0.80 + 0.105 * ton + 0.04 * gros + 0.025 * fin - 0.12 * trous
        mortier = 0.74 + 0.03 * fin + 0.02 * gros
        v = pierre * dedans + mortier * (1 - dedans)
        ombre = np.exp(-((bord - 0.055) / 0.045) ** 2) * 0.20
        ch = (0.028 * teinte + 0.012) * dedans + 0.03 * (1 - dedans)
        mousse = T.lisse(1.0, 2.2, T.bruit(r, 4, 1.4)) * 0.55
        c = np.stack([v - ombre + ch - 0.13 * mousse, v - ombre - 0.02 * mousse, v - ombre - ch - 0.15 * mousse], -1)
        return c, h, 0.88 + 0 * h

    def terre(r):
        large, moyen, fin = T.bruit(r, 2, 1.7), T.bruit(r, 8, 1.3), T.bruit(r, 50, 0.7)
        d, _, num = T.cellules(r, 26)
        caillou = T.lisse(0.36, 0.26, d) * (T.par_bloc(r, num) > 0.45)
        h = 0.4 * moyen + 0.2 * large + 0.06 * fin + 0.8 * caillou
        v = 0.83 + 0.05 * large + 0.04 * moyen + 0.025 * fin + 0.10 * caillou
        return np.stack([v + 0.02, v, v - 0.03], -1), h * 0.5, 0.95 - 0.25 * T.lisse(0.8, 1.8, -large)

    os.makedirs(SORTIE, exist_ok=True)
    fns = dict(chaume=chaume, torchis=torchis, poutre=poutre, pierre_champs=pierre_champs, terre=terre)
    for nom in noms:
        c, h, ru = fns[nom](T.alea("vda_" + nom))
        force = TEXTURES[nom][2] * N / 256
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * force / 2
        gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * force / 2
        nrm = np.stack([-gx, gy, np.ones_like(h)], -1)
        nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
        hn = (h - h.min()) / (h.max() - h.min())
        for suffixe, a in (("couleur", c), ("relief", nrm * 0.5 + 0.5), ("rugosite", ru), ("hauteur", hn)):
            im = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("uint8")).resize((TAILLE, TAILLE), Image.BOX)
            im.save(os.path.join(SORTIE, f"{nom}_{suffixe}.png"), optimize=True)
        print("texture", nom, flush=True)


if __name__ == "__main__":
    fabriquer([a for a in sys.argv[1:] if a in TEXTURES] or list(TEXTURES))
