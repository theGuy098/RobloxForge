# Animations des monstres : poses vivantes

**Drapeau** : `animMonstres`, déjà déclaré, éteint partout sauf dans `tranche`. **Aucune ligne à ajouter dans un fichier réservé.**

**Chaîne** (le tout est bien utilisé) : `MonsterVisuals` crée le modèle (`ModelAnimator.new`) et son `Lecteur`, puis à chaque image lit la pose, la pose au sol (`colle`) et l'applique (`apply`). `MonsterVisuals` donne maintenant `rig.mesures` au lecteur (cela manquait : tous les monstres marchaient avec des mesures moyennes).

**Ce qui change, drapeau allumé**
| Famille | Marche | Attaque | Mort |
|---|---|---|---|
| Quadrupèdes | pieds posés par calcul, poids d'un côté à l'autre ; grenouille et lapin (`bondissant`, pattes repliées) font de vrais bonds | recul, puis détente de 0,11 s ; une queue trop courte frappe de la tête | pattes qui cèdent, chute sur le flanc ; large et bas (grenouille, hérisson) : sur le dos ; ailé : sur le ventre |
| Bipèdes, colosses | pas posés, bassin qui porte | un vrai pas en avant | à genoux, puis face contre terre |
| Volants | volent au-dessus du sol au lieu de glisser debout | s'élèvent, puis fondent (bec, serres ou dard) | chute, puis flanc ; raie à plat |
| Serpents, esprits | onde, bras qui flottent | tête qui part, bras tendus | cou à plat, perte de lévitation |
| Gelées, crabes, génériques | inchangé (mort déjà bonne) | inchangé | inchangé |

Autres effets : le coup tombe à l'instant des dégâts, même ralenti ; un coup reçu n'efface plus une attaque que le serveur maintient ; les lueurs (`lueur*` et Neon) s'éteignent à la mort ; chapeaux, capes et lianes suivent avec retard.

**Fichiers** : `src/shared/logic/monstres/poses/` (`Vivant*`, `Appuis`, `Secondaires`, `Outils`), `Poses.lua`, `Lecteur.lua`, `ModelAnimator.lua`, `MonsterVisuals.lua`.

**Tests** : `lune run tools/lune/run_tests PosesVivantes` (sur les 38 vrais squelettes), puis `Poses`, `Monster`, `Monstres`, `Styles`.
Drapeau éteint : 89 280 poses et choix comparés à `b3306baf`, 0 différence.
Coût du calcul sous lune, par monstre et par image : quadrupède en marche 13 → 40 µs, colosse 7 → 27 µs, volant 2 → 4 µs. Vingt monstres proches : environ 0,5 ms de plus sur cette machine ; à mesurer sur téléphone.

**Planches** : `art/preview/monstres_anim/<espèce>.jpg` (8 monstres du Val d'Aube). Les refaire :
`blender -b -P tools/monstres/planches_anim.py -- loup_gris <dossier> --anims marche,m1,mort` (`--apres` : sans la ligne « avant » ; `--mesures` : chiffres seuls).

**À regarder dans Studio** (profil `tranche`)
1. Loup et mulot en marche puis en course : pieds, cadence. Les petits montent à 4 ou 5 pas par seconde ; en course leurs pieds glissent un peu, exprès.
2. Corbeau : décollage et retour au sol (0,2 s), et la barre de vie, qui ne monte pas avec lui.
3. Esquiver au moment du coup : le geste et les dégâts doivent coïncider.
4. Tuer chaque espèce sur une pente : le corps se pose sur un plan horizontal, pas sur la pente.

**Pas testé** : Studio, téléphone, `ModelAnimator` et `MonsterVisuals` avec de vraies pièces (types vérifiés seulement ; les planches refont leur calcul). Animations de charge et de cône : inchangées.
**Restes connus** : à la mort, un chapeau ou des bois s'enfoncent un peu dans le sol, exprès (sinon ils tiennent le corps en l'air) ; `faucon_des_digues` n'a toujours pas de modèle envoyé (`lot_e_01`).
