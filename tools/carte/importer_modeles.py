"""Chaîne d'import des modèles de carte : contrôle, liste d'envoi, registre des numéros Roblox, fiches de pose.

    python tools/carte/importer_modeles.py controler <domaine/modele> [...]   contrôle les GLB (et note le résultat)
    python tools/carte/importer_modeles.py envois    <domaine/modele> [...]   requêtes à passer à open_cloud_invoke
    python tools/carte/importer_modeles.py noter     <domaine/fichier.glb> <numéro> [...]   note un envoi réussi
    python tools/carte/importer_modeles.py generer                            écrit src/shared/data/carte/ModelesCarte.lua
    python tools/carte/importer_modeles.py poser <plan.json>                  script prêt à lancer dans Studio (sortie standard)

« domaine/* » prend tout le domaine. `--lod` ajoute les versions lointaines (envoyées seulement pour les repères
géants : ailleurs SLIM les remplace). Un contenu déjà envoyé n'est jamais renvoyé : le registre garde son empreinte.

Repère : manifestes en Blender (x, y, z) ; Roblox = (x, z, -y). 1 unité = 1 stud.
"""
import argparse
import functools
import hashlib
import json
import math
import pathlib
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

RACINE = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RACINE / "tools"))
import verifier_faces

CARTE = RACINE / "art/export/carte"
REGISTRE = RACINE / "tools/carte/envois_modeles.json"
SORTIE = RACINE / "src/shared/data/carte/ModelesCarte.lua"
POSEUR = RACINE / "tools/studio/poser_modele.luau"
CREATEUR = "3490173567"
OCTETS_MAX = 20 * 1024 * 1024  # limite d'un envoi
TRIANGLES_MAX = 10_000  # par pièce (REPARTITION_DU_TRAVAIL.md §5)
COTE_MAX = 2_000  # studs par côté
SEUIL_FACES = 0.4  # % de pixels percés, seuil de verifier_faces.py
PART_ENVERS = 0.02  # part des pixels percés au-delà de laquelle une pièce est posée en double face

# Matière d'une pièce quand le manifeste ne donne que sa couleur.
MATIERES = {
    "Stone": "Slate", "Rock": "Slate", "RockB": "Slate", "Wall": "Plaster", "Roof": "Slate", "Wood": "WoodPlanks",
    "Trunk": "Wood", "Trim": "Metal", "Accent": "Fabric", "Snow": "Snow", "Sand": "Sand", "Moss": "Grass",
    "Foliage_A": "Grass", "Foliage_B": "Grass", "Earth": "Ground", "Ash": "Basalt", "Ice": "Ice", "Glow": "Neon",
    "Glass": "Glass",
}
# Une même pièce n'a pas le même sens partout : exceptions par domaine, lues dans les notes des manifestes.
MATIERES_DOMAINE = {
    "couronne_confins": {"Trim": "Slate"},
    "steppe_desert": {"Rock": "Wood", "RockB": "Wood", "Trim": "Fabric", "Accent": "Fabric", "Sand": "Fabric"},
}
MATIERES_MODELE = {
    "steppe_desert/arbre_aux_rubans": {"Wood": "Wood"},
    "steppe_desert/arbre_aux_rubans_couronne": {"Moss": "Grass"},
    "steppe_desert/arbre_aux_rubans_offrandes": {"RockB": "Slate", "Stone": "Slate", "Wood": "Wood"},
    "steppe_desert/arbre_aux_rubans_rubans": {"RockB": "Fabric", "Wood": "Fabric"},
}
# Angles notés « rz » : en radians dans steppe_desert, en degrés ailleurs.
RADIANS = {"steppe_desert"}
RADIANS_ROT_Z = set()  # val_daube_village est passé en degrés le 26 décembre


# ------------------------------------------------------------------------------------------------- lecture
def lire_json(p, defaut=None):
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else defaut


def ecrire(p, texte):
    with open(p, "w", encoding="utf-8", newline="") as f:
        f.write(texte)


