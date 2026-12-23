--!strict
-- Joue une scène mêlant moments filmés et moments joués, un temps à la fois. Logique pure : le serveur garde la
-- scène entière et n'envoie au client que le temps en cours. Quitter au milieu fait reprendre au début, car rien
-- n'est gardé avant la fin.
--
-- Un temps (`Beat`) avance :
--   - de lui-même après `seconds` s'il n'attend rien ;
--   - au geste attendu (`wait`), pas avant `min` secondes, et au plus tard après `max` secondes, pour qu'un
--     joueur perdu ne reste jamais bloqué. Un choix n'a pas de `max` : il est obligatoire.

export type Text = { fr: string, en: string }
export type Shot = {
	-- Repères nommés, jamais de coordonnées : d'où part la caméra, où elle va, ce qu'elle regarde.
	from: string,
	to: string?,
	look: string,
	fov: number,
	ease: string?,
	-- Secousse de 0 à 1 ; ignorée en version calme.
	shake: number?,
}
export type Wait = {
	-- "move", "reach", "interact", "choice", "release", "dodge", "hold", "attack" ou "none".
	kind: string,
	mark: string?,
	count: number?,
	hold: number?,
}
export type Option = { value: string, fr: string, en: string }
export type Beat = {
	id: string,
	-- "film" (la caméra commande), "jeu" (le joueur garde la main) ou "titre" (phrase seule à l'écran).
	kind: string,
	seconds: number,
	min: number?,
	max: number?,
	shot: Shot?,
	wait: Wait?,
	-- Petite icône de geste, montrée après `helpAfter` secondes.
	icon: string?,
	helpAfter: number?,
	who: string?,
	text: Text?,
	-- « voix » : fenêtre d'or ; « titre » ; « ivoire » : phrase sur fond noir ; « dire » : bulle de réplique.
	style: string?,
	options: { Option }?,
	flag: string?,
	sounds: { string }?,
	-- Ce que le décor doit montrer (clés lues par la mise en scène).
	cues: { string }?,
	-- Version calme : ce qui remplace les signaux d'éclair ou de tremblement. Même histoire, même durée.
	calm: { cues: { string }?, sounds: { string }? }?,
	-- Le texte contient deux %s : le nombre partagé entre les serveurs, puis le rang du joueur. Sans nombre, `textWithout` le remplace.
	counter: boolean?,
	textWithout: Text?,
}
export type Scene = {
	id: string,
	beats: { Beat },
	-- Passage autorisé si la scène a déjà été vue ; les choix restent posés.
	skippable: boolean,
	-- Le serveur protège le joueur pendant la scène.
	protected: boolean,
	-- Effets de dialogue appliqués à la fin, avec les choix, en une fois.
	onDone: { any }?,
}
export type Run = {
	index: number,
	since: number,
	count: number,
	choices: { [string]: string },
	skipping: boolean,
}
export type Signal = { kind: string, mark: string?, value: string? }

local StoryScene = {}

-- Un moment filmé ne dépasse jamais cette durée (PD §4).
StoryScene.MAX_FILM_SECONDS = 15
StoryScene.MAX_TEXT = 160
StoryScene.KINDS = { film = true, jeu = true, titre = true } :: { [string]: boolean }
StoryScene.WAITS = {
	none = true,
	move = true,
	reach = true,
	interact = true,
	choice = true,
	release = true,
	dodge = true,
	hold = true,
	attack = true,
} :: { [string]: boolean }

local function each<T>(list: { T }?): { T }
	return list or {}
end

local function beatOf(scene: Scene, run: Run): Beat?
	return scene.beats[run.index]
end

function StoryScene.finished(scene: Scene, run: Run): boolean
	return run.index > #scene.beats
end

-- Passe au temps suivant ; en passage accéléré, saute tout ce qui n'est pas un choix.
local function step(scene: Scene, run: Run, now: number)
	run.index += 1
	run.since = now
	run.count = 0
	while run.skipping do
		local beat = beatOf(scene, run)
		if beat == nil or (beat.wait ~= nil and beat.wait.kind == "choice") then
			return
		end
		run.index += 1
	end
end

-- Commence la scène. `skip` : le joueur l'a déjà vue et demande à la passer.
function StoryScene.start(scene: Scene, now: number, skip: boolean?): Run
	local run: Run = {
		index = 0,
		since = now,
		count = 0,
		choices = {},
		skipping = skip == true and scene.skippable,
	}
	step(scene, run, now)
	return run
end

-- Passer la scène en cours de route (déjà vue).
function StoryScene.skip(scene: Scene, run: Run, now: number): boolean
	if not scene.skippable or run.skipping or StoryScene.finished(scene, run) then
		return false
	end
	run.skipping = true
	local beat = beatOf(scene, run)
	if beat ~= nil and not (beat.wait ~= nil and beat.wait.kind == "choice") then
		step(scene, run, now)
	end
	return true
end

-- Battement du serveur : vrai si la scène est passée au temps suivant.
function StoryScene.tick(scene: Scene, run: Run, now: number): boolean
	local beat = beatOf(scene, run)
	if beat == nil then
		return false
	end
	local waits = beat.wait ~= nil and beat.wait.kind ~= "none"
	local limit = if waits then beat.max else beat.seconds
	if limit == nil or now - run.since < limit then
		return false
	end
	step(scene, run, now)
	return true
end

-- Geste du joueur. Renvoie vrai si la scène avance, sinon faux et la raison.
function StoryScene.signal(scene: Scene, run: Run, signal: Signal, now: number): (boolean, string?)
	local beat = beatOf(scene, run)
	local wait = if beat ~= nil then beat.wait else nil
	if beat == nil or wait == nil or wait.kind ~= signal.kind then
		return false, "not_expected"
	end
	if wait.mark ~= nil and signal.mark ~= wait.mark then
		return false, "wrong_place"
	end
	if wait.kind == "choice" then
		for _, option in each(beat.options) do
			if option.value == signal.value then
				run.choices[beat.flag or beat.id] = option.value
				step(scene, run, now)
				return true, nil
			end
		end
		return false, "unknown_option"
	end
	if now - run.since < (beat.min or 0) then
		return false, "too_early"
	end
	run.count += 1
	if run.count < (wait.count or 1) then
		return false, "more"
	end
	step(scene, run, now)
	return true, nil
end

local function pick(text: Text?, language: string): string?
	if text == nil then
		return nil
	end
	return if language == "en" then text.en else text.fr
end

-- « 12 408 » en français (espace insécable), « 12,408 » en anglais.
function StoryScene.number(value: number, language: string): string
	local digits = string.format("%d", math.max(0, math.floor(value)))
	local separator = if language == "en" then "," else "\u{00A0}"
	local groups: { string } = {}
	while #digits > 3 do
		table.insert(groups, 1, string.sub(digits, -3))
		digits = string.sub(digits, 1, -4)
	end
	table.insert(groups, 1, digits)
	return table.concat(groups, separator)
end

-- Le temps en cours, prêt à envoyer : langue du joueur, version calme, nombre partagé. Rien de la suite.
function StoryScene.payload(
	scene: Scene,
	run: Run,
	settings: {
		language: string,
		calm: boolean,
		counter: number?,
		names: { [string]: Text },
		canSkip: boolean,
	}
): { [string]: any }?
	local beat = beatOf(scene, run)
	if beat == nil then
		return nil
	end
	local text = pick(beat.text, settings.language)
	if beat.counter == true and text ~= nil then
		text = if settings.counter ~= nil
			then string.format(
				text,
				StoryScene.number(settings.counter, settings.language),
				StoryScene.number(settings.counter + 1, settings.language)
			)
			else pick(beat.textWithout, settings.language)
	end
	local options: { any }? = nil
	if beat.options ~= nil then
		local list: { any } = {}
		for _, option in beat.options do
			table.insert(
				list,
				{ value = option.value, text = pick(option :: any, settings.language) }
			)
		end
		options = list
	end
	local shot: any = nil
	if beat.shot ~= nil then
		shot = table.clone(beat.shot)
		if settings.calm then
			shot.shake = nil
		end
	end
	local calm = if settings.calm then beat.calm else nil
	return {
		n = run.index,
		kind = beat.kind,
		seconds = beat.seconds,
		shot = shot,
		wait = beat.wait,
		icon = beat.icon,
		helpAfter = beat.helpAfter,
		speaker = if beat.who ~= nil
			then pick(settings.names[beat.who], settings.language)
			else nil,
		text = text,
		style = beat.style,
		options = options,
		sounds = if calm ~= nil and calm.sounds ~= nil then calm.sounds else beat.sounds,
		cues = if calm ~= nil and calm.cues ~= nil then calm.cues else beat.cues,
		calm = settings.calm,
		canSkip = settings.canSkip and scene.skippable and not run.skipping,
	}
end

-- Durée prévue si le joueur suit le rythme (secondes).
function StoryScene.duration(scene: Scene): number
	local total = 0
	for _, beat in scene.beats do
		total += beat.seconds
	end
	return total
end

-- Signaux d'image qui tremblent ou clignotent : interdits en version calme.
local HARSH = { "secousse", "eclair", "flash" }

function StoryScene.validate(
	scene: Scene,
	known: ((group: string, id: string) -> boolean)?
): { string }
	local problems: { string } = {}
	local ids: { [string]: boolean } = {}
	local function report(message: string)
		table.insert(problems, `{scene.id} : {message}`)
	end
	local function mark(id: string?, where: string)
		if id ~= nil and known ~= nil and not known("repère", id) then
			report(`{where} : repère inconnu « {id} »`)
		end
	end
	local function harsh(list: { string }?): boolean
		for _, cue in each(list) do
			for _, word in HARSH do
				if string.find(cue, word, 1, true) ~= nil then
					return true
				end
			end
		end
		return false
	end
	for index, beat in scene.beats do
		local where = `{index} ({beat.id})`
		if ids[beat.id] then
			report(where .. " : identifiant en double")
		end
		ids[beat.id] = true
		if not StoryScene.KINDS[beat.kind] then
			report(where .. " : genre inconnu")
		end
		if beat.seconds <= 0 then
			report(where .. " : durée")
		end
		if beat.kind == "film" then
			if beat.shot == nil then
				report(where .. " : moment filmé sans plan")
			end
			if beat.seconds > StoryScene.MAX_FILM_SECONDS then
				report(where .. " : moment filmé trop long")
			end
		end
		if beat.shot ~= nil then
			mark(beat.shot.from, where)
			mark(beat.shot.to, where)
			mark(beat.shot.look, where)
			if (beat.shot.shake or 0) > 0 and beat.calm == nil then
				report(where .. " : secousse sans version calme")
			end
		end
		local wait = beat.wait
		if wait ~= nil then
			mark(wait.mark, where)
			if not StoryScene.WAITS[wait.kind] then
				report(where .. " : attente inconnue")
			end
			if wait.kind == "choice" then
				if #each(beat.options) < 2 or beat.flag == nil then
					report(where .. " : choix incomplet")
				end
				if beat.max ~= nil then
					report(where .. " : un choix ne se passe pas tout seul")
				end
			elseif wait.kind ~= "none" and beat.max == nil then
				report(where .. " : un joueur perdu resterait bloqué")
			end
		end
		if
			harsh(beat.cues)
			and (beat.calm == nil or beat.calm.cues == nil or harsh(beat.calm.cues))
		then
			report(where .. " : image agressive sans version calme")
		end
		for _, text in { beat.text or false, beat.textWithout or false } :: { any } do
			if text then
				for _, language in { "fr", "en" } do
					local length = utf8.len(text[language] or "")
					if length == nil or length == 0 or length > StoryScene.MAX_TEXT then
						report(`{where} : texte {language} absent ou trop long`)
					end
				end
			end
		end
		if beat.counter == true and beat.textWithout == nil then
			report(where .. " : phrase sans nombre absente")
		end
	end
	return problems
end

return StoryScene
