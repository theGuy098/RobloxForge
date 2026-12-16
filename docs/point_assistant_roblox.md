# Orrevane : point complet pour l'Assistant Roblox (10/12/2026)

## Mode d'emploi (pour toi, pas pour l'Assistant)

1. Dans Studio, ouvre la place **orrevane** (celle qui est en ligne). Vérifie que le plugin **Rojo est déconnecté** et ne clique pas sur « Connect » : Rojo effacerait tout ce que l'Assistant modifie dans les scripts.
2. Copie les blocs **un par un**, dans l'ordre. Commence toujours par le **Prompt 0**. Dans une nouvelle conversation avec l'Assistant, recolle le Prompt 0 avant de continuer.
3. Attends qu'il ait fini et teste (bouton Play) avant de coller le suivant. Si quelque chose casse : colle le prompt « En cas de bug » à la fin.
4. Enregistre souvent (Ctrl+S).
5. Quand on reprendra ensemble, dis-moi simplement « j'ai bossé avec l'Assistant » : je récupérerai ses changements **avant** de reconnecter Rojo.

Ordre conseillé : 0 → 1 (état) → 2 à 7 (map) → 8 à 13 (interfaces) → 14 (optimisation).

---

## Prompt 0 : contexte et règles (à coller en premier)

```text
Tu reprends mon jeu Roblox "Orrevane", un RPG premium (16+, PC et mobile) inspiré des mécaniques de l'anime Overgeared, dans un monde original (n'utilise aucun nom d'Overgeared). Un autre assistant (Claude Code) l'a construit. Je suis débutant et je parle français : réponds en français, simplement.

STYLE VISUEL : anime paisible, esprit Sword Art Online. Stylisé, pas photoréaliste, mais qualitatif et agréable : couleurs douces et lumineuses, végétation animée, fleurs, pétales qui tombent lentement.

PRIORITÉ ACTUELLE : uniquement la MAP (textures, lumière, reflets, relief) et les INTERFACES.

ARCHITECTURE (à respecter) :
- ReplicatedStorage.Shared.data = données (chiffres, listes, textes dans Strings) ; Shared.logic = règles pures.
- ServerScriptService.Server.services = logique serveur. Le client ne décide jamais d'un gain, d'un achat ou de dégâts.
- StarterPlayer > StarterPlayerScripts > Client : ui (interfaces) et controllers (effets, sons, animations).
- ServerStorage.Docs = documents du jeu. ServerStorage.Assets.Kit et .Boutiques = modèles 3D des bâtiments (ne pas renommer).
- Échelle : 1 stud = 1 mètre.

RÈGLES :
1. Lis les scripts concernés AVANT de modifier. Modifie le moins possible, ne réécris pas ce qui marche.
2. Les textes affichés vont dans Strings, les chiffres dans Shared.data.
3. Budget mobile : vérifie les performances ; effets seulement près de la caméra.
4. N'insère aucun modèle ni script du Creator Store sans me demander.
5. Après chaque tâche : lance un test Play, lis la console, corrige les erreurs, puis résume en 5 lignes.
6. Note chaque changement (date, scripts modifiés, ce qui reste) dans un ModuleScript ServerStorage.AssistantWork.Journal.

Confirme que tu as compris et ne modifie rien pour l'instant.
```

## Prompt 1 : état du jeu (à coller en deuxième)

