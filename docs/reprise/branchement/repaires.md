# Repaires et bois après le Val d'Aube (agent `repaires`)

**Drapeaux** (éteints = comme avant) : `repairesRoute`, `repairesSylve`. Ils demandent `monstresVal` pour les bêtes, `recolte` pour le bois.

## Espèces (`data/ReperesMonstresRoutes.lua`)
| Zone | Espèces (niveaux) | Lots v2, déjà envoyés |
|---|---|---|
| Brèchemoulin | mulot meunier 10-13, corbeau des moulins 11-14, loup gris 12-16 | `lot_01`, `lot_c_02`, `lot_05` |
| Route de la capitale (sud de la porte) | hérisson des digues 14-18, hibou des moulins 17-20, sanglier cuirassé 18-22 | `lot_c_02` |
| Hautépine (hors de la ville) | sanglier cuirassé 20-24, loup gris 23-27, ours brumeux 25-30 | `lot_c_02`, `lot_05`, `lot_b_01` |

**PC** : rien de neuf à envoyer. Lancer `tools/studio/installer_monstres_v2.luau` pour `lot_01`, `lot_05`, `lot_b_01`, `lot_c_02` (vérifier qu'il porte bien le numéro de `lot_c_02`) ; l'audit `monstres_val_ready` liste les `sansModele`.

Bois de Hautépine (`GatherRegions.marches_sylvestres`) : `bois_cendre` et bois de la Sylve, quatre arbres fixes à 450 studs de Maëlis, plus herbes et champignons. Brèchemoulin et la capitale avaient déjà des gisements (région `val_d_aube`).

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `repairesRoute = false, repairesSylve = false,` ; les deux noms dans `tests/FeatureFlags.spec.lua`. Rien dans `init.server.lua`.
- Pour essayer : profil `tranche`, ajouter `"repairesRoute", "repairesSylve", "terrainContinent",`. **Les deux ensemble** : un seul domaine `chasse_loin` couvre les deux ; l'un sans l'autre pose ses bêtes mais l'histoire garde ses remplaçants.
- **Avant de les mettre dans `tranche`** : `tests/ParcoursTranche.spec.lua` ne connaît que les bêtes et gisements du Val (`monde()`) ; il lui faut ceux de `Routes.zones` et de `marches_sylvestres`, sinon il échoue (« aucune bête à portée »).

## Comportement
Les bêtes des routes sont posées à moins de 380 studs d'un joueur, retirées au-delà de 540 ; au plus une douzaine autour de lui (Val : environ 33). Avec `chasse_loin`, les verrous de niveau 11 à 28 reviennent.

## Tests
`ReperesMonstres ReperesMonstresRoutes ReperesMonstresService RecolteServeur ParcoursTranche`.

## Studio, non testé
Sol écrit à temps (sinon la pose est retentée toutes les 2 s), aucune bête dans un mur ou sur la route, arbres de Hautépine posés au sol, modèles hibou / sanglier / ours animés, force et temps de chasse pour passer de 10 à 28.
Non mesuré : le contrat d'Auréval (centre-ville) est à environ 3 000 studs de la première bête, soit 3 min de marche.
