"""Inventaire de tous les modèles, sons, textures et animations du dépôt et de ses branches.

    python tools/carte/inventaire.py            -> docs/refonte/INVENTAIRE_MODELES.json (+ résumé à l'écran)

Rejouable, lecture seule : `git ls-tree` sur les branches distantes, aucun checkout, aucune écriture hors du JSON.
La qualité (note sur 10) ne se calcule pas : elle vient de la table QUALITE plus bas, remplie en regardant les
planches d'aperçu. Pour changer une note, modifier la table et rejouer.
"""
import collections
import fnmatch
import io
import json
import pathlib
import re
import subprocess
import sys

RACINE = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import glbinfo  # noqa: E402

SORTIE = RACINE / "docs/refonte/INVENTAIRE_MODELES.json"
BRANCHES = ["origin/main", "origin/phase-0/setup", "origin/studio", "origin/claude/gifted-faraday-yd9n2b"]
EXT_MODELE = {".glb", ".gltf", ".fbx", ".rbxm", ".rbxmx", ".obj", ".blend"}
EXT_SON = {".wav", ".ogg", ".mp3"}
IGNORER = ("backups/", "tools_tmp_/", ".claude/", "DevPackages/", "ServerPackages/", "C--Users")

# ----------------------------------------------------------------------------------------------- régions
REGIONS = {
    "val_d_aube": "Val d'Aube", "marches_sylvestres": "Marches Sylvestres", "cote_des_brisants": "Côte des Brisants",
    "steppes_d_ocre": "Steppes d'Ocre", "mer_de_sable": "Mer de Sable", "basses_fanges": "Basses-Fanges",
    "terres_de_braise": "Terres de Braise", "couronne_blanche": "Couronne Blanche", "verte_demesure": "Verte Démesure",
    "confins_brises": "Confins Brisés", "toutes": "toutes régions",
}
BIOME_REGION = {
    "prairie_vallonnee": "val_d_aube", "bocage_agricole": "val_d_aube", "vallee_fluviale": "val_d_aube",
    "falaises_calcaires": "val_d_aube", "capitale": "val_d_aube", "lande_bruyere": "val_d_aube",
    "foret_feuillus": "marches_sylvestres", "foret_coniferes": "marches_sylvestres", "marches_sylvestres": "marches_sylvestres",
    "bois_feerique": "marches_sylvestres", "foret_nuages": "marches_sylvestres",
    "cote_rocheuse": "cote_des_brisants", "fjords": "cote_des_brisants", "plages_dunes_cotieres": "cote_des_brisants",
    "recifs": "cote_des_brisants", "archipel_tropical": "cote_des_brisants",
    "steppe": "steppes_d_ocre", "savane": "steppes_d_ocre", "canyons_mesas": "steppes_d_ocre",
    "desert_rocheux": "mer_de_sable", "desert_dunes": "mer_de_sable", "oasis": "mer_de_sable", "salines": "mer_de_sable",
    "marais_tempere": "basses_fanges", "mangrove": "basses_fanges",
    "volcan_actif": "terres_de_braise", "plaine_cendres": "terres_de_braise", "champs_geothermiques": "terres_de_braise",
    "taiga": "couronne_blanche", "toundra": "couronne_blanche", "glacier": "couronne_blanche", "foret_givree": "couronne_blanche",
    "hauts_pics_enneiges": "couronne_blanche", "lacs_altitude": "couronne_blanche",
    "jungle": "verte_demesure", "foret_bambous": "verte_demesure", "foret_champignons": "verte_demesure",
    "terres_corrompues": "confins_brises", "champ_bataille_ancien": "confins_brises", "foret_petrifiee": "confins_brises",
    "grottes_cristallines": "confins_brises", "iles_flottantes": "confins_brises", "gouffres_profonds": "confins_brises",
    "plateau_foudroye": "confins_brises",
}
# domaine -> (région, ville ou lieu ou None)
DOMAINE_REGION = {
    "val_daube_village": ("val_d_aube", "Val d'Aube"), "val_daube_maisons_b": ("val_d_aube", "Val d'Aube"),
    "val_daube_maisons_c": ("val_d_aube", "Val d'Aube"), "val_daube_champs": ("val_d_aube", "Val d'Aube"),
    "val_daube_nature": ("val_d_aube", "Val d'Aube"), "val_daube_route": ("val_d_aube", "Val d'Aube"),
    "brechemoulin": ("val_d_aube", "Brèchemoulin"), "hautepine": ("marches_sylvestres", "Hautépine"),
    "cote_port": ("cote_des_brisants", "Port-de-Mareval / Anse-aux-Mouettes"),
    "cote_derives": ("cote_des_brisants", "Port-de-Mareval"), "cotes": ("cote_des_brisants", None),
    "couronne_confins": ("couronne_blanche", "Vigile-sur-Neige"), "glace_cristaux": ("couronne_blanche", None),
    "braise_cruxmont": ("terres_de_braise", "Brasillon / Cruxmont"), "volcan": ("terres_de_braise", None),
    "aride": ("mer_de_sable", None), "steppe_desert": ("steppes_d_ocre", None),
    "tropical": ("verte_demesure", None), "terres_corrompues": ("confins_brises", None),
    "ruines_bataille": ("confins_brises", None), "souterrain": ("confins_brises", None),
    "fantastique": ("confins_brises", None), "ciel": ("confins_brises", None),
    "archi_a": ("val_d_aube", "Auréval"), "archi_b": ("val_d_aube", "Auréval"),
    "mobilier": ("toutes", "villes"), "reperes_a": ("toutes", None), "reperes_b": ("toutes", None),
    "rochers": ("toutes", None),
}

