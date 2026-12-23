--!strict
-- La marque dessinée : une paume, ses doigts et son cœur fêlé (plan §10.1). Le dessin suit le niveau (six
-- étapes) et peut mettre un axe en lumière : cœur pour le Corps, doigts pour la Main, contour pour le Nom.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LinePaths = require(ReplicatedStorage:WaitForChild("Shared").logic.LinePaths)
local LineArt = require(script.Parent.LineArt)
local Theme = require(script.Parent.Theme)

local MarkGlyph = {}

export type Glyph = {
	frame: Frame,
	-- "corps" | "main" | "nom", ou nil pour tout éclairer également.
	highlight: (axis: string?) -> (),
	setScale: (size: number) -> (),
}

-- `quiet` : couleur des parties éteintes ; `bright` : couleur des parties allumées.
function MarkGlyph.create(
	parent: Instance,
	size: number,
	level: number,
	quiet: Color3,
	bright: Color3
): Glyph
	local frame = Instance.new("Frame")
	frame.Name = "Marque"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(size, size)
	frame.Parent = parent
	local unit = math.max(1.4, size / 90)
	local mark = LinePaths.mark
	local grid = LinePaths.MARK_GRID
	local outline = LineArt.draw(frame, mark.outline, grid, quiet, unit)
	local fingers = LineArt.draw(frame, mark.fingers, grid, quiet, unit)
	local heart = LineArt.draw(frame, mark.heart, grid, bright, unit * 1.2)
	local shards: { LineArt.Drawing } = {}
	for index = 1, LinePaths.markStage(level) - 1 do
		table.insert(shards, LineArt.draw(frame, mark.shards[index], grid, bright, unit))
	end

	local function highlight(axis: string?)
		local all = axis == nil
		local function tint(id: string): Color3
			return if all or axis == id then bright else quiet
		end
		outline.setColor(if all then quiet else tint("nom"))
		fingers.setColor(if all then quiet else tint("main"))
		heart.setColor(tint("corps"))
		outline.setThickness(if axis == "nom" then unit * 1.7 else unit)
		fingers.setThickness(if axis == "main" then unit * 1.9 else unit)
		heart.setThickness(if axis == "corps" then unit * 2 else unit * 1.2)
		for _, shard in shards do
			shard.setColor(tint("corps"))
		end
	end
	highlight(nil)
	return {
		frame = frame,
		highlight = highlight,
		setScale = function(value: number)
			frame.Size = UDim2.fromOffset(value, value)
		end,
	}
end

-- Marque en or vivant sur la scène : contour crème, cœur d'or.
function MarkGlyph.onNight(parent: Instance, size: number, level: number): Glyph
	return MarkGlyph.create(parent, size, level, Theme.colors.cream, Theme.colors.goldAlive)
end

return MarkGlyph