```text
Voici l'état actuel du jeu.

FAIT ET VU EN JEU :
- Menu d'arrivée : scène au coin du feu, titre ORREVANE, boutons Jouer / Personnalisation (bientôt) / Options / Crédits (MainMenu, MenuScene, MenuView, MenuLighting, MenuCharacter).
- Continent de 60 km de rayon (le premier, d'autres viendront), terrain généré à l'exécution autour des joueurs (TerrainService, ContinentData, Relief, MapLayout).
- Zone de départ : village, cerisiers, fleurs, pétales, eau turquoise (VegetationController, SceneryStyle).
- Région de hautes montagnes avec 4 villages perchés et chemins (HighVillageService). Village Nid-d'Aigle vérifié vers (-15500, 275, 19000).
- Ville de Brèchemoulin (0, 40, 48000) avec les vrais modèles 3D et des devantures de 5 métiers (CityService, CityPlan, BuildingKit, ShopfrontData). 50 fps sur un PC lent.
- Pont qui se construit tout seul vers (716, 20, 57950) (BridgeService, BridgeAnimator).
- Finition "Rupture de la trame". Barre de compétences (touches 1 à 4).
- 762 PNJ (quêtes, marchands, habitants, passeurs), monstres qui poursuivent et attaquent.
- Pages : Inventaire (I), Personnage (C), Classes (K), Forge (F), Atelier (J), Marché (M), Test (T).

FAIT MAIS PAS VÉRIFIÉ :
- Les sons (43 sons, SfxController) : jamais écoutés.
- Les zones d'attaque au sol, 7 des 8 finitions, 3 villages perchés sur 4, la montée à pied des chemins, le mobile, la vente/achat au marché entre 2 joueurs.

PAS ENCORE FAIT :
- Remparts, tours, portes, moulin, décors, arbres, armes, monstres et PNJ sont encore en formes provisoires (modèles Blender prêts sur mon PC, pas importés).
- Interfaces au style parchemin, animations d'ouverture, carte du monde.
- Quêtes rares/épiques/légendaires, autres continents, personnalisation du personnage.

Lis les scripts principaux pour vérifier que tu t'y retrouves, et fais-moi un résumé court. Ne modifie rien.
```

---

# PARTIE MAP

## Prompt 2 : lumière et ambiance

```text
Améliore la lumière du monde pour un rendu anime paisible et un peu réaliste, sans alourdir le jeu. Roblox n'accepte pas de shaders personnalisés : utilise ses outils natifs.
- Vérifie le mode d'éclairage (Future ou l'équivalent actuel) et propose un réglage plus léger pour mobile.
- Règle Atmosphere, Sky, Clouds, ColorCorrection, Bloom léger et SunRays léger.
- Règle EnvironmentDiffuseScale et EnvironmentSpecularScale pour des reflets naturels.
- Ombres douces, ciel bleu doux, lointain légèrement voilé.
Le réglage actuel est peut-être appliqué par script (cherche SceneryStyle, TerrainService et MenuLighting) : modifie au bon endroit pour qu'il ne soit pas écrasé au lancement.
Fais une capture avant et après au village de départ et à Brèchemoulin.
```

## Prompt 3 : reflets sur l'eau et le verre

```text
Ajoute des reflets visibles mais légers sur l'eau et le verre.
- Eau du terrain : WaterReflectance, WaterTransparency, WaterWaveSize, WaterWaveSpeed, couleur turquoise douce.
- Fenêtres des bâtiments : les pièces nommées "vitre" (modèles dans ServerStorage.Assets.Kit, couleur posée par CityService). Donne-leur un matériau Glass ou une SurfaceAppearance avec un reflet doux. Garde-les opaques pour la performance.
- Fontaines (tag OrreWater) et métaux (pièces "fer") : léger reflet.
Il y a des milliers de fenêtres : évite tout ce qui coûte par pièce (pas de lumière ni de script sur chacune). Mesure les fps à Brèchemoulin avant et après ; si on perd plus de 10 %, allège.
```

## Prompt 4 : textures du terrain

```text
Le terrain doit avoir un vrai style peint, pas le rendu Roblox par défaut.
- Crée des MaterialVariant stylisés (générés avec ton outil de matériaux) pour : herbe, herbe fleurie, chemin de terre, pavés, roche de montagne, neige, sable.
- Assigne-les au terrain via MaterialService et règle les couleurs avec Terrain:SetMaterialColor (palette douce).
- Les textures doivent se répéter sans motif visible et rester lisibles de loin.
Fais un seul matériau d'abord (l'herbe), montre-moi une capture, et attends mon accord avant les autres.
```

