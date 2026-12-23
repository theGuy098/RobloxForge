# Urbanisme : une ville, deux villages, trois parvis

Plans : `art/preview/premium/villes/plan_<lieu>.png`. Données : `VillePlanData.lua`. Générateur : `VillePlan.lua`.

## 1. Quel lieu devient la ville

Mesures sur le relief recalculé hors ligne (`ReliefLocal`, égal au terrain posé sur 144 points, à 2 studs constants près,
compensés dans la formule). « Lissé » : relief adouci sur 32 studs, 1,1 stud de retouche moyenne.

| Lieu | Terre (r 290) | Pente < 0,25 brute | lissée | Contraintes |
|---|---:|---:|---:|---|
| Brèchemoulin | 100 % | 92 % | 100 % | plateau à 36, fleuve à l'est, cité de forge déjà close |
| Anse-aux-Mouettes | 99 % | 99 % | 99 % | apparition des nouveaux joueurs, camp de gélatins à 230 studs |
| Port-de-Mareval | 88 à 94 % | 85 à 91 % | 88 à 94 % | la mer coupe le tiers sud dès 200 studs |

**Brèchemoulin devient la ville ; Anse et Mareval deviennent des villages.** Anse a le meilleur sol, mais tout nouveau
joueur y apparaît : la ville la plus lourde y chargerait en premier, sur téléphone, et le joueur n'aurait plus rien à
découvrir. Brèchemoulin a un sol suffisant, une enceinte, et le nom de « cité de forge » (`docs/zones.md`).

| Lieu | Centre | Rayon | Bâtiments | Rues | Parcs | Champs |
|---|---|---:|---:|---:|---:|---:|
| Brèchemoulin (ville) | 262, -645 | 440 x 409 | 256, dont 14 publics | 34 | 30, dont 3 petites places | 30 |
| Anse (village) | -40, 272 | 202 | 93 | 23 | 3 | 46 |
| Mareval (village) | -604, 570 | 196 | 86 | 15 | 5 | 36 |

Surface réelle par immeuble, rues, cours et parcs compris : environ 2 200 studs carrés (emprises de 28 de profondeur).
Quatre quartiers : vieille ville (dans l'enceinte repoussée de 122 à 156 studs), marchands, forges, quartier haut ; une
petite place au coeur de chacun. Files mitoyennes bout à bout, immeubles d'angle aux carrefours, bâtiments publics sur les
places et les grands axes. Au-delà de 280 bâtiments, il faudrait une seconde ville ou des emprises plus petites.

**La carte reste à 3 072 studs** : les trois lieux y tiennent. Agrandir toucherait la minimap, le relief cuit et
`LocalWorldData.span`, sans suffire aux grands bâtiments (voir 2).

## 2. Trois parvis pour les bâtiments de l'utilisateur

Ses trois bâtiments mesurent 1 120 x 1 500, 2 240 x 2 240 et 2 520 x 2 680 studs : ils ne tiennent pas dans cette carte et
iront dans des lieux séparés (à décider avec lui). La ville garde trois parvis plats de 120 x 120, chacun au bout d'un
grand axe. Le portail ou la façade se pose sur le bord arrière (+Z local), tourné vers la ville.

| Parvis | Centre | Orientation (yaw) | Situation |
|---|---|---:|---|
| Nord | 354, -1062 | 180 | bout de la Rue du Nord, taillé dans le pied de la montagne |
| Couchant | -205, -708 | -90 | bout de la Rue de l'Ouest, encadré de bâtiments publics |
| Midi | 406, -222 | 0 | bout de la Chaussée du Sud, encadré de bâtiments publics |

## 3. Repaires et camps

- Les 10 camps fixes sont évités (contrôle automatique « dans le repaire »). `epouvantail_cendre` (-100, -896) touche la
  lisière nord-ouest de la ville : le plan le contourne.
- Repaires de créatures rares à déplacer, car ils sont dans la ville : `crocodile_violet_herbe` (320, -400),
  `mante_geode_bouche` (114, -529), `chauve_souris_geode` (612, -485), `golem_duo_noir_blanc` (-90, -633),
  `phenix_eventails` (187, -800), `dragon_lune_orange` (544, -953) ; en lisière : `golem_pierre_bleu` (-14, -314).
- Le plus simple : dans `tools/monde_gen/21_creatures_rares.luau`, remplacer `VILLES` par
  `{ { 262, -645, 520 }, { -40, 272, 270 }, { -604, 570, 260 } }` et relancer.

## 4. Affichage sur téléphone

Budget : 240 000 triangles de décor. Pire point parmi les rues, pire regard, champ de 100 degrés, bâtiments seuls :

| Îlots complets à moins de | Ville : triangles | Ville : pièces | Anse | Mareval |
|---|---:|---:|---:|---:|
| 130 studs (qualité basse) | 52 703 | 252 | 25 667 | 26 526 |
| 180 studs (qualité haute) | 70 260 | 276 | 37 910 | 38 906 |
| partout, sans version lointaine | 331 450 | 729 | 79 545 | 73 230 |

Ces chiffres sont calculés d'après le catalogue ; rien n'est mesuré sur un téléphone.

1. **Maintenant : versions `_loin` échangées par îlot.** 89 îlots en ville, 110 studs de côté au plus, un modèle par
   îlot avec `Proche`, `Vitres` et `Loin`. `VilleLodController` échange 4 îlots au plus par quart de seconde. Aucune
   dépendance au streaming ni à une fonction en bêta.
2. **Ensuite : `StreamingEnabled` et SLIM.** C'est la voie recommandée par Roblox (page `workspace/streaming/slim`,
   18 décembre 2026) : un modèle SLIM par groupe de modèles voisins. Elle exige le streaming, un lieu publié et Team
   Create, et reste en bêta. Les îlots sont déjà découpés pour elle : `SLIM = true` dans `30_villes.luau`. Les vitres
   sont à part, car SLIM exclut les pièces modifiées en jeu (éclairage de nuit). Correctifs : `streaming_correctifs.md`.
3. Un maillage envoyé une seule fois puis copié se dessine en un appel : garder peu de modèles, réutilisés.

## 5. Poser une ville

1. `python tools/monde_gen/villes_catalogue.py` : lit les JSON et les GLB, écrit `VilleCatalogue.lua`.
2. `lune run tools/monde_gen/villes_plan` puis `python tools/monde_gen/villes_apercu.py` : contrôles, empreinte, images.
3. Importer les lots dans `ServerStorage.ModelesVilles`, tels quels.
4. `tools/monde_gen/30_villes.luau`, un lieu à la fois : `verifier`, `terrain`, `ranger`, `poser` ; `annuler` remet tout.
   Reporter l'empreinte relue dans `EMPREINTE` : le script refuse un plan différent de l'image.
5. Relancer `tools/studio/relief_bake.luau` et `tools/studio/pnj_controle.luau`.

Une nouvelle livraison de modèles change le plan et l'empreinte : refaire les étapes 1 et 2.
