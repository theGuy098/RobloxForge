--!strict
-- Plans déterministes des villages du plateau central (PlateauData.villages) : champs cultivés
-- autour des villages agricoles, maisons en couronne, puits, grange, moulin, meules, épouvantails,
-- étals sur la place, enclos et chemins. Coordonnées absolues (x, z) ; angles en radians, mesurés
-- de +X vers +Z (comme atan2(z, x)). Aucun Part ici : le serveur construit le plan (PlateauService).

local Seeded = require("./Seeded")
local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)

export type Item = {
	kind: string, -- maison, grange, moulin, puits, etal, meule, epouvantail, champ
	x: number,
	z: number,
	yaw: number, -- direction de la façade (maison) ou de l'axe X (champ)
	w: number,
	d: number,
	crop: string?, -- champ seulement : ble, vert, labour
}
export type Segment = { x1: number, z1: number, x2: number, z2: number }
export type Plan = {
	id: string,
	name: string,
	kind: string,
	x: number,
	z: number,
	radius: number,
	fields: { Item },
	buildings: { Item },
	fences: { Segment },
	paths: { Segment },
}

local PlateauPlan = {}

local FIELD_W, FIELD_D = 26, 18 -- champ : largeur le long de l'axe X, profondeur
local FIELD_RING = 135 -- distance entre le centre du village et le centre d'un champ
local FIELD_MAX = 5
local CROPS = { "ble", "vert", "labour" }

-- Points (x, z) des quatre coins d'un champ de centre (cx, cz) et d'axe yaw.
local function corners(cx: number, cz: number, yaw: number, w: number, d: number): { { number } }
	local c, s = math.cos(yaw), math.sin(yaw)
	local out = {}
	for _, p in { { w / 2, d / 2 }, { w / 2, -d / 2 }, { -w / 2, d / 2 }, { -w / 2, -d / 2 } } do
		table.insert(out, { cx + p[1] * c - p[2] * s, cz + p[1] * s + p[2] * c })
	end
	return out
end

-- Un champ est valable s'il tient entièrement dans le secteur « champs » et sur le dessus.
local function fieldFits(cx: number, cz: number, yaw: number): boolean
	for _, p in corners(cx, cz, yaw, FIELD_W, FIELD_D) do
		local sector = PlateauData.sectorAt(p[1], p[2])
		if sector == nil or sector.kind ~= "champs" or not PlateauData.contains(p[1], p[2]) then
			return false
		end
	end
	return true
end

