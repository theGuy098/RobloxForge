--!strict
-- Tutoriel guidé des dix premières minutes (données). Chaque étape attend un événement du jeu
-- (`trigger`) ; l'ordre affiché est indicatif : un événement arrivé en avance valide l'étape d'avance.
-- `optional` : l'étape ne bloque pas la fin du tutoriel (le joueur n'a pas toujours l'occasion de la faire).
-- `target` : si présent, l'événement doit viser cet identifiant (PNJ, lieu...).
-- `hint` : indice proposé au bout de 90 s d'attente sur l'étape (voir shared/logic/TutorialPlan.lua).
-- Récompenses modestes ; matériaux et consommables cités existent dans MaterialData et ConsumableData.
-- Les touches citées sont celles du code : Z Q S D (AZERTY), R et F (compétences), I (inventaire).

local ServerConfig = require("./ServerConfig")

export type Reward = {
	xp: number,
	ecus: number,
	materials: { [string]: number }?,
	consumables: { [string]: number }?,
}

export type Step = {
	id: string,
	title: string,
	pc: string,
	touch: string,
	trigger: string,
	target: string?,
	optional: boolean?,
	-- Drapeau du système que l'étape demande : éteint, l'étape n'est ni montrée ni exigée.
	feature: string?,
	hint: string,
	reward: Reward,
}

-- Événements fixes que le jeu doit émettre. `zoneEntered:<id>` ouvre une famille (un par lieu).
local FIXED_TRIGGERS = {
	"moved",
	"cameraMoved",
	"attacked",
	"dodged",
	"skillUsed",
	"gathered",
	"lootPicked",
	"inventoryOpened",
	"itemEquipped",
	"npcTalked",
	"crafted",
	"potionUsed",
	"mapOpened",
}

local steps: { Step } = {
	{
		id = "deplacement",
		title = "Se déplacer",
		pc = "Avance avec Z, Q, S, D ou les flèches directionnelles.",
		touch = "Glisse le pouce sur le joystick de gauche pour marcher.",
		trigger = "moved",
		hint = "Le joystick, ou les touches de direction sur PC, font avancer ton personnage.",
		reward = { xp = 20, ecus = 10 },
	},
	{
		id = "camera",
		title = "Regarder autour de soi",
		pc = "Déplace la souris pour orienter la caméra.",
		touch = "Glisse le doigt sur l'écran, hors des boutons, pour tourner la vue.",
		trigger = "cameraMoved",
		hint = "La caméra suit la souris, ou un glissement du doigt hors des boutons.",
		reward = { xp = 15, ecus = 5 },
	},
	{
		id = "attaque",
		title = "Frapper",
		pc = "Clic gauche pour frapper ; enchaîne les clics pour un combo.",
		touch = "Appuie sur le bouton d'attaque tactile pour frapper.",
		trigger = "attacked",
		hint = "Approche-toi d'une créature, puis frappe-la.",
		reward = { xp = 30, ecus = 10 },
	},
	{
		id = "esquive",
		title = "Esquiver",
		pc = "Appuie sur Q (A sur AZERTY) pour esquiver au dernier moment.",
		touch = "Appuie sur le bouton d'esquive juste avant le coup adverse.",
		trigger = "dodged",
		hint = "Esquive pendant que la créature lève son coup : le moment juste est court.",
		reward = { xp = 30, ecus = 10 },
	},
	{
		id = "competence",
		title = "Première compétence",
		pc = "Appuie sur R pour lancer ta première compétence (F pour la seconde).",
		touch = "Appuie sur un emplacement de compétence à l'écran.",
		trigger = "skillUsed",
		optional = true,
		hint = "Les compétences se lancent avec R et F sur PC.",
		reward = { xp = 40, ecus = 15 },
	},
	{
		id = "recolte",
		title = "Récolter une ressource",
		pc = "Approche-toi d'une ressource, appuie sur E, puis clique quand le trait est dans la zone claire.",
		touch = "Approche-toi d'une ressource, touche l'invite, puis touche quand le trait est dans la zone claire.",
		trigger = "gathered",
		feature = "recolte",
		hint = "Les arbres, les plantes et les filons autour du village se récoltent.",
		reward = { xp = 40, ecus = 15 },
	},
	{
		id = "butin",
		title = "Ramasser un butin",
		pc = "Approche-toi du butin qui brille et ramasse-le.",
		touch = "Approche-toi du butin qui brille et ramasse-le.",
		trigger = "lootPicked",
		feature = "monstresVal",
		hint = "Le butin se trouve dans les coffres et après les boss ; approche-toi pour le prendre.",
		reward = { xp = 30, ecus = 20 },
	},
	{
		id = "inventaire",
		title = "Ouvrir l'inventaire",
		pc = "Appuie sur I pour ouvrir ton inventaire.",
		touch = "Ouvre l'inventaire depuis le menu de l'écran.",
		trigger = "inventoryOpened",
		hint = "Sur PC, la touche I ouvre l'inventaire ; sur mobile, utilise le menu de l'écran.",
		reward = { xp = 20, ecus = 5 },
	},
	{
		id = "equiper",
		title = "Équiper un objet",
		pc = "Dans l'inventaire (I), choisis un objet puis Équiper.",
		touch = "Dans l'inventaire, touche un objet puis Équiper.",
		trigger = "itemEquipped",
		hint = "Un objet équipé améliore tes statistiques : ouvre-le puis choisis Équiper.",
		reward = { xp = 40, ecus = 20 },
	},
	{
		id = "pnj",
		title = "Parler à un habitant",
		pc = "Approche-toi du forgeron Haldren et appuie sur E pour lui parler.",
		touch = "Approche-toi du forgeron Haldren et touche-le pour lui parler.",
		trigger = "npcTalked",
		target = "val_daube_forgeron",
		feature = "habitantsVal",
		hint = "Haldren se tient à sa forge, à l'est de la place du village.",
		reward = { xp = 50, ecus = 30, consumables = { potion_soin = 2 } },
	},
	{
		id = "artisanat",
		title = "Forger un lingot",
		pc = "Auprès du forgeron, ouvre la Forge et fabrique un lingot avec deux fers bruts.",
		touch = "Auprès du forgeron, ouvre la Forge et fabrique un lingot avec deux fers bruts.",
		trigger = "crafted",
		optional = true,
		hint = "Deux morceaux de fer brut donnent un lingot ; la Forge se trouve chez le forgeron.",
		reward = { xp = 60, ecus = 30, materials = { bois_cendre = 2 } },
	},
	{
		id = "potion",
		title = "Boire une potion",
		pc = "Ouvre l'inventaire (I) et utilise une potion de soin.",
		touch = "Ouvre l'inventaire et utilise une potion de soin.",
		trigger = "potionUsed",
		hint = "Les potions se trouvent dans l'inventaire ; une potion de soin rend des points de vie.",
		reward = { xp = 30, ecus = 10 },
	},
	{
		id = "carte",
		title = "Ouvrir la carte",
		pc = "Ouvre la carte depuis l'interface.",
		touch = "Ouvre la carte depuis l'interface.",
		trigger = "mapOpened",
		hint = "La carte montre les villes et les relais ; elle se trouve dans l'interface.",
		reward = { xp = 20, ecus = 5 },
	},
	{
		id = "ville",
		title = "Entrer à Brèchemoulin",
		pc = "Suis la route vers le nord jusqu'à Brèchemoulin, la cité de forge.",
		touch = "Suis la route vers le nord jusqu'à Brèchemoulin, la cité de forge.",
		trigger = "zoneEntered:brechemoulin",
		hint = "Suis la route qui part du port vers le nord ; la cité apparaît au bout du chemin.",
		reward = { xp = 100, ecus = 50, materials = { fer_brut = 4 } },
	},
}

