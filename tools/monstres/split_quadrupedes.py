#!/usr/bin/env python3
"""Découpe art/export/rigs/quadrupedes.glb (60 Mo, refusé par l'API d'upload) en GLB autonomes de moins de 8 Mo.

Pourquoi une recopie pure Python et non un ré-export Blender : le fichier source n'a ni skin, ni texture,
ni animation, et chaque espèce est un sous-arbre de nœuds disjoint (aucun matériau partagé entre espèces).
Recopier les octets des vues de tampon à l'identique garantit que la géométrie, les matériaux et les noms
de nœuds sont exactement ceux de l'original, sans que Blender ne réécrive l'export (repère, quantification,
matériaux par défaut). Le script n'a donc aucune dépendance hors bibliothèque standard.

Méthode :
1. Lecture de l'en-tête GLB 2.0 (chunk JSON puis chunk BIN), sans modifier la source.
2. Chaque nœud racine de la scène est une espèce ; on parcourt son sous-arbre et on collecte les nœuds,
   maillages, matériaux, accesseurs et vues de tampon qu'il utilise.
3. Regroupement glouton (premier ajustement, espèces les plus lourdes d'abord) : chaque groupe reste sous
   PLAFOND_OCTETS, taille mesurée sur le GLB exact (JSON et binaire), sans écrire de fichier intermédiaire.
4. Écriture de chaque groupe, puis relecture du fichier écrit : chaque nœud, maillage, accesseur, matériau
   et octet de données est comparé à la source via la correspondance calculée à l'étape 3.

Un ouvrage qui contient une texture, un skin, une animation ou une cible de morphing est refusé plutôt que
recopié à moitié : ces cas exigeraient une recopie plus complète.

Usage : python3 tools/monstres/split_quadrupedes.py
Sorties : art/export/rigs/quadrupedes_split/quadrupedes_NN.glb et manifest.json (lecture seule pour la source).
"""
import copy
import json
import pathlib
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art" / "export" / "rigs" / "quadrupedes.glb"
RIGS = ROOT / "art" / "export" / "rigs.json"
SORTIE = ROOT / "art" / "export" / "rigs" / "quadrupedes_split"
MANIFESTE = SORTIE / "manifest.json"

# Plafond par fichier : 7,5 Mo, sous la limite de 8 Mo demandée et loin de la limite d'environ 10 Mo de l'API.
PLAFOND_OCTETS = 7_500_000
PREFIXE = "Monstre_"
MAGIC = b"glTF"
VERSION_GLB = 2
CHUNK_JSON = 0x4E4F534A
CHUNK_BIN = 0x004E4942
NOM_FICHIER = "quadrupedes_{:02d}.glb"


def lire_glb(chemin):
    """Renvoie (document JSON, octets du chunk BIN) d'un GLB 2.0 à un seul tampon."""
    octets = chemin.read_bytes()
    if len(octets) < 20 or octets[:4] != MAGIC:
        raise ValueError(f"{chemin.name} : fichier GLB invalide")
    version, longueur = struct.unpack("<II", octets[4:12])
    if version != VERSION_GLB:
        raise ValueError(f"{chemin.name} : version GLB {version} non prise en charge")
    if longueur != len(octets):
        raise ValueError(f"{chemin.name} : longueur d'en-tête {longueur} différente de la taille réelle {len(octets)}")
    taille_json, type_json = struct.unpack("<II", octets[12:20])
    if type_json != CHUNK_JSON:
        raise ValueError(f"{chemin.name} : le premier chunk n'est pas le JSON")
    fin_json = 20 + taille_json
    document = json.loads(octets[20:fin_json].decode("utf-8"))
    binaire = b""
    if fin_json < len(octets):
        taille_bin, type_bin = struct.unpack("<II", octets[fin_json:fin_json + 8])
        if type_bin != CHUNK_BIN:
            raise ValueError(f"{chemin.name} : chunk {type_bin:#x} inattendu après le JSON")
        binaire = octets[fin_json + 8:fin_json + 8 + taille_bin]
    if len(document.get("buffers", [])) != 1:
        raise ValueError(f"{chemin.name} : un seul tampon est pris en charge")
    return document, binaire


