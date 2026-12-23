# La lumière d'Orrevane : le rendu des shaders, partout dans le jeu

Consigne du créateur (23 décembre 2026) : copier **les shaders eux-mêmes**, pas les scènes des quatre images. Garder ce qui est fait, le pousser beaucoup plus loin, et **généraliser ces effets et ces couleurs à tout le jeu**.

## Ce qu'on copie : une façon de rendre la lumière
| Effet du shader | Ce qu'on voit | Moyen dans Roblox (pas de shader personnalisé, pas de ray tracing) |
|---|---|---|
| Lumière chaude, ombre froide | faces éclairées pêche ou or, ombres bleu-violet, jamais grises | `Ambient`, `OutdoorAmbient`, `ColorShift`, `ColorGradingEffect`, `ColorCorrection` |
| Soleil qui déborde | grand halo doux, contre-jours francs | `Atmosphere.Glare`, `Bloom`, disque du soleil |
| Rayons | longs, larges, doux, à travers feuillages, fenêtres, portes, clochers, grottes | `Beam` texturés, réutilisables partout où la lumière traverse quelque chose |
| Brume qui prend la couleur du ciel | dorée à l'aube, violette au soir, gris-bleu la nuit | `Atmosphere` par heure et par région |
| Eau | sombre et colorée en profondeur, reflet vif du soleil, vagues fines | réglages d'eau, reflets ajoutés ; silhouettes imitées si l'essai est concluant |
| Lumière qui rebondit | un mur blanc éclaire la rue, l'herbe verdit le bas des murs, un feu colore la pièce | peu de lumières douces sans ombre, placées par règle |
| Sources chaudes la nuit | fenêtres, lanternes, braises, champignons : petites, nombreuses, halo doux | `Neon` sombre, particules, quelques vraies lumières proches du joueur |
| Feuilles traversées | feuillage lumineux à contre-jour | teinte et transparence des cartes de feuilles |
| Ciel | dégradés riches, nuages colorés par le soleil, étoiles denses | `Sky`, `Clouds` par heure |
| Contraste | noirs profonds mais lisibles, saturation haute sans fluo | étalonnage commun à tout le jeu |

## Où l'appliquer
1. **Une base commune** à tout le jeu : même étalonnage, même chaud-froid, même halo. On doit reconnaître Orrevane en une capture, n'importe où.
2. **Les 24 heures**, sans moment terne : aube, matin, midi, or, couchant, heure bleue, nuit, pleine lune. Le plein jour doit être aussi travaillé que le couchant.
3. **Les dix régions** : la base, plus la couleur dominante, l'ombre et l'accent de chaque région (`REFONTE_CARTE.md` §6).
4. **La météo** : pluie, orage, brouillard, neige, tempête de sable, et la lumière juste après la pluie.
5. **Les villes la nuit, les intérieurs, les donjons et les grottes** : rayons par les fenêtres, poussière dans la lumière, braises, vitraux.
6. **Les personnages et les monstres** : bien détachés du décor, liseré de lumière à contre-jour si le coût le permet.
7. **L'interface** reste ivoire et or, et lisible sur toutes ces lumières.

## Règles
- **Saturation : `saturationMonde` = 1,18, valeur testée et validée par le créateur sur son téléphone** (23 décembre, 20 h 50). Ne plus l'augmenter.
- **Aucun reflet aveuglant** : ni sur les personnages, ni sur les murs clairs. Aucune surface blanche au-dessus d'environ 92 % de luminance, hors soleil et flammes ; ombres lisibles.
- **Eau** (rivières, lacs, mer), demande du créateur : un peu transparente, en mouvement, elle reflète la lumière et ce qu'on voit devant, comme un miroir d'eau. Sur son téléphone, la rivière était juste bleue, sans reflet ni forme.
- Trois niveaux de qualité : ordinateur, téléphone récent, téléphone modeste. Les couleurs restent les mêmes ; ce sont les rayons, les lueurs et les lumières qui diminuent.
- L'or vivant reste réservé au sceau (plan §1.5) : la lumière du soir est chaude, elle ne brille pas comme lui.
- On doit toujours voir où l'on marche et l'ennemi en face.
- Juger dans de vrais lieux du jeu (Val d'Aube, Colosse, routes, village), plus dans une scène qui imite les images.
- Note visée : 8,5 au moins sur huit heures et trois lieux, avec une planche avant et après.

## Point de départ, à garder
`LightingData`, `LightingRig`, `DayNight`, `LightShafts*`, `ForestGlows*`, `tools/studio/installer_lumiere_val_daube.luau`, `docs/captures/lumiere_refonte/`. Défauts connus : eau du couchant trop rouge, eau de l'aube tachetée, sol trop sombre dos au soleil à 17 h 48, lueurs trop grosses et trop rares.
