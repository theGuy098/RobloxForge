--!strict
-- Réglages de l'animation des monstres côté client (§13 et §4.4). Valeurs de départ.
-- Distances en studs depuis la caméra, durées en secondes.

return {
	distancePleine = 90, -- jusque-là : animation à chaque image
	distanceCoupee = 200, -- au-delà : pose de repos, le modèle suit seulement son Part
	intervalleReduit = 1 / 15, -- entre les deux : délai entre deux mises à jour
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