-- Plan d'un village. `village` suit le format de PlateauData.villages.
function PlateauPlan.village(village: any): Plan
	local rng = Seeded.new(`plateau:{village.id}`)
	local cx, cz = village.x, village.z
	local agricole = village.kind == "agricole"
	local plan: Plan = {
		id = village.id,
		name = village.name,
		kind = village.kind,
		x = cx,
		z = cz,
		radius = village.radius,
		fields = {},
		buildings = {},
		fences = {},
		paths = {},
	}

	-- Puits (ou étals) sur la place ; la place reste libre autour.
	table.insert(plan.buildings, { kind = "puits", x = cx, z = cz, yaw = 0, w = 5, d = 5 })
	local stalls = if agricole then 0 else 3
	for i = 1, stalls do
		local a = (i / stalls) * math.pi * 2 + rng() * 0.4
		table.insert(plan.buildings, {
			kind = "etal",
			x = cx + math.cos(a) * 20,
			z = cz + math.sin(a) * 20,
			yaw = a + math.pi, -- la façade (le comptoir) regarde la place
			w = 6,
			d = 4,
		})
	end

	-- Maisons en couronne, façade vers la place. 6 à 10 maisons.
	local count = 6 + math.floor(rng() * 5)
	local ring = math.max(village.radius - 16, 22)
	local turn = rng() * math.pi * 2
	for i = 1, count do
		local a = turn + (i / count) * math.pi * 2 + (rng() - 0.5) * 0.25
		local x, z = cx + math.cos(a) * ring, cz + math.sin(a) * ring
		local facing = math.atan2(cz - z, cx - x)
		table.insert(plan.buildings, {
			kind = "maison",
			x = x,
			z = z,
			yaw = facing,
			w = 12 + math.floor(rng() * 4),
			d = 10 + math.floor(rng() * 3),
		})
		table.insert(
			plan.paths,
			{ x1 = cx, z1 = cz, x2 = x - math.cos(a) * 8, z2 = z - math.sin(a) * 8 }
		)
	end

	if agricole then
		-- Grange sur un côté de la place, moulin à l'extérieur du village.
		local barnAngle = turn + math.pi
		table.insert(plan.buildings, {
			kind = "grange",
			x = cx + math.cos(barnAngle) * 46,
			z = cz + math.sin(barnAngle) * 46,
			yaw = barnAngle + math.pi,
			w = 14,
			d = 10,
		})
		local millAngle = turn + 0.9
		table.insert(plan.buildings, {
			kind = "moulin",
			x = cx + math.cos(millAngle) * (village.radius + 16),
			z = cz + math.sin(millAngle) * (village.radius + 16),
			yaw = millAngle + math.pi,
			w = 7,
			d = 7,
		})

		-- Champs : six directions possibles autour du village, on garde ceux qui tiennent dans le secteur.
		local offset = rng() * math.pi * 2
		local order = { 0, 1, 2, 3, 4, 5 }
		for i = #order, 2, -1 do
			local j = math.floor(rng() * i) + 1
			order[i], order[j] = order[j], order[i]
		end
		for _, slot in order do
			if #plan.fields >= FIELD_MAX then
				break
			end
			local a = offset + slot * (math.pi / 3) + (rng() - 0.5) * 0.3
			local dist = FIELD_RING + (rng() - 0.5) * 16
			local x, z = cx + math.cos(a) * dist, cz + math.sin(a) * dist
			local yaw = a + math.pi / 2 -- l'axe X (largeur 26) suit l'anneau
			if fieldFits(x, z, yaw) then
				local crop = CROPS[(#plan.fields % #CROPS) + 1]
				table.insert(plan.fields, {
					kind = "champ",
					x = x,
					z = z,
					yaw = yaw,
					w = FIELD_W,
					d = FIELD_D,
					crop = crop,
				})
				-- Épouvantail au coin, meule hors du champ.
				local c, s = math.cos(yaw), math.sin(yaw)
				table.insert(plan.buildings, {
					kind = "epouvantail",
					x = x + (FIELD_W / 2 + 2) * c,
					z = z + (FIELD_W / 2 + 2) * s,
					yaw = yaw,
					w = 2,
					d = 2,
				})
				table.insert(plan.buildings, {
					kind = "meule",
					x = x - (FIELD_W / 2 + 6) * c,
					z = z - (FIELD_W / 2 + 6) * s,
					yaw = yaw,
					w = 6,
					d = 6,
				})
				-- Enclos : quatre côtés, sans portillon.
				local pts = corners(x, z, yaw, FIELD_W, FIELD_D)
				for i = 1, 4 do
					local a1, a2 = pts[i], pts[i % 4 + 1]
					table.insert(plan.fences, { x1 = a1[1], z1 = a1[2], x2 = a2[1], z2 = a2[2] })
				end
			end
		end
	else
		-- Village de prairie : enclos ouvert sur les chemins, pièces de bois en bordure.
		for i = 0, 15 do
			local a0 = (i / 16) * math.pi * 2
			local a1 = ((i + 1) / 16) * math.pi * 2
			local r = village.radius + 2
			table.insert(plan.fences, {
				x1 = cx + math.cos(a0) * r,
				z1 = cz + math.sin(a0) * r,
				x2 = cx + math.cos(a1) * r,
				z2 = cz + math.sin(a1) * r,
			})
		end
	end
	return plan
end

-- Tous les villages du dessus, dans l'ordre de PlateauData.villages.
function PlateauPlan.all(): { Plan }
	local plans = {}
	for _, village in PlateauData.villages do
		table.insert(plans, PlateauPlan.village(village))
	end
	return plans
end

PlateauPlan.FIELD_W = FIELD_W
PlateauPlan.FIELD_D = FIELD_D
PlateauPlan.corners = corners

return PlateauPlan
