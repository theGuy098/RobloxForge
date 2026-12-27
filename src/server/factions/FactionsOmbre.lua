--!strict
-- Les trois factions cachées et le double jeu (PD §6.1, §6.2) : offre, travail, soupçon, mission double, procès.
-- SECRET D'AUTEUR : ce module reste côté serveur. Aucun nom, identifiant ou texte d'ici ne va dans shared/ ni
-- dans client/ ; un joueur ne reçoit que la phrase qui le concerne, au moment où elle lui est dite, déjà écrite.
-- Le soupçon n'est jamais envoyé en chiffre : seul le ton des gens change.
--
-- Écrit dans `data.factions` : `hidden`, `ranks`, `suspicion` (schéma), et trois champs facultatifs, `shade`
-- (mérite par faction, travail du jour), `double` (mission double de la semaine) et `trial` (procès en cours).

export type Line = { fr: string, en: string }
export type Shade = {
	merit: { [string]: number },
	day: number,
	earned: number,
	calmed: number,
	week: number,
	answered: boolean,
}

local Ombre = {}

local function line(fr: string, en: string): Line
	return { fr = fr, en = en }
end

Ombre.opensAfter = "c3_05"
Ombre.thresholds = { 0, 100, 300, 750, 1500 }
Ombre.meritPerDay = 40
Ombre.MAX_SUSPICION = 100
-- Le travail au grand jour calme les soupçons : points par acte, et au plus par jour.
Ombre.calmPerAct = 1
Ombre.calmPerDay = 6
-- Soupçon après un pot-de-vin, et heures de gain qu'il coûte.
Ombre.bribeLevel = 50
Ombre.bribeHours = 2
-- Un transfuge arrive avec ce qu'il sait.
Ombre.defectorMerit = 60

Ombre.order = { "murmurants", "sans_sceau", "passeurs" }

Ombre.byId = {
	murmurants = {
		npc = "croquevase_habitant",
		name = line("Les Murmurants", "The Whisperers"),
		creed = line("« Ce qui repose parle encore. »", "“What rests still speaks.”"),
		offer = line(
			"Tu t'arrêtes devant les tombes. Les autres pressent le pas. Reviens cette nuit, sans lampe. On t'apprendra à écouter.",
			"You stop at graves. Other folk walk faster. Come back tonight, no lamp. We'll teach you to listen."
		),
		welcome = line(
			"Pas de serment. Donne-nous un nom que plus personne ne dit. Voilà. Tu es des nôtres.",
			"No oath here. Give us a name nobody says any more. There. You're one of us."
		),
		-- Mérite et soupçon par service rendu.
		tasks = {
			listen_grave = { merit = 8, suspicion = 3 },
			carry_remedy = { merit = 10, suspicion = 5 },
			hide_marked = { merit = 14, suspicion = 9 },
		},
		discount = { soins = 0.03 },
	},
	sans_sceau = {
		npc = "aureval_personne",
		name = line("Les Sans-Sceau", "The Sealless"),
		creed = line("« Ce qui parle se vend. »", "“What speaks can be sold.”"),
		offer = line(
			"J'ai trois choses à vendre et une à acheter : tes oreilles. Tu gardes ton blason, je ne regarde jamais les blasons.",
			"I've three things to sell and one to buy: your ears. Keep your badge on. I never look at badges."
		),
		welcome = line(
			"Marché conclu. Si on te demande mon nom, dis la vérité : personne.",
			"Then we have a deal. If anyone asks my name, tell the truth: nobody."
		),
		tasks = {
			sell_rumour = { merit = 8, suspicion = 4 },
			forge_paper = { merit = 12, suspicion = 7 },
			fence_goods = { merit = 12, suspicion = 8 },
		},
		discount = { boutique = 0.02 },
	},
	passeurs = {
		npc = "port_de_mareval_passeur",
		name = line("Les Passeurs de nuit", "The Night Ferrymen"),
		creed = line("« Ce qui se vend doit passer. »", "“What is sold must cross.”"),
		offer = line(
			"Le jour, je transporte des caisses. La nuit, elles respirent. J'ai besoin de quelqu'un qui sache ramer sans parler.",
			"By day I carry crates. By night, the crates breathe. I need someone who can row and keep quiet."
		),
		welcome = line(
			"On laisse toujours une porte ouverte. À partir de ce soir, tu en as la clé.",
			"We always leave one door open. As of tonight, you hold the key."
		),
		tasks = {
			night_crossing = { merit = 12, suspicion = 6 },
			open_hideout = { merit = 10, suspicion = 5 },
			hide_marked = { merit = 14, suspicion = 9 },
		},
		discount = { passage = 0.04 },
	},
} :: { [string]: any }

