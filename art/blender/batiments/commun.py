"""Socle commun des bâtiments géants : kit de pièces, placements, collisions, exports, rendus, test de marche.

1 unité Blender = 1 stud, Z vers le haut (1 stud = 0,28 m). Voir docs/batiments/BRIEF.md.
Un bâtiment = des pièces de kit (Kit) posées des centaines de fois (Batiment.poser). Studio reçoit
le kit (GLB) et des plans par secteur (ModuleScripts), et tools/studio/assembler_batiment.luau pose tout.
"""
import json
import math
import os
import sys
import time
from collections import deque
from xml.sax.saxutils import escape

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(os.path.dirname(os.path.dirname(ICI)))
sys.path.insert(0, os.path.dirname(ICI))
import common  # noqa: E402

TRI_MAX = 10000       # triangles par MeshPart (limite Roblox : 20 000)
TAILLE_MAX = 2000     # studs par axe (limite Roblox : 2 048)
MODULE_MAX = 180000   # caractères par ModuleScript (limite Studio : 200 000)
REPERE = 20           # écartement des cubes repères dans chaque fichier de kit


def studs(metres):
    return metres / 0.28


def _boite_rampe(a, b, largeur, epaisseur):
    a, b = Vector(a), Vector(b)
    d = b - a
    hor = math.hypot(d.x, d.y)
    rz, pente = math.atan2(-d.x, d.y), math.atan2(d.z, hor)
    normale = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(pente, 3, "X") @ Vector((0, 0, 1))
    c = (a + b) / 2 - normale * (epaisseur / 2)
    return (tuple(c), (largeur, d.length, epaisseur), rz, pente)


class Kit(common.Builder):
    """Pièce de kit. Géométrie : box, tube, face, blob, bm (clé de matériau déclarée dans Batiment.materiau).

    Dans `box`, `tube`, etc., passer le nom du matériau et None comme couleur : k.box("Pierre", None, c, t).
    """

    def __init__(self, bat, nom, fichier):
        super().__init__(nom)
        self.bat, self.fichier = bat, fichier
        self.collisions, self.lumieres = [], []

    def bm(self, key, rgb=None):
        assert key in self.bat.materiaux, f"matériau non déclaré : {key}"
        return super().bm(key, self.bat.materiaux[key]["rgb"])

    def col(self, centre, taille, rot_z=0.0, pente=0.0):
        """Boîte de collision invisible, en coordonnées locales. rot_z et pente (autour de X local) en radians."""
        self.collisions.append((tuple(centre), tuple(taille), rot_z, pente))

    def col_rampe(self, a, b, largeur, epaisseur=1.0):
        """Rampe de collision : la surface de marche passe par a (milieu du bord bas) et b (milieu du bord haut)."""
        self.collisions.append(_boite_rampe(a, b, largeur, epaisseur))

    def lumiere(self, position, rgb=(255, 214, 150), portee=40, intensite=1.5):
        self.lumieres.append((tuple(position), tuple(rgb), portee, intensite))


