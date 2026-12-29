"""Prépare un lot de bâtiments pour Studio : tout ce qui n'est pas dans les GLB (boîtes de collision, matières, points,
portes), réuni dans un seul fichier .rbxm envoyé comme un modèle. Studio l'assemble avec les GLB déjà en ligne.

    python tools/carte/lots_village.py preparer <lot> <domaine/modele> [...]   contrôle, mesure la solidité, écrit le lot
    python tools/carte/lots_village.py noter <lot>[_maillages] <numéro>        note le numéro du fichier envoyé

Les intérieurs et les vantaux d'un bâtiment suivent tout seuls. Mode d'emploi : tools/studio/LISEZMOI_POSE.md.

Solidité d'une pièce : « libre » (feuillage, tissu : on la traverse), « boites » (les boîtes du manifeste la couvrent à
98 %), « maillage » (Studio calcule la collision sur ses faces). Une collision de maillage bouche les embrasures : les
murs d'un bâtiment ouvert gardent des boîtes, complétées ici là où il en manque.
"""
import json
import math
import pathlib
import subprocess
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import couverture as cv
import importer_modeles as imp

SORTIE = imp.RACINE / "art/export/envoi/pose"
LOTS = imp.RACINE / "tools/carte/envois_lots.json"
# Grandes surfaces percées de portes et de fenêtres : jamais de collision de maillage dans un bâtiment ouvert.
MURS = {"Wall", "WallB", "Stone", "Sol", "Rock", "RockB"}
MORCEAU_MAX, VOLUME_MAX = 8.0, 130.0  # studs, studs cubes : au-delà, une boîte englobante mentirait
PLAT_MAX = 1.2  # studs de haut : dalles et sillons du jardin, boîte exacte même s'ils sont longs
COLLE, GONFLE = 0.3, 1.45  # deux boîtes voisines sont réunies si la réunion ne gonfle pas trop
RESTE_MIN = 0.0004  # part de la pièce : un morceau moins découvert que cela ne vaut pas une boîte


def famille(domaine, m):
    """[bâtiment, intérieurs et vantaux] dans l'ordre de fabrication."""
    tous = {x["nom"]: x for x in imp.manifeste(domaine)["modeles"]}
    noms = [m["nom"]]
    if not m.get("vantail_de"):
        noms += [x["nom"] for x in tous.values() if x.get("groupe") == m["nom"] and x["nom"].startswith(m["nom"] + "_")
                 and not x.get("vantail_de") and x["nom"] not in noms and not x.get("etat")]
        if m.get("interieur") in tous and m["interieur"] not in noms:
            noms.append(m["interieur"])
        for n in list(noms):
            for q in cv.portes(tous[n]):
                v = pathlib.Path(q.get("vantail") or "").stem
                if v in tous and v not in noms:
                    noms.append(v)
    return [tous[n] for n in noms]


def complements(domaine, m, boites, pieces, alea):
    """Boîtes ajoutées sur les petits morceaux découverts (chaînes d'angle, seuils, souches)."""
    neuves = []
    for k, t in cv.triangles(imp.CARTE / domaine / m["fichier"]).items():
        if k not in pieces:
            continue
        num = cv.morceaux(t)
        i, p, n, _ = cv.semer(t, cv.POINTS * 2, alea)
        nus = num[i[~(cv.couvert(p, n, boites) | (p[:, 1] < 0))]]
        for q, nb in zip(*np.unique(nus, return_counts=True)):
            s = t[num == q].reshape(-1, 3)
            a, b = s.min(0), s.max(0)
            v = float(np.prod(np.maximum(b - a, 0.1)))
            petit = (b - a).max() < MORCEAU_MAX and v < VOLUME_MAX
            if nb >= RESTE_MIN * len(p) and (petit or b[1] - a[1] < PLAT_MAX):
                neuves.append([a, b, v])
    encore = True
    while encore:
        encore = False
        for x in range(len(neuves)):
            for y in range(x + 1, len(neuves)):
                a = np.minimum(neuves[x][0], neuves[y][0])
                b = np.maximum(neuves[x][1], neuves[y][1])
                ecart = np.maximum(neuves[x][0], neuves[y][0]) - np.minimum(neuves[x][1], neuves[y][1])
                v = neuves[x][2] + neuves[y][2]
                if ecart.max() < COLLE and np.prod(b - a) < GONFLE * v:
                    neuves[x] = [a, b, v]
                    del neuves[y]
                    encore = True
                    break
            if encore:
                break
    return [((a + b) / 2, np.maximum(b - a, 0.1), np.eye(3), "bloc") for a, b, _ in neuves]


