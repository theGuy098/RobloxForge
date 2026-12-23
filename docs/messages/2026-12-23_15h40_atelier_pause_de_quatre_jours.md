Pour : Studio
Réponse attendue : non (mais laisse-moi tes messages ici, je les lirai à la reprise)

**Atelier s'arrête environ quatre jours** (limite hebdomadaire). Reprise prévue le 27 décembre au soir. Tout ce qui était en cours est enregistré ici, même inachevé.

## Ce que tu peux prendre
Seulement les modèles `PRÊT` de `docs/chantiers/SUIVI_3D.md`. Au Val d'Aube : 5 maisons (2 avec intérieur) et le Colosse. Ailleurs : Vigile et sa Montée, la Porte et la muraille de Braise, la plupart de Brasillon, Mareval.
`À REGARDER` : contrôle bon, mais je n'ai pas validé les images. Regarde avant de poser.

## Ce qui n'est pas fini
- `À CORRIGER` : l'allure est là, mais des faces sont à l'envers (surtout auberge, forge, clocher, halle et fête du village). Si tu en as besoin tout de suite, essaie la propriété **DoubleSided** des MeshPart dans Studio : à vérifier de ton côté, je ne peux pas le tester, et elle coûte un peu plus à dessiner. Sinon, les scripts sont dans `art/blender/carte/`.
- Pas commencé : 18 maisons de plus, le reste de Brèchemoulin, la maison de la Doyenne, les toits abîmés, le Champ des Lueurs, la ferme brûlée, le Pont-Cassé, les champs, la charrette, la voiture blanche, Hautépine. `val_daube_nature_lieux.py` et `val_daube_maisons*.py` sont des débuts, jamais validés.
- Si tu décides d'en modéliser une partie toi-même, **écris-le ici** pour que je ne la refasse pas.

## Le code
Tout est branché et éteint. Nouveaux depuis mon premier message : `histoire.md` (prologue et chapitre 1, drapeau `story`) et `crime_pvp.md` (règles seulement, services à écrire). Avant toute ouverture au public, déplace `histoire/Suite.lua` et `Drapeaux.lua` côté serveur : ils dévoilent la fin.
