---
name: batiments-modeles-3d
description: Produire pour Roblox, avec Blender en ligne de commande, des bâtiments géants visitables (bibliothèque, tour, cathédrale, château, prison, palais...) et des séries de modèles 3D d'objets ou de matériaux avec leurs icônes, au niveau de détail validé par le créateur (textures raccordables, moulures, mobilier complet, aucun mur vide). À utiliser dès qu'on demande de créer, agrandir, meubler, texturer, détailler, exporter ou intégrer dans Studio un bâtiment, un décor, un meuble, un prop, un matériau ou une série d'icônes 3D, même si Blender n'est pas nommé.
---

# Bâtiments géants et modèles 3D pour Roblox

Méthode tirée de la production de trois bâtiments géants et de 2 294 matériaux. Chaque règle vient d'une exigence du créateur, d'une limite de Roblox ou d'une erreur réellement commise.

## Quel guide lire
| Demande | À lire |
|---|---|
| Un bâtiment, une salle, un décor | `references/batiments.md`, puis `references/detail-et-textures.md` |
| « C'est trop simple », textures, finitions | `references/detail-et-textures.md` |
| Une série d'objets, de matériaux, d'icônes | `references/materiaux.md` |
| Importer ou installer dans Studio | `references/studio.md` |
| Travail long ou à plusieurs agents | `references/organisation.md` |
| Un résultat bizarre, un échec | `references/erreurs-connues.md` |

## Les outils du dépôt
| Fichier | Rôle |
|---|---|
| `tools/blender/blender` | lance Blender sans interface ; l'installe à la première utilisation (`setup.sh`) |
| `art/blender/common.py` | `Builder` : géométrie rangée par matière |
| `art/blender/batiments/commun.py` | `Batiment` et `Kit` : pièces, poses, collisions, lumières, exports, rendus, test de marche |
| `art/blender/batiments/textures.py` | textures raccordables calculées, sans image extérieure |
| `art/blender/batiments/details.py` | moulures, cannelures, volutes, acanthes, livres, jets d'eau, feuilles |
| `art/blender/batiments/temoin.py` | pièces témoins : le niveau de détail validé |
| `art/blender/batiments/{bibliotheque,tour_guilde,cathedrale}.py` | trois exemples complets |
| `art/blender/materiaux/` | socle, 121 formes, production et planches d'icônes |
| `tools/studio/*.luau` | assembleur de bâtiment, installateur de textures, rangement des matériaux |
| `tools/batiments/verifier_assemblage.py` | rejoue l'assemblage hors de Studio et compare chaque pièce |

Commande type (le `sh` est nécessaire) :
```sh
sh tools/blender/blender --background --python art/blender/batiments/<nom>.py -- --rendu entree
```

## Le déroulé, toujours dans cet ordre
1. **Comprendre** : dimensions voulues, style, usages, ce qui doit frapper en entrant. Convertir : 1 stud = 0,28 m, 1 unité Blender = 1 stud, Z vers le haut.
2. **Proposer la forme** avant de détailler : une vue extérieure et un plan. « Dans le style de » ne veut jamais dire « copie de ».
3. **Construire en volume** : plan, circulations, collisions, test de marche. Tout doit être accessible à pied.
4. **Meubler** : aucune salle, aucun mur, aucun plafond vide.
5. **Montrer des pièces témoins texturées** et obtenir l'accord du créateur sur le niveau de détail.
6. **Détailler partout** : textures d'abord, puis pièces, de la plus vue à la moins vue.
7. **Vérifier** : marche, assemblage, budgets, et chaque type de salle regardé à hauteur de joueur.
8. **Livrer** : fichiers, guide Studio, captures, liste honnête des limites.

## Règles non négociables
- **Regarder chaque rendu** avant d'en parler. Une salle jamais vue n'est pas réussie.
- **Rien de nu.** Mur de plus de 20 studs, sol de plus de 60 × 60 studs, plafond : toujours quelque chose, et pas toujours la même chose.
- **Même soin partout** : couloirs, prison, arrière-salles, abords, arbres, bancs, statues.
- **Rien de basique à portée du joueur.** Pas de sphère sur un cylindre, de socle en cube, de livre en brique, de feuillage en boule, de jet d'eau en tuyau, de vitrail uni.
- **Couleurs nuancées**, jamais criardes : matières nobles, usure légère. Les teintes vives sont réservées aux lumières et à de petites surfaces de vitrail.
- **Un style par bâtiment**, reconnaissable sans lire son nom.
- **Budgets respectés avant tout ajout** (tableau dans `batiments.md`). Au plafond, on remplace, on n'ajoute pas.
- **Hasard toujours à graine fixe** : le même script redonne le même bâtiment.
- **Noms inventés**, français, sans marque, personnage ni œuvre existante.
- **Clé Roblox** : fournie par le créateur en variable d'environnement. Ne jamais l'écrire, l'afficher ni la demander dans le chat.
- **Dire ce qui n'est pas vérifié** : simulé hors Studio n'est pas testé dans Studio.

## Parler au créateur
En français simple, sans jargon, avec des captures à chaque étape. Dire d'abord ce qui est réussi ou raté, puis ce qui reste. Prévenir avant tout coût caché (objets, performances, travail dans Studio). Poser une seule question claire quand son accord est nécessaire.
