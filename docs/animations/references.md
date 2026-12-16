# Vidéos de référence : fiche d'analyse

**État au 13/12/2026 : les deux vidéos n'ont pas été reçues.** Aucune image n'a été extraite et
rien n'a été comparé à l'image près. Cette fiche reprend les observations du document
`systeme_animations_combat.md` (§3) et indique comment chacune est traduite dans le jeu. Il reste à
refaire la lecture (§10) quand les fichiers seront déposés dans le dépôt.

| Observation (§3) | Traduction dans le jeu | Où |
|---|---|---|
| Postures basses et larges, jamais « debout droit » | Gardes et poses fléchies, pieds placés par cinématique inverse | `shared/data/combat/moves/*.lua` |
| Forte rotation du buste, tours complets | Buste et bassin animés à chaque coup, finishers à 360° (épées, fléaux) | fiches de poses |
| Coups qui alternent gauche et droite | Trajectoires du §16, vérifiées par un test | `tests/CombatAnim.spec.lua` |
| Arc de taille en croissant au moment de l'impact | Arcs en pièces néon, 4 styles | `docs/animations/vfx.md` |
| Traînées fines sur les lames | 7 presets de traînée | idem |
| Dash-taille : foncer, puis impact en couches et débris | Brique `dash_slash` (capacité « Percée fulgurante ») | `bibliotheque_briques.md` |
| Même animation, palettes différentes | Un profil visuel par arme (thème, traînée, arc, vitesse, échelle) | `shared/logic/combat/Profiles.lua` |
| Anticipation lente, frappe rapide, pause, retour | Courbes d'accélération par pose, hitstop, secousse de caméra | `Choreo`, `AnimPlayer`, `CombatFx` |

Écart assumé : l'intensité des effets est plus sobre que dans les références (style semi-réaliste
demandé par le plan). Voir la question 11 de `docs/questions_ouvertes.md`.
