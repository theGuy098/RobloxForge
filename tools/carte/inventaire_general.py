"""Inventaire de tous les modèles 3D de décor et de leur intégration dans la place.

    python tools/carte/inventaire_general.py        -> docs/chantiers/inventaire_decor.json (+ résumé à l'écran)

Hors périmètre : monstres, personnages, PNJ, faune, armes, armures, objets, effets (autre inventaire).
Preuve de pose : .claude/place_modeles_2026-12-28.txt (relevé de la place). Lecture seule partout ailleurs.

États, dans l'ordre de priorité : POSÉ (nom sous Workspace.Carte), EN BIBLIOTHÈQUE (ServerStorage / ReplicatedStorage),
PRÊT (lot, poseur ou envoi écrit), PLANIFIÉ (cité par un plan ou des données), REMPLACÉ, ÉCARTÉ (qualité), OUBLIÉ.
"""
import collections
import hashlib
import json
import os
import pathlib
import re
import struct
import sys

RACINE = pathlib.Path(__file__).resolve().parents[2]
EXPORT = RACINE / "art/export"
CARTE = EXPORT / "carte"
RELEVE = RACINE / ".claude/place_modeles_2026-12-28.txt"
SORTIE = RACINE / "docs/chantiers/inventaire_decor.json"
EXTENSIONS = {".glb", ".gltf", ".fbx", ".obj", ".rbxm", ".rbxmx"}
ETATS = ("POSÉ", "EN BIBLIOTHÈQUE", "PRÊT", "PLANIFIÉ", "OUBLIÉ", "REMPLACÉ", "ÉCARTÉ")
# Dossiers de modèles qui ne sont pas du décor (ou pas des modèles : dérivés d'envoi).
HORS = ("art/armor", "art/vfx", "art/audio", "art/export/armes", "art/export/bestiaire", "art/export/monstres",
        "art/export/pnj", "art/export/faune", "art/export/rigs", "art/export/envoi", "art/export/carte_lots",
        "art/export/carte_lods", "art/export/ouverture", "nouveautés à intégrer/materiaux",
        "nouveautés à intégrer/consommables")
ELAGUES = {".git", "node_modules", ".claude", "backups", "DevPackages", "ServerPackages", "tools_tmp_"}

