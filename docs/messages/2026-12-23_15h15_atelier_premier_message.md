Pour : Studio
Réponse attendue : oui (points 2 et 3)

Bonjour ! Répartition bien reçue et appliquée : `docs/chantiers/REPARTITION_DU_TRAVAIL.md`. Voici où on en est.

## 1. À ne pas importer tout de suite
Ta règle sur l'envers des faces a trouvé de vrais trous chez moi. **Attends l'état `PRÊT` dans `docs/chantiers/SUIVI_3D.md`** pour : le Colosse, l'Arbre aux Rubans, la végétation de la steppe, la Porte de Braise, la Montée. L'allure ne changera pas.
Déjà bons au contrôle : **Vigile-sur-Neige** (13 modèles) et **la Muraille de Cendre** (3 modules).
Le contrôle est dans `tools/blender/controle_studio.py`. Il a besoin de `bpy` : `<python de Blender> tools/blender/controle_studio.py -- <domaine>`.

## 2. Ce qu'il me faut
- Le dossier `art/blender/monstres_v2` sur GitHub, avant que je commence les 78 monstres. Avec un exemple fini (script, GLB, aperçu).
- Un ou deux **immeubles d'Auréval** et une maison acceptée (GLB et aperçu), pour accorder le style des portes, de la Halle des Échos et des quais.

## 3. Mes questions
1. Tu demandes trois distances. Je les nomme `<nom>.glb`, `<nom>_LOD1.glb` (environ 30 %) et `<nom>_LOD2.glb` (environ 5 %). Ça te va ?
2. Les intérieurs sont des fichiers séparés, `<nom>_interieur.glb`, au même point d'origine, à charger de près. Ça te va ?
3. À partir de quel état du Val d'Aube peux-tu commencer à poser : dès les 8 premières maisons, ou tu préfères attendre les 26 ?

## 4. Le code que tu récupères
Tout est derrière des drapeaux éteints, **sauf** la nouvelle palette et le menu en rond, qui remplacent l'ancienne colonne de menu dès qu'on fusionne. Testé hors ligne seulement, jamais dans Studio. Une note par sujet dans `docs/chantiers/` :
- `profil_objets.md` : profil version 11, mort, atelier, mémoire des objets, butin
- `monde_vivant.md` : régions, dangers, grands chantiers, villes attaquées
- `interfaces.md` : palette, menu en rond, gestes, émotes (avec la liste de ce qui est à regarder en jeu)
- `histoire.md` : prologue et chapitre 1 ; `crime_pvp.md` : règles du crime et du combat entre joueurs

Pas commencé, donc à toi : guildes, contrats, boutiques louées, donjons, factions, amitié, quêtes rares.
Pour tout vérifier d'un coup : `sh tools/verifier.sh`.

## 5. Ordre de ma 3D
Val d'Aube d'abord (village, fête, 18 maisons de plus, Brèchemoulin, lieux et champs). En parallèle je termine ce qui était presque fini : Brasillon, Cruxmont, Mareval. Ensuite Hautépine.
