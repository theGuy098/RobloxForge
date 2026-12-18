# Crédits et mentions légales

> Document de travail, **pas un avis juridique**. Les licences et conditions d'usage des outils et services cités
> doivent être relues par le créateur avant la publication (date de vérification : ____).

## 1. Crédits

- **Voix des personnages** : voix de synthèse générées par IA (outil ElevenLabs, modèle eleven_v4). Les répliques
  sont listées dans `docs/voix_pnj.md`. Aucune voix n'est celle d'une personne réelle identifiable.
- **Effets sonores** : produits par le code du projet (`tools/sfx/`, synthèse procédurale). Aucun échantillon
  sonore tiers n'est connu dans le dépôt, à confirmer (voir §3).
- **Modèles 3D et art** : produits dans le projet (`tools/blender_headless/`, `art/`), à partir des scripts et
  des modèles du dépôt. Les références visuelles sont des inspirations, non des éléments copiés (voir
  `docs/references_visuelles.md`).
- **Plateforme** : Roblox et ses marques appartiennent à leurs titulaires respectifs.

## 2. Outils utilisés (tels que listés dans le dépôt)

| Outil | Rôle | Source dans le dépôt |
|---|---|---|
| Roblox Studio | Édition et test du jeu | `docs/installation.md` |
| Rojo | Synchronisation du code vers Studio | `rokit.toml` |
| Wally | Gestion des dépendances Luau | `rokit.toml` |
| Selene | Analyse statique (lint) | `rokit.toml` |
| StyLua | Formatage du code | `rokit.toml` |
| Lune | Exécution des tests hors Studio | `rokit.toml`, `tools/lune/` |
| luau-lsp | Vérification de types | `rokit.toml`, `tools/typecheck.ps1` |
| Blender (ligne de commande) | Modèles 3D et export glTF | `tools/blender_headless/`, `docs/art_pipeline.md` |
| ElevenLabs | Génération des voix | `docs/voix_pnj.md`, `tools/audio/` |
| Python | Scripts d'outillage et simulations | `tools/`, `simulations/` |

Les versions exactes sont dans `rokit.toml`. Chaque outil reste soumis à sa propre licence.

## 3. Liste de contrôle des licences (à compléter par le créateur)

- [ ] **Polices** : aucune police tierce n'est identifiée dans le dépôt. À confirmer, et noter la licence si une police est ajoutée.
- [ ] **Sons** : aucun échantillon tiers connu (les effets sont synthétisés). À confirmer pour tout fichier audio ajouté à la main.
- [ ] **Modèles tiers** : aucun modèle tiers connu dans le dépôt. À confirmer pour tout modèle importé (y compris depuis un catalogue).
- [ ] **Voix ElevenLabs** : vérifier les conditions du forfait utilisé (usage commercial, mention éventuelle) et conserver la preuve des droits. Voir aussi `docs/conformite_roblox.md`, §4.
- [ ] **Outils** : vérifier la licence de chaque outil du §2 pour l'usage prévu (publication d'un jeu).
- [ ] **Politique Roblox** : vérifier sur la documentation officielle, à jour, la mention exigée pour les voix générées par IA et les règles d'attribution.
- [ ] **Noms et crédits de personnes** : aucun nom de personne ou de société n'est écrit ici. Ajouter les crédits d'équipe ou de contributeurs seulement si le créateur les fournit.

## 4. Texte type pour la page de l'expérience

« Les voix des personnages sont des voix de synthèse générées par IA. Les effets sonores et une partie des
modèles 3D ont été produits pour ce jeu. »

Le créateur valide ou adapte ce texte après la vérification du §3.
