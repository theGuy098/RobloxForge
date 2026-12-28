"""Produit les modèles et les icônes des consommables (249) et des plats du Val d'Aube (16).

Usage (par tools/blender/file4.sh) : produire.py -- <sortie> [--lot i/n] [--ids a,b] [--sans-icones]
Mêmes formats que art/blender/materiaux/produire.py : <sortie>/icones/<id>.png et <sortie>/glb/<paquet>.glb
(+ .json), un nœud vide par objet. Les paquets déjà complets sont gardés. assembler.py finit le travail.
"""
import json
import os
import re
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
sys.path.insert(0, os.path.join(os.path.dirname(ICI), "materiaux"))
import base
import bpy
from mathutils import Matrix, Vector

PAR_PAQUET, PAS, COLONNES, TRI_MIN, TRI_MAX = 60, 4, 10, 150, 900
FACE = 0.55
DONNEES = os.path.join(base.RACINE, "src/shared/data")

BASE = [("potion_soin", "Potion de soin"), ("potion_soin_sup", "Potion de soin supérieure"), ("pain_cuit", "Pain cuit"),
        ("ragout", "Ragoût"), ("potion_soin_majeure", "Potion de soin majeure"), ("elixir_vital", "Élixir vital"),
        ("panacee", "Panacée"), ("festin", "Festin"), ("banquet", "Banquet")]
TEINTES_CHAMPIGNON = {  # chapeau, pied, lueur
    "cepe": ((150, 96, 52), (232, 214, 172), False), "girolle": ((244, 176, 30), (240, 196, 80), False),
    "morille": ((150, 116, 70), (226, 208, 166), False), "truffe": ((66, 50, 44), (186, 166, 140), False),
    "chanterelle": ((240, 146, 34), (246, 200, 90), False), "amanite_tue_mouches": ((214, 36, 30), (246, 240, 224), False),
    "pied_de_mouton": ((236, 188, 134), (242, 224, 188), False), "trompette_de_la_mort": ((58, 50, 58), (110, 100, 104), False),
    "champignon_luisant": ((96, 240, 180), (206, 232, 214), True), "champignon_des_cavernes": ((172, 168, 196), (214, 208, 224), False),
    "bolet_pourpre": ((132, 36, 90), (226, 172, 130), False), "oreille_de_brume": ((160, 186, 204), (206, 216, 224), False),
    "champignon_de_cendre": ((104, 100, 104), (240, 120, 40), False), "mycelium_ancien": ((180, 224, 200), (226, 218, 190), False),
    "lycoperdon": ((238, 228, 200), (160, 132, 96), False), "coulemelle": ((198, 162, 118), (232, 218, 190), False),
    "pleurote": ((158, 148, 156), (232, 224, 208), False), "vesse_de_loup": ((236, 234, 226), (150, 122, 92), False),
    "russule": ((210, 70, 96), (246, 236, 220), False), "champignon_cristallin": ((150, 208, 250), (214, 232, 250), True),
}
PREFIXES = [("potion_", "potions"), ("plat_poele_", "poelees"), ("plat_soupe_", "soupes"), ("plat_tarte_", "tartes"),
            ("plat_roti_viande_", "rotis"), ("plat_brochette_viande_", "brochettes"), ("plat_grille_", "grillades")]


