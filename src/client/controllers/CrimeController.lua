--!strict
-- Crime, primes et prison, côté joueur : une phrase quand le statut change, et un panneau ouvert à la demande
-- (garde, tableau des primes, cellule, ou roue du menu par `CrimeController.open()`). Le client demande, le serveur juge.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrimeData = require(Shared.data.CrimeData)
local Textes = require(Shared.data.textes.Crime)
local TextesGardes = require(Shared.data.textes.Gardes)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.RemoteClient)
local HudCurtain = require(script.Parent.Parent.ui.HudCurtain)
local PageManager = require(script.Parent.Parent.ui.PageManager)
local Theme = require(script.Parent.Parent.ui.Theme)

local CrimeController = {}

local NOTICE_SECONDS = 4
local CAPTURE = "justice"
local PANEL_WIDTH = 420
local TAGS = { "PosteDeGarde", "TableauDesPrimes", "CellulePrison" }
local ESCAPE = { "grille", "egout", "porte" }

local started = false
local crime: any = { state = "innocent", bounty = 0, victims = {} }
local prison: any = { sentence = 0, escapeStage = 1 }
local panel: ScreenGui? = nil
local notice: ScreenGui? = nil
local noticeToken = 0
-- Avis de recherche reçus, affichés sous le reste.
local wanted: { any }? = nil

local function text(key: string, values: { [string]: any }?): string
	local template: string
	if Strings.has(key) then
		template = Strings.get(key)
	else
		local pack: { [string]: string } = if Strings.getLanguage() == "en"
			then Textes.en
			else Textes.fr
		local guards: { [string]: string } = if Strings.getLanguage() == "en"
			then TextesGardes.en
			else TextesGardes.fr
		template = pack[key] or guards[key] or ""
	end
	local given: { [string]: any } = values or {}
	for name, value in given do
		template = (string.gsub(template, "{" .. name .. "}", tostring(value)))
	end
	return template
end