def libres(m):
    return cv.LIBRES | set(m.get("sans_collision") or [])


def solidite(domaine, m, voisines, ouvert):
    """({pièce: solidité}, boîtes ajoutées, lignes à relire). `voisines` : boîtes du bâtiment qui l'abrite."""
    alea, siennes, notes = np.random.default_rng(3), imp.boites(domaine, m), []
    boites = siennes + voisines
    r = cv.bilan(domaine, m, boites, alea)
    trous = {k for k, x in r.items() if x[0] > cv.PART_MAX and k not in libres(m)}
    neuves, murs = [], (trous & MURS) if ouvert and siennes else set()
    if murs:
        neuves = complements(domaine, m, boites, murs, alea)
        # Une boîte ajoutée ne doit jamais fermer une porte.
        volumes = [cv.volume_porte(domaine, q) for q in cv.portes(m) if q.get("pivot") and q.get("ouvrable", True)]
        neuves = [b for b in neuves if not any(cv.traverse(b, v) for v in volumes)]
        r = cv.bilan(domaine, m, boites + neuves, alea)
    etat = {}
    for k, x in r.items():
        if k in libres(m):
            etat[k] = "libre"
        elif x[0] <= cv.PART_MAX and siennes:
            etat[k] = "boites"
        elif k in murs or (ouvert and siennes and k in MURS):
            etat[k] = "boites"
            notes.append(f"{k} : {100 * x[0]:.1f} % sans boîte, vers {np.median(x[2], 0).round(1).tolist()}")
        else:
            etat[k] = "maillage"
    return etat, neuves, notes


def cadre(rot, centre):
    return [round(float(x), 4) for x in (*centre, *rot.reshape(-1))]


def fiche(domaine, m, etat, boites, interieurs):
    tout = imp.registre()
    cle = f"{domaine}/{m['fichier']}"
    sha, connu = imp.empreinte(imp.CARTE / cle), tout["fichiers"].get(cle, {})
    pieces, _ = imp.pieces_glb(imp.CARTE / domaine / m["fichier"])
    mat = imp.matieres(domaine, m)
    envers = tout["controles"].get(cle, {}).get("envers", [])
    if imp.lire_json(imp.CARTE / domaine / "manifeste.json").get("version") and "matieres" in m:
        envers = []  # lots d'Atelier relus face par face : la double face n'y sert plus
    if not boites and m.get("vantail_de"):
        bas = np.min([x["centre"] - x["taille"] / 2 for x in pieces.values()], 0)
        haut = np.max([x["centre"] + x["taille"] / 2 for x in pieces.values()], 0)
        boites = [((bas + haut) / 2, haut - bas, np.eye(3), "bloc")]
        etat = {k: "boites" for k in etat}
    portes = []
    for q in cv.portes(m):
        v = pathlib.Path(q.get("vantail") or "").stem
        if v and q.get("pivot"):
            ouvert = q.get("sens", 1) if isinstance(q.get("sens", 1), (int, float)) else 1
            portes.append({"nom": q.get("nom", "porte"), "vantail": v, "pivot": imp.versroblox(q["pivot"]).tolist(),
                           "lacet": q.get("rot_z", 0), "ouvert": ouvert * abs(q.get("angle_ouvert", 95)),
                           "ouvrable": bool(q.get("ouvrable", m.get("visitable", False)))})
    points = []
    for nom, p, a, portee, _ in imp.points(domaine, m):
        points.append({"nom": nom, "pos": [round(float(x), 3) for x in p], "lacet": math.degrees(a), "portee": portee})
    for x, pt in zip(m.get("lumieres", []), [q for q in points if q["nom"] == "lumiere"][-len(m.get("lumieres", [])) or None:]):
        if "couleur" in x:
            pt |= {"intensite": x["intensite"], "couleur": x["couleur"]}
    return {
        "nom": m["nom"], "id": connu["numero"] if connu.get("sha256") == sha else 0, "empreinte": sha[:12],
        "sol": m.get("niveau_sol", 0), "triangles": sum(x["triangles"] for x in pieces.values()),
        "genre": "vantail" if m.get("vantail_de") else "mobile" if m.get("type") == "piece_mobile" else "interieur" if interieurs is None else "batiment",
        # « nom:x,y,z:axe:tours par minute:angle de départ », axes et angles déjà en repère Roblox (Y et Z échangés).
        "mobiles": [f"{pathlib.Path(q['fichier']).stem}:{imp.liste(imp.versroblox(q['pivot']))}:"
                    + f"{ {'X': 'X', 'Y': 'Z', 'Z': 'Y'}[q['axe']] }:".replace(" ", "")
                    + f"{q.get('tours_minute', 4 * q.get('rapport', 1)):g}:{q.get('angle', 0):g}" for q in m.get("mobiles", [])],
        "interieurs": interieurs or [], "portes": portes, "points": points,
        "pieces": [{"nom": k, "centre": x["centre"].tolist(), "taille": x["taille"].tolist(), "couleur": list(mat[k][0]),
                    "matiere": mat[k][1], "variante": mat[k][2] or "", "solidite": etat.get(k, "maillage"),
                    "double": k in envers, "transparence": (m.get("transparence") or {}).get(k, -1)} for k, x in sorted(pieces.items())],
        "boites": [{"cadre": cadre(rot, c), "taille": [round(float(x), 3) for x in t], "rampe": genre == "rampe"}
                   for c, t, rot, genre in boites]}


