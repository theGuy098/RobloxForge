# Diagnostic sur téléphone : mode d'emploi

Cette surcouche affiche dans le jeu les avertissements et erreurs récents, avec quelques statistiques.
Elle sert quand on teste sur téléphone et qu'on ne peut pas lire la fenêtre Output de Studio.

## Ouvrir et fermer

- **Téléphone** : quatre appuis rapides dans le coin haut-gauche de l'écran (80 × 80 px), en moins de 2 secondes.
  Même geste pour refermer.
  Attention : le bouton de menu se trouve au même endroit. Chaque appui l'ouvre aussi, c'est normal.
- **PC** : la touche **F9**, ou cinq clics dans le coin haut-gauche.

L'overlay est masqué par défaut. Tant qu'il est masqué, il ne coûte rien : aucune mise à jour n'est faite.

## Lire l'en-tête

Exemple : `31 fps · 412 Mo · bas · Aureval · 120,4,-310`

| Champ | Signification |
|---|---|
| `31 fps` | Images par seconde, moyenne des 90 dernières images (environ 1,5 à 3 secondes) |
| `412 Mo` | Mémoire utilisée par le client |
| `bas` | Préréglage de qualité actif : `tres_bas`, `bas`, `moyen` ou `haut` |
| `Aureval` | Zone où se trouve le personnage (`?` si elle n'est pas encore connue) |
| `120,4,-310` | Position arrondie du personnage (x, y, z) |

Un `?` signifie que la valeur n'est pas encore disponible, pas forcément une panne.

## Lire les lignes

Chaque ligne a la forme `[E] 12 s message`.

- `[E]` (rouge) : erreur. `[W]` (ambre) : avertissement. `[I]` (gris-bleu) : message `[RobloxForge]` imprimé.
- `12 s` : il y a 12 secondes. Au-delà d'une minute, on lit `3 min`, puis `2 h`.
- `×14` en fin de ligne : le même message est apparu 14 fois. Les répétitions ne sont pas listées une à une.
- Les messages les plus anciens sont en haut, les plus récents en bas.

## Boutons

- **Copier** : affiche le texte complet (en-tête et lignes) dans une zone sélectionnée.
  Sur téléphone, un appui long permet de copier, et le clavier s'ouvre. Un appui en dehors de la zone revient à la liste.
  Le presse-papiers n'est pas accessible depuis le jeu, d'où cette zone.
- **Effacer** : vide la liste affichée. N'efface rien côté serveur.
- **Fermer** : masque l'overlay.

## Me transmettre une capture

1. Ouvrir l'overlay et, si besoin, reproduire le problème.
2. Appuyer sur **Copier**, puis faire une capture d'écran de l'écran (ou copier le texte et le coller dans le message).
3. M'envoyer la capture avec une phrase sur ce que tu faisais et ce qui s'est passé.

## Limites

- **Les erreurs du serveur ne s'affichent pas sur le client.** Elles sont enregistrées par
  `ErrorTelemetryService` dans le DataStore `ErrorLog_v1`, avec un résumé par jour (UTC). Aucune donnée personnelle n'y est écrite.
  Ce résumé n'a pas d'écran dans le jeu. Pour le lire, il faut accéder au DataStore par le code.
  Pour les erreurs serveur pendant un test sur PC, la fenêtre Output de Studio reste la référence.
  Je n'ai pas pu vérifier le chemin « Creator Hub → Analytics → Errors » : à confirmer avant de s'y fier.
- Une erreur survenue avant le démarrage de la surcouche (au tout premier chargement) n'est pas captée.
- Un même message peut apparaître deux fois si Roblox le signale par deux canaux à moins d'une seconde d'intervalle.
  Le compteur `×N` regroupe alors les deux.
- Les erreurs sont transmises au serveur au plus une par seconde, et chaque message distinct une seule fois par session.
  Le serveur limite lui aussi le débit : en cas de rafale, une partie des messages n'est pas transmise, mais reste affichée ici.
- La zone affichée est lue sur l'intitulé de zone à l'écran. Si cet intitulé change de structure, la zone affiche `?`.
- Rien de ce qui concerne l'affichage n'a été testé sur un téléphone réel : la logique est testée sous Lune,
  l'interface reste à valider sur appareil.

## Avant un essai Studio : drapeaux et test de fumée

Cette surcouche n'est pas derrière un drapeau : elle est toujours chargée. Les fonctions récentes, elles, sont
activées ou coupées dans `ServerConfig.features`.

- Pour voir l'état de chaque drapeau sans ouvrir Studio : `lune run tools/lune/check_flags`. Le tableau indique
  les drapeaux actifs et marque « risqué » ceux qui n'ont pas encore été validés en Studio.
- Le test de fumée (`tools/studio/smoke_test.luau`) vérifie aussi que les modules de chaque drapeau **actif** se
  chargent sans erreur. Il ne démarre rien : un drapeau actif dont le module casse apparaît en « ÉCHEC ».
- Les drapeaux risqués restent à `false` par défaut. La suite `tests/FeatureFlags.spec.lua` échoue si l'un d'eux
  est activé, pour que l'activation soit un choix délibéré.
