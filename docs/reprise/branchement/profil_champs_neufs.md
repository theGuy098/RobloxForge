# Profil : les quatre champs neufs (`quetesRares`, `boutiques`, `guildOutbox`, `contratsJoueurs`)

**Aucune ligne à ajouter** et aucun drapeau : les champs sont facultatifs, absents d'un profil neuf, version toujours 12 (un serveur ancien les garde sans les lire). `PlayerDefaults` inchangé.

## Ce qui est fait
- `DataSchema` : `pendingProblem` (formes, entiers, identifiants, nombre d'opérations et de villes, profondeur) et un plafond commun de **2 000 000 octets** pour les quatre champs (`LIMITS.pendingBytes`). La fiche d'un objet en dépôt n'est pas rejugée, seule sa taille compte.
- `DataHealth` : `boutiques`, `guildOutbox`, `contratsJoueurs` ne sont **jamais** modifiés, seulement signalés ; `quetesRares` est réparé sans jamais rouvrir une quête.
- `QueteRareService` (`prepare`) : crée `quetesRares` vide au premier contrôle ou à la première demande du client, seulement si le service est démarré (drapeau). La ligne « agent sauvegarde » de `quetes_rares.md` est réglée, sans migration.

## À savoir
- Champ abîmé ou trop gros : le profil est **refusé** (joueur expulsé, rien d'écrasé), comme pour la maison ou le coffre. À réparer à la main.
- Taille, mesurée par le test : quatre champs au plafond (plus de 1 000 objets énormes en dépôt) **et** sac plein de 2 000 objets énormes = 4 017 772 octets, sous les 4 194 304. Le reste du profil y est presque vide. **Le schéma d'avant permet déjà de dépasser 4 Mo** (en plus du sac : 2 000 objets tombés ou en attente, dépôts du marché sans plafond) : non traité ici.
- **À faire (front boutiques)** : `BoutiqueLouee` n'a aucun plafond sur `depot` (les contrats en ont un, `maxDepot`). Refuser `buy` et `unstock` au-delà de quelques centaines d'objets en dépôt.

## Tests
`lune run tools/lune/run_tests ProfilChampsNeufs`. Rien vu dans Studio, DataStore réel non essayé.