# ----------------------------------------------------------------------------------------------- familles
MOTS_FAMILLE = [
    ("pont", r"(^|_)(pont|passerelle|viaduc)(_|$)"),
    ("port", r"(quai|cale|chantier_naval|grue|semaphore|capitainerie|chaine_|barque|caisses|phare|ponton|mole)"),
    ("interieur", r"(interieur|_salle$|_etage$|atelier$|chambre$)"),
    ("porte", r"(_porte(_|$)|porte_braise|vantail)"),
    ("monstre", r"(monstre)"),
    ("arbre", r"(^|_)(arbre|chene|erable|frene|orme|hetre|bouleau|saule|peuplier|cypres|sapin|epicea|cedre|pin|acacia|dattier|palmier|baobab|ceiba|banian|palétuvier|paletuvier|mangrove|bambou|marronnier|noyer|aulne|charme|pommier|cerisier|chataignier|tilleul|if|mélèze|meleze)(_|\d|$)"),
    ("buisson", r"(buisson|arbuste|noisetier|eglantier|houx|bruyere|genet|ronce|sureau|lilas|lavande|haie)"),
    ("plante", r"(cactus|herbe|fleur|nenuphar|champignon|fougere|liane|lierre|corail|algue|roseau|joncs|mousse|touffe|agave|epineux|vigne|parcelle|tapis)"),
    ("rocher", r"(rocher|roche|roc_|pierre|falaise|arche|cristal|stalag|dune|bloc|menhir|eboulis|galet)"),
    ("ruine", r"(ruine|epave|decombres|effondr|squelette|colonne|vestige)"),
    ("grand_repere", r"(colosse|tour_|cathedrale|obelisque|pyramide|volcan|monolithe|statue|temple|arche_|grande_)"),
    ("batiment", r"(maison|auberge|forge|halle|moulin|ferme|boutique|eglise|chapelle|cabane|hutte|yourte|tente|entrepot|fumoir|scierie|pavillon|manoir|chateau|donjon|rempart|muraille|porte_ville|immeuble|cathedrale|hotel|atelier)"),
    ("mobilier", r"(banc|table|etal|tonneau|caisse|coffre|lanterne|puits|cloture|muret|brouette|chariot|charrette|meule|botte|echelle|lit_|chaise|barrique|guirlande|bascule|sac)"),
]
DEFAUT_DOMAINE = {
    "arbres_a": "arbre", "arbres_b": "arbre", "arbres_c": "arbre", "arbres_d": "arbre",
    "buissons_a": "buisson", "buissons_b": "buisson", "buissons_c": "buisson", "rochers": "rocher",
    "archi_a": "batiment", "archi_b": "batiment", "mobilier": "mobilier", "reperes_a": "grand_repere",
    "reperes_b": "grand_repere", "cote_port": "batiment", "cotes": "port", "cote_derives": "port",
    "ruines_bataille": "ruine", "souterrain": "interieur", "brechemoulin": "batiment", "hautepine": "batiment",
    "val_daube_village": "batiment", "val_daube_maisons_b": "batiment", "val_daube_maisons_c": "batiment",
    "val_daube_champs": "plante", "val_daube_nature": "grand_repere", "val_daube_route": "pont",
    "couronne_confins": "batiment", "braise_cruxmont": "batiment", "tropical": "plante", "aride": "plante",
    "glace_cristaux": "rocher", "volcan": "rocher", "steppe_desert": "plante", "terres_corrompues": "ruine",
    "fantastique": "grand_repere", "ciel": "rocher",
}
PRIORITE_NOM = ["pont", "interieur", "porte", "arbre", "buisson", "plante", "rocher", "ruine", "grand_repere", "port", "batiment", "mobilier"]


