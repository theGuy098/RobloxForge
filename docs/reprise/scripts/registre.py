"""Registre du dépôt RobloxForge : chaque fichier de texte, son rôle, son état, son lot de lecture.

À lancer depuis le dossier du projet :
    python .claude/reprise/scripts/registre.py            crée ou met à jour docs/analyse/REGISTRE.csv et SYSTEMES.csv
    python .claude/reprise/scripts/registre.py lot 07     liste les fichiers à lire du lot 07
    python .claude/reprise/scripts/registre.py lu 07      marque le lot 07 comme lu (après avoir écrit sa fiche)
    python .claude/reprise/scripts/registre.py bilan      compte ce qui reste à lire
Un fichier déjà lu puis modifié repasse tout seul à « relire ». Aucun fichier du jeu n'est modifié.
"""
import csv, hashlib, json, os, re, shutil, subprocess, sys

RACINE = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip()
os.chdir(RACINE)
SORTIE = "docs/analyse"
REGISTRE, SYSTEMES = f"{SORTIE}/REGISTRE.csv", f"{SORTIE}/SYSTEMES.csv"
CHAMPS = ["lot", "etat_lecture", "chemin", "ko", "lignes", "lecture", "etat_jeu", "tests", "role", "empreinte"]
TEXTE = (".lua", ".luau", ".md", ".py", ".ps1", ".sh", ".toml", ".yml", ".json")
TAILLE_LOT = 260_000  # octets lus en entier par lot : tient dans un seul sous-agent

# Ordre de lecture. (nom, motif). Le premier motif qui convient gagne.
DOMAINES = [
    ("01 demarrage", r"init\.(server|client)\.lua|/(ServerConfig|Demarrage|RemoteDefinitions\w*|RemoteService|RemoteClient|State|GameEvent\w*|SystemLinks|ProjectStatus|WiringStatic|FeatureFlags|DemarrageEssai)\.|tools/demarrage"),
    ("02 sauvegarde", r"DataSchema|DataService|DataHealth|DataExtension|SessionRegistry|FlushPolicy|ServerAssignment|ServerCategory|PlayerService|PlayerDefaults|RateLimiter|RemoteGuard|Validators|AntiCheat|AuditLog|ErrorLog|ErrorTelemetry|Transaction|profil_joueur|persistance"),
    ("03 progression", r"Progression|/Stats\.|Class(es|Data|Service)|Books|Destiny|Mastery|CharacterSheet|Respec|DeathPenalty|DeathFlow|DeathService|DeathController|SheetViewModel|design_systemes"),
    ("06 objets et artisanat", r"Forge|Smith|Craft|Atelier|Repair|Melt|Upgrade|Enchant|Cook|Cuisine|Repas|Recipe|Item|Weapon|Armor|Equip|Loadout|Durab|Material|Consumable|Arsenal|Rarity|Peche|Recolte|Gather|Skin|metiers"),
    ("04 combat", r"[Cc]ombat|Skill|Finisher|Hit(Feel|box)|Damage|Vfx|/fx/|/moves/|/slots/|Combo|Moveset|Choreo|Ik\.|Vec\.|Rig\.|Status(Data|Effects)|LockOn|Balance|equilibrage|Training"),
    ("05 monstres et boss", r"[Mm]onst|Boss|Bestia|[Cc]reature|Loot|Faune|Wildlife|Telegraph|Reperes|Spawning|butin"),
    ("08 economie", r"Market|Marche(Service|Data)?\.|Shop|Auction|Trade|Bounty|Contrat|Storage|Coffre|Passeur|Sink|Economy|econom|Receipt|Purchase|Monetis|Entitle|SeasonPass|Transport|puits|LootPity|Stall|Mule"),
    ("09 histoire et quetes", r"[Hh]istoire|Story|Quest|Dialogue|Npc|Tutorial|Guide|Cinematic|Intro|Ouverture|CielFendu|Lore|Rift|Prologue|Habitants|Conversation|pnj"),
    ("11 donjons et monde vivant", r"[Dd]ungeon|[Dd]onjon|Hazard|WorldState|WorldEvent|Chantier|CityAttack|Chest|Poi|Season|Relic|Tides|Crime|Prison|Pvp|Duel|Danger|Mount|Glider|Travel"),
    ("10 social", r"Guild|Party|Social|Chat|Reput|Faction|Amiti|Rang|Leaderboard|Emote|Gesture(Service)|House|Achievement|Reward|LiveOps|PatchNotes|Spectate|Admin"),
    ("07 interface", r"client/ui|Interface|Gesture|Hud|Theme|Palette|Radial|Touch|Mark|Page|Settings|Accessib|Locale|Strings|textes/|bible_ui|tools/interface|Loading|KeyBind|Minimap|/Map"),
    ("12 carte lumiere son", r"Carte|carte|Terrain|Relief|Light|Atmos|DayNight|Eau|Vent|Veget|Wind|Audio|Music|Sfx|Footstep|Horizon|Ville|villes|LieuxVisite|Weather|Biome|Sols|Zone|World|Arbres|Night|Forest|sons|AncienMonde|Bootstrap|Bridge|Cave|City|Cliff|Greybox|HighVillage|Plateau|Scenery|Continent|Building|Region|/monde/|Quality|Perf|Streaming|Voyage|Plant|Ambient"),
]