def registre():
    return lire_json(REGISTRE, {"fichiers": {}, "controles": {}})


def garder(r):
    ecrire(REGISTRE, json.dumps(r, ensure_ascii=False, indent=1, sort_keys=True) + "\n")


@functools.lru_cache
def manifeste(domaine):
    """Manifeste du domaine. Un vantail décrit seulement dans les `portes` de son bâtiment devient un modèle à part."""
    d = lire_json(CARTE / domaine / "manifeste.json")
    connus = {m["nom"] for m in d["modeles"]}
    for m in d["modeles"]:
        if m.get("porte_de"):
            m["vantail_de"] = m["porte_de"]
        if m.get("interieur"):
            m["interieur"] = str(m["interieur"]).removesuffix(".glb")
    for m in d["modeles"]:  # « type: vantail » : retrouver le bâtiment par ses portes
        if m.get("type") == "vantail":
            m["vantail_de"] = next((b["nom"] for b in d["modeles"] for q in (b.get("portes") or [])
                                    if isinstance(q, dict) and q.get("vantail") == m["fichier"]), m.get("groupe", "?"))
    for m in list(d["modeles"]):
        liste = m.get("portes") or []
        for q in liste if isinstance(liste, list) else []:
            nom = pathlib.Path(q.get("vantail") or "").stem if isinstance(q, dict) else ""
            if nom and nom not in connus:
                connus.add(nom)
                d["modeles"].append({"nom": nom, "fichier": q["vantail"], "vantail_de": m["nom"], "triangles": {
                    "total": q.get("triangles", 0)}, **{k: q[k] for k in ("couleurs_defaut", "matieres", "textures") if k in q}})
    return d


def modeles(cles):
    for cle in cles:
        domaine, nom = cle.split("/", 1)
        for m in manifeste(domaine)["modeles"]:
            if nom in ("*", m["nom"]):
                yield domaine, m


def est_interieur(domaine, m):
    """Second GLB d'un bâtiment, posé à la même origine et chargé de près."""
    groupe = (manifeste(domaine).get("groupes") or {}).get(m.get("groupe"), [])
    return m["nom"].endswith("_interieur") or bool(groupe) and m["nom"] != m["groupe"] and m["nom"].startswith(m["groupe"])


def fichiers(m, lod):
    sortie = [m["fichier"]]
    if lod:
        sortie += [m[k] for k in ("lod_fichier", "lod2_fichier") if m.get(k)]
    return sortie


def empreinte(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def lire_glb(p):
    d = p.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n])


def pieces_glb(p):
    """{pièce: {centre, taille, triangles}} en studs, axes Roblox, d'après les bornes écrites dans le fichier."""
    g = lire_glb(p)
    sortie, erreurs = {}, []
    noms_materiaux = len(g.get("materials", []))
    for nd in g["nodes"]:
        if "mesh" not in nd:
            continue
        nom = nd.get("name", "?")
        if any(k in nd for k in ("rotation", "scale", "translation", "matrix")):
            erreurs.append(f"{nom} : transformation non appliquée")
        bas, haut, tri = np.full(3, np.inf), np.full(3, -np.inf), 0
        for pr in g["meshes"][nd["mesh"]]["primitives"]:
            a = g["accessors"][pr["attributes"]["POSITION"]]
            bas, haut = np.minimum(bas, a["min"]), np.maximum(haut, a["max"])
            tri += g["accessors"][pr["indices"]]["count"] // 3 if "indices" in pr else a["count"] // 3
            if "material" in pr and pr["material"] >= noms_materiaux:
                erreurs.append(f"{nom} : matériau {pr['material']} désigné mais absent (Roblox refuse le fichier)")
        if nom in sortie:
            erreurs.append(f"{nom} : nom de pièce en double")
        sortie[nom] = {"centre": (bas + haut) / 2, "taille": haut - bas, "triangles": tri}
    return sortie, erreurs