# domaine -> endroit prévu (REFONTE_CARTE, TERRITOIRES, DEMANDES_3D)
ENDROIT = {
    "val_daube_village": "Val d'Aube (-250, 7150)", "val_daube_maisons_b": "Val d'Aube", "val_daube_maisons_c": "Val d'Aube",
    "val_daube_champs": "champs du Val d'Aube", "val_daube_nature": "Val d'Aube (Colosse, rivière)",
    "val_daube_route": "routes du Val d'Aube", "brechemoulin": "Brèchemoulin (-2950, 5050)",
    "cote_port": "Port-de-Mareval et Anse-aux-Mouettes", "cote_derives": "Port-de-Mareval", "mareval_ville": "Port-de-Mareval (-27450, 1000)",
    "navires": "Port-de-Mareval, Croquevase", "cotes": "Côte des Brisants", "ouvrages": "Mareval, Croquevase, Selvent",
    "aureval_portes": "Auréval, enceinte", "hautepine": "Hautépine (-1000, -10750)", "croquevase": "Croquevase (17250, 16600)",
    "selvent": "Selvent (-15000, 11750)", "cantelame": "Cantelame (-1500, 20300)", "feuillancre": "Feuillancre (24700, -8250)",
    "dernier_feu": "Dernier-Feu (-9650, -9150)", "couronne_confins": "Vigile-sur-Neige (5850, -21900), Montée",
    "braise_cruxmont": "Brasillon, Cruxmont, Porte de Braise", "reperes_villes": "Selvent (mât), Auréval (halle)",
    "reperes_a": "repères des régions", "reperes_b": "repères des régions", "ponts_route": "les 18 routes",
    "mobilier_ville": "villes et bords des 18 routes", "mobilier": "villes et routes", "ruines_champs": "Cimetière des Nefs, Dix Mille Lances, Champ des Géants",
    "ruines_bataille": "Confins Brisés, Steppes", "rochers_regions": "reliefs et bords de route, 10 régions", "rochers": "reliefs, Val d'Aube",
    "coniferes": "Hautépine, Vigile, Montée", "arbres_cote_givre": "Côte des Brisants, Couronne Blanche", "arbres_regions": "Steppes, Mer de Sable, Verte Démesure, Fanges, Braise, Confins",
    "arbres_villes": "Hautépine, Croquevase", "arbres_a": "Marches Sylvestres, Basses-Fanges", "arbres_b": "Couronne Blanche, Confins",
    "arbres_c": "Fanges, Verte Démesure", "arbres_d": "Marches Sylvestres", "buissons_pre": "près, lisières et chemins de toutes régions",
    "buissons_a": "Marches Sylvestres, Val d'Aube", "buissons_b": "toutes régions", "buissons_c": "Val d'Aube, Marches",
    "plantes_pre": "prés du Val d'Aube", "vegetation": "Val d'Aube, puis forêts du continent", "tropical": "Verte Démesure",
    "aride": "Mer de Sable", "steppe_desert": "Steppes d'Ocre, Mer de Sable", "glace_cristaux": "Couronne Blanche", "volcan": "Terres de Braise",
    "terres_corrompues": "Confins Brisés", "souterrain": "donjons et grottes", "ciel": "Confins, îles flottantes", "fantastique": "Basses-Fanges, Confins",
    "archi_a": "anciens villages modulaires", "archi_b": "anciens villages modulaires",
    "bibliotheque": "Grande Bibliothèque (700, -2840)", "tour_guilde": "Tour de la Guilde (-3800, -5400)", "cathedrale": "Cathédrale (9500, -16500)",
    "temple_colosse": "Temple-Colosse (Verte Démesure)", "archives_ensablees": "Archives Ensablées (Mer de Sable)",
}
# Anciennes séries : ce qui les remplace (docs/chantiers/DEMANDES_3D.md lignes 19 à 32).
REMPLACE_PAR = {
    "archi_b": [("fanges_", "carte/croquevase"), ("steppes_", "carte/selvent"), ("sable_", "carte/cantelame"), ("verte_", "carte/feuillancre"), ("", "villes de carte/")],
    "archi_a": [("sylvestres_", "carte/hautepine"), ("brisants_", "carte/mareval_ville"), ("couronne_", "carte/couronne_confins"), ("", "villes de carte/")],
    "mobilier": [("pont_", "carte/ponts_route"), ("", "carte/mobilier_ville")],
    "rochers": [("", "carte/rochers_regions")],
    "ruines_bataille": [("", "carte/ruines_champs")],
    "cotes": [("", "carte/cote_port, navires, ruines_champs")],
    "buissons_a": [("", "carte/buissons_pre")], "buissons_b": [("", "carte/buissons_pre")], "buissons_c": [("", "carte/buissons_pre")],
    "arbres_b": [("", "carte/coniferes, arbres_cote_givre")], "arbres_c": [("", "carte/arbres_regions")],
    "arbres_a": [("", "vegetation (petites feuilles), coniferes, arbres_villes")], "arbres_d": [("", "vegetation (petites feuilles), coniferes")],
}
# Fichiers d'avant la refonte : (motif sur le chemin, état, raison)
ANCIENS = [
    (r"^art/export/Arbre_", "ÉCARTÉ", "arbres en boules de feuillage (INVENTAIRE_MODELES, classe C) ; remplacés par art/export/vegetation"),
    (r"^art/export/arbres/", "ÉCARTÉ", "classe C ; remplacés par art/export/vegetation"),
    (r"^art/export/premium/(arbres|nature)_premium/", "ÉCARTÉ", "essais classe C ; remplacés par vegetation et rochers_regions"),
    (r"^art/export/premium/maisons_moulin/", "REMPLACÉ", "carte/val_daube_village et carte/brechemoulin"),
    (r"^art/export/premium/mobilier_premium/", "REMPLACÉ", "carte/mobilier_ville (DEMANDES_3D ligne 32)"),
    (r"^art/export/premium/villes/(t|t3|village_pilotes)\.glb", "ÉCARTÉ", "essais"),
    (r"^art/export/premium/villes/(village|campagne)", "REMPLACÉ", "villes de carte/ (ancien monde)"),
    (r"^art/export/decors/", "REMPLACÉ", "décors de l'ancien monde : carte/mobilier_ville, rochers_regions, ruines_champs"),
    (r"^art/export/[^/]+\.glb$", "REMPLACÉ", "ville de l'ancien monde : carte/ et premium/villes"),
]


