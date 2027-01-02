# Magasins à part pour les profils d'essai (agent `petits_objets`), sans drapeau

Tout profil qui a son `storeName` (aujourd'hui : `tranche`) ouvre ses magasins sous `<nom>_<profil>`. Les autres profils
gardent les noms d'aujourd'hui, au caractère près.

- Fonction : `src/server/persistence/NomMagasin.lua`. Tout nouveau DataStore, OrderedDataStore, MemoryStore ou sujet
  MessagingService s'ouvre avec `NomMagasin(nom)`, sinon `tests/NomMagasin.spec.lua` échoue.
- Une ligne changée dans : BoutiqueLouee, ContratJoueur, Etage, GuildeJoueurs, ProjetsGuilde, QueteRare, Leaderboard,
  ServerCategory, ErrorTelemetry, WorldState (magasin, mémoire et sujet).
- Sauvegarde des joueurs : inchangée (ProfileStore prend déjà `ServerConfig.storeName`).
- La liste des noms du jeu est figée dans le test : n'y changer une ligne que si les données ont été déplacées.

**Rien à brancher.** Le module part avec le code (il est suivi par `tools/demarrage`).

## À regarder dans Studio
Avec `tranche` et l'accès aux API : créer une guilde, puis vérifier dans le gestionnaire de DataStores que seul
`GuildesJoueurs_v1_tranche` a bougé. Les essais faits avant ce changement restent dans les magasins du vrai jeu :
à contrôler s'il y en a eu avec l'accès aux API.

## Non testé
Rien lancé dans Roblox. Les erreurs vues en `tranche` vont désormais dans `ErrorLog_v1_tranche`, pas dans le journal du
jeu.
