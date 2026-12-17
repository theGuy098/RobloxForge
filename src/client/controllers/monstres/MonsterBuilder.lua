--!strict
-- Monstres construits en Parts, dans le style des vidéos de référence : volumes à facettes,
-- couleurs vives et claires (jamais noires), gros yeux expressifs, accessoires. Sert quand aucun modèle
-- importé n'existe pour l'espèce. Le modèle regarde vers -Z, repose sur y = 0 et mesure `height` studs.
-- Les couleurs viennent de Bestiary (corps, second, détail) ; les ornements de `features`.

local MonsterBuilder = {}

type Palette = { body: Color3, second: Color3, detail: Color3, light: Color3 }
type Ctx = { model: Model, palette: Palette, h: number }

local function lift(rgb: { number }, minV: number): Color3
	local h, s, v = Color3.fromRGB(rgb[1], rgb[2], rgb[3]):ToHSV()
	return Color3.fromHSV(h, math.clamp(math.max(s, 0.4), 0, 1), math.max(v, minV))
end

local function paint(ctx: Ctx, class: string, size: Vector3, cf: CFrame, color: Color3): Part
	local part = Instance.new(class) :: Part
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.Parent = ctx.model
	return part
end

local function box(ctx: Ctx, size: Vector3, pos: Vector3, color: Color3, rot: Vector3?): Part
	local r = rot or Vector3.zero
	return paint(
		ctx,
		"Part",
		size,
		CFrame.new(pos) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z)),
		color
	)
end

local function wedge(ctx: Ctx, size: Vector3, pos: Vector3, color: Color3, rot: Vector3?): Part
	local r = rot or Vector3.zero
	return paint(
		ctx,
		"WedgePart",
		size,
		CFrame.new(pos) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z)),
		color
	)
end

-- Volume à facettes : deux blocs croisés à 45° (silhouette taillée, comme du low-poly).
local function facet(ctx: Ctx, size: Vector3, pos: Vector3, color: Color3): Part
	local a = box(ctx, size, pos, color)
	box(
		ctx,
		Vector3.new(size.X * 0.86, size.Y, size.Z * 0.86),
		pos,
		color:Lerp(Color3.new(1, 1, 1), 0.08),
		Vector3.new(0, 45, 0)
	)
	return a
end

local function ball(ctx: Ctx, diameter: number, pos: Vector3, color: Color3): Part
	local part = paint(ctx, "Part", Vector3.one * diameter, CFrame.new(pos), color)
	part.Shape = Enum.PartType.Ball
	return part
end

-- Gros yeux : blanc, pupille vive, reflet.
local function eyes(ctx: Ctx, center: Vector3, spread: number, size: number, iris: Color3)
	for side = -1, 1, 2 do
		local at = center + Vector3.new(side * spread, 0, 0)
		ball(ctx, size, at, Color3.fromRGB(255, 255, 255))
		ball(ctx, size * 0.55, at + Vector3.new(0, 0, -size * 0.28), iris)
		ball(
			ctx,
			size * 0.2,
			at + Vector3.new(side * -size * 0.08, size * 0.12, -size * 0.45),
			Color3.new(1, 1, 1)
		)
	end
end

local function has(features: { string }, name: string): boolean
	return table.find(features, name) ~= nil
end

local function crystals(ctx: Ctx, base: Vector3, count: number, scale: number, color: Color3)
	for i = 1, count do
		local a = i / count * math.pi * 2
		local at = base + Vector3.new(math.cos(a) * scale * 0.5, 0, math.sin(a) * scale * 0.5)
		wedge(
			ctx,
			Vector3.new(scale * 0.25, scale, scale * 0.25),
			at + Vector3.new(0, scale * 0.5, 0),
			color,
			Vector3.new(0, math.deg(a), (i % 3 - 1) * 16)
		)
	end
end

