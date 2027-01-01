# Fiche 44 : documents (lot 44)

Source : `docs/analyse/REGISTRE.csv` lignes 1287 à 1376 (90 fichiers). Lu en entier : `feuille_de_route.md`, `economie.md`, `monetisation_ethique.md`, `installation.md`, `mentions_legales.md`, `equilibrage_correction.md`, `guidage.md`, `materiaux/BRIEF.md`, les 59 messages de `docs/messages/` et `README.md`. Structure (titres) lue par Grep : les autres. Pas encore lus en entier : `journal.md`, `monstres/SUIVI_BESTIAIRE.md`, `guide_validation_studio.md`, `histoire_principale.md`, `equilibrage.md`, `gameplay_divers.md`, `maison_atelier_poi.md`, `metiers_enchantements.md`, `localisation.md`, `live_ops.md`, `monde_cycle_meteo.md`, `falaises_et_grottes.md`, `glossaire.md`, `entrainement_integration.md`, `evenements_jeu.md`, `ecrans_integration.md`, `fiche_integration.md`, `liveops_integration.md`, `monetisation_integration.md`, `modeles_monstres_integration.md`, `maison_integration.md`, `evenements_integration.md`, `monstres/INSTALLER_LES_MONSTRES.md`, `localisation`. Ces fiches restent sur titres seuls (voir fin).

## 1. Un document par ligne

Légende : **valable** / **dépassé** / **contredit par** (fichier:ligne).

