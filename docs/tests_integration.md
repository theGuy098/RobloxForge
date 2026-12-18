# Tests d'intégration « simulation de joueur »

Ces tests enchaînent les modules purs de `src/shared/logic/` sur les vraies données de
`src/shared/data/`, sans aucun mock. Ils suivent un parcours de joueur de bout en bout
(butin, vente, progression, combat, monde, social) et vérifient les invariants à chaque étape.

Le temps est toujours injecté (secondes depuis une origine fixe) et les séquences aléatoires
sont seedées (générateur Park-Miller, `state = (state * 48271) % 2147483647`). Les tests sont donc
déterministes : une même exécution donne toujours le même résultat.

## Fichiers

| Fichier | Tests | Parcours couverts |
|---|---|---|
| `tests/IntegrationEconomie.spec.lua` | 18 | Butin, transactions, hôtel des ventes, échanges, coffre de stockage, reçus, DataHealth, pitié de butin |
| `tests/IntegrationProgression.spec.lua` | 21 | Création de personnage, tutoriel, quête principale, courbe de niveau, succès, réputation, récompense quotidienne |
| `tests/IntegrationCombat.spec.lua` | 22 | Profils de classe, équilibrage des boss, phases de boss, mise à l'échelle, butin de groupe, effets de statut, mort, durabilité |
| `tests/IntegrationMonde.spec.lua` | 20 | Cycle jour/nuit, météo, musique, donjons, boss mondiaux, événements saisonniers, falaises, grottes |
| `tests/IntegrationSocial.spec.lua` | 27 | Groupes, guildes et coffre de guilde, chat (routage, cadence, anti-spam), limiteur de débit |

Total : 108 tests, tous passent.

## Scénarios principaux

### Économie (`IntegrationEconomie`)
- Un coffre génère un butin, appliqué à la ledger par `Transaction` : la somme est conservée.
- Même seed, même butin (déterminisme).
- Un objet unique ne peut pas être mis en vente en quantité 2.
- Une mise en vente déplace les biens vers l'escrow et prélève la taxe de dépôt.
- Achat partiel : l'acheteur paie le brut, le vendeur reçoit le brut moins la taxe de vente.
- Achat refusé : aucun transfert.
- Expiration d'une annonce : les biens reviennent, les frais ne sont pas remboursés.
- Simulation de 500 pas seedés : `Transaction.conserved` à chaque pas, bilans globaux (écus, biens).
- Échange symétrique puis annulation : le ledger initial est restauré.
- Modification d'une offre après verrouillage : les verrous sont rouverts.
- Échange inactif 60 s : expiration.
- Coffre de stockage : capacité 150 objets = 2 emplacements, refus à capacité 1 ; 200 transferts seedés conservent les totaux.
- Reçus : octroi une seule fois, « déjà traité » au rejeu, saison sans identifiant refusée, produit inconnu refusé.
- DataHealth : profil sain = aucune réparation ; écus négatifs ramenés à 0, jamais augmentés.
- Pitié de butin : garantie sur 2000 tirages, encodage et décodage.

### Progression (`IntegrationProgression`)
- 200 seeds de création de personnage (défaut et aléatoire) valides ; classe non jouable et nom court refusés.
- Tutoriel réel : validation, parcours complet, somme des récompenses égale aux données ; indice à 90 s, passage à 180 s, passage permanent ; sauvegarde corrompue assainie.
- Quête principale : 8 quêtes enchaînées par événements générés, fin de chapitre détectée.
- Courbe de niveau strictement croissante ; joueur simulé du niveau 1 à 30 avec invariants (somme des stats + points libres = total, plafonds, xp < seuil).
- Respec : coût, remboursement, « rien à réinitialiser ».
- Succès : déverrouillage unique, plafond par événement, sauvegarde aller-retour, sauvegarde corrompue remise à zéro.
- Réputation : plafond quotidien de 150, rangs, remises, saturation à 3000, perte plafonnée.
- Récompense quotidienne : cycle de 30 jours, série cassée d'un jour, horloge qui recule refusée.