def famille_de(chemin, nom, domaine):
    p = chemin.lower()
    n = nom.lower()
    if p.endswith(tuple(EXT_SON)):
        return "son"
    if "art/audio" in p or "art/export/audio" in p:
        return "son"
    if "nouveaut" in p:
        if "materiaux/modeles" in p or "materiaux/icones" in p:
            return "objet"
        if "kit_mobilier" in p or "kit_livres" in p or "kit_decor" in p:
            return "mobilier"
        if "kit_prison" in p:
            return "interieur"
        if "textures" in p:
            return "texture"
        return "batiment"
    if "assets_src/monstres" in p or "monstres" in p or "rigs_fiches" in p or "/rigs/" in p:
        return "monstre"
    if "/pnj" in p:
        return "PNJ"
    if "faune" in p:
        return "faune"
    if "art/armor" in p:
        return "armure"
    if "armes" in p:
        return "arme"
    if "premium/arbres_premium" in p or "export/arbres/" in p or "export/vegetation/arbres" in p or re.search(r"art/export/arbre_", p):
        return "arbre"
    if "export/vegetation/herbe" in p:
        return "plante"
    if "nature_premium" in p:
        if re.match(r"(arbres|plan1_(cedre|orme|saule)|pilote_arbre|p1_)", n) or "arbres" in n or "arbre" in n:
            return "arbre"
        if "rocher" in n:
            return "rocher"
        return "buisson"
    if "mobilier_premium" in p:
        return "mobilier"
    if "premium/villes" in p or "maisons_" in p:
        return "batiment"
    if "art/vfx" in p:
        return "objet"
    if "decors" in p:
        return "objet"
    # famille par le nom, puis par le domaine : sur les lots d'arbres/buissons/rochers le domaine commande
    if domaine in ("arbres_a", "arbres_b", "arbres_c", "arbres_d", "buissons_a", "buissons_b", "buissons_c", "rochers"):
        return DEFAUT_DOMAINE[domaine]
    if "fulgurite" in n:
        return "rocher"
    if "epave" in n:
        return "ruine"
    if n.startswith(("grand_moulin", "verte_maison", "verte_grande_maison", "verte_angle")):
        return "batiment"
    if n.startswith("arbre_pot") or "jardiniere" in n:
        return "mobilier"
    if re.search(r"(maison|moulin|auberge|forge)", n) and not re.search(r"(interieur|_porte)", n) and "ailes" not in n:
        if not n.endswith(("_arbre", "_rouet", "_gouvernail")):
            return "batiment"
    trouves = [f for f, rx in MOTS_FAMILLE if re.search(rx, n)]
    for f in PRIORITE_NOM:
        if f in trouves:
            return f
    return DEFAUT_DOMAINE.get(domaine, "objet")


