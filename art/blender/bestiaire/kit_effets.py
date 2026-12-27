"""Kit du bestiaire, 6/6 : effets. Vérifie EFFETS comme src/shared/logic/Vfx.lua, écrit effets.json et esquisse les effets dans le film."""
import json
import math
import os
import re

import numpy as np
from PIL import Image

import kit_rendu as rendu

B2J = np.array([[-1.0, 0, 0], [0, 0, 1], [0, 1, 0]])
LIEN = {"attack": ("attaque",), "special": ("speciale",), "ultimate": ("ultime",), "death": ("mort",)}
IMAGE = {"spark": "spark_dot", "smoke": "dust_puff", "flame": "glow_soft", "shard": "shard_burst", "orb": "glow_core", "leaf": "streak_trail", "rune": "magic_circle",
         "bolt": "lightning_a", "drop": "spark_dot", "feather": "streak_trail"}


def liste_lua(texte, nom):
    b = re.search(r"Vfx\.%s =\s*set\(\{(.*?)\}\)" % nom, texte, re.S)
    return set(re.findall(r'"(\w+)"', b.group(1)))


class Effets:
    def __init__(self, racine, effets, H):
        self.e, self.H = effets, H
        self.dossier = os.path.join(racine, "art", "vfx", "textures")
        self.cache = {}

    def timbre(self, nom, r):
        r = int(min(max(r, 1), 220))
        k = (nom, r)
        if k not in self.cache:
            im = Image.open(os.path.join(self.dossier, IMAGE.get(nom, nom) + ".png")).convert("RGBA").resize((2 * r + 1, 2 * r + 1), Image.LANCZOS)
            a = np.asarray(im, float) / 255
            self.cache[k] = a[..., :3].mean(2) * a[..., 3]
        return self.cache[k]

    def pour(self, A, t, W, P, sq):
        actifs = []
        for nom, e in self.e.items():
            g = nom.split("_")[0]
            if g == "aura":
                actifs += [(l, None) for l in e["layers"]] if A.nom != "mort" else []
            elif A.nom in LIEN.get(g, ()) or A.nom == e.get("animation"):
                for l in e["layers"]:
                    deb = A.reperes.get(l.get("repere"), 0.0 if g == "death" else A.reperes.get("impact", 0.0)) + (l.get("delay") or 0)
                    if deb <= t <= deb + l["duration"]:
                        actifs.append((l, (t - deb) / l["duration"]))
        if not actifs:
            return None

        def dessus(cam, im):
            for l, f in actifs:
                self.couche(cam, im, l, f, t, W, P, sq)
            return im
        return dessus

    def couche(self, cam, im, l, f, t, W, P, sq):
        H = self.H
        j = sq.i.get(l.get("joint"), 0)
        o = P[j] + W[j] @ np.array(l.get("offset") or (0, 0, 0), float)
        if l["anchor"] == "target":
            o = np.array([0, 0.45 * H, -0.95 * H]) + np.array(l.get("offset") or (0, 0, 0), float)
        elif l["anchor"] in ("ground", "area"):
            o = np.array([o[0], 0.05, o[2]])
        c1 = rendu._lin(np.array(l["color"]) / 255)
        c2 = rendu._lin(np.array(l.get("color2") or l["color"]) / 255)
        taille, k = l["size"], l["kind"]
        aura = f is None
        rng = np.random.default_rng(len(str(l)) * 97 + int(taille * 100))

        def point(p, r, c, a, tex):
            q, _, w = cam.projeter((np.asarray(p, float) @ B2J)[None])
            s = self.timbre(tex, r * cam.f / w[0])
            n = s.shape[0] // 2
            x, y = int(q[0, 0]) - n, int(q[0, 1]) - n
            x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + 2 * n + 1, im.shape[1]), min(y + 2 * n + 1, im.shape[0])
            if x1 > x0 and y1 > y0:
                m = (s[y0 - y:y1 - y, x0 - x:x1 - x] * min(a, 1))[..., None]
                z = im[y0:y1, x0:x1]
                im[y0:y1, x0:x1] = z * (1 - m) + m * c if tex == "smoke" else z + m * c

        def cercle(r, larg, a, c, y=0.06, plein=False):
            g = cam.sol() @ B2J.T
            d = np.hypot(g[..., 0] - o[0], g[..., 2] - o[2])
            m = np.nan_to_num(np.exp(-((d - r) / larg) ** 2) if not plein else (d < r) * 0.5 + np.exp(-((d - r) / larg) ** 2), nan=0.0)
            im[:] = im + np.clip(m, 0, 1)[..., None] * a * c
        g = 0.0 if aura else f
        fondu = 1 - g ** 2
        if k in ("burst", "aura"):
            n = l.get("count") or 8
            v = l.get("speed") or 2
            n = max(1, round(n * l["duration"])) if aura else n
            for i in range(n):
                u = rng.normal(size=3)
                u /= np.linalg.norm(u)
                u[1] = abs(u[1]) * 0.8 + 0.1
                q = ((t / l["duration"] + i / n) % 1.0) if aura else g
                d = v * l["duration"] * (q if aura else 1 - (1 - q) ** 2) * rng.uniform(0.45, 1)
                p = o + u * (d + (rng.uniform(0, 0.12) * H if aura else 0)) - np.array([0, 0 if aura else 1.2 * q * q, 0])
                a = math.sin(math.pi * q) if aura else 1 - q ** 2
                point(p, taille * rng.uniform(0.35, 0.6) * (1 + (0.8 * q if l.get("texture") == "smoke" else -0.5 * q)), c1 + (c2 - c1) * q, a * 0.8, l.get("texture"))
        elif k in ("shockwave", "ring"):
            r = taille / 2 * ((1 - (1 - g) ** 2) if k == "shockwave" else 1)
            cercle(r, 0.06 * taille + 0.05, fondu * 0.7, c1)
        elif k == "decal":
            cercle(taille / 2, 0.15, fondu * 0.45, c1, plein=True)
        elif k == "flash":
            point(o, taille, c1, fondu * 0.8, "orb")
        elif k == "column":
            for i in range(14):
                point(o + (0, i * 0.09 * H, 0), taille * (0.75 - 0.03 * i), c1 + (c2 - c1) * i / 14, fondu * 0.55, "orb")
        elif k == "orbit":
            n = l.get("count") or 6
            for i in range(n):
                a = i / n * 6.2832 + t * (l.get("speed") or 3)
                point(o + (math.cos(a) * taille, 0.3 * math.sin(a * 2 + i), math.sin(a) * taille), 0.12 * H / 2, c1 if i % 2 else c2, 0.9 * (1 if aura else fondu), l.get("texture"))
        elif k in ("projectile", "beam"):
            b = np.array([o[0], 0.4 * H, -1.6 * H])
            if k == "projectile":
                for i in range(6):
                    point(o + (b - o) * max(0, g - i * 0.03), taille * (0.6 - 0.07 * i), c1 + (c2 - c1) * i / 6, 0.8, "orb")
            else:
                for i in range(30):
                    point(o + (b - o) * i / 30, taille * 0.4, c1, fondu * 0.5, "orb")
        elif k in ("trail", "sweep"):
            for i in range(10):
                point(o + W[j] @ np.array([0, 0, 0.04 * i * H * (1 - g)]), taille * 0.3 * (1 - i / 12), c1 + (c2 - c1) * i / 10, fondu * 0.4, "orb")


