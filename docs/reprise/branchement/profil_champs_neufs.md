# Profil : les quatre champs neufs (`quetesRares`, `boutiques`, `guildOutbox`, `contratsJoueurs`)

**Aucune ligne à ajouter** et aucun drapeau : les champs sont facultatifs, absents d'un profil neuf, version toujours 12 (un serveur ancien les garde sans les lire). `PlayerDefaults` inchangé.

## Ce qui est fait
- `DataSchema` : `pendingProblem` (formes, entiers, identifiants, nombre d'opérations et de villes, profondeur). La longueur et la taille des dépôts ne font pas refuser (voir `plafonds.md`). La fiche d'un objet en dépôt n'est pas rejugée.
- `DataHealth` : `boutiques`, `guildOutbox`, `contratsJoueurs` ne sont **jamais** modifiés, seulement signalés ; `quetesRares` est réparé sans jamais rouvrir une quête.
- `QueteRareService` (`prepare`) : crée `quetesRares` vide au premier contrôle ou à la première demande du client, seulement si le service est démarré (drapeau). La ligne « agent sauvegarde » de `quetes_rares.md` est réglée, sans migration.

## À savoir
- Champ abîmé (mauvaise forme) : le profil est **refusé** (joueur expulsé, rien d'écrasé), comme pour la maison ou le coffre.
- Plafonds des dépôts, écus dus et calcul de taille : `plafonds.md`.

## Champ `felure` (éclats de la Fêlure)

Facultatif, absent d'un profil neuf, version toujours 12. Contrairement aux champs en attente ci-dessus, un champ abîmé **ne fait jamais
refuser** le profil (voir `dangers_felure.md`). Tests : `Rift`.

## Tests
`lune run tools/lune/run_tests ProfilChampsNeufs`. Rien vu dans Studio, DataStore réel non essayé.