-- Ce qu'on te dit quand on commence à douter de toi : jamais un chiffre, toujours une phrase de trop.
Ombre.tones = {
	{
		at = 30,
		lines = {
			line(
				"Tu as l'air fatigué. Tu dors mal, en ce moment ?",
				"You look tired. Not sleeping well?"
			),
			line(
				"On t'a cherché hier soir. Ce n'était rien d'important.",
				"We looked for you last night. Nothing important."
			),
		},
	},
	{
		at = 60,
		lines = {
			line(
				"Tu reviens d'où, déjà ? Non, dis-le-moi encore une fois.",
				"Where were you again? No, tell me one more time."
			),
			line(
				"Ce garde-là ? Il prend l'air. Il prend souvent l'air derrière toi.",
				"That guard? Getting some air. He often gets some air right behind you."
			),
		},
	},
	{
		at = 85,
		lines = {
			line(
				"On ne te demande rien. On note l'heure, c'est tout.",
				"Nobody's asking you anything. We're just writing down the time."
			),
			line(
				"Vide tes poches. Je plaisante. Presque.",
				"Turn out your pockets. I'm joking. Mostly."
			),
		},
	},
} :: { { at: number, lines: { Line } } }

-- Mission double : un même fait, deux demandes contraires.
Ombre.doubles = {
	{
		day = line(
			"Un homme sans papiers dort dans la grange du péage. Ramène-le au poste.",
			"There's a man with no papers asleep in the toll barn. Bring him in."
		),
		night = line(
			"Il dort dans la grange du péage. Réveille-le avant eux.",
			"He's asleep in the toll barn. Wake him before they do."
		),
	},
	{
		day = line(
			"Un registre a disparu. Retrouve-le et rends-le avant dimanche.",
			"A ledger has gone missing. Find it and hand it in before Sunday."
		),
		night = line(
			"Tu vas trouver un registre. Trois pages doivent se perdre en route.",
			"You're going to find a ledger. Three pages need to get lost on the way."
		),
	},
	{
		day = line(
			"Une barque passe sans payer, la nuit. Donne-nous l'heure.",
			"A boat slips past without paying, at night. Get us the hour."
		),
		night = line(
			"Ils veulent l'heure de la barque. Donne-leur une heure. Pas la bonne.",
			"They want the hour of the boat. Give them an hour. Just not the right one."
		),
	},
	{
		day = line(
			"Quelqu'un vide les caisses d'offrandes. Regarde qui, et parle-nous.",
			"Someone's emptying the offering boxes. See who it is and tell us."
		),
		night = line(
			"Les caisses d'offrandes nourrissent six enfants. Tu n'as rien vu.",
			"Those offering boxes feed six children. You saw nothing."
		),
	},
} :: { { day: Line, night: Line } }

Ombre.doubleChoices = {
	{ id = "jour", text = line("Faire ce que demande le blason", "Do what the badge asks") },
	{ id = "ombre", text = line("Faire ce que demande la nuit", "Do what the night asks") },
	{ id = "mentir", text = line("Mentir aux deux", "Lie to both of them") },
}
local DOUBLE_EFFECTS = {
	jour = { merit = 0, suspicion = -15, public = 20 },
	ombre = { merit = 25, suspicion = 20, public = 0 },
	mentir = { merit = 12, suspicion = 30, public = 10 },
}

Ombre.trial = line(
	"On t'a suivi. On a compté. On ne crie même pas, on pose tes deux blasons sur la table, l'un à côté de l'autre. « Explique. »",
	"They followed you. They kept count. Nobody even shouts. They lay both your badges on the table, side by side. “Explain.”"
)
Ombre.trialChoices = {
	{ id = "avouer", text = line("Tout dire", "Tell them everything") },
	{ id = "payer", text = line("Poser une bourse sur la table", "Put a purse on the table") },
	{
		id = "partir",
		text = line("Reprendre l'autre blason et sortir", "Pick up the other badge and walk out"),
	},
}

local SECONDS_PER_DAY = 86400

local function int(value: any, default: number, min: number, max: number): number
	return if type(value) == "number" and value == value
		then math.clamp(math.floor(value), min, max)
		else default
end

local function dayOf(now: any): number?
	return if type(now) == "number"
			and now == now
			and now >= 0
			and now < math.huge
		then math.floor(now / SECONDS_PER_DAY)
		else nil
end

local function rankFor(merit: number): number
	local rank = 1
	for index, threshold in Ombre.thresholds do
		if merit >= threshold then
			rank = index
		end
	end
	return rank
end