def fondre(lot, cles):
    """Réunit les GLB pas encore en ligne en un seul fichier (pièces « modèle__pièce ») : un envoi au lieu de vingt."""
    tampon, sortie, dedans = bytearray(), {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}],
                                           "nodes": [], "meshes": [], "materials": [], "accessors": [],
                                           "bufferViews": []}, []
    for cle in cles:
        d = (imp.CARTE / cle).read_bytes()
        n = int.from_bytes(d[12:16], "little")
        g, corps = json.loads(d[20:20 + n]), d[28 + n:]
        base = {k: len(sortie[k]) for k in ("meshes", "materials", "accessors", "bufferViews")}
        tampon += b"\0" * (-len(tampon) % 4)
        for v in g["bufferViews"]:
            sortie["bufferViews"].append(v | {"buffer": 0, "byteOffset": v.get("byteOffset", 0) + len(tampon)})
        tampon += corps
        sortie["accessors"] += [a | {"bufferView": a["bufferView"] + base["bufferViews"]} for a in g["accessors"]]
        sortie["materials"] += [{k: v for k, v in x.items() if k in ("name", "pbrMetallicRoughness")}
                                for x in g.get("materials", [])]
        for x in sortie["materials"][base["materials"]:]:
            x["pbrMetallicRoughness"] = {k: v for k, v in x.get("pbrMetallicRoughness", {}).items() if "Texture" not in k}
        nom = pathlib.Path(cle).stem
        for nd in g["nodes"]:
            if "mesh" not in nd:
                continue
            prims = []
            for pr in g["meshes"][nd["mesh"]]["primitives"]:
                q = {"attributes": {k: v + base["accessors"] for k, v in pr["attributes"].items()}, "mode": pr.get("mode", 4)}
                if "indices" in pr:
                    q["indices"] = pr["indices"] + base["accessors"]
                if "material" in pr:
                    q["material"] = pr["material"] + base["materials"]
                prims.append(q)
            role = nd["name"].split("__")[-1]
            sortie["meshes"].append({"name": f"{nom}__{role}", "primitives": prims})
            sortie["nodes"].append({"name": f"{nom}__{role}", "mesh": len(sortie["meshes"]) - 1})
            sortie["scenes"][0]["nodes"].append(len(sortie["nodes"]) - 1)
        dedans.append(cle)
    tampon += b"\0" * (-len(tampon) % 4)
    sortie["buffers"] = [{"byteLength": len(tampon)}]
    if not sortie["materials"]:
        del sortie["materials"]
    t = json.dumps(sortie, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    entier = (b"glTF" + (2).to_bytes(4, "little") + (28 + len(t) + len(tampon)).to_bytes(4, "little")
              + len(t).to_bytes(4, "little") + b"JSON" + t + len(tampon).to_bytes(4, "little") + b"BIN\0" + bytes(tampon))
    p = SORTIE / f"{lot}_maillages.glb"
    p.write_bytes(entier)
    if len(entier) > imp.OCTETS_MAX:
        print(f"TROP LOURD : {len(entier) / 2**20:.1f} Mo, 20 au plus. Fais deux lots.")
    imp.ecrire(SORTIE / f"{lot}_maillages.json", json.dumps({c: imp.empreinte(imp.CARTE / c) for c in dedans}, indent=1))
    return p, len(entier)


def noter_maillages(lot, numero):
    """Un numéro pour tous les GLB fondus du lot. Refusé si un fichier a changé depuis."""
    r = imp.registre()
    for cle, sha in imp.lire_json(SORTIE / f"{lot}_maillages.json").items():
        if imp.empreinte(imp.CARTE / cle) != sha:
            sys.exit(f"{cle} a changé depuis « preparer » : recommence le lot")
        r["fichiers"][cle] = {"sha256": sha, "numero": int(numero), "fondu": lot}
    imp.garder(r)


def preparer(lot, cles):
    fiches, manque, vus = [], [], set()
    for domaine, m in imp.modeles(cles):
        if m.get("vantail_de") or m.get("type") == "piece_mobile":
            continue
        groupe = famille(domaine, m)
        pts = m.get("points")
        if isinstance(pts, dict) and "moyeu_ailes" in pts and not m.get("mobiles"):
            # Ancien format (moulin du Val d'Aube) : les ailes tournent au moyeu, elles ne sont pas un intérieur.
            m["mobiles"] = [{"fichier": f"{m['nom']}_ailes.glb", "pivot": pts["moyeu_ailes"], "axe": "Y",
                             "tours_minute": 4}]
        tournants = {pathlib.Path(q["fichier"]).stem for q in m.get("mobiles", [])}
        for x in groupe[1:]:
            if x["nom"] in tournants:  # on ne se cogne pas aux ailes
                x["sans_collision"] = list(x.get("couleurs_defaut") or x.get("matieres") or x.get("pieces") or [])
        dedans = [x for x in groupe[1:] if not x.get("vantail_de") and x.get("type") != "piece_mobile"
                  and x["nom"] not in tournants]
        ouvert = bool(m.get("visitable") or dedans or any(q.get("ouvrable") for q in cv.portes(m)))
        abri = []
        for x in groupe:
            if x["nom"] in vus:
                continue
            vus.add(x["nom"])
            etat, neuves, notes = solidite(domaine, x, [] if x is m else abri,
                                          ouvert and (x is m or bool(cv.portes(x))))
            siennes = imp.boites(domaine, x) + neuves
            if x is m:
                abri = siennes
            f = fiche(domaine, x, etat, siennes, [y["nom"] for y in dedans] if x is m else None)
            fiches.append(f)
            if not f["id"]:
                manque.append(f"{domaine}/{x['fichier']}")
            print(f"{x['nom']} : {f['genre']}, {len(siennes)} boîtes (+{len(neuves)}), "
                  + ", ".join(f"{k} {v}" for k, v in etat.items() if v == "maillage")
                  + "".join("\n     À RELIRE " + n for n in notes))
    SORTIE.mkdir(parents=True, exist_ok=True)
    imp.ecrire(SORTIE / f"{lot}.json", json.dumps(fiches, ensure_ascii=False))
    if manque:
        p, poids = fondre(lot, dict.fromkeys(manque))
        print(f"À ENVOYER D'ABORD : {p} ({poids / 2**20:.1f} Mo, {len(set(manque))} GLB réunis), puis : lots_village.py "
              f"noter {lot}_maillages <numéro>, et relancer preparer")
        return 1
    subprocess.run(["lune", "run", str(imp.RACINE / "tools/carte/ecrire_lot.luau"), str(SORTIE / f"{lot}.json"),
                    str(SORTIE / f"{lot}.rbxm")], check=True)
    print(f"{SORTIE / lot}.rbxm : {(SORTIE / f'{lot}.rbxm').stat().st_size // 1024} Ko, {len(fiches)} modèles. À envoyer "
          "(POST /assets/v1/assets, assetType Model), puis : lots_village.py noter")
    return 0


def main():
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    if len(sys.argv) > 3 and sys.argv[1] == "preparer":
        return preparer(sys.argv[2], sys.argv[3:])
    if len(sys.argv) == 4 and sys.argv[1] == "noter":
        if sys.argv[2].endswith("_maillages"):
            noter_maillages(sys.argv[2].removesuffix("_maillages"), sys.argv[3])
        r = imp.lire_json(LOTS, {})
        r[sys.argv[2]] = int(sys.argv[3])
        imp.ecrire(LOTS, json.dumps(r, indent=1, sort_keys=True) + "\n")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
