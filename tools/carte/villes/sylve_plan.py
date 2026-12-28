"""Hautépine, Croquevase et Selvent : du plan d'Atelier (docs/plans_villes) au relief, aux poses et aux arbres posables.

    lune run tools/carte/villes/cote_relief.luau -- -2816 896 -12672 -8832 art/export/envoi/sylve/hautepine_nat.json
    python tools/carte/villes/sylve_plan.py hautepine      -> hautepine.npz, hautepine_plan.json, planche .jpg

Tout tient dans le rectangle figé (docs/refonte/RELIEF_VILLES.md) ; au bord, le relief et les matières naturels sont
rendus tels quels. Chaque lot du plan est mis à plat dès maintenant, modèle livré ou non : une maison qui arrive se pose
sans retoucher le terrain. Repère : x = est, z = sud, y = haut, studs.
"""
import json
import math
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

RACINE = pathlib.Path(__file__).resolve().parents[3]
sys.path[:0] = [str(RACINE / "tools/carte"), str(RACINE / "tools/plans_villes")]
import importer_modeles as imp  # noqa: E402
import modeles as catalogue  # noqa: E402

ENVOI = RACINE / "art/export/envoi/sylve"
CAPTURES = RACINE / "docs/captures/ville_sylve"
PAS = 4.0
BORD = 72.0           # studs : bande rendue au relief naturel, au bord du rectangle
PLAT, TALUS = 2.5, 16.0  # autour de l'emprise d'un lot
CHAMPS, VILLAGE, ROUTE, STEPPE = "val_daube_champs/", "val_daube_village/", "val_daube_route/", "steppe_desert/"
RANGS = {"principale": 3, "secondaire": 2, "ruelle": 1, "sentier": 0}


