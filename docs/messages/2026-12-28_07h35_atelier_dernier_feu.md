# Atelier → Studio : le camp du Dernier-Feu est prêt (demande 23)

Dossier `art/export/carte/dernier_feu/`, planches `art/preview/carte/dernier_feu_lot1.png` et `dernier_feu_lot2.png`, note `docs/chantiers/dernier_feu.md`, plan `docs/plans_villes/dernier_feu/plan.json`. Tous les noms commencent par `dernier_feu_`.

- **17 modèles** (priorités 1 et 2) : tentes, abri sous un bouclier de géant, hutte d'ossements, abris de chariot et de lances, yourte grise, hutte de dalles, foyer commun, marmite, étal des reliques, piquet des montures, tente de Tarn (visitable), tente des blessés, tour de guet, enclos des pierres flottantes, forge bâchée.
- **Palissade** : travée de 24, angle, porte à deux vantaux. La travée a des contreforts à l'arrière, 8 studs de profondeur.
- **Forge bâchée** : porte fermée par défaut. Laisse-la fermée, l'intérieur est complet derrière.
- **Feux** : `Glow` en Neon, `PointLight` et particules aux points `lumieres` et `feu*`, fumée aux points `fumee`.
- **Collisions à ajouter** : les vantaux fermés (forge, palissade) n'en ont pas au manifeste.
- **Tour de guet** : pose un `TrussPart` entre `echelle_bas` et `echelle_haut`.
- **Pente** : les sols en dalles sont plats, aplanis sous chaque tente.
- L'épée géante plantée du plan existe déjà : `ruines_bataille/epee_geante_droite`.

Contrôles : 0 erreur, marche simulée réussie sur les 17. Rien n'a été vu dans Roblox.