local function screen(name: string, order: number, hides: boolean?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	if hides then
		HudCurtain.add(gui)
	end
	return gui
end

local function line(parent: Instance, caption: string)
	local label = Theme.label(parent, caption, 15)
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
end

local function announce(caption: string)
	if notice then
		notice:Destroy()
	end
	local gui = screen("CrimeAvis", 26) -- au-dessus du panneau, sinon la réponse est cachée
	notice = gui
	local box = Theme.frame(gui, Theme.colors.panel, UDim2.fromOffset(340, 0))
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.fromScale(0.5, 0.3)
	Theme.corner(box, 8)
	Theme.padding(box, 8)
	Theme.listLayout(box, 4)
	line(box, caption)
	noticeToken += 1
	local mine = noticeToken
	task.delay(NOTICE_SECONDS, function()
		if mine == noticeToken and gui.Parent then
			gui:Destroy()
		end
	end)
end

function CrimeController.close()
	PageManager.release(CAPTURE)
	HudCurtain.cover(CAPTURE, false)
	if panel then
		panel:Destroy()
		panel = nil
	end
	wanted = nil
end

local render: () -> ()

local function ask(name: string, ...: any)
	local args = table.pack(...)
	task.spawn(function()
		local ok, result = RemoteClient.invoke(name, table.unpack(args, 1, args.n))
		if not ok or typeof(result) ~= "table" then
			return
		end
		if not result.ok then
			announce(text("crime_refus_" .. tostring(result.reason)))
		elseif name == "BountyBoard" and typeof(result.entries) == "table" then
			wanted = result.entries
			render()
		elseif name == "BountyTake" then
			announce(text("crime_contrat_pris"))
		end
	end)
end

local function button(parent: Instance, caption: string, action: () -> ())
	local item =
		Theme.button(parent, caption, Theme.colors.accent, UDim2.new(1, 0, 0, Theme.touchSize))
	item.Activated:Connect(action)
end

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function render()
	local gui = panel
	if gui == nil then
		return
	end
	gui:ClearAllChildren()
	local box = Theme.frame(gui, Theme.colors.panel, UDim2.new(0, PANEL_WIDTH, 0.92, 0))
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	Theme.corner(box, 10)
	Theme.stroke(box, Theme.colors.stroke, 2)
	Theme.padding(box, 8)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.new(1, 0, 1, -(Theme.touchSize + Theme.gap))
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = box
	Theme.listLayout(list, Theme.gap)

	local close = Theme.button(
		box,
		text("crime_fermer"),
		Theme.colors.accent,
		UDim2.new(1, 0, 0, Theme.touchSize)
	)
	close.AnchorPoint = Vector2.new(0, 1)
	close.Position = UDim2.fromScale(0, 1)
	close.Activated:Connect(CrimeController.close)

	line(list, text("crime_etat_" .. tostring(crime.state)))
	if crime.state == "criminel" then
		line(list, text("crime_prime", { amount = crime.bounty }))
	elseif crime.state == "innocent" then
		line(list, text("crime_innocent_aide"))
	end
	if typeof(crime.fine) == "number" then
		button(list, text("crime_amende", { amount = crime.fine }), function()
			ask("CrimeFine")
		end)
	end
	if crime.state == "criminel" then
		button(list, text("crime_reddition"), function()
			ask("CrimeSurrender")
		end)
		local amount = math.min(crime.bounty, math.max(CrimeData.depositMin, crime.bounty // 4))
		for _, victim in crime.victims do
			button(
				list,
				text("crime_dedommager_de", { name = victim.name, amount = amount }),
				function()
					ask("CrimeRepair", victim.userId, amount)
				end
			)
		end
	end
	if crime.state == "prison" then
		line(list, text("crime_cellule", { cell = prison.cell or "" }))
		line(list, text("crime_peine", { time = clock(prison.sentence or 0) }))
		for _, id in { "casser_pierres", "coudre_bandages" } do
			button(list, text("crime_" .. id), function()
				task.spawn(function()
					local ok, result = RemoteClient.invoke("PrisonWork", id)
					if not ok or not result.ok then
						return
					end
					announce(text("crime_au_travail", { seconds = result.seconds }))
					task.wait(result.seconds)
					ask("PrisonWorkDone")
				end)
			end)
		end
		local stage = ESCAPE[prison.escapeStage or 1]
		if stage then
			button(list, text("crime_evasion_" .. stage), function()
				ask("PrisonEscape", stage)
			end)
		end
	elseif crime.state == "innocent" then
		button(list, text("crime_tableau"), function()
			ask("BountyBoard")
		end)
	end
	if wanted then
		if #wanted == 0 then
			line(list, text("crime_tableau_vide"))
		end
		for _, entry in wanted do
			if entry.userId ~= Players.LocalPlayer.UserId then
				line(
					list,
					`{entry.name} ({entry.level}) : {text("crime_prime", { amount = entry.bounty })}`
				)
				button(list, text("crime_contrat"), function()
					ask("BountyTake", entry.userId)
				end)
				-- Réservé aux victimes : le serveur refuse les autres.
				local more = text("crime_ajouter_montant", { amount = CrimeData.depositMin })
				button(list, more, function()
					ask("CrimeDeposit", entry.userId, CrimeData.depositMin)
				end)
			end
		end
	end
end

-- `urgent` : un garde somme le joueur ; les boutons de combat restent à l'écran.
function CrimeController.open(urgent: boolean?)
	if panel == nil then
		if not urgent then
			PageManager.dismiss()
		end
		panel = screen("Crime", 25)
		if not urgent then
			HudCurtain.cover(CAPTURE, true)
			PageManager.capture(CAPTURE, CrimeController.close)
		end
	end
	render()
end

local function onCrime(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.state) ~= "string" then
		return
	end
	local before = crime.state
	crime = payload
	if typeof(crime.victims) ~= "table" then
		crime.victims = {}
	end
	local guards = payload.notice
	if
		guards == "sommation"
		or guards == "poursuite"
		or guards == "abandon"
		or guards == "arrestation"
	then
		announce(text("gardes_" .. guards))
		-- Le panneau s'ouvre : « Se rendre » et l'amende sont sous le pouce.
		if guards == "sommation" then
			CrimeController.open(true)
		end
	elseif payload.notice == "paie" then
		announce(text("crime_paie", { amount = payload.amount or 0 }))
	elseif payload.notice == "sans_paie" then
		announce(text("crime_sans_paie"))
	elseif payload.state ~= before then
		announce(text("crime_etat_" .. payload.state))
	end
	render()
end

local function onPrison(payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local jailed = (prison.sentence or 0) > 0
	prison = payload
	if payload.event == "freed" then
		announce(text("crime_libere"))
		CrimeController.close()
	elseif payload.event == "caught" then
		announce(text("crime_evasion_prise"))
	elseif payload.event == "escaped" then
		announce(text("crime_evasion_reussie"))
		CrimeController.close()
	elseif payload.event == "waiting" then
		announce(text("crime_evasion_attente"))
	end
	-- À l'entrée en cellule, le panneau s'ouvre une fois.
	if not jailed and (payload.sentence or 0) > 0 then
		CrimeController.open()
	else
		render()
	end
end

function CrimeController.start()
	if started then
		return
	end
	started = true
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local parent = prompt.Parent
		for _, tag in TAGS do
			if parent and CollectionService:HasTag(parent, tag) then
				CrimeController.open()
				return
			end
		end
	end)
	task.spawn(function()
		RemoteClient.listen("CrimeState", onCrime)
		RemoteClient.listen("PrisonState", onPrison)
	end)
end

return CrimeController
