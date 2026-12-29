# Branchement : arbre de la marque

**Drapeau** : `arbreMarque` (éteint). Déjà branché par le pilote : drapeau, `ArbreService`, remotes, textes.
La page est maintenant branchée (`Hud`, `MenuEntries`, icône `arbre`). Rien à ajouter dans les fichiers réservés.
La conversion du profil est **définitive** (voir `sauvegarde.md`).

**Ce que fait le joueur** : marque dans la main, « L'arbre de la marque » (après « Personnage »), toucher un rond de la
première rangée, lire « +1,5 Force » et à quoi ça sert, maintenir le bouton. La page Statistiques y renvoie.

**Effets des nœuds** : tous les nœuds (mineur, notable, technique, clef) ne donnent que des points de stat, lus par le
serveur via `StatsAuto.stats`. Aucun n'est mort, mais :
- Force agit toujours (dégâts, charge) ; Intelligence et Concentration aussi à la forge (`ForgeService.lua`, `statScore`).
- Agilité, Endurance, Esprit n'agissent que par les compétences de classe de cette stat (`shared/logic/Skills.lua`,
  `statOf`). **Sans classe, ces nœuds ne changent rien.** Endurance ne donne pas de vie.
- « Technique » ne donne pas encore de compétence (la fiche le dit) ; une « clef » n'est qu'un gros gain avec un
  défaut, pas encore une règle de jeu. À faire : `shared/logic/ArbreMarque.lua`, `Arbre.fiche`, puis le service du
  combat qui lira la règle.

**Manque** : rien n'annonce le point gagné à la montée de niveau (guide §5.2). `Hud.lua` (`badge`) lit
`unspentPoints`, toujours 0 après conversion, et son cadre est caché ; à faire dans `StatusBar` ou `MarkMenu`.

**Tests** : ArbreMarque, HudMenuEntries, CharacterSheet, StringsExtra, TextesEnDur, InterfaceMobile (verts) ;
`lune run tools/interface/controler_arbre tout` (0 faute).

**Studio, à regarder** : glisser l'arbre au doigt sans acheter ; appui maintenu ; son `arbre.noeud` ; le premier
anneau visible sur le téléphone ; les traits entre les nœuds ; réattribution refusée pendant un échange avec écus.

**Non testé** : Studio ; `ArbreService` (pas de test de service, dont le refus `in_trade`) ; le son.
