--!strict
-- Pose les dessins au trait de logic/LinePaths dans un objet d'interface, avec Path2D : net à toutes les
-- tailles, aucune image à charger. L'hôte doit être carré (ou garder le rapport de la grille).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LinePaths = require(ReplicatedStorage:WaitForChild("Shared").logic.LinePaths)

export type Drawing = {
	setColor: (color: Color3) -> (),
	setVisible: (visible: boolean) -> (),
	setThickness: (thickness: number) -> (),
	destroy: () -> (),
}

local LineArt = {}

local function controlPoints(stroke: LinePaths.Stroke, grid: number): { Path2DControlPoint }
	local tangents = LinePaths.tangents(stroke)
	local out: { Path2DControlPoint } = {}
	for index = 1, #stroke.points // 2 do
		local x, y = stroke.points[index * 2 - 1] / grid, stroke.points[index * 2] / grid
		local dx, dy = tangents[index * 2 - 1] / grid, tangents[index * 2] / grid
		table.insert(
			out,
			Path2DControlPoint.new(
				UDim2.fromScale(x, y),
				UDim2.fromScale(-dx, -dy),
				UDim2.fromScale(dx, dy)
			)
		)
	end
	return out
end

-- Dessine `strokes` dans `host`. `thickness` : épaisseur de base en pixels.
function LineArt.draw(
	host: GuiObject,
	strokes: { LinePaths.Stroke },
	grid: number,
	color: Color3,
	thickness: number,
	zIndex: number?
): Drawing
	local paths: { { path: Path2D, weight: number } } = {}
	for _, stroke in strokes do
		local path = Instance.new("Path2D")
		path.Name = "Trait"
		path.Closed = stroke.closed == true
		path.Color3 = color
		path.Thickness = thickness * (stroke.weight or 1)
		path.ZIndex = zIndex or host.ZIndex + 1
		path.Parent = host
		path:SetControlPoints(controlPoints(stroke, grid))
		table.insert(paths, { path = path, weight = stroke.weight or 1 })
	end
	return {
		setColor = function(value: Color3)
			for _, entry in paths do
				entry.path.Color3 = value
			end
		end,
		setVisible = function(visible: boolean)
			for _, entry in paths do
				entry.path.Visible = visible
			end
		end,
		setThickness = function(value: number)
			for _, entry in paths do
				entry.path.Thickness = value * entry.weight
			end
		end,
		destroy = function()
			for _, entry in paths do
				entry.path:Destroy()
			end
			table.clear(paths)
		end,
	}
end

-- Icône nommée, centrée dans `host`, de `size` pixels de côté.
function LineArt.icon(
	host: GuiObject,
	name: string,
	size: number,
	color: Color3,
	thickness: number?
): Drawing
	local frame = Instance.new("Frame")
	frame.Name = "Icone"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.ZIndex = host.ZIndex + 1
	frame.Parent = host
	return LineArt.draw(
		frame,
		LinePaths.icons[name] or LinePaths.icons.mark,
		LinePaths.ICON_GRID,
		color,
		thickness or math.max(1.5, size / 14)
	)
end

return LineArt
