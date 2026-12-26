"""Le grand village du Val d'Aube : maisons rurales, lieux uniques, Fête des Lueurs, planche d'ensemble.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --lot maisons [--only a,b] [--fast] [--no-render]
    sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --planche maisons|lieux|fete|place
    sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --vue "nom[+nom2],azimut,élévation,distance[,tx,ty,tz[,focale[,soir]]]" [--lod 1|2]
    python3 art/blender/carte/val_daube_village_controle.py            (relit chaque GLB, sans Blender)

--lointain : fabrique aussi les versions _LOD1/_LOD2 (inutile : Studio utilise SLIM). --vue écrit dans le brouillon, jamais dans le dépôt. Textures : val_daube_village_textures.py.
Un battant de porte n'est jamais soudé : `<nom>_porte.glb`, origine sur les gonds, au sol (champ `portes` du manifeste). Angles en degrés.
Les lieux visitables sont livrés en plusieurs GLB de même origine (champ `groupe` du manifeste).
"""
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import val_daube_village_outils as O  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

REGISTRE = []
import importlib  # noqa: E402

for nom_mod in ("maisons", "lieux", "fete"):
    if os.path.exists(os.path.join(O.ICI, f"val_daube_village_{nom_mod}.py")):
        REGISTRE += importlib.import_module(f"val_daube_village_{nom_mod}").MODELES
PAR_NOM = {r["nom"]: r for r in REGISTRE}

VISITABLES = {"maison_longere", "maison_colombage", "forge_haldren", "auberge_lueur", "halle_marche", "tour_cloche"}
AUTRE_AGENT = ("moulin_brechemoulin",)      # refait ailleurs : jamais réexporté sans le demander par --only

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def opt(n, d=None):
    return ARGS[ARGS.index(n) + 1] if n in ARGS and ARGS.index(n) + 1 < len(ARGS) else d


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def produire(r):
    nom = r["nom"]
    t = time.time()
    f = os.path.join(O.SORTIE, nom + ".glb")
    m, tri, (mn, mx) = O.exporter(nom, r["fn"], r["teintes"], f)
    tot = sum(tri.values())
    trop = {k: v for k, v in tri.items() if v > O.TRI_PIECE}
    assert not trop, f"{nom} : pièces trop lourdes {trop}"
    e = dict(nom=nom, groupe=r["groupe"], lot=r["lot"], fichier=nom + ".glb", triangles=dict(total=tot, **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
             couleurs_defaut={k: list(m.mat[k][0]) for k in tri}, matieres={k: m.mat[k][1] for k in tri},
             textures={k: "RF_" + m.mat[k][2] for k in tri if m.mat[k][2]}, biomes=O.BIOMES, notes=r["notes"])
    e["facade"], e["angles"], e["visitable"] = "-Y", "degres", r["groupe"] in VISITABLES
    battants, vus = [], {}
    if m.vantaux:
        e["portes"] = []
        for v in m.vantaux:
            if v["ouvrable"] is None:
                v["ouvrable"] = r["groupe"] in VISITABLES
            if v["cle"] not in vus:
                vus[v["cle"]] = nom + "_porte" + (f"_{len(vus) + 1}" if vus else "")
                battants.append(produire_battant(vus[v["cle"]], v, r))
            e["portes"].append(dict(nom=v["nom"], position=arr(v["devant"]), largeur=round(v["largeur"], 2), hauteur=round(v["hauteur"], 2), vantail=vus[v["cle"]] + ".glb",
                                    pivot=arr(v["pivot"], 3), rot_z=round(math.degrees(v["rz"]) % 360, 2), sens=v["sens"], cote=v["vers"], angle_ouvert=v["angle"], ouvrable=v["ouvrable"]))
        e["porte"] = e["portes"][0]["position"]
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz) % 360, 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e["points"], e["lumieres"] = m.points, m.lumieres
    if r["lod"] and "--lointain" in ARGS:      # Studio simplifie lui-même (SLIM) : plus de versions lointaines par défaut
        for k, part, mini in ((1, .30, 90), (2, .05, 60)):
            _, tl, _ = O.exporter(nom, r["fn"], r["teintes"], os.path.join(O.SORTIE, f"{nom}_LOD{k}.glb"), k, max(mini, int(tot * part)), e["couleurs_defaut"])
            e[f"lod{k}_fichier"], e[f"triangles_lod{k}"] = f"{nom}_LOD{k}.glb", dict(total=sum(tl.values()), **tl)
    ko = os.path.getsize(f) / 1024
    print(f"MODELE {nom:34s} {tot:6d} tri  {len(tri):2d} pièces  LOD {e.get('triangles_lod1', {}).get('total', '-')!s:>5} {e.get('triangles_lod2', {}).get('total', '-')!s:>4}  {ko:5.0f} Ko  "
          f"{e['taille']}  {time.time() - t:.0f} s  {tri}  {len(e['collisions'])} boîtes  {len(battants)} battants", flush=True)
    return [e] + battants


