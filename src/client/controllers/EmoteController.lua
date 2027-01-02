--!strict
-- Gestes et phrases choisis dans la roue (touche O, croix basse de la manette, ou « Gestes » dans le menu de la marque).
-- Un pas, un coup ou une page ouverte arrête le geste. Les joueurs proches voient la même chose : le serveur ne relaie
-- qu'un identifiant connu (remotes Gestes) et chaque client rejoue l'animation chez lui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EmoteData = require(Shared.data.EmoteData)
local GestureData = require(Shared.data.GestureData)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local ui = script.Parent.Parent.ui
local CombatPulse = require(ui.CombatPulse)
local Glyphs = require(ui.Glyphs)
local HeldObjects = require(ui.HeldObjects)
local MarkMenu = require(ui.MarkMenu)
local Texte = require(ui.Texte)
local TouchMode = require(ui.TouchMode)
local EmotePanel = require(script.Parent.EmotePanel)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local InterfaceGestures = require(script.Parent.InterfaceGestures)
local RemoteClient = require(script.Parent.RemoteClient)

local EmoteController = {}

local TAG = "emote"
local STILL = 0.1
local STOP_FADE = 0.2
-- Temps laissé au joueur pour lâcher la direction avant que la marche n'arrête le geste (s).
local GRACE = 0.25

type Clips = { enter: GestureTimeline.Def, loop: GestureTimeline.Def? }
type Performance = {
	id: string,
	startedAt: number,
	duration: number,
	held: HeldObjects.Held?,
}

local clips: { [string]: Clips } = {}
local performances: { [Model]: Performance } = {}
local started = false

local function clipsFor(id: string): Clips?
	local cached = clips[id]
	if cached ~= nil then
		return cached
	end
	local emote = EmoteData.emotes[id] or EmoteData.gagnes[id]
	if emote == nil then
		return nil
	end
	local whole = GestureTimeline.compile({
		id = "emote." .. id,
		duration = emote.duration,
		keys = emote.keys,
	})
	local created: Clips
	if emote.loopFrom ~= nil then
		local enter, loop = GestureTimeline.split(whole, emote.loopFrom)
		created = { enter = enter, loop = loop }
	else
		created = { enter = whole, loop = nil }
	end
	clips[id] = created
	return created
end

local function finish(character: Model, performance: Performance)
	if performance.held ~= nil then
		HeldObjects.destroy(performance.held)
		performance.held = nil
	end
	if performances[character] == performance then
		performances[character] = nil
	end
end

-- Joue une entrée, puis sa boucle, sur n'importe quel personnage.
local function perform(
	character: Model,
	id: string,
	enter: GestureTimeline.Def,
	loop: GestureTimeline.Def?,
	object: GestureTimeline.Object?
)
	local previous = performances[character]
	if previous ~= nil then
		finish(character, previous)
	end
	local performance: Performance = {
		id = id,
		startedAt = os.clock(),
		duration = enter.duration,
		held = nil,
	}
	local played = AnimPlayer.play(character, enter, {
		fade = 0.12,
		tag = TAG,
		onDone = function(interrupted: boolean)
			if interrupted or loop == nil or performances[character] ~= performance then
				finish(character, performance)
				return
			end
			AnimPlayer.play(character, loop, {
				fade = 0.05,
				tag = TAG,
				onDone = function()
					finish(character, performance)
				end,
			})
		end,
	})
	if not played then
		return
	end
	if object ~= nil then
		performance.held = HeldObjects.create(object, id)
	end
	performances[character] = performance
end

local function performEmote(character: Model, id: string)
	local found = clipsFor(id)
	local emote = EmoteData.emotes[id] or EmoteData.gagnes[id]
	if found ~= nil and emote ~= nil then
		perform(
			character,
			id,
			found.enter,
			found.loop,
			if emote.object then EmoteData.objects[emote.object] else nil
		)
	end
end

local function stop(character: Model)
	local performance = performances[character]
	if performance ~= nil then
		AnimPlayer.stop(character, STOP_FADE, TAG)
		finish(character, performance)
	end
end

local function phraseFor(id: string): any?
	for _, phrase in EmoteData.phrases do
		if phrase.id == id then
			return phrase
		end
	end
	return nil
end

-- Bulle au-dessus de la tête. Texte fixe, traduit chez celui qui lit.
local function bubble(character: Model, text: string)
	local head = character:FindFirstChild("Head")
	if head ~= nil and head:IsA("BasePart") then
		pcall(function()
			TextChatService:DisplayBubble(head, text)
		end)
	end
end

local function say(character: Model, phrase: any)
	bubble(character, Texte.get(phrase.textKey))
	if phrase.emote ~= nil then
		performEmote(character, phrase.emote)
	end
end

-- Geste choisi par le joueur local.
function EmoteController.play(id: string)
	local character, humanoid = InterfaceGestures.free()
	if
		character == nil
		or humanoid == nil
		or (EmoteData.emotes[id] or EmoteData.gagnes[id]) == nil
	then
		return
	end
	performEmote(character, id)
	InterfaceGestures.send(id)
