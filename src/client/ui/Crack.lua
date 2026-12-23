--!strict
-- La fêlure d'or (plan §20.1) : un seul motif par écran. Chaque écran qui en porte une la déclare ici ; seule
-- la dernière déclarée reste visible, les autres s'effacent jusqu'à ce qu'elle disparaisse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LinePaths = require(ReplicatedStorage:WaitForChild("Shared").logic.LinePaths)
local LineArt = require(script.Parent.LineArt)
local Theme = require(script.Parent.Theme)

local Crack = {}

type Entry = { frame: Frame, drawing: LineArt.Drawing, wanted: boolean }
local stack: { Entry } = {}

local function sync()
	local chosen: Entry? = nil
	for index = #stack, 1, -1 do
		if stack[index].wanted then
			chosen = stack[index]
			break
		end
	end
	for _, entry in stack do
		entry.frame.Visible = entry == chosen
	end
end

export type Handle = { frame: Frame, show: (visible: boolean) -> (), destroy: () -> () }

-- Pose une fêlure de `size` pixels au coin `corner` de l'hôte (0 ou 1 sur chaque axe), tournée vers le
-- centre. `alive` : or vivant (marque, voix) ; sinon or mat.
function Crack.attach(host: GuiObject, corner: Vector2, size: number, alive: boolean): Handle
	local frame = Instance.new("Frame")
	frame.Name = "Felure"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = corner
	frame.Position = UDim2.fromScale(corner.X, corner.Y)
	frame.Size = UDim2.fromOffset(size, size)
	frame.ZIndex = host.ZIndex
	frame.Parent = host
	-- Le dessin part du coin haut gauche : il est retourné pour les autres coins.
	local flipped: { LinePaths.Stroke } = {}
	for _, stroke in LinePaths.crack do
		local points: { number } = {}
		for index = 1, #stroke.points, 2 do
			local x, y = stroke.points[index], stroke.points[index + 1]
			points[index] = if corner.X > 0.5 then LinePaths.CRACK_GRID - x else x
			points[index + 1] = if corner.Y > 0.5 then LinePaths.CRACK_GRID - y else y
		end
		table.insert(flipped, { points = points, weight = stroke.weight })
	end
	local drawing = LineArt.draw(
		frame,
		flipped,
		LinePaths.CRACK_GRID,
		if alive then Theme.colors.goldAlive else Theme.colors.stroke,
		if alive then 2 else 1.4
	)
	local entry: Entry = { frame = frame, drawing = drawing, wanted = true }
	table.insert(stack, entry)
	sync()
	local function destroy()
		local index = table.find(stack, entry)
		if index ~= nil then
			table.remove(stack, index)
			sync()
		end
	end
	frame.Destroying:Connect(destroy)
	return {
		frame = frame,
		show = function(visible: boolean)
			if entry.wanted == visible then
				return
			end
			entry.wanted = visible
			-- Celle qu'on montre passe devant les autres.
			local index = table.find(stack, entry)
			if visible and index ~= nil then
				table.remove(stack, index)
				table.insert(stack, entry)
			end
			sync()
		end,
		destroy = function()
			frame:Destroy()
		end,
	}
end

return Crack
