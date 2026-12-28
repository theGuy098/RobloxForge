"""Archives Ensablées : livraison. Marche, export (kits, secteurs, .blend, plan .rbxmx, manifeste), version lointaine, contrôles.

Appelée par archives_ensablees.py -- --final. Écrit art/export/batiments/archives_ensablees/ et son controle.json.
"""
import json
import math
import os
import re

import archives_base as B
from archives_base import bat, bpy, commun, Matrix

PLAFONDS = dict(kits=240, meshparts=32000, triangles=18_000_000, lumieres=700, loin_triangles=60000)


def loin():
    """Tout le dehors réuni par matière, en quarts (aucune pièce au-delà de 2 048 studs ni de 9 600 triangles)."""
    tas = {}
    for i, (nom, x, y, z, rot, e) in enumerate(bat.placements):
        if B.LIEUX[i] != "dehors" or nom.startswith("feu_"):
            continue
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(e, 4)
        for cle, me, _ in bat._meshes[nom]:
            pts = [m @ v.co for v in me.vertices]
            for p in me.polygons:
                c = sum(pts[v].x for v in p.vertices) / len(p.vertices)
                m2 = sum(pts[v].y for v in p.vertices) / len(p.vertices)
                tas.setdefault((re.sub("_[b-h]$", "", cle), ("O" if c < 0 else "E") + ("S" if m2 < 0 else "N")), []).append([tuple(pts[v]) for v in p.vertices])
    objs, total = [], 0
    for (cle, moitie), faces in sorted(tas.items()):
        for k in range(0, len(faces), 9600):
            sommets, indices = [], []
            for f in faces[k:k + 9600]:
                indices.append(tuple(range(len(sommets), len(sommets) + len(f))))
                sommets += f
            me = bpy.data.meshes.new(f"loin_{cle}_{moitie}{k // 9600}")
            me.from_pydata(sommets, [], indices)
            me.materials.append(bat._materiau_blender(cle))
            assert max(max(v[a] for v in sommets) - min(v[a] for v in sommets) for a in range(3)) <= 2048, me.name
            objs.append(bpy.data.objects.new(me.name, me))
            total += len(indices)
    bat._glb(objs, f"{bat.nom}_loin.glb")
    return total, len(tas)


def faces_loin():
    """Règle des faces de tools/blender/controle_studio.py, appliquée à la version lointaine."""
    src = open(os.path.join(commun.RACINE, "tools/blender/controle_studio.py"), encoding="utf-8").read()
    outils = {"__file__": os.path.join(commun.RACINE, "tools/blender/controle_studio.py")}
    src = src.split('a = sys.argv[sys.argv.index("--") + 1:]')[0]
    # les yeux du joueur sont à 5 studs au-dessus du SABLE (z = 0), pas au-dessus du point le plus bas des jupes enterrées
    src = src.replace("bas[1] + 5, centre", "5.0, centre").replace("np.linspace(bas[1] + 1,", "np.linspace(1.0,")
    exec(src, outils)
    r = outils["controler"](os.path.join(bat.export, f"{bat.nom}_loin.glb"), True, False)
    return r["envers"], [e for e in r["erreurs"] if "pièces" not in e and "2 000 studs" not in e]     # règles des modèles de carte : ici une pièce par matière et par quart


def apparitions():
    """Zones de chasse et de donjon en repère Roblox (x, y vers le haut, z), à partir de archives_plan."""
    def points(salle, lst):
        cx, cy = B.plan.centre(salle)
        return [dict(x=cx + dx, y=B.plan.sol(salle), z=-(cy + dy), nombre=n) for dx, dy, n in lst]
    r = [dict(zone=z, monstre=m, niveaux=list(niv), salle=B.plan.SALLES[s][0], points=points(s, p), repaire=B.plan.SALLES[rep][0])
         for z, m, niv, s, p, rep, _ in B.plan.AILES]
    r += [dict(zone="Donjon", monstre=m, niveaux=list(niv), salle=B.plan.SALLES[s][0], points=points(s, p)) for s, m, niv, p in B.plan.DONJON]
    with open(os.path.join(bat.export, "apparitions.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(r, f, ensure_ascii=False, indent=1)


def livrer():
    res = bat.tester_marche(marge=140)
    bat.exporter()
    apparitions()
    tri_loin, pieces_loin = loin()
    envers, erreurs = faces_loin()
    with open(os.path.join(bat.export, "manifeste.json"), encoding="utf-8") as f:
        total = json.load(f)["total"]
    mesures = dict(kits=total["kits"], meshparts=total["meshparts"], triangles=total["triangles_poses"], lumieres=total["lumieres"], loin_triangles=tri_loin)
    depasse = {k: (v, PLAFONDS[k]) for k, v in mesures.items() if v > PLAFONDS[k]}
    trop_grandes = []
    for nom, pieces in bat._meshes.items():
        for cle, me, n in pieces:
            xs = [v.co for v in me.vertices]
            d = max(max(v[a] for v in xs) - min(v[a] for v in xs) for a in range(3))
            if d > 2048 or n > 10000:
                trop_grandes.append(f"{nom}/{cle} {d:.0f} studs {n} tri")
    bilan = dict(marche=f"{sum(res.values())}/{len(res)}", inaccessibles=[a for a, b in res.items() if not b], mesures=mesures,
                 plafonds=PLAFONDS, depassements=depasse, collisions=total["collisions"], pieces_hors_limites=trop_grandes,
                 loin=dict(triangles=tri_loin, matieres_par_quart=pieces_loin, envers=envers, erreurs=erreurs))
    with open(os.path.join(bat.export, "controle.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(bilan, f, ensure_ascii=False, indent=1)
    print("CONTROLE", json.dumps(bilan, ensure_ascii=False))