end

-- Phrase choisie : la bulle s'affiche même en marchant ; le geste, seulement à l'arrêt et hors combat.
function EmoteController.say(id: string)
	local phrase = phraseFor(id)
	local character = Players.LocalPlayer.Character
	if phrase == nil or character == nil then
		return
	end
	local free = InterfaceGestures.free()
	if free ~= nil and not CombatPulse.active() then
		say(character, phrase)
	else
		bubble(character, Texte.get(phrase.textKey))
	end
	InterfaceGestures.send(id)
end

function EmoteController.stop()
	local character = Players.LocalPlayer.Character
	if character ~= nil and performances[character] ~= nil then
		stop(character)
		InterfaceGestures.send("stop")
	end
end

-- Ce que fait un autre joueur, relayé par le serveur.
local function onRelay(payload: any)
	if type(payload) ~= "table" or type(payload.userId) ~= "number" then
		return
	end
	local player = Players:GetPlayerByUserId(payload.userId)
	local character = player and player.Character
	local id = payload.id
	if player == Players.LocalPlayer or character == nil or type(id) ~= "string" then
		return
	end
	if id == "stop" then
		stop(character)
		return
	end
	local phrase = phraseFor(id)
	if phrase ~= nil then
		say(character, phrase)
	elseif (EmoteData.emotes[id] or EmoteData.gagnes[id]) ~= nil then
		performEmote(character, id)
	else
		local main, hold = InterfaceGestures.defs(id)
		local gesture = GestureData.gestures[id]
		if main ~= nil and gesture ~= nil then
			perform(
				character,
				id,
				main,
				hold,
				if gesture.object then GestureData.objects[gesture.object] else nil
			)
		end
	end
end

-- Au doigt, la roue n'a pas la place d'écrire les noms et toutes les phrases ont la même icône : les phrases
-- s'ouvrent alors en liste de boutons lisibles.
local function phrasesEntry(): MarkMenu.Entry
	local entry: MarkMenu.Entry = {
		id = "phrases",
		caption = Texte.get("interfaces_menu_phrases"),
		shapes = Glyphs.get("phrase"),
	}
	if TouchMode.isTouch() then
		entry.choose = function()
			EmotePanel.open(EmoteController.say)
		end
	else
		entry.wheel = "phrases"
	end
	return entry
end

local function emoteEntries(): { MarkMenu.Entry }
	local entries: { MarkMenu.Entry } = { phrasesEntry() }
	for _, id in EmoteData.order do
		local emote = EmoteData.emotes[id]
		local main = clipsFor(id) :: Clips
		-- La silhouette vient de la pose elle-même : l'icône ne ment jamais sur le geste.
		local clip = if main.loop ~= nil and emote.peak > main.enter.duration
			then main.loop
			else main.enter
		table.insert(entries, {
			id = id,
			caption = Texte.get(emote.textKey),
			shapes = GestureTimeline.figure(clip, emote.peak, Glyphs.SIZE) :: any,
			choose = function()
				EmoteController.play(id)
			end,
		})
	end
	return entries
end

local function phraseEntries(): { MarkMenu.Entry }
	local entries: { MarkMenu.Entry } = {
		{
			id = "back",
			caption = Texte.get("interfaces_menu_gestes"),
			shapes = Glyphs.get("back"),
			wheel = "emotes",
		},
	}
	for _, phrase in EmoteData.phrases do
		table.insert(entries, {
			id = phrase.id,
			caption = Texte.get(phrase.textKey),
			shapes = Glyphs.get("phrase"),
			choose = function()
				EmoteController.say(phrase.id)
			end,
		})
	end
	return entries
end

local function step()
	local now = os.clock()
	for character, performance in performances do
		if character.Parent == nil then
			finish(character, performance)
			continue
		end
		local t = now - performance.startedAt
		if performance.held ~= nil then
			HeldObjects.update(performance.held, character, math.min(t, performance.duration), 0)
		end
		if character == Players.LocalPlayer.Character and t > GRACE then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid ~= nil and (humanoid.MoveDirection.Magnitude > STILL or humanoid.Jump) then
				EmoteController.stop()
			end
		end
	end
end

function EmoteController.start()
	if started then
		return
	end
	started = true
	CombatPulse.start()
	MarkMenu.addWheel("emotes", {
		key = Enum.KeyCode.O,
		pad = Enum.KeyCode.DPadDown,
		entries = emoteEntries,
	})
	MarkMenu.addWheel("phrases", { entries = phraseEntries })
	CombatPulse.onHit(EmoteController.stop)
	CombatPulse.onHit(EmotePanel.close)
	RunService.PreRender:Connect(step)
	-- `listen` attend le remote : jamais dans le fil de démarrage.
	task.spawn(function()
		RemoteClient.listen("GesturePlayed", onRelay)
	end)
end

return EmoteController
