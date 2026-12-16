# Progression : niveaux, XP, stats (phase 4)

Règles chiffrées : `docs/design_systemes.md` §1 à §3. Ce document décrit l'implémentation et comment la vérifier.

## Où est quoi
| Rôle | Fichier |
|---|---|
| Chiffres (source : `simulations/params.json`) | `src/shared/data/ProgressionData.lua` |
| XP requise, XP d'un monstre, écart de niveau, gain d'XP | `src/shared/logic/Progression.lua` |
| Valeur de stat, plafond 60 %, répartition, réattribution, avancements, effets | `src/shared/logic/Stats.lua` |
| Service serveur (gain, montée, remotes) | `src/server/services/ProgressionService.lua` |
| Prototype gris (zone, 3 camps de slimes) | `src/server/services/GreyboxService.lua` |
| Panneau de test | `src/client/ui/DebugHud.lua` |
| Textes visibles | `src/shared/data/Strings.lua` |

## Garanties vérifiées
- **Aucun chiffre en double** : `tests/Consistency.spec.lua` compare le Luau à `params.json` et aux valeurs exportées par `python simulations/export_reference.py` (XP exacte sur 1100 niveaux, stats, avancements, écart de niveau, réattribution, effets). Si `params.json` change : relancer l'export, puis les tests.
- **Temps de grind** : un joueur simulé qui tue des monstres de son niveau atteint le niveau 100 en ≈ 61 h (écart < 1 % à la courbe pour les niveaux 50, 100 et 300).
- **Gain relatif d'un point** identique du niveau 1 au niveau 500.
- **Plafond de 60 %** appliqué par le serveur ; un profil qui le dépasse est refusé au chargement (`DataSchema`).
- Le client ne choisit ni la cible, ni les dégâts, ni l'XP : seulement « j'attaque » et « j'ajoute 1 point à telle stat ».

## Prototype gris : comment jouer
1. Lancer `rojo serve` puis Play dans Studio (voir `README.md`).
2. Un panneau affiche niveau, XP, Écus, points et les 6 stats avec un bouton « +1 ».
3. Clic ou toucher (ou bouton Attaquer) : frappe le slime le plus proche (portée 14 studs). Les dégâts suivent la Force.
4. Camps : niveau 1 (près du départ), niveau 5 (au fond), niveau 10 (à gauche). Respawn en 6 s. Un slime de niveau 1 donne 7 XP ; le niveau 2 demande 440 XP (≈ 63 slimes, ≈ 10 min au rythme de référence).
5. Outil de test (Studio seulement) : `DebugGrantXp` donne de l'XP pour vérifier les montées sans attendre.

## Limites connues
- Les slimes sont immobiles et n'attaquent pas : le combat réel arrive plus tard.
- Au-delà du niveau 300, l'avantage d'un build spécialisé continue de croître (question ouverte 20).
- Rien de tout cela n'a été exécuté dans Studio : seuls la logique pure (Lune), le typage strict, le lint et la construction du lieu sont vérifiés.
