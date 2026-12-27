#!/usr/bin/env python3
"""Peint le monde vu de haut pour la carte et la minicarte, d'après les vraies données du jeu.

    python tools/carte/vue_de_haut.py [tuile ...]     peint art/export/carte_ui/*.png (toutes, ou celles citées)
    python tools/carte/vue_de_haut.py --module        réécrit src/shared/data/carte/CarteImages.lua (ids de ids.json)

Sol, eau et routes : CarteRelief et CarteSols, lus par vue_de_haut_sol.luau. Bâtiments et Colosse : triangles des GLB, à
leur place relevée dans Studio (vue_de_haut_val_daube.json, écrit d'après vue_de_haut_releve.luau). Arbres : un par un,
au même endroit, à leur taille et à leurs couleurs. Le nord est en haut, la lumière vient du nord-ouest.
Aucun nom n'est écrit dans l'image : les textes sont ceux du jeu, dans la langue du joueur.
Relancer après un changement du relief ou une nouvelle ville, puis envoyer les images dont l'empreinte a changé.
"""
import hashlib
import json
import math
import subprocess
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[1]
SORTIE = RACINE / "art/export/carte_ui"
MODULE = RACINE / "src/shared/data/carte/CarteImages.lua"
REGISTRE = SORTIE / "ids.json"
PLAN = RACINE / "docs/refonte/donnees/plan_val_daube.json"
RELEVE = ICI / "vue_de_haut_val_daube.json"
GLB = RACINE / "art/export/carte"  # un dossier par lot de modèles, chacun avec son manifeste
PIXELS = 1024
SURE = 2  # peinte à ce nombre de fois sa taille, puis réduite : bords doux

# Tuiles : nom -> (x du coin nord-ouest, z, côté), en studs. Les tuiles d'un même niveau se recouvrent d'au moins un
# diamètre de minicarte (340 studs) : le rond du joueur tient toujours dans l'une d'elles.
TUILES = {
    "continent": (-33000, -33000, 66000),
    "val": (-3700, 4000, 6144),
    "village": (-764, 6580, 1024),
    "bois": (-2597, 5703, 1024),
}
for _i, _x in enumerate((-3000, -1300, 400)):
    for _j, _z in enumerate((4500, 6100, 7700)):
        TUILES[f"val_{_i}{_j}"] = (_x, _z, 2048)

# Couleurs peintes : celles du jeu, éclaircies pour se lire sur un petit rond en plein soleil.
SOLS = {
    "Grass": (126, 156, 84), "LeafyGrass": (103, 138, 74), "Ground": (177, 148, 107), "Mud": (138, 121, 88),
    "Rock": (152, 146, 136), "Cobblestone": (190, 178, 156), "Slate": (122, 124, 128), "Sand": (226, 206, 158),
    "Sandstone": (206, 158, 110), "Limestone": (212, 204, 184), "Snow": (240, 243, 246), "Glacier": (200, 224, 238),
    "Ice": (208, 230, 240), "Salt": (236, 230, 218), "Basalt": (84, 78, 80), "CrackedLava": (190, 90, 48),
}
ROUTE = (214, 190, 146)
PAVE = (198, 187, 166)
EAU_BORD, EAU_FOND = np.array((122, 182, 184), float), np.array((52, 112, 142), float)
OMBRE = np.array((38, 44, 66), float)
SOLEIL = np.array((-0.52, 0.66, -0.54))  # x est, y haut, z sud : lumière du nord-ouest
SOLEIL /= np.linalg.norm(SOLEIL)
# Chemins qui ne s'affichent pas : ils mènent à un lieu du dernier acte (secret d'auteur, plan §3).
CACHEES = {"montee_des_pelerins"}
# Bardeaux de RF_bois : la teinte du manifeste est multipliée par une image brun-rouge dans le jeu.
BARDEAUX = np.array((1.2, 0.86, 0.7))


