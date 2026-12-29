"""quai_nu : le `quai_droit` de cote_port sans bollards, cordes ni ballots, rangé dans le domaine `ouvrages` (demande 38).

    sh tools/blender/file4.sh art/blender/carte/ouvrages_quai.py

Mêmes pierres (même graine), mêmes raccords. Le script de cote_port est lu, jamais modifié.
"""
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cote_port_outils as O  # noqa: E402
import cote_port_quai as Q  # noqa: E402

SORTIE = os.path.join(O.ART, "export", "carte", "ouvrages")
MATIERES = dict(Stone="Limestone", Wood="Wood", Trim="Metal", Moss="Grass", Sail="SmoothPlastic")


def quai_nu(a):
    a.rng = random.Random("quai_droit-1")
    HQ = Q.HQ
    Q.parement(a, -12, 12, 0, HQ - 0.9, -8)
    Q.dalles(a, -12, 12, -6.6, 8, HQ)
    Q.margelle(a, -12, 12, -8, HQ)
    for s in (-1, 1):
        Q.flanc_quai(a, s * 12, s=s)
    a.face("Stone", [(-12, 8, 0), (12, 8, 0), (12, 8, HQ), (-12, 8, HQ)], (0, 1, 0))
    for x in (-9.5, 0, 9.5):
        Q.defense(a, x, -8.2, 0, HQ + 0.9)
    for x in (-5, 5):
        Q.anneau(a, x, -8.45, 8.6)
    for s in (-1, 1):                                        # échelle de fer
        a.poutre("Trim", (2.7 + s * 0.8, -8.95, 1), (2.7 + s * 0.8, -8.75, HQ + 0.2), 0.16, 0.16)
        a.tube("Trim", [(2.7 + s * 0.8, -8.75, HQ), (2.7 + s * 0.8, -8.5, HQ + 1.9), (2.7 + s * 0.8, -7.2, HQ + 1.9), (2.7 + s * 0.8, -6.8, HQ)], 0.11, 5)
    for i in range(11 if a.d else 4):
        z = 1.3 + i * (1.02 if a.d else 2.8)
        a.poutre("Trim", (1.9, -8.95 + 0.018 * z, z), (3.5, -8.95 + 0.018 * z, z), 0.14)
    Q.marnage(a, -12, 12, -8, 34)
    a.col((0, 0, HQ / 2), (24, 16, HQ))


O.OUT = SORTIE
f = O.produire(dict(nom="quai_nu", titre="Quai nu", lot=1, cat="quai", fn=quai_nu, lod=True, biomes=["cote_rocheuse", "falaises_calcaires"], max_pieces=8,
                    alias={"WoodB": "Wood"}, tex={"Stone": "pierre_lisse"}, notes="Quai droit nu : 24 x 16, dessus à z 12, mer en -Y. Raccords x = -12 et +12."))
tri = f["triangles"]
e = dict(nom="quai_nu", type="quai", fichier="quai_nu.glb", facade="-Y", visitable=False, triangles=tri, taille=f["taille"],
         emprise=dict(min=[f["emprise"][k][0] for k in "xyz"], max=[f["emprise"][k][1] for k in "xyz"]), couleurs_defaut=f["couleurs_defaut"],
         couleurs_moyennes=f["couleurs_defaut"], matieres={p: MATIERES[p] for p in f["couleurs_defaut"]}, textures=f["textures"], notes=f["notes"],
         collisions=[dict(centre=c["centre"], taille=c["taille"], rot_z=c["rz"], pente=c["pente"]) for c in f["collisions"]], points={},
         longueur=24.0, raccords=[[-12, 0, 0], [12, 0, 0]],
         lod=[dict(fichier=f[k], triangles=f[t]["total"]) for k, t in (("lod_fichier", "triangles_lod1"), ("lod2_fichier", "triangles_lod2"))])
ch = os.path.join(SORTIE, "manifeste.json")
d = json.load(open(ch, encoding="utf-8"))
d["modeles"] = [x for x in d["modeles"] if x["nom"] != "quai_nu"] + [e]
with open(ch, "w", encoding="utf-8") as h:
    json.dump(d, h, indent=1, ensure_ascii=False)