def contient_texture(objet):
    """Vrai si un matériau référence une texture (clé « index » dans un sous-objet)."""
    if isinstance(objet, dict):
        return "index" in objet or any(contient_texture(v) for v in objet.values())
    if isinstance(objet, list):
        return any(contient_texture(v) for v in objet)
    return False


def analyser_espece(document, racine):
    """Sous-arbre d'une espèce : nœuds (ordre de parcours), maillages, matériaux, accesseurs et vues utilisés."""
    noeuds = document["nodes"]
    maillages = document["meshes"]
    accesseurs = document["accessors"]
    nom = noeuds[racine].get("name", "")
    if not nom.startswith(PREFIXE):
        raise ValueError(f"nœud racine sans préfixe « {PREFIXE} » : {nom!r}")

    ordre, pile = [], [racine]
    while pile:
        i = pile.pop()
        ordre.append(i)
        pile.extend(reversed(noeuds[i].get("children", [])))  # reversed : garde l'ordre des enfants du fichier

    for i in ordre:
        for cle in ("skin", "camera", "extensions"):
            if cle in noeuds[i]:
                raise ValueError(f"{nom} : nœud avec « {cle} », non pris en charge par la découpe")

    utilises_maillages, materiaux, indices_accesseurs = set(), set(), set()
    for i in ordre:
        if "mesh" not in noeuds[i]:
            continue
        m = noeuds[i]["mesh"]
        utilises_maillages.add(m)
        for primitive in maillages[m]["primitives"]:
            if "targets" in primitive or "extensions" in primitive:
                raise ValueError(f"{nom} : morphing ou extension sur un maillage, non pris en charge")
            if "material" in primitive:
                materiaux.add(primitive["material"])
            indices_accesseurs.update(primitive.get("attributes", {}).values())
            if "indices" in primitive:
                indices_accesseurs.add(primitive["indices"])
    for m in materiaux:
        if contient_texture(document["materials"][m]):
            raise ValueError(f"{nom} : matériau avec texture, non pris en charge")
    for a in indices_accesseurs:
        if "sparse" in accesseurs[a] or "bufferView" not in accesseurs[a]:
            raise ValueError(f"{nom} : accesseur sparse ou sans vue de tampon, non pris en charge")

    return {
        "id": nom[len(PREFIXE):],
        "racine": racine,
        "noeuds": ordre,
        "maillages": utilises_maillages,
        "materiaux": materiaux,
        "accesseurs": indices_accesseurs,
        "vues": {accesseurs[a]["bufferView"] for a in indices_accesseurs},
    }


