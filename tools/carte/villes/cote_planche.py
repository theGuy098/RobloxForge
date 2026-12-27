"""Planches d'essai de la Côte (rendu Blender, matières proches du jeu). N'écrit que dans le dossier donné.

    bash tools/verrou_blender.sh "<blender.exe>" -b --python tools/carte/villes/cote_planche.py -- <scène> <sortie.png> [échantillons]
"""
import os
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(RACINE, "art", "blender", "carte"))
import cote_port_outils as O  # noqa: E402
import cote_port_scenes as S  # noqa: E402

TEXTURES = os.path.join(RACINE, "nouveautés à intégrer", "batiments", "textures")
_joindre = os.path.join


def joindre(*x):  # les textures ont changé de dossier depuis l'écriture du chantier
    return _joindre(TEXTURES, x[2].replace("_hauteur", "_relief")) if len(x) == 3 and x[1] == "export/batiments/textures" else _joindre(*x)


os.path.join = joindre
_matiere = O._matiere


def matiere(p, rgb, tex, lum, cache):  # textures du Val inconnues du chantier de la côte : couleur seule
    try:
        return _matiere(p, rgb, tex, lum, cache)
    except (KeyError, RuntimeError):
        return _matiere(p, rgb, None, lum, cache)


O._matiere = matiere


class Json:
    """Les manifestes du Val notent leurs points autrement : la planche s'en passe."""

    @staticmethod
    def load(f):
        import json
        d = json.load(f)
        for m in d["modeles"]:
            m["points"] = [q for q in m.get("points", []) if isinstance(q, dict) and "type" in q and "pos" in q]
            m.setdefault("couleurs_defaut", {k: v["couleur"] for k, v in m.get("pieces", {}).items()} if isinstance(m.get("pieces"), dict) else {})
        return d


O.json = Json
nom, sortie = sys.argv[sys.argv.index("--") + 1:][:2]
ech = int((sys.argv[sys.argv.index("--") + 3:] or [12])[0])


def c(n):
    return ("cotes", n)


if nom == "quai":
    O.scene(sortie, S.quais() + S.rue(S.RUE[2:7], 0, 28, 0, 12), (-70, -86, 34), (0, -4, 18), 28, mer=7.0, sol=None,
            perso=[(-2, -4, 12)], ech=ech)
elif nom == "anciens":  # niveau de détail des anciens modèles, à côté d'une maison du port
    O.scene(sortie, [("mareval_maison_3_accastilleur", -34, 12, 0, 0), (c("barque_pecheur_12"), -14, -14, 0, 20),
                     (c("ponton_droit_16"), 8, -4, 0, 0), (c("cabane_pecheur_pilotis"), 30, 6, 0, 0),
                     (c("tonneaux_port"), -2, -22, 0, 0), (c("caisses_port"), 14, -24, 0, 0),
                     (c("ancre_12"), 32, -20, 0, 0)], (-6, -72, 20), (2, 0, 8), 30, perso=[(4, -20, 0)], ech=ech)
elif nom == "anse":
    O.scene(sortie, [("anse_maison_1", -66, 0, 0, 0), ("anse_maison_2", -36, 0, 0, 0), ("anse_maison_3", -8, 0, 0, 0),
                     ("anse_maison_4", 20, 0, 0, 0), ("anse_maison_5", 52, 0, 0, 0), ("anse_chapelle", 86, 4, 0, 0),
                     ("anse_fumoir", -52, -34, 0, 0), ("anse_sechoir_poisson", -20, -34, 0, 0),
                     ("anse_sechoir_filets", 14, -34, 0, 0), ("anse_dune_a", 44, -34, 0, 0)],
            (0, -150, 50), (8, -6, 12), 34, perso=[(0, -24, 0)], ech=ech)
elif nom.startswith("ville"):  # la ville entière, terrain compris : ville:<px,pz,py>:<cx,cz,cy>[:focale[:ambiance]]
    import json

    import bpy
    import numpy as np
    _, pos, cible, *reste = nom.split(":")
    ENVOI = os.path.join(RACINE, "art", "export", "envoi", "cote")
    lieu = os.environ.get("LIEU", "mareval")
    t = np.load(os.path.join(ENVOI, lieu + ".npz"), allow_pickle=False)
    H, sol, x0, z0 = t["H"], t["sol"], float(t["x0"]), float(t["z0"])
    ox, oz = x0 + H.shape[1] * 2, z0 + H.shape[0] * 2
    TEINTES = {"Cobblestone": (150, 144, 132), "Grass": (104, 128, 70), "LeafyGrass": (92, 118, 62), "Limestone": (206, 198, 180),
               "Rock": (140, 136, 128), "Sand": (214, 198, 160), "Ground": (132, 110, 84), "Mud": (100, 90, 74)}
    vide = O.vide

    def avec_terrain():
        vide()
        d, w = H.shape
        xs, zs = np.meshgrid(x0 + (np.arange(w) + 0.5) * 4 - ox, z0 + (np.arange(d) + 0.5) * 4 - oz)
        v = np.column_stack([xs.ravel(), -zs.ravel(), H.ravel()])
        i = np.arange(w * d).reshape(d, w)
        f = np.column_stack([i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(), i[:-1, :-1].ravel()])
        me = bpy.data.meshes.new("terrain")
        me.from_pydata(v.tolist(), [], f.tolist())
        c = np.ones((w * d, 4), np.float32)
        plat = sol.ravel()
        for k, rgb in TEINTES.items():
            c[plat == k, :3] = [(x / 255) ** 2.2 for x in rgb]
        a = me.color_attributes.new("sol", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", c.ravel())
        m = bpy.data.materials.new("terrain")
        m.use_nodes = True
        n = m.node_tree.nodes.new("ShaderNodeVertexColor")
        n.layer_name = "sol"
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value = 0.95
        m.node_tree.links.new(n.outputs["Color"], b.inputs["Base Color"])
        me.materials.append(m)
        o = bpy.data.objects.new("terrain", me)
        bpy.context.scene.collection.objects.link(o)

    O.vide = avec_terrain
    poses = []
    for q in json.load(open(os.path.join(ENVOI, lieu + "_plan.json"), encoding="utf-8"))["poses"]:
        dom, mod = q["cle"].split("/")
        rz = (0, -q["roulis"], q["lacet"]) if "roulis" in q else q["lacet"]
        poses.append(((dom, mod), q["x"] - ox, oz - q["z"], q["y"], rz))
    px, pz, py = map(float, pos.split(","))
    cx, cz, cy = map(float, cible.split(","))
    O.scene(sortie, poses, (px - ox, oz - pz, py), (cx - ox, oz - cz, cy), float(reste[0]) if reste else 28,
            ambiance=reste[1] if len(reste) > 1 else "jour", mer=0.0, sol=None, ech=ech)