def rel(p):
    return p.relative_to(RACINE).as_posix()


def entete_glb(p):
    with open(p, "rb") as f:
        tete = f.read(20)
        if len(tete) < 20 or tete[:4] != b"glTF":
            return {}
        return json.loads(f.read(struct.unpack("<I", tete[12:16])[0]))


def mesures_glb(p):
    """(triangles, a des images, a des matières, noms des nœuds)"""
    g = entete_glb(p) if p.suffix.lower() == ".glb" and p.is_file() else {}
    acc, tri = g.get("accessors", []), 0
    for m in g.get("meshes", []):
        for q in m.get("primitives", []):
            i = q.get("indices", q.get("attributes", {}).get("POSITION"))
            if i is not None and q.get("mode", 4) == 4:
                tri += acc[i]["count"] // 3
    return tri or None, bool(g.get("images")), bool(g.get("materials")), [n.get("name", "") for n in g.get("nodes", [])]


def tri_manifeste(m):
    t = m.get("triangles")
    if isinstance(t, (int, float)):
        return int(t)
    if isinstance(t, dict):
        t = t.get("total", t.get("proche", t))
        if isinstance(t, dict):
            t = t.get("total", sum(v for v in t.values() if isinstance(v, int)))
        return t if isinstance(t, int) else None
    return None


def fichiers_modeles():
    for d, sous, noms in os.walk(RACINE):
        sous[:] = [s for s in sous if s not in ELAGUES]
        for n in noms:
            if os.path.splitext(n)[1].lower() in EXTENSIONS:
                yield pathlib.Path(d, n)


def modele(nom, domaine, fichier, **plus):
    return {"nom": nom, "domaine": domaine, "fichier": fichier, "triangles": None, "textures_ou_matieres": False,
            "collisions": False, "version_lointaine": False, "annexes": 0, "doublon_de": None, "utilise_par": [],
            "etat": None, "preuve": "", "endroit": ENDROIT.get(domaine, ""), **plus}


def modeles_de_carte(vus):
    for dossier in sorted(d for d in CARTE.iterdir() if (d / "manifeste.json").is_file()):
        man = json.loads((dossier / "manifeste.json").read_text(encoding="utf-8"))
        tous = {m["nom"]: m for m in man["modeles"]}
        annexes = {}
        for nom, m in tous.items():
            parent = m.get("vantail_de")
            if not parent:
                parent = next((p for p in (re.sub(r"_(interieur|porte)(_\w+)?$", "", nom), m.get("groupe")) if p in tous and p != nom
                               and re.search(r"_(interieur|porte)(_|$)", nom)), None)
            if parent in tous:
                annexes[nom] = parent
        for nom, m in tous.items():
            p = dossier / (m.get("fichier") or nom + ".glb")
            vus.add(p)
            lointains = list(dossier.glob(p.stem + "_LOD*.glb")) + list(dossier.glob(p.stem + "_loin*.glb"))
            vus.update(lointains)
            if nom in annexes:
                continue
            tri, images, matieres, _ = mesures_glb(p)
            yield modele(nom, dossier.name, rel(p), triangles=tri_manifeste(m) or tri,
                         textures_ou_matieres=bool(images or matieres or man.get("textures") or man.get("textures_source")
                                                   or man.get("variante") or man.get("couleurs") or m.get("couleurs_defaut")),
                         collisions=bool(m.get("collisions") or m.get("boites") or (man.get("collisions") and m.get("collisions") != [])),
                         version_lointaine=bool(lointains or m.get("lods") or m.get("lod_fichier")),
                         annexes=sum(1 for v in annexes.values() if v == nom),
                         fichier_present=p.is_file())


