"""GLB d'essai pour Studio, texture incluse : deux érables, trois autres essences, et les niveaux moyen et lointain."""
import os

import arbres_gen as g
import planches as pl

M = (("essai_erable_fourchu", "erable_fourchu", 0), ("essai_erable_elance", "erable_elance", 0), ("essai_saule", "saule", 0), ("essai_sapin", "sapin", 0), ("essai_bouleau", "bouleau", 0),
     ("essai_fourchu_moyen", "erable_fourchu", 1), ("essai_fourchu_loin", "erable_fourchu", 2))
items = []
for i, (nom, e, n) in enumerate(M):
    a = g.arbre(nom, e, "adulte", 3 if "fourchu" in nom else 5, n)
    print(nom, a.tris(), sum(a.tris().values()))
    items.append((a, (i * 26, 0)))
g.ecrire_glb(os.path.join(pl.OUT, "essai_pilotes_2.glb"), items, pl.TEX)
P = pl.palettes()
pl.rangee([items[0][0], items[1][0]], P["vert"], pas=27, h=800).save(os.path.join(pl.PREV, "pilote_2_vert.png"))
