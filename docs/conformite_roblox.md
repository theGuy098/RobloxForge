# Conformité Roblox : checklist

> Cette checklist est une aide de travail, **pas un avis juridique**. Chaque règle citée ci-dessous doit être vérifiée sur la documentation officielle Roblox à jour (Creator Hub, politiques de la plateforme) avant publication. Les noms exacts des écrans et des exigences changent : ne pas se fier à cette page pour un détail de procédure.

## 1. Classification d'âge

- [ ] Remplir le questionnaire de classification d'âge du Creator Hub à partir du contenu réel : violence (combat, sang, boss), langage, thèmes sombres (le lore a des thèmes de chute et de guerre).
- [ ] Refaire le questionnaire après chaque ajout de contenu sensible (nouveaux boss, nouveaux chapitres).
- [ ] Vérifier que la description de l'expérience correspond à la classification.

## 2. Argent réel et achats

- [ ] Ne proposer **aucun** achat en argent réel en dehors des Robux (pas de lien vers un paiement externe, pas de code à acheter ailleurs qui débloque du contenu payant).
- [ ] Ne demander aucune donnée de paiement dans le jeu.
- [ ] Vérifier les règles actuelles sur les ventes entre joueurs et les échanges avant d'ouvrir le marché joueur (suggestion 62).

## 3. Coffres payants et probabilités

- [ ] Si un coffre payant existe, publier les **probabilités de chaque récompense** dans l'interface, avant l'achat. Vérifier la forme exacte exigée par la documentation officielle.
- [ ] Privilégier la vente directe d'objets cosmétiques : c'est plus simple à rendre transparent et ne soulève pas la question des mécaniques aléatoires payantes.
- [ ] Les reçus de traitement doivent être idempotents (voir `src/shared/logic/Receipt.lua`) : un même achat n'est jamais accordé deux fois.

## 4. Voix générées par IA

- [ ] Mentionner l'usage de voix générées par IA dans la description ou les crédits, selon ce qu'exige la politique Roblox en vigueur.
- [ ] Vérifier les licences du fournisseur de voix et conserver la preuve des droits d'usage commercial.
- [ ] Les répliques sont anodines (voir `docs/voix_pnj.md`) : vérifier qu'aucune réplique ne tient de propos inappropriés.

## 5. Signalement et modération

- [ ] Le système de signalement de Roblox doit rester accessible en jeu. Vérifier l'emplacement exigé dans la documentation actuelle.
- [ ] Le chat passe par le filtrage de Roblox. Ne jamais contourner ce filtre, ni afficher un texte joueur non filtré.
- [ ] Documenter un contact de signalement dans la page de l'expérience si la plateforme l'exige.

## 6. Protection des mineurs

- [ ] Vérifier les réglages de confidentialité et de chat par défaut pour les comptes jeunes, selon les règles actuelles.
- [ ] Aucune collecte de données personnelles au-delà de ce que Roblox fournit ; pas de données personnelles dans le code ou les journaux.

## 7. Publicité et contenu trompeur

- [ ] La page de l'expérience et les descriptions de produits ne doivent pas promettre un avantage de jeu : c'est aussi la base du principe « jamais de pay-to-win ».
- [ ] Les visuels promotionnels correspondent au jeu réel.

## 8. Avant publication

- [ ] Toutes les règles ci-dessus ont été vérifiées sur la documentation officielle, avec la date de vérification : ____
- [ ] Les identifiants de produits sont renseignés et testés en Studio (ce dépôt ne peut pas le tester seul).
- [ ] Un achat de test a été réalisé sur un compte de test, avec restauration après redémarrage du serveur.
