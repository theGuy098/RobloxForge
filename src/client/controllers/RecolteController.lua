--!strict
-- Récolte et pêche côté client : n'affiche que ce que le serveur annonce et n'envoie que des intentions.
--   * Gisement : l'invite (appui court) lance le geste ; une jauge très courte, un seul bouton large ; la qualité
--     vient de l'instant de l'appui, jugé par le serveur. Version simple : un seul appui, sans viser.
--   * Pêche : un bouton « Pêcher » paraît près de l'eau (ou touche L) ; un seul bouton :
--     Lancer, Ferrer !, puis Tirer (maintenu), avec la tension et la fatigue du poisson.
-- Aucun élément permanent : les écrans naissent avec le geste et disparaissent avec lui. Place de l'écran de
-- pêche : bas du centre, au-dessus de la barre de compétences (voir docs/reprise/branchement/recolte.md).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimVie = require(Shared.logic.AnimVie)
local AnimVieData = require(Shared.data.AnimVieData)
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local Peche = require(Shared.logic.Peche)
local PecheData = require(Shared.data.PecheData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local Textes = require(Shared.data.textes.Recolte)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local CombatPulse = require(script.Parent.Parent.ui.CombatPulse)
local HudCurtain = require(script.Parent.Parent.ui.HudCurtain)
local LootToast = require(script.Parent.Parent.ui.LootToast)
local Theme = require(script.Parent.Parent.ui.Theme)

-- Drapeau `gestesVie` : le corps récolte et pêche. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil
-- Drapeau `animMetiers` : chaque coup s'entend quand l'outil touche, et la ligne qui casse déséquilibre le pêcheur.
local Metiers = if Geste ~= nil and (ServerConfig.features :: any).animMetiers == true
	then require(script.Parent.GestesMetiers)
	else nil
local AudioEvents = require(Shared.logic.AudioEvents)
local SONS_PECHE = {
	attente = "recolte.lancer_ligne",
	prise = "recolte.prise",
	casse = "recolte.casse",
}

local RecolteController = {}

local localPlayer = Players.LocalPlayer
local FISH_KEY = Enum.KeyCode.L -- F sert déjà à une compétence
local WATER_CHECK = 0.5 -- secondes entre deux recherches d'eau pour le bouton « Pêcher »
local EASY_READY = 0.5 -- part de la durée avant laquelle l'appui est permis en version simple
local PANEL_WIDTH = 360

local gui: ScreenGui? = nil
local busy = false
local fishing = false
local running = false
local waterGui: ScreenGui? = nil
local connections: { RBXScriptConnection } = {}

-- Texte : table partagée si la clé y est, sinon directement le module de textes (une clé ne s'affiche jamais brute).
local function t(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local function simple(): boolean
	return localPlayer:GetAttribute("RecolteSimple") == true
end

local function closeGui()
	if gui ~= nil then
		gui:Destroy()
		gui = nil
		HudCurtain.cover("Recolte", false)
	end
end

-- Panneau au bas du centre ; `height` en pixels.
local function openPanel(height: number): Frame
	closeGui()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Recolte"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 20
	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	gui = screen
	-- Le temps du geste, le reste de l'écran s'efface : le panneau couvrirait les compétences et le guide.
	HudCurtain.cover("Recolte", true)
	local panel = Theme.frame(screen, Theme.colors.panel, UDim2.fromOffset(PANEL_WIDTH, height))
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -110)
	Theme.corner(panel, 10)
	Theme.stroke(panel, Theme.colors.stroke, 2)
	Theme.padding(panel, 10)
	local layout = Theme.listLayout(panel, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	return panel
end

local function message(panel: Frame, text: string, color: Color3?): TextLabel
	local label = Theme.label(panel, text, 17, color)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

local function bigButton(panel: Frame, caption: string, color: Color3?): TextButton
	local button = Theme.button(panel, caption, color, UDim2.new(0.8, 0, 0, 56))
	button.TextSize = 22
	return button
end

local function reasonText(reason: string?): string
	local key = "recolte_" .. tostring(reason)
	if reason == "vide" or reason == "loin" or reason == "trop_vite" or reason == "plafond" then
		return t(key)
	end
	return t("recolte_rate")
end

-- Geste de récolte -----------------------------------------------------------------------------------------------

-- Le résultat passe dans la file du butin, en haut : un panneau ici tombait sur le joystick.
local function showResult(text: string)
	closeGui()
	LootToast.announce(text)
end

-- `source` : l'invite du gisement (son genre et sa place servent au geste du corps).
local function gather(nodeId: string, source: ProximityPrompt)
	if busy or fishing then
		return
	end
	busy = true
	local easy = simple()
	local ok, answer = RemoteClient.invoke("RecolteCommencer", nodeId, easy)
	if not ok or type(answer) ~= "table" or answer.ok ~= true then
		busy = false
		showResult(reasonText(if type(answer) == "table" then answer.reason else nil))
		return
	end
	local duration: number = answer.duration
	if Geste ~= nil then
		local lieu = source.Parent
		local genre = source:GetAttribute("GatherKind") :: string?
		local geste = AnimVie.pourGisement(genre, answer.tool) or "cueillir"
		-- Le geste remplit la jauge en tours entiers, puis finit seul : l'appui n'arrête jamais l'outil en l'air.
		local reglage = {
			duree = duration,
			face = if lieu ~= nil and lieu:IsA("BasePart") then lieu.Position else nil,
		}
		if Metiers ~= nil then
			Metiers.sonner(geste, AudioEvents.prompt(genre or ""), reglage)
		else
			Geste.jouer(geste, reglage)
		end
	end
	local panel = openPanel(if easy then 130 else 150)
	message(panel, t(if easy then "recolte_geste_simple" else "recolte_geste_consigne"))
	local track = Theme.frame(panel, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 26))
	Theme.corner(track, 6)
	Theme.stroke(track, Theme.colors.stroke, 1)
	local marker = Theme.frame(track, Theme.colors.accentDeep, UDim2.new(0, 6, 1, 8))
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromScale(0, 0.5)
	marker.ZIndex = 3
	if not easy then
		local width: number = answer.width
		local sweet: number = answer.sweet
		local zone =
			Theme.frame(track, Theme.colors.good, UDim2.fromScale(math.min(width * 2, 1), 1))
		zone.AnchorPoint = Vector2.new(0.5, 0)
		zone.Position = UDim2.fromScale(sweet, 0)
		zone.BackgroundTransparency = 0.25
		zone.ZIndex = 2
	end
	local button = bigButton(panel, t("recolte_geste_bouton"), Theme.colors.accent)
	local started = os.clock()
	local done = false
	if easy then
		button.Active = false
		button.BackgroundTransparency = 0.5
	end
	TweenService:Create(
		marker,
		TweenInfo.new(duration, Enum.EasingStyle.Linear),
		{ Position = UDim2.fromScale(1, 0.5) }
	):Play()
	local function press()
		if done then
			return
		end
		if easy and os.clock() - started < duration * EASY_READY then
			return
		end
		done = true
		local finished, result = RemoteClient.invoke("RecolteTerminer", answer.token)
		busy = false
		if
			finished
			and type(result) == "table"
			and result.ok == true
			and (result.units or 0) > 0
		then
			SfxController.action("butin.objet", nil, true)
			showResult(
				t(
					"recolte_obtenu",
					Noms.dire(result.name or result.material),
					result.units,
					t("recolte_qualite_" .. tostring(result.tier))
				)
			)
		elseif finished and type(result) == "table" and result.empty == true then
			showResult(t("recolte_vide"))
		else
			showResult(reasonText(if type(result) == "table" then result.reason else nil))
		end
	end
	button.Activated:Connect(press)
	-- Le geste expire sans appui : l'écran disparaît, le serveur oublie la session au prochain geste.
	task.delay(duration + 1.5, function()
		if not done then
			done = true
			busy = false
			closeGui()
		end
	end)
	if easy then
		task.delay(duration * EASY_READY, function()
			if not done and button.Parent ~= nil then
				button.Active = true
				button.BackgroundTransparency = 0
			end
		end)
	end
end

-- Pêche ----------------------------------------------------------------------------------------------------------

local fishButton: TextButton? = nil
local fishInfo: TextLabel? = nil
local setTension: ((ratio: number) -> ())? = nil
local setFatigue: ((ratio: number) -> ())? = nil
local fishPhase = "idle"

local function setFishPhase(phase: string, text: string?)
	fishPhase = phase
	local button, info = fishButton, fishInfo
	if button == nil or info == nil then
		return
	end
	local captions = {
		idle = t("peche_lancer"),
		attente = t("peche_attente"),
		touche = t("peche_ferrer"),
		combat = t("peche_tirer"),
	}
	button.Text = captions[phase] or t("peche_lancer")
	button.Active = phase ~= "attente"
	button.BackgroundColor3 = if phase == "touche" then Theme.colors.warn else Theme.colors.accent
	info.Text = text
		or (
			if phase == "combat"
				then t(if simple() then "peche_consigne_simple" else "peche_consigne")
				else ""
		)
end

local function closeFishing()
	if fishing then
		RemoteClient.fire("PecheAnnuler")
		if Geste ~= nil then
			Geste.finir()
		end
	end
	fishing = false
	fishButton, fishInfo, setTension, setFatigue = nil, nil, nil, nil
	closeGui()
end

local function openFishing()
	if fishing or busy then
		return
	end
	fishing = true
	if waterGui ~= nil then
		waterGui.Enabled = false
	end
	local panel = openPanel(210)
	fishInfo = message(panel, "")
	local tensionBar, tension = Theme.bar(panel, Theme.colors.warn, 14)
	local fatigueBar, fatigue = Theme.bar(panel, Theme.colors.good, 14)
	tensionBar.Size = UDim2.new(0.9, 0, 0, 14)
	fatigueBar.Size = UDim2.new(0.9, 0, 0, 14)
	setTension, setFatigue = tension, fatigue
	local button = bigButton(panel, t("peche_lancer"), Theme.colors.accent)
	fishButton = button
	local close = Theme.button(panel, "x", Theme.colors.panelAlt, UDim2.fromOffset(44, 44))
	close.Activated:Connect(closeFishing)
	setFishPhase("idle")
	button.Activated:Connect(function()
		if fishPhase == "idle" then
			local ok, answer = RemoteClient.invoke("PecheLancer", simple())
			if ok and type(answer) == "table" and answer.ok == true then
				setFishPhase("attente")
			else
				local reason = if type(answer) == "table" then answer.reason else nil
				setFishPhase(
					"idle",
					t(if reason == "pas_d_eau" then "peche_pas_d_eau" else "peche_mort")
				)
			end
		elseif fishPhase == "touche" then
			local ok, answer = RemoteClient.invoke("PecheFerrer")
			if not (ok and type(answer) == "table" and answer.ok == true) then
				setFishPhase("idle", t("peche_trop_tot"))
			end
		end
	end)
	-- Combat : maintenir tire, relâcher lâche. Le relâcher est suivi partout : le doigt peut glisser hors du bouton.
	local reeling = false
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input: InputObject)
		if isPress(input) and fishPhase == "combat" then
			reeling = true
			RemoteClient.fire("PecheTirer", true)
		end
	end)
	local released: RBXScriptConnection
	released = UserInputService.InputEnded:Connect(function(input: InputObject)
		if reeling and isPress(input) then
			reeling = false
			RemoteClient.fire("PecheTirer", false)
		end
	end)
	button.Destroying:Connect(function()
		released:Disconnect()
	end)