def lisse(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Ville:
    def __init__(self, nom):
        self.nom = nom
        self.plan = json.loads((RACINE / f"docs/plans_villes/{nom}/plan.json").read_text(encoding="utf-8"))
        n = json.loads((ENVOI / f"{nom}_nat.json").read_text(encoding="utf-8"))
        self.w, self.d, self.x0, self.z0 = int(n["w"]), int(n["d"]), n["x0"], n["z0"]
        forme = (self.d, self.w)
        self.nat = np.array(n["hauteurs"], float).reshape(forme) / 10
        e = np.array(n["eaux"], float).reshape(forme) / 10
        self.eau = np.where(e < -900, np.nan, e)
        self.sol = np.array(n["noms"], dtype=object)[np.array(n["sols"]).reshape(forme)]
        self.sol_nat = self.sol.copy()
        self.routes, self.rivieres = n["routes"], n["rivieres"]
        self.H = self.nat.copy()
        self.X, self.Z = np.meshgrid(self.x0 + (np.arange(self.w) + 0.5) * PAS, self.z0 + (np.arange(self.d) + 0.5) * PAS)
        x1, z1 = self.x0 + self.w * PAS, self.z0 + self.d * PAS
        marge = np.minimum.reduce([self.X - self.x0, x1 - self.X, self.Z - self.z0, z1 - self.Z])
        self.dedans = lisse(12, BORD, marge)            # 0 au bord : rien n'y change
        self.poses, self.arbres, self.emprises = [], [], []
        self.alea = np.random.default_rng(sum(map(ord, nom)))
        self.grain = self.bruit(5, 1)
        c = catalogue.catalogue()
        self.fiches = {k: catalogue.proposer(k, v["largeur"], v["profondeur"], v["hauteur"], "", "", ronde=v.get("ronde", False))
                       for k, v in self.plan["modeles_a_faire"].items()}
        for l in self.plan["lots"]:
            if l["nom"] not in self.fiches:
                self.fiches[l["nom"]] = c.get(l["nom"]) or catalogue.proposer(l["nom"], 54, 44, 45, "", "")

    # ---------------------------------------------------------------------------------------- outils de grille
    def bruit(self, sigma, graine):
        """Bruit lissé, écart type 1, `sigma` en cases."""
        a = np.random.default_rng(graine * 7919 + 13).standard_normal((self.d, self.w))
        a = ndi.gaussian_filter(a, sigma, mode="nearest")
        return a / a.std()

    def case(self, x, z):
        return (int(np.clip((z - self.z0) // PAS, 0, self.d - 1)), int(np.clip((x - self.x0) // PAS, 0, self.w - 1)))

    def hauteur(self, x, z):
        return float(ndi.map_coordinates(self.H, [[(z - self.z0) / PAS - 0.5], [(x - self.x0) / PAS - 0.5]], order=1, mode="nearest")[0])

    def fenetre(self, pts, marge):
        p = np.array(pts, float)
        i0, j0 = self.case(p[:, 0].min() - marge, p[:, 1].min() - marge)
        i1, j1 = self.case(p[:, 0].max() + marge, p[:, 1].max() + marge)
        return slice(i0, i1 + 1), slice(j0, j1 + 1)

    def distance_poly(self, pts, marge):
        """(fenêtre, distance signée au polygone : négative dedans)."""
        f = self.fenetre(pts, marge)
        X, Z = self.X[f], self.Z[f]
        p = np.array(pts, float)
        q = np.roll(p, -1, 0)
        d, dedans = np.full(X.shape, np.inf), np.zeros(X.shape, bool)
        for (ax, az), (bx, bz) in zip(p, q):
            vx, vz = bx - ax, bz - az
            t = np.clip(((X - ax) * vx + (Z - az) * vz) / max(vx * vx + vz * vz, 1e-6), 0, 1)
            d = np.minimum(d, np.hypot(X - ax - t * vx, Z - az - t * vz))
            if az != bz:
                dedans ^= ((az > Z) != (bz > Z)) & (X < (bx - ax) * (Z - az) / (bz - az) + ax)
        return f, np.where(dedans, -d, d)

    def distance_axe(self, axe, marge):
        f = self.fenetre(axe, marge)
        X, Z = self.X[f], self.Z[f]
        d = np.full(X.shape, np.inf)
        for (ax, az), (bx, bz) in zip(axe[:-1], axe[1:]):
            vx, vz = bx - ax, bz - az
            t = np.clip(((X - ax) * vx + (Z - az) * vz) / max(vx * vx + vz * vz, 1e-6), 0, 1)
            d = np.minimum(d, np.hypot(X - ax - t * vx, Z - az - t * vz))
        return f, d

    # ---------------------------------------------------------------------------------------- relief
    def adoucir_rues(self, exclus=()):
        """Chaussées sans bosse ni dévers brusque ; l'eau et les berges restent."""
        doux = ndi.gaussian_filter(self.H, 3)
        poids = np.zeros_like(self.H)
        for nom, r in self.plan["rues"].items():
            if r["genre"] in ("passerelle", "pont") or nom in exclus:
                continue
            f, d = self.distance_axe(r["axe"], r["largeur"] / 2 + 14)
            poids[f] = np.maximum(poids[f], 1 - lisse(r["largeur"] / 2, r["largeur"] / 2 + 10, d))
        for pts in [self.plan["place"], *self.plan["places"].values()]:
            f, d = self.distance_poly(pts, 16)
            poids[f] = np.maximum(poids[f], 1 - lisse(-2, 12, d))
        poids *= self.dedans * self.loin_eau
        self.H += (doux - self.H) * poids

    def asseoir_lots(self, sauf=()):
        """Chaque lot est mis à plat à la hauteur du plan ; entre deux lots voisins, les talus se partagent."""
        somme, total, fort = np.zeros_like(self.H), np.zeros_like(self.H), np.zeros_like(self.H)
        for l in self.plan["lots"]:
            if l["nom"] in sauf:
                continue
            m = self.fiches[l["nom"]]
            coins = m.coins(l["x"], l["z"], l["lacet"])
            self.emprises.append((l["nom"], coins))
            f, d = self.distance_poly(coins, PLAT + TALUS + 4)
            u = 1 - lisse(PLAT, PLAT + TALUS, d)
            p = u ** 3 + (d <= PLAT) * 1000
            somme[f] += p * l["sol"]
            total[f] += p
            fort[f] = np.maximum(fort[f], u)
        cible = np.where(total > 0, somme / np.maximum(total, 1e-9), self.H)
        self.H += (cible - self.H) * fort * self.dedans * self.loin_eau

    # ---------------------------------------------------------------------------------------- matières
    def peindre(self, f, masque, nom):
        g = self.sol[f]
        g[masque & (self.dedans[f] > 0.5) & np.isnan(self.eau[f])] = nom

    def peindre_rues(self, matieres, sauf=()):
        """`matieres` : genre -> (cœur, bord). Du sentier à la grande rue : la plus large passe au-dessus."""
        for nom, r in sorted(self.plan["rues"].items(), key=lambda x: RANGS.get(x[1]["genre"], -1)):
            if r["genre"] not in matieres or nom in sauf:
                continue
            coeur, bord = matieres[r["genre"]]
            demi = max(r["largeur"] / 2, 3.2)
            f, d = self.distance_axe(r["axe"], demi + 8)
            d = d + self.grain[f] * min(1.4, demi * 0.22)
            if bord:
                self.peindre(f, d < demi + 1.5, bord)
            self.peindre(f, d < (demi - 1.5 if bord else demi), coeur)

    # ---------------------------------------------------------------------------------------- poses
    def poser(self, cle, x, z, lacet, y=None, rang="Decor", emprise=True, **plus):
        """`cle` : « domaine/modèle », ou nom d'un lot du plan."""
        nom = cle.split("/")[-1]
        m = catalogue.catalogue().get(nom) or self.fiches.get(nom)
        if emprise and m:
            self.emprises.append((nom, m.coins(x, z, lacet)))
        self.poses.append({"nom": nom, "cle": f"{nom}_{round(x)}_{round(z)}", "rang": rang, "x": round(x, 2), "z": round(z, 2),
                           "y": round(self.hauteur(x, z) if y is None else y, 2), "lacet": round(lacet, 1), **plus})

    def poser_lots(self, remplaces=None):
        """Tous les lots, livrés ou non : le poseur saute ceux dont le modèle manque et les prend au passage suivant."""
        for l in self.plan["lots"]:
            y = l["sol"]
            lacet = l["lacet"] + (180 if l.get("avant_modele") == "-z" else 0)
            t = {k: v for k, v in (l.get("teintes") or {}).items()}
            self.poses.append({"nom": l["nom"], "cle": f"{l['nom']}_{l['n']}", "rang": "Lieux" if l.get("unique") else "Maisons",
                               "x": l["x"], "z": l["z"], "y": y, "lacet": lacet, "lot": l["n"], **({"couleurs": t} if t else {})})

    def ligne(self, modele, pts, long, lacet_plus=0.0, trous=(), rang="Clotures"):
        """Modules bout à bout le long d'une ligne brisée ; `trous` : (x, z, rayon) laissés ouverts."""
        reste = 0.0
        for (ax, az), (bx, bz) in zip(pts[:-1], pts[1:]):
            L = math.hypot(bx - ax, bz - az)
            n = max(1, round(L / long))
            if L < long * 0.6:
                continue
            lacet = math.degrees(math.atan2(-(bz - az), bx - ax)) + lacet_plus
            for k in range(n):
                t = (k + 0.5) / n
                x, z = ax + (bx - ax) * t, az + (bz - az) * t
                if any(math.hypot(x - a, z - b) < r for a, b, r in trous) or self.sur_rue(x, z, long / 2):
                    continue
                self.poser(modele, x, z, lacet, rang=rang)
        return reste

    def sur_rue(self, x, z, marge):
        i, j = self.case(x, z)
        k = int(marge // PAS)
        return bool(self.rue[max(i - k, 0):i + k + 1, max(j - k, 0):j + k + 1].any())

    def cartes(self):
        self.rue = np.zeros_like(self.H, bool)
        self.acces = np.full_like(self.H, 400.0)      # distance à une rue ou une place
        for r in self.plan["rues"].values():
            if r["genre"] in ("passerelle", "pont"):
                continue
            f, d = self.distance_axe(r["axe"], 400)
            self.rue[f] |= d < r["largeur"] / 2 + 1
            self.acces[f] = np.minimum(self.acces[f], d - r["largeur"] / 2)
        for pts in [self.plan["place"], *self.plan["places"].values()]:
            f, d = self.distance_poly(pts, 200)
            self.rue[f] |= d < 0
            self.acces[f] = np.minimum(self.acces[f], d)
        eau = ~np.isnan(self.eau)
        self.dist_eau = ndi.distance_transform_edt(~eau) * PAS
        self.loin_eau = lisse(6, 22, self.dist_eau)

    def libre(self, x, z, marge):
        """Aucune emprise à moins de `marge` studs."""
        p = np.array([x, z])
        for _, c in self.emprises:
            c = np.array(c)
            if np.linalg.norm(c.mean(0) - p) > 90:
                continue
            q = np.roll(c, -1, 0)
            v = q - c
            t = np.clip(((p - c) * v).sum(1) / np.maximum((v * v).sum(1), 1e-6), 0, 1)
            if np.linalg.norm(p - c - v * t[:, None], axis=1).min() < marge:
                return False
            s = np.cross(v, p - c)
            if (s > 0).all() or (s < 0).all():
                return False
        return True

    def arbre(self, modele, x, z, lacet, echelle, moyen=45, attend=False):
        i, j = self.case(x, z)
        if not np.isnan(self.eau[i, j]):
            return False
        niveau = "attend" if attend else "moyen" if self.acces[i, j] < moyen else "loin"
        self.arbres.append([modele, round(x, 1), round(z, 1), round(lacet) % 360, round(echelle, 2), niveau])
        return True

    # ---------------------------------------------------------------------------------------- sorties
    def ecrire(self):
        ENVOI.mkdir(parents=True, exist_ok=True)
        np.savez_compressed(ENVOI / f"{self.nom}.npz", H=self.H, sol=self.sol.astype(str), niveau=self.eau, x0=self.x0, z0=self.z0)
        (ENVOI / f"{self.nom}_plan.json").write_text(json.dumps({"poses": self.poses, "arbres": self.arbres}, ensure_ascii=False),
                                                     encoding="utf-8")
        gz, gx = np.gradient(self.H, PAS)
        for l in self.plan["lots"]:
            i, j = self.case(l["x"], l["z"])
            if abs(self.H[i, j] - l["sol"]) > 0.6 and not l.get("eau"):
                print("  lot mal assis", l["n"], l["nom"], round(self.H[i, j], 1), "au lieu de", l["sol"])
        rue = self.rue & (self.dist_eau > 24)
        print(f"{self.nom} : {len(self.poses)} poses, {len(self.arbres)} arbres ; sol {self.H.min():.0f} à {self.H.max():.0f} ; pente des rues "
              f"95 % sous {np.percentile(np.hypot(gx, gz)[rue], 95):.2f} ; matières {sorted(set(self.sol.ravel()))}")

    def planche(self, couleurs, cadre=None):
        x0, z0, x1, z1 = cadre or (self.x0, self.z0, self.x0 + self.w * PAS, self.z0 + self.d * PAS)
        i0, j0 = self.case(x0, z0)
        i1, j1 = self.case(x1, z1)
        gz, gx = np.gradient(self.H, PAS)
        ombre = np.clip(1 - 1.6 * gx - 1.6 * gz, 0.45, 1.5)[..., None]
        im = np.zeros((self.d, self.w, 3))
        for n in set(self.sol.ravel()):
            im[self.sol == n] = couleurs.get(n, (255, 0, 255))
        im = np.where(np.isnan(self.eau)[..., None], im * ombre, (62, 110, 128))
        im = Image.fromarray(np.clip(im[i0:i1, j0:j1], 0, 255).astype(np.uint8))
        k = max(1, round(1500 / im.width))
        im = im.resize((im.width * k, im.height * k), Image.NEAREST)
        t = ImageDraw.Draw(im)
        e = k / PAS
        vu = lambda p: ((p[0] - x0) * e, (p[1] - z0) * e)  # noqa: E731
        prets = {p["nom"] for p in self.poses if p["rang"] not in ("Maisons", "Lieux")}
        for nom, c in self.emprises:
            t.polygon([vu(p) for p in c], outline=(250, 240, 200) if nom in prets else (90, 60, 40))
        for m, x, z, _, s, niveau in self.arbres:
            a, b = vu((x, z))
            r = 11 * s * e
            t.ellipse((a - r, b - r, a + r, b + r), outline={"loin": (30, 70, 34), "moyen": (16, 46, 24), "attend": (220, 120, 90)}[niveau])
        CAPTURES.mkdir(parents=True, exist_ok=True)
        im.convert("RGB").save(CAPTURES / f"plan_{self.nom}.jpg", quality=86)


# ================================================================================================ Hautépine
def pont(v, x, z, lacet, base, eau, demi_large=12.5):
    """Culées de pont_midi (71 x 24,6 ; chaussée des bouts à 11, passage libre de 42) : approches à niveau, lit creusé."""
    a = math.radians(lacet)
    dx, dz = v.X - x, v.Z - z
    u, t = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)   # le long de la route, en travers
    seuil = base + 11.0
    loin = np.hypot(np.maximum(np.abs(u) - 50, 0), np.maximum(np.abs(t) - demi_large, 0))
    k = (1 - lisse(0, 18, loin)) * (np.abs(u) > 30)
    v.H += (seuil - v.H) * k
    sous = (np.abs(u) < 33.5) & (np.abs(t) < demi_large + 3)
    v.H = np.where(sous, np.minimum(v.H, seuil - 1.5), v.H)
    lit = 1 - lisse(0, 10, np.hypot(np.maximum(np.abs(u) - 18, 0), np.maximum(np.abs(t) - 17, 0)))
    v.H = np.where(lit > 0, np.minimum(v.H, v.H + (eau - 7 - v.H) * lit), v.H)
    v.eau = np.where((np.abs(u) < 34) & (np.abs(t) < 30) & (v.H < eau - 0.3), eau, v.eau)
    v.poser(ROUTE + "pont_midi", x, z, lacet, y=base, rang="Ponts")


FORET = ("chene_a", "hetre_a", "chataignier_a", "hetre_b", "chene_b", "orme_a", "frene_a", "chataignier_b", "bouleau_a", "bouleau_b")
JEUNES = ("hetre_j", "chene_j", "chataignier_j", "bouleau_j", "orme_j")


def hautepine():
    v = Ville("hautepine")
    p = v.plan
    v.cartes()
    # Le marais du biome s'arrête aux portes : la forêt couvre tout le rectangle, sauf la bande du bord et les rives.
    n1, n2 = v.bruit(14, 2), v.bruit(5, 3)
    nature = np.isin(v.sol, ["Mud", "LeafyGrass", "Grass"]) & (v.dedans > 0.5) & np.isnan(v.eau) & (v.dist_eau > 10 + 4 * v.grain)
    futaie = np.zeros_like(v.H)
    for liste in p["arbres"].values():
        for x, z, *_ in liste:
            futaie[v.case(x, z)] += 1
    futaie = ndi.gaussian_filter(futaie, 5)
    futaie /= futaie.max()
    # Le tapis d'aiguilles s'éteint par taches avec la distance, au lieu de s'arrêter au cadre.
    bord = hors_clairiere(v, p["cadre"])
    futaie = np.maximum(futaie, 0.22 * lisse(-60, 0, bord)) * (1 - lisse(-40, 330, bord + 45 * n1))
    v.sol[nature] = "hp_mousse"
    v.sol[nature & (n1 * 0.6 + n2 * 0.5 + 0.35 * v.grain + 2.2 * futaie > 1.05)] = "hp_aiguilles"
    v.adoucir_rues()
    v.asseoir_lots()
    # Pont du Gel : là où l'axe figé de la route coupe le fleuve.
    v.sol[(v.dist_eau < 3) & np.isnan(v.eau)] = "Mud"
    v.peindre_rues({"principale": ("hp_chemin", "hp_aiguilles"), "secondaire": ("hp_chemin", "hp_aiguilles"),
                    "ruelle": ("hp_chemin", "hp_aiguilles"), "sentier": ("hp_aiguilles", None)})
    for nom, pts in {"place": p["place"], **p["places"]}.items():
        f, d = v.distance_poly(pts, 12)
        d = d + 2.0 * v.grain[f]
        v.peindre(f, d < 2, "hp_aiguilles")
        use = n2[f] + 0.5 * v.grain[f]
        v.peindre(f, (d < -5) & (use > (0.15 if nom == "place" else -0.2)), "hp_charbon" if "Charbon" in nom else "hp_chemin")
    f, d = v.distance_poly(next(z for z in p["zones"] if z["nom"] == "Pré du Tir")["forme"], 8)
    v.peindre(f, d + 2 * v.grain[f] < 0, "Grass")
    v.poser_lots()

    # Pont du Gel (route figée) : milieu cherché dans l'eau, sur l'axe.
    axe = next(r for r in v.routes if r["id"] == "route_du_gel")["points"]
    pts = [q for q in axe if -11720 < q[1] < -11480]
    dans = []
    for a, b in zip(pts[:-1], pts[1:]):
        for t in np.linspace(0, 1, 30):
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if not np.isnan(v.eau[v.case(x, z)]):
                dans.append((x, z))
    (ax, az), (bx, bz) = dans[0], dans[-1]
    print(f"  Pont du Gel : eau de ({ax:.0f}, {az:.0f}) à ({bx:.0f}, {bz:.0f}), {math.hypot(ax - bx, az - bz):.0f} studs")
    lacet = math.degrees(math.atan2(-(bz - az), bx - ax))
    pont(v, (ax + bx) / 2, (az + bz) / 2, lacet, 33.6, 41.0)

    # Clairière des Scieurs : grumes et outils sur les bords, la roue reste dégagée.
    for x, z, l in ((-1505, -10740, 25), (-1494, -10727, 40), (-1509, -10826, -30), (-1433, -10745, -70), (-1432, -10800, 70),
                    (-1445, -10731, -45)):
        v.poser(CHAMPS + "tas_de_bois", x, z, l)
    v.poser(CHAMPS + "brouette_outils", -1500, -10772, 100)
    # Clairière des Chasseurs et place : bancs, puits, étals d'une halle à venir.
    for x, z, l in ((-1300, -10962, 215), (-1360, -10948, 160), (-1297, -11008, 300)):
        v.poser(VILLAGE + "banc_fete", x, z, l)
    v.poser(CHAMPS + "tas_de_bois", -1318, -11023, 10)
    v.poser(VILLAGE + "puits_village", -1080, -10838, 30)
    for x, z, l in ((-1036, -10798, 65), (-970, -10812, -40), (-986, -10748, 160), (-1030, -10756, 215), (-1006, -10828, 8)):
        v.poser(VILLAGE + "banc_fete", x, z, l)
    v.poser(VILLAGE + "etal_fruits_village", -1078, -10795, 100)
    v.poser(VILLAGE + "etal_soupe", -1071, -10774, 118)
    # Peaux, Ruches, Archers, Conteuses, Charbon, Dix.
    for nom, x, z, l in (("tas_de_bois", -1322, -10548, 60), ("abreuvoir_pre", -1255, -10560, 90), ("tas_de_bois", -1099, -11196, 20),
                         ("tas_de_bois", -1128, -11180, 80), ("brouette_outils", -1070, -11192, 200), ("tas_de_bois", -1108, -11150, -15),
                         ("abreuvoir_pre", -1111, -10607, 55), ("brouette_outils", -742, -10562, 20)):
        v.poser(CHAMPS + nom, x, z, l)
    # Jardins d'ombre et coupes replantées : cultures sous clôture.
    cultures(v, "Jardins d'ombre", ("parcelle_choux", "parcelle_sillons"), "cloture_tressee")
    for i, z in enumerate(q for q in p["zones"] if q["genre"] == "tourbe"):
        cultures(v, z, ("parcelle_sillons",), "cloture_bois_16")
    # Pré du Tir : lisse de bois tout autour, ouverte vers la clairière.
    pre = next(z for z in p["zones"] if z["nom"] == "Pré du Tir")["forme"]
    c = np.mean(pre, 0)
    v.ligne(CHAMPS + "cloture_bois_16", [tuple(c + (np.array(q) - c) * 1.06) for q in [*pre, pre[0]]], 16, trous=((-705, -10978, 22),))
    # Lisse le long de l'Allée de la Grande Chasse et à l'entrée sud.
    for a, b in (((-1262, -10252), (-1290, -10214)), ((-1284, -10268), (-1310, -10238))):
        v.ligne(CHAMPS + "cloture_bois_16", [a, b], 16)

    # Arbres du plan pris dans la bibliothèque à petites feuilles. Pins noirs et grands arbres : emplacements en attente
    # (le poseur les prend dès que leur modèle est dans la bibliothèque de la ville).
    noms = {"Arbre_chataignier_01": ("chataignier_a",), "Arbre_chataignier_02": ("chataignier_b",), "Arbre_frene_01": ("frene_a", "frene_b"),
            "Arbre_orme_03": ("orme_a",)}
    pris = []
    for essence, liste in p["arbres"].items():
        for i, (x, z, l, s) in enumerate(liste):
            if bord[v.case(x, z)] > 30 + 170 * v.alea.random():  # coins du cadre : on éclaircit
                continue
            choix = noms.get(essence, (essence,))
            if v.libre(x, z, 5) and v.arbre(choix[i % len(choix)], x, z, l, s * (1.25 if essence in noms else 1), attend=essence not in noms):
                pris.append((x, z))
    lisiere(v, p["cadre"], pris, 1400, 24)
    v.ecrire()
    v.planche(HP_COULEURS)


HP_COULEURS = {"hp_mousse": (84, 112, 58), "hp_aiguilles": (122, 96, 66), "hp_chemin": (160, 134, 98), "hp_charbon": (84, 76, 70),
               "Mud": (92, 74, 56), "Grass": (124, 152, 84), "LeafyGrass": (92, 128, 66), "Ground": (140, 112, 76), "Cobblestone": (150, 146, 138)}


def cultures(v, zone, parcelles, cloture):
    z = zone if isinstance(zone, dict) else next(q for q in v.plan["zones"] if q["nom"] == zone)
    pts = np.array(z["forme"], float)
    c = pts.mean(0)
    u = pts - c
    _, _, axes = np.linalg.svd(u)
    a, b = axes[0], axes[1]
    s, t = u @ a, u @ b
    lacet = math.degrees(math.atan2(-a[1], a[0]))
    k = 0
    for i in np.arange(math.ceil(s.min() / 32), math.floor(s.max() / 32) + 1):
        for j in np.arange(math.ceil(t.min() / 32), math.floor(t.max() / 32) + 1):
            p = c + a * i * 32 + b * j * 32
            f, d = v.distance_poly(z["forme"], 10)
            i0, j0 = v.case(*p)
            if d[i0 - f[0].start, j0 - f[1].start] < -9 and v.libre(p[0], p[1], 14) and not v.sur_rue(p[0], p[1], 20):
                v.poser(CHAMPS + parcelles[k % len(parcelles)], p[0], p[1], lacet, rang="Champs")
                k += 1
    contour = [tuple(c + (q - c) * 1.12) for q in [*pts, pts[0]]]
    v.ligne(CHAMPS + cloture, contour, 16, trous=((contour[0][0], contour[0][1], 12),))
    return k


def hors_clairiere(v, cadre):
    """Distance au bord d'une ville ronde aux contours irréguliers (négative dedans). Le cadre du plan est un rectangle :
    le suivre donne un carré de forêt, visible du ciel et de la carte."""
    x0, z0, x1, z1 = cadre
    a, b = (x1 - x0) / 2, (z1 - z0) / 2
    r = np.hypot((v.X - x0 - a) / a, (v.Z - z0 - b) / b) * min(a, b)
    return r - min(a, b) + 58 * v.bruit(28, 21) + 24 * v.bruit(9, 22) + 6 * v.grain


def lisiere(v, cadre, pris, combien, ecart):
    """Forêt autour de la ville : dense près des maisons et le long des routes, clairsemée ensuite, avec des trouées."""
    dehors = np.maximum(hors_clairiere(v, cadre), 0)
    route = np.full_like(v.H, 900.0)
    for r in v.routes:
        f, d = v.distance_axe([q[:2] for q in r["points"] if v.x0 - 300 < q[0] < v.x0 + v.w * PAS + 300 and v.z0 - 300 < q[1] < v.z0 + v.d * PAS + 300], 900)
        route[f] = np.minimum(route[f], d)
    gz, gx = np.gradient(v.H, PAS)
    trouees = v.bruit(16, 11)
    envie = np.maximum(1 - dehors / 620, 1.05 - route / 260) + 0.28 * trouees
    ok = (dehors > 8) & (route > 24) & (v.dist_eau > 12) & (v.dedans > 0.3) & (np.hypot(gx, gz) < 0.7) & (envie > 0.35) & (v.acces > 16)
    I, J = np.nonzero(ok)
    ordre = v.alea.permutation(len(I))
    ordre = ordre[np.argsort(-(envie[I[ordre], J[ordre]] + v.alea.random(len(ordre)) * 0.9), kind="stable")]
    boites = {}
    for x, z in pris:
        boites.setdefault((int(x // 48), int(z // 48)), []).append((x, z))
    n = 0
    for k in ordre:
        if n >= combien:
            break
        i, j = I[k], J[k]
        x, z = v.X[i, j] + v.alea.uniform(-1.9, 1.9), v.Z[i, j] + v.alea.uniform(-1.9, 1.9)
        e = ecart * (1.25 - 0.35 * np.clip(trouees[i, j], -1, 1))
        a, b = int(x // 48), int(z // 48)
        if any(math.hypot(x - p, z - q) < e for da in (-1, 0, 1) for db in (-1, 0, 1) for p, q in boites.get((a + da, b + db), ())):
            continue
        jeune = v.alea.random() < 0.16
        m = (JEUNES if jeune else FORET)[int(v.alea.integers(5 if jeune else len(FORET)))]
        if v.libre(x, z, 8) and v.arbre(m, x, z, v.alea.integers(360), v.alea.uniform(0.9, 1.45), moyen=0):
            boites.setdefault((a, b), []).append((x, z))
            n += 1
    v.route = route


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    globals()[sys.argv[1]]()