def teintes_battant(v):
    """Matières d'un battant : une pièce `Accent` (tout le bois) et une pièce `Trim` (ferrures)."""
    t = {k: ((c[0], "Wood", "bois") if k == "Accent" else c) for k, c in v["mat"].items()}
    return dict(t, _alias=dict(Wood="Accent", WoodB="Accent", Roof="Accent", RoofB="Accent", Etain="Trim"))


def produire_battant(nom, v, r):
    m, tri, (mn, mx) = O.exporter(nom, v["dessin"], teintes_battant(v), os.path.join(O.SORTIE, nom + ".glb"))
    x = v["largeur"] / 2 * v["vers"]
    print(f"BATTANT {nom:33s} {sum(tri.values()):6d} tri  {tri}", flush=True)
    return dict(nom=nom, groupe="portes", lot=r["lot"], fichier=nom + ".glb", vantail_de=r["nom"], facade="-Y", angles="degres", triangles=dict(total=sum(tri.values()), **tri),
                taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mat[k][0]) for k in tri},
                matieres={k: m.mat[k][1] for k in tri}, textures={k: "RF_" + m.mat[k][2] for k in tri if m.mat[k][2]}, biomes=O.BIOMES,
                collisions=[dict(centre=arr((x, 0, v["hauteur"] / 2)), taille=arr((v["largeur"] - .1, .5, v["hauteur"] - .1)), rot_z=0, pente=0)], points={}, lumieres=[],
                notes="Battant fermé, façade vers -Y. Origine sur l'axe des gonds, au sol. Poser au `pivot` de la porte, tourné de `rot_z` ; ouvrir en ajoutant sens x angle_ouvert.")