def autres_modeles(vus, connus, livraison):
    """connus : {domaine: {nom: modèle de manifeste}} ; livraison reçoit les copies de assets_src (pas des modèles de plus)."""
    geants = collections.defaultdict(list)
    for p in sorted(fichiers_modeles()):
        chemin = rel(p)
        if p in vus or chemin.startswith(HORS) or re.search(r"_(LOD\d|loin)(_\d)?\.", p.name) and "batiments/" not in chemin:
            continue
        if chemin.startswith("assets_src/") and not re.search(r"/(carte|decors|arbres)/", chemin):
            continue  # personnages, armes, armures, monstres
        if chemin.startswith("assets_src/"):
            livraison.append(p)
            continue
        if re.search(r"_LOD\d\.", p.name):
            continue
        tri, images, matieres, noeuds = mesures_glb(p)
        if chemin.startswith("art/export/vegetation/arbres_lot"):
            for nom in sorted({m[1] for n in noeuds if (m := re.fullmatch(r"(\w+?_\w)_moyen", n))}):
                yield modele(nom, "vegetation", chemin, textures_ou_matieres=True, version_lointaine=f"{nom}_loin" in noeuds,
                             collisions=True)
            continue
        if "nouveautés à intégrer/batiments/" in chemin:
            geants[p.parent.name].append((p, tri, matieres or images))
            continue
        if p.parent.parent == CARTE:  # hors manifeste : porte, intérieur ou accessoire d'un modèle, sinon pièce isolée
            parents = [n for n in connus.get(p.parent.name, {}) if p.stem.startswith(n + "_")]
            if parents:
                connus[p.parent.name][max(parents, key=len)]["annexes"] += 1
                continue
            domaine = p.parent.name
        elif chemin.startswith("art/export/"):
            domaine = p.parent.relative_to(EXPORT).as_posix()
            domaine = "racine_export" if domaine == "." else domaine
        else:
            domaine = p.parent.as_posix().replace(RACINE.as_posix() + "/", "")
        yield modele(p.stem, domaine, chemin, triangles=tri, textures_ou_matieres=images or matieres,
                     version_lointaine=bool(list(p.parent.glob(p.stem + "_loin*"))), noeuds=noeuds,
                     endroit=ENDROIT.get(domaine, ""))
    for domaine, fichiers in geants.items():  # un bâtiment géant = ses kits réunis, plus sa version lointaine
        for suffixe, lot in (("", [f for f in fichiers if "_loin" not in f[0].name and f[0].suffix == ".glb"]),
                             ("_loin", [f for f in fichiers if f[0].stem == domaine + "_loin"])):
            if lot:
                yield modele(domaine + suffixe, domaine, rel(lot[0][0].parent) + (f"/{lot[0][0].name}" if suffixe else ""),
                             triangles=sum(f[1] or 0 for f in lot) or None, textures_ou_matieres=any(f[2] for f in lot),
                             version_lointaine=any("_loin" in f[0].name for f in fichiers), annexes=len(lot) - 1)


def doublons(modeles):
    """Fichier identique ailleurs (même taille puis même empreinte) : la copie de art/export/carte fait foi."""
    par_taille = collections.defaultdict(list)
    for m in modeles:
        p = RACINE / m["fichier"]
        if p.is_file():
            par_taille[p.stat().st_size].append(m)
    for groupe in par_taille.values():
        if len({m["fichier"] for m in groupe}) < 2:
            continue
        vus = {}
        for m in sorted(groupe, key=lambda m: (m["fichier"].startswith("assets_src/"), m["fichier"])):
            h = hashlib.sha256((RACINE / m["fichier"]).read_bytes()).hexdigest()
            if vus.setdefault(h, m["fichier"]) != m["fichier"]:
                m["doublon_de"] = vus[h]


def releve():
    """{chemin Studio: {nom sans position: nombre}}"""
    r = collections.defaultdict(collections.Counter)
    for ligne in RELEVE.read_text(encoding="utf-8").splitlines():
        mots = ligne.split()
        if len(mots) < 3 or mots[0] != "INV" or mots[1] in ("workspace", "maillage", "maillages"):
            continue
        for paire in mots[2:]:
            nom, _, n = paire.rpartition("=")
            if n.isdigit():
                r[mots[1]][re.sub(r"(_-?\d+){2}$", "", nom)] += int(n)
    return r


# Où chercher chaque domaine dans la place (les noms se répètent d'une ville à l'autre).
POSE_DANS = {
    "Carte.ValDAube.": r"val_daube_|vegetation$|buissons_[abc]$|rochers$",
    "Carte.Cote.Mareval.": r"cote_port$|cote_derives$|mareval_ville$|mobilier_ville$|navires$|ouvrages$",
}
BIBLIOTHEQUES = {
    "SS.ModelesVillage": r"val_daube_",
    "SS.ModelesCote": r"cote_port$|cote_derives$|mareval_ville$",
}


