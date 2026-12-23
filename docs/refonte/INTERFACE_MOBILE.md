# Interface sur téléphone : soignée, cohérente, sans aucun chevauchement

Exigence du créateur (23 décembre 2026). Il joue sur téléphone, en paysage. **Aucune version avec interface n'est publiée si ce contrôle échoue.**

## Règles
1. **Rien ne se chevauche, rien ne sort de l'écran**, rien ne passe sous l'encoche, la barre du bas, le bouton de menu de Roblox, le chat, le joystick ou le bouton de saut.
2. Deux zones de pouce : déplacement à gauche, action à droite. Le centre et le haut restent libres pour voir le monde.
3. Cibles tactiles de 44 pixels au moins, espacées de 8. Texte de 12 points au moins, jamais coupé, en français comme en anglais (l'anglais et le français n'ont pas la même longueur).
4. Une seule fenêtre à la fois. Ouvrir une page masque l'écran de jeu ; la fermer rend tout comme avant.
5. Même style partout : palette, cadres, icônes, marges et animations d'un seul système (`Theme`, version d'Atelier). Aucun écran ancien au milieu des nouveaux.
6. Presque rien à l'écran en exploration (plan §20.5) : vie et énergie seulement quand elles changent, compétences seulement en combat.
7. Lisible sur un ciel clair, un couchant orange, la nuit et la neige.

## Contrôle automatique (à faire passer avant chaque publication)
- **Tailles** : 640 x 360, 667 x 375, 740 x 360, 812 x 375, 844 x 390, 896 x 414, 915 x 412, 932 x 430, tablette 1 024 x 768, ordinateur 1 280 x 720 et 1 920 x 1 080, avec les marges d'encoche des deux côtés.
- **États** : exploration, combat, combat de boss, dialogue, chaque page ouverte, message d'or, butin, quête suivie, groupe de cinq, mort, noms et nombres très longs.
- Pour chaque couple, calcul des rectangles réels : zéro chevauchement non voulu, zéro débordement, zéro cible trop petite. Un échec nomme les deux éléments.
- Une capture de chaque écran principal, en trois tailles, regardée avant publication et envoyée au créateur.

## Ordre
Après la fusion du code (étape 1.1), avec l'interface d'Atelier. Le contrôle s'écrit d'abord, les corrections ensuite.