# ------------------------------------------------------------------------------------------------- contrôle
def faces(p, dessous):
    """Pire vue de verifier_faces.py. Le dessous d'un modèle posé au sol n'est jamais vu : il n'est regardé que si
    `dessous` (modèle suspendu). Rend (pièces fautives, message)."""
    blocs = [x for liste in verifier_faces.objets(str(p)).values() for x in liste]
    if not blocs:
        return [], []
    tri = np.concatenate([t for _, t in blocs])
    piece = np.concatenate([np.full(len(t), i) for i, (_, t) in enumerate(blocs)])
    pire, vue, par, somme = 0.0, None, None, np.zeros(len(blocs))
    for cle, d in verifier_faces.vues():
        if cle[1] < 0 and not dessous:
            continue
        perces, vus = verifier_faces.regarder(tri, piece, d, 160)
        taux = 100 * perces.sum() / max(vus, 1)
        somme[:len(perces)] += perces
        if taux > pire:
            pire, vue, par = taux, cle, perces
    if pire <= SEUIL_FACES:
        return [], []
    coupables = ", ".join(f"{blocs[i][0]} ({100 * par[i] / par.sum():.0f} %)" for i in np.argsort(-par)[:3] if par[i])
    envers = sorted({blocs[i][0] for i in np.flatnonzero(somme > PART_ENVERS * somme.sum())})
    return envers, [f"faces : {pire:.1f} % de l'image montre l'envers, vue {vue} : {coupables}"]


def controler_un(travail):
    domaine, m, f = travail
    p = CARTE / domaine / f
    pieces, erreurs = pieces_glb(p)
    if p.stat().st_size > OCTETS_MAX:
        erreurs.append(f"{p.stat().st_size / 2**20:.1f} Mo, 20 au plus")
    for nom, x in pieces.items():
        if x["triangles"] > TRIANGLES_MAX:
            erreurs.append(f"{nom} : {x['triangles']} triangles, {TRIANGLES_MAX} au plus")
        if max(x["taille"]) > COTE_MAX:
            erreurs.append(f"{nom} : {max(x['taille']):.0f} studs, {COTE_MAX} au plus")
        if "matieres" not in m and nom not in m.get("pieces", m.get("couleurs_defaut", {})):
            erreurs.append(f"{nom} : aucune couleur dans le manifeste")
    envers, vues = faces(p, m.get("hors_sol", False))
    erreurs += vues
    return f"{domaine}/{f}", {"sha256": empreinte(p), "erreurs": erreurs, "envers": envers,
                              "pieces": len(pieces), "triangles": sum(x["triangles"] for x in pieces.values())}


def controler(cles, lod):
    r = registre()
    travaux = [(d, m, f) for d, m in modeles(cles) for f in fichiers(m, lod)]
    absents = [t for t in travaux if not (CARTE / t[0] / t[2]).exists()]
    for d, _, f in absents:
        print(f"ABSENT {d}/{f}")
    travaux = [t for t in travaux if t not in absents]
    neufs = [t for t in travaux
             if r["controles"].get(f"{t[0]}/{t[2]}", {}).get("sha256") != empreinte(CARTE / t[0] / t[2])]
    with ProcessPoolExecutor(max_workers=3) as pool:  # trois au plus : le PC est partagé
        for cle, fait in pool.map(controler_un, neufs):
            r["controles"][cle] = fait
    garder(r)
    mauvais = len(absents)
    for d, _, f in travaux:
        fait = r["controles"][f"{d}/{f}"]
        mauvais += bool(fait["erreurs"])
        print(("À VOIR " if fait["erreurs"] else "ok     ") + f"{d}/{f} : {fait['pieces']} pièces, "
              f"{fait['triangles']} triangles" + "".join("\n         " + e for e in fait["erreurs"]))
    return 1 if mauvais else 0