def construire(document, binaire, especes):
    """Mise en page d'un GLB contenant ces espèces : document JSON, correspondances et taille du binaire.

    Les index sont renumérotés dans l'ordre du fichier source ; les noms de nœuds, maillages et matériaux
    sont recopiés tels quels. Chaque vue de tampon garde le même reste modulo 4 que dans la source, de sorte
    que l'alignement absolu de chaque accesseur est inchangé."""
    noeuds_src = document["nodes"]
    ordre_noeuds = [i for e in especes for i in e["noeuds"]]
    corr_noeud = {ancien: nouveau for nouveau, ancien in enumerate(ordre_noeuds)}
    corr_maillage = {ancien: nouveau for nouveau, ancien in enumerate(sorted(set().union(*(e["maillages"] for e in especes))))}
    corr_materiau = {ancien: nouveau for nouveau, ancien in enumerate(sorted(set().union(*(e["materiaux"] for e in especes))))}
    corr_accesseur = {ancien: nouveau for nouveau, ancien in enumerate(sorted(set().union(*(e["accesseurs"] for e in especes))))}
    corr_vue = {ancien: nouveau for nouveau, ancien in enumerate(sorted(set().union(*(e["vues"] for e in especes))))}

    noeuds = []
    for ancien in ordre_noeuds:
        n = copy.deepcopy(noeuds_src[ancien])
        if "children" in n:
            n["children"] = [corr_noeud[c] for c in n["children"]]
        if "mesh" in n:
            n["mesh"] = corr_maillage[n["mesh"]]
        noeuds.append(n)

    maillages = []
    for ancien in sorted(corr_maillage, key=corr_maillage.get):
        m = copy.deepcopy(document["meshes"][ancien])
        for primitive in m["primitives"]:
            primitive["attributes"] = {k: corr_accesseur[v] for k, v in primitive["attributes"].items()}
            if "indices" in primitive:
                primitive["indices"] = corr_accesseur[primitive["indices"]]
            if "material" in primitive:
                primitive["material"] = corr_materiau[primitive["material"]]
        maillages.append(m)

    accesseurs = []
    for ancien in sorted(corr_accesseur, key=corr_accesseur.get):
        a = copy.deepcopy(document["accessors"][ancien])
        a["bufferView"] = corr_vue[a["bufferView"]]
        accesseurs.append(a)

    materiaux = [copy.deepcopy(document["materials"][ancien]) for ancien in sorted(corr_materiau, key=corr_materiau.get)]

    vues, decalages, curseur = [], [], 0
    for ancien in sorted(corr_vue, key=corr_vue.get):
        vue_src = document["bufferViews"][ancien]
        decalage_src = vue_src.get("byteOffset", 0)
        longueur = vue_src["byteLength"]
        curseur += (decalage_src - curseur) % 4  # même reste modulo 4 que la source
        vue = {"buffer": 0, "byteOffset": curseur, "byteLength": longueur}
        for cle in ("byteStride", "target"):
            if cle in vue_src:
                vue[cle] = vue_src[cle]
        vues.append(vue)
        decalages.append((ancien, decalage_src, curseur, longueur))
        curseur += longueur
    taille_tampon = (curseur + 3) // 4 * 4

    racines = [corr_noeud[e["racine"]] for e in especes]
    document_sortie = {
        "asset": copy.deepcopy(document["asset"]),
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": racines}],
        "nodes": noeuds,
        "meshes": maillages,
        "materials": materiaux,
        "accessors": accesseurs,
        "bufferViews": vues,
        "buffers": [{"byteLength": taille_tampon}],
    }
    return {
        "document": document_sortie,
        "vues": decalages,
        "taille_tampon": taille_tampon,
        "corr": {"noeud": corr_noeud, "maillage": corr_maillage, "materiau": corr_materiau,
                 "accesseur": corr_accesseur, "vue": corr_vue},
        "racines": racines,
    }


def octets_json(document):
    """JSON du chunk, complété d'espaces jusqu'à un multiple de 4 comme l'exige la spécification GLB."""
    brut = json.dumps(document, separators=(",", ":"), ensure_ascii=True).encode("ascii")
    return brut + b" " * ((4 - len(brut) % 4) % 4)


def taille_glb(mise_en_page):
    """Taille exacte du fichier GLB correspondant à une mise en page."""
    return 12 + 8 + len(octets_json(mise_en_page["document"])) + 8 + mise_en_page["taille_tampon"]


def ecrire_glb(chemin, mise_en_page, binaire_source):
    tampon = bytearray(mise_en_page["taille_tampon"])
    for ancien, decalage_src, nouveau, longueur in mise_en_page["vues"]:
        tampon[nouveau:nouveau + longueur] = binaire_source[decalage_src:decalage_src + longueur]
    json_chunk = octets_json(mise_en_page["document"])
    bin_chunk = bytes(tampon)
    total = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    with open(chemin, "wb") as f:
        f.write(struct.pack("<4sII", MAGIC, VERSION_GLB, total))
        f.write(struct.pack("<II", len(json_chunk), CHUNK_JSON))
        f.write(json_chunk)
        f.write(struct.pack("<II", len(bin_chunk), CHUNK_BIN))
        f.write(bin_chunk)


