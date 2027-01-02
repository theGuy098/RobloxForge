# Ressenti de combat (drapeau `ressentiCombat`, éteint)

## État trouvé
- `HitFeelController` (secousse, arrêt d'image, halo, chiffres) n'est appelé par personne : ni démarré, ni alimenté. Laissé tel quel.
- En jeu aujourd'hui : `CombatFx` (impacts, chiffres), `AnimPlayer.freeze` en mêlée, réaction de recul selon la vie perdue,
  secousse `VfxPlayer.shake` sur critique et parade, sons de parade, blocage et critique. Aucune vibration.

## Ajouté (`logic/RessentiCombat` + `controllers/RessentiCombatController`)
| Moment | Quand | Écran | Secousse | Arrêt | Son ajouté | Vibration |
|---|---|---|---|---|---|---|
| parfait | son coup critique | or | déjà en jeu | 0,07 s | déjà en jeu | 0,6 |
| parade | parade réussie | bleu clair | déjà en jeu | 0,1 s | déjà en jeu | 0,7 |
| esquive | coup évité pendant l'esquive | turquoise | non | non | vent | 0,4 |
| final | son coup abat la cible | clair | 0,45 | 0,12 s | quake | 1 |
| subi | 3 % de vie perdue ou plus | rouge, selon la perte | selon la perte | non | pierre | selon la perte |

Réglages respectés : `ReducedMotion` (ni secousse ni arrêt, éclat à moitié), `VfxShake`, `VfxFlash`, `Vibration`
(nouveau bouton dans les options du menu, drapeau allumé seulement ; non sauvegardé).
Serveur (`CombatActionService`, drapeau allumé seulement) : `killed` dans les coups et un événement `dodged`. Aucun dégât changé.

## Lignes pour le pilote
`ServerConfig.features` (et `FeatureFlags.spec`) :

    ressentiCombat = false, -- coup parfait, parade, esquive, coup final et dégât reçu : écran, secousse, vibration

`init.client.lua`, après les autres `startOptional` :

    startOptional("ressentiCombat", "RessentiCombatController", function()
    	return require(script.controllers.RessentiCombatController)
    end)

## Non prouvé
Rien essayé dans Studio ni sur téléphone. La vibration (`HapticEffect`, forme d'onde sur mesure) n'a pas pu être
vérifiée ici : si elle ne fait rien, l'appel est protégé et silencieux. Réglage des forces à faire à la main.
Une mort par brûlure ou poison ne donne pas de « coup final ».
