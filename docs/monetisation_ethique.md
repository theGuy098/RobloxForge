# Monétisation éthique

> Statut : **proposition**, rien n'est en vente tant que le créateur n'a pas créé les produits sur le Creator Hub et renseigné leurs identifiants. Prix et durées sont des valeurs d'exemple à décider.

## 1. Principes

1. **Jamais de pay-to-win.** Aucun achat ne donne de puissance de combat : pas de dégâts, défense, points de vie, vitesse ou critique. Ce n'est pas une intention, c'est un test : `tests/Entitlements.spec.lua` vérifie que chaque produit est déclaré neutre et qu'aucun champ de puissance n'apparaît dans ses effets.
2. **On vend du confort et du cosmétique.** Place, onglets, emplacements, apparence.
3. **Rien de ce qui est payé n'est indispensable à la progression.** Un joueur qui ne paie jamais doit pouvoir atteindre la fin de la piste gratuite de la passe de saison.
4. **Pas de pression punitive.** Pas d'expiration qui fait perdre de l'XP ou des paliers ; les récompenses restent réclamables jusqu'à la fin de la saison.
5. **Le serveur décide.** Les droits et les reçus sont traités côté serveur, de façon idempotente.

## 2. Produits proposés

Les prix sont en Robux et ne sont que des exemples. `productId` reste vide tant que le créateur ne l'a pas renseigné.

| Clé | Type | Effet | Prix indicatif |
|---|---|---|---|
| `inventaire_plus` | Passe de jeu | +20 emplacements de sac | 250 |
| `onglet_boutique` | Passe de jeu | Onglet de boutique premium | 150 |
| `banniere_guilde` | Passe de jeu | Bannière de guilde (cosmétique) | 100 |
| `tenues_supplementaires` | Passe de jeu | +1 emplacement de sauvegarde de tenues | 120 |
| `teinture_braise` | Produit | Teinture d'armure | 60 |
| `teinture_glace` | Produit | Teinture d'armure | 60 |
| `aura_cendre` | Produit | Aura visuelle, sans effet en combat | 120 |
| `pas_brume` | Produit | Effets de pas, sans bonus de vitesse | 80 |
| `tenue_voyageur` | Produit | Tenue complète, seule l'apparence change | 200 |
| `passe_saison` | Passe de saison | Piste premium de la saison en cours | 400 |

Source de vérité : `src/shared/data/MonetisationData.lua`.

## 3. Passe de saison

- Saison de **90 jours**, **50 paliers**, un palier vaut 600 XP de saison (valeurs à calibrer).
- **Piste gratuite** : des écus à chaque palier, et un cosmétique aux paliers 5, 25 et 50.
- **Piste premium** (achetée pour la saison) : davantage d'écus, et des cosmétiques aux paliers 10, 30 et 50.
- **XP** : quatre sources (quêtes, monstres, artisanat, exploration), chacune avec un plafond journalier, pour éviter le farm qui fatigue sans rien apporter.
- **Rattrapage doux** : pendant les 14 derniers jours, l'XP gagnée est majorée de 50 %. Rien n'est retiré à personne.
- **Achat en milieu de saison** : la piste premium se réclame aussi pour les paliers déjà atteints.
- Une nouvelle saison repart à zéro, mais les cosmétiques débloqués restent acquis.

## 4. Ce que le créateur doit faire

1. Créer chaque produit sur le **Creator Hub** : game passes pour les quatre passes de jeu, developer products pour les teintures, auras, effets de pas, tenues et le passe de saison.
2. Renseigner le champ `productId` de chaque produit dans `MonetisationData.lua` (identifiant numérique fourni par Roblox). Ne pas les inventer.
3. Ajuster les prix et les durées selon la simulation économique (`docs/economie.md`).
4. Fixer la date de début de la saison 1 (`MonetisationData.season.startUnix`), puis activer la vente du passe seulement à partir de ce moment.
5. Relire `docs/conformite_roblox.md` avant toute publication payante.

## 5. Ce qui n'est pas encore branché

- Le profil joueur n'a pas encore de champ pour l'état d'achats : voir le rapport d'agent `docs/rapports_agents/W4_T4_monetisation.md`, section « Lignes de branchement ».
- L'état de la passe de saison (XP, paliers réclamés) n'a pas encore de sérialisation : il devra être stocké au même titre que les achats.
- Aucune récompense n'est appliquée automatiquement à la réclamation : le service d'inventaire devra consommer `SeasonPass.claim` et `Entitlements.grantCosmetic`.