# ----------------------------------------------------------------------------------------------- qualité
# (motif sur le chemin ou "domaine/nom", note, remarque). Premier motif qui correspond. Notes : regardées sur les
# planches art/preview/** et docs/captures/** (voir INVENTAIRE_MODELES.md, section « comment on a noté »).
QUALITE = []


def noter(motif, note, remarque):
    QUALITE.append((motif, note, remarque))


def qualite_de(chemin, nom, famille, domaine):
    cle = f"{domaine}/{nom}"
    for motif, note, rem in QUALITE:
        if fnmatch.fnmatchcase(chemin, motif) or fnmatch.fnmatchcase(cle, motif):
            return note, rem
    return None, "non regardé"


def classe(note):
    if note is None:
        return "?"
    return "A" if note >= 8 else "B" if note >= 6 else "C"


exec(compile((RACINE / "tools/carte/inventaire_notes.py").read_text(encoding="utf-8"), "inventaire_notes.py", "exec")) \
    if (RACINE / "tools/carte/inventaire_notes.py").exists() else None



# ----------------------------------------------------------------------------------------------- où le mettre
PREFIXE_LIEU = {  # préfixe de nom -> (région, lieu)
    "brisants_": ("cote_des_brisants", "Port-de-Mareval, Anse-aux-Mouettes"),
    "couronne_": ("couronne_blanche", "Vigile-sur-Neige"),
    "sylvestres_": ("marches_sylvestres", "Hautépine"),
    "fanges_": ("basses_fanges", "Croquevase"),
    "sable_": ("mer_de_sable", "Cantelame"),
    "steppes_": ("steppes_d_ocre", "Selvent"),
    "verte_": ("verte_demesure", "Feuillancre"),
    "mareval_": ("cote_des_brisants", "Port-de-Mareval"), "anse_": ("cote_des_brisants", "Anse-aux-Mouettes"),
    "vigile_": ("couronne_blanche", "Vigile-sur-Neige"), "montee_": ("couronne_blanche", "Montée des Pèlerins (route montee_des_pelerins)"),
    "brasillon_": ("terres_de_braise", "Brasillon"), "cruxmont_": ("verte_demesure", "Cruxmont"),
    "porte_braise": ("terres_de_braise", "Porte de Braise"), "muraille_": ("terres_de_braise", "Porte de Braise (Muraille de Cendre)"),
    "canal_": ("terres_de_braise", "Brasillon"), "rail_": ("verte_demesure", "Cruxmont"), "wagonnet": ("verte_demesure", "Cruxmont"),
    "passerelle_": ("verte_demesure", "Cruxmont"), "pont_basalte": ("terres_de_braise", "route_du_fer"), "pont_grille": ("terres_de_braise", "route_du_fer"),
    "grand_moulin": ("val_d_aube", "Brèchemoulin"), "scierie": ("marches_sylvestres", "Hautépine"), "pavillon": ("marches_sylvestres", "Hautépine"),
    "Repere_ArbreMonde": ("toutes", "repère à décider (Arbre-Monde)"), "Repere_CimeHerons": ("marches_sylvestres", "Cime des Hérons"),
    "Repere_KourganeKhan": ("steppes_d_ocre", "Kourgane du Premier Khan"), "Repere_PharBrisants": ("cote_des_brisants", "Phare des Brisants"),
    "Repere_SphingeSable": ("mer_de_sable", "Sphinge Ensablée"), "epee_du_titan": ("toutes", "repère à décider (Épée du Titan)"),
    "mont_ardent": ("terres_de_braise", "Mont Ardent"), "pic_sans_nom": ("couronne_blanche", "Pic Sans-Nom"),
    "souche_noyee": ("basses_fanges", "Souche Noyée"), "temple_colosse": ("verte_demesure", "Temple-Colosse"),
    "pont_festival": ("val_d_aube", "route_du_festival"), "pont_midi": ("val_d_aube", "route_du_midi"),
    "pont_casse": ("val_d_aube", "Val d'Aube (pont des Noces)"), "colosse_": ("val_d_aube", "Colosse tombé"),
    "tour_haute_garde": ("val_d_aube", "Tour de Haute-Garde"), "lueurs_": ("val_d_aube", "Champ des Lueurs"),
    "arbre_aux_rubans": ("steppes_d_ocre", "Arbre aux Rubans"), "ceiba_mere": ("verte_demesure", "Ceiba-Mère"),
}
SUIVI_ETAT = {}