def bruit(x0, z0, cote, n, grain, graine):
    """Bruit doux de moyenne 0, écart 1, en taches de `grain` studs (2 pixels au moins). Il dépend du lieu, pas de la
    tuile : deux images voisines se prolongent sans couture."""
    grain = max(grain, 2 * cote / n)
    i0, j0 = math.floor(x0 / grain) - 2, math.floor(z0 / grain) - 2
    m = int(cote / grain) + 6
    i, j = np.meshgrid(np.arange(i0, i0 + m, dtype=np.int64), np.arange(j0, j0 + m, dtype=np.int64))
    h = (i * 374761393 + j * 668265263 + graine * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
    treillis = ((h ^ (h >> 16)) & 0xFFFF).astype(np.float32) / 32768 - 1
    pas = cote / n
    u = ((x0 + (np.arange(n) + 0.5) * pas) / grain - i0).astype(np.float32)
    v = ((z0 + (np.arange(n) + 0.5) * pas) / grain - j0).astype(np.float32)
    return cv2.remap(treillis, *np.meshgrid(u, v), cv2.INTER_CUBIC) / 0.42


def releve_sol(x0, z0, cote, n):
    with tempfile.TemporaryDirectory() as dossier:
        fichier = Path(dossier) / "sol.bin"
        subprocess.run(["lune", "run", "tools/carte/vue_de_haut_sol", *map(str, (x0, z0, cote, n)), str(fichier)],
                       cwd=RACINE, check=True)
        brut = fichier.read_bytes()
    grille = np.frombuffer(brut[: n * n * 10], [("h", "<f4"), ("eau", "<f4"), ("sol", "u1"), ("route", "u1")])
    return grille.reshape(n, n), brut[n * n * 10:].decode().split(",")


def ombrage(h, pas, force):
    gz, gx = np.gradient(h.astype(float), pas)
    norme = np.sqrt((gx * force) ** 2 + (gz * force) ** 2 + 1)
    return (-gx * force * SOLEIL[0] + SOLEIL[1] - gz * force * SOLEIL[2]) / norme


def melanger(image, couleur, part):
    return image + (np.asarray(couleur, float) - image) * part[..., None]


def peindre_sol(x0, z0, cote, n):
    """Fond peint à n pixels : matières fondues, relief ombré, eau, routes. Renvoie l'image et le masque d'eau."""
    points = min(n, 1024 if cote > 20000 else 2048)
    grille, noms = releve_sol(x0, z0, cote, points)
    pas = cote / points
    palette = np.array([SOLS.get(nom, SOLS["Grass"]) for nom in noms], float)
    image = palette[grille["sol"]]
    # Coup de pinceau : les matières se mélangent un peu, comme à la gouache.
    flou = 1.3 if cote > 20000 else 2.2 / pas
    image = np.stack([ndi.gaussian_filter(image[..., c], max(flou, 0.7)) for c in range(3)], -1)
    h = grille["h"]
    sec = np.where(grille["eau"] > 0, h + grille["eau"], h)  # l'eau est plate : pas d'ombre du lit
    if cote > 20000:
        ombre = 0.62 * ombrage(sec, pas, 3.2) + 0.38 * ombrage(ndi.gaussian_filter(sec, 5), pas, 6)
    else:
        doux = ndi.gaussian_filter(sec, 3 / pas)
        ombre = 0.55 * ombrage(doux, pas, 1.7) + 0.45 * ombrage(ndi.gaussian_filter(sec, 22 / pas), pas, 2.6)
    plat = SOLEIL[1]
    lumiere = np.clip((ombre - plat) * 1.25, -0.55, 0.42)
    image = melanger(image, (255, 246, 214), np.clip(lumiere, 0, 1) * 0.75)
    image = melanger(image, OMBRE, np.clip(-lumiere, 0, 1) * 0.95)
    if points != n:
        image = cv2.resize(image, (n, n), interpolation=cv2.INTER_CUBIC)
    eau = cv2.resize(grille["eau"].astype(np.float32), (n, n), interpolation=cv2.INTER_LINEAR)
    # Nuances de prairie : grandes taches, puis grain de papier.
    ech = n / cote
    def grain(taille, graine):
        return bruit(x0, z0, cote, n, taille, graine)

    image *= 1 + (0.035 * grain(90, 3) + (0.02 if ech > 0.1 else 0.008) * grain(14, 5))[..., None]
    route = grille["route"]
    if cote > 20000:
        image = tracer_routes(image, x0, z0, ech)
        mer = np.clip(eau / 60, 0, 1)
    else:
        for rang, couleur in ((1, ROUTE), (2, ROUTE), (3, PAVE)):
            m = cv2.resize((route == rang).astype(np.float32), (n, n), interpolation=cv2.INTER_LINEAR)
            m = np.clip(ndi.gaussian_filter(m, 0.8 * ech) * (1 + 0.12 * grain(7, 8)), 0, 1)
            image = melanger(image, np.array(couleur, float), m * 0.78)
        mer = np.clip(eau / 9, 0, 1)
    if cote > 20000:  # une case fait 64 studs : l'eau y est, ou n'y est pas
        mouille = cv2.resize((grille["eau"] > 0).astype(np.float32), (n, n), interpolation=cv2.INTER_LINEAR)
        dans = np.clip((ndi.gaussian_filter(mouille, 1.2) - 0.5) * 2.5 + 0.5, 0, 1)
    else:
        dans = np.clip(eau * 2.5 / max(1, pas) + 0.5, 0, 1)
    couleur = EAU_BORD + (EAU_FOND - EAU_BORD) * np.sqrt(mer)[..., None]
    couleur *= 1 + 0.025 * grain(10, 11)[..., None]
    image = image * (1 - dans[..., None]) + couleur * dans[..., None]
    # Trait clair de rive.
    rive = np.clip(1 - np.abs(ndi.gaussian_filter(dans, max(0.8, 0.8 * ech)) - 0.5) * 2.4, 0, 1)
    image = melanger(image, (236, 232, 206), rive * 0.45)
    return np.clip(image, 0, 255), dans


def tracer_routes(image, x0, z0, ech):
    """Routes et rivières du continent : trop fines pour la grille, tracées d'après leurs points."""
    texte = "\n".join((RACINE / f"src/shared/data/carte/{f}.lua").read_text(encoding="utf8") for f in ("Eaux", "Routes"))
    toile = np.clip(image, 0, 255).astype(np.uint8).copy()
    import re
    for ligne in re.finditer(r'id = "(\w+)",( type = "(\w+)",)? points = "([^"]+)"', texte):
        if ligne[1] in CACHEES:
            continue
        points = [tuple(map(float, p.split(","))) for p in ligne[4].split(";")]
        trait = np.array([((p[0] - x0) * ech * 16, (p[1] - z0) * ech * 16) for p in points], np.int32)
        if ligne[3]:
            large = {"principale": 3, "secondaire": 2}.get(ligne[3], 1)
            cv2.polylines(toile, [trait], False, (108, 84, 58), large + 2, cv2.LINE_AA, 4)
            cv2.polylines(toile, [trait], False, (240, 220, 176), large, cv2.LINE_AA, 4)
        else:
            cv2.polylines(toile, [trait], False, (86, 146, 168), 4, cv2.LINE_AA, 4)
    return toile.astype(float)


class Toile:
    """Image peinte, à l'échelle `ech` pixels par stud."""

    def __init__(self, x0, z0, cote, n):
        self.x0, self.z0, self.n, self.ech = x0, z0, n, n / cote
        self.image, self.eau = peindre_sol(x0, z0, cote, n)

    def px(self, x, z):
        return (np.asarray(x, float) - self.x0) * self.ech, (np.asarray(z, float) - self.z0) * self.ech

    def dedans(self, x, z, marge):
        u, v = self.px(x, z)
        m = marge * self.ech
        return -m < u < self.n + m and -m < v < self.n + m

    def village(self):
        """Place pavée et ruelles du plan (peintes dans le jeu par peindre_chemins.luau)."""
        plan = json.loads(PLAN.read_text(encoding="utf8"))
        rues, place = np.zeros((self.n, self.n), np.uint8), np.zeros((self.n, self.n), np.uint8)
        for rue in plan["rues"].values():
            u, v = self.px(*np.array(rue["axe"], float).T)
            trait = np.stack([u, v], -1).round().astype(np.int32)
            cv2.polylines(rues, [trait], False, 255, max(1, round(rue["largeur"] * 0.8 * self.ech)), cv2.LINE_AA)
        u, v = self.px(*np.array(plan["place"], float).T)
        cv2.fillPoly(place, [np.stack([u, v], -1).round().astype(np.int32)], 255, cv2.LINE_AA)
        irregulier = 1 + 0.1 * bruit(self.x0, self.z0, self.n / self.ech, self.n, 8, 21)
        for m, couleur in ((rues, ROUTE), (place, PAVE)):
            doux = np.clip(ndi.gaussian_filter(m / 255.0, 1.1 * self.ech) * irregulier, 0, 1)
            self.image = melanger(self.image, couleur, doux * 0.85)

    def ombre(self, masque, dx, dy, flou, force):
        m = ndi.shift(masque, (dy * self.ech, dx * self.ech), order=1)
        self.image = melanger(self.image, OMBRE, np.clip(ndi.gaussian_filter(m, max(0.5, flou * self.ech)), 0, 1) * force)

    def modele(self, nom, x, z, lacet, teintes):
        """Un modèle vu de haut : en chaque pixel, sa surface la plus haute."""
        if not self.dedans(x, z, 230):
            return
        pieces, couleurs, bois = lire_modele(nom)
        c, s = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
        tris, teinte = [], []
        rng = np.random.default_rng((round(x) + 40000) * 100003 + round(z) + 40000)
        for piece, t in pieces.items():
            base = piece.rstrip("0123456789")
            couleur = np.array(teintes.get(base) or couleurs.get(piece) or couleurs.get(base) or (150, 140, 120), float)
            if base == "Roof" and bois:
                couleur = np.clip(couleur * BARDEAUX, 0, 255)
            tris.append(t)
            teinte.append(np.clip(couleur * rng.normal(1, 0.045, (len(t), 1)), 0, 255))
        t, teinte = np.concatenate(tris), np.concatenate(teinte)
        monde = np.stack([t[..., 0] * c + t[..., 2] * s, t[..., 1], -t[..., 0] * s + t[..., 2] * c], -1)
        normale = np.cross(monde[:, 1] - monde[:, 0], monde[:, 2] - monde[:, 0])
        normale /= np.linalg.norm(normale, axis=1, keepdims=True) + 1e-9
        normale *= np.where(normale[:, 1:2] < 0, -1, 1)
        eclat = np.clip(normale @ SOLEIL, 0, 1)
        teinte = np.clip(teinte * (0.52 + 0.72 * eclat[:, None]), 0, 255)
        u, v = self.px(monde[..., 0] + x, monde[..., 2] + z)
        plan = np.stack([u, v], -1)
        a0, b0 = np.floor(plan.reshape(-1, 2).min(0)).astype(int) - 2
        a1, b1 = np.ceil(plan.reshape(-1, 2).max(0)).astype(int) + 3
        cadre = np.zeros((b1 - b0, a1 - a0, 4), np.uint8)
        remplir(cadre, plan - (a0, b0), monde[..., 1], teinte)
        # Collage, avec un cerne brun qui détache le toit de l'herbe.
        x0, y0 = max(a0, 0), max(b0, 0)
        x1, y1 = min(a1, self.n), min(b1, self.n)
        if x0 >= x1 or y0 >= y1:
            return
        cadre = cadre[y0 - b0:y1 - b0, x0 - a0:x1 - a0]
        masque = np.zeros((self.n, self.n))
        masque[y0:y1, x0:x1] = cadre[..., 3] / 255.0
        haut = float(np.percentile(monde[..., 1], 90))
        self.ombre(masque, haut * 0.34, haut * 0.36, 1.6, 0.5)
        cerne = ndi.maximum_filter(masque, size=max(3, 2 * round(0.8 * self.ech) + 1))
        self.image = melanger(self.image, (74, 56, 42), cerne * 0.75)
        zone = self.image[y0:y1, x0:x1]
        m = (cadre[..., 3] > 0)[..., None]
        zone[...] = np.where(m, cadre[..., :3], zone)

    def arbres(self, arbres, especes):
        """Chaque arbre : une ombre au sol, puis une boule de feuilles éclairée par le nord-ouest."""
        u, v = self.px([a[1] for a in arbres], [a[2] for a in arbres])
        rayons = np.array([a[3] for a in arbres]) * 0.47 * self.ech
        marge = 40 * self.ech
        garde = [k for k in np.argsort(v) if -marge < u[k] < self.n + marge and -marge < v[k] < self.n + marge]
        ombre = np.zeros((self.n, self.n), np.uint8)
        for k in garde:
            r = rayons[k]
            cv2.circle(ombre, (round((u[k] + r * 0.55) * 16), round((v[k] + r * 0.6) * 16)), round(r * 16), 255, -1,
                       cv2.LINE_AA, 4)
        self.image = melanger(self.image, OMBRE, ndi.gaussian_filter(ombre / 255.0, max(0.5, 0.9 * self.ech)) * 0.42)
        toile = np.clip(self.image, 0, 255).astype(np.uint8).copy()

        def rond(cx, cy, r, couleur):
            if r > 0.25:
                cv2.circle(toile, (round(cx * 16), round(cy * 16)), round(r * 16),
                           tuple(np.clip(couleur, 0, 255).tolist()), -1, cv2.LINE_AA, 4)

        for k in garde:
            r, x, y = rayons[k], u[k], v[k]
            rng = np.random.default_rng((arbres[k][1] + 40000) * 100003 + arbres[k][2] + 40000)  # le même sur chaque tuile
            couleurs = especes[str(arbres[k][0])][1]
            clair = np.array(couleurs.get("Feuilles_lumiere", (139, 166, 75)), float) * rng.normal(1, 0.05)
            sombre = np.array(couleurs.get("Feuilles_ombre", (33, 79, 45)), float) * 1.25
            if r < 2.2:  # trop petit pour des feuilles
                rond(x, y, r, sombre)
                rond(x - r * 0.2, y - r * 0.2, r * 0.7, clair)
                continue
            boules = max(5, min(11, int(r)))
            for tour in range(3):
                part = (0, 0.5, 1)[tour]
                couleur = sombre + (clair * (0.98 + 0.1 * tour) - sombre) * part
                for angle in rng.uniform(0, 2 * math.pi, boules - 2 * tour):
                    loin = r * (0.58 - 0.16 * tour) * math.sqrt(rng.uniform(0.35, 1))
                    rond(x + math.cos(angle) * loin - r * 0.12 * tour, y + math.sin(angle) * loin - r * 0.13 * tour,
                         r * (0.46 - 0.09 * tour), couleur * rng.normal(1, 0.04))
        self.image = toile.astype(float)


def remplir(cadre, plan, hauteur, teinte):
    """Triangles (pixels, hauteur, couleur) vus de haut, avec un tampon de hauteur."""
    haut = np.full(cadre.shape[:2], -np.inf)
    for p, y, couleur in zip(plan, hauteur, teinte):
        (ax, ay), (bx, by), (cx, cy) = p
        aire = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if abs(aire) < 1e-3:
            continue  # paroi vue par la tranche
        u0, v0 = math.floor(p[:, 0].min()), math.floor(p[:, 1].min())
        u1, v1 = math.ceil(p[:, 0].max()) + 1, math.ceil(p[:, 1].max()) + 1
        gu, gv = np.meshgrid(np.arange(u0, u1) + 0.5, np.arange(v0, v1) + 0.5)
        w1 = ((gu - ax) * (cy - ay) - (gv - ay) * (cx - ax)) / aire
        w2 = ((bx - ax) * (gv - ay) - (by - ay) * (gu - ax)) / aire
        z = y[0] + w1 * (y[1] - y[0]) + w2 * (y[2] - y[0])
        zone = haut[v0:v1, u0:u1]
        m = (w1 >= -1e-3) & (w2 >= -1e-3) & (w1 + w2 <= 1.001) & (z > zone)
        zone[m] = z[m]
        cadre[v0:v1, u0:u1][m] = (*couleur, 255)


_modeles = {}


def lire_modele(nom):
    """Triangles par pièce (axes Roblox), couleurs du manifeste, et vrai si le toit est en bardeaux."""
    if nom not in _modeles:
        sys.path.insert(0, str(ICI))
        import couverture
        dossier = next(GLB.glob(f"*/{nom}.glb")).parent
        manifeste = json.loads((dossier / "manifeste.json").read_text(encoding="utf8"))
        fiche = next(m for m in manifeste["modeles"] if m["nom"] == nom)
        couleurs = fiche.get("couleurs_defaut") or {p: v["couleur"] for p, v in fiche["pieces"].items()}
        _modeles[nom] = (couverture.triangles(dossier / f"{nom}.glb"), couleurs,
                         fiche.get("textures", {}).get("Roof") == "RF_bois")
    return _modeles[nom]


def peindre(nom):
    x0, z0, cote = TUILES[nom]
    toile = Toile(x0, z0, cote, PIXELS * SURE)
    if cote < 20000:
        releve = json.loads(RELEVE.read_text(encoding="utf8"))
        plan = {(lot["nom"], round(lot["x"]), round(lot["z"])): lot.get("teintes", {})
                for lot in json.loads(PLAN.read_text(encoding="utf8"))["lots"]}
        toile.village()
        for b in releve["batiments"]:
            toile.modele(*b, plan.get((b[0], round(b[1]), round(b[2])), {}))
        toile.arbres(releve["arbres"], releve["especes"])
    image = np.clip(toile.image, 0, 255).astype(np.uint8)
    sortie = Image.fromarray(image).resize((PIXELS, PIXELS), Image.Resampling.LANCZOS)
    sortie.save(SORTIE / f"{nom}.png", optimize=True)
    print(nom, "peinte", flush=True)


# Cadre et icônes ----------------------------------------------------------------------------------------------------

IVOIRE, OR, OR_CLAIR, OR_SOMBRE, ENCRE = (244, 237, 222), (201, 162, 75), (255, 236, 168), (132, 96, 36), (43, 33, 24)
ICONES = ["fleche", "repere", "lieu", "auberge", "forge", "marche", "cloche", "colosse", "route"]


def cadre():
    """Anneau d'ivoire entre deux filets d'or, quatre pointes aux points cardinaux ; le milieu est vide."""
    k, n = 4, 512
    im = Image.new("RGBA", (n * k, n * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n * k / 2

    def anneau(r, large, couleur):
        r, large = r * k, large * k
        d.ellipse((c - r, c - r, c + r, c + r), outline=(*couleur, 255), width=round(large))

    anneau(252, 34, OR_SOMBRE)
    anneau(250, 30, OR)
    anneau(249, 6, OR_CLAIR)
    anneau(240, 16, IVOIRE)
    anneau(224, 5, OR_SOMBRE)
    anneau(222, 4, OR)
    for q in range(4):
        a = math.pi / 2 * q
        for r0, r1, demi, couleur in ((214, 252, 15, OR_SOMBRE), (218, 249, 11, OR_CLAIR)):
            def pt(r, t, a=a):
                return (c + (math.cos(a) * r - math.sin(a) * t) * k, c + (math.sin(a) * r + math.cos(a) * t) * k)
            milieu = (r0 + r1) / 2
            d.polygon([pt(r0, 0), pt(milieu, demi), pt(r1, 0), pt(milieu, -demi)], fill=(*couleur, 255))
    im = im.resize((n, n), Image.Resampling.LANCZOS)
    # Ombre légère vers l'intérieur : le monde paraît en creux.
    yy, xx = np.mgrid[0:n, 0:n] + 0.5
    r = np.hypot(xx - n / 2, yy - n / 2)
    creux = np.clip((r - 186) / 34, 0, 1) ** 2 * 130 * (r < 224)
    fond = np.zeros((n, n, 4), np.uint8)
    fond[..., :3], fond[..., 3] = (28, 20, 12), creux.astype(np.uint8)
    Image.alpha_composite(Image.fromarray(fond), im).save(SORTIE / "cadre.png", optimize=True)
    print("cadre peint")


def icones():
    """Planche de 4 x 4 cases de 128 pixels : dessins clairs, cernés d'encre, lisibles à 20 pixels."""
    case, k = 128, 4
    planche = Image.new("RGBA", (case * 4, case * 4), (0, 0, 0, 0))
    for rang, nom in enumerate(ICONES):
        im = Image.new("RGBA", (case * k, case * k), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)

        def forme(points, couleur, trait=7, ferme=True):
            p = [(x * k, y * k) for x, y in points]
            if trait:
                d.line(p + (p[:2] if ferme else []), fill=(*ENCRE, 255), width=trait * 2 * k, joint="curve")
            if ferme:
                d.polygon(p, fill=(*couleur, 255))

        def rond(x, y, r, couleur, trait=6):
            d.ellipse([(v) * k for v in (x - r - trait, y - r - trait, x + r + trait, y + r + trait)], fill=(*ENCRE, 255))
            d.ellipse([(v) * k for v in (x - r, y - r, x + r, y + r)], fill=(*couleur, 255))

        def bloc(x0, y0, x1, y1, couleur, trait=5):
            forme([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], couleur, trait)

        if nom == "fleche":
            forme([(64, 10), (106, 108), (64, 84), (22, 108)], IVOIRE, 8)
            d.polygon([(v[0] * k, v[1] * k) for v in ((64, 10), (106, 108), (64, 84))], fill=(*OR, 255))
        elif nom == "repere":
            forme([(64, 122), (32, 62), (96, 62)], (190, 54, 46), 7)
            rond(64, 48, 35, (190, 54, 46), 7)
            d.polygon([(v[0] * k, v[1] * k) for v in ((64, 119), (34, 62), (94, 62))], fill=(190, 54, 46, 255))
            rond(64, 48, 15, IVOIRE, 0)
        elif nom == "lieu":
            forme([(64, 12), (116, 64), (64, 116), (12, 64)], OR, 8)
            forme([(64, 38), (90, 64), (64, 90), (38, 64)], OR_CLAIR, 0)
        elif nom == "route":
            rond(64, 64, 50, (126, 156, 84))
            forme([(50, 112), (58, 18), (70, 18), (78, 112)], (240, 220, 176), 0)
            for y in (28, 50, 76):
                bloc(62, y, 66, y + 12, ENCRE, 0)
        else:
            fond = {"auberge": (158, 52, 42), "forge": (96, 68, 45), "marche": (62, 104, 58), "cloche": (38, 92, 168),
                    "colosse": (104, 98, 92)}[nom]
            rond(64, 64, 52, fond, 7)
            d.ellipse([v * k for v in (15, 15, 113, 113)], outline=(*OR, 255), width=4 * k)
            if nom == "auberge":  # une chope
                d.arc([v * k for v in (72, 48, 102, 84)], -90, 90, fill=(*IVOIRE, 255), width=8 * k)
                bloc(38, 44, 80, 94, IVOIRE, 0)
                for x in (44, 58, 72):
                    d.ellipse([v * k for v in (x - 12, 30, x + 12, 54)], fill=(255, 253, 247, 255))
                for x in (50, 64):
                    bloc(x - 2, 58, x + 3, 86, OR, 0)
            elif nom == "forge":  # une enclume
                forme([(24, 48), (46, 44), (100, 44), (100, 58), (80, 66), (76, 78), (92, 92), (36, 92), (52, 78),
                       (48, 66), (30, 58)], IVOIRE, 0)
            elif nom == "marche":  # une bourse
                forme([(52, 34), (76, 34), (70, 48), (58, 48)], IVOIRE, 0)
                d.ellipse([v * k for v in (36, 46, 92, 98)], fill=(*IVOIRE, 255))
                bloc(52, 46, 76, 51, OR, 0)
                d.ellipse([v * k for v in (55, 62, 73, 80)], fill=(*OR, 255))
            elif nom == "cloche":
                forme([(56, 34), (72, 34), (84, 56), (86, 78), (96, 88), (32, 88), (42, 78), (44, 56)], IVOIRE, 0)
                d.ellipse([v * k for v in (56, 84, 72, 100)], fill=(*OR, 255))
                d.ellipse([v * k for v in (58, 26, 70, 38)], fill=(*IVOIRE, 255))
            else:  # une tête de pierre
                forme([(42, 34), (86, 34), (92, 62), (82, 98), (46, 98), (36, 62)], (222, 214, 196), 0)
                bloc(44, 54, 58, 61, ENCRE, 0)
                bloc(70, 54, 84, 61, ENCRE, 0)
                bloc(61, 56, 67, 78, (176, 166, 148), 0)
                bloc(52, 85, 76, 89, ENCRE, 0)
        planche.paste(im.resize((case, case), Image.Resampling.LANCZOS), (rang % 4 * case, rang // 4 * case))
    planche.save(SORTIE / "icones.png", optimize=True)
    print("icônes peintes")


# Registre et module --------------------------------------------------------------------------------------------------

def empreinte(nom):
    return hashlib.sha256((SORTIE / f"{nom}.png").read_bytes()).hexdigest()[:16]


def module():
    """Écrit CarteImages.lua ; une tuile sans numéro Roblox n'y entre pas (sauf le continent, qui garde son fond uni)."""
    ids = json.loads(REGISTRE.read_text(encoding="utf8")) if REGISTRE.exists() else {}

    def image(nom):
        return f"rbxassetid://{ids[nom]['id']}" if ids.get(nom, {}).get("id") else ""

    lignes = []
    for nom, (x0, z0, cote) in sorted(TUILES.items(), key=lambda t: (-t[1][2], t[0])):
        if image(nom) or nom == "continent":
            lignes.append(f'\t{{ id = "{nom}", image = "{image(nom)}", x0 = {x0}, z0 = {z0}, cote = {cote}, pixels = {PIXELS} }},')
    cases = "\n".join(f"\t\t\t{nom} = {{ {r % 4}, {r // 4} }}," for r, nom in enumerate(ICONES))
    MODULE.write_text(f"""--!strict
-- GÉNÉRÉ par tools/carte/vue_de_haut.py : ne pas éditer à la main (relancer le script).
-- Images du monde vu de haut : angle nord-ouest et côté en studs, côté de l'image en pixels. Le nord est en haut.

export type Tuile = {{
	id: string,
	image: string,
	x0: number,
	z0: number,
	cote: number,
	pixels: number,
}}

-- stylua: ignore
local tuiles: {{ Tuile }} = {{
{chr(10).join(lignes)}
}}

return {{
	tuiles = tuiles,
	cadre = "{image('cadre')}",
	mer = {{ {', '.join(str(round(v)) for v in EAU_FOND)} }}, -- couleur du large, autour des images
	-- Planche d'icônes : place de chaque dessin, en cases de `cote` pixels.
	icones = {{
		image = "{image('icones')}",
		cote = 128,
		places = {{
{cases}
		}} :: {{ [string]: {{ number }} }},
	}},
}}
""", encoding="utf8", newline="")
    a_envoyer = [f.stem for f in sorted(SORTIE.glob("*.png")) if ids.get(f.stem, {}).get("empreinte") != empreinte(f.stem)]
    print("module écrit,", len(lignes), "tuiles ; à envoyer :", ", ".join(a_envoyer) or "rien")


def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    demandes = sys.argv[1:]
    if demandes != ["--module"]:
        sys.stdout.reconfigure(encoding="utf8")
        for nom in demandes or [*TUILES, "cadre", "icones"]:
            {"cadre": cadre, "icones": icones}.get(nom, lambda nom=nom: peindre(nom))()
    module()


if __name__ == "__main__":
    main()