def manifeste(entrees):
    d = O.lire_manifeste()
    anciens = {x["nom"]: x for x in d.get("modeles", [])}
    for x in anciens.values():      # anciennes entrées : angles en radians
        if x.get("angles") != "degres":
            for c in x.get("collisions", []):
                c["rot_z"], c["pente"] = round(math.degrees(c["rot_z"]) % 360, 2), round(math.degrees(c["pente"]), 2)
            x["angles"] = "degres"
    for e in entrees:
        v = anciens.get(e["nom"])
        for k in ("lod1_fichier", "triangles_lod1", "lod2_fichier", "triangles_lod2"):
            if v and k not in e and k in v and not e["nom"].startswith("cloche_"):
                e[k] = v[k]
        anciens[e["nom"]] = e
    ordre = []
    for r in REGISTRE:
        if r["nom"] in anciens:
            ordre += [r["nom"]] + list(dict.fromkeys(p["vantail"][:-4] for p in anciens[r["nom"]].get("portes", []) if p.get("vantail")))
    d = dict(version=1, domaine=O.DOMAINE, unite="1 unité = 1 stud, Z haut, façade vers -Y, base à z = 0 (GLB : Y haut)",
             angles="degres",
             portes="pivot = axe des gonds, au sol ; vantail = GLB du battant fermé, à poser au pivot tourné de rot_z ; ouvrir = ajouter sens x angle_ouvert (vue de dessus, "
                    "sens inverse des aiguilles) ; cote = 1 si le battant fermé va vers +X depuis les gonds, -1 vers -X ; position = devant la porte, à 2,5 studs ; ouvrable: false = toujours fermée",
             collisions="boîtes : centre, taille (x, y, z), puis rotation Rz(rot_z) x Rx(pente), en degrés ; sol, murs, toits, pignons, souches, meubles. L'embrasure des portes est libre",
             couleurs="couleurs_defaut = couleur du MeshPart ; elle se multiplie par la couleur des sommets du GLB (COLOR_0, sRGB direct)",
             pieces={k: v[3] for k, v in O.MATIERES.items()},
             textures={"RF_" + k: dict(matiere=v[0], studs_par_carreau=v[1], fichiers=f"textures/{k}_*.png") for k, v in O.TX.TEXTURES.items()},
             groupes={g: [r["nom"] for r in REGISTRE if r["groupe"] == g and r["nom"] in anciens] for g in dict.fromkeys(r["groupe"] for r in REGISTRE if r["nom"] in anciens)},
             modeles=[anciens[n] for n in ordre])
    with open(os.path.join(O.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


class Scene:
    """Compose des modèles pour un rendu ; chaque modèle n'est construit qu'une fois."""

    def __init__(self, soir):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.soir, self.cache, self.lampes = soir, {}, []

    def poser(self, nom, x=0, y=0, rz=0, z=0, e=1.0):
        if nom not in self.cache:
            r = PAR_NOM[nom]
            k = int(opt("--lod", 0))
            fi = next((q for q in O.lire_manifeste().get("modeles", []) if q["nom"] == nom), {}) if k else {}
            m = O.Modele(nom, r["teintes"], k)
            r["fn"](m)
            m.finir(fi.get(f"triangles_lod{k}", {}).get("total") if k else None, fi.get("couleurs_defaut"))
            bat = []
            for v in m.vantaux:
                b = O.Modele(nom + "_porte", teintes_battant(v))
                v["dessin"](b), b.finir()
                an = v["angle"] * v["sens"] if (r["groupe"] in VISITABLES if v["ouvrable"] is None else v["ouvrable"]) else 0
                bat.append((O.vers_meshes(b, self.soir), Matrix.Translation(v["pivot"]) @ Matrix.Rotation(v["rz"] + math.radians(an), 4, "Z")))
            self.cache[nom] = (O.vers_meshes(m, self.soir), m.lumieres, bat)
        ms, lum, bat = self.cache[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Scale(e, 4)
        O.poser(nom, ms, M)
        for q, B in bat:
            O.poser(nom + "_porte", q, M @ B)
        self.lampes += [(M @ Vector(l["position"]), l) for l in lum]

    def groupe(self, g, *a, **k):
        for r in REGISTRE:
            if r["groupe"] == g:
                self.poser(r["nom"], *a, **k)

    def finir(self, k=1.0, maxi=60, pres=None):
        O.ciel(self.soir)
        l = self.lampes
        if pres is not None:
            l = sorted(l, key=lambda q: (q[0] - Vector(pres)).length)
        O.lampes(l, k, maxi)


def vue(spec):
    p = spec.split(",")
    noms, az, el, dist = p[0].split("+"), math.radians(float(p[1])), math.radians(float(p[2])), float(p[3])
    cible = Vector([float(v) for v in p[4:7]]) if len(p) > 6 else Vector((0, 0, 10))
    focale, soir = float(p[7]) if len(p) > 7 else 35, len(p) > 8 and p[8] == "soir"
    s = Scene(soir)
    for n in noms:
        s.poser(n) if n in PAR_NOM else s.groupe(n)
    s.finir(1.0 if soir else .5, pres=cible)
    O.sol()
    cam = cible + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * dist
    os.makedirs(O.BROUILLON, exist_ok=True)
    O.rendre(os.path.join(O.BROUILLON, opt("--nom", "vue_" + noms[0]) + ".png"), cam, cible, focale, (720, 486), 16, expo=.3 if soir else 0)


def main():
    if opt("--vue"):
        for i, v in enumerate(opt("--vue").split(";")):
            if i:
                ARGS[ARGS.index("--nom") + 1] = opt("--nom").rstrip("0123456789") + str(i) if "--nom" in ARGS else ""
            vue(v)
        return
    if opt("--planche"):
        import val_daube_village_planches as P
        P.PLANCHES[opt("--planche")](Scene)
        return
    seuls = (opt("--only") or "").split(",") if opt("--only") else None
    ent = [x for r in REGISTRE if (seuls or not r["nom"].startswith(AUTRE_AGENT)) and (not opt("--lot") or r["lot"] == opt("--lot")) and (not seuls or r["nom"] in seuls or r["groupe"] in seuls) for x in produire(r)]
    manifeste(ent)
    print(f"== {len(ent)} modèles")
    if "--no-render" not in ARGS and opt("--lot") and not seuls:
        import val_daube_village_planches as P
        P.PLANCHES[opt("--lot")](Scene)


main()