## Prompt 5 : textures des bâtiments

```text
Ajoute des textures aux bâtiments du kit (ServerStorage.Assets.Kit et .Boutiques). Les pièces sont nommées selon leur matière : mur, toit, pierre, bois, vitre, encadrement, volets, fer. La couleur vient de la palette de BuildingKit, posée par CityService : garde ce système.
- Utilise des MaterialVariant stylisés : enduit peint (mur), tuiles (toit), pierre taillée, planches (bois).
- Change le matériau dans CityService selon le nom de la pièce, pas pièce par pièce à la main.
- Fais d'abord murs et toits, capture dans une rue de Brèchemoulin, puis attends mon accord.
```

## Prompt 6 : relief

```text
Travaille le relief pour qu'il soit plus beau et plus varié, sans casser la carte.
Contraintes : les villes, villages, routes et le fleuve de ContinentData ne bougent pas ; chaque ville garde sa zone plate ; chaque chemin reste praticable à pied (pente douce).
À améliorer dans TerrainService.sample et Relief (le terrain est une fonction mathématique de la position) :
- montagnes aux formes moins rondes : crêtes, falaises, vallées, au lieu de dômes ;
- collines et petits détails dans les plaines ;
- bords de rivière et côtes plus naturels ;
- rochers et herbes au pied des falaises.
Vérifie en jeu à (-15500, 300, 19000), (-13500, 90, 23500) et au village de départ, et monte à pied un chemin de montagne pour vérifier qu'on ne reste pas bloqué.
```

## Prompt 7 : vie et détails de la map

```text
Rends la map plus vivante, surtout les zones de départ, avec calme et retenue.
- Davantage de variété : arbres, buissons, massifs de fleurs, rochers, souches, clôtures, lanternes.
- Tout ce qui est végétal bouge doucement au vent (regarde VegetationController et MapAnimController, ne crée pas de doublon).
- Papillons, oiseaux, lucioles la nuit, pétales et feuilles rares et lents.
- Rien sur les chemins, rien qui flotte ou traverse le sol.
Tout cela côté client, seulement près de la caméra.
```

---

# PARTIE INTERFACES

## Prompt 8 : thème commun parchemin et cuir

```text
Toutes les interfaces doivent avoir la qualité et le style de la boîte de dialogue du premier gélatin (slime) dans l'intro : script Client > ui > Cinematic.
Référence exacte de ce style : fond parchemin RGB(233,220,190), bordure cuir RGB(110,72,44) épaisse de 3, coins arrondis 10, onglet cuir portant le nom en haut à gauche, texte encre RGB(70,48,30), police Fondamento.

Tâche : refais le module Client > ui > Theme (aujourd'hui sombre et bleu, police Gotham) avec ce style, en gardant les mêmes noms de fonctions pour ne rien casser.
- Parchemin, cuir, coutures, coins en métal, boutons façon cire ou cuir, survol et clic animés.
- Titres en Fondamento ; petits chiffres dans une police très lisible.
- Textures générées (parchemin, cuir) utilisées avec ImageLabel en 9-slice.
- Lisible sur téléphone : zones tactiles d'au moins 40 pixels.
Chaque écran garde sa personnalité (la forge n'a pas la même forme que le sac), mais la même famille visuelle. Commence par Theme et la page Inventaire, montre-moi une capture, attends mon accord.
```

## Prompt 9 : ouverture animée du sac

```text
Quand j'ouvre l'inventaire (touche I ou bouton), je veux voir un sac s'ouvrir : un sac en cuir apparaît, le rabat se soulève, les objets arrivent dans des cases. Fermeture : l'inverse, plus rapide.
- Durée : 0,45 s à l'ouverture, 0,25 s à la fermeture, avec un son de cuir.
- On peut cliquer pendant l'animation, et rappuyer sur I ferme tout de suite.
- Crée un module réutilisable d'animations d'ouverture, que PageManager appelle selon la page.
Scripts : Client > ui > PageManager et pages > InventoryPage.
```