def charger_suivi():
    f = RACINE / "docs/chantiers/SUIVI_3D.md"
    if not f.exists():
        return
    for lig in f.read_text(encoding="utf-8").splitlines():
        m = re.match(r"\|\s*\*\*(PRÊT|À CORRIGER|À REGARDER)\*\*\s*\|", lig)
        if m:
            for nom in re.findall(r"`([a-z0-9_A-Z]+)`", lig):
                SUIVI_ETAT.setdefault(nom, m.group(1))


def lieu_de(nom, fam, domaine, region, ville, regs):
    """Renvoie (clé région ou None, lieu en clair)."""
    for pre, (rg, lieu) in PREFIXE_LIEU.items():
        if nom.startswith(pre):
            return rg, lieu
    if fam == "pont":
        return region, "routes " + (REGIONS.get(region, "") if region else "")
    if domaine == "mobilier" or "mobilier_premium" in domaine:
        n = nom
        if n.startswith(("etal", "enseigne")): return "val_d_aube", "marchés : Auréval (quartier du marché), ports, toutes les villes"
        if n.startswith(("fontaine", "statue", "escalier_monumental", "kiosque", "porte_ville", "rempart")): return "val_d_aube", "Auréval (places, remparts)"
        if n.startswith(("puits", "abreuvoir", "charrette", "banc", "jardiniere", "arbre_pot", "tonneau", "caisse", "brasero", "lampadaire", "lanterne")): return "toutes", "toutes les villes et villages"
        if n.startswith(("borne", "panneau")): return "toutes", "bords des 18 routes"
        if n.startswith(("tombe", "sarcophage", "mausolee")): return "confins_brises", "cimetières (Auréval, Confins Brisés)"
    if domaine in ("cotes", "cote_derives"):
        return "cote_des_brisants", "Port-de-Mareval, Anse-aux-Mouettes, corniche_des_brisants"
    if domaine == "ruines_bataille":
        return "confins_brises", "Confins Brisés (champ_des_geants), Steppes d'Ocre (dix_mille_lances)"
    if domaine == "souterrain":
        return "confins_brises", "donjons et grottes"
    if domaine == "premium/villes" or "premium/villes/ville_" in domaine:
        return "val_d_aube", "Auréval"
    if ville:
        return region, ville
    if regs:
        return None, ", ".join(REGIONS[x] for x in regs)
    return None, "à décider"