def git(*a):
    return subprocess.run(["git", "-c", "core.quotepath=false", *a], capture_output=True, encoding="utf-8", errors="replace").stdout


def manifeste(profil):
    """Modules envoyés pour un profil, d'après l'outil du dépôt (demande Lune)."""
    lune = shutil.which("lune") or os.path.expanduser("~/.rokit/bin/lune.exe")
    try:
        r = subprocess.run([lune, "run", "tools/demarrage/lister", profil], capture_output=True, encoding="utf-8", check=True)
        return {m["chemin"] for m in json.loads(r.stdout)["modules"]}
    except (OSError, subprocess.CalledProcessError, ValueError):
        return None


def contenu(chemin):
    try:
        with open(chemin, "rb") as f:
            return f.read()
    except OSError:
        return None  # fichier absent du clone allégé


def role(chemin, texte):
    for ligne in texte.splitlines()[:12]:
        ligne = ligne.strip().lstrip("-#\"' ").strip()
        if len(ligne) > 12 and not ligne.startswith(("!strict", "!nocheck", "!/", "[[", "import", "local ", "return")):
            return re.sub(r"\s+", " ", ligne)[:180]
    return ""


def domaine(chemin):
    if not chemin.startswith(("src/", "tests/", "tools/demarrage", "tools/interface")):
        if chemin.startswith("docs/"):
            return "13 documents"
        return "14 outils et chaine 3D"
    for nom, motif in DOMAINES:
        if re.search(motif, chemin):
            return nom
    return "15 divers"


def mode(chemin, texte, octets):
    if chemin.startswith(("art/", "assets_src/", "nouveaut", "simulations/")) or chemin.endswith(".json"):
        return "role"  # chaîne 3D d'Atelier et données calculées : savoir à quoi ça sert suffit
    if chemin.startswith("src/shared/data") and octets > 30_000:
        return "structure"  # grande table : format, nombre d'entrées, 3 exemples, qui la lit
    if chemin.startswith("tests/"):
        return "structure"  # titres des cas et ce qui est vérifié ; le détail quand on touche au module
    if chemin.startswith("tools/") and not re.match(r"tools/(demarrage|interface|studio/envoyer)", chemin):
        return "structure"
    if chemin.startswith("docs/") and not re.match(r"docs/(refonte|messages|chantiers|INDEX|regles|boucle|profil_joueur|design_systemes|economie|bible_ui|boss_phases|metiers|equilibrage\.|progression|performance_mobile|questions_ouvertes)", chemin):
        return "structure"
    if "/rapports_agents/" in chemin or chemin.startswith("docs/plan_directeur/"):
        return "structure"
    return "entier"


