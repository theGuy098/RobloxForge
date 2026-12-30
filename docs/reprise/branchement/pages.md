# Pages « liste, fiche, un bouton » : branchement

Drapeau `pageUnique` (déjà déclaré, éteint, dans `tranche`). Éteint : pages d'aujourd'hui.

**À ajouter** (`StringsExtra.lua`, table `packs`) : `Pages = require("./textes/Pages"),`
(sans la ligne, les pages marchent quand même : `PageListeFiche.text` lit le module.)

**Fait** : boutique (Acheter/Vendre, quantité ×1/×5, vente par appui maintenu), atelier (Recettes, Consommables,
Métiers ; « Il manque 2 × ... » et où le trouver), journal (Principales/Secondaires, « Suivre »).
`ItemCompare` : modèle d'une armure = `piece.level`, comme la forge. Noms anglais (`Noms.dire`) dans ces trois pages
et dans `MarketPage`.

**Pas commencé** : page unique du marché ; entrée du lieu dans la roue (`MenuEntries` ne la fait pas). Piste : suivre
`ProximityPromptService.PromptShown/Hidden` (`ForgeOuvrir`, `AtelierOuvrir`, `MarcheOuvrir`, `CoffrePrompt`), ajouter
une entrée en tête de roue qui fait `InputHoldBegin/End` (touche `Hud.lua`). Aucune page « contrats » n'existe.

**Tests** : `PagesUniques` (long : plusieurs minutes), `PageUnique`, `InterfaceMobile`, `TextesEnDur`, `Palette`,
`lune run tools/interface/controler_tranche`.

**Studio, téléphone** : ruban des onglets, quantité, appui maintenu pour vendre, raison du blocage à l'atelier.

**Non testé** : rien vu dans Roblox ; pas d'images dessinées ; l'ancien nom du marchand n'est plus affiché.
