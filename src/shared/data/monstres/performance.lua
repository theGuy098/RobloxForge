--!strict
-- Réglages de l'animation des monstres côté client (§13 et §4.4). Valeurs de départ.
-- Distances en studs depuis la caméra, durées en secondes.

return {
	-- Cadence de mise à jour de la pose selon la distance à la caméra (logic/monstres/Cadence) : jusqu'à `jusqua`
	-- studs, une mise à jour tous les `intervalle` secondes (0 : à chaque image). Mesuré : 20 monstres animés
	-- coûtaient 8,2 ms par image sur PC, soit 25 à 40 ms sur téléphone.
	paliersDistance = {
		{ jusqua = 45, intervalle = 0 },
		{ jusqua = 90, intervalle = 1 / 30 },
		{ jusqua = 200, intervalle = 1 / 15 },
	},
	distanceCoupee = 200, -- au-delà : pose de repos, le modèle suit seulement son Part
	intervalleRepos = 1 / 8, -- au-delà de distanceCoupee : suivi du Part au repos, à cette cadence
	-- Multiplicateur de ces intervalles selon le préréglage de qualité (QualityController.current).
	facteurQualite = { tres_bas = 2, bas = 1.5, moyen = 1, haut = 1 },
	-- Contact au sol (ModelAnimator.colle) : mesure complète (toutes les pièces) quand le monstre se pose de façon
	-- inhabituelle, légère (les 12 pièces les plus basses de la pose) une mise à jour sur `colleCycle` sinon.
	colleCycle = 3,
	colleImagesCompletes = 3, -- mises à jour complètes après un changement d'animation
	colleRafraichit = 30, -- mises à jour entre deux choix des pièces suivies
	colleSuivies = 12, -- pièces suivies en mesure légère
	-- Un changement d'échelle plus petit que cela (part de l'échelle) ne redimensionne pas les pièces.
	seuilEchelle = 0.012,
	recherche = 0.5, -- délai entre deux recherches de nouveaux monstres

	fondu = 0.2, -- entre deux animations
	fonduBref = 0.08, -- réaction et phases d'une même attaque, pour ne pas ramollir le coup
	reaction = 0.45, -- durée d'une réaction à un coup
	mort = 1.4, -- effondrement
	mortTenue = 1.2, -- le corps reste au sol avant de disparaître
	flash = 0.1,
	arretImpact = 0.06, -- courte pause à l'instant de la touche

	vitesseImmobile = 0.4, -- en dessous (studs/s), le monstre est au repos
	rotationMax = 12, -- radians par seconde
	teleportation = 20, -- au-delà (studs), le modèle est replacé sans glisser

	-- Salle d'exposition.
	galerie = {
		cycles = 2, -- répétitions de chaque animation
		dureeDeplacementMin = 2, -- marche et course durent au moins ce temps
		repos = 3, -- durée d'un cycle de repos
		etourdi = 1.7,
		pause = 0.5, -- repos entre deux attaques
	},
}
