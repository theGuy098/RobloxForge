#!/usr/bin/env python3
"""Génère src/shared/data/WildlifeData.lua : faune sauvage (niveaux 10 à 25) présente dans toutes les régions."""
import json
import os
import sys
ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "..", "..", "src", "shared", "data", "WildlifeData.lua")
sys.path.insert(0, os.path.join(ROOT, "..", "..", "art", "blender", "faune"))
import faune_robes  # noqa: E402  (Python pur : robes de la faune, source unique avec le generateur Blender)

MANIFESTE = os.path.join(ROOT, "..", "..", "art", "export", "faune", "manifeste.json")

# id, nom, animal (clé des matériaux), silhouette, features, couleurs, taille, niv min, niv max, vol, poids
A = [
 ("sanglier", "Sanglier", "sanglier", "bete", ["defenses", "oreilles"], [(150, 110, 80), (230, 200, 160), (250, 240, 220)], 2.0, 10, 18, False, 10),
 ("cerf", "Cerf élaphe", "cerf", "bete", ["bois_de_cerf", "oreilles"], [(190, 130, 80), (250, 230, 200), (255, 245, 230)], 3.2, 12, 20, False, 8),
 ("biche", "Biche", "biche", "bete", ["oreilles"], [(210, 160, 110), (255, 240, 220), (255, 250, 240)], 2.6, 10, 18, False, 8),
 ("lapin", "Lapin de garenne", "lapin", "bete", ["oreilles", "queue_touffue"], [(190, 170, 150), (255, 250, 245), (250, 190, 200)], 1.0, 10, 14, False, 14),
 ("lievre", "Lièvre", "lièvre", "bete", ["oreilles"], [(200, 160, 110), (255, 245, 235), (250, 170, 120)], 1.3, 10, 15, False, 10),
 ("renard", "Renard roux", "renard roux", "bete", ["queue_touffue", "oreilles_pointues"], [(240, 130, 50), (255, 240, 220), (255, 250, 245)], 1.6, 12, 18, False, 8),
 ("loup", "Loup gris", "loup gris", "bete", ["oreilles_pointues", "crocs"], [(170, 180, 195), (245, 248, 252), (255, 230, 150)], 2.4, 14, 22, False, 6),
 ("ours", "Ours brun", "ours brun", "bete", ["oreilles", "crocs"], [(150, 100, 70), (210, 170, 130), (255, 235, 200)], 3.4, 20, 25, False, 3),
 ("blaireau", "Blaireau", "blaireau", "bete", ["oreilles"], [(150, 150, 160), (250, 250, 255), (90, 90, 110)], 1.2, 12, 18, False, 8),
 ("chevre", "Chèvre sauvage", "chèvre sauvage", "bete", ["cornes_courbes", "oreilles"], [(230, 220, 205), (255, 250, 240), (170, 130, 90)], 1.8, 13, 19, False, 7),
 ("mouflon", "Mouflon", "mouflon", "bete", ["cornes_courbes"], [(200, 150, 100), (255, 245, 230), (160, 110, 70)], 2.0, 15, 21, False, 6),
 ("bouquetin", "Bouquetin", "bouquetin", "bete", ["cornes_courbes"], [(190, 160, 120), (250, 240, 220), (140, 110, 80)], 2.4, 17, 24, False, 5),
 ("daim", "Daim", "daim", "bete", ["bois_de_cerf"], [(215, 170, 110), (255, 245, 225), (255, 255, 255)], 2.6, 13, 20, False, 7),
 ("elan", "Élan", "élan", "bete", ["bois_de_cerf", "oreilles"], [(140, 110, 90), (220, 195, 165), (250, 235, 210)], 4.2, 18, 25, False, 3),
 ("bison", "Bison", "bison", "bete", ["cornes", "criniere"], [(130, 90, 65), (200, 160, 120), (250, 225, 190)], 3.8, 19, 25, False, 3),
 ("aurochs", "Aurochs", "aurochs", "bete", ["cornes"], [(110, 90, 80), (200, 170, 140), (250, 235, 215)], 4.0, 21, 25, False, 2),
 ("mouton", "Mouton sauvage", "mouton sauvage", "bete", ["cornes_courbes"], [(250, 248, 240), (255, 255, 255), (240, 200, 160)], 1.8, 10, 16, False, 10),
 ("cheval", "Cheval sauvage", "cheval sauvage", "bete", ["criniere", "queue_touffue"], [(190, 130, 90), (250, 235, 215), (255, 245, 230)], 3.2, 16, 22, False, 5),
 ("ecureuil", "Écureuil", "écureuil", "bete", ["queue_touffue", "oreilles_pointues"], [(220, 120, 60), (255, 240, 220), (255, 250, 245)], 0.7, 10, 12, False, 10),
 ("lynx", "Lynx", "lynx", "bete", ["oreilles_pointues", "crocs"], [(200, 170, 120), (255, 245, 230), (90, 80, 70)], 1.8, 18, 24, False, 4),
 ("puma", "Puma", "puma", "bete", ["oreilles", "crocs", "queue_fine"], [(215, 170, 110), (255, 240, 215), (160, 120, 80)], 2.2, 22, 25, False, 3),
 ("faisan", "Faisan", "faisan", "volant", ["plumes", "crete"], [(210, 110, 50), (60, 150, 130), (250, 235, 200)], 1.4, 10, 14, False, 12),
 ("perdrix", "Perdrix", "perdrix", "volant", ["plumes"], [(190, 150, 110), (240, 225, 200), (210, 100, 70)], 1.0, 10, 13, False, 12),
 ("canard", "Canard colvert", "canard colvert", "volant", ["plumes", "bec"], [(60, 140, 90), (180, 140, 100), (255, 200, 60)], 1.1, 10, 14, False, 10),
 ("oie", "Oie sauvage", "oie sauvage", "volant", ["long_cou", "bec"], [(215, 205, 195), (255, 255, 255), (255, 170, 60)], 1.6, 11, 16, False, 8),
 ("dinde", "Dinde sauvage", "dinde sauvage", "volant", ["plumes", "crete"], [(150, 100, 70), (60, 120, 160), (230, 80, 70)], 1.6, 12, 18, False, 7),
 # Oiseaux du ciel : vrais vols, atteignables par n'importe quelle attaque à distance.
 ("corbeau", "Corbeau", "corbeau", "volant", ["plumes", "bec"], [(110, 100, 160), (170, 160, 220), (255, 200, 80)], 1.1, 11, 17, True, 14),
 ("buse", "Buse variable", "buse", "volant", ["plumes", "bec"], [(170, 120, 80), (250, 235, 215), (255, 190, 60)], 1.6, 15, 21, True, 10),
 ("faucon", "Faucon pèlerin", "faucon", "volant", ["plumes", "bec", "crete"], [(110, 140, 190), (250, 245, 240), (255, 200, 60)], 1.4, 17, 23, True, 8),
 ("aigle", "Aigle royal", "aigle", "volant", ["plumes", "bec", "crete"], [(150, 110, 70), (255, 245, 220), (255, 190, 50)], 2.4, 22, 25, True, 5),
 ("hibou", "Hibou moyen-duc", "hibou", "volant", ["plumes", "aigrettes"], [(190, 150, 100), (255, 240, 215), (255, 200, 80)], 1.3, 14, 20, True, 8),
 ("pigeon", "Pigeon ramier", "pigeon ramier", "volant", ["plumes"], [(150, 160, 190), (240, 240, 250), (240, 140, 160)], 0.9, 10, 13, True, 16),
 ("heron", "Héron cendré", "héron cendré", "volant", ["long_cou", "aigrettes"], [(160, 175, 200), (250, 250, 255), (255, 190, 80)], 2.2, 13, 19, True, 8),
 ("mouette", "Mouette rieuse", "mouette", "volant", ["plumes", "bec"], [(240, 245, 250), (150, 170, 200), (255, 140, 70)], 1.2, 10, 14, True, 12),
 ("grue", "Grue cendrée", "grue", "volant", ["long_cou", "plumes"], [(170, 180, 200), (250, 250, 255), (230, 80, 80)], 2.4, 16, 22, True, 6),
 ("vautour", "Vautour fauve", "vautour", "volant", ["plumes", "bec"], [(190, 150, 110), (250, 235, 215), (255, 180, 60)], 2.6, 20, 25, True, 4),
 ("cigogne", "Cigogne blanche", "cigogne", "volant", ["long_cou", "plumes", "bec"], [(250, 250, 255), (50, 60, 90), (240, 90, 70)], 2.2, 15, 21, True, 7),
]
# Biomes d'apparition du monde local (voir shared/logic/Faune.lua) : prairie (herbe), lisiere (sous-bois), rivage
# (sable au bord de l'eau), ciel (oiseaux qui tournent). Taille du groupe (min, max). `defends` : se defend si on
# l'attaque (sanglier, ours, loup, taureaux) ; tous les autres fuient. `run` : vitesse de fuite en studs/s.
COMPORTEMENT = {
 "sanglier": (["lisiere"], (2, 4), True, 17), "cerf": (["lisiere", "prairie"], (2, 4), False, 24),
 "biche": (["lisiere", "prairie"], (2, 4), False, 24), "lapin": (["prairie", "lisiere"], (2, 4), False, 20),
 "lievre": (["prairie"], (1, 2), False, 27), "renard": (["lisiere", "prairie"], (1, 1), False, 22),
 "loup": (["lisiere", "prairie"], (2, 3), True, 21), "ours": (["lisiere"], (1, 1), True, 16),
 "blaireau": (["lisiere"], (1, 2), False, 14), "chevre": (["prairie"], (2, 4), False, 20),
 "mouflon": (["prairie"], (2, 4), False, 21), "bouquetin": (["prairie"], (2, 3), False, 21),
 "daim": (["lisiere", "prairie"], (2, 4), False, 23), "elan": (["lisiere"], (1, 2), False, 20),
 "bison": (["prairie"], (2, 4), True, 17), "aurochs": (["prairie"], (2, 3), True, 17),
 "mouton": (["prairie"], (3, 5), False, 16), "cheval": (["prairie"], (2, 3), False, 25),
 "ecureuil": (["lisiere"], (1, 2), False, 16), "lynx": (["lisiere"], (1, 1), False, 22),
 "puma": (["lisiere"], (1, 1), False, 23), "faisan": (["prairie", "lisiere"], (2, 4), False, 15),
 "perdrix": (["prairie"], (3, 5), False, 15), "canard": (["rivage"], (2, 5), False, 13),
 "oie": (["rivage", "prairie"], (3, 5), False, 14), "dinde": (["lisiere", "prairie"], (2, 4), False, 14),
 "corbeau": (["ciel"], (1, 3), False, 0), "buse": (["ciel"], (1, 1), False, 0), "faucon": (["ciel"], (1, 1), False, 0),
 "aigle": (["ciel"], (1, 1), False, 0), "hibou": (["ciel"], (1, 1), False, 0), "pigeon": (["ciel"], (2, 4), False, 0),
 "heron": (["ciel", "rivage"], (1, 1), False, 0), "mouette": (["ciel", "rivage"], (2, 4), False, 0),
 "grue": (["ciel"], (2, 3), False, 0), "vautour": (["ciel"], (1, 2), False, 0), "cigogne": (["ciel", "rivage"], (1, 2), False, 0),
}

