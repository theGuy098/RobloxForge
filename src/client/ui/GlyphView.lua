--!strict
-- Affiche un pictogramme de Glyphs (ou toute liste de traits au même format) avec des cadres simples.
-- `tint` change ensuite la couleur de tout le dessin d'un seul appel.

local Glyphs = require(script.Parent.Glyphs)

export type View = { frame: Frame, tint: (color: Color3) -> () }

local GlyphView = {}

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
end

function GlyphView.create(
	parent: Instance,
	shapes: { Glyphs.Shape },
	size: number,
	color: Color3,
	zindex: number
): View
	local scale = size / Glyphs.SIZE
	local thickness = math.max(1.4, Glyphs.STROKE * scale)
	local holder = Instance.new("Frame")
	holder.Name = "Glyph"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(size, size)
	holder.ZIndex = zindex
	holder.Parent = parent

	local fills: { Frame } = {}
	local strokes: { UIStroke } = {}
	local function piece(x: number, y: number, w: number, h: number): Frame
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		frame.Position = UDim2.fromOffset(x * scale, y * scale)
		frame.Size = UDim2.fromOffset(w, h)
		frame.ZIndex = zindex
		frame.Parent = holder
		return frame
	end
	local function outline(frame: Frame)
		frame.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = thickness
		stroke.Parent = frame
		table.insert(strokes, stroke)
	end

	for _, shape in shapes do
		local kind = shape[1]
		if kind == "l" then
			for i = 2, #shape - 3, 2 do
				local x1, y1, x2, y2 = shape[i], shape[i + 1], shape[i + 2], shape[i + 3]
				local dx, dy = (x2 - x1) * scale, (y2 - y1) * scale
				-- Un trait de plus d'une épaisseur : les bouts ronds se recouvrent aux angles.
				local line = piece(
					(x1 + x2) / 2,
					(y1 + y2) / 2,
					math.sqrt(dx * dx + dy * dy) + thickness,
					thickness
				)
				line.Rotation = math.deg(math.atan2(dy, dx))
				round(line)
				table.insert(fills, line)
			end
		elseif kind == "d" then
			local disc = piece(shape[2], shape[3], shape[4] * 2 * scale, shape[4] * 2 * scale)
			round(disc)
			table.insert(fills, disc)
		elseif kind == "o" then
			-- Le contour se trace vers l'extérieur : on retire une demi-épaisseur pour garder le bon rayon.
			local side = math.max(1, shape[4] * 2 * scale - thickness)
			local ring = piece(shape[2], shape[3], side, side)
			round(ring)
			outline(ring)
		elseif kind == "r" then
			local w = math.max(1, shape[4] * scale - thickness)
			local h = math.max(1, shape[5] * scale - thickness)
			local rect = piece(shape[2] + shape[4] / 2, shape[3] + shape[5] / 2, w, h)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, shape[6] * scale)
			corner.Parent = rect
			outline(rect)
		end
	end

	return {
		frame = holder,
		tint = function(value: Color3)
			for _, frame in fills do
				frame.BackgroundColor3 = value
			end
			for _, stroke in strokes do
				stroke.Color = value
			end
		end,
	}
end

return GlyphView