# ------------------------------------------------------------------------------------------------- envoi
def envois(cles, lod):
    """Une requête par ligne, à passer telle quelle à open_cloud_invoke (POST /assets/v1/assets)."""
    r = registre()
    connus = {x["sha256"]: x["numero"] for x in r["fichiers"].values()}
    for domaine, m in modeles(cles):
        for f in fichiers(m, lod):
            p, cle = CARTE / domaine / f, f"{domaine}/{f}"
            sha = empreinte(p)
            if sha in connus:
                print(f"DÉJÀ EN LIGNE {cle} : {connus[sha]}")
                r["fichiers"].setdefault(cle, {"sha256": sha, "numero": connus[sha]})
                continue
            fait = r["controles"].get(cle)
            if not fait or fait["sha256"] != sha:
                print(f"À CONTRÔLER D'ABORD {cle}")
                continue
            requete = {"request": {"assetType": "Model", "displayName": p.stem[:50], "description": "Decor",
                                   "creationContext": {"creator": {"userId": CREATEUR}}}}
            print(json.dumps({"cle": cle, "body": json.dumps(requete, separators=(",", ":")), "path": str(p)}))
    garder(r)
    return 0


def noter(paires):
    r = registre()
    for cle, numero in zip(paires[::2], paires[1::2], strict=True):
        r["fichiers"][cle] = {"sha256": empreinte(CARTE / cle), "numero": int(numero)}
    garder(r)
    print(len(r["fichiers"]), "fichiers au registre")
    return 0


# ------------------------------------------------------------------------------------------------- fiches
REPERE = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)  # Blender -> Roblox


def rot_z(a):
    return np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])


def rot_x(a):
    return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])


def rot_quat(q):
    w, x, y, z = np.array(q, float) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def angle(domaine, o):
    if "rot_z" in o:
        return o["rot_z"] if domaine in RADIANS_ROT_Z else math.radians(o["rot_z"])
    rz = o.get("rz", 0.0)
    return rz if domaine in RADIANS else math.radians(rz)


def versroblox(p):
    return REPERE @ np.array(p, float)


def boites(domaine, m):
    """[centre, taille, rotation 3x3, « bloc » ou « rampe »] en axes Roblox."""
    sortie = []
    for c in m.get("collisions", []):
        genre = "bloc"
        if isinstance(c, list):
            centre, taille = c[:3], c[3:6]
            rot = rot_z(math.radians(c[6])) @ rot_x(math.radians(c[7]))
        else:
            centre, taille = c["centre"], c["taille"]
            rot = rot_quat(c["quat_wxyz"]) if "quat_wxyz" in c else (
                rot_z(angle(domaine, c)) @ rot_x(math.radians(c.get("pente", 0.0))))
            if c.get("type") == "rampe":
                genre = "rampe"  # coin plein qui monte vers +Y local (Blender), soit -Z local (Roblox)
        rot = REPERE @ rot @ REPERE.T
        if genre == "rampe":
            rot = rot @ np.diag([-1.0, 1.0, -1.0])  # un WedgePart monte vers +Z local : demi-tour
        sortie.append((versroblox(centre), np.array([taille[0], taille[2], taille[1]], float), rot, genre))
    return sortie


def points(domaine, m):
    """[nom, position, rotation autour de Y (radians), portée, suite Luau (intensité et couleur)] en axes Roblox."""
    bruts = m.get("points", [])
    if isinstance(bruts, dict):
        bruts = [{"type": k, "pos": v} for k, v in bruts.items()]
    sortie = [(str(p.get("type") or p.get("genre")), versroblox(p.get("pos") or p["position"]), angle(domaine, p),
               p.get("portee", 0), "") for p in bruts]
    for x in m.get("lumieres", []):
        ou = x.get("position") or m["points"][x["point"]]
        sortie.append(("lumiere", versroblox(ou), 0.0, x["portee"],
                       f',{n(x["intensite"])},{{{liste(x["couleur"])}}}'))
    portes = m.get("portes") or m.get("porte") or []
    if isinstance(portes, dict):
        portes = [portes]
    elif portes and not isinstance(portes[0], dict):
        portes = [{"pos": portes}]
    sortie += [("porte", versroblox(p.get("pos") or p["position"]), angle(domaine, p), 0, "") for p in portes]
    return sortie