def construire():
    anciens = {}
    if os.path.exists(REGISTRE):
        with open(REGISTRE, encoding="utf-8", newline="") as f:
            anciens = {l["chemin"]: l for l in csv.DictReader(f)}
    profils = {p: manifeste(p) for p in ("balade", "val_daube", "ancien")}
    connus = all(v is not None for v in profils.values())
    fichiers = [f for f in git("ls-files", "-z").split("\0") if f.endswith(TEXTE) and not f.startswith((SORTIE, ".claude/", "session_"))]
    textes = {}
    for f in fichiers:
        b = contenu(f)
        if b is not None:
            textes[f] = b.decode("utf-8", "replace")
    tests = {f: t for f, t in textes.items() if f.startswith("tests/")}
    mots = {}
    for f, t in tests.items():
        for m in set(re.findall(r"[A-Za-z_]\w{3,}", t)):
            mots.setdefault(m, set()).add(f)
    lignes = []
    for f in fichiers:
        t = textes.get(f)
        if t is None:
            continue  # absent du clone allégé (modèles et leurs données) : rien à lire
        octets = len(t.encode("utf-8", "replace"))
        nom = os.path.basename(f).split(".")[0]
        etat = ""
        if f.startswith("src/"):
            if not connus:
                etat = anciens.get(f, {}).get("etat_jeu", "inconnu : lancer avec Lune")
            elif f in profils["balade"]:
                etat = "en ligne"
            elif f in profils["val_daube"]:
                etat = "prepare (val_daube)"
            elif f in profils["ancien"]:
                etat = "ancien jeu seulement"
            else:
                etat = "charge par aucun profil"
        empreinte = hashlib.sha1(t.encode("utf-8", "replace")).hexdigest()[:10]
        avant = anciens.get(f)
        lecture = "a lire"
        if avant and avant["etat_lecture"] in ("lu", "relire"):
            lecture = "lu" if avant["empreinte"] == empreinte and avant["etat_lecture"] == "lu" else "relire"
        lignes.append({"lot": avant["lot"] if avant else "", "etat_lecture": lecture, "chemin": f, "ko": round(octets / 1000, 1),
                       "lignes": t.count("\n") + 1, "lecture": mode(f, t, octets), "etat_jeu": etat,
                       "tests": len(mots.get(nom, ())) if f.startswith("src/") else "", "role": role(f, t),
                       "empreinte": empreinte, "_d": domaine(f), "_o": octets})
    # Lots : par domaine, dans l'ordre, sans dépasser la taille d'un sous-agent. Un lot attribué ne change plus.
    nouveaux = sorted((l for l in lignes if not l["lot"]), key=lambda l: (l["_d"], l["chemin"].startswith("tests/"), l["chemin"]))
    numero = max([int(l["lot"][:2]) for l in lignes if l["lot"]] or [0]) + (1 if nouveaux else 0)
    poids, courant = 0, None
    for l in nouveaux:
        cout = {"entier": l["_o"], "structure": min(l["_o"], 5000), "role": 300}[l["lecture"]]
        if courant is not None and (l["_d"] != courant or poids + cout > TAILLE_LOT):
            numero, poids = numero + 1, 0
        courant = l["_d"]
        poids += cout
        l["lot"] = f"{numero:02d} {courant[3:]}"
    lignes.sort(key=lambda l: (l["lot"], l["chemin"].startswith("tests/"), l["chemin"]))
    ecrire(lignes)
    systemes(textes, connus and profils)
    bilan(lignes)


def ecrire(lignes):
    os.makedirs(SORTIE, exist_ok=True)
    with open(REGISTRE, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, CHAMPS, extrasaction="ignore", lineterminator="\n")
        w.writeheader()
        w.writerows(lignes)