def catalogue():
    """[(paquet, objet)] : objet = dict(id, nom, forme, spec, prix). Lu dans les données Lua du jeu."""
    def lire(n):
        return open(os.path.join(DONNEES, n), encoding="utf-8").read()
    lignes = re.findall(r'\{\s*"([a-z0-9_]+)",\s*"([^"]+)",\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),?\s*\}', lire("ConsumableCatalog.lua"))
    base_ = re.findall(r'\{ id = "([a-z0-9_]+)", effect', lire("ConsumableData.lua"))
    assert sorted(base_) == sorted(i for i, _ in BASE), f"consommables de base changés : {base_}"
    r = [("base", dict(id=i, nom=n, forme=i, spec={})) for i, n in BASE]
    for id_, nom, vie, _, prix in lignes:
        vie, prix = round(float(vie), 2), int(float(prix))
        prefixe, fam = next((p, f) for p, f in PREFIXES if id_.startswith(p))
        reste = id_[len(prefixe):]
        if fam == "potions":
            herbe = next(h for h in sorted(base.FORMES_HERBES, key=len, reverse=True) if reste.startswith(h + "_"))
            f, spec = "potion_herbe", dict(herbe=herbe, palier=round((vie - 0.28) / 0.06))
        elif fam == "poelees":
            f, spec = "poelee", dict(champignon=reste, teintes=TEINTES_CHAMPIGNON[reste], palier=(prix - 34) // 14)
        elif fam == "soupes":
            f, spec = "soupe", dict(legume=reste, palier=(prix - 23) // 8)
        elif fam == "tartes":
            fr = next(x for x in sorted(base.FORMES_FRUITS, key=len, reverse=True) if reste == x or reste.startswith(x + "_"))
            f, spec = "tarte", dict(fruit=fr, palier=(prix - 32) // 12)
        elif fam == "rotis":
            bete = re.sub("^(de|d)_", "", reste)
            f, spec = "roti", dict(bete=bete, palier=(prix - 65) // 25)
        elif fam == "brochettes":
            bete = re.sub("^(de|d)_", "", reste)
            f, spec = "brochette", dict(bete=bete, palier=(prix - 40) // 15)
        else:
            f, spec = "grillade", dict(mer=reste, palier=(prix - 48) // 18)
        r.append((fam, dict(id=id_, nom=nom, forme=f, spec=spec)))
    textes = lire("textes/Cuisine.lua")
    for b in ("viande", "poisson", "legumes", "farine"):
        for g in ("herbe", "champignon", "fruit", "racine"):
            i = f"{b}_{g}"
            nom = re.search(rf'\b{i} = \{{\s*fr = "([^"]+)"', textes).group(1)
            r.append(("cuisine", dict(id=i, nom=nom, forme="plat_village", spec=dict(base=b, garniture=g))))
    ids = [m["id"] for _, m in r]
    assert len(ids) == len(set(ids)) == 265, f"{len(ids)} objets, {len(set(ids))} identifiants"
    compte, sortie = {}, []
    for fam, m in r:
        compte[fam] = compte.get(fam, 0) + 1
        sortie.append((f"consommables_{fam}_{(compte[fam] - 1) // PAR_PAQUET + 1:02d}", m))
    return sortie


def charger_formes():
    import formes_fioles, formes_mer, formes_plats, outils  # noqa: E401
    base.FORMES_HERBES, base.FORMES_FRUITS = list(formes_fioles.HERBES), list(formes_plats.FRUITS)
    return outils


def silhouette(m):
    """Nom de la forme réellement construite (inscrit dans les tables)."""
    import formes_fioles, formes_mer, formes_plats  # noqa: E401
    f, s = m["forme"], m["spec"]
    if f == "potion_herbe":
        return formes_fioles.POTIONS[s["palier"]]
    if f == "poelee":
        return "poelee_" + ("fonte" if s["palier"] < 4 else "cuivre")
    if f == "soupe":
        return "soupe_" + ("bol_bois", "ecuelle", "bol_sur_pied", "soupiere")[s["palier"] // 2]
    if f == "tarte":
        return "tarte_" + ("galette", "cannelee", "croisillons", "sur_pied")[s["palier"] // 2]
    if f in ("roti", "brochette"):
        return f"{f}_{formes_plats.BETES[s['bete']][3]}"
    if f == "grillade":
        return "grillade_" + formes_mer.MER[s["mer"]][0]
    if f == "plat_village":
        b, g = s["base"], s["garniture"]
        if b == "viande":
            return "village_cocotte" if g == "champignon" else "village_roti"
        if b == "poisson":
            return "village_truite"
        if b == "legumes":
            return "village_potee" if g == "fruit" else "village_soupe"
        return {"fruit": "village_tarte", "racine": "village_pain"}.get(g, "village_galette")
    return f


def fabriquer(m, outils):
    """Comme base.fabriquer (mêmes parties, finis, taille de 2 studs, noms), avec le contexte de l'objet."""
    nom = "conso_" + m["id"]
    def construire(o, p):
        outils.FORMES[m["forme"]](outils.K(o, p, dict(m["spec"])))
        rot = Matrix.Rotation(FACE, 3, "Z")
        for bm, *_ in o.parties.values():
            for v in bm.verts:
                v.co = rot @ v.co
    base.FORMES[nom] = construire
    for finesse in (1.0, 0.82, 0.68, 0.55, 0.45, 0.3):  # les objets trop lourds sont refaits avec moins de pans
        outils.FINESSE[0] = finesse
        objs = base.fabriquer(dict(id=m["id"], forme=nom, couleurs=[(128, 128, 128)] * 3))
        if finesse == 0.3 or sum(len(ob.data.polygons) for ob, _ in objs) <= TRI_MAX:
            break
        for ob, _ in objs:
            me = ob.data
            bpy.data.objects.remove(ob)
            bpy.data.meshes.remove(me)
    del base.FORMES[nom]
    assert len(objs) <= 3, f"{m['id']} : {len(objs)} matières"
    return objs


def cadrer(cam, forme):
    """Mêmes lampes et même azimut que les matériaux ; les mets plats sont vus d'un peu plus haut."""
    plat = not (forme.startswith(("fiole", "flacon", "potion", "elixir", "panacee")) or forme == "banquet")
    cam.rotation_euler = (-Vector((3.2, -5.2, 5.6 if plat else 3.2))).to_track_quat("-Z", "Y").to_euler()


def main():
    outils = charger_formes()
    a = sys.argv[sys.argv.index("--") + 1:]
    sortie = a[0]
    tout = catalogue()
    paquets = sorted({p for p, _ in tout})
    if "--lot" in a:
        i, n = map(int, a[a.index("--lot") + 1].split("/"))
        paquets = paquets[i - 1::n]
    ids = set(a[a.index("--ids") + 1].split(",")) if "--ids" in a else None
    for d in ("icones", "glb"):
        os.makedirs(os.path.join(sortie, d), exist_ok=True)
    hors = []
    for paquet in paquets:
        liste = [m for p, m in tout if p == paquet and (ids is None or m["id"] in ids)]
        glb = os.path.join(sortie, "glb", paquet + ".glb")
        reste = [m for m in liste if not os.path.exists(os.path.join(sortie, "icones", m["id"] + ".png"))]
        if not liste or (ids is None and os.path.exists(glb) and not reste):
            continue
        base.common.reset()
        cam = base.studio()
        gardes, infos = [], {}
        for k, m in enumerate(liste):
            objs = fabriquer(m, outils)
            tris = sum(len(ob.data.polygons) for ob, _ in objs)
            if not TRI_MIN <= tris <= TRI_MAX:
                hors.append((m["id"], tris))
            if "--sans-icones" not in a and (m in reste or ids is not None):
                for autre in gardes:
                    autre.hide_render = True
                tmp = os.path.join(sortie, "icones", f".{m['id']}.png")
                cadrer(cam, m["forme"])
                base.icone(objs, cam, tmp)
                os.replace(tmp, os.path.join(sortie, "icones", m["id"] + ".png"))
            racine = bpy.data.objects.new(m["id"], None)
            bpy.context.scene.collection.objects.link(racine)
            racine.location = (k % COLONNES * PAS, k // COLONNES * PAS, 0)
            for ob, _ in objs:
                ob.parent = racine
                ob.hide_render = True
            gardes += [racine] + [ob for ob, _ in objs]
            infos[m["id"]] = dict(nom=m["nom"], forme=silhouette(m), parties=[i for _, i in objs], triangles=tris,
                                  palier=m["spec"].get("palier"))
        if ids is None:
            bpy.ops.object.select_all(action="DESELECT")
            for ob in gardes:
                ob.hide_render = False
                ob.select_set(True)
            bpy.context.view_layer.update()
            bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False,
                                      export_texcoords=False)
            json.dump(infos, open(glb[:-4] + ".json", "w", encoding="utf-8"), ensure_ascii=False)
        else:
            for i, v in infos.items():
                print("TRI", i, v["triangles"], flush=True)
        print("PAQUET", paquet, len(liste), flush=True)
    print("HORS_BUDGET", len(hors), hors)


def mesurer():
    """produire.py -- - --mesurer : triangles de tous les objets, sans rendu."""
    outils = charger_formes()
    base.common.reset()
    res = {}
    for _, m in catalogue():
        objs = fabriquer(m, outils)
        res[m["id"]] = sum(len(ob.data.polygons) for ob, _ in objs)
        for ob, _ in objs:
            bpy.data.objects.remove(ob)
    hors = sorted(((i, t) for i, t in res.items() if not TRI_MIN <= t <= TRI_MAX), key=lambda x: x[1])
    print("MESURE", len(res), "objets, de", min(res.values()), "à", max(res.values()), "triangles ; hors budget", len(hors))
    for i, t in hors:
        print("  ", i, t)


if __name__ == "__main__":
    if "--mesurer" in sys.argv:
        mesurer()
    else:
        main()