def couleurs_glb(p):
    """{pièce: couleur sRGB} d'après les matériaux du fichier (écrits en linéaire). Une pièce réunie garde là sa vraie
    couleur ; les autres teintes sont des rapports peints aux sommets, que Roblox multiplie."""
    g, sortie = lire_glb(p), {}
    for nd in g["nodes"]:
        prim = g["meshes"][nd["mesh"]]["primitives"][0] if "mesh" in nd else {}
        if "material" in prim:
            c = g["materials"][prim["material"]].get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1])[:3]
            sortie[nd["name"]] = [round(255 * (12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055))
                                  for x in c]
    return sortie


def matieres(domaine, m):
    """{pièce: (couleur, matière, variante)}."""
    if "matieres" in m:  # val_daube_village : pièces réunies après l'écriture du manifeste
        defaut = {"Wall": ("Plaster", "RF_torchis"), "Foliage": ("LeafyGrass", None)}
        return {k: (c, *((m["matieres"][k], m.get("textures", {}).get(k)) if k in m["matieres"]
                         else defaut.get(k, ("SmoothPlastic", None))))
                for k, c in (couleurs_glb(CARTE / domaine / m["fichier"]) | m.get("couleurs_defaut", {})).items()}
    if "pieces" in m:
        return {k: (v["couleur"], v["matiere"], v.get("variante")) for k, v in m["pieces"].items()}
    styles = manifeste(domaine).get("styles") or {}
    style = styles.get(m.get("style"), {}) if isinstance(styles, dict) else {}
    table = MATIERES | MATIERES_DOMAINE.get(domaine, {}) | MATIERES_MODELE.get(f"{domaine}/{m['nom']}", {})
    sortie = {}
    for k, couleur in m["couleurs_defaut"].items():
        s = style.get(k) if isinstance(style, dict) else None
        s = s if isinstance(s, dict) and "matiere" in s else {}
        sortie[k] = (couleur, s.get("matiere") or table.get(k, "SmoothPlastic"), s.get("variante"))
    return sortie


def n(x):
    return f"{round(float(x), 3):g}"


def liste(v):
    return ",".join(n(x) for x in v)


def fiche(domaine, m, essai=False):
    """Table Luau compacte lue par tools/studio/poser_modele.luau. `essai` : couleurs et matières seulement."""
    tout = registre()
    r = tout["fichiers"]
    cle = f"{domaine}/{m['fichier']}"
    # Pièces dont l'envers se voit : posées en double face, en attendant une version corrigée du modèle.
    envers = tout["controles"].get(cle, {}).get("envers", [])
    if cle not in r:
        sys.exit(f"{cle} n'est pas encore envoyé")
    pieces, _ = pieces_glb(CARTE / domaine / m["fichier"])
    mat = matieres(domaine, m)
    lignes = [f'\t["{m["nom"]}"] = {{ id = {r[cle]["numero"]}, sol = {n(m.get("niveau_sol", 0))}, triangles = '
              f'{sum(x["triangles"] for x in pieces.values())},' + (" interieur = true," if est_interieur(domaine, m) else ""),
              "\t\tpieces = {"]
    for k, x in sorted(pieces.items()):
        c, ma, va = mat[k]
        cotes = "nil, nil" if essai else f'{{{liste(x["centre"])}}}, {{{liste(x["taille"])}}}'
        lignes.append(f'\t\t\t{k} = {{ {cotes}, {{{liste(c)}}}, "{ma}"'
                      + (f', "{va}"' if va else "") + (", double = true" if k in envers else "") + " },")
    lignes.append("\t\t},")
    if m.get("collisions") and not essai:
        lignes.append("\t\tboites = {")
        for centre, taille, rot, genre in boites(domaine, m):
            # Rotation en axe × angle : trois nombres au lieu de neuf.
            a = math.acos(max(-1.0, min(1.0, (np.trace(rot) - 1) / 2)))
            if a < 1e-4:
                axe = np.zeros(3)
            elif math.pi - a < 1e-3:
                s = (rot + np.eye(3)) / 2
                axe = s[:, int(np.argmax(np.diag(s)))]
                axe = axe / np.linalg.norm(axe) * a
            else:
                axe = np.array([rot[2, 1] - rot[1, 2], rot[0, 2] - rot[2, 0], rot[1, 0] - rot[0, 1]]) / (2 * math.sin(a)) * a
            lignes.append(f"\t\t\t{{{liste([*centre, *taille])},{','.join(f'{x:.4g}' for x in axe)}"
                          + (",1" if genre == "rampe" else "") + "},")
        lignes.append("\t\t},")
    pts = points(domaine, m)
    if pts and not essai:
        lignes.append("\t\tpoints = { " + ", ".join(
            f'{{"{nom}",{liste(p)},{n(a)},{n(portee)}{suite}}}' for nom, p, a, portee, suite in pts) + " },")
    lignes.append("\t},")
    return "\n".join(lignes)


