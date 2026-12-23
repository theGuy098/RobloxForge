--!strict
-- Gestes d'ouverture des écrans (plan §20.4) : quel geste pour quelle page, version longue ou courte, et
-- minutage. Logique pure : l'heure est passée en paramètre.
--
-- Longue (0,9 s au plus) : le personnage fait le geste, puis la page prend la place de l'objet.
-- Courte (0,2 s) : en combat, si les mouvements sont réduits, quand on passe d'une page à l'autre, et dès la
-- troisième ouverture rapprochée. Le geste ne bloque jamais : le premier toucher l'achève (voir `skip`).

local GesturePlan = {}

GesturePlan.LONG = 0.9
GesturePlan.SHORT = 0.2
-- Part du geste du personnage avant que la page commence à s'ouvrir (s).
GesturePlan.LEAD = 0.5
-- « Rapprochées » : ouvertures du même écran dans cette fenêtre (s).
GesturePlan.WINDOW = 90
GesturePlan.REPEAT = 3

-- `reveal` : façon dont la page prend la place de l'objet.
--   unroll : se déroule depuis le milieu ; lift : le rabat se soulève ; turn : la page tourne depuis la
--   tranche ; bloom : s'ouvre depuis la paume ; none : immédiat.
-- `prop` : objet tenu par le personnage (client/ui/GestureProps).
--   `lead` : temps du geste avant que l'écran s'ouvre (LEAD par défaut).
export type Gesture = { pose: string, prop: string?, reveal: string, lead: number? }

local GESTURES: { [string]: Gesture } = {
	map = { pose = "unroll", prop = "scroll", reveal = "unroll" },
	inventory = { pose = "openBag", prop = "bag", reveal = "lift" },
	quests = { pose = "openBook", prop = "notebook", reveal = "turn" },
	classes = { pose = "openBook", prop = "notebook", reveal = "turn" },
	characterSheet = { pose = "openBook", prop = "notebook", reveal = "turn" },
	achievements = { pose = "openBook", prop = "notebook", reveal = "turn" },
	menu = { pose = "raiseHand", prop = nil, reveal = "bloom", lead = 0.18 },
	character = { pose = "lookPalm", prop = nil, reveal = "bloom", lead = 0.32 },
	destiny = { pose = "lookPalm", prop = nil, reveal = "bloom", lead = 0.32 },
	forge = { pose = "bothHands", prop = nil, reveal = "lift" },
	workshop = { pose = "bothHands", prop = nil, reveal = "lift" },
	-- Le vendeur ouvre son registre : le joueur, lui, ne fait qu'un pas vers le comptoir.
	shop = { pose = "bothHands", prop = nil, reveal = "turn" },
	market = { pose = "bothHands", prop = nil, reveal = "turn" },
}
local IMMEDIATE: Gesture = { pose = "none", prop = nil, reveal = "none" }

-- Poses connues : le serveur n'accepte que ces noms avant de les montrer aux autres joueurs.
GesturePlan.POSES = { "unroll", "openBag", "openBook", "raiseHand", "lookPalm", "bothHands" }

function GesturePlan.isPose(value: any): boolean
	return type(value) == "string" and table.find(GesturePlan.POSES, value) ~= nil
end

-- Geste d'un écran ; un écran inconnu (réglages compris) s'ouvre tout de suite.
function GesturePlan.gestureOf(id: string): Gesture
	return GESTURES[id] or IMMEDIATE
end

export type Context = { now: number, inCombat: boolean, reducedMotion: boolean, switching: boolean }
export type Plan = {
	version: string, -- "long" | "short" | "none"
	gesture: Gesture,
	-- Début et durée de l'ouverture de la page, en secondes depuis l'appui.
	revealAt: number,
	revealTime: number,
	total: number,
	-- Le corps du personnage fait-il le geste ?
	body: boolean,
}
export type History = { [string]: { number } }

-- Choisit la version et note l'ouverture dans `history`.
function GesturePlan.open(history: History, id: string, context: Context): Plan
	local gesture = GesturePlan.gestureOf(id)
	local recent: { number } = {}
	local past: { number } = history[id] or {}
	for _, at in past do
		-- Une horloge qui recule (nouvelle session) ne garde pas de vieilles ouvertures.
		if at <= context.now and context.now - at < GesturePlan.WINDOW then
			table.insert(recent, at)
		end
	end
	table.insert(recent, context.now)
	history[id] = recent
	if gesture.reveal == "none" or context.reducedMotion then
		-- Mouvements réduits : la page paraît sans se déplacer, en 0,2 s au plus.
		local time = if gesture.reveal == "none" then 0 else GesturePlan.SHORT
		return {
			version = if gesture.reveal == "none" then "none" else "short",
			gesture = gesture,
			revealAt = 0,
			revealTime = time,
			total = time,
			body = false,
		}
	end
	local short = context.inCombat or context.switching or #recent >= GesturePlan.REPEAT
	if short then
		return {
			version = "short",
			gesture = gesture,
			revealAt = 0,
			revealTime = GesturePlan.SHORT,
			total = GesturePlan.SHORT,
			body = false,
		}
	end
	local lead = gesture.lead or GesturePlan.LEAD
	return {
		version = "long",
		gesture = gesture,
		revealAt = lead,
		revealTime = GesturePlan.LONG - GesturePlan.LEAD,
		total = lead + GesturePlan.LONG - GesturePlan.LEAD,
		body = true,
	}
end

-- Avancement de l'ouverture de la page (0 à 1), départ rapide puis freinage.
function GesturePlan.reveal(plan: Plan, elapsed: number): number
	if plan.revealTime <= 0 then
		return 1
	end
	local a = math.clamp((elapsed - plan.revealAt) / plan.revealTime, 0, 1)
	return 1 - (1 - a) ^ 3
end

-- Temps à atteindre d'un coup quand le joueur touche l'écran pendant le geste : la fin.
function GesturePlan.skip(plan: Plan): number
	return plan.total
end

return GesturePlan
