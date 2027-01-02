# Quêtes des régions, chapitres 4 à 8 (drapeau `quetesRegions`, avec `story` et `chapitre4`)

28 quêtes facultatives, 4 par lieu, chez des habitants posés par les chapitres : enquête, escorte, réparation,
choix, objet, métier. Textes au serveur. Retour à la ville : +15 de réputation (sauf Dernier-Feu, sans bannière).
Récompense : moyenne des quêtes secondaires existantes de niveau voisin.

## Quêtes secondaires déjà là (données `SideQuestData`)
| Lieu | Nombre (niveaux) | Nouvelles (niveaux) |
|---|---|---|
| Selvent | 0 | 4 (59-70) |
| Cantelame | 40 (10-114) | 4 (79-92) |
| Vigile-sur-Neige | 36 (20-139) | 4 (109-121) |
| Cruxmont | 36 (15-89) | 4 (127-154) |
| Feuillancre | 0 | 4 (130-155) |
| Brasillon | 36 (20-158) | 4 (142-158) |
| Dernier-Feu | 0 | 4 (167-194) |
Les anciennes (chasse, récolte, message) sont données par les personnages de la carte, pas par ceux du récit.

## Lignes du pilote
- `ServerConfig.lua`, features : `quetesRegions = false,`. Rien d'autre (ni remote, ni texte partagé, ni client).
- Code : `server/histoire/QuetesRegions.lua` (données), `shared/logic/QuetesRegions.lua`, branché dans
  `StoryService` (point à toucher, journal, repère) et `QuestService` (`sideTarget`).
- Avancement dans `data.sideQuests` (profil inchangé) ; compte dans la limite de 5 quêtes secondaires.

## Fonctionnement
Près de l'habitant (à 8 studs de lui), le bouton de geste du récit propose la demande ; une à la fois par lieu, après
la quête du chapitre qui le fait rencontrer. Le métier demandé devient un geste simple si la récolte lointaine
(`recolte` + `recolteRegions`) ou la forge (`forgeGestes`) est éteinte.

## Vérifié / pas vérifié
- `tests/QuetesRegions.spec.lua` 8/8 : habitants, quêtes du récit, métiers présents dans la région, récompenses,
  chaque quête finie avec chaque réponse.
- `StoryService` n'est pas exécuté en test (types et Selene seuls). Rien vu dans Studio : les points sont des
  décalages autour de l'habitant (escortes jusqu'à 320 studs), sol, eau et murs à contrôler.
- La forge demandée à Brasillon suppose une enclume à portée de marche.
- Les textes sont à relire par le créateur.