## Prompt 10 : la carte du monde

```text
Crée une carte du monde (touche N, plus un bouton dans la barre du bas).
Animation : le personnage sort une carte pliée de sa poche et elle se déplie à l'écran (0,6 s).
Contenu : le continent dessiné à l'encre sur parchemin (côtes, fleuve, routes, montagnes, villes et villages d'après Shared.data.ContinentData et MapLayout), ma position avec une flèche, les noms des lieux, zoom (molette ou pincement) et déplacement.
Les passeurs et le voyage rapide restent gérés par le serveur : la carte affiche seulement.
```

## Prompt 11 : les autres pages

```text
Applique le nouveau thème et une animation d'ouverture propre à chaque page, une page à la fois, avec une capture après chacune :
- Personnage (C) : un carnet qui s'ouvre, portrait à gauche, statistiques à droite.
- Classes (K) : un grimoire dont les pages tournent.
- Forge (F) : une enclume, un coup de marteau et des étincelles révèlent le panneau.
- Atelier (J) : un plan de travail qui se déroule comme un parchemin.
- Marché (M) : un volet d'étal qui se relève.
Réutilise le module d'animations. Ouverture de 0,6 s au maximum.
```

## Prompt 12 : HUD et dialogues

```text
Mets au même style : le HUD en haut à gauche (niveau, XP, écus), la barre des boutons en bas, la barre de compétences, les boîtes de dialogue des PNJ (DialoguePanel) et les notifications.
Les dialogues des PNJ doivent ressembler à la boîte de l'intro : parchemin, onglet au nom du PNJ, texte qui s'écrit lettre par lettre, clic pour finir la phrase.
Le HUD doit rester discret et ne pas cacher le paysage. Teste en format téléphone.
```

## Prompt 13 : menu d'arrivée

```text
Harmonise le menu d'arrivée (MainMenu, MenuView) avec le thème parchemin/cuir, sans toucher à la scène au coin du feu. Ajoute dans Options deux cases : "Secousses de caméra" et "Flashs lumineux", qui règlent les attributs VfxShake et VfxFlash du joueur (false = désactivé).
```

---

## Prompt 14 : vérification et optimisation (après la map et les interfaces)

```text
Fais le tour du jeu et mesure : fps et mémoire au village de départ, à Brèchemoulin et en montagne, console sans erreur, interfaces testées sur téléphone dans le simulateur d'appareils. Mon PC est lent (pas de carte graphique) : 50 fps à Brèchemoulin est notre référence, ne descends pas en dessous de 40. Donne-moi la liste des problèmes trouvés avant de corriger.
```

## Prompt « En cas de bug »

```text
Il y a un problème : [décris ce que tu vois, et colle les lignes rouges de la console].
Cherche la cause dans les scripts avant de modifier quoi que ce soit, explique-la en deux phrases, puis fais la plus petite correction possible et teste-la. Si ta dernière modification a cassé quelque chose, annule-la.
```

---

## Pour la prochaine session avec Claude Code

- Récupérer dans le dépôt les scripts modifiés par l'Assistant (lire `ServerStorage.AssistantWork.Journal`) **avant** de relancer `rojo serve` et de reconnecter.
- Dépôt : `C:\Users\Utilisateur\Documents\RobloxForge` (branche `phase-0/setup`, rien de commité). Derniers tests : 384 passés.
- Place en ligne privée : universe 10783870364, place 137621574860810.
- Assets importés : kit 18/24/30/38 et boutiques (`tools/studio/organize_kit.luau`). Les meshes importés sont tournés d'un demi-tour.
- Restent à importer : arbres, repères de ville, décors, armes, monstres, PNJ et modules PNJ (script de rangement à écrire pour `ServerStorage.Assets.Pnj`).
- Reporté : quêtes rares à légendaires, serveurs par continent, cosmétiques, finitions en PvP.
- À trancher : butin sur monstres ordinaires, nombre de compétences par rareté, chiffres du marché, critique à 12 %.