class Batiment:
    def __init__(self, nom, titre, emprise, secteurs=(3, 3)):
        """emprise = (largeur X, profondeur Y) en studs, centrée sur l'origine. Façade principale vers -Y."""
        common.reset()
        self.nom, self.titre, self.emprise, self.secteurs = nom, titre, emprise, secteurs
        self.materiaux, self.kits, self.placements = {}, {}, []
        self.collisions, self.points, self.creux, self.scripts = [], [], [], []
        self.export = os.path.join(RACINE, "art/export/batiments", nom)
        self.apercu = os.path.join(RACINE, "art/preview/batiments", nom)
        os.makedirs(self.export, exist_ok=True)
        os.makedirs(self.apercu, exist_ok=True)
        self._meshes = None

    # --- description -------------------------------------------------------
    def materiau(self, cle, rgb, roblox="SmoothPlastic", transparence=0.0, reflet=0.0, emission=0.0, texture=None):
        """roblox = nom d'Enum.Material (Marble, Slate, Wood, WoodPlanks, Metal, Glass, Neon, Fabric...). texture = nom dans textures.TEXTURES."""
        self.materiaux[cle] = dict(texture=texture, rgb=tuple(rgb), roblox=roblox, transparence=transparence, reflet=reflet,
                                   emission=emission or (3.0 if roblox == "Neon" else 0.0))

    def kit(self, nom, fichier="structure"):
        """Crée une pièce. `fichier` : nom du GLB de kit qui la contient (structure, mobilier, decor...)."""
        assert nom not in self.kits, f"kit en double : {nom}"
        assert "__" not in nom and nom.isascii()
        k = self.kits[nom] = Kit(self, nom, fichier)
        return k

    def poser(self, nom, x, y, z=0.0, rot=0.0, echelle=1.0):
        """Pose une pièce. rot en DEGRÉS autour de Z (sens trigonométrique vu de dessus)."""
        assert nom in self.kits, f"kit inconnu : {nom}"
        self.placements.append((nom, x, y, z, rot % 360, echelle))

    def col(self, centre, taille, rot_z=0.0, pente=0.0):
        self.collisions.append((tuple(centre), tuple(taille), rot_z, pente))

    def col_rampe(self, a, b, largeur, epaisseur=1.0):
        self.collisions.append(_boite_rampe(a, b, largeur, epaisseur))

    def point(self, nom, x, y, z=0.0):
        """Lieu qui doit être accessible à pied. Le premier déclaré est le départ (dehors, devant l'entrée)."""
        self.points.append((nom, x, y, z))

    def creuser(self, centre, taille):
        """Volume de terrain à vider dans Studio (sous-sols)."""
        self.creux.append((tuple(centre), tuple(taille)))

    def script_studio(self, nom, source, classe="Script"):
        """Script Luau joint au .rbxmx (classe : Script, LocalScript, ModuleScript). Désactivé tant qu'il est rangé."""
        self.scripts.append((nom, source, classe))

    # --- construction Blender ---------------------------------------------
    def _materiau_blender(self, cle):
        d = self.materiaux[cle]
        mat = common.material(cle, d["rgb"])
        b = mat.node_tree.nodes["Principled BSDF"]
        couleur = tuple(b.inputs["Base Color"].default_value)
        if d["roblox"] in ("Metal", "DiamondPlate", "Foil"):
            b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = 0.8, 0.35
        if d["roblox"] in ("Marble", "Glass", "SmoothPlastic"):
            b.inputs["Roughness"].default_value = 0.3
        if d["emission"]:
            b.inputs["Emission Color"].default_value = couleur
            b.inputs["Emission Strength"].default_value = d["emission"]
        if d["transparence"]:
            b.inputs["Alpha"].default_value = 1 - d["transparence"]
        if d.get("texture"):
            _texturer(mat, b, d["texture"], couleur)
        return mat

    def construire(self):
        """Crée les meshes puis tous les objets (instances liées). À appeler une fois tout posé."""
        self._meshes, self.triangles, self._cols = {}, {}, {}
        for nom, k in self.kits.items():
            pieces = []
            for cle, (bm, _) in k.groups.items():
                import bmesh
                bmesh.ops.triangulate(bm, faces=bm.faces)
                n = len(bm.faces)
                assert n, f"{nom}/{cle} : vide"
                assert n <= TRI_MAX, f"{nom}/{cle} : {n} triangles > {TRI_MAX}"
                me = bpy.data.meshes.new(f"{nom}__{cle}")
                bm.to_mesh(me)
                bm.free()
                if getattr(self, "angle_lisse", 0):
                    me.shade_smooth()
                    me.set_sharp_from_angle(angle=math.radians(self.angle_lisse))
                me.materials.append(self._materiau_blender(cle))
                co = np.empty(len(me.vertices) * 3)
                me.vertices.foreach_get("co", co)
                co = co.reshape(-1, 3)
                taille = co.max(0) - co.min(0)
                assert taille.max() <= TAILLE_MAX, f"{nom}/{cle} : {taille} dépasse {TAILLE_MAX} studs"
                pieces.append((cle, me, n))
            assert pieces, f"{nom} : aucune géométrie"
            self._meshes[nom] = pieces
            self.triangles[nom] = sum(p[2] for p in pieces)
        self._cols = {}
        for i, (nom, x, y, z, rot, e) in enumerate(self.placements):
            s = self.secteur(x, y)
            c = self._cols.get(s)
            if c is None:
                c = self._cols[s] = bpy.data.collections.new(f"Secteur_{s}")
                bpy.context.scene.collection.children.link(c)
            m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(e, 4)
            for cle, me, _ in self._meshes[nom]:
                o = bpy.data.objects.new(f"{nom}__{cle}.{i}", me)
                o.matrix_world = m
                c.objects.link(o)

    def secteur(self, x, y):
        nx, ny = self.secteurs
        i = min(nx - 1, max(0, int((x / self.emprise[0] + 0.5) * nx)))
        j = min(ny - 1, max(0, int((y / self.emprise[1] + 0.5) * ny)))
        return f"{'ABCDEFGH'[i]}{j + 1}"

    def toutes_collisions(self):
        """Collisions en coordonnées du bâtiment : (centre, taille, rot_z, pente, secteur)."""
        r = [(c, t, rz, p, self.secteur(c[0], c[1])) for c, t, rz, p in self.collisions]
        for nom, x, y, z, rot, e in self.placements:
            a = math.radians(rot)
            ca, sa = math.cos(a), math.sin(a)
            for c, t, rz, p in self.kits[nom].collisions:
                cx, cy = c[0] * e, c[1] * e
                r.append(((x + cx * ca - cy * sa, y + cx * sa + cy * ca, z + c[2] * e),
                          tuple(v * e for v in t), rz + a, p, self.secteur(x, y)))
        return r

    # --- exports -----------------------------------------------------------
    def exporter(self, secteurs_glb=True, blend=True):
        """Kits GLB, secteurs GLB, .blend, plans Luau, .rbxmx, manifeste.json."""
        if self._meshes is None:
            self.construire()
        for f in os.listdir(self.export):
            if f.endswith((".glb", ".rbxmx", ".blend")) or f == "manifeste.json":
                os.remove(os.path.join(self.export, f))
        fichiers, decals = {}, {}
        for nom, k in self.kits.items():
            fichiers.setdefault(k.fichier, []).append(nom)
        for fichier, noms in fichiers.items():
            objs, x, y, rang = [], 60.0, 60.0, 0.0
            for cle, p in (("O", (0, 0, 0)), ("X", (REPERE, 0, 0)), ("Y", (0, REPERE, 0))):
                me = bpy.data.meshes.new(f"REPERE_{fichier}_{cle}")
                h = 1
                me.from_pydata([(a, b, c) for a in (-h, h) for b in (-h, h) for c in (-h, h)], [],
                               [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
                o = bpy.data.objects.new(me.name, me)
                o.location = p
                objs.append(o)
            for nom in noms:
                pts = [Vector(c) for _, me, _ in self._meshes[nom] for c in _coins(me)]
                x0, x1 = min(p.x for p in pts), max(p.x for p in pts)
                y0, y1 = min(p.y for p in pts), max(p.y for p in pts)
                if x > 60 and x + x1 - x0 > 3000:
                    x, y, rang = 60.0, y + rang + 20, 0.0
                d = decals[nom] = (round(x - x0), round(y - y0), 0)
                x += x1 - x0 + 20
                rang = max(rang, y1 - y0)
                for cle, me, _ in self._meshes[nom]:
                    o = bpy.data.objects.new(me.name, me)
                    o.location = d
                    objs.append(o)
            self._glb(objs, f"kit_{fichier}.glb")
        # Les objets d'instance gardent le nom kit__matériau.N ; l'assembleur n'utilise que les kits.
        if secteurs_glb:
            for s, c in sorted(self._cols.items()):
                self._glb(list(c.objects), f"secteur_{s}.glb", lies=True)
        if blend:
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(self.export, f"{self.nom}.blend"), compress=True)
        self._plans(decals)
        self._manifeste(fichiers)

    def _glb(self, objs, nom, lies=False):
        sc = bpy.context.scene
        if not lies:
            for o in objs:
                sc.collection.objects.link(o)
        bpy.context.view_layer.update()
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(self.export, nom), export_format="GLB", use_selection=True,
                                  export_animations=False, export_texcoords=False, export_yup=True,
                                  export_image_format="NONE")
        if not lies:
            for o in objs:
                bpy.data.objects.remove(o)

    def _plans(self, decals):
        """Tout est écrit en repère Roblox : (x, y, z) Blender -> (x, z, -y)."""
        n = _nombre
        base = ["return {", f"nom={json.dumps(self.nom)},", f"repere={REPERE},", "materiaux={"]
        for cle, d in self.materiaux.items():
            base.append(f"[{json.dumps(cle)}]={{{','.join(str(int(v)) for v in d['rgb'])},{json.dumps(_matiere_studio(d))},"
                        f"{n(d['transparence'])},{n(d['reflet'])}" + (f",{json.dumps('RF_' + d['texture'])}" if d.get("texture") else "") + "},")
        base.append("},\nkits={")
        for nom, k in self.kits.items():
            d = decals[nom]
            lum = ";".join(",".join(map(n, (p[0], p[2], -p[1], *c, r, i))) for p, c, r, i in k.lumieres)
            cles = ",".join(json.dumps(c) for c, _, _ in self._meshes[nom])
            base.append(f"[{json.dumps(nom)}]={{fichier={json.dumps(k.fichier)},decal={{{n(d[0])},{n(d[2])},{n(-d[1])}}},"
                        f"cles={{{cles}}},lumieres=\"{lum}\"}},")
        creux = ";".join(",".join(map(n, (c[0], c[2], -c[1], t[0], t[2], t[1]))) for c, t in self.creux)
        base.append(f"}},\ncreux=\"{creux}\",\n}}")
        modules = [("Base", "\n".join(base))]
        poses, cols = {}, {}
        for nom, x, y, z, rot, e in self.placements:
            poses.setdefault(self.secteur(x, y), []).append((nom, ",".join([*map(n, (x, z, -y, rot)), n(e, 4)])))
        for c, t, rz, p, s in self.toutes_collisions():
            cols.setdefault(s, []).append(
                ",".join(map(n, (c[0], c[2], -c[1], t[0], t[2], t[1], math.degrees(rz), math.degrees(p)))))
        for s in sorted(set(poses) | set(cols)):
            lignes = [("P", a, b) for a, b in poses.get(s, [])] + [("C", "", b) for b in cols.get(s, [])]
            paquet, taille, num = [], 0, 1
            for ligne in lignes + [None]:
                if ligne is None or taille > MODULE_MAX - 20000:
                    if paquet:
                        modules.append((f"Secteur_{s}_{num}", _module_secteur(s, paquet)))
                        num += 1
                    paquet, taille = [], 0
                if ligne:
                    paquet.append(ligne)
                    taille += len(ligne[2]) + 1
        for nom, src in modules:
            assert len(src) < MODULE_MAX, f"module {nom} trop long : {len(src)}"
        with open(os.path.join(RACINE, "tools/studio/assembler_batiment.luau"), encoding="utf-8") as f:
            assembleur = f.read()
        items = [_item("ModuleScript", "Assembleur", assembleur), _item("Folder", "Plans", None,
                 "".join(_item("ModuleScript", a, b) for a, b in modules))]
        if self.scripts:
            items.append(_item("Folder", "Scripts", None, "".join(_item(c, a, b) for a, b, c in self.scripts)))
        xml = ('<roblox version="4">' + _item("Folder", f"Plan_{self.nom}", None, "".join(items)) + "</roblox>")
        with open(os.path.join(self.export, f"plan_{self.nom}.rbxmx"), "w", encoding="utf-8", newline="\n") as f:
            f.write(xml)
        self._nb_modules = len(modules)

    def _manifeste(self, fichiers):
        poses, sect = {}, {}
        for nom, x, y, *_ in self.placements:
            poses[nom] = poses.get(nom, 0) + 1
            s = sect.setdefault(self.secteur(x, y), dict(poses=0, meshparts=0, triangles=0))
            s["poses"] += 1
            s["meshparts"] += len(self._meshes[nom])
            s["triangles"] += self.triangles[nom]
        cols = self.toutes_collisions()
        m = dict(nom=self.nom, titre=self.titre, emprise_studs=list(self.emprise),
                 emprise_metres=[round(v * 0.28, 1) for v in self.emprise],
                 total=dict(kits=len(self.kits), meshes_uniques=sum(len(v) for v in self._meshes.values()),
                            poses=len(self.placements), meshparts=sum(s["meshparts"] for s in sect.values()),
                            triangles_poses=sum(s["triangles"] for s in sect.values()), collisions=len(cols),
                            lumieres=sum(poses.get(a, 0) * len(k.lumieres) for a, k in self.kits.items())),
                 secteurs=dict(sorted(sect.items())), fichiers_kit=fichiers,
                 kits={a: dict(poses=poses.get(a, 0), triangles=self.triangles[a],
                               pieces=[c for c, _, _ in self._meshes[a]]) for a in self.kits})
        with open(os.path.join(self.export, "manifeste.json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(m, f, ensure_ascii=False, indent=1)
        inutiles = [a for a in self.kits if a not in poses]
        print("MANIFESTE", json.dumps(m["total"]), "| kits jamais posés :", inutiles)

    # --- test de marche ----------------------------------------------------
    def tester_marche(self, pas=3.0, marge=60, pas_vertical=2.6, hauteur=5.5, rayon=1.0):
        """Parcourt à pied (sans saut) les collisions depuis le premier point. Rend {nom: accessible}."""
        t0 = time.time()
        W, D = self.emprise[0] / 2 + marge, self.emprise[1] / 2 + marge
        nx, ny = int(2 * W / pas) + 1, int(2 * D / pas) + 1
        L, B, H = [], [], []
        creux = [(c, t) for c, t in self.creux]
        sol = np.ones((nx, ny), bool)
        gx, gy = -W + np.arange(nx) * pas, -D + np.arange(ny) * pas
        for c, t in creux:  # pas de terrain au-dessus d'un sous-sol creusé
            sol[np.ix_(abs(gx - c[0]) < t[0] / 2, abs(gy - c[1]) < t[1] / 2)] = False
        i, j = np.nonzero(sol)
        L.append(i * ny + j), B.append(np.full(len(i), -500.0)), H.append(np.zeros(len(i)))
        for c, t, rz, p, _ in self.toutes_collisions():
            R = np.array((Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(p, 3, "X")))
            d = np.array(t) / 2
            if not p:
                d = d + np.array((rayon if t[2] > 1.5 else 0, rayon if t[2] > 1.5 else 0, 0))
            e = np.abs(R) @ d
            i0, i1 = max(0, math.ceil((c[0] - e[0] + W) / pas)), min(nx - 1, math.floor((c[0] + e[0] + W) / pas))
            j0, j1 = max(0, math.ceil((c[1] - e[1] + D) / pas)), min(ny - 1, math.floor((c[1] + e[1] + D) / pas))
            if i1 < i0 or j1 < j0:
                continue
            I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1), indexing="ij")
            I, J = I.ravel(), J.ravel()
            px, py = gx[I] - c[0], gy[J] - c[1]
            lo, hi = np.full(len(I), -1e9), np.full(len(I), 1e9)
            for a in range(3):  # intersection de la verticale avec la boîte orientée
                o, v = R[0, a] * px + R[1, a] * py, R[2, a]
                if abs(v) < 1e-6:
                    dehors = np.abs(o) > d[a]
                    lo[dehors], hi[dehors] = 1, 0
                else:
                    u, w = (-d[a] - o) / v, (d[a] - o) / v
                    lo, hi = np.maximum(lo, np.minimum(u, w)), np.minimum(hi, np.maximum(u, w))
            ok = hi >= lo
            L.append((I * ny + J)[ok]), B.append(lo[ok] + c[2]), H.append(hi[ok] + c[2])
        L, B, H = np.concatenate(L), np.concatenate(B), np.concatenate(H)
        o = np.lexsort((B, L))
        L, B, H = L[o].tolist(), B[o].tolist(), H[o].tolist()
        sols = {}
        k, n = 0, len(L)
        while k < n:
            cel, haut, liste = L[k], H[k], []
            k += 1
            while k < n and L[k] == cel:
                if B[k] - haut >= hauteur:
                    liste.append(haut)
                haut = max(haut, H[k])
                k += 1
            liste.append(haut)
            sols[cel] = liste

        def trouver(x, y, z):
            i, j = round((x + W) / pas), round((y + D) / pas)
            choix = [(abs(h - z) + abs(a) + abs(b), (i + a) * ny + j + b, m)
                     for a in range(-2, 3) for b in range(-2, 3)
                     for m, h in enumerate(sols.get((i + a) * ny + j + b, ())) if abs(h - z) < 3]
            return min(choix)[1:] if choix else None

        depart = trouver(*self.points[0][1:])
        assert depart, "point de départ sans sol"
        vus, file = {depart}, deque([depart])
        while file:
            cel, m = file.popleft()
            h, j = sols[cel][m], cel % ny
            for v in (cel - ny, cel + ny, cel - 1 if j else -1, cel + 1 if j < ny - 1 else -1):
                for q, hv in enumerate(sols.get(v, ())):
                    if abs(hv - h) <= pas_vertical and (v, q) not in vus:
                        vus.add((v, q))
                        file.append((v, q))
        res = {}
        for nom, x, y, z in self.points:
            i, j = round((x + W) / pas), round((y + D) / pas)
            res[nom] = any((c, m) in vus for a in range(-2, 3) for b in range(-2, 3)
                           for c in [(i + a) * ny + j + b] for m, h in enumerate(sols.get(c, ())) if abs(h - z) < 3)
        rates = [a for a, b in res.items() if not b]
        print(f"MARCHE {len(res) - len(rates)}/{len(res)} points accessibles, "
              f"{len(vus) * pas * pas:.0f} studs² parcourables ({time.time() - t0:.0f} s) ; inaccessibles : {rates}")
        return res

    # --- rendu -------------------------------------------------------------
    def rendre(self, fichier, camera, cible, focale=28, res=(1280, 720), samples=24, ortho=None, coupe=0.1,
               ambiance=0.7, soleil=3.0, lumieres=40):
        """Rendu Cycles (1 fil). coupe = distance avant laquelle rien n'est dessiné (vue en coupe).
        ortho = largeur en studs pour une vue plane. Seules les `lumieres` les plus proches de la cible sont créées."""
        if self._meshes is None:
            self.construire()
        sc = bpy.context.scene
        temp = []
        sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", samples
        sc.render.threads_mode, sc.render.threads = "FIXED", 1
        sc.cycles.use_denoising = True
        sc.cycles.max_bounces, sc.cycles.transparent_max_bounces = 3, 8
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.view_settings.view_transform = "Standard"
        monde = bpy.data.worlds.get("ciel") or bpy.data.worlds.new("ciel")
        monde.use_nodes = True
        monde.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.68, 0.9, 1)
        monde.node_tree.nodes["Background"].inputs["Strength"].default_value = ambiance
        monde.light_settings.distance = 60
        monde.light_settings.ao_factor = 0.6
        sc.world = monde
        sc.cycles.use_fast_gi, sc.cycles.fast_gi_method = True, "ADD"
        sc.cycles.ao_bounces_render = 1

        def lampe(nom, type_, pos, energie, couleur=(1, 1, 1)):
            d = bpy.data.lights.new(nom, type_)
            d.energy, d.color = energie, couleur
            o = bpy.data.objects.new(nom, d)
            o.location = pos
            sc.collection.objects.link(o)
            temp.append(o)
            return o

        s = lampe("soleil", "SUN", (0, 0, 0), soleil, (1, 0.94, 0.82))
        s.rotation_euler = Euler((math.radians(48), 0, math.radians(-35)))
        cib = Vector(cible)
        proches = []
        for nom, x, y, z, rot, e in self.placements:
            for p, c, r, i in self.kits[nom].lumieres:
                q = Matrix.Rotation(math.radians(rot), 3, "Z") @ Vector(p) * e + Vector((x, y, z))
                proches.append(((q - cib).length, q, c, r, i))
        for _, q, c, r, i in sorted(proches, key=lambda t: t[0])[:lumieres]:
            lampe("lampe", "POINT", q, i * r * r * 6, tuple(common.srgb_to_linear(v / 255) for v in c))
        cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        sc.collection.objects.link(cam)
        temp.append(cam)
        cam.location = camera
        cam.data.lens, cam.data.clip_start, cam.data.clip_end = focale, coupe, 20000
        if ortho:
            cam.data.type, cam.data.ortho_scale = "ORTHO", ortho
        cam.rotation_euler = (cib - Vector(camera)).to_track_quat("-Z", "Y").to_euler()
        sc.camera = cam
        sc.render.filepath = os.path.join(self.apercu, fichier)
        t0 = time.time()
        bpy.ops.render.render(write_still=True)
        print(f"RENDU {fichier} {time.time() - t0:.0f} s")
        for o in temp:
            bpy.data.objects.remove(o)