end

-- Bouton « Pêcher » : seulement quand il y a de l'eau à portée dans l'axe du regard (même recherche que le serveur).
local function watchWater()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PecheBouton"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	screen.DisplayOrder = 19
	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	waterGui = screen
	local button =
		Theme.button(screen, t("peche_bouton"), Theme.colors.accent, UDim2.fromOffset(150, 56))
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -78)
	button.TextSize = 20
	button.Activated:Connect(openFishing)
	local reader = CarteRelief.new(Carte :: any)
	task.spawn(function()
		while waterGui == screen do
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local near = false
			if not fishing and not busy and root ~= nil and root:IsA("BasePart") then
				local look = root.CFrame.LookVector
				near = Peche.findWater(
					reader,
					PecheData.rules,
					root.Position.X,
					root.Position.Z,
					look.X,
					look.Z
				) ~= nil
			end
			screen.Enabled = near and not CombatPulse.active() and not HudCurtain.covered()
			task.wait(WATER_CHECK)
		end
	end)
end

-- Le corps suit les temps de la pêche ; l'état du combat arrive quatre fois par seconde, seul un vrai changement compte.
local function fishGesture(phase: string)
	if Geste == nil or phase == fishPhase and phase == "combat" then
		return
	end
	local id = AnimVieData.parPeche[phase]
	if Metiers ~= nil and SONS_PECHE[phase] ~= nil then
		Metiers.sonner(id or "pecher_casse", SONS_PECHE[phase])
	elseif id == nil then
		Geste.finir()
	elseif phase ~= "touche" or Geste.actuel() == nil then
		-- À la touche, un pêcheur déjà en place ne bouge pas : c'est le joueur qui ferre.
		Geste.jouer(id)
	end
