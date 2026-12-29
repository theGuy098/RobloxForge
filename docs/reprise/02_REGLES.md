# Règles

## Toujours demander au créateur avant
1. Rendre le jeu **public**.
2. **Supprimer** définitivement : modèle, dossier de la place, branche, fichier non sauvegardé, version.
3. **Dépenser** (Robux, abonnement, service payant).
4. **Creuser le terrain** pour les donjons géants (`creuser = true` est sans retour) ou créer une autre place.
5. Changer un réglage de sécurité ou de compte, en dehors de l'activation du MCP qu'il a demandée.
6. Partager une donnée personnelle.
7. Pousser de force, réécrire l'historique git, changer la visibilité du dépôt.

## Déjà permis
- **Dit dans ce chat, le 28 décembre** : installer Studio et les outils, computer use, activer le MCP de Studio.
- **Noté par l'ancienne session** (`docs/refonte/REVEIL.md`, points 7 et 10) : publications **privées** régulières pour son téléphone, envoi des assets du jeu sur son compte, étapes techniques réversibles. Fais-lui confirmer en une phrase avant ta première publication et ton premier envoi, puis continue sans redemander.

## Secrets
- Il tape lui-même mots de passe et codes. Ne les demande jamais dans le chat, ne les lis pas à l'écran, ne les note nulle part.
- L'envoi d'assets passe par `open_cloud_invoke` : **aucune clé d'API n'est nécessaire**.
- Le dépôt est **public** : avant chaque push, `python -I tools/verifier_secrets.py origin/phase-0/setup..HEAD`. Jamais de transcription, de `.claude/` (hors `skills`), d'e-mail ni de capture montrant un compte.
- Secret d'auteur (plan directeur §3) : aucun nom d'instance, de fichier ou de texte envoyé aux joueurs ne révèle l'histoire à l'avance.

## Décisions du créateur
- **La 3D vient d'Atelier.** Studio ne fait que de petits assets rapides (texture, icône, petit objet simple), avec Sonnet 5.6 : limites dans `10_SEUIL_DE_QUALITE.md` §4. Tout le reste : une demande à Atelier, puis tâche suivante, sans attendre. Cela assouplit la règle du 27 décembre.
- **Juste au-dessus du seuil de qualité, pas plus** : `10_SEUIL_DE_QUALITE.md`. S'applique au code, aux interfaces et à la 3D.
- **Monstres** : la première génération est retirée du jeu ; les 38 sont la référence de détail ; les 127 nouveaux ne se retouchent pas.
- Pas d'arbre en boules, pas d'ancien modèle « en attendant ».
- **Tout est solide**, sans mur invisible, portes libres (4 × 8 studs).
- Le 27 décembre : priorité à **la carte**. Le 28 : **tout le jeu avance**, et des sous-agents continuent la carte. Les deux avancent donc ensemble.
- Barres de vie en 3D autour des personnages, marque sur le bras, stats automatiques, arbre infini : `GUIDE_INTERFACES_ET_JEU.md`.
- Saturation figée à 1,18. Pas de reflet aveuglant. Eau un peu transparente et mouvante.
- Jour de 6 minutes, nuit de 2.
- Interface : aucun chevauchement sur téléphone, sinon pas de publication.
- Le dépôt GitHub reste identique au dossier local. Il veut voir des **captures** à chaque étape.
- Ses 140 fiches de monstres sont l'affaire d'Atelier, qui en a livré 127 : `docs/monstres/selection_fiches.md`.

## Budget
Règle du créateur, 28 décembre au soir : **aucun plafond de sous-agents**. Vider la limite de 5 heures est accepté. On économise autrement :
1. **le bon modèle** : Haiku 5.5 pour lire, Sonnet 5.6 pour les systèmes et les interfaces, Opus 5.6 pour l'animation et la 3D (`09_EQUIPE.md` §2) ;
2. **le bon niveau** : juste au-dessus du seuil, deux passes (`10_SEUIL_DE_QUALITE.md`) ;
3. **rien deux fois** : une fiche par lot, des journaux à jour, des commits fréquents ;
4. des consignes et des rapports courts, une capture par vérification utile.
