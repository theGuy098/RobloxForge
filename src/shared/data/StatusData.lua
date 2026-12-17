--!strict
-- Catalogue des altérations d'état (données uniquement, aucune logique).
-- Chaque statut décrit :
--   id, name (nom affiché, français), icon : absent pour l'instant (identifiant d'icône à résoudre
--     plus tard côté interface),
--   category : "nocif" | "bénéfique",
--   school : type d'effet (brûlure = "feu", ...) ; sert aux résistances, les bénéfiques les ignorent,
--   duration : durée de base en secondes,
--   stacking : { max, policy } avec policy = "refresh" (la durée repart, pas de cumul),
--              "stack" (une charge de plus, jusqu'à max, dégâts et malus proportionnels) ou
--              "ignore" (une nouvelle application est refusée tant que le statut est actif),
--   tick : { interval, maxHealthFraction?, flat?, heal? } : effet périodique, en fraction de la vie
--     maximum et/ou en valeur plate par tick ; heal = vrai pour un soin,
--   modifiers : { speedMul?, damageTakenMul?, canCast?, canMove? } ; une valeur absente vaut
--     neutre (vitesse 1, dégâts reçus 1, lancer et déplacement permis),
--   phases : liste ordonnée { untilFraction, speedMul?, canMove?, canCast? } qui remplace les
--     modifiers selon la part de durée écoulée (ex. gel : ralentissement puis immobilisation),
--   boss : { mode = "halve" | "immune" } : règle appliquée aux boss (durée moitié ou immunité),
--   diminishing : vrai si les étourdissements successifs perdent en durée (voir StatusEffects),
--   dispellable : vrai si un nettoyage peut le retirer,
--   color : { r, g, b } sur 0 à 255.

export type Modifiers = {
	speedMul: number?,
	damageTakenMul: number?,
	canCast: boolean?,
	canMove: boolean?,
}

export type Phase = {
	untilFraction: number,
	speedMul: number?,
	canMove: boolean?,
	canCast: boolean?,
}

export type Status = {
	id: string,
	name: string,
	category: string,
	school: string,
	duration: number,
	stacking: { max: number, policy: string },
	tick: { interval: number, maxHealthFraction: number?, flat: number?, heal: boolean? }?,
	modifiers: Modifiers,
	phases: { Phase }?,
	boss: { mode: string }?,
	diminishing: boolean,
	dispellable: boolean,
	color: { number },
}

local StatusData = {}

-- Annoté : chaque entrée doit respecter le type Status (champs optionnels compris).
local list: { Status } = {
	{
		id = "brulure",
		name = "Brûlure",
		category = "nocif",
		school = "feu",
		duration = 6,
		-- Chaque charge ajoute des dégâts : trois charges brûlent trois fois plus vite.
		stacking = { max = 3, policy = "stack" },
		tick = { interval = 1, maxHealthFraction = 0.015 },
		modifiers = {},
		diminishing = false,
		dispellable = true,
		color = { 255, 120, 40 },
	},
	{
		id = "gel",
		name = "Gel",
		category = "nocif",
		school = "givre",
		duration = 4,
		stacking = { max = 1, policy = "refresh" },
		-- Le gel ralentit d'abord à moitié, puis immobilise jusqu'à la fin.
		modifiers = { speedMul = 1, canMove = true },
		phases = {
			{ untilFraction = 0.5, speedMul = 0.5 },
			{ untilFraction = 1, speedMul = 0, canMove = false },
		},
		-- Les boss sont trop massifs pour être figés : ils ne subissent pas le gel.
		boss = { mode = "immune" },
		diminishing = false,
		dispellable = true,
		color = { 140, 220, 255 },
	},
	{
		id = "poison",
		name = "Poison",
		category = "nocif",
		school = "poison",
		duration = 10,
		stacking = { max = 1, policy = "refresh" },
		tick = { interval = 1, flat = 2 },
		modifiers = {},
		diminishing = false,
		dispellable = true,
		color = { 120, 220, 60 },
	},
	{
		id = "saignement",
		name = "Saignement",
		category = "nocif",
		school = "physique",
		duration = 8,
		stacking = { max = 5, policy = "stack" },
		tick = { interval = 1, maxHealthFraction = 0.005 },
		modifiers = {},
		diminishing = false,
		dispellable = true,
		color = { 200, 20, 30 },
	},
	{
		id = "etourdissement",
		name = "Étourdissement",
		category = "nocif",
		school = "controle",
		duration = 2,
		-- Un étourdi ne peut pas être ré-étourdi tant qu'il l'est : on ne cumule pas le contrôle.
		stacking = { max = 1, policy = "ignore" },
		modifiers = { speedMul = 0, canMove = false, canCast = false },
		boss = { mode = "halve" },
		diminishing = true,
		-- Le contrôle ne se dissipe pas : il faut attendre la fin de l'étourdissement.
		dispellable = false,
		color = { 255, 230, 90 },
	},
	{
		id = "ralentissement",
		name = "Ralentissement",
		category = "nocif",
		school = "controle",
		duration = 4,
		stacking = { max = 1, policy = "refresh" },
		modifiers = { speedMul = 0.5 },
		diminishing = false,
		dispellable = true,
		color = { 120, 170, 255 },
	},
	{
		id = "silence",
		name = "Silence",
		category = "nocif",
		school = "controle",
		duration = 4,
		stacking = { max = 1, policy = "refresh" },
		modifiers = { canCast = false },
		boss = { mode = "halve" },
		diminishing = false,
		dispellable = true,
		color = { 180, 90, 255 },
	},
	{
		id = "protection",
		name = "Protection",
		category = "bénéfique",
		school = "soutien",
		duration = 10,
		stacking = { max = 1, policy = "refresh" },
		-- Réduit les dégâts reçus de 20 %.
		modifiers = { damageTakenMul = 0.8 },
		diminishing = false,
		dispellable = true,
		color = { 255, 210, 120 },
	},
	{
		id = "regeneration",
		name = "Régénération",
		category = "bénéfique",
		school = "soutien",
		duration = 8,
		stacking = { max = 1, policy = "refresh" },
		tick = { interval = 1, maxHealthFraction = 0.02, heal = true },
		modifiers = {},
		diminishing = false,
		dispellable = false,
		color = { 120, 255, 170 },
	},
}

StatusData.list = list

return StatusData