def verifier(chemin, mise_en_page, document_src, binaire_src):
    """Relit le fichier écrit (octets seuls) et compare chaque élément à la source via la correspondance."""
    doc, binaire = lire_glb(chemin)
    if chemin.stat().st_size >= PLAFOND_OCTETS:
        raise ValueError(f"{chemin.name} : {chemin.stat().st_size} octets, plafond {PLAFOND_OCTETS}")
    corr = mise_en_page["corr"]
    attendu = mise_en_page["document"]
    if len(doc["nodes"]) != len(attendu["nodes"]) or len(doc["meshes"]) != len(attendu["meshes"]):
        raise ValueError(f"{chemin.name} : nombre de nœuds ou de maillages inattendu")
    if doc["scenes"][0]["nodes"] != mise_en_page["racines"]:
        raise ValueError(f"{chemin.name} : racines de scène inattendues")
    if len(binaire) < doc["buffers"][0]["byteLength"]:
        raise ValueError(f"{chemin.name} : chunk BIN plus court que le tampon déclaré")

    for ancien, nouveau in corr["noeud"].items():
        s, n = document_src["nodes"][ancien], doc["nodes"][nouveau]
        if s.get("name") != n.get("name"):
            raise ValueError(f"nom de nœud modifié : {s.get('name')} -> {n.get('name')}")
        for cle in ("translation", "rotation", "scale", "matrix"):
            if s.get(cle) != n.get(cle):
                raise ValueError(f"{s.get('name')} : « {cle} » modifié")
        if ("mesh" in s) != ("mesh" in n) or ("mesh" in s and corr["maillage"][s["mesh"]] != n["mesh"]):
            raise ValueError(f"{s.get('name')} : maillage mal relié")
        if [corr["noeud"][c] for c in s.get("children", [])] != n.get("children", []):
            raise ValueError(f"{s.get('name')} : enfants mal reliés")

    for ancien, nouveau in corr["maillage"].items():
        s, n = document_src["meshes"][ancien], doc["meshes"][nouveau]
        if s["name"] != n["name"] or len(s["primitives"]) != len(n["primitives"]):
            raise ValueError(f"maillage {s['name']} : nom ou primitives modifiés")
        for ps, pn in zip(s["primitives"], n["primitives"]):
            if set(ps["attributes"]) != set(pn["attributes"]):
                raise ValueError(f"maillage {s['name']} : attributs modifiés")
            for cle, a in ps["attributes"].items():
                if corr["accesseur"][a] != pn["attributes"][cle]:
                    raise ValueError(f"maillage {s['name']} : accesseur {cle} mal relié")
            if "indices" in ps and corr["accesseur"][ps["indices"]] != pn["indices"]:
                raise ValueError(f"maillage {s['name']} : index mal reliés")
            if "material" in ps and corr["materiau"][ps["material"]] != pn["material"]:
                raise ValueError(f"maillage {s['name']} : matériau mal relié")

    for ancien, nouveau in corr["materiau"].items():
        if document_src["materials"][ancien] != doc["materials"][nouveau]:
            raise ValueError(f"matériau {document_src['materials'][ancien].get('name')} modifié")

    for ancien, nouveau in corr["accesseur"].items():
        s, n = document_src["accessors"][ancien], doc["accessors"][nouveau]
        for cle in ("count", "type", "componentType", "min", "max"):
            if s.get(cle) != n.get(cle):
                raise ValueError(f"accesseur {ancien} : « {cle} » modifié")
        vue_s = document_src["bufferViews"][s["bufferView"]]
        vue_n = doc["bufferViews"][corr["vue"][s["bufferView"]]]
        if vue_s["byteLength"] != vue_n["byteLength"] or vue_s.get("byteStride") != vue_n.get("byteStride"):
            raise ValueError(f"accesseur {ancien} : vue de tampon modifiée")
        if (vue_n["byteOffset"] - vue_s.get("byteOffset", 0)) % 4 != 0:
            raise ValueError(f"accesseur {ancien} : alignement absolu modifié")
        if vue_n["byteOffset"] + vue_n["byteLength"] > len(binaire):
            raise ValueError(f"accesseur {ancien} : vue hors du tampon")
        octets_s = binaire_src[vue_s.get("byteOffset", 0) + s.get("byteOffset", 0):
                               vue_s.get("byteOffset", 0) + vue_s["byteLength"]]
        octets_n = binaire[vue_n["byteOffset"] + n.get("byteOffset", 0):
                           vue_n["byteOffset"] + vue_n["byteLength"]]
        if octets_s != octets_n:
            raise ValueError(f"accesseur {ancien} : données différentes de la source")