end

local function onFishState(payload: any)
	if type(payload) ~= "table" or not fishing then
		return
	end
	local phase = payload.phase
	fishGesture(phase)
	if phase == "attente" then
		setFishPhase("attente", t("peche_attente"))
	elseif phase == "touche" then
		setFishPhase("touche", t("peche_touche"))
	elseif phase == "combat" then
		if fishPhase ~= "combat" then
			setFishPhase("combat")
		end
		if setTension and setFatigue then
			setTension(payload.tension or 0)
			setFatigue(1 - (payload.fatigue or 1))
		end
	elseif phase == "prise" then
		setFishPhase(
			"idle",
			if (payload.units or 0) > 0
				then t("peche_prise", Noms.dire(payload.name or payload.material), payload.units)
				else t("recolte_plafond")
		)
	elseif phase == "casse" then
		setFishPhase("idle", t("peche_casse"))
	elseif phase == "echappe" then
		setFishPhase("idle", t("peche_echappe"))
	elseif phase == "echappee" then
		setFishPhase("idle", t("peche_echappee"))
	elseif phase == "trop_tot" then
		setFishPhase("idle", t("peche_trop_tot"))
	end
end

-- Invites ----------------------------------------------------------------------------------------------------------

-- Les textes des invites suivent la langue du joueur : le serveur n'envoie que le genre de gisement.
local function localize(prompt: ProximityPrompt)
	local kind = prompt:GetAttribute("GatherKind")
	if type(kind) == "string" then
		prompt.ObjectText = t("recolte_objet_" .. kind)
		prompt.ActionText = t("recolte_action_" .. kind)
	end