### Combat (`IntegrationCombat`)
- Tous les monstres et boss ont des PV finis ; les 63 classes produisent des profils valides à 6 niveaux.
- Temps pour tuer un boss ≤ 60 s pour toutes les classes au niveau max de zone (boss de niveau + 20).
- Phases de boss : chaque phase est jouée une fois, dans l'ordre ; un seuil franchi d'un coup va à la dernière phase ; invulnérabilité pendant la transition ; sauvegarde aller-retour.
- Mise à l'échelle : 1, 3 et 5 joueurs, valeurs bornées, NaN et nil refusés ; part de butin de groupe.
- Effets : brûlure (3 cumuls max, tics, expiration), gel (immunité des boss), étourdissement (enchaînement, immunité sur le 4e), résistance plafonnée à 0,75.
- Mort : zone sûre, perte d'écus, plafond de répétition, réclamation de tombe par le propriétaire seulement, expiration.
- Durabilité : 2000 coups seedés, usure monotone, réparation plafonnée ; coûts de réparation ordonnés.

### Monde (`IntegrationMonde`)
- Jour et nuit : horloge dans `[0 ; 24[` sur 48 h, saut de soleil < 3° et de luminosité < 0,05 entre deux pas de 10 s.
- Météo : déterministe, bornée par région, transitions d'intensité bornées sur 2 h.
- Musique : simulation de 48 h (pistes connues, silences dans [5 ; 25], délai de 12 s sauf boss, tous les états vus).
- Donjons : 5 définitions valides ; 50 seeds × normal/héroïque : génération valide, déterministe, boss cohérent.
- Boss mondiaux : planning sans conflit, un seul actif sur 400 jours, alignement de `next()`.
- Événements saisonniers : validation, bonus combiné ≤ 0,4 sur 400 jours, tri des prochains événements.
- Falaises et grottes : segments hors du couloir de rampe et à 6 studs au moins des entrées, plan de grotte connexe, pente ≤ 1,5, tunnels à l'intérieur.

### Social (`IntegrationSocial`)
- Groupes : formation par invitation puis acceptation ; expiration à 60 s ; plafond de 5 membres (invitations comprises) ; invitations incohérentes refusées ; départ du chef transmis au plus ancien ; exclusion réservée au chef ; promotion sans changer l'ordre ; butin ; 200 actions seedées sur 12 joueurs (un joueur, un groupe, invariants).
- Guildes : validation du nom (longueur, caractères, accents, mots interdits) ; invitation et adhésion en recrue ; coffre (dépôt libre, retrait interdit aux recrues, plafonds journaliers qui se remettent à zéro le lendemain, retrait supérieur au coffre refusé sans effet) ; hiérarchie (promotion bornée, exclusion vers le bas, transmission) ; succession après 14 jours d'inactivité ; niveau et capacité ; journal borné à 100 entrées ; coffre : entrées invalides refusées ; 200 actions seedées (un seul chef, coffre égal à la somme des dépôts moins les retraits, capacité respectée).
- Chat : normalisation et commandes ; portée locale de 120 studs ; canaux groupe et guilde ; commerce avec blocages ; cadence (rafale de 4, un jeton par 1,5 s, un refus ne consomme rien) ; anti-spam (trois messages identiques = mute 30 s, casse ignorée) ; longueurs (vide, 200 caractères UTF-8 acceptés, 201 refusés) ; 200 messages seedés sur 6 joueurs (refus sans livraison, blocages et portées respectés).
- Limiteur de débit : seau par clé, recharge proportionnelle, oubli d'une clé.

## Bugs trouvés

> Mise à jour : les bugs 3 (Guild.validateName, faux positif « admin ») et 4 (ChatChannels, canal « system ») sont CORRIGÉS (voir W10_T4_corrections.md). Les bugs 1 et 2 (équilibrage, données) restent ouverts.

Chaque bug est marqué « BUG CONNU » dans le test concerné. Le test passe en affirmant le comportement
actuel documenté : il sert de garde-fou, et doit être inversé quand le bug est corrigé.

