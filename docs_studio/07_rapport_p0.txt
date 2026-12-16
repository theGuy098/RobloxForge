# RAPPORT PHASE P0 — Audit technique et prototypes

Rédigé par l'Assistant Roblox Studio (2026-12-10), recopié par Claude Code depuis `ServerStorage.Docs.07_rapport_p0`. Chiffres non revérifiés par Claude Code.

## 1. Audit du code existant (phases 0-7)

- Séparation data (15 modules) / logique pure (13) / services serveur (11) / client.
- Sécurité : remotes déclarés dans RemoteDefinitions, validés par RemoteGuard ; remotes de debug filtrés hors Studio.
- Persistance : ProfileStore, schéma v6 avec migrations, SessionRegistry.
- StreamingEnabled = true. Baseplate 2048x2048, aucun MeshPart.
- Points d'attention : mélange os.time() / os.clock() dans CraftingService ; GreyboxService est temporaire.

## 2. Tests de précision

- Quantification des positions : X=16k ≤ 0,0004 stud ; 60k ≤ 0,0017 ; 112k ≤ 0,0031 ; 214k ≤ 0,0063.
- Physique et caméra au repos : stables à 0 / 60k / 112k / 214k.
- Marche (saut max entre deux images) : origine 0,16 stud ; 60k 0,27 ; 112k 0,53 ; 214k 0,30.
- Conclusion de l'Assistant : jouable partout, dégradation perceptible à partir d'environ 112k studs, rien de mesurable sous 60k.

## 3. Streaming (zone 4000x4000, 1685 éléments)

- StreamingTargetRadius = 1024. Au centre : 441/1681 marqueurs chargés (rayon effectif ~1400 studs).
- Téléportation au coin : chargement en moins de 0,5 s.

## 4. Budgets mobiles

- 2817 instances, 60 parts (greybox).
- **Pas de mesure sur mobile ni de budget par catégorie** : à refaire avec de vrais assets.

## 5. Options d'échelle (décision du créateur attendue)

Continents de 60 km de rayon = ~214k studs à 0,28 m par stud.

- **A — échelle réelle avec recentrage** : aucune réduction perçue ; système maison lourd (physique, rendu, sauvegardes, téléportations).
- **B — 1 stud = 1 mètre** : rayon ~60k studs, aucun problème de précision mesuré, rien de spécial à développer ; il faudra ajuster vitesses et déplacements (personnages et objets à retester à cette échelle).
- **C — un continent par expérience** (déjà décidé, bateaux = téléportations) : compatible avec A et B.

Recommandation de l'Assistant : **B + C**.

## 6. Non fait

- Prototype de téléportation entre deux expériences (exige deux lieux publiés).