def regrouper(document, binaire, especes):
    """Bin-packing glouton : espèces les plus lourdes d'abord, chacune dans le premier groupe où elle tient."""
    solo = {}
    for e in especes:
        solo[e["id"]] = taille_glb(construire(document, binaire, [e]))
    groupes, tailles = [], []
    ignorees = []
    for e in sorted(especes, key=lambda e: (-solo[e["id"]], e["id"])):
        if solo[e["id"]] > PLAFOND_OCTETS:
            ignorees.append({"species": e["id"], "reason": f"{solo[e['id']]} octets seul, plafond {PLAFOND_OCTETS}"})
            continue
        for g, groupe in enumerate(groupes):
            candidat = groupe + [e]
            if taille_glb(construire(document, binaire, candidat)) <= PLAFOND_OCTETS:
                groupe.append(e)
                break
        else:
            groupes.append([e])
    return groupes, ignorees


def main():
    document, binaire = lire_glb(SOURCE)
    if len(document["scenes"]) != 1 and "scene" not in document:
        raise ValueError("scène par défaut absente")
    racines = document["scenes"][document.get("scene", 0)]["nodes"]
    especes = [analyser_espece(document, r) for r in racines]
    ids = [e["id"] for e in especes]
    if len(set(ids)) != len(ids):
        raise ValueError("identifiants d'espèces en double dans le GLB source")
    if RIGS.exists():
        attendus = set(json.loads(RIGS.read_text(encoding="utf-8")))
        if attendus != {PREFIXE + i for i in ids}:
            raise ValueError("les nœuds racines du GLB ne correspondent pas à art/export/rigs.json")

    groupes, ignorees = regrouper(document, binaire, especes)
    SORTIE.mkdir(parents=True, exist_ok=True)
    fichiers = []
    for n, groupe in enumerate(groupes, start=1):
        nom = NOM_FICHIER.format(n)
        chemin = SORTIE / nom
        mise_en_page = construire(document, binaire, groupe)
        ecrire_glb(chemin, mise_en_page, binaire)
        verifier(chemin, mise_en_page, document, binaire)
        fichiers.append({
            "name": nom,
            "bytes": chemin.stat().st_size,
            "species": [e["id"] for e in groupe],
            "nodes": len(mise_en_page["document"]["nodes"]),
        })
        print("ecrit", nom, chemin.stat().st_size, "octets,", len(groupe), "especes")

    couverts = sorted(s for f in fichiers for s in f["species"])
    if couverts != sorted(ids):
        raise ValueError("une espèce n'est dans aucun fichier produit")
    manifeste = {
        "source": {"name": SOURCE.name, "bytes": SOURCE.stat().st_size, "species": len(ids),
                   "nodes": len(document["nodes"]), "meshes": len(document["meshes"]),
                   "materials": len(document["materials"])},
        "plafond_octets": PLAFOND_OCTETS,
        "files": fichiers,
        "skipped": ignorees,
    }
    MANIFESTE.write_text(json.dumps(manifeste, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("DECOUPE", len(fichiers), "fichiers,", len(couverts), "especes,", len(ignorees), "ignorees")
    return 0


if __name__ == "__main__":
    sys.exit(main())