-- Drapeau `histoireSecours` : l'ordre où chaque étape est faisable au moment où on la demande (le forgeron d'abord ;
-- s'équiper après la première arme ; les étapes facultatives à la fin).
local ORDER = {
	"deplacement",
	"camera",
	"pnj",
	"attaque",
	"esquive",
	"recolte",
	"butin",
	"inventaire",
	"potion",
	"carte",
	"equiper",
	"competence",
	"artisanat",
	"ville",
}

-- La ville est à 3 400 studs et l'histoire y conduit au niveau 8 : elle ne retient plus la fin du tutoriel.
local VILLE = "La Route du Festival mène à Brèchemoulin, à l'ouest ; l'histoire t'y conduira."

local function stepsFor(features: any): { Step }
	if features.histoireSecours ~= true then
		return steps
	end
	local byId: { [string]: Step } = {}
	for _, step in steps do
		byId[step.id] = step
	end
	local list: { Step } = {}
	for _, id in ORDER do
		local step = byId[id]
		if id == "ville" then
			step = table.clone(step)
			step.optional = true
			step.pc, step.touch, step.hint = VILLE, VILLE, VILLE
		end
		table.insert(list, step)
	end
	return list
end

local TutorialData = {
	-- Le profil de démarrage est déjà appliqué quand ce module est chargé (ServerConfig).
	steps = stepsFor((ServerConfig :: any).features),
	stepsFor = stepsFor,
	fixedTriggers = FIXED_TRIGGERS,
	-- Une étape dont le système est éteint ne bloque jamais. Hors partie (quêtes éteintes), tout est compté.
	isAvailable = function(step: Step): boolean
		local features = (ServerConfig :: any).features
		return step.feature == nil or features.quests ~= true or features[step.feature] == true
	end,
	-- Délai (s) avant l'indice, puis avant le bouton « passer » : voir TutorialPlan.
	hintAfterSeconds = 90,
	skipAfterSeconds = 180,
}

return TutorialData