def _matiere_studio(d):
    """Une MaterialVariant ne s'applique que si la pièce porte sa matière de base."""
    if not d.get("texture"):
        return d["roblox"]
    import textures
    return textures.TEXTURES[d["texture"]][0]


def _texturer(mat, b, nom, couleur):
    """Aperçu d'une MaterialVariant : projection cubique dans le repère de la pièce, couleur multipliée."""
    import textures
    dossier = os.environ.get("RF_TEXTURES", os.path.join(RACINE, "art/export/batiments/textures"))
    studs_carreau, force = textures.TEXTURES[nom][1:]
    n, li = mat.node_tree.nodes, mat.node_tree.links
    co, ma = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeMapping")
    ma.inputs["Scale"].default_value = (1 / studs_carreau,) * 3
    li.new(co.outputs["Object"], ma.inputs["Vector"])

    def image(suffixe):
        t = n.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(dossier, f"{nom}_{suffixe}.png"), check_existing=True)
        t.image.colorspace_settings.name = "sRGB" if suffixe == "couleur" else "Non-Color"
        t.projection, t.projection_blend = "BOX", 0.15
        li.new(ma.outputs["Vector"], t.inputs["Vector"])
        return t.outputs["Color"]
    mul = n.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs["Factor"].default_value = 1
    entree = [s for s in mul.inputs if s.type == "RGBA"]
    entree[1].default_value = couleur
    li.new(image("couleur"), entree[0])
    teinte = [s for s in mul.outputs if s.type == "RGBA"][0]
    li.new(teinte, b.inputs["Base Color"])
    if b.inputs["Emission Strength"].default_value:
        li.new(teinte, b.inputs["Emission Color"])
    li.new(image("rugosite"), b.inputs["Roughness"])
    li.new(image("metal"), b.inputs["Metallic"])
    bo = n.new("ShaderNodeBump")
    bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = 0.9, force * studs_carreau / 256
    li.new(image("hauteur"), bo.inputs["Height"])
    li.new(bo.outputs["Normal"], b.inputs["Normal"])