def generer():
    r = registre()["fichiers"]
    lignes = ["--!strict",
              "-- GÉNÉRÉ par tools/carte/importer_modeles.py (generer) : ne pas éditer à la main.",
              "-- Numéros Roblox des modèles de carte : id = modèle complet, lod1 et lod2 = versions lointaines envoyées.",
              "-- Matières, collisions et points sont posés dans la place par tools/studio/poser_modele.luau.", "",
              "export type Modele = { id: number, lod1: number?, lod2: number?, sol: number, triangles: number }", "",
              "local ModelesCarte: { [string]: Modele } = {"]
    for domaine in sorted({k.split("/")[0] for k in r}):
        for m in manifeste(domaine)["modeles"]:
            x = r.get(f"{domaine}/{m['fichier']}")
            if not x or x.get("fondu"):  # réuni avec d'autres : lu par la bibliothèque, pas par numéro
                continue
            extra = "".join(
                f", {cle} = {r[f'{domaine}/{m[champ]}']['numero']}"
                for cle, champ in (("lod1", "lod_fichier"), ("lod2", "lod2_fichier"))
                if m.get(champ) and f"{domaine}/{m[champ]}" in r)
            lignes.append(f'\t{m["nom"]} = {{ id = {x["numero"]}{extra}, sol = {n(m.get("niveau_sol", 0))}, '
                          f'triangles = {m["triangles"]["total"]} }},')
    ecrire(SORTIE, "\n".join([*lignes, "}", "", "return ModelesCarte", ""]))
    print(SORTIE.relative_to(RACINE))
    return 0


def poser(plan):
    """Plan : {"dossier": ..., "modeles": ["domaine/nom", ...], "poses": [{"nom", "x", "z", "y"?, "lacet"?, "groupe"?}], "essai"?}."""
    p = lire_json(pathlib.Path(plan))
    fiches = "\n".join(fiche(d, m, p.get("essai", False)) for d, m in modeles(p["modeles"]))
    poses = "\n".join("\t{ " + ", ".join(
        f"{k} = " + (f'"{v}"' if isinstance(v, str) else "true" if v is True else n(v)) for k, v in q.items()) + " },"
        for q in p["poses"])
    texte = POSEUR.read_text(encoding="utf-8")
    for balise, valeur in (("FICHES", fiches), ("POSES", poses)):
        texte = texte.replace(f"\t-- <{balise}>", valeur)
    texte = texte.replace('local DOSSIER = "Modeles"', f'local DOSSIER = "{p["dossier"]}"')
    sys.stdout.write(texte)
    return 0


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    ap = argparse.ArgumentParser()
    ap.add_argument("action", choices=["controler", "envois", "noter", "generer", "poser"])
    ap.add_argument("cibles", nargs="*")
    ap.add_argument("--lod", action="store_true")
    o = ap.parse_args()
    if o.action == "controler":
        return controler(o.cibles, o.lod)
    if o.action == "envois":
        return envois(o.cibles, o.lod)
    if o.action == "noter":
        return noter(o.cibles)
    if o.action == "generer":
        return generer()
    return poser(o.cibles[0])


if __name__ == "__main__":
    sys.exit(main())
