"""Points de vue de contrôle et planches du domaine cote_port."""
import math
import os

import cote_port_outils as O

RUE = [("mareval_maison_1_redents", 20), ("mareval_maison_2_ardoise", 16), ("mareval_maison_3_accastilleur", 20), ("mareval_maison_4_poupe", 24),
       ("mareval_maison_5_tilda", 20), ("mareval_maison_6_vigie", 16), ("mareval_maison_7_passage", 24), ("mareval_maison_8_flotte", 16)]


def rue(noms=RUE, x=0.0, y=0.0, rz=0, z=0.0, suff=""):
    r, tot = [], sum(l for _, l in noms)
    c = -tot / 2
    for n, l in noms:
        r.append((n + suff, x + c + l / 2, y, z, rz))
        c += l
    return r


def sema(x=0, y=0, z=0, r=25, g=-60, d=80):
    """Sémaphore complet : tour, régulateur incliné de r degrés, indicateurs."""
    c, s = math.cos(math.radians(r)), math.sin(math.radians(r))
    px, py, pz = x - 4.2, y - 3.7, z + 70
    return [("semaphore_tour", x, y, z, 0), ("semaphore_regulateur", px, py, pz, (0, -r, 0)),
            ("semaphore_indicateur", px - 9 * c, py - .6, pz - 9 * s, (0, -r - g, 0)), ("semaphore_indicateur", px + 9 * c, py - .6, pz + 9 * s, (0, -r - d, 0))]


def quais():
    return [("quai_cale", -60, 0, 0, 0), ("quai_droit", -36, 0, 0, 0), ("quai_droit", -12, 0, 0, 0), ("quai_escalier", 12, 0, 0, 0), ("quai_droit", 36, 0, 0, 0),
            ("quai_coin", 56, 0, 0, 0), ("quai_droit", 56, 20, 0, 90)]


def rendre(nom, sortie, ech):
    k = dict(ech=ech)
    f = sortie or f"cote_port_{nom}.png"
    if nom == "rue":
        O.scene(f, rue(), (0, -150, 30), (0, 0, 33), 34, perso=[(-70, -18, 0), (12, -18, 0)], **k)
    elif nom == "rue_a":
        O.scene(f, rue(RUE[:4]), (-10, -80, 12), (0, 0, 30), 26, perso=[(-34, -19, 0), (14, -20, 0)], **k)
    elif nom == "rue_b":
        O.scene(f, rue(RUE[4:]), (10, -80, 12), (0, 0, 32), 26, perso=[(-34, -19, 0), (14, -20, 0)], **k)
    elif nom == "rue_lod":
        O.scene(f, rue(suff="_LOD1"), (0, -150, 30), (0, 0, 33), 34, **k)
    elif nom == "rue_dos":
        O.scene(f, rue(), (40, 120, 90), (0, 0, 30), 30, **k)
    elif nom == "quai":                                             # tous les modules de quai, grue et maisons derrière
        O.scene(f, quais() + rue(RUE[2:7], 0, 28, 0, 12), (-70, -86, 34), (0, -4, 18), 28, mer=7.0, sol=None, perso=[(-2, -4, 12)], **k)
    elif nom == "port":
        O.scene(f, [("mareval_grande_grue", -30, 0, 0, 0), ("mareval_entrepot", 40, 14, 0, 0)], (-10, -120, 24), (8, 0, 30), 30, perso=[(8, -14, 0)], **k)
    elif nom == "chaine":
        O.scene(f, [("chaine_tour_treuil", -46, 0, 0, 0), ("chaine_travee", 0, 0, 0, 0), ("chaine_tour_cloche", 45.4, 0, 0, 0)], (-30, -120, 22), (0, 0, 24), 32, mer=2.2, sol=None, **k)
    elif nom == "loin":                                             # les trois distances de la rue, l'une au-dessus de l'autre
        O.scene(f, rue() + rue(y=60, z=0, suff="_LOD1") + rue(y=120, suff="_LOD2"), (0, -190, 150), (0, 60, 22), 40, **k)
    elif nom == "chantier":
        O.scene(f, [("chantier_naval_halle", 0, 0, 0, 0), ("chantier_naval_coque", 0, 0, 0, 0)], (-62, -84, 26), (0, 0, 17), 30, perso=[(-12, -26, 0)], **k)
    elif nom == "semaphore":
        O.scene(f, sema(), (-50, -96, 36), (0, 0, 38), 30, perso=[(12, -14, 0), (2, -7, 44)], **k)
    elif nom == "auberge":
        O.scene(f, [("auberge_ancre", 0, 0, 0, 0)], (46, -80, 20), (3, 0, 22), 30, perso=[(-3, -20, 0)], **k)
    elif nom == "capitainerie":
        O.scene(f, [("capitainerie", 0, 0, 0, 0)], (34, -92, 20), (2, 0, 30), 30, perso=[(-14, -18, 0)], **k)
    elif nom == "anse":
        O.scene(f, [("anse_maison_3", -46, 6, 0, 12), ("anse_maison_1", -16, 4, 0, 6), ("anse_maison_2", 15, 6, 0, -4), ("anse_maison_4", 46, 8, 0, -8), ("anse_maison_5", 76, 14, 0, -16),
                    ("anse_chapelle", 34, 52, 0, -10), ("anse_fumoir", -36, 44, 0, 8), ("anse_sechoir_poisson", -2, -24, 0, 14), ("anse_sechoir_filets", 34, -24, 0, -8)],
                (-26, -112, 34), (12, 0, 12), 28, sol=(196, 184, 156), sol_tex=None, perso=[(-26, -20, 0)], **k)
    elif nom.startswith("int:"):                                    # int:maison:x,y,z:x,y,z[:focale]
        _, n, c, t, *fo = nom.split(":")
        d = O.json.load(open(os.path.join(O.OUT, "manifeste.json"), encoding="utf-8"))["modeles"]
        i = next(m for m in d if m["nom"] == n)["interieur"]
        O.scene(sortie or f"/tmp/claude-0/s/466780341681/scratchpad/cote_port/{n}_int.png", [(n, 0, 0, 0, 0), (i, 0, 0, 0, 0)], tuple(map(float, c.split(","))),
                tuple(map(float, t.split(","))), float(fo[0]) if fo else 18, ambiance="interieur", **k)
    elif nom.startswith("un:"):                                     # vue de contrôle d'un seul modèle
        import json
        n = nom[3:]
        d = {m["nom"]: m for m in json.load(open(os.path.join(O.OUT, "manifeste.json"), encoding="utf-8"))["modeles"]}[n.removesuffix("_LOD1")]
        e = d["emprise"]
        cx, cy, cz = ((e[a][0] + e[a][1]) / 2 for a in "xyz")
        r = max(e["x"][1] - e["x"][0], e["y"][1] - e["y"][0], (e["z"][1] - e["z"][0]) * 1.5)
        O.scene(sortie or f"/tmp/claude-0/s/466780341681/scratchpad/cote_port/{n}.png", [(n, 0, 0, 0, 0)], (cx - r * .75, cy - r * 1.15, cz + r * .28), (cx, cy, cz), 35,
                perso=[(e["x"][0] - 3, e["y"][0], 0)], **k)
    else:
        raise SystemExit(f"scène inconnue : {nom}")