local function bete(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	local legH = h * 0.38
	local bodyH, bodyL, bodyW = h * 0.42, h * 0.95, h * 0.5
	local y = legH + bodyH / 2
	facet(ctx, Vector3.new(bodyW, bodyH, bodyL), Vector3.new(0, y, 0), p.body)
	box(
		ctx,
		Vector3.new(bodyW * 0.7, bodyH * 0.5, bodyL * 0.8),
		Vector3.new(0, y - bodyH * 0.3, 0),
		p.light
	)
	for _, lx in { -1, 1 } do
		for _, lz in { -1, 1 } do
			box(
				ctx,
				Vector3.new(h * 0.14, legH, h * 0.14),
				Vector3.new(lx * bodyW * 0.36, legH / 2, lz * bodyL * 0.34),
				p.second
			)
			box(
				ctx,
				Vector3.new(h * 0.17, h * 0.07, h * 0.2),
				Vector3.new(lx * bodyW * 0.36, h * 0.035, lz * bodyL * 0.34 - h * 0.02),
				p.light
			)
		end
	end
	local headY, headZ = y + bodyH * 0.45, -bodyL * 0.5
	facet(ctx, Vector3.new(h * 0.42, h * 0.38, h * 0.4), Vector3.new(0, headY, headZ), p.body)
	box(
		ctx,
		Vector3.new(h * 0.24, h * 0.18, h * 0.24),
		Vector3.new(0, headY - h * 0.07, headZ - h * 0.28),
		p.light
	)
	box(
		ctx,
		Vector3.new(h * 0.1, h * 0.07, h * 0.06),
		Vector3.new(0, headY - h * 0.02, headZ - h * 0.42),
		p.detail
	)
	eyes(ctx, Vector3.new(0, headY + h * 0.06, headZ - h * 0.16), h * 0.1, h * 0.12, p.detail)
	local ears = has(f, "oreilles")
		or has(f, "oreilles_pointues")
		or not (has(f, "cornes") or has(f, "cornes_courbes") or has(f, "bois_de_cerf"))
	if ears then
		for _, s in { -1, 1 } do
			wedge(
				ctx,
				Vector3.new(h * 0.1, h * 0.26, h * 0.12),
				Vector3.new(s * h * 0.15, headY + h * 0.3, headZ + h * 0.04),
				p.second
			)
		end
	end
	if has(f, "cornes") or has(f, "cornes_courbes") or has(f, "bois_de_cerf") then
		for _, s in { -1, 1 } do
			wedge(
				ctx,
				Vector3.new(h * 0.09, h * 0.34, h * 0.09),
				Vector3.new(s * h * 0.14, headY + h * 0.32, headZ),
				p.light,
				Vector3.new(0, 0, -s * 14)
			)
		end
	end
	if has(f, "criniere") then
		for i = 0, 3 do
			facet(
				ctx,
				Vector3.new(h * 0.5, h * 0.16, h * 0.14),
				Vector3.new(
					0,
					y + bodyH * 0.5 + h * 0.05 - i * h * 0.01,
					-bodyL * 0.42 + i * h * 0.13
				),
				p.second
			)
		end
	end
	if has(f, "cristaux") then
		crystals(ctx, Vector3.new(0, y + bodyH / 2, 0), 5, h * 0.3, p.detail)
	end
	if has(f, "flammes_dos") or has(f, "epines") or has(f, "plaques") then
		for i = 0, 3 do
			wedge(
				ctx,
				Vector3.new(h * 0.1, h * 0.22, h * 0.14),
				Vector3.new(0, y + bodyH / 2 + h * 0.1, -bodyL * 0.3 + i * h * 0.2),
				p.detail,
				Vector3.new(0, 90, 0)
			)
		end
	end
	if has(f, "defenses") or has(f, "crocs") or has(f, "gueule") then
		for _, s in { -1, 1 } do
			wedge(
				ctx,
				Vector3.new(h * 0.05, h * 0.14, h * 0.05),
				Vector3.new(s * h * 0.09, headY - h * 0.15, headZ - h * 0.36),
				Color3.new(1, 1, 1),
				Vector3.new(180, 0, 0)
			)
		end
	end
	local tail = if has(f, "queue_touffue") then h * 0.2 else h * 0.07
	wedge(
		ctx,
		Vector3.new(tail, h * 0.1 + tail, h * 0.5),
		Vector3.new(0, y + h * 0.12, bodyL * 0.5 + h * 0.2),
		if has(f, "queue_touffue") then p.light else p.second,
		Vector3.new(-20, 0, 0)
	)
end

local function slime(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	facet(ctx, Vector3.new(h * 1.15, h * 0.62, h * 1.1), Vector3.new(0, h * 0.31, 0), p.body)
	facet(
		ctx,
		Vector3.new(h * 0.8, h * 0.4, h * 0.78),
		Vector3.new(0, h * 0.78, 0),
		p.body:Lerp(p.light, 0.35)
	)
	box(
		ctx,
		Vector3.new(h * 0.4, h * 0.14, h * 0.4),
		Vector3.new(0, h * 0.98, 0),
		p.light,
		Vector3.new(0, 20, 0)
	)
	eyes(ctx, Vector3.new(0, h * 0.62, -h * 0.4), h * 0.19, h * 0.22, p.detail)
	box(ctx, Vector3.new(h * 0.2, h * 0.05, h * 0.04), Vector3.new(0, h * 0.4, -h * 0.55), p.detail)
	if has(f, "pousse") or has(f, "mousse") or has(f, "spores") then
		for i = -1, 1 do
			wedge(
				ctx,
				Vector3.new(h * 0.1, h * 0.26, h * 0.1),
				Vector3.new(i * h * 0.16, h * 1.08, 0),
				p.second,
				Vector3.new(0, i * 40, i * 12)
			)
		end
	end
	if has(f, "cristaux") or has(f, "orbes") then
		crystals(ctx, Vector3.new(0, h * 0.95, 0), 4, h * 0.28, p.detail)
	end
end

local function carapace(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	local legH = h * 0.25
	facet(ctx, Vector3.new(h * 1.3, h * 0.55, h * 1.1), Vector3.new(0, legH + h * 0.27, 0), p.body)
	facet(ctx, Vector3.new(h * 0.9, h * 0.3, h * 0.8), Vector3.new(0, legH + h * 0.62, 0), p.second)
	for i = -1, 1 do
		for _, s in { -1, 1 } do
			box(
				ctx,
				Vector3.new(h * 0.5, h * 0.09, h * 0.09),
				Vector3.new(s * h * 0.8, legH * 0.6, i * h * 0.3),
				p.detail,
				Vector3.new(0, 0, s * 25)
			)
		end
	end
	eyes(ctx, Vector3.new(0, legH + h * 0.5, -h * 0.5), h * 0.2, h * 0.2, p.detail)
	if has(f, "pinces") or has(f, "mandibules") then
		for _, s in { -1, 1 } do
			box(
				ctx,
				Vector3.new(h * 0.14, h * 0.14, h * 0.5),
				Vector3.new(s * h * 0.55, legH + h * 0.2, -h * 0.75),
				p.detail
			)
			wedge(
				ctx,
				Vector3.new(h * 0.1, h * 0.28, h * 0.3),
				Vector3.new(s * h * 0.55, legH + h * 0.25, -h * 1.1),
				p.light,
				Vector3.new(0, 90, 0)
			)
		end
	end
	if has(f, "epines") or has(f, "plaques") or has(f, "couronne") then
		for i = -1, 1 do
			wedge(
				ctx,
				Vector3.new(h * 0.14, h * 0.3, h * 0.14),
				Vector3.new(i * h * 0.3, legH + h * 0.9, 0),
				p.light,
				Vector3.new(0, 90, 0)
			)
		end
	end
	if has(f, "antennes") then
		for _, s in { -1, 1 } do
			box(
				ctx,
				Vector3.new(h * 0.04, h * 0.4, h * 0.04),
				Vector3.new(s * h * 0.15, legH + h * 0.85, -h * 0.5),
				p.detail,
				Vector3.new(0, 0, s * 18)
			)
		end
	end
end

local function golem(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	for _, s in { -1, 1 } do
		facet(
			ctx,
			Vector3.new(h * 0.26, h * 0.4, h * 0.28),
			Vector3.new(s * h * 0.17, h * 0.2, 0),
			p.second
		)
	end
	facet(ctx, Vector3.new(h * 0.7, h * 0.44, h * 0.46), Vector3.new(0, h * 0.62, 0), p.body)
	facet(
		ctx,
		Vector3.new(h * 0.4, h * 0.26, h * 0.36),
		Vector3.new(0, h * 0.68, -h * 0.12),
		p.light
	)
	for _, s in { -1, 1 } do
		facet(
			ctx,
			Vector3.new(h * 0.24, h * 0.5, h * 0.24),
			Vector3.new(s * h * 0.5, h * 0.55, 0),
			p.second
		)
		facet(
			ctx,
			Vector3.new(h * 0.3, h * 0.26, h * 0.3),
			Vector3.new(s * h * 0.5, h * 0.22, 0),
			p.body
		)
	end
	facet(ctx, Vector3.new(h * 0.3, h * 0.26, h * 0.3), Vector3.new(0, h * 0.94, -h * 0.03), p.body)
	eyes(ctx, Vector3.new(0, h * 0.96, -h * 0.17), h * 0.08, h * 0.09, p.detail)
	if has(f, "cristaux") or has(f, "runes") or has(f, "lueur") then
		crystals(ctx, Vector3.new(0, h * 0.84, h * 0.12), 5, h * 0.3, p.detail)
	end
	if has(f, "mousse") then
		box(
			ctx,
			Vector3.new(h * 0.6, h * 0.08, h * 0.4),
			Vector3.new(0, h * 0.86, 0),
			Color3.fromRGB(120, 200, 90)
		)
	end
end

local function humanoide(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	for _, s in { -1, 1 } do
		box(
			ctx,
			Vector3.new(h * 0.16, h * 0.42, h * 0.18),
			Vector3.new(s * h * 0.1, h * 0.21, 0),
			p.second
		)
		box(
			ctx,
			Vector3.new(h * 0.17, h * 0.2, h * 0.14),
			Vector3.new(s * h * 0.12, h * 0.05, -h * 0.03),
			p.detail
		)
		box(
			ctx,
			Vector3.new(h * 0.13, h * 0.4, h * 0.14),
			Vector3.new(s * h * 0.3, h * 0.6, 0),
			p.body,
			Vector3.new(0, 0, s * 8)
		)
		ball(ctx, h * 0.14, Vector3.new(s * h * 0.34, h * 0.4, 0), p.light)
	end
	facet(ctx, Vector3.new(h * 0.4, h * 0.38, h * 0.26), Vector3.new(0, h * 0.62, 0), p.body)
	box(ctx, Vector3.new(h * 0.42, h * 0.07, h * 0.28), Vector3.new(0, h * 0.46, 0), p.detail)
	local headY = h * 0.88
	ball(ctx, h * 0.3, Vector3.new(0, headY, 0), p.light)
	eyes(ctx, Vector3.new(0, headY + h * 0.02, -h * 0.12), h * 0.07, h * 0.1, p.detail)
	if has(f, "capuche") or has(f, "haillons") then
		facet(
			ctx,
			Vector3.new(h * 0.38, h * 0.34, h * 0.36),
			Vector3.new(0, headY + h * 0.04, h * 0.04),
			p.second
		)
		wedge(
			ctx,
			Vector3.new(h * 0.38, h * 0.2, h * 0.3),
			Vector3.new(0, headY + h * 0.26, h * 0.04),
			p.second,
			Vector3.new(0, 180, 0)
		)
		facet(
			ctx,
			Vector3.new(h * 0.46, h * 0.5, h * 0.3),
			Vector3.new(0, h * 0.5, h * 0.05),
			p.second
		)
	elseif has(f, "chapeau") then
		box(
			ctx,
			Vector3.new(h * 0.5, h * 0.04, h * 0.5),
			Vector3.new(0, headY + h * 0.15, 0),
			p.second
		)
		wedge(
			ctx,
			Vector3.new(h * 0.3, h * 0.3, h * 0.3),
			Vector3.new(0, headY + h * 0.32, 0),
			p.second,
			Vector3.new(0, 45, 0)
		)
	elseif has(f, "couronne") then
		for i = -1, 1 do
			wedge(
				ctx,
				Vector3.new(h * 0.07, h * 0.14, h * 0.07),
				Vector3.new(i * h * 0.09, headY + h * 0.2, 0),
				p.detail
			)
		end
	end
	if has(f, "lance") then
		box(
			ctx,
			Vector3.new(h * 0.04, h * 1.1, h * 0.04),
			Vector3.new(h * 0.42, h * 0.55, -h * 0.06),
			p.second
		)
		wedge(
			ctx,
			Vector3.new(h * 0.1, h * 0.22, h * 0.04),
			Vector3.new(h * 0.42, h * 1.2, -h * 0.06),
			p.light,
			Vector3.new(0, 90, 0)
		)
	elseif has(f, "marteau") then
		box(
			ctx,
			Vector3.new(h * 0.05, h * 0.7, h * 0.05),
			Vector3.new(h * 0.42, h * 0.45, -h * 0.1),
			p.second
		)
		facet(
			ctx,
			Vector3.new(h * 0.3, h * 0.22, h * 0.22),
			Vector3.new(h * 0.42, h * 0.85, -h * 0.1),
			p.detail
		)
	elseif has(f, "livres") then
		box(
			ctx,
			Vector3.new(h * 0.24, h * 0.06, h * 0.18),
			Vector3.new(h * 0.38, h * 0.46, -h * 0.14),
			p.detail
		)
	end
	if has(f, "lueur") or has(f, "orbes") then
		ball(ctx, h * 0.13, Vector3.new(-h * 0.4, h * 0.52, -h * 0.14), p.detail)
	end
end

local function serpent(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	local count = 9
	for i = 1, count do
		local t = i / count
		local d = h * (0.5 - t * 0.28)
		local at = Vector3.new(
			math.sin(t * 7) * h * 0.6,
			d / 2 + (if i == 1 then h * 0.35 else 0),
			t * h * 2.2
		)
		facet(ctx, Vector3.new(d, d, h * 0.34), at, if i % 2 == 0 then p.body else p.second)
	end
	local top = Vector3.new(0, h * 0.7, 0)
	facet(ctx, Vector3.new(h * 0.5, h * 0.36, h * 0.5), top, p.body)
	box(
		ctx,
		Vector3.new(h * 0.3, h * 0.12, h * 0.3),
		top + Vector3.new(0, -h * 0.14, -h * 0.28),
		p.light
	)
	eyes(ctx, top + Vector3.new(0, h * 0.1, -h * 0.2), h * 0.14, h * 0.13, p.detail)
	if has(f, "gueule") or has(f, "dard") then
		for _, s in { -1, 1 } do
			wedge(
				ctx,
				Vector3.new(h * 0.05, h * 0.14, h * 0.05),
				top + Vector3.new(s * h * 0.07, -h * 0.2, -h * 0.4),
				Color3.new(1, 1, 1),
				Vector3.new(180, 0, 0)
			)
		end
	end
	if has(f, "nageoires") or has(f, "crete") then
		wedge(
			ctx,
			Vector3.new(h * 0.08, h * 0.3, h * 0.4),
			top + Vector3.new(0, h * 0.3, h * 0.1),
			p.detail
		)
	end
end

local function spectre(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	local float = h * 0.12
	for i = 0, 3 do
		local w = h * (0.62 - i * 0.12)
		facet(
			ctx,
			Vector3.new(w, h * 0.2, w * 0.8),
			Vector3.new(0, float + h * 0.1 + i * h * 0.17, 0),
			if i % 2 == 0 then p.body else p.light
		)
	end
	for i = -1, 1 do
		wedge(
			ctx,
			Vector3.new(h * 0.16, h * 0.3, h * 0.12),
			Vector3.new(i * h * 0.22, float - h * 0.06, 0),
			p.body,
			Vector3.new(180, 0, 0)
		)
	end
	facet(
		ctx,
		Vector3.new(h * 0.4, h * 0.3, h * 0.36),
		Vector3.new(0, float + h * 0.78, 0),
		p.light
	)
	eyes(ctx, Vector3.new(0, float + h * 0.8, -h * 0.17), h * 0.1, h * 0.12, p.detail)
	for _, s in { -1, 1 } do
		box(
			ctx,
			Vector3.new(h * 0.14, h * 0.4, h * 0.12),
			Vector3.new(s * h * 0.38, float + h * 0.5, -h * 0.1),
			p.body,
			Vector3.new(-25, 0, s * 20)
		)
	end
	if has(f, "couronne") or has(f, "anneaux") then
		box(
			ctx,
			Vector3.new(h * 0.46, h * 0.05, h * 0.46),
			Vector3.new(0, float + h * 1.0, 0),
			p.detail,
			Vector3.new(0, 45, 0)
		)
	end
	if has(f, "orbes") or has(f, "lueur") then
		ball(ctx, h * 0.14, Vector3.new(h * 0.5, float + h * 0.7, -h * 0.2), p.detail)
	end
end

local function volant(ctx: Ctx, f: { string })
	local h, p = ctx.h, ctx.palette
	local legH = h * 0.25
	local y = legH + h * 0.28
	facet(ctx, Vector3.new(h * 0.5, h * 0.5, h * 0.7), Vector3.new(0, y, 0), p.body)
	box(
		ctx,
		Vector3.new(h * 0.34, h * 0.3, h * 0.46),
		Vector3.new(0, y - h * 0.1, -h * 0.05),
		p.light
	)
	for _, s in { -1, 1 } do
		box(
			ctx,
			Vector3.new(h * 0.05, legH, h * 0.05),
			Vector3.new(s * h * 0.12, legH / 2, 0),
			p.detail
		)
		wedge(
			ctx,
			Vector3.new(h * 0.18, h * 0.04, h * 0.2),
			Vector3.new(s * h * 0.12, h * 0.02, -h * 0.05),
			p.detail,
			Vector3.new(0, 180, 0)
		)
		local wingMat = if has(f, "ailes_insecte") then p.light else p.second
		wedge(
			ctx,
			Vector3.new(h * 0.06, h * 0.55, h * 0.7),
			Vector3.new(s * h * 0.55, y + h * 0.1, h * 0.05),
			wingMat,
			Vector3.new(0, 0, s * 30)
		)
		wedge(
			ctx,
			Vector3.new(h * 0.05, h * 0.35, h * 0.5),
			Vector3.new(s * h * 0.8, y + h * 0.25, h * 0.15),
			p.body,
			Vector3.new(0, 0, s * 40)
		)
	end
	local headY = y + h * 0.36
	local neck = if has(f, "long_cou") then h * 0.35 else 0
	if neck > 0 then
		box(
			ctx,
			Vector3.new(h * 0.12, neck, h * 0.12),
			Vector3.new(0, y + h * 0.3 + neck / 2, -h * 0.2),
			p.body,
			Vector3.new(-10, 0, 0)
		)
	end
	facet(
		ctx,
		Vector3.new(h * 0.34, h * 0.3, h * 0.34),
		Vector3.new(0, headY + neck, -h * 0.22),
		p.body
	)
	wedge(
		ctx,
		Vector3.new(h * 0.12, h * 0.1, h * 0.3),
		Vector3.new(0, headY + neck - h * 0.03, -h * 0.5),
		p.detail,
		Vector3.new(0, 180, 0)
	)
	eyes(ctx, Vector3.new(0, headY + neck + h * 0.05, -h * 0.34), h * 0.1, h * 0.11, p.second)
	if has(f, "crete") or has(f, "plumes") or has(f, "aigrettes") then
		for i = -1, 1 do
			wedge(
				ctx,
				Vector3.new(h * 0.05, h * 0.26, h * 0.08),
				Vector3.new(i * h * 0.07, headY + neck + h * 0.26, -h * 0.2),
				p.detail,
				Vector3.new(i * 12, 0, i * 14)
			)
		end
	end
	wedge(
		ctx,
		Vector3.new(h * 0.3, h * 0.05, h * 0.5),
		Vector3.new(0, y, h * 0.55),
		p.detail,
		Vector3.new(180, 0, 0)
	)
end

local BUILDERS: { [string]: (Ctx, { string }) -> () } = {
	bete = bete,
	slime = slime,
	carapace = carapace,
	golem = golem,
	humanoide = humanoide,
	serpent = serpent,
	spectre = spectre,
	volant = volant,
}

export type Spec = {
	id: string,
	silhouette: string,
	features: { string }?,
	colors: { { number } },
	size: number,
}

-- Construit le modèle d'une espèce (nil si la silhouette est inconnue).
function MonsterBuilder.build(spec: Spec): Model?
	local builder = BUILDERS[spec.silhouette]
	if builder == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = spec.id
	local palette: Palette = {
		body = lift(spec.colors[1], 0.78),
		second = lift(spec.colors[2], 0.72),
		detail = lift(spec.colors[3], 0.8),
		light = lift(spec.colors[2], 0.9):Lerp(Color3.new(1, 1, 1), 0.45),
	}
	builder({ model = model, palette = palette, h = spec.size }, spec.features or {})
	return model
end

return MonsterBuilder