end

function RecolteController.openFishing()
	openFishing()
end

function RecolteController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	closeGui()
	if waterGui ~= nil then
		waterGui:Destroy()
		waterGui = nil
	end
	running = false
end

-- Démarré par le drapeau `recolte` ou `peche` : un second appel est sans effet.
function RecolteController.start()
	if running then
		return
	end
	running = true
	local features = (ServerConfig :: any).features
	table.insert(
		connections,
		ProximityPromptService.PromptTriggered:Connect(
			function(prompt: ProximityPrompt, player: Player)
				local id = prompt:GetAttribute("GatherId")
				if player == localPlayer and type(id) == "string" then
					gather(id, prompt)
				end
			end
		)
	)
	table.insert(
		connections,
		ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
			localize(prompt)
		end)
	)
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if not processed and input.KeyCode == FISH_KEY and features.peche == true then
				if fishing then
					closeFishing()
				else
					openFishing()
				end
			end
		end)
	)
	if features.peche == true then
		watchWater()
	end
	-- L'attente du remote peut durer (pêche éteinte côté serveur) : hors du démarrage.
	task.spawn(function()
		local listener = RemoteClient.listen("PecheEtat", onFishState)
		if listener ~= nil then
			table.insert(connections, listener)
		end
	end)
	-- Rien ne reste à l'écran si le personnage tombe.
	table.insert(
		connections,
		localPlayer.CharacterRemoving:Connect(function()
			busy = false
			fishing = false
			closeGui()
		end)
	)
end

return RecolteController