-- Copie de `data.factions` avec ses champs cachés remis en ordre pour le jour `day`.
local function open(data: any, day: number): any
	local record: any = if type(data.factions) == "table" then table.clone(data.factions) else {}
	record.public = if type(record.public) == "string" then record.public else ""
	record.hidden = if Ombre.byId[record.hidden] ~= nil then record.hidden else ""
	record.ranks = if type(record.ranks) == "table" then table.clone(record.ranks) else {}
	record.suspicion = int(record.suspicion, 0, 0, Ombre.MAX_SUSPICION)
	local raw: any = if type(record.shade) == "table" then record.shade else {}
	local shade: Shade = {
		merit = {},
		day = int(raw.day, 0, 0, 10000000),
		earned = int(raw.earned, 0, 0, 1000),
		calmed = int(raw.calmed, 0, 0, 1000),
		week = int(raw.week, -1, -1, 10000000),
		answered = raw.answered == true,
	}
	for _, id in Ombre.order do
		local rank = int(record.ranks[id], 0, 0, #Ombre.thresholds)
		local kept = if type(raw.merit) == "table" then raw.merit[id] else nil
		local merit = int(kept, if rank > 0 then Ombre.thresholds[rank] else 0, 0, 1000000)
		if merit > 0 then
			shade.merit[id] = merit
		end
	end
	if day > shade.day or shade.day > day + 1 then
		shade.day, shade.earned, shade.calmed = day, 0, 0
	end
	local week = day // 7
	if week > shade.week or shade.week > week + 1 then
		shade.week, shade.answered = week, false
	end
	record.shade = shade
	record.trial = record.trial == true
	return record
end

local function addMerit(record: any, id: string, amount: number)
	local merit = math.clamp((record.shade.merit[id] or 0) + amount, 0, 1000000)
	record.shade.merit[id] = merit
	record.ranks[id] = rankFor(merit)
end

-- Ajoute du soupçon. À 100, le joueur est démasqué : un rang public perdu et un procès. Renvoie vrai ce jour-là.
local function suspect(record: any, amount: number): boolean
	-- Sans blason public, personne ne se demande où tu passes tes nuits.
	if record.public == "" and amount > 0 then
		return false
	end
	record.suspicion = math.clamp(record.suspicion + amount, 0, Ombre.MAX_SUSPICION)
	if record.suspicion < Ombre.MAX_SUSPICION or record.trial then
		return false
	end
	record.trial = true
	local rank = math.max(1, int(record.ranks[record.public], 1, 1, 5) - 1)
	record.ranks[record.public] = rank
	return true
end

-- L'offre qu'un personnage peut faire à ce joueur, ou nil.
function Ombre.offerFrom(data: any, npcId: string, opened: boolean): (string?, Line?)
	if type(data) ~= "table" or not opened then
		return nil, nil
	end
	local hidden = if type(data.factions) == "table" then data.factions.hidden else ""
	if hidden ~= nil and hidden ~= "" then
		return nil, nil
	end
	for _, id in Ombre.order do
		if Ombre.byId[id].npc == npcId then
			return id, Ombre.byId[id].offer
		end
	end
	return nil, nil
end

function Ombre.join(data: any, id: any, opened: boolean, now: number): (boolean, string?)
	local day = dayOf(now)
	if type(data) ~= "table" or day == nil or type(id) ~= "string" or Ombre.byId[id] == nil then
		return false, "invalid"
	end
	if not opened then
		return false, "too_early"
	end
	local record = open(data, day)
	if record.hidden ~= "" then
		return false, "already"
	end
	record.hidden = id
	record.ranks[id] = rankFor(record.shade.merit[id] or 0)
	data.factions = record
	return true, nil
end

export type TaskResult = { merit: number, exposed: boolean, rankUp: number? }

-- Un service rendu à la faction cachée, signalé par le serveur.
function Ombre.task(data: any, taskId: any, now: number): (TaskResult?, string?)
	local day = dayOf(now)
	if type(data) ~= "table" or day == nil or type(taskId) ~= "string" then
		return nil, "invalid"
	end
	local record = open(data, day)
	local faction = Ombre.byId[record.hidden]
	local task = if faction ~= nil then faction.tasks[taskId] else nil
	if task == nil then
		return nil, "unknown_task"
	end
	local before = record.ranks[record.hidden] or 1
	local merit = math.min(task.merit, math.max(0, Ombre.meritPerDay - record.shade.earned))
	record.shade.earned += merit
	addMerit(record, record.hidden, merit)
	local exposed = suspect(record, task.suspicion)
	local rank = record.ranks[record.hidden]
	data.factions = record
	return {
		merit = merit,
		exposed = exposed,
		rankUp = if rank > before then rank else nil,
	},
		nil
end

-- Un acte utile à la faction publique endort un peu les soupçons.
function Ombre.daylight(data: any, now: number)
	local day = dayOf(now)
	if type(data) ~= "table" or day == nil or type(data.factions) ~= "table" then
		return
	end
	if int(data.factions.suspicion, 0, 0, 100) == 0 or data.factions.trial == true then
		return
	end
	local record = open(data, day)
	if record.shade.calmed >= Ombre.calmPerDay then
		return
	end
	record.shade.calmed += Ombre.calmPerAct
	record.suspicion = math.max(0, record.suspicion - Ombre.calmPerAct)
	data.factions = record
end

-- Phrase de doute à glisser dans un accueil, ou nil. `roll` : tirage entre 0 et 1.
function Ombre.tone(data: any, roll: number): Line?
	local record = if type(data) == "table" and type(data.factions) == "table"
		then data.factions
		else nil
	if record == nil or type(record.public) ~= "string" or record.public == "" then
		return nil
	end
	local suspicion = int(record.suspicion, 0, 0, Ombre.MAX_SUSPICION)
	local chosen = nil
	for _, tone in Ombre.tones do
		if suspicion >= tone.at then
			chosen = tone
		end
	end
	if chosen == nil then
		return nil
	end
	return chosen.lines[1 + math.floor(math.clamp(roll, 0, 0.999) * #chosen.lines)]
end

-- La mission double de la semaine, ou nil (il faut deux blasons, et ne pas avoir déjà répondu).
function Ombre.double(data: any, userId: number, now: number): any
	local day = dayOf(now)
	if type(data) ~= "table" or day == nil or type(data.factions) ~= "table" then
		return nil
	end
	local record = open(data, day)
	if record.hidden == "" or record.public == "" or record.trial or record.shade.answered then
		return nil
	end
	return Ombre.doubles[1 + (day // 7 + userId) % #Ombre.doubles]
end

export type DoubleResult = { publicMerit: number, exposed: boolean }

function Ombre.answerDouble(
	data: any,
	userId: number,
	choice: any,
	now: number
): (DoubleResult?, string?)
	local effect = if type(choice) == "string" then (DOUBLE_EFFECTS :: any)[choice] else nil
	if effect == nil or Ombre.double(data, userId, now) == nil then
		return nil, "invalid"
	end
	local record = open(data, dayOf(now) :: number)
	record.shade.answered = true
	addMerit(record, record.hidden, effect.merit)
	local exposed = suspect(record, effect.suspicion)
	data.factions = record
	return { publicMerit = effect.public, exposed = exposed }, nil
end

-- Fin du procès. `hourly` : écus gagnés par heure à ce niveau. Renvoie ce que le service doit encore faire.
-- Rien n'est écrit si la réponse est refusée.
function Ombre.answerTrial(
	data: any,
	choice: any,
	hourly: number,
	now: number
): ({ leavePublic: boolean, paid: number }?, string?)
	local day = dayOf(now)
	if type(data) ~= "table" or day == nil then
		return nil, "invalid"
	end
	local record = open(data, day)
	if not record.trial then
		return nil, "no_trial"
	end
	local paid = 0
	local leavePublic = false
	if choice == "avouer" then
		local id = record.hidden
		if id ~= "" then
			local rank = math.max(1, int(record.ranks[id], 1, 1, 5) - 1)
			record.ranks[id] = rank
			record.shade.merit[id] = math.min(record.shade.merit[id] or 0, Ombre.thresholds[rank])
		end
		record.hidden = ""
		record.suspicion = 0
	elseif choice == "payer" then
		paid = math.ceil(hourly * Ombre.bribeHours)
		if type(data.ecus) ~= "number" or data.ecus ~= data.ecus or data.ecus < paid then
			return nil, "not_enough"
		end
		record.suspicion = Ombre.bribeLevel
	elseif choice == "partir" then
		if record.hidden ~= "" then
			addMerit(record, record.hidden, Ombre.defectorMerit)
		end
		record.suspicion = 0
		leavePublic = true
	else
		return nil, "invalid"
	end
	record.trial = false
	if paid > 0 then
		data.ecus -= paid
	end
	data.factions = record
	return { leavePublic = leavePublic, paid = paid }, nil
end

function Ombre.discount(data: any, kind: string?): number
	local record = if type(data) == "table" and type(data.factions) == "table"
		then data.factions
		else nil
	local faction = if record ~= nil then Ombre.byId[record.hidden] else nil
	if faction == nil or kind == nil then
		return 0
	end
	return (faction.discount[kind] or 0)
		* int(record.ranks and record.ranks[record.hidden], 1, 1, 5)
end

return Ombre
