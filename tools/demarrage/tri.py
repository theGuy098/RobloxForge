"""Réécrit docs/refonte/TRI_CODE.md : chaque module de src/ classé d'après le manifeste. python tools/demarrage/tri.py"""
import json, os, re, subprocess

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def manifeste(profil):
    r = subprocess.run(["lune", "run", "tools/demarrage/lister", profil], cwd=RACINE, check=True,
                       capture_output=True, encoding="utf-8")
    return {m["chemin"] for m in json.loads(r.stdout)["modules"]}


balade, val, ancien = manifeste("balade"), manifeste("val_daube"), manifeste("ancien")
# Premier motif trouvé : (motif, classement, raison).
REGLES = [
    (r"AncienMonde|services/(World|Terrain|Plateau|Cave|City|Bootstrap|Greybox|CliffWall|HighVillage|Bridge)Service"
     r"|CityDecor|SceneryStyle|logic/(Plateau|Cliff|Cave)|Greybox", "remplacé", "ancien monde de 3 072 studs ou ancien continent"),
    (r"StoryChapters|StoryProgress|MainQuestData|TutorialPlan", "remplacé", "ancienne histoire, remplacée par data/histoire et StoryFlow"),
    (r"services/(Respawn|MapTeleport)Service|RespawnPoint", "réserve", "positions de l'ancien monde : attend les lieux réels dans WorldPlaces"),
    (r"services/(Chest|Poi|Market|Gather)Service|Chest|Poi|Gather|Wildlife|Faune", "réserve", "pose ses objets d'après l'ancien monde : attend l'agent du domaine"),
    (r"data/carte/|Carte|TerrainStyle|Relief", "réserve", "relief et sols : outils de génération, pas lus en jeu"),
    (r"[Dd]ungeon|[Dd]onjon", "réserve", "donjons : attend le dépôt de l'agent `donjons`"),
    (r"Crime|Prison|Pvp|Bounty|CombatLogout|DuelRules|DangerZones", "réserve", "crime et combat entre joueurs (4.3)"),
    (r"Trade|Auction|Party|Guild|Social|Chat|Spectate|Mount|Glider|House|Leaderboard|Atelier|Repair|Melt|Upgrade"
     r"|Training|Admin|LiveOps|Purchase|Receipt|Reward|Achievement|DailyReward|SeasonPass|WorldEvent|Boss|Chantier"
     r"|CityAttack|Rift|WorldState|Hazard|Cinematic|Relic|Enchant|Cooking|Mastery|Reputation|KeyBind|Footstep|Preload"
     r"|AudioMix|LoadingScreen|LoadingTips|CharacterCreation|LoreJournal|TutorialHint|PatchNotes",
     "réserve", "fonction à drapeau éteint, d'un jalon suivant"),
    (r"Audit|Sim\b|Sim\.|Streaming|Funnel|PerfBudget|Controle|VillePlan|VilleGeo|VilleCatalogue|SequenceGenerator|MapAdmin|PlanArbres|PlanVegetation|rigs", "réserve", "outil de contrôle ou de génération, lancé hors jeu"),
]


def classer(chemin):
    if chemin in balade:
        return "place", "balade et val_daube"
    if chemin in val:
        return "place", "val_daube"
    for motif, classe, raison in REGLES:
        if re.search(motif, chemin):
            return classe, raison
    return "réserve", "chargé par rien dans ces profils"


groupes = {}
total = {}
for dossier, _, fichiers in os.walk(os.path.join(RACINE, "src")):
    for f in fichiers:
        if f.endswith(".lua"):
            c = os.path.relpath(os.path.join(dossier, f), RACINE).replace("\\", "/")
            classe, raison = classer(c)
            total[classe] = total.get(classe, 0) + 1
            groupes.setdefault((classe, raison), {}).setdefault(os.path.dirname(c)[4:], []).append(f[:-4])

lignes = [
    "# Tri du code : ce qui part dans la place, ce qui reste", "",
    "Écrit par `python tools/demarrage/tri.py` : à relancer, pas à modifier à la main. **Rien n'est supprimé du dépôt.**",
    "Un module part seulement si un des deux init en a besoin pour le profil choisi (`ServerConfig.profiles`) ; le reste",
    "n'est jamais envoyé. Le nouveau monde allume une fonction en ajoutant son drapeau ou son service au profil.", "",
    f"- Part dans la place : **{total.get('place', 0)}** modules ({len(balade)} pour `balade`, {len(val)} pour `val_daube`).",
    f"- En réserve : **{total.get('réserve', 0)}**. Remplacés : **{total.get('remplacé', 0)}**.",
    "- L'ancien monde démarre uniquement par `src/server/AncienMonde.lua` (profil `ancien`), qui refuse la place Orrevane.",
    f"- Ancien profil gardé pour la version 251 : {len(ancien)} modules.", "",
]
TITRES = {"place": "Part dans la place", "réserve": "En réserve", "remplacé": "Remplacé"}
for classe in ("place", "réserve", "remplacé"):
    lignes.append(f"## {TITRES[classe]}")
    for (c, raison), dossiers in sorted(groupes.items()):
        if c == classe:
            lignes += ["", f"### {raison[0].upper() + raison[1:]}", "", "| Dossier | Modules |", "|---|---|"]
            lignes += [f"| `{d}` | {', '.join(sorted(m))} |" for d, m in sorted(dossiers.items())]
    lignes.append("")
with open(os.path.join(RACINE, "docs/refonte/TRI_CODE.md"), "w", encoding="utf-8", newline="") as f:
    f.write("\n".join(lignes))
print(total)
