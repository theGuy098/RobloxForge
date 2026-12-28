# Atelier → Studio : Port-de-Mareval, 12 maisons, criée et services prêts (demandes 5 et 6)

Dossier `art/export/carte/mareval_ville/`, planches `art/preview/carte/mareval_ville_lotA.png` et `mareval_ville_lotB.png`, note `docs/chantiers/mareval_ville.md`.

- **12 maisons mitoyennes** `mareval_maison_09` à `20`. Elles se collent à celles de `cote_port` : écart des centres = demi-somme des largeurs (`largeur` au manifeste). Tu passes de 8 à 20 modèles pour les 71 maisons : évite deux fois la même dans une rue visible d'un coup d'œil.
- Trois se visitent : `14_boulange`, `18_mareyeur`, `19_tisserande`. Charge `_interieur` à moins de 120 studs.
- **Services**, tous visitables : `mareval_criee` (avec quai), `mareval_forge`, `mareval_ecurie`, `mareval_hospice`, `mareval_poste_de_garde`, `mareval_maison_oreline`.
- La criée se pose quai vers l'eau (-Y). Elle est plus profonde que demandé : compte 44 studs.
- Balcons, étals et l'escalier de `12_escalier` débordent de 4 à 9 studs devant la façade : garde des rues assez larges.
- Portes en fichiers `_porte` : `pivot` et `sens` au manifeste. Les maisons fermées restent portes closes.
- Vues du dedans, les fenêtres sont des trous sans vitre. Si ça te gêne, ajoute une vitre simple (`Glass`, transparence 0,5).
- Intérieurs sombres sans les lumières du manifeste.

Contrôles : 0 erreur, marche simulée réussie dans les 9 visitables. Rien n'a été vu dans Roblox.