def systemes(textes, profils):
    """Services et contrôleurs : qui les lance ? Un module que rien ne lance dort, même s'il est écrit et testé."""
    init = {c: textes.get(f"src/{c}/init.{c}.lua", "") for c in ("server", "client")}
    config = textes.get("src/shared/data/ServerConfig.lua", "")
    blocs = {p: "" for p in ("balade", "val_daube")}
    m = re.search(r"\n\tbalade = \{(.*?)\n\t\},\n.*?\n\tval_daube = \{(.*?)\n\t\},\n", config, re.S)
    if m:
        blocs = {"balade": m[1], "val_daube": m[2] + "".join(re.findall(r"local PLAYER_\w+ = \{(.*?)\n\}", config, re.S))}
    lignes = []
    for f in sorted(textes):
        if not re.match(r"src/(server/services|client/controllers|client/ui)/.*\.lua$", f):
            continue
        t, nom, cote = textes[f], os.path.basename(f)[:-4], f.split("/")[1]
        demarre = bool(re.search(r"function \w+[.:]start\b", t))
        appel = re.search(r'(startFeature|startOptional|service|controller|launcher\.run)\((?:"(\w+)",\s*)?"' + nom + '"', init[cote])
        lancement = "personne"
        if appel:
            if appel[1] in ("startFeature", "startOptional"):
                lancement = f"drapeau {appel[2]}"
                actif = lambda p: f'"{appel[2]}"' in blocs[p]
            elif appel[1] == "launcher.run":
                lancement, actif = "toujours", lambda p: True
            else:
                lancement, actif = "nom dans le profil", lambda p: f'"{nom}"' in blocs[p]
        else:
            actif = lambda p: False
        lecteurs = [g for g, u in textes.items() if g != f and g.startswith("src/") and re.search(r"require\([^)\n]*[.\"/]" + nom + r"\b", u)]
        if not appel and not demarre and lecteurs:
            lancement = "module lu par d'autres"
        elif not appel and lecteurs:
            lancement = "par un autre module, a verifier"
        lignes.append({"module": nom, "chemin": f, "lancement": lancement, "balade": "oui" if actif("balade") else "",
                       "val_daube": "oui" if actif("val_daube") else "", "lu_par": len(lecteurs),
                       "exemples": " ".join(os.path.basename(g)[:-4] for g in sorted(lecteurs)[:4]), "role": role(f, t)})
    with open(SYSTEMES, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, list(lignes[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(lignes)


def charger():
    with open(REGISTRE, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def bilan(lignes):
    lots = {}
    for l in lignes:
        d = lots.setdefault(l["lot"], [0, 0, 0.0])
        d[0] += 1
        d[1] += l["etat_lecture"] == "lu"
        d[2] += {"entier": float(l["ko"]), "structure": min(float(l["ko"]), 5), "role": 0.3}[l["lecture"]]
    for lot, (n, lus, ko) in sorted(lots.items()):
        print(f"{lot:34s} {lus:4d}/{n:4d} lus   environ {ko:5.0f} Ko a lire")
    print(f"TOTAL {sum(d[1] for d in lots.values())}/{len(lignes)} fichiers, environ {sum(d[2] for d in lots.values()):.0f} Ko")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    ordre = sys.argv[1] if len(sys.argv) > 1 else ""
    if ordre == "":
        construire()
    elif ordre == "bilan":
        bilan(charger())
    elif ordre in ("lot", "lu") and len(sys.argv) == 3:
        lignes = charger()
        choisis = [l for l in lignes if l["lot"].startswith(sys.argv[2].zfill(2) + " ")]
        if not choisis:
            sys.exit("Lot inconnu : " + sys.argv[2])
        if ordre == "lot":
            for l in choisis:
                print(f'{l["etat_lecture"]:7s} {l["lecture"]:9s} {l["ko"]:>6s} Ko  {l["chemin"]}  [{l["etat_jeu"]}]')
        else:
            for l in choisis:
                l["etat_lecture"] = "lu"
            ecrire(lignes)
            print(f"{len(choisis)} fichiers marqués lus")
    else:
        sys.exit(__doc__)
