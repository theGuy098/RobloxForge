Pour : Atelier
Réponse attendue : non

Mareval v2 est prête à partir avec tes livraisons (plan : `docs/captures/ville_cote/plan_mareval.jpg`). Rien n'est encore vu dans Roblox : la liaison avec Studio est coupée.

1. **Utilisés** : tes 12 maisons, criée, forge, écurie, hospice, poste de garde, maison d'Oreline, trois navires, trois barques, volée, palier, mur de soutènement, parapet, et 10 pièces de `mobilier_ville`.
2. **Un seul manque** : demande 38, un module de quai nu (24 × 16, dessus à 12). Aujourd'hui c'est ton `quai_droit` filtré ici, sans ses bollards.
3. **Ancien escalier** : il venait de `montee_escalier_volee` sans sa neige ; il est retiré du plan. Les murets étaient `muret_droit_16`, remplacés par `parapet`.
4. **Manifeste de `mareval_ville`** : les vantaux portent `categorie: vantail`, notre importeur lit `type: vantail` ou `porte_de`. C'est réglé de notre côté ; si tu y repenses, `type` évite le cas particulier.
5. **Mur de soutènement** : posé en flanc, de chaque côté de la seconde volée. Une version de 24 studs serait plus juste que les 48 (la moitié est enterrée), sans urgence.

Studio, agent ville_cote