# ----------------------------------------------------------------------------------------------- sources
def git(*args):
    r = subprocess.run(["git", *args], cwd=RACINE, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout if r.returncode == 0 else ""


def fichiers_locaux():
    sortie = git("ls-files", "-z").split("\0") + git("ls-files", "-z", "--others", "--exclude-standard").split("\0")
    return sorted({f for f in sortie if f})


def presence_branches():
    pres = collections.defaultdict(set)
    for b in BRANCHES:
        for f in git("ls-tree", "-r", "--name-only", "-z", b).split("\0"):
            if f:
                pres[f].add(b.replace("origin/", ""))
    return pres


def lire_json(chemin):
    try:
        return json.loads((RACINE / chemin).read_text(encoding="utf-8"))
    except Exception:
        return None


def charger_manifestes():
    man = {}
    for m in sorted((RACINE / "art/export/carte").glob("*/manifeste.json")):
        d = json.loads(m.read_text(encoding="utf-8"))
        dom = m.parent.name
        for x in d.get("modeles", []):
            if isinstance(x, dict) and "nom" in x:
                x = dict(x)
                x["_domaine_collisions"] = bool(d.get("collisions"))
                man[(dom, x["nom"])] = x
        for k, v in (d.get("champs") or {}).items():
            pass
    return man


def charger_en_ligne():
    """nom -> lot (préparé ou envoyé), lots envoyés, ids par domaine."""
    lots_pose = {}
    for f in sorted((RACINE / "art/export/envoi/pose").glob("*.json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        if isinstance(d, list):
            for x in d:
                if isinstance(x, dict) and "nom" in x:
                    lots_pose[x["nom"]] = f.stem
    envoyes = lire_json("tools/carte/envois_modeles.json") or {}
    lots_domaine = (lire_json("art/export/carte_lots_model_ids.json") or {}).get("lots", {})
    return lots_pose, envoyes, lots_domaine


def corpus_pose():
    """Texte concaténé (code de pose, plans, données) où chercher les noms de modèles."""
    morceaux = []
    chemins = ["tools/studio", "src", "docs/refonte/donnees", "tools/carte", "data", "world"]
    for c in chemins:
        for f in (RACINE / c).rglob("*"):
            if f.is_file() and f.suffix in {".lua", ".luau", ".json", ".txt", ".py"} and "envois_" not in f.name \
                    and "inventaire" not in f.name and "manifeste" not in f.name and f.stat().st_size < 3_000_000:
                try:
                    morceaux.append(f.read_text(encoding="utf-8", errors="replace"))
                except OSError:
                    pass
    return "\n".join(morceaux)


def triangles_domaine_lods():
    return {}


# ----------------------------------------------------------------------------------------------- construction
def main():
    charger_suivi()
    local = fichiers_locaux()
    pres = presence_branches()
    man = charger_manifestes()
    lots_pose, envoyes, lots_domaine = charger_en_ligne()
    mots_pose = set(re.findall(r"[A-Za-z0-9_]+", corpus_pose()))
    arbres_en_ligne_txt = (RACINE / "tools/studio/remplacer_arbres.luau").read_text(encoding="utf-8", errors="replace") \
        if (RACINE / "tools/studio/remplacer_arbres.luau").exists() else ""
    mots_arbres = set(re.findall(r"[A-Za-z0-9_]+", arbres_en_ligne_txt))
    apercus = {p.stem.lower() for p in (RACINE / "art/preview").rglob("*.png")} | \
        {p.stem.lower() for p in (RACINE / "art/preview").rglob("*.jpg")}
    ensemble = set(local)
    lignes = []

    def modele_existe(rel):
        return rel in ensemble

    for rel in local:
        if rel.startswith(IGNORER):
            continue
        ext = pathlib.Path(rel).suffix.lower()
        est_modele = ext in EXT_MODELE
        est_son = ext in EXT_SON
        est_texture = ext in {".png", ".jpg"} and ("texture" in rel.lower()) and "preview" not in rel
        if not (est_modele or est_son or est_texture):
            continue
        parties = rel.split("/")
        stem = pathlib.Path(rel).stem
        domaine = parties[3] if rel.startswith("art/export/carte/") and len(parties) > 4 else \
            (parties[3] if rel.startswith("art/export/carte_lods/") and len(parties) > 4 else "")
        est_lod = bool(re.search(r"_LOD[0-9]$", stem)) or rel.startswith("art/export/carte_lods/")
        base = {"chemin": rel, "branches": sorted(pres.get(rel, {"local"})), "type": ext.lstrip(".")}
        if est_son or est_texture:
            fam = "son" if est_son else "texture"
            lignes.append({**base, "nom": stem, "famille": fam, "region": "toutes", "ville": None,
                           "note": None, "classe": "?" if fam == "texture" else "-"})
            continue
        if est_lod or rel.startswith("art/export/envoi/"):
            continue  # LOD rangé dans le modèle principal ; envoi/ = copies d'emballage des modèles de carte
        infos = None
        if ext == ".glb":
            try:
                infos = glbinfo.resume(glbinfo.lire_json((RACINE / rel).read_bytes()))
            except Exception as e:  # fichier illisible
                infos = None
        racines = infos["racines"] if infos else []
        # un lot (plusieurs racines) -> une ligne par racine
        lot = 1 < len(racines) <= 60 and not domaine and "nouveaut" not in rel
        gros_lot = len(racines) > 60 or (len(racines) > 1 and "nouveaut" in rel)
        sous = racines if lot else [None]
        for r in sous:
            nom = r["nom"] if r else stem
            if lot and re.search(r"_(loin|moyen)$", nom) and "vegetation/arbres_lot" not in rel:
                pass
            m = man.get((domaine, nom)) if domaine else None
            fam = famille_de(rel, nom, domaine)
            tris = (r or infos or {}).get("triangles") if infos else (m or {}).get("triangles", {}).get("total") if m else None
            taille = (r or {}).get("taille") if r else (infos or {}).get("racines", [{}])[0].get("taille") if infos and infos["racines"] else None
            if m and m.get("taille"):
                taille = [round(v, 1) for v in m["taille"]]
            pieces = (r or {}).get("pieces") if r else (infos or {}).get("pieces")
            if m and isinstance(m.get("pieces"), int):
                pieces = m["pieces"]
            # versions lointaines
            lods = []
            if domaine:
                for k in (1, 2):
                    c1 = f"{pathlib.Path(rel).parent}/{stem}_LOD{k}.glb"
                    c2 = f"art/export/carte_lods/{domaine}/{stem}_LOD{k}.glb"
                    if c1 in ensemble or c2 in ensemble:
                        lods.append(f"LOD{k}")
            elif lot:
                lods = ["moyen/loin"] if re.search(r"_moyen$|_loin$", nom) else []
            if lot and re.search(r"_loin$", nom):
                continue  # version lointaine d'un modèle déjà compté
            if lot and nom.endswith("_moyen"):
                lods = ["loin"]
            # manifeste, collisions, aperçu
            manifeste = bool(m) or (domaine != "" and (RACINE / f"art/export/carte/{domaine}/manifeste.json").exists() and False)
            collisions = None
            if m is not None:
                collisions = "oui" if ("collisions" in m or m.get("_domaine_collisions")) else \
                    ("tronc seul" if fam in ("arbre", "buisson") else "non")
            apercu = False
            if domaine:
                apercu = domaine in apercus
            elif "premium/arbres_premium" in rel or "vegetation/arbres" in rel:
                apercu = True
            else:
                apercu = stem.lower() in apercus
            # région
            region, ville = DOMAINE_REGION.get(domaine, (None, None))
            biomes = (m or {}).get("biomes", [])
            if fam in ("arbre", "buisson", "plante") and biomes:
                regs = sorted({BIOME_REGION[b] for b in biomes if b in BIOME_REGION})
            else:
                regs = [region] if region else []
            if not regs:
                if "premium/arbres" in rel or "vegetation" in rel:
                    regs = ["val_d_aube", "marches_sylvestres"]
                elif "faune" in rel or "monstres" in rel or "pnj" in rel.lower():
                    regs = ["toutes"]
                else:
                    regs = ["toutes"]
            rg_p, lieu = lieu_de(nom, fam, domaine, region, ville, regs)
            if rg_p and fam not in ("arbre", "buisson", "plante") and rg_p in REGIONS:
                regs = [rg_p]
            if "premium/villes/ville_" in rel:
                lieu = "Auréval (rues du centre)"; regs = ["val_d_aube"]
            elif "premium/villes/village_" in rel:
                lieu = "grands villages (Val d'Aube, Hautépine)"; regs = ["val_d_aube", "marches_sylvestres"]
            elif "premium/villes/campagne_" in rel:
                lieu = "hameaux et fermes le long des routes"; regs = ["val_d_aube"]
            elif "maisons_moulin" in rel or "maisons_cote" in rel:
                lieu = "Brèchemoulin" if "moulin" in rel else "Anse-aux-Mouettes"; regs = ["val_d_aube"] if "moulin" in rel else ["cote_des_brisants"]
            elif "nouveaut" in rel and "batiments" in rel:
                lieu = {"bibliotheque": "Bibliothèque (700, -2600)", "cathedrale": "Cathédrale (9500, -16500)", "tour_guilde": "Tour de la Guilde (-3800, -5400)"}.get(parties[2], "") if len(parties) > 3 else ""
                regs = ["val_d_aube"] if "cathedrale" not in rel else ["couronne_blanche"]
            # en ligne
            en_ligne = "non"
            if nom in lots_pose:
                lot_id = lots_pose[nom]
                cles = [k for k in envoyes if k.startswith(lot_id)]
                en_ligne = f"oui ({lot_id})" if cles else f"préparé ({lot_id}), pas envoyé"
            elif domaine and any(k.startswith(domaine) for k in lots_domaine):
                en_ligne = "lot de domaine du 21/12 (peut être périmé)"
            elif "vegetation/arbres_lot" in rel or "premium/arbres_premium" in rel:
                en_ligne = "oui (ModelesArbres / ArbresPetitesFeuilles)"
            elif "premium/mobilier_premium" in rel:
                en_ligne = "oui (mobilier premium, installé)"
            elif "art/export/monstres" in rel or "assets_src/monstres" in rel:
                en_ligne = "voir model_ids du dossier"
            elif nom and nom in mots_arbres:
                en_ligne = "oui"
            # posé
            pose = False
            if len(nom) >= 6 and nom in mots_pose:
                pose = True
            if "vegetation/arbres_lot" in rel or "premium/arbres_premium" in rel:
                pose = True
            note, rem = qualite_de(rel, nom, fam, domaine)
            etat = SUIVI_ETAT.get(nom)
            if etat == "À CORRIGER" and note is not None and note > 7.5:
                note = 7.5; rem += " ; plafonné à 7,5 : « À CORRIGER » dans SUIVI_3D (faces à l'envers, pièces ou triangles)"
            if etat == "À REGARDER" and note is not None:
                rem += " ; « À REGARDER » dans SUIVI_3D : contrôle sans erreur, images non validées"
            lignes.append({**base, "nom": nom, "famille": fam, "region": [REGIONS[x] for x in regs], "ville": ville, "ou_mettre": lieu, "etat_3d": etat,
                           "triangles": tris, "taille_studs": taille, "pieces": pieces, "lointains": lods,
                           "manifeste": manifeste or bool(m), "collisions": collisions, "apercu": apercu,
                           "en_ligne": en_ligne, "pose": pose, "note": note, "classe": classe(note), "remarque": rem,
                           "biomes": biomes or None, "domaine": domaine or None,
                           **({"elements": len(racines), "exemples": [x["nom"] for x in racines[:40]]} if gros_lot else {})})
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    SORTIE.write_text(json.dumps({"genere_par": "tools/carte/inventaire.py", "branches_lues": BRANCHES,
                                   "nombre": len(lignes), "modeles": lignes}, ensure_ascii=False, indent=1), encoding="utf-8")
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    c = collections.Counter((x["famille"], x["classe"]) for x in lignes)
    print(len(lignes), "lignes")
    for (f, k), n in sorted(c.items()):
        print(f"  {f:14s} {k}  {n}")


if __name__ == "__main__":
    main()
