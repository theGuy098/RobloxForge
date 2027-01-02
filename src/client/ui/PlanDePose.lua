--!strict
-- Pose d'un meuble sur le plan vu de dessus : on touche le plan ou les flèches, on tourne, on pose. Partagé par
-- l'étage de guilde et la chambre. Le serveur reste juge : ici on ne fait que proposer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HouseData = require(Shared.data.HouseData)
local Strings = require(Shared.data.Strings)
local HousePlan = require(Shared.logic.HousePlan)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

export type Ghost = { id: string, x: number, z: number, rot: number }
export type Params = {
	layout: HousePlan.Layout,
	ghost: Ghost,
	name: string,
	message: string, -- refus du serveur, sinon vide
	fixtures: { any }, -- { x, z, w, d } en cases
	refusal: () -> string?, -- pourquoi ici n'irait pas (texte), ou nil
	labels: { free: string, door: string, turn: string, cancel: string, confirm: string },
	moved: () -> (), -- le fantôme a bougé : redessiner
	cancel: () -> (),
	confirm: () -> (),
}

local PlanDePose = {}

local SIZE = Theme.touchSize

local function box(parent: Instance, color: Color3, x: number, y: number, w: number, h: number)
	local frame = Theme.frame(parent, color, UDim2.fromOffset(w, h))
	frame.Position = UDim2.fromOffset(x, y)
	return frame
end

function PlanDePose.build(content: ScrollingFrame, params: Params)
	local layout, ghost = params.layout, params.ghost
	local tier = HouseData.tiers[layout.tier]
	local width, height = PageManager.contentWidth(), PageManager.contentHeight()
	content.ScrollingEnabled = height < 4 * SIZE + 3 * Theme.gap
	local root =
		box(content, Theme.colors.panel, 0, 0, width, math.max(height, 4 * SIZE + 3 * Theme.gap))
	root.BackgroundTransparency = 1
	root.LayoutOrder = 1

	local cell = math.max(4, math.floor(math.min(width * 0.5 / tier.width, height / tier.depth)))
	local planW, planH = tier.width * cell, tier.depth * cell
	local plan = Instance.new("TextButton")
	plan.Text = ""
	plan.AutoButtonColor = false
	plan.BorderSizePixel = 0
	plan.BackgroundColor3 = Theme.colors.panelAlt
	plan.Size = UDim2.fromOffset(planW, planH)
	plan.Parent = root
	local function footprint(id: string, rot: number): (number, number)
		local w, d = HousePlan.footprint(id, rot)
		return w or 1, d or 1
	end
	for _, item in layout.items do
		local w, d = footprint(item.id, item.rot)
		local x, y = item.x * cell + 1, item.z * cell + 1
		box(plan, Theme.colors.muted, x, y, w * cell - 2, d * cell - 2)
	end
	for _, fixture in params.fixtures do
		local x, y = fixture.x * cell, fixture.z * cell
		box(plan, Theme.colors.trim, x, y, fixture.w * cell, fixture.d * cell)
	end
	local doorX = (math.floor(tier.width / 2) - 1) * cell
	box(plan, Theme.colors.accent, doorX, planH - 5, 2 * cell, 5)
	local door = Theme.label(plan, params.labels.door, 13, Theme.colors.text)
	door.Size = UDim2.fromOffset(planW, 16)
	door.Position = UDim2.fromOffset(0, planH - 22)
	door.TextXAlignment = Enum.TextXAlignment.Center

	local w, d = footprint(ghost.id, ghost.rot)
	ghost.x = math.clamp(ghost.x, 0, tier.width - w)
	ghost.z = math.clamp(ghost.z, 0, tier.depth - d)
	local refusal = params.refusal()
	local color = if refusal == nil then Theme.colors.good else Theme.colors.bad
	box(plan, color, ghost.x * cell, ghost.z * cell, w * cell, d * cell)

	-- Toucher le plan y porte le meuble (centré sous le doigt).
	plan.Activated:Connect(function(input: InputObject)
		local at = Vector2.new(input.Position.X, input.Position.Y) - plan.AbsolutePosition
		ghost.x = math.floor(at.X / cell - w / 2 + 0.5)
		ghost.z = math.floor(at.Y / cell - d / 2 + 0.5)
		params.moved()
	end)

	local left = planW + 12
	local side = width - left
	local message = params.message
	local status = Theme.label(
		root,
		params.name
			.. (if Strings.getLanguage() == "en" then ": " else " : ")
			.. (if message ~= "" then message else refusal or params.labels.free),
		15,
		if refusal == nil and message == "" then Theme.colors.text else Theme.colors.bad
	)
	status.Position = UDim2.fromOffset(left, 0)
	status.Size = UDim2.fromOffset(side, SIZE)
	status.TextWrapped = true

	local function button(
		caption: string,
		x: number,
		y: number,
		wide: number,
		tint: Color3,
		run: () -> ()
	): TextButton
		local made = Theme.button(root, caption, tint, UDim2.fromOffset(wide, SIZE))
		made.Position = UDim2.fromOffset(left + x, y)
		made.Activated:Connect(run)
		return made
	end
	local arrow = math.floor((side - 3 * Theme.gap) / 4)
	local moves = {
		{ caption = "◀", x = -1, z = 0 },
		{ caption = "▲", x = 0, z = -1 },
		{ caption = "▼", x = 0, z = 1 },
		{ caption = "▶", x = 1, z = 0 },
	}
	for index, step in moves do
		local x = (index - 1) * (arrow + Theme.gap)
		button(step.caption, x, SIZE, arrow, Theme.colors.accent, function()
			ghost.x += step.x
			ghost.z += step.z
			params.moved()
		end)
	end
	local half = math.floor((side - Theme.gap) / 2)
	button(params.labels.turn, 0, 2 * SIZE + Theme.gap, half, Theme.colors.accent, function()
		ghost.rot = (ghost.rot + 1) % 4
		params.moved()
	end)
	button(
		params.labels.cancel,
		half + Theme.gap,
		2 * SIZE + Theme.gap,
		half,
		Theme.colors.accent,
		params.cancel
	)
	local confirm = button(
		params.labels.confirm,
		0,
		3 * SIZE + 2 * Theme.gap,
		side,
		if refusal == nil then Theme.colors.good else Theme.colors.muted,
		function()
			if refusal == nil then
				params.confirm()
			end
		end
	)
	PageManager.setInactive(confirm, refusal ~= nil)
end

return PlanDePose