### Racine de docs/ (lu en entier)
- `feuille_de_route.md` (10/12/2026, mis à jour jusqu'au 13/12 dans le texte) : plan d'étapes 1 à 10. **Partiellement dépassé** : dit « rien n'est commité » (l.8) et « Ne pas lancer Rojo » (l.10). Contredit par le CLAUDE.md du dépôt (git et PR actifs) et `installation.md`. Les étapes 3 et 5 déjà en partie faites (l.172-195). Dit encore « Dépôt : C:\Users\Utilisateur » (l.8) : chemin personnel, ne pas recopier.
- `economie.md` : modèle économique Phase 2 (XP, stats, rareté, taxes). **Valable** pour les chiffres. Contredit sur la monétisation : le VIP est « décision validée » (l.3, l.128) mais `monetisation_ethique.md` ne le cite pas du tout et ses produits sont différents.
- `monetisation_ethique.md` : proposition, rien en vente. **Valable** (statut proposition). Contredit par `economie.md` l.128 sur le VIP (voir §4).
- `installation.md` (09/12) : état des outils. **Dépassé en partie** : ligne 29 dit Serveur MCP « connecté » et ligne 47 dit « non connecté », dans le même fichier (contradiction interne). Ligne 3 : chemin personnel (ne pas recopier). Les actions humaines (l.34-38) sont à revérifier.
- `mentions_legales.md` : document de travail, liste de contrôle à cocher par le créateur. **Valable, non coché.** Dit « aucune police tierce » (l.36) alors que la feuille de route utilise la police Fondamento (`feuille_de_route.md` l.36, l.174). À vérifier : la police est-elle sous licence libre ?
- `equilibrage_correction.md` : correction des PV et des dégâts. **Valable comme état au moment écrit.** Il dit que la correction des boss passe par les dégâts (multiplicateur de dégâts, plafond 1,25, l.13-15, l.45-48). Contredit par `feuille_de_route.md` l.49 et l.128 (« 1,5× les PV d'un monstre normal », « un boss niveau 50 a 26 000 PV ») : les deux méthodes ne disent pas la même chose.
- `guidage.md` : flèche vers l'objectif de quête principale. **Valable** (drapeau `guide` coupé, à valider en Studio, l.3). Règles de trajet gratuit l.18-23.
- `materiaux/BRIEF.md` : brief des 2 000 matériaux et de leur format JSON. **Valable comme règle de contenu.** Note l.46 : fichiers temporaires dans `/tmp/claude-0/...` (règle d'agent, à ne pas reprendre telle quelle).
- `docs/messages/README.md` : règles d'écriture entre Studio et Atelier. **Valable.** Dit (l.12) qu'Atelier pousse sur `claude/gifted-faraday-yd9n2b`. Dit aussi « Studio pousse sur sa propre branche » : contredit par le CLAUDE.md qui impose des PR vers `phase-0/setup` (règle de la session, pas du dossier messages).

### Racine de docs/ (structure lue par titres)
- `journal.md` (331 lignes, 2026-12-09 à ...) : journal de chantier. **Valable en historique** ; à lire en entier avant de dire ce qui est fait.
- `ecrans_integration.md`, `entrainement_integration.md`, `evenements_integration.md`, `evenements_jeu.md`, `fiche_integration.md`, `liveops_integration.md`, `maison_integration.md`, `modeles_monstres_integration.md`, `monetisation_integration.md`, `localisation.md`, `falaises_et_grottes.md`, `gameplay_divers.md`, `maison_atelier_poi.md`, `metiers_enchantements.md`, `monde_cycle_meteo.md`, `live_ops.md`, `glossaire.md`, `histoire_principale.md`, `guide_validation_studio.md`, `equilibrage.md` : notes d'intégration « à brancher par l'orchestrateur », avec section « À valider en Studio ». **Statut commun : non branché, drapeau éteint.** Chaque fichier déclare ses branchements à faire ; à vérifier au cas par cas dans les fiches de domaine.
- `equilibrage.md` : tableaux A à E et anomalies (l.124). Recommandation l.220-228 : « boss trop peu dangereux » et « espèces plus faibles que la référence de 10 niveaux plus bas ». **Contredit** par `equilibrage_correction.md` l.45-48 (il dit qu'aucun boss réel n'est « non dangereux »).
- `guide_validation_studio.md` : guide pour le créateur (synchroniser Rojo sans écraser le monde, option A, l.12). **Dépassé sur Rojo** : `feuille_de_route.md` l.10 et le CLAUDE.md disent ne pas connecter Rojo sans accord.
- `histoire_principale.md` : huit chapitres. **Contredit** par les messages : l'Atelier parle de « prologue et chapitre 1 » (`2026-12-26_22h50`), chapitres 5 et 7 sont donnés à des donjons (`2026-12-27_06h20` : Archives Ensablées ch. 5, Temple-Colosse ch. 7), alors que `histoire_principale.md` l.69 met « La signature de Brasillon » en ch. 5 et l.75 le ch. 6. Les numéros de chapitres ne correspondent pas.

### Monstres (docs/monstres/)
- `INSTALLER_LES_MONSTRES.md` et `SUIVI_BESTIAIRE.md` : structure lue. Le suivi annonce 127 sur 127 (message `2026-12-28_01h50`). **Contredit** par `2026-12-27_19h55` et `2026-12-28_00h10` (76 puis 92 prêts) : état daté, à reprendre au dernier.

### docs/messages/ (59 messages, tous lus)
- Pour la liste, voir §5 (chronologie). Les messages sont des **informations**, pas des ordres. Les plus utiles : `2026-12-23_1518`, `2026-12-27_11h25` (règle créateur : pas de modèle côté Studio), `2026-12-27_21h25`, `2026-12-27_23h45`, `2026-12-28_20h56` (passage de session).

## 2. Décisions du créateur encore valables

- Rien de nouveau dans `balade` sans accord : mentions dans `CLAUDE.md` et `feuille_de_route.md` l.282.
- **Pas de modèle 3D fabriqué côté Studio.** Règle du créateur, 27 déc. 11 h 25 et confirmée 21 h 25 (`docs/messages/2026-12-27_11h25_studio_nouvelle_regle_3d.md` l.4 ; `2026-12-27_21h25_studio_modeles_et_livraisons.md` l.6). Les besoins vont dans `docs/chantiers/DEMANDES_3D.md`. **Contredit** par `2026-12-23_20h10_studio_vegetation.md` l.4 (Studio prend la végétation) : la règle du 27 l'annule.
- Monstres : **127 fiches retenues sur 143 remplacent les anciens**. Identifiants inchangés, anciens gabarits gardés dans `ServerStorage.MonsterVisualsAnciens`, rien supprimé (`2026-12-27_atelier_remplacement_des_monstres.md` l.6-11). **Contredit** par `CLAUDE.md` (racine) : « les 38 sont la référence » et « 127 nouveaux ». Le message dit 214 espèces changent d'apparence (l.7), la règle `CLAUDE.md` parle de 127 : chiffre à trancher.
- Les 30 grillades : identifiants inchangés (`plat_grille_ardon`, `plat_grille_ruite`), seul le nom affiché est corrigé (`2026-12-28_10h20_atelier_consommables.md` l.11 ; réponse `2026-12-28_11h15_atelier_feuillancre_cathedrale.md` l.16).
- Ordre de pose des villes : Mareval, Brèchemoulin, enceinte d'Auréval, Hautépine avec ses grands arbres, puis Croquevase, Cantelame, Selvent, Feuillancre, Dernier-Feu (`2026-12-28_studio_livraisons_du_matin.md` l.7).
- Données lourdes : Archives Ensablées et Temple-Colosse, seules les silhouettes lointaines vont sur la carte ; `creuser = true` vide le terrain **sans retour**, accord du créateur requis (`2026-12-28_00h50` l.11 ; `2026-12-28_03h00` l.11).
- Secret d'auteur : le nom complet de la ferme brûlée ne part pas avant le chapitre 6 (`2026-12-27_01h15_studio_merci_et_pose.md` l.10).
- Liaison Studio : le créateur décide, Atelier n'agit pas sans lui (README l.17).
- Passage de session (`2026-12-28_20h56`) : la session Studio s'arrête, une nouvelle s'ouvre sur le PC du créateur. Décision du créateur, valable pour la reprise.

## 3. Règles chiffrées utiles

- Économie (`economie.md`) : XP niveau 1 = 10 min (l.21), plateau 240 min par niveau à partir du niveau 300 (l.17). Taxe de vente 12 % (6 % VIP), frais d'annonce 2,5 % (1 % VIP), annonce 48 h, 20 annonces proposé (l.116-121). Plancher de taxe 1 Écu (l.126). Gain par point de stat 0,350 % constant, plafond 60 % (l.46, l.50-59). Revenu de farm `H(n) = 300 × (1 + n/20)` (l.87).
- Monétisation : saison 90 jours, 50 paliers, 600 XP/palier, rattrapage +50 % pendant 14 jours (`monetisation_ethique.md` l.34-38).
- Équilibrage : multiplicateurs entre 1 et 1,25 (`equilibrage_correction.md` l.17). Cible de boss : ratio 2,7 (l.15). Anomalies espèces : 91 avant, 15 après (l.27-29).
- Matériaux : 3 drops minimum par espèce de monstre, 5 par faune, 7 par boss ; 250 à 1 200 triangles par forme (1 800 max) (`BRIEF.md` l.3, l.39).
- Messages Studio : embrasure de porte libre de 4 × 8 studs (`2026-12-26_20h15_studio_reprise_et_demandes.md` l.13 ; repris par `2026-12-26_22h50_atelier_reprise.md` l.13) ; téléphone : 1 000 000 de triangles et 1 000 appels de dessin au plus (`2026-12-23_1518_studio.md` l.24), 20 Mo par GLB, 10 000 triangles par pièce (l.22). Boss à 14 000 triangles, accord créateur à confirmer (`2026-12-27_atelier_monstres_des_fiches` l.16).
- Performance de référence : 50 fps à Brèchemoulin sur PC lent, pas sous 40 (`feuille_de_route.md` l.15).

## 4. Travaux promis et jamais faits (ou non confirmés)

- Mouse lock : « jamais testé » toute la disposition tactile et LeftAlt (`feuille_de_route.md` l.26).
- Marché : aucune ouverture de page vérifiée en jeu (`feuille_de_route.md` l.177).
- Achat de classe sur mobile : bug non corrigé (`feuille_de_route.md` l.71, l.195).
- Banque par ville, trajets facturés au poids, délai de respawn, errance des PNJ, rotation des quêtes, plus de PNJ : tous « à faire » (`feuille_de_route.md` l.195 et l.155-169).
- Identifiant `asset 203785492` qui échoue (`feuille_de_route.md` l.235).
- Pas de nom de fichier : `docs/guidage.md` l.40 : objectifs de l'intrigue non guidés.
- VIP mensuel : « décision validée » (`economie.md` l.128) mais aucun produit ni champ dans `monetisation_ethique.md` §2.
- Atelier : demande 38 (quai nu), mur de soutènement 24 studs, Ceiba-Mère, Arbre aux Rubans refaits, réparations Cruxmont (`2026-12-28_11h40_atelier_derniers_lots.md` l.5-10). Mentionné comme « en cours ». Non confirmé livré.
- Atelier : `cantelame_maison_cour` et `parc_des_dromadaires` (livré en `2026-12-28_08h10`, ok).
- Essais Roblox demandés à Studio : carreau `plantes_pre`, buisson, arbre, maison (`2026-12-28_20h56` l.21) : jamais faits.
- Pose des passerelles de Hautépine : pas encore faites (`2026-12-28_02h40` l.8).

## 5. Contradictions entre documents

- Dépôt public ou privé : `CLAUDE.md` racine et `docs/messages/2026-12-23_1518_studio.md` l.27 disent public ; `2026-12-26_22h50_atelier_reprise.md` l.25 dit « GitHub m'indique que le dépôt est **privé** ». À trancher, car le `verifier_secrets` dépend du statut.
- Studio fait ou ne fait pas la végétation : `2026-12-23_20h10_studio_vegetation.md` l.4 (oui), `2026-12-27_11h25_studio_nouvelle_regle_3d.md` l.1-7 (non).
- Chemin de `REPARTITION_DU_TRAVAIL.md` : `docs/refonte/` (`2026-12-23_1518_studio.md` l.11) ou `docs/chantiers/` (`2026-12-23_15h15_atelier_premier_message.md` l.4).
- Nombre de monstres changés : 214 (`2026-12-27_atelier_remplacement_des_monstres.md` l.7 ; `2026-12-28_01h50_atelier_arbres_et_monstres.md` l.13) ; « 127 retenus » (même fichier l.6) ; CLAUDE.md : « 127 nouveaux » et « 38 référence ».
- Boss : feuille de route veut 1,5× PV et 20 niveaux au-dessus (l.49, l.128, l.241) ; `equilibrage_correction.md` règle par les dégâts, plafond 1,25 (l.13-15).
- Monétisation : VIP réduit les taxes (`economie.md` l.128) ; `monetisation_ethique.md` l.7 « jamais de pay-to-win » sans VIP. Un taux de taxe réduit peut être vu comme un avantage : décision à prendre.
- Chapitres : `histoire_principale.md` l.59-61 (Archives enfouies au ch. 3), l.69-75 (ch. 5 et 6), l.1 (« chapitres 1 à 6 », alors que l.32 en liste huit) ; messages `2026-12-27_06h20_studio_villes_et_monstres.md` l.16 (Archives Ensablées au ch. 5, Temple-Colosse au ch. 7).
- Esquive : `feuille_de_route.md` l.39 (cooldown 0,7 s) contre `journal.md` l.186 (script 1,2 s).
- Installation : `installation.md` l.29 (MCP connecté) et l.47 (non connecté).
- Police : `feuille_de_route.md` l.36 (Fondamento) ; `mentions_legales.md` l.36 (aucune police tierce identifiée).
- Session Studio : `CLAUDE.md` (session pilotée) et `2026-12-28_20h56` (session relais, arrêt de Studio).
- Marchands : `feuille_de_route.md` l.69 dit que tous les marchands doivent être identiques ; `feuille_de_route.md` l.182 dit les avoir remplacés, mais sans vérification.

## 6. Structure seule (non lue en entier)

Plusieurs fiches sont listées par titres seulement (voir §1). Elles n'ont pas été lues ligne à ligne. Ne pas leur attribuer de statut « valable » avant lecture complète.

Lues en partie, pour les points clés :
- `journal.md` : titres de 2026-12-09 à 2026-12-23 lus (Grep `^##`). Dernière entrée datée : 2026-12-23, plan directeur, l.325-331 : 116 questions au créateur, `plan_directeur/PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md`. **Constats bloquants** non résolus : prologue impossible à finir, mort sans effet, objet équipé vendable (l.329). Les « Travaux » non datés (l.269-318) n'ont pas été lus en entier.
- `journal.md` l.186 : cooldown d'esquive 1,2 s dans le script (`DASH_COOLDOWN`) contre 0,7 s dans `feuille_de_route.md` l.39 : écart noté par le journal lui-même.
- `journal.md` l.69 : 10 points de départ par stat, plafond total = 3 × niveau + 60 (contredit le plafond de 60 % de `economie.md` l.46 : à voir).
- `journal.md` l.170-176 : 324 armes et 66 monstres importés, 36 matériaux, 3 348 pièces assignées (confirme `feuille_de_route.md` l.191-193).
- `histoire_principale.md` l.32-45 : table des 8 chapitres, avec « chapitres 7 et 8 intermédiaires » (l.34). Mais le titre dit « chapitres 1 à 6 » (l.1). Le chapitre 3 (`Sablerune`, l.59-61) contient les Archives enfouies, que l'Atelier range au ch. 5 (`2026-12-27_06h20_studio_villes_et_monstres.md`).
- `monstres/SUIVI_BESTIAIRE.md` : table de 127 lignes, avec région, rang, morphotype, triangles, pièces, animations. Ligne d'en-tête : « 127 sur 127 » (l.1). Rien essayé dans Studio (l.3).
- `monstres/INSTALLER_LES_MONSTRES.md` : mode d'emploi, avec « animations faites à la main » (l.28) et « mieux fait dans Studio » (l.31). Non lu en entier.