def _coins(me):
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return [co.min(0), co.max(0)]


def _nombre(v, d=2):
    s = f"{v:.{d}f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def _module_secteur(s, lignes):
    poses, cols = {}, []
    for genre, nom, txt in lignes:
        poses.setdefault(nom, []).append(txt) if genre == "P" else cols.append(txt)
    r = [f"return {{secteur={json.dumps(s)},", "poses={"]
    r += [f"[{json.dumps(a)}]=\"{';'.join(b)}\"," for a, b in poses.items()]
    r.append(f"}},\ncollisions=\"{';'.join(cols)}\",\n}}")
    return "\n".join(r)


def _item(classe, nom, source=None, enfants=""):
    src = f'<ProtectedString name="Source">{escape(source)}</ProtectedString>' if source is not None else ""
    if classe in ("Script", "LocalScript"):
        src += '<bool name="Disabled">true</bool>'
    return f'<Item class="{classe}"><Properties><string name="Name">{escape(nom)}</string>{src}</Properties>{enfants}</Item>'


def options():
    """Arguments après « -- » : --rendu a,b (seulement ces vues), --rapide (ni rendu ni export), --final."""
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return dict(rapide="--rapide" in a, final="--final" in a,
                rendu=a[a.index("--rendu") + 1].split(",") if "--rendu" in a else None)
