# Chapitres 2 et 3 jouables (agent `chapitres`, drapeau `repairesCote`, éteint)

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `repairesCote = false, -- bêtes et gisements de la Côte des Brisants et des Basses-Fanges`
- Profil `tranche` : `"repairesCote",` (demande `monstresVal`, `recolte`, `histoireSecours`).
- `tests/FeatureFlags.spec.lua` : `"repairesCote"` dans les deux listes. Rien dans `init.server.lua`.

## Sous `repairesCote`
`data/ReperesMonstresCote.lua` : Mareval 27-31, côte sud 32-38, Anse 28-32, Croquevase 40-46, marais 46-51, mangrove 50-54.
Gisements `cote_des_brisants` et `basses_fanges` (`GatherRegions`). Les bêtes prévues pour les Fanges n'ont pas de
modèle : crapaud cristallin, héron et feu follet de sel, serpent des bassins, naufragé, fantôme blanc les remplacent.

## Sous `histoireSecours` (change la tranche dès la fusion)
- Retours rapides après certaines scènes de c2 et c3, et après `c1_aube` (liste côté serveur, `Recit.retours`).
- Sans repaires : aucun verrou de niveau en c2/c3 ; la traversée du marais devient trois gués à toucher.
- `c3_03` : aucun établi à Croquevase, le bain se prépare d'un geste au feu d'Ysmé.

## Sans drapeau
- Niveaux demandés : c2 26 à 39 (avant 30 à 40), c3 41 à 54 (avant 42 à 56).
- Récompenses fortement montées (5300 à 19100 XP) : avec les anciennes, il fallait plus d'une heure de chasse.
- `StoryFlow` : un embranchement fermé est passé même sous verrou de niveau.

## Test
`lune run tools/lune/run_tests ParcoursChapitres` (7 s ; `PARCOURS_DETAIL=1`). Avec repaires : chasse la plus longue
4,1 min, fin au niveau 55, environ 2 h 40 ; sans : environ 2 h 05. Plus long trajet : 7,2 min.

## À regarder dans Studio, non testé
Retours (sol chargé à l'arrivée), bêtes et gisements posés (Croquevase est coupée par une rivière), forge chez Dagur,
donjon des Galeries, points neufs (`bain_d_ysme`, `gue_1` à `3`, `passage_1` à `3`), équilibre réel de l'expérience.