def preparer(mod, sq, squelette, racine, dire):
    E = getattr(mod, "EFFETS", {}) or {}
    texte = open(os.path.join(racine, "src", "shared", "logic", "Vfx.lua"), encoding="utf-8").read()
    genres, ancres, textures = (liste_lua(texte, n) for n in ("kinds", "anchors", "textures"))
    boss = str(getattr(mod, "RANG", "")).lower() == "boss"
    fautes = []
    voulus = ["attack", "special", "death", "aura"] + (["ultimate"] if boss else [])
    if not E:
        dire("ERREUR", "aucun effet dans EFFETS")
    for g in voulus:
        if E and f"{g}_{mod.ID}" not in E:
            fautes.append(f"{g}_{mod.ID} manque")
    reperes = {n: set(a.reperes) for n, a in sq.anims.items()}
    for nom, e in E.items():
        g = nom.split("_")[0]
        aura = g == "aura"
        L = e.get("layers") or []
        if not 1 <= len(L) <= 5:
            fautes.append(f"{nom} : 1 à 5 couches")
        for i, l in enumerate(L, 1):
            def tester(ok, quoi):
                if not ok:
                    fautes.append(f"{nom} couche {i} : {quoi}")
            borne = lambda v, a, b: isinstance(v, (int, float)) and a <= v <= b
            coul = lambda c: c is not None and len(c) == 3 and all(borne(v, 0, 255) for v in c)
            tester(l.get("kind") in genres, f"kind {l.get('kind')}")
            tester(l.get("anchor") in ancres, f"anchor {l.get('anchor')}")
            tester(l.get("texture") in textures or (l.get("kind") == "sweep" and "texture" not in l), f"texture {l.get('texture')}")
            tester(coul(l.get("color")), "color")
            tester("color2" not in l or coul(l["color2"]), "color2")
            tester(borne(l.get("size"), 0.2, 40), "size 0,2 à 40")
            tester(borne(l.get("duration"), 0.05, 6), "duration 0,05 à 6")
            tester("delay" not in l or borne(l["delay"], 0, 3), "delay 0 à 3")
            tester("speed" not in l or borne(l["speed"], 0, 60), "speed 0 à 60")
            tester("count" not in l or (borne(l["count"], 0, 20 if aura else 60) and l["count"] == int(l["count"])), "count entier, 60 au plus (20 pour une aura)")
            tester((l.get("loop") is True) == aura, "loop : vrai pour une aura seulement")
            tester(l.get("joint") in sq.i, f"joint {l.get('joint')}")
            tester("offset" not in l or len(l["offset"]) == 3, "offset (x, y, z)")
            for a in LIEN.get(g, ()):
                if a in reperes and g != "death" and not aura:
                    tester(l.get("repere") in reperes[a], f"repere {l.get('repere')} absent de {a}")
        total = sum(l.get("count") or 0 for l in L)
        if total > (200 if boss else 120):
            fautes.append(f"{nom} : {total} particules")
        elif total > 80:
            dire("avis", f"{nom} : {total} particules, Vfx.validate du jeu en refuse plus de 80")
    for x in fautes:
        dire("ERREUR", "effet " + x)
    if E:
        d = os.path.join(racine, "art", "export", "bestiaire", mod.ID)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "effets.json"), "w", encoding="utf-8") as f:
            f.write("{\n" + ",\n".join(f' "{n}": {{' + ", ".join(f'"{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in e.items() if k != "layers") +
                                       (", " if len(e) > 1 else "") + '"layers": [\n' + ",\n".join("  " + json.dumps(l, ensure_ascii=False) for l in e["layers"]) + "\n ]}"
                                       for n, e in E.items()) + "\n}\n")
        if not fautes:
            dire("ok", f"effets : {len(E)}, {sum(len(e['layers']) for e in E.values())} couches valides (mêmes règles que Vfx.lua)")
    return Effets(racine, E, mod.HAUTEUR)