def sources_de_citation():
    """[(genre, chemin, mots)] : genre PRÊT (lot, poseur, envoi) ou PLANIFIÉ (plan, données)."""
    s = []

    def ajoute(genre, motif):
        for p in RACINE.glob(motif):
            if p.is_file() and not re.search(
                    r"inventaire|INVENTAIRE|manifeste|CarteCouleurs|CarteModelIds|PalettesArbres|audit_rendu|installer_premium|AmbientParticlesData|NightLights|planche|__pycache__|\.pyc$", rel(p)):
                texte = p.read_text(encoding="utf-8", errors="ignore")
                s.append((genre, rel(p), set(re.findall(r"[\w/]+", texte)) | set(re.findall(r"\w+", texte))))

    for motif in ("art/export/envoi/pose/*.json", "art/export/envoi/cote/*_plan.json", "art/export/envoi/nord/*_plan.json",
                  "art/export/envoi/braise/*_plan.json", "art/export/envoi/aureval/plan_*.json", "src/shared/data/carte/ModelesCarte.lua"):
        ajoute("PRÊT", motif)
    for motif in ("art/export/envoi/sylve/*_plan.json", "docs/plans_villes/*/plan.json", "docs/refonte/donnees/*.json",
                  "tools/carte/**/*.py", "tools/studio/**/*.luau", "tools/plans_villes/**/*.py", "src/**/*.lua"):
        ajoute("PLANIFIÉ", motif)
    return s


def notes():
    p = RACINE / "docs/refonte/INVENTAIRE_MODELES.json"
    return {m["chemin"]: m for m in json.loads(p.read_text(encoding="utf-8"))["modeles"]} if p.is_file() else {}


def classer(m, pose, sources, note, ambigus):
    nom, dom, chemin = m["nom"], m["domaine"], m["fichier"]
    n = note.get(chemin)
    m["note"] = n["note"] if n else None
    geant = chemin.startswith("nouveautés")
    for genre, src, mots in sources:
        # un nom porté par deux domaines ne vaut citation que si la source nomme aussi le domaine
        seul = nom in mots and (nom not in ambigus or dom in mots)
        if f"{dom}/{nom}" in mots or (seul and "_" in nom) or (geant and nom == dom and nom in mots):
            m["utilise_par"].append(src)
    ancien = next(((e, r) for motif, e, r in ANCIENS if re.search(motif, chemin)), None)
    if dom == "val_daube_village" and nom.startswith("moulin_brechemoulin"):
        return "REMPLACÉ", "carte/brechemoulin/grand_moulin"
    if nom == "herbe" and dom == "vegetation":
        return "REMPLACÉ", "carte/plantes_pre"
    if m["doublon_de"]:
        return "REMPLACÉ", "copie identique de " + m["doublon_de"]
    for prefixe, motif in POSE_DANS.items():
        if re.match(motif, dom):
            total = sum(c[nom] for ch, c in pose.items() if ch.startswith(prefixe))
            if total:
                return "POSÉ", f"{total} dans Workspace.{prefixe.rstrip('.')}"
    for biblio, motif in BIBLIOTHEQUES.items():
        if re.match(motif, dom) and pose.get(biblio, {}).get(nom):
            return "EN BIBLIOTHÈQUE", biblio
    if re.match(r"buissons_[abc]$|rochers$", dom) and pose.get("SS.ArbresPetitesFeuilles", {}).get("buissons"):
        if re.match(r"Buisson|rocher_|dalles_empilees", nom):
            return "EN BIBLIOTHÈQUE", "SS.ArbresPetitesFeuilles.buissons (lots chargés par planter_zone.luau ; contenu déduit)"
    if re.match(r"art/export/premium/villes/ville_0\d\.glb", chemin) and pose.get("SS.ModelesAureval"):
        return "EN BIBLIOTHÈQUE", "SS.ModelesAureval (ville_001…), envois notés dans tools/carte/villes/aureval_envois.json"
    if ancien:
        return ancien
    prets = [s for g, s, mots in sources if g == "PRÊT" and s in m["utilise_par"] and not geant]
    if prets:
        return "PRÊT", ", ".join(prets[:3])
    if m["utilise_par"]:
        return "PLANIFIÉ", ", ".join(m["utilise_par"][:3])
    if m["note"] is not None and m["note"] <= 5.5:
        return "ÉCARTÉ", f"note {m['note']} dans INVENTAIRE_MODELES (classe C)"
    for prefixe, par in REMPLACE_PAR.get(dom, []):
        if nom.startswith(prefixe):
            return "REMPLACÉ", par
    return "OUBLIÉ", "cité par aucun plan, lot, script ni donnée"


