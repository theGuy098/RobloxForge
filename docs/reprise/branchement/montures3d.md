# Montures : les neuf modèles 3D

Rien n'est envoyé sur Roblox. Repère du jeu : X droite, Y haut, avant -Z, studs.

| Monture | Triangles | Hauteur / garrot | Assise | Harnachement |
|---|---|---|---|---|
| `mule_de_bat` | 3904 | 6,55 / 4,10 | 0,00 ; 4,17 ; 0,12 | paniers, bât de bois, sacs |
| `jument_des_plaines` | 3849 | 6,55 / 4,44 | 0,00 ; 4,48 ; 0,06 | cuir brun, tapis bleu et jaune, sacoches |
| `etalon_de_mareval` | 3994 | 7,35 / 4,94 | 0,00 ; 4,94 ; -0,31 | marine, tapis blanc et corail, coquillage |
| `chameau_des_dunes` | 3997 | 6,68 / 4,78 | 0,00 ; 4,88 ; 0,73 | tapis rouge, pompons turquoise et safran, entre deux bosses |
| `loup_des_futaies` | 3975 | 5,85 / 4,11 | 0,00 ; 4,19 ; -0,13 | vert forêt, pommeau en bois de cerf, plaid orange |
| `cerf_des_sylves` | 3998 | 8,75 / 4,79 | 0,00 ; 4,83 ; -0,05 | feuilles, tapis vert brodé |
| `bete_des_neiges` | 3987 | 5,60 / 5,02 | 0,00 ; 4,81 ; 0,15 | feutre rouge, grelots, couchage, fanal |
| `lezard_de_brasillon` | 3855 | 4,95 / 3,88 | 0,00 ; 3,98 ; -0,80 | cuir brûlé, tapis ocre, plaques de bronze |
| `buffle_des_tourbieres` | 3934 | 5,30 / 4,41 | 0,00 ; 4,35 ; 0,26 | toile prune, roseaux roulés, deux lanternes vertes |

Chaque monture : squelette `Quadrupede` des monstres, une texture 1024. Les monstres du bestiaire n'ont été ni repris ni modifiés.

## Fichiers
- `art/blender/montures/` : `outils_montures.py` (tronc, membres, selle, étriers), un script par monture, `kit_montures.py` (construit), `controle_montures.py` (relit le GLB, le pose, assoit un cavalier).
- `art/export/montures/<id>/` : `<id>.glb`, `<id>.png`, `rig.json`.
- `art/preview/montures/<id>.jpg` : douze vues, avec et sans cavalier.
- `poses.luau` : ancien relevé des poses du bestiaire, gardé mais plus utilisé. Le contrôle lit maintenant `tools/montures/planche_cavalier.luau`, qui appelle les vraies allures du jeu (`src/shared/logic/montures/Allures.lua`).

Refaire : `bash tools/verrou_blender.sh blender -b -P art/blender/montures/kit_montures.py -- <id> --exporter`, puis `controle_montures.py -- <id> <sortie.jpg>`.

## Brancher
1. **Envoyer** les neuf GLB : aucun numéro d'asset n'existe encore (« à envoyer »).
2. Après tout nouvel export : `lune run tools/montures/generer_rigs`, qui recopie squelette, assise et harnais dans `RigsMontures.lua`.
3. Monter les Motor6D depuis `rig.json` (`C0 = CFrame.new(c0)`, `C1` identité), pièces `Monstre_<id>__<Articulation>__peau`.
4. Cavalier : bas du LowerTorso sur `cavalier.assise` (pièce `Colonne`). `harnais.pied` = dessus de l'étrier droit, `harnais.mors` = anneau du mors droit ; changer le signe de X pour la gauche.

## Contrôles
- Kit : 0 erreur ; GLB relu : noms et pivots exacts, une image ; `tools/verifier_faces.py` : 0,2 % au plus (limite 0,4).
- Planches regardées une par une : profil, face, trois quarts, cavalier, pas, galop, gros plans de la croupe et du pied.
- La fente entre croupe et dos au galop est comblée : chaque morceau du tronc a un manchon glissé sous son voisin. Une jointure fine reste visible de très près.
- Le pied du cavalier repose sur l'étrier.

## À savoir
- Environ 4 000 triangles, contre 3 000 pour les monstres : l'écart est la selle et le harnachement.
- Le pied R15 est plus large que l'étrier et le cache presque en entier.
- Vu de face, la ramure du cerf encadre la tête du cavalier ; les cornes du buffle passent près de ses mains quand il tourne la tête.
- Pas de rênes dans le modèle : elles se posent en jeu.
- **Non testé** : tout Studio (envoi, éclairage, avatars très larges, mémoire des neuf textures).
