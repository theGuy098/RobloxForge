# Guidage vers l'objectif de la quête principale

Drapeau : `ServerConfig.features.guide` (coupé par défaut, dépend de `quests`). À valider en Studio avant activation.

## Ce que le joueur voit

- Une **flèche au bord de l'écran** pointe vers l'objectif courant de la quête principale, avec le secteur
  (N, NE, E, SE, S, SO, O, NO en FR) et la distance en mètres.
- Quand le trajet est long et qu'un **lieu déjà découvert** possède un passeur qui rapproche nettement de la
  cible (gain minimal 1500 studs), la flèche pointe ce **passeur** et le texte indique « trajet gratuit ».
- Une **note de niveau** s'affiche si la quête est au-dessus du niveau du joueur (marge de 3 niveaux), ou si le
  joueur dépasse nettement le niveau conseillé.
- Un bouton **Guidage : activé / désactivé** masque tout. Le réglage vaut pour la session : il n'est pas encore
  sauvegardé (l'étape « settings » du profil n'est pas appelée).

## Règles

- **Aucune pénalité** : pas de temps limité, pas d'XP ni d'écus retirés par le guidage.
- **Trajet gratuit** : seulement vers le lieu que le guidage propose, seulement pour un lieu découvert, et calculé
  côté serveur à partir de la position réelle du joueur. Le client ne peut pas obtenir un trajet gratuit en
  choisissant un autre lieu.
- Les objectifs `gather` et `craft` n'ont pas de lieu fixe : pas de flèche.
- La flèche désactivée ne coupe pas le trajet gratuit : c'est une règle de voyage, pas un affichage.

## Où c'est dans le code

| Rôle | Fichier |
|---|---|
| Logique pure (direction, cible, passeur, note de niveau) | `src/shared/logic/Guide.lua` (tests : `tests/Guide.spec.lua`) |
| Charge `guide` dans `QuestState`, règle du trajet gratuit | `src/server/services/QuestService.lua` |
| Branchement de la règle au paiement du passeur | `src/server/services/NpcService.lua` (`setGuidedRule`, `onTravel`) |
| Flèche, panneau, bouton | `src/client/ui/GuideHud.lua` (démarré par `startOptional("guide", …)`) |
| Textes | `src/shared/data/Strings.lua`, `StringsEn.lua` (clés `guide_*`) |

## Limites connues

- Non testé en Studio : le HUD et la règle serveur ne sont pas exécutés par Lune. La logique l'est.
- Pas de marqueur sur la carte agrandie ni sur la minimap : seulement la flèche d'écran.
- Le réglage Guidage n'est pas persisté entre les sessions.
- Les objectifs de l'intrigue par chapitres (`StoryChapters`) ne sont pas guidés : seule la quête principale l'est.
