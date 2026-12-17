# Bible UI de RobloxForge

Cette bible décrit l'interface telle qu'elle est écrite dans le code (`src/client/ui/`). Les valeurs
viennent de `Theme.lua`, de `PageManager.lua` et des composants existants ; rien n'est inventé. Les
ratios de contraste sont calculés selon WCAG 2.x (formule de luminance relative).

Ce qui est écrit ici est une règle d'usage. Ce qui manque dans le code est noté dans « Écarts à corriger ».

## 1. Principes

- **Lisibilité d'abord.** Un texte doit être lisible sur un téléphone tenu à une main, en extérieur.
- **Hiérarchie claire.** Un seul titre par écran, des libellés courts, des informations secondaires en
  couleur atténuée.
- **Style unique.** Parchemin, cuir et encre, comme la boîte de dialogue du premier slime. Un nouvel écran
  reprend ces couleurs au lieu d'en inventer.
- **Tactile par défaut.** Toute cible cliquable fait au moins 44 px (`Theme.touchSize`).
- **Mouvement sobre.** Les animations sont courtes et désactivables (voir section 6).

## 2. Couleurs

Source : `Theme.colors` dans `src/client/ui/Theme.lua`. N'utiliser que ces valeurs dans les écrans.

| Rôle | Nom Theme | RVB | Usage |
|---|---|---|---|
| Fond d'écran | `backdrop` | 20, 14, 10 | Voile derrière les pages (transparence 0,45) |
| Papier | `panel` (PARCHMENT) | 233, 220, 190 | Fond des fenêtres et des pages |
| Papier foncé | `panelAlt` (PARCHMENT_DARK) | 218, 201, 166 | En-têtes, lignes de liste, barres vides |
| Cuir | `accent` / `stroke` (LEATHER) | 110, 72, 44 | Bordures, boutons neutres |
| Encre | `text` (INK) | 38, 26, 16 | Texte principal sur papier |
| Crème | `cream` (CREAM) | 245, 240, 225 | Texte sur boutons et fonds sombres |
| Texte atténué | `muted` | 128, 102, 78 | Indications, sous-titres, textes secondaires |
| Réussite | `good` | 88, 128, 70 | Achat, équipé, bouton « + » |
| Échec | `bad` | 160, 62, 48 | Fermeture « X », erreur, bouton « - » |
| Avertissement | `warn` | 190, 128, 52 | Message d'attention |

### Rareté

Source : `Theme.colors.rarity` et `ItemLore.rarities`. Le contour de rareté est posé par `RarityFrame`.

| Rareté | RVB | Contour (RarityFrame) |
|---|---|---|
| Commun | 110, 98, 84 | Aucun contour |
| Rare | 44, 98, 168 | Bleu |
| Épique | 124, 62, 168 | Violet orné, dégradé, gemmes aux coins |
| Légendaire | 196, 116, 32 | Doré texturé, double bordure |

Le contour ne doit pas être le seul moyen de reconnaître une rareté : le nom de l'objet doit aussi être lisible sans couleur.

### Contrastes mesurés

| Couple (texte sur fond) | Ratio | Verdict (texte normal, 4,5 : 1) |
|---|---|---|
| Encre sur papier | 12,48 | Bon |
| Encre sur papier foncé | 10,41 | Bon |
| Crème sur cuir | 7,02 | Bon |
| Crème sur échec (bad) | 5,71 | Bon |
| Atténué sur papier | 3,93 | Insuffisant pour le texte normal (acceptable en 18 px et plus) |
| Échec sur papier | 4,79 | Bon |
| Réussite sur papier | 3,36 | Insuffisant |
| Crème sur réussite | 4,02 | Insuffisant |
| Avertissement sur papier | 2,44 | Insuffisant |
| Crème sur avertissement | 2,91 | Insuffisant |

Règles qui en découlent :

- Un message d'avertissement ou de réussite ne se lit jamais seul sur le papier : le mettre sur un fond
  foncé (encre sur papier foncé, crème sur cuir) ou en gras et en 18 px minimum.