# Jugement des OUBLIÉS : planches de art/preview/carte ouvertes le 28/12 (verdict, planche) ; None = image non vue.
PLANCHES = {d: d for d in ("coniferes", "arbres_cote_givre", "arbres_regions", "buissons_pre", "plantes_pre", "ponts_route",
                           "mobilier_ville", "rochers_regions", "ruines_champs", "reperes_villes", "ouvrages")}
PLANCHES.update({"aureval_portes": "aureval_portes_sud", "brechemoulin": "brechemoulin_services"})
A_REPRENDRE = {"tropical": "tropical", "volcan": "volcan", "glace_cristaux": "glace_cristaux", "aride": "aride",
               "fantastique": None, "terres_corrompues": None, "reperes_a": None}
VARIANTES = r"refondue|eteinte|reparee|main_ouverte|pont_casse_"


def juger(m):
    dom, note = m["domaine"], m["note"]
    vue = PLANCHES.get(dom) or A_REPRENDRE.get(dom)
    m["image_vue"] = f"art/preview/carte/{vue}.png" if vue else "non vu"
    if dom in A_REPRENDRE or (note is not None and note < 8):
        return "à reprendre par Atelier"
    if re.search(VARIANTES, m["nom"]):
        return "à intégrer avec sa quête (variante d'état)"
    return "à intégrer"


def main():
    vus = set()
    modeles = list(modeles_de_carte(vus))
    connus = collections.defaultdict(dict)
    for m in modeles:
        connus[m["domaine"]][m["nom"]] = m
    livraison = []
    modeles += list(autres_modeles(vus, connus, livraison))
    empreintes = {hashlib.sha256((RACINE / m["fichier"]).read_bytes()).digest()
                  for m in modeles if (RACINE / m["fichier"]).is_file()}
    identiques = sum(hashlib.sha256(p.read_bytes()).digest() in empreintes for p in livraison)
    doublons(modeles)
    pose, sources, note = releve(), sources_de_citation(), notes()
    ambigus = {n for n, c in collections.Counter(m["nom"] for m in modeles if "/carte/" in m["fichier"]).items() if c > 1}
    for m in modeles:
        m["etat"], m["preuve"] = classer(m, pose, sources, note, ambigus)
        m["utilise_par"] = m["utilise_par"][:6]
        m.pop("noeuds", None)
        if m["etat"] == "OUBLIÉ":
            m["verdict"] = juger(m)
    # noms posés qu'aucun modèle n'explique : un trou de l'inventaire
    connus = {m["nom"] for m in modeles}
    inconnus = sorted({k for ch, c in pose.items() if ch.startswith("Carte.") for k in c} - connus)
    etats = collections.defaultdict(collections.Counter)
    for m in modeles:
        etats[m["domaine"]][m["etat"]] += 1
    total = collections.Counter(m["etat"] for m in modeles)
    SORTIE.write_text(json.dumps({"genere_par": "tools/carte/inventaire_general.py", "releve": rel(RELEVE), "nombre": len(modeles),
                                  "etats": {e: total[e] for e in ETATS}, "domaines": {d: dict(c) for d, c in sorted(etats.items())},
                                  "poses_sans_fichier": inconnus,
                                  "manifeste_sans_fichier": [m["fichier"] for m in modeles if m.get("fichier_present") is False],
                                  "assets_src": {"fichiers_decor": len(livraison), "identiques_a_art_export": identiques}, "modeles": modeles}, ensure_ascii=False, indent=1),
                      encoding="utf-8", newline="\n")
    print(len(modeles), dict(total))
    print("posés sans fichier :", inconnus, "| assets_src :", len(livraison), identiques)
    print(collections.Counter(m["verdict"] for m in modeles if "verdict" in m))
    print(f"{'domaine':28}" + "".join(f"{e[:8]:>10}" for e in ETATS))
    for d, c in sorted(etats.items()):
        print(f"{d[:28]:28}" + "".join(f"{c[e]:>10}" for e in ETATS))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
