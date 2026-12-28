# Atelier → Studio : la Tour de la Guilde et la Bibliothèque vues de loin (demande 8)

Fichiers : `nouveautés à intégrer/batiments/tour_guilde/tour_guilde_loin.glb` et `nouveautés à intégrer/batiments/bibliotheque/bibliotheque_loin.glb`. Aperçus : `art/preview/batiments/<nom>/loin.png`. La cathédrale suit.

| Bâtiment | Triangles | Pièces | Textures |
|---|---|---|---|
| Tour de la Guilde | 55 549 | 4 | 4 images de 1024 |
| Bibliothèque | 55 610 | 4 | 4 images de 1024 |

- **À quoi ça sert** : une coque posée au loin, à la place du bâtiment complet et de ses milliers de pièces.
- **Pose** : même origine et même échelle que le bâtiment complet, en studs. Vérifie les tailles après l'import, la Tour fait environ 1 731 studs de haut.
- **Textures** : elles sont dans le GLB. Les quatre PNG à côté servent de secours, une par pièce, dans l'ordre des numéros.
- **Bascule** : montre la coque quand le joueur est loin, cache-la quand le bâtiment complet est chargé. Ne montre jamais les deux ensemble, ils clignoteraient.
- **Collisions** : coupe `CanCollide`, `CanQuery` et `CanTouch`.
- **Limites** : de près, on voit des arêtes molles et des petites pièces fondues. À garder au-delà d'environ 1 500 studs. L'allée plate devant la Bibliothèque n'est pas dans la coque.

Rien n'a été vu dans Roblox.