- Le texte atténué sert aux compléments, jamais à une information nécessaire à l'action.
- Une couleur ne suffit jamais à transmettre une information : ajouter un libellé ou une icône.

## 3. Typographie

Source : `Theme.fonts`.

- **Titres** : `Enum.Font.Fondamento` (`Theme.title`, 22 px). Un titre par page.
- **Corps** : `Enum.Font.SourceSansSemibold` (`Theme.label`). `Theme.label` remonte toute taille inférieure à
  15 px à 15 px : un libellé demandé en 12, 13 ou 14 s'affiche en 15. C'est le plancher réel des textes.
- **Boutons** : police des titres, 17 px (`Theme.button`).
- Tailles demandées dans le code : 22 (titre), 18 (libellé principal), 16 (libellé de réglage), 14 (note) ;
  les valeurs 12 et 13 de la liste des classes et de `StatusBar` sont remontées à 15 par `Theme.label`
  (sauf les étiquettes créées directement avec `TextLabel`, comme dans `StatusBar`, qui gardent 13 px).

Taille du texte réglable (0,9 / 1 / 1,15 / 1,3, voir `AccessibilityData.textScales`) : les tailles ci-dessus
sont les tailles de base. Un écran doit rester lisible en 1,3 et ne pas couper un libellé.

## 4. Formes et espacements

- **Rayons** : 12 px pour une fenêtre et son en-tête (`PageManager`), 10 px pour une carte parchemin
  (`Theme.parchment`), 8 px par défaut (`Theme.corner`), 6 px pour un bouton (`Theme.button`), moitié de la
  hauteur pour une barre de progression.
- **Contours** : 2 px en cuir par défaut (`Theme.stroke`), 3 px pour une carte parchemin, 1,5 px en encre
  sur les boutons.
- **Marges** : 14 px de marge intérieure pour le contenu d'une page (`Theme.padding`), 8 px entre les
  éléments d'une liste (`Theme.listLayout`), 6 px entre deux boutons côte à côte.
- **En-tête de page** : 46 px de haut, contenu décalé de 54 px.

### Dimensions des fenêtres (`PageManager.register`)

| Support | Taille | Taille minimale | Taille maximale |
|---|---|---|---|
| Ordinateur | 62 % × 72 % | 320 × 260 | 820 × 640 |
| Tactile | 94 % × 80 %, décalée de 32 px sous la barre de menu | 240 × 200 | 820 × 640 |

## 5. Tailles tactiles et cibles

- Cible minimale : **44 × 44 px** (`Theme.touchSize`). Un bouton « X », « + » ou « - » respecte cette taille.
- Espace entre deux cibles : 6 px minimum.
- Une ligne de liste qui contient un bouton fait au moins 56 px de haut (44 px de bouton et 12 px de marge).
- Les zones de frappe ne se recouvrent pas. `MainMenu` bloque le clic hors des boutons pour qu'il
  n'atteigne pas le jeu.

## 6. Mouvement

Source : `PageManager`.

- Ouverture d'une page : 0,22 s. Fermeture : 0,15 s. Le fond s'estompe, la fenêtre glisse de 12 px et passe
  de 96 % à 100 % d'échelle.
- Les animations sont coupées si `GuiService.ReducedMotionEnabled` est vrai, ou si
  `PageManager.animationsEnabled` vaut `false`. La page Réglages expose ce second réglage.
- Aucun clignotement, aucun effet qui se répète sans fin dans l'interface. Les effets de combat
  (`VfxController`) sont hors de cette bible.

## 7. Composants réels

Chaque composant ci-dessous existe dans `src/client/ui/`. Ne pas en créer un nouveau sans vérifier qu'aucun
ne répond au besoin.