# poids d'habitat par région : prairies, champs et forêts surtout
HAB = {"rives": 0.6, "champs_de_sel": 0.9, "sylve_grise": 1.0, "brume_noire": 0.5, "col_noir": 0.45, "sablerune": 0.15, "couronne_blanche": 0.35, "cendres_vives": 0.12, "antique_couronne": 0.7}

def col(c): return "{ %d, %d, %d }" % tuple(c)

def manifeste():
    if os.path.exists(MANIFESTE):
        with open(MANIFESTE, encoding="utf-8") as f:
            return json.load(f)
    return {}

MAN = manifeste()
with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    f.write("--!strict\n-- GÉNÉRÉ par tools/gen/gen_wildlife.py : ne pas modifier à la main.\n")
    f.write("-- Faune sauvage : niveaux 10 à 25, présente dans toutes les régions (plus rare en désert, volcan, glace).\n")
    f.write("-- `animal` relie l'espèce à ses matériaux (MaterialData). `flying` : oiseau du ciel, vrai ennemi atteignable.\n\n")
    f.write("local WildlifeData = {\n\thabitat = {\n")
    for r, w in HAB.items(): f.write(f"\t\t{r} = {w},\n")
    f.write("\t} :: { [string]: number },\n")
    f.write("\t-- Part de la faune dans les meutes d'une case, selon l'habitat.\n\tdensity = 0.55,\n\tskyAltitude = { 14, 30 },\n\tskyRadius = { 25, 60 },\n\tspecies = {\n")
    for (i, n, an, sil, feat, cols, size, lo, hi, fly, w) in A:
        feats = ", ".join('"%s"' % x for x in feat)
        if i in faune_robes.ROBES:  # robe naturelle du modele 3D ; taille = hauteur reelle du modele (boite, studs)
            r = faune_robes.ROBES[i]
            cols = [r["corps"], r["ventre"], r["accent"]]
        if "faune_" + i in MAN:
            m = MAN["faune_" + i]
            # taille = hauteur de la boite du modele (studs) ; oiseau du ciel, ailes ouvertes : demi-envergure
            size = round(m["largeur"] / 2 if fly else m["hauteur"], 1)
        biomes, groupe, defend, run = COMPORTEMENT[i]
        biomes_lua = ", ".join('"%s"' % b for b in biomes)
        f.write(f'\t\t{{\n\t\t\tid = "faune_{i}",\n\t\t\tname = "{n}",\n\t\t\tmodel = "faune_{i}",\n\t\t\tanimal = "{an}",\n\t\t\tsilhouette = "{sil}",\n\t\t\tfeatures = {{ {feats} }},\n\t\t\tcolors = {{ {col(cols[0])}, {col(cols[1])}, {col(cols[2])} }},\n\t\t\tsize = {size},\n\t\t\tminLevel = {lo},\n\t\t\tmaxLevel = {hi},\n\t\t\tflying = {"true" if fly else "false"},\n\t\t\thealthFactor = 0.6,\n\t\t\tdamageFactor = 0.35,\n\t\t\txpFactor = 0.9,\n\t\t\tweight = {w},\n\t\t\tbiomes = {{ {biomes_lua} }},\n\t\t\tgroup = {{ {groupe[0]}, {groupe[1]} }},\n\t\t\tdefends = {"true" if defend else "false"},\n\t\t\trun = {run},\n\t\t\tloot = {{}},\n\t\t}},\n')
    f.write("\t},\n}\n\nreturn WildlifeData\n")
