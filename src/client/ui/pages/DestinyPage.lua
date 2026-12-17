--!strict
-- Panneau du destin : roue de spécialisations (anneau intérieur = équipement, extérieur = activités).
-- Chaque branche montre son niveau et son bonus ; toucher une branche en affiche le détail.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DestinyData = require(Shared.data.DestinyData)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local DestinyPage = {}

local NAMES: { [string]: string } = {
	chasse = "Chasse",
	exploration = "Exploration",
	forge = "Forge",
	artisanat = "Artisanat",
	villageois = "Relations villageois",
	arme = "Maîtrise d'arme",
	casque = "Casque",
	plastron = "Plastron",
	bottes = "Bottes",
	maitrise_epees = "Épées",
	maitrise_dagues = "Dagues",
	maitrise_lances = "Lances",
	maitrise_haches = "Haches",
	maitrise_masses = "Masses",
	maitrise_fleaux = "Fléaux",
	maitrise_arcs = "Arcs",
	maitrise_arbaletes = "Arbalètes",
	maitrise_batons_feu = "Bâtons de feu",
	maitrise_batons_givre = "Bâtons de givre",
	maitrise_batons_lumiere = "Bâtons de lumière",
	maitrise_batons_damnes = "Bâtons damnés",
}
local BONUS: { [string]: string } = {
	degats = "dégâts infligés",
	defense = "réduction des dégâts subis",
	xp = "expérience gagnée",
	ecus = "écus gagnés",
}
local COLORS: { [string]: Color3 } = {
	degats = Color3.fromRGB(196, 84, 56),
	defense = Color3.fromRGB(70, 120, 176),
	xp = Color3.fromRGB(96, 150, 84),
	ecus = Color3.fromRGB(206, 166, 64),
}

local selected = "chasse"
local RADIUS = { 118, 205, 292 }
local SIZE = 700

local function percent(value: number): string
	return string.format("%.1f %%", value * 100)
end

function DestinyPage.build(content: ScrollingFrame)
	local destiny = State.destiny
	local intro = Theme.label(
		content,
		"Chaque action te spécialise : chasser, explorer, forger, porter ton équipement… Les niveaux de branche donnent des bonus permanents.",
		14,
		Theme.colors.muted
	)
	intro.LayoutOrder = 1
	if destiny == nil then
		return
	end

	local wheel = Instance.new("Frame")
	wheel.BackgroundTransparency = 1
	wheel.Size = UDim2.fromOffset(SIZE, SIZE)
	wheel.LayoutOrder = 2
	wheel.Parent = content
	local center = SIZE / 2

	-- Anneaux de fond et rayons.
	for _, radius in RADIUS do
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromOffset(center, center)
		ring.Size = UDim2.fromOffset(radius * 2, radius * 2)
		ring.BackgroundTransparency = 1
		ring.Parent = wheel
		Theme.corner(ring, radius)
		Theme.stroke(ring, Theme.colors.muted, 1.5)
	end
	for _, track in DestinyData.tracks do
		local rad = math.rad(track.angle)
		local radius = RADIUS[track.ring]
		local spoke = Instance.new("Frame")
		spoke.AnchorPoint = Vector2.new(0.5, 0.5)
		spoke.BackgroundColor3 = Theme.colors.muted
		spoke.BackgroundTransparency = 0.5
		spoke.BorderSizePixel = 0
		spoke.Size = UDim2.fromOffset(2, radius)
		spoke.Position = UDim2.fromOffset(
			center + math.sin(rad) * radius / 2,
			center - math.cos(rad) * radius / 2
		)
		spoke.Rotation = track.angle
		spoke.Parent = wheel
	end

	local detail = Theme.label(content, "", 17, Theme.colors.text)
	detail.LayoutOrder = 3
	local function describe()
		local info = destiny.branches[selected]
		local track
		for _, candidate in DestinyData.tracks do
			if candidate.id == selected then
				track = candidate
			end
		end
		if info == nil or track == nil then
			return
		end
		detail.Text = string.format(
			"%s — niveau %d / %d\n+%s %s par niveau (actuellement +%s)\n%s",
			NAMES[selected] or selected,
			info.level,
			DestinyData.maxLevel,
			percent(track.perLevel),
			BONUS[track.bonus] .. (if track.category then " avec cette arme" else ""),
			percent(info.level * track.perLevel),
			if info.need > 0
				then `XP de branche : {info.xp} / {info.need}`
				else "Niveau maximal atteint."
		)
	end

	for _, track in DestinyData.tracks do
		local info = destiny.branches[track.id]
		local rad = math.rad(track.angle)
		local radius = RADIUS[track.ring]
		local node = Theme.button(
			wheel,
			`{NAMES[track.id]}\n{info.level}`,
			COLORS[track.bonus],
			UDim2.fromOffset(86, 62)
		)
		node.AnchorPoint = Vector2.new(0.5, 0.5)
		node.Position =
			UDim2.fromOffset(center + math.sin(rad) * radius, center - math.cos(rad) * radius)
		node.TextSize = 15
		node.TextWrapped = true
		node.Activated:Connect(function()
			selected = track.id
			describe()
		end)
	end

	local core = Theme.label(wheel, "Destin", 22, Theme.colors.text)
	core.Font = Theme.fonts.title
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromOffset(center, center)
	core.Size = UDim2.fromOffset(80, 30)
	core.TextXAlignment = Enum.TextXAlignment.Center

	local totals = {}
	for _, kind in DestinyData.bonusKinds do
		table.insert(totals, `+{percent(destiny.bonuses[kind])} {BONUS[kind]}`)
	end
	local summary = Theme.label(
		content,
		"Bonus actuels : " .. table.concat(totals, "  ·  "),
		15,
		Theme.colors.good
	)
	summary.LayoutOrder = 4
	describe()
end

function DestinyPage.refresh()
	PageManager.refresh()
end

return DestinyPage