| Composant | Rôle | Règle d'usage |
|---|---|---|
| `Theme` | Couleurs, polices, rayons, bordures, boutons, barres | Point d'entrée de tout le style |
| `PageManager` | Pages plein écran, une seule ouverte à la fois, raccourcis | Enregistrer chaque page avec `register` |
| `RarityFrame` | Contour de rareté autour d'une icône | Appeler `apply`, jamais dessiner le contour à la main |
| `ItemIcon` | Icône d'objet (miniature, pictogramme, niveau, quantité) | Pour toute icône d'objet, dans l'inventaire, les boutiques, le marché, la forge |
| `StatusBar` | Barre du bas : niveau, classe, argent, XP, vie et énergie | Ne pas dupliquer ses barres |
| `SkillBar` | Compétences 1 à 4 (touches 1-4 et pavé numérique) | Boutons carrés de la taille du bouton tactile |
| `ArmorSkillBar` | Compétences d'armure (Z, X, Y) | Même gabarit que `SkillBar` |
| `CombatHud` | Affichage du combat | Lire le fichier avant d'y ajouter un élément |
| `BossBar` | Barre de vie du boss | Suit le boss trouvé à proximité (`findBoss`) |
| `DialoguePanel` | Dialogue avec un PNJ | Ouvert par l'événement `NpcOpen` ; ferme par `DialoguePanel.close` |
| `LootToast` | Notification de butin | Écrit le nom de l'objet et de la matière (`itemName`, `materialName`) |
| `ZoneTitle` | Titre de zone | Affiché lors d'un changement de zone |
| `Minimap` | Carte réduite | Affichage seul, sans action du joueur |
| `MainMenu`, `MenuView`, `MenuScene`, `MenuLighting`, `MenuCharacter` | Écran d'accueil, options et crédits | Ne pas réutiliser pour un écran de jeu |
| `Cinematic` | Séquences cinématiques | Passable : clic, toucher ou Espace |
| `VfxPreview`, `WeaponPreview`, `InventoryDoll` | Aperçus 3D dans les pages | Taille fixe, pas de rotation automatique |

Pages (`src/client/ui/pages/`) : `ArsenalPage`, `CharacterPage`, `ClassesPage`, `DestinyPage`,
`ForgePage`, `InventoryPage`, `MarketPage`, `ShopPage`, `TestPage` (Studio seulement), `WorkshopPage`, et
`SettingsPage` (réglages audio et accessibilité).

## 8. Checklist de revue d'écran

À cocher avant de valider un nouvel écran ou une modification :

1. Les couleurs viennent de `Theme.colors` ou de `Theme.colors.rarity`. Aucun `Color3.fromRGB` en dur.
2. Un seul titre (`Theme.title`) ; les libellés passent par les textes du jeu.
3. Chaque cible tactile fait au moins 44 px.
4. Aucun texte sous 15 px hors barres et étiquettes d'icônes.
5. Le texte tient en taille 1,3 : pas de coupure, pas de chevauchement.
6. Les messages d'avertissement et de réussite respectent les règles de contraste (section 2).
7. Une information n'est jamais portée par la couleur seule (libellé, icône ou forme en plus).
8. Une rareté se lit en commun, rare, épique et légendaire, y compris en daltonisme (palette de remplacement).
9. L'écran a une seule action principale, mise en valeur par `Theme.colors.good` ou `Theme.colors.accent`.
10. Les animations s'arrêtent avec le réglage de mouvement réduit.
11. La page se ferme avec la croix et avec son raccourci clavier, comme les autres pages.

## 9. Écarts à corriger

Ces points sont connus et ne sont pas résolus par cette bible :

- **Palettes de daltonisme** : `AccessibilityData.palettes` existe et est testée (écart ΔE ≥ 20 en
  simulation), mais aucun écran ne l'applique encore. `RarityFrame`, `StatusBar`, `Theme.colors` restent
  sur la palette normale.
- **Taille du texte** : l'option est gardée (attribut `Acces_textScale`), mais `Theme.label` ne la lit pas.
- **Sous-titres des voix** et **contraste élevé** : options gardées, pas encore appliquées.
- **Couleurs en dur** dans `StatusBar` (`CREAM`, `GOLD`, `SHADOW` et autres `Color3.fromRGB`) : à
  rapatrier dans `Theme.colors`.
- **Contrastes insuffisants** relevés en section 2 (avertissement, réussite) : à corriger sur les messages.
