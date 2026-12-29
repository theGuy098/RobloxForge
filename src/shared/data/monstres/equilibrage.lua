--!strict
-- Équilibrage des attaques de monstres (M1, charge, cône) et des contrôles subis.
-- Distances en studs, durées en secondes. Les dégâts sont des multiplicateurs de la base
-- (MonsterAIData.damage). La logique est dans shared/logic/monstres/Attaques.lua.
-- Toutes les portées se mesurent à partir du bord du monstre, devant lui.

local Equilibrage = {
	-- Bornes de taille : les valeurs { petit, grand } sont interpolées entre les deux.
	tailles = { petite = 2, grande = 14 },

	-- Délai entre deux débuts de M1, selon m1.cadenceKey du catalogue.
	cadences = { rapide = 1.2, normale = 1.7, lente = 2.4, distance = 2.2 },

	m1 = {
		-- Préparation (s avant le premier impact) selon la masse, lue sur la hauteur : l'annonce doit se lire sur
		-- téléphone. Les dégâts par seconde ne changent pas : le cycle est fixé par `cadences` (début à début).
		preparation = { petit = 0.3, moyen = 0.45, gros = 0.7 },
		masses = { moyen = 3.5, gros = 7 }, -- hauteurs (studs) à partir desquelles un monstre est moyen, gros
		intervalle = 0.25, -- entre deux coups d'un enchaînement
		recuperation = 0.25,
		degats = 0.65, -- total de l'enchaînement, réparti entre ses coups
		-- portee : { petit, grand } ; angle : ouverture de l'arc devant le monstre.
		classes = {
			Contact = { portee = { 3, 5 }, angle = 150 },
			Melee = { portee = { 6, 9 }, angle = 120 },
			Allonge = { portee = { 10, 14 }, angle = 90 },
			Distance = { portee = { 30, 60 }, angle = 90 },
		},
		vitesseProjectile = 120, -- tête chercheuse, plus rapide que l'esquive (70)
	},

	charge = {
		longueur = { min = 8, max = 20 },
		vitesse = 40,
		recuperation = { 0.5, 0.8 }, -- vulnérable après la ruée, selon la taille
		recharge = 10,
		premiere = 1.5, -- délai après le repérage
		marge = 3, -- pas de charge contre un joueur collé au monstre
		trajetMin = 4, -- sous cette longueur libre (eau, zone sûre), pas de charge
		nouvelEssai = 2,
		degats = 1.6,
	},

	cone = {
		angle = { min = 60, max = 120 },
		declenchement = 0.85, -- part du rayon sous laquelle le cône est tenté
		frappe = 0.3, -- durée du balayage
		recuperation = 0.4,
		recharge = 8,
		premiere = 4,
		degats = 1.4,
	},

	entreSpeciales = 4, -- répit après une charge ou un cône
	preparationMin = 0.4, -- plancher d'un marqueur, même si le catalogue dit moins

	controles = {
		-- Étourdissement léger après un coup du joueur : ajouté à chaque coup, avec un plafond.
		etourdissementLeger = 0.4,
		etourdissementLegerMax = 1,
		ralentissement = 0.6, -- cadence et vitesse d'animation
		brulureIntervalle = 1, -- une annulation par brûlure au maximum par seconde
	},

	-- Bêtes des repaires, drapeau `combatsVal` (shared/logic/combat/CombatsVal).
	combatsVal = {
		-- Vie : facteur d'espèce borné à [vieMin, vieMax], puis multiplié par `vie`. Combat de 4 à 7 s à
		-- niveau égal avec l'épée de départ (60 % d'efficacité).
		vie = 0.58,
		vieMin = 0.7,
		vieMax = 1,
		-- Part de l'expérience (et des écus) d'une bête : les combats sont plus courts, la chasse ne doit
		-- pas rapporter beaucoup plus à la minute.
		experience = 0.75,
		attaquants = 2, -- bêtes qui frappent le même joueur en même temps
		garde = 4, -- s sans frapper avant de laisser la place
		ecart = 5, -- studs ajoutés à la portée pour le cercle d'attente
		allure = 0.5, -- part de la vitesse de course sur le cercle
	},

	-- Espèce absente du catalogue (ou entrée incomplète).
	repli = {
		m1 = { portee = "Melee", coups = 1, cadenceKey = "normale" },
		charge = { longueur = 12, preparation = 0.9 },
		cone = { angle = 90, portee = 8, preparation = 0.9 },
	},
}

return Equilibrage
