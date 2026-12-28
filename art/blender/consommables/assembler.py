"""Contour des icônes, planches de 1024 px (16 de 256 px), index, table et aperçus.

Usage (Python avec Pillow) :
  python3 art/blender/consommables/assembler.py <sortie de produire.py>
      écrit « nouveautés à intégrer/consommables/{icones,modeles} », table.json, art/preview/consommables/*.png
      et src/shared/data/ConsumableIcons.lua (planches vides tant que rien n'est envoyé).
  python3 art/blender/consommables/assembler.py --lua <asset_ids.json>
      après l'envoi sur Roblox ; asset_ids.json = {"planche_001": "rbxassetid://..."}
"""
import json
import os
import shutil
import sys

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LIVRAISON = os.path.join(RACINE, "nouveautés à intégrer/consommables")
APERCUS = os.path.join(RACINE, "art/preview/consommables")
LUA = os.path.join(RACINE, "src/shared/data/ConsumableIcons.lua")
T, N, FOND = 256, 4, (40, 38, 42, 255)


def ecrire_lua(planches, index):
    lignes = ["--!strict",
              "-- Images d'inventaire des consommables et des plats. Généré par art/blender/consommables/assembler.py : ne pas modifier.",
              "-- index[id] = { planche, x, y } (pixels). Planches vides tant qu'elles ne sont pas envoyées : l'interface garde le pictogramme.",
              "", "local ConsumableIcons: { taille: number, planches: { string }, index: { [string]: any } } = {", f"\ttaille = {T},"]
    if planches:
        lignes += ["\tplanches = {"] + [f'\t\t"rbxassetid://{p}",' for p in planches] + ["\t},"]
    else:
        lignes += ["\tplanches = {},"]
    lignes += ["\tindex = {"] + [f"\t\t{i} = {{ {p}, {x}, {y} }}," for i, (p, x, y) in index.items()]
    open(LUA, "w", encoding="utf-8").write("\n".join(lignes + ["\t},", "}", "", "return ConsumableIcons", ""]))


def contour(im):
    """Liseré sombre de 3 px autour de la silhouette, pour la lecture à 64 px."""
    from PIL import Image, ImageFilter
    halo = im.getchannel("A").filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(0.7))
    fond = Image.new("RGBA", im.size, (30, 22, 24, 0))
    fond.putalpha(halo.point(lambda v: v * 235 // 255))
    fond.alpha_composite(im)
    return fond


def main():
    if sys.argv[1] == "--lua":
        index = json.load(open(os.path.join(LIVRAISON, "icones/index.json"), encoding="utf-8"))
        envoyes = json.load(open(sys.argv[2], encoding="utf-8"))
        total = max(p for p, _, _ in index.values())
        planches = [str(envoyes.get(f"planche_{p:03d}", "")).replace("rbxassetid://", "") for p in range(1, total + 1)]
        if not all(p.isdigit() for p in planches):
            sys.exit("des planches n'ont pas de numéro Roblox")
        return ecrire_lua(planches, index)
    from PIL import Image, ImageDraw
    source = sys.argv[1]
    paquets = sorted(f[:-4] for f in os.listdir(os.path.join(source, "glb")) if f.endswith(".glb"))
    infos = {}
    for p in paquets:
        for i, v in json.load(open(os.path.join(source, "glb", p + ".json"), encoding="utf-8")).items():
            assert i not in infos, f"doublon {i}"
            infos[i] = dict(v, paquet=p)
    # ordre du jeu : base, potions, plats du catalogue, puis les seize plats
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    ids = ordre()
    assert sorted(ids) == sorted(infos), f"écart : {set(ids) ^ set(infos)}"
    for d in ("icones", "modeles"):
        os.makedirs(os.path.join(LIVRAISON, d), exist_ok=True)
    os.makedirs(APERCUS, exist_ok=True)
    for p in paquets:
        for ext in (".glb", ".json"):
            shutil.copy(os.path.join(source, "glb", p + ext), os.path.join(LIVRAISON, "modeles", p + ext))
    icones = {i: contour(Image.open(os.path.join(source, "icones", i + ".png")).convert("RGBA")) for i in ids}
    index, table, total = {}, {}, -(-len(ids) // (N * N))
    for p in range(total):
        im = Image.new("RGBA", (T * N, T * N))
        for k, i in enumerate(ids[p * N * N:(p + 1) * N * N]):
            x, y = k % N * T, k // N * T
            im.paste(icones[i], (x, y))
            index[i] = [p + 1, x, y]
            v = infos[i]
            table[i] = dict(nom=v["nom"], modele=f"modeles/{v['paquet']}.glb", noeud=i, planche=f"icones/planche_{p + 1:03d}.png",
                            case=k + 1, x=x, y=y, forme=v["forme"], palier=v["palier"], triangles=v["triangles"],
                            parties=v["parties"])
        im.save(os.path.join(LIVRAISON, "icones", f"planche_{p + 1:03d}.png"), optimize=True)
    json.dump(index, open(os.path.join(LIVRAISON, "icones/index.json"), "w", encoding="utf-8"), separators=(",", ":"))
    json.dump(table, open(os.path.join(LIVRAISON, "table.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    ecrire_lua([], index)

    def mosaique(liste, colonnes, cote, chemin):
        im = Image.new("RGBA", (colonnes * cote, -(-len(liste) // colonnes) * cote), FOND)
        for k, i in enumerate(liste):
            im.alpha_composite(icones[i].resize((cote, cote), Image.LANCZOS), (k % colonnes * cote, k // colonnes * cote))
        im.convert("RGB").save(chemin, optimize=True)

    mosaique(ids, 17, 64, os.path.join(APERCUS, "planche.png"))
    exemples = ["potion_soin", "potion_soin_sup", "potion_soin_majeure", "elixir_vital", "panacee", "potion_sauge_des_rives",
                "potion_lavande_des_sables_runiques", "potion_aconit_de_la_couronne_blanche", "pain_cuit", "ragout", "festin",
                "banquet", "plat_poele_amanite_tue_mouches", "plat_soupe_potiron", "plat_tarte_fraise_de_la_couronne_blanche",
                "plat_roti_viande_de_faisan", "plat_roti_viande_de_sanglier", "plat_brochette_viande_d_aigle",
                "plat_grille_rochet", "plat_grille_omard", "plat_grille_oulpe", "viande_champignon", "poisson_herbe", "farine_fruit"]
    mosaique(exemples, 6, 200, os.path.join(APERCUS, "exemples.png"))
    tris = [v["triangles"] for v in infos.values()]
    print(len(ids), "objets,", total, "planches,", len(paquets), "GLB, triangles", min(tris), "à", max(tris), "médiane",
          sorted(tris)[len(tris) // 2], ", formes", len({v["forme"] for v in infos.values()}))


def ordre():
    import re
    d = os.path.join(RACINE, "src/shared/data")
    base_ = re.findall(r'\{ id = "([a-z0-9_]+)", effect', open(os.path.join(d, "ConsumableData.lua"), encoding="utf-8").read())
    cat = re.findall(r'\{\s*"([a-z0-9_]+)",\s*"', open(os.path.join(d, "ConsumableCatalog.lua"), encoding="utf-8").read())
    plats = [f"{b}_{g}" for b in ("viande", "poisson", "legumes", "farine") for g in ("herbe", "champignon", "fruit", "racine")]
    assert (len(base_), len(cat), len(plats)) == (9, 240, 16)
    return base_ + cat + plats


if __name__ == "__main__":
    main()
