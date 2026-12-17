# Voix des PNJ (répliques parlées)

- **315 répliques en anglais** (1 à 8 mots, ≈1–2 s), générées avec ElevenLabs (modèle eleven_v4), rangées dans
  `art/audio/voix/<type_de_voix>/<voix>__<catégorie>__<texte>.mp3` : le nom du fichier décrit la réplique.
- Types de voix : vieil_homme, homme_adulte, jeune_homme, forgeron, marchand, garde, femme_adulte, vieille_femme,
  jeune_fille (3 à 5 voix chacun). Catégories : `salut`, `adieu`, `marchand` (« want to see what I have in stock? »),
  `forgeron` (« need something forged or repaired? »), `garde`, `donneur`, `habitant`.
- Trois voix sont des personnages d'origine française (anglais avec accent et mots français : « Bonjour, my friend! »,
  « Voilà ») : `JulienFR` (marchand), `OlivierFR` (garde), `LeaFR` (jeune fille). Toutes les autres : anglais seul.
- `art/audio/voix/manifest.json` : fichier → texte, voix, identifiant de génération.
- `python3 tools/audio/gen_npc_voices.py` produit `src/shared/data/NpcVoices.lua`. Ajouter les identifiants d'asset dans
  `art/audio/voix/assets.json` (`{"<fichier>": "123456"}`) après l'envoi, puis relancer le script : sans identifiant,
  la réplique reste muette.
- En jeu : `NpcVoiceController` (client) joue un salut ou une phrase de métier à l'ouverture du dialogue (délai de 20 s
  par PNJ) ; `shared/logic/NpcVoice.lua` choisit de façon déterministe le type et la voix d'un PNJ d'après son identifiant,
  son rôle et son prénom (genre).
- **À faire par toi** : envoyer les mp3 sur Roblox (Open Cloud, `tools/assets/upload.py`, clé créée par toi) puis remplir
  `assets.json`. Rien n'est vérifié dans Studio.