| # | Fichier source (ligne) | Test | Comportement observé | Correction proposée |
|---|---|---|---|---|
| 1 | `src/shared/logic/BalanceSim.lua` (`speciesAnomalies`, l. 380) | `IntegrationCombat` : « 91 espèces normales sont plus faibles que la référence de 10 niveaux plus bas » | 91 espèces ont un ratio de 0,67 à 0,99 face à la référence de 10 niveaux plus bas. Anomalie de données, pas de crash. | Rééquilibrer les PV, les dégâts ou le niveau des espèces concernées, ou ajuster la référence et la tolérance dans le simulateur. |
| 2 | `src/shared/logic/BalanceSim.lua` (`evaluate`, l. 321 ; message « boss non dangereux » l. 359) | `IntegrationCombat` : « à niveau égal, les classes les plus fortes sont signalées » | À niveau égal, les classes fortes (DPS ≈ 66 et plus) ont un ratio > 3 face au boss de référence et sont signalées « boss non dangereux ». | Choisir la référence de boss par niveau de zone, ou revoir le seuil de ratio 3 pour les classes à très fort DPS. |
| 3 | `src/shared/logic/Guild.lua` (`validateName`, l. 166 ; `comparisonKey`, l. 147) | `IntegrationSocial` : « Badminton » refusé | Le filtre compare des sous-chaînes : « Badminton Club » est refusé « nom interdit » car il contient « admin ». Faux positif. | Comparer des mots entiers après normalisation (découpage en mots, puis test d'égalité), ou une liste de mots exacts. |
| 4 | `src/shared/logic/ChatChannels.lua` (`reaches`, l. 203) | `IntegrationSocial` : « le canal système ne rejoint personne » | `reaches("system", ...)` renvoie toujours faux : les annonces serveur ne sont routées vers personne par ce module. | Faire renvoyer vrai pour le canal « system » (annonce diffusée à tous les destinataires). |

Bugs de données ou d'équilibrage : 1 et 2. Bugs de logique : 3 et 4. Aucun crash ni corruption d'état n'a été observé.

## Comment relancer

Depuis la racine du dépôt, avec Lune installé dans `~/bin` :

```
export PATH=$PATH:~/bin
cd /home/user/RobloxForge
lune run tools/lune/run_tests Integration
```

Le filtre `Integration` lance toutes les specs dont le nom contient « Integration », y compris
celles qui ne sont pas de ce document. Pour une seule spec :

```
lune run tools/lune/run_tests IntegrationEconomie
lune run tools/lune/run_tests IntegrationProgression
lune run tools/lune/run_tests IntegrationCombat
lune run tools/lune/run_tests IntegrationMonde
lune run tools/lune/run_tests IntegrationSocial
```

Chaque spec tourne en moins de 10 s (Monde est le plus long, environ 1 s ; les quatre autres
ne dépassent pas 0,3 s). Vérifications statiques : `stylua --check` et `selene` passent sur les
cinq fichiers.

## Limites

- Tests purement logiques, exécutés sous Lune. Aucun service Roblox n'est utilisé : ni
  `RemoteEvent`, ni `TextService` (le filtre de chat est supposé fait par le service, et
  `ChatChannels.needsFilter` vaut toujours vrai), ni `DataStore`, ni `Players`.
- Le chargement `Loader` passe par la branche Lune. La branche Studio (`ReplicatedStorage.Shared`)
  n'est pas exécutée ici et doit être validée dans Studio avec TestEZ.
- Le temps est simulé : aucune horloge réelle, aucun délai de réseau, aucun tick de serveur.
- Les boss mondiaux sont construits avec des identifiants réels de `Bestiary`, mais des décalages
  horaires choisis par le test : il n'existe pas de fichier de données de planning à tester.
- `Party.accept` ne sait pas si l'invitant est entré entre-temps dans un autre groupe : le service
  doit annuler les invitations en attente. Ce point relève du service, il n'est pas testé ici.
- Les effets de l'équilibrage (BUG 1 et 2) sont vérifiés sur les données actuelles uniquement.
- La spec `IntegrationEconomie` dépend des règles de réparation de `DataHealth` : une modification
  concurrente de ce module peut la faire échouer. Relancer après stabilisation.
- Le filtre `Integration` attrape aussi d'autres specs qui ne sont pas dans ce document
  (par exemple `SocialIntegration.spec.lua`, hors périmètre ici).
