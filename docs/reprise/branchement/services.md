# Branchement : services des villes (coffre, passeur, Guilde, Liens, marché)

## Profil `tranche` (`ServerConfig.lua`, réservé au pilote)
- `features`, ajouter : `"coffres",` `"passeurs",` `"guilde",` `"reputation",`
- `services`, ajouter `MarketService` (il n'a pas de drapeau ; sans lui, rien ne répond au marché) :
  `services = with({ "AntiCheatService", "ErrorTelemetryService", "MarketService" }, PLAYER_SERVICES),`
- Aucune autre ligne : remotes, textes et démarrages sont déjà en place.
- Ajouter `coffres` avec `passeurs` : les deux partagent `textes/Marche`.

## À ne pas encore ajouter
`pvp`, `crime`, `prison`, `trade` : hors de ce lot (gardes, cellules, essai à deux joueurs : voir PROGRES).

## Ce qui a changé
- Passeur : refus en combat, au départ et à l'arrivée (rien n'est payé). « Combat » = arme sortie (`Sheathed` faux).
- Comptoir de la Guilde au Val (-178, 7068) en plus de la Tour, à 12 000 studs. La page s'ouvre aussi par le menu.
- Invites du marché et de la Guilde en anglais pour les joueurs en anglais.
- `tests/ServicesVille.spec` : deux guichets attendus au lieu d'un.

## Limites connues
- Liens : 8 habitants liables écrits sur 40 (contenu à écrire) ; adhésion à une faction après la quête `c1_01`.
- Guilde : contrats du Val d'Aube seulement (données d'une seule région).
- Passeur : ne mène qu'aux villes déjà visitées ; un joueur neuf n'a aucune destination.
- Combat dans les 12 premières secondes après apparition non détecté. Correction (pas à moi) :
  `CombatActionService.setSheathed`, comparer `GetAttribute("Sheathed") == sheathed` (l'attribut vaut nil au début).
- Marché : l'achat attend au dépôt de la ville (voulu), à reprendre dans l'onglet Dépôt.

## Tests
`lune run tools/lune/run_tests --seulement ServicesParcours ServicesVille MobilierServices Coffres Passeurs GuildeService ReputationService Market`
Après les lignes ci-dessus : `DemarrageEssai`, `FeatureFlags`, `WiringStatic`.

## Dans Studio (rien n'y a été vu)
Les quatre points au Val (hauteur, invites à 10 studs, meubles 3D), voyage vers Brèchemoulin, pages sur téléphone.
