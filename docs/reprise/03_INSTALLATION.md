# Installation sur le PC

Tous les scripts se lancent depuis le dossier du kit, avec
`powershell -NoProfile -ExecutionPolicy Bypass -File scripts\<nom>.ps1`. Ils se relancent sans risque.

## 1. Ce qui est nécessaire
| Outil | Pourquoi | Installé par |
|---|---|---|
| Git | dépôt (l'onglet Code de Claude en a besoin sous Windows) | `2_installer.ps1` |
| Python 3.11 et numpy | préparer les lots, contrôler les modèles | `2_installer.ps1` |
| Rokit, puis Lune, StyLua, Selene, luau-lsp, Wally, Rojo | tests, format, préparation du code | `2_installer.ps1` et `3_cloner.ps1` |
| Roblox Studio | le jeu | `2_installer.ps1` |

**Inutile au départ** : Krita, VS Code, plugin Rojo. Blender seulement si un petit objet en a besoin (`10_SEUIL_DE_QUALITE.md` §4).
Windows peut afficher une fenêtre d'autorisation : le créateur clique « Oui » lui-même. Roblox annonce Windows 10, 3 Go de mémoire au minimum, 8 Go conseillés.

## 2. Si un dossier RobloxForge existe déjà
Il peut venir de l'ancienne session, sur ce même PC. Il vaut de l'or : `.claude/` contient des notes de branchement, le paquet de code et des sauvegardes de la place qui **ne sont pas sur GitHub**. L'ancienne session avait aussi des travaux en cours après son dernier envoi (végétation du continent, rochers et ruines, monstres, icônes, Hautépine, Brèchemoulin, ponts et champs).
1. N'écrase rien, ne clone pas par-dessus : garde ce dossier comme dossier de travail.
2. `git status --short`, `git log -3 --oneline`, `git stash list`, `git branch -vv`.
3. S'il y a des changements non envoyés : crée une branche `sauvegarde/ancienne-session-<date>`, fais-y un commit après `python -I tools/verifier_secrets.py`, et dis au créateur ce que tu as trouvé. Interdits : `reset --hard`, `clean`, `checkout -- .`, `stash drop`.
4. Lis `.claude/branchement/*.md` seulement pour le sujet que tu traites.

## 3. Clone allégé
`3_cloner.ps1` crée `%USERPROFILE%\Documents\RobloxForge` : tout le code, les tests, les outils, les documents et les manifestes, sans les modèles 3D. Essayé le 28 décembre : environ 155 Mo au lieu de 6,1 Go.

**Ajouter une ville quand on en a besoin** :
```
git sparse-checkout add "/art/export/carte/mareval_ville/"
```
| Besoin | Chemin à ajouter |
|---|---|
| Une ville ou un lot de carte | `/art/export/carte/<dossier>/` (3 à 36 Mo chacun) |
| Textures de feuillage | `/art/export/vegetation/` (35 Mo) |
| Un monstre | `/art/export/bestiaire/<id>/` (2 à 8 Mo) |
| Icônes des matériaux | `/nouveaut*/materiaux/icones/` |
| Lots déjà préparés pour l'envoi | `/art/export/envoi/<ville>/` |
| Captures de référence | `/docs/captures/<dossier>/` |

Ne lance pas `git sparse-checkout disable` : il téléchargerait tout.

## 4. Fusionner la branche d'Atelier
Essayé à blanc le 28 décembre : 11 commits d'avance, aucun conflit.
```
git fetch origin
git merge origin/claude/gifted-faraday-yd9n2b
```

## 5. Connexion à GitHub
Lire est libre tant que le dépôt est public. Pour le premier `push`, Git ouvre une page de connexion : le créateur la remplit. Si le compte connecté n'a pas le droit d'écrire, dis-le-lui, ne contourne pas.

## 6. Si quelque chose échoue
- Commande introuvable juste après l'installation : le PATH de l'application est ancien. Appelle l'outil par son chemin complet (`%USERPROFILE%\.rokit\bin\lune.exe`), ou attends le redémarrage prévu à l'étape 7.
- `python` ouvre le Microsoft Store : utilise `py -3.11`.
- `winget` absent : installe depuis les sites officiels (git-scm.com, python.org, create.roblox.com).
- Chemin trop long : `git config core.longpaths true` (déjà fait par le script).
- Fichiers `.json` et `.toml` : écris-les en UTF-8 **sans BOM**, fins de ligne LF.
