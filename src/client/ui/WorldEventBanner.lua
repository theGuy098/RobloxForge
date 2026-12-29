--!strict
-- Bandeau des évènements mondiaux : « Boss mondial dans 10 min », puis « est là », « vaincu », ou le nom de la
-- saison en cours quand aucun boss n'est annoncé. Ne fait que lire WorldEventController. Les textes passent
-- par Strings.get (clés ui_evenement_*). Désactivé par défaut (ServerConfig.features.worldEvents).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local HudLayout = require(Shared.logic.HudLayout)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local WorldEventController = require(script.Parent.Parent.controllers.WorldEventController)

local WorldEventBanner = {}

-- Affichage sous le bandeau de zone et la barre de boss (BossBar, DisplayOrder 5) : il ne les masque jamais.
local DISPLAY_ORDER = 3

-- Texte du bandeau pour un état, ou nil s'il n'y a rien à montrer.
local function textOf(state: WorldEventController.WorldEventState): string?
	local boss = state.boss
	if boss ~= nil then
		if boss.phase == "prealerte" then
			return Strings.get("ui_evenement_prealerte", boss.minutesLeft, Noms.dire(boss.name))
		elseif boss.phase == "alerte" then
			return Strings.get("ui_evenement_alerte", Noms.dire(boss.name))
		elseif boss.phase == "apparition" then
			return Strings.get("ui_evenement_apparition", Noms.dire(boss.name), boss.minutesLeft)
		elseif boss.phase == "mort" then
			return Strings.get("ui_evenement_mort", Noms.dire(boss.name))
		end
	end
	local season = state.seasons[1]
	if season ~= nil then
		return Strings.get("ui_evenement_saison", season.name)
	end
	return nil
end

function WorldEventBanner.start()
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WorldEventBanner"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = DISPLAY_ORDER
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	local holder = Theme.frame(gui, Theme.night.panel, UDim2.new(0.4, 0, 0, 36))
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 62)
	if touch then
		-- Tactile : même bande que BossBar (HudLayout.band) ; le guide s'efface pendant l'affichage.
		holder.AnchorPoint = Vector2.new(0, 0)
		holder.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
		holder.Size = UDim2.fromOffset(HudLayout.band.width, 40)
	end
	holder.BackgroundTransparency = 0.3
	holder.Visible = false
	Theme.corner(holder, 10)
	Theme.stroke(holder, Theme.night.trim, 2)

	local label = Theme.label(holder, "", 15, Theme.night.text)
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Position = UDim2.fromOffset(8, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Font = Theme.fonts.title
	label.TextStrokeTransparency = 0.5
	if touch then
		-- Deux lignes au plus dans 40 px : le texte se réduit, sans passer sous 12 px.
		label.TextScaled = true
		local labelLimit = Instance.new("UITextSizeConstraint")
		labelLimit.MinTextSize = 12
		labelLimit.MaxTextSize = 15
		labelLimit.Parent = label
	end

	-- La bande du haut se partage : un boss ou un butin passe devant (HudLayout.outranked).
	local player = Players.LocalPlayer
	local wanted = false
	local function sync()
		holder.Visible = wanted
			and not (
				touch
				and HudLayout.outranked("WorldEventVisible", function(name: string)
					return player:GetAttribute(name) == true
				end)
			)
	end
	WorldEventController.onChanged(function(state: WorldEventController.WorldEventState)
		local text = textOf(state)
		wanted = text ~= nil
		player:SetAttribute("WorldEventVisible", wanted)
		if text ~= nil then
			label.Text = text
		end
		sync()
	end)
	for _, name in HudLayout.BANNER_ATTRIBUTES do
		player:GetAttributeChangedSignal(name):Connect(sync)
	end
end

return WorldEventBanner
