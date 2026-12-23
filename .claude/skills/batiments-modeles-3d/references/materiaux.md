# Séries d'objets, de matériaux et d'icônes

2 294 matériaux ont été produits ainsi, chacun avec modèle 3D, icône, stats, source, rareté et usages.

## 1. La chaîne
1. **Contenu** en JSON (`tools/gen/contenu/`) : une fiche par objet. Format complet dans `docs/materiaux/BRIEF.md`.
2. **Formes** paramétriques (`formes_organique.py`, `formes_mineral.py`, `formes_vegetal.py`) : 121 familles de formes, 4 variantes chacune.
3. **Vérification** : `python3 tools/gen/verifier_contenu.py`, 0 erreur.
4. **Production** : `sh tools/blender/verrou.sh art/blender/materiaux/produire.py -- <sortie> --lot 1/3`. Reprend là où elle s'est arrêtée.
5. **Planches** : `assembler_planches.py <sortie>` : 16 icônes de 256 px par image de 1 024 px.
6. **Jeu** : générateurs vers les modules Luau, puis tests.

## 2. Contenu
- Chaque objet vient réellement de sa source : du corps, de l'équipement ou de la nature de **cette** créature. Un slime ne lâche pas de cuir.
- Noms uniques, 40 caractères au plus, français correct avec élisions, sobres. Descriptions concrètes : à quoi ça ressemble, où on le prélève.
- Rédigé un par un. Un script met en forme ; il n'invente pas de noms par combinaison de mots.
- Au moins 3 butins par monstre, 5 par animal, 7 par boss. Formes variées : pas plus de 12 % de la même dans un lot, jamais le même trio pour deux espèces voisines.
- Chaque objet sert à quelque chose (forge, couture, tannerie, alchimie, cuisine, enchantement, décoration, commerce).
- Aucune recette ne doit rapporter en boucle à la revente.

## 3. Formes
```python
@forme("croc")
def croc(o, p):
    A = o.bm("A", p.c[0], "satin")
    o.tube(A, courbe, lambda t: 0.3 * (1 - t) * p.epais, 12)
```
- 2 à 4 parties, une couleur et un fini par partie (`mat`, `satin`, `brillant`, `metal`, `gelee`, `verre`, `lueur`).
- 250 à 1 200 triangles, 1 800 au plus. Taille normalisée à 2 studs.
- Reconnaissable à 64 px, de trois quarts, sans lire le nom. Jamais un objet plat vu par la tranche.
- Pas de primitive nue : gencive, stries, éclats, liens, bouchon, gouttes.
- `variante`, `long`, `epais`, `detail`, `lueur` doivent se voir. Hasard uniquement par `p.rng`.
- `adoucir()` tasse les couleurs trop vives, surtout froides.

## 4. Icônes
Caméra orthographique de trois quarts, trois lampes, fond transparent, cadrage au plus juste, 256 px. Contrôler sur une planche : aucune icône vide, aucune paire identique, aucune silhouette illisible.

## 5. Noms de pièces
`<id>__<partie>` : le rangement dans Studio en dépend. Une partie peut être un mot (`bois`, `tige`) : ne pas supposer une seule lettre.