print(len(A), "espèces")


# --- FauneModelIds.lua : lot GLB de chaque espece (manifeste) ; les identifiants d'assets (lots) sont saisis par le pilote
# apres l'envoi des GLB et conserves d'une generation a l'autre.
IDS = os.path.join(ROOT, "..", "..", "src", "shared", "data", "FauneModelIds.lua")
anciens = {}
if os.path.exists(IDS):
    import re
    with open(IDS, encoding="utf-8") as f:
        anciens = dict(re.findall(r'(lot_\d+) = "([^"]*)"', f.read()))
lots = sorted({m["fichier"][:-4] for m in MAN.values() if m.get("fichier", "").startswith("lot_")})
with open(IDS, "w", encoding="utf-8", newline="\n") as f:
    f.write("--!strict\n-- GENERE par tools/gen/gen_wildlife.py (lots du manifeste art/export/faune/manifeste.json).\n")
    f.write("-- `lots` : identifiant d'asset de chaque GLB groupe, a renseigner apres l'envoi (tools/studio/installer_faune.luau\n")
    f.write("-- les charge). Vide : le modele n'est pas encore envoye, le jeu garde le volume provisoire.\n\n")
    f.write("local FauneModelIds = {\n\tlots = {\n")
    for lot in lots:
        f.write('\t\t%s = "%s",\n' % (lot, anciens.get(lot, "")))
    f.write("\t} :: { [string]: string },\n\t-- Lot du manifeste dans lequel se trouve le modele de chaque espece.\n\tspecies = {\n")
    for i, *_ in A:
        m = MAN.get("faune_" + i)
        if m:
            f.write('\t\tfaune_%s = "%s",\n' % (i, m["fichier"][:-4]))
    f.write("\t} :: { [string]: string },\n}\n\nreturn FauneModelIds\n")
print("FauneModelIds :", len(lots), "lots")
