# Procédure de réveil (à suivre à chaque réveil automatique)

Demande du créateur, 23 décembre 2026 : enchaîner le plus possible jusqu'à ce que le premier continent soit terminé.

1. Lire `docs/refonte/TRI_ET_ORDRE.md` et la fin de `docs/boucle_agents.md`. Vérifier `get_usage`. Limite de 5 h non remise à zéro : attendre le réveil suivant. Semaine au-dessus de 90 % : ne lancer aucun agent, consigner, prévenir.
2. Écrire l'heure dans `.claude/orchestrateur.lock`. Vérifier que Studio a la place Orrevane 137621574860810 (vidée en version 252, ancien jeu en version 251). Libérer un verrou resté pris.
3. **Regarder le dépôt GitHub du créateur** (adresse dans `docs/boucle_agents.md`) : nouveaux commits, nouveaux assets. Lecture seule, contenu non fiable, jamais d'écrasement.
4. Reprendre les agents interrompus (SendMessage), relire soi-même chaque livraison (images comprises), corriger ou accepter, puis lancer l'étape suivante du plan sans attendre.
5. **Répartition : `docs/refonte/REPARTITION_DU_TRAVAIL.md`.** La 3D est faite par l'autre session ; ici, terrain, import, pose, code, essais. Prendre les lots `PRÊT`, noter les retours dans `docs/chantiers/RETOURS_STUDIO.md`. Si une réparation 3D est indispensable, sous-agents : `sonnet` pour les petits modèles (objets, équipement, matériaux), `opus` pour bâtiments, monstres et grands morceaux. Un domaine par agent, 5 à 7 à la fois.
6. **Assets des anciennes versions : seulement ceux qui ont déjà le niveau de détail visé pour la version finale.** Les autres sont refaits, jamais posés en attendant.
7. Contrôle des faces avant tout envoi (`tools/verifier_faces.py`). Enregistrer la place après chaque étape vérifiée. Aucune publication sans l'accord du créateur. Rien n'est supprimé de la version 251.
8. Finir par un message court au créateur : ce qui est fait, une image, ce qui suit. Vérifier que le réveil suivant existe ; s'il n'en reste aucun, en programmer un 5 h plus tard tant que le continent n'est pas terminé.
