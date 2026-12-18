--!strict
-- Parois de roche du plateau central : des dalles verticales posées PAR-DESSUS la pente de la falaise.
-- Le terrain voxel reste une pente de 0,4 (PlateauData.cliffHeight) ; ces blocs donnent le profil
-- vertical attendu, strate par strate, sans toucher au terrain. Logique pure et déterministe : même
-- graine, mêmes blocs, sur tous les serveurs et en test. Aucun Part ici : CliffWallService construit.
--
-- Disposition (vue de dessus, comme CliffLedges : angles en radians dans la boucle, en degrés dans les
-- segments) :
--   - une colonne tous les `spacing` studs d'arc le long de l'anneau de falaise (rayon moyen) ;
--   - chaque colonne est empilée en trois strates (du pied au dessus), dont les bornes sont décalées
--     de quelques studs par colonne pour éviter une grille trop régulière ;
--   - chaque strate est posée à la hauteur de sa mi-hauteur sur la pente, avec une saillie vers
--     l'extérieur : la face extérieure reste verticale et dépasse la roche voxel ;
--   - les colonnes proches des rampes et devant les bouches de grottes sont omises en entier, pour
--     laisser les rampes libres et les ouvertures dégagées ;
--   - la densité (`quality`) élargit l'espacement des colonnes, et `maxParts` borne le nombre de blocs.

local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Vec = { x: number, y: number, z: number }

-- Segment = un bloc de roche. Les tailles suivent la convention de CliffLedges : x tangentiel, y en
-- hauteur, z radial (face extérieure du côté de +z local). `yaw` = atan2(z, x) en degrés.
export type Segment = {
	cx: number,
	cy: number,
	cz: number,
	size: Vec,
	yaw: number, -- degrés, direction radiale (comme CliffLedges.rot)
	tilt: number, -- degrés, basculement autour de l'axe tangentiel
	kind: string, -- "dalle", "pilier", "surplomb" ou "eboulis"
	tone: number, -- 0 (roche sombre) à 1 (roche claire)
	band: number, -- 1 au pied, 3 au dessus
	column: number, -- index de la colonne
	x0: number,
	z0: number,
	x1: number,
	z1: number, -- boîte horizontale, pour le tri par case
}

export type Plan = {
	segments: { Segment },
	cells: { [string]: { Segment } },
	quality: number,
	maxParts: number,
}

export type Options = { quality: number?, maxParts: number? }

local CliffWall = {}

local BANDS = 3
local BURIED = 4 -- la première strate descend 4 studs sous le pied : pas de jour au raccord
local BASE_SPACING = 120 -- espacement des colonnes à pleine densité (studs d'arc)
local DEFAULT_MAX_PARTS = 900 -- plateau entier, à pleine densité
local MIN_QUALITY, MAX_QUALITY = 0.25, 1
local RAMP_MARGIN = 24 -- dégagement autour du bord d'une rampe, au-delà de sa demi-largeur
-- Une bouche sort de la falaise vers footRadius - MOUTH_OUT_INSET (comme CavePlan.MOUTH_OUT_RADIUS).
local MOUTH_OUT_INSET = 35
local MOUTH_RADIUS = 16 -- demi-largeur de la bouche creusée (CavePlan)
local ENTRANCE_HALF = MOUTH_RADIUS + 24 -- ouverture libre autour de l'axe de chaque bouche
local CELL = 128 -- taille des cases, comme CavePlan et le terrain
local JITTER_BOUNDARY = 5 -- décalage maximal des frontières de strates, studs
local MAX_SPACING_STEPS = 200 -- garde-fou de la boucle d'espacement

-- Saillie et profondeur radiales des strates, par type. Les valeurs font une face verticale marquée,
-- plus ou moins débordante.
local PROFILE = {
	dalle = { protrude = { 3, 9 }, depth = { 12, 10 }, tilt = 3, widthScale = 1 },
	eboulis = { protrude = { 2, 4 }, depth = { 8, 4 }, tilt = 8, widthScale = 1 },
	surplomb = { protrude = { 14, 8 }, depth = { 14, 6 }, tilt = 3, widthScale = 1 },
	pilier = { protrude = { 3, 6 }, depth = { 14, 8 }, tilt = 2, widthScale = 0.45 },
}

local function clamp01(v: number): number
	return math.clamp(v, 0, 1)
end

local function clampQuality(q: number?): number
	return math.clamp(q or 1, MIN_QUALITY, MAX_QUALITY)
end

-- Distance d'un point (px, pz) au segment (ax, az)-(bx, bz), dans le plan horizontal.
local function segmentDistance(
	px: number,
	pz: number,
	ax: number,
	az: number,
	bx: number,
	bz: number
): number
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then clamp01(((px - ax) * dx + (pz - az) * dz) / len2) else 0
	local ex, ez = ax + dx * t - px, az + dz * t - pz
	return math.sqrt(ex * ex + ez * ez)
end

-- Rayon de la falaise à la hauteur y, par bissection sur PlateauData.cliffHeight (décroissante en r).
-- Hors de la plage [footY, topY], renvoie le bord correspondant.
function CliffWall.radiusAtHeight(plateauData: any, y: number): number
	local lo, hi = plateauData.topRadius, plateauData.footRadius
	if y >= plateauData.topY then
		return lo
	end
	if y <= plateauData.footY then
		return hi
	end
	for _ = 1, 40 do
		local mid = (lo + hi) / 2
		if plateauData.cliffHeight(mid) > y then
			lo = mid
		else
			hi = mid
		end
	end
	return (lo + hi) / 2
end

-- Vrai si le point (px, pz) est à moins de `limit` d'une rampe (polyline de chaque rampe).
local function nearRamp(plateauData: any, px: number, pz: number, extra: number): boolean
	for _, ramp in plateauData.ramps do
		local pts = ramp.points
		local limit = ramp.width / 2 + RAMP_MARGIN + extra
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			if segmentDistance(px, pz, a[1], a[2], b[1], b[2]) < limit then
				return true
			end
		end
	end
	return false
end

-- Vrai si le point (px, pz) est devant une bouche : à moins de ENTRANCE_HALF + extra de son axe.
local function nearEntrance(plateauData: any, px: number, pz: number, extra: number): boolean
	local outR = plateauData.footRadius - MOUTH_OUT_INSET
	for _, entrance in plateauData.caves.entrances do
		local rad = math.rad(entrance.facing)
		local ox, oz = math.cos(rad) * outR, math.sin(rad) * outR
		if segmentDistance(px, pz, entrance.x, entrance.z, ox, oz) < ENTRANCE_HALF + extra then
			return true
		end
	end
	return false
end

-- Une colonne est omise en entier si l'un de ses points (pied, milieu, dessus) tombe sur une rampe
-- ou devant une bouche : toutes ses strates restent ainsi cohérentes (pas de trou partiel).
local function columnBlocked(plateauData: any, ux: number, uz: number, halfWidth: number): boolean
	local radii = {
		plateauData.topRadius,
		(plateauData.topRadius + plateauData.footRadius) / 2,
		plateauData.footRadius + 30,
	}
	for _, r in radii do
		local px, pz = r * ux, r * uz
		if
			nearRamp(plateauData, px, pz, halfWidth) or nearEntrance(plateauData, px, pz, halfWidth)
		then
			return true
		end
	end
	return false
end

-- Bornes des trois strates d'une colonne : frontières fixes au tiers de la hauteur, décalées de
-- quelques studs par la graine de la colonne. Elles se touchent : la couverture est continue.
local function bandBounds(plateauData: any, rng: () -> number): { number }
	local floorY = plateauData.footY - BURIED
	local span = plateauData.topY - floorY
	local b1 = floorY + span / BANDS + JITTER_BOUNDARY * (2 * rng() - 1)
	local b2 = floorY + 2 * span / BANDS + JITTER_BOUNDARY * (2 * rng() - 1)
	return { floorY, b1, b2, plateauData.topY }
end

-- Choisit le type d'une strate selon son rang (pied, milieu, dessus) et un tirage.
local function pickKind(band: number, u: number): string
	if band == 1 then
		return if u < 0.3 then "eboulis" else "dalle"
	elseif band == 2 then
		return if u < 0.25 then "surplomb" else "dalle"
	end
	return if u < 0.3 then "pilier" else "dalle"
end

-- Construit les blocs pour un espacement donné. Renvoie la liste brute (sans plafond).
local function build(plateauData: any, seed: string, spacing: number): { Segment }
	local out: { Segment } = {}
	local ringR = (plateauData.topRadius + plateauData.footRadius) / 2
	local count = math.max(1, math.floor(2 * math.pi * ringR / spacing))
	local step = 2 * math.pi / count
	for k = 0, count - 1 do
		local rng = Seeded.new(`{seed}:paroi:{k}`)
		local angle = (k + 0.2 * (rng() - 0.5)) * step
		local ux, uz = math.cos(angle), math.sin(angle)
		local width = ringR * step * (1.08 + 0.1 * rng()) -- recouvrement léger entre colonnes voisines
		if not columnBlocked(plateauData, ux, uz, width / 2) then
			local bounds = bandBounds(plateauData, rng)
			for band = 1, BANDS do
				local yb, yt = bounds[band], bounds[band + 1]
				local kind = pickKind(band, rng())
				local profile = PROFILE[kind]
				local protrude = profile.protrude[1] + profile.protrude[2] * rng()
				local depth = profile.depth[1] + profile.depth[2] * rng()
				local tone = 0.2 + 0.6 * rng()
				local tilt = profile.tilt * (2 * rng() - 1)
				-- La strate est posée sur la pente à sa mi-hauteur, saillie vers l'extérieur ; la face
				-- intérieure ne rentre jamais sur le dessus du plateau (r < topRadius).
				local surface = CliffWall.radiusAtHeight(plateauData, (yb + yt) / 2)
				local outer = surface + protrude
				local inner = math.max(plateauData.topRadius, outer - depth)
				outer = inner + depth
				local radial = (inner + outer) / 2
				local sizeX = width * profile.widthScale
				local hw = sizeX / 2
				local reach = math.sqrt(hw * hw + (depth / 2) * (depth / 2))
				table.insert(out, {
					cx = radial * ux,
					cy = (yb + yt) / 2,
					cz = radial * uz,
					size = { x = sizeX, y = yt - yb, z = depth },
					yaw = math.deg(angle),
					tilt = tilt,
					kind = kind,
					tone = tone,
					band = band,
					column = k,
					x0 = radial * ux - reach,
					z0 = radial * uz - reach,
					x1 = radial * ux + reach,
					z1 = radial * uz + reach,
				})
			end
		end
	end
	return out
end

-- Répartit les segments dans des cases de CELL studs, comme CavePlan.
local function index(segments: { Segment }): { [string]: { Segment } }
	local cells: { [string]: { Segment } } = {}
	for _, seg in segments do
		for i = math.floor(seg.x0 / CELL), math.floor(seg.x1 / CELL) do
			for k = math.floor(seg.z0 / CELL), math.floor(seg.z1 / CELL) do
				local key = `{i}:{k}`
				local list = cells[key]
				if list == nil then
					list = {}
					cells[key] = list
				end
				table.insert(list, seg)
			end
		end
	end
	return cells
end

local cache: { key: string, plan: Plan }? = nil

-- Plan des parois. `plateauData` suit le format de PlateauData (geometrie, rampes, bouches).
-- `seed` : texte ou nombre, même résultat pour une même graine. `options.quality` (0,25 à 1) règle la
-- densité ; `options.maxParts` plafonne le nombre de blocs (défaut 900 pour le plateau entier).
-- Si l'espacement de base dépasse le plafond, l'espacement grandit jusqu'à tenir dans la limite.
function CliffWall.plan(plateauData: any, seed: any, options: Options?): Plan
	local quality = clampQuality(options and options.quality)
	local maxParts = math.max(0, math.floor(options and options.maxParts or DEFAULT_MAX_PARTS))
	local key = `{tostring(seed)}|{quality}|{maxParts}|{plateauData.topRadius}`
	if cache and cache.key == key then
		return cache.plan
	end
	local spacing = BASE_SPACING / quality
	local segments = build(plateauData, tostring(seed), spacing)
	local steps = 0
	while #segments > maxParts and steps < MAX_SPACING_STEPS do
		spacing *= 1.05
		segments = build(plateauData, tostring(seed), spacing)
		steps += 1
	end
	-- Dernier recours (plafond très bas) : on garde les premiers blocs, dans l'ordre déterministe.
	while #segments > maxParts do
		table.remove(segments)
	end
	local plan: Plan = {
		segments = segments,
		cells = index(segments),
		quality = quality,
		maxParts = maxParts,
	}
	cache = { key = key, plan = plan }
	return plan
end

-- Blocs dont la boîte horizontale touche la boîte donnée (bords compris), sans doublon.
-- Même principe que CavePlan.chunkPrimitives : on ne lit que les cases touchées.
function CliffWall.chunkSegments(
	plan: Plan,
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number
): { Segment }
	local seen: { [Segment]: boolean } = {}
	local found: { Segment } = {}
	for i = math.floor(minX / CELL), math.floor(maxX / CELL) do
		for k = math.floor(minZ / CELL), math.floor(maxZ / CELL) do
			local list = plan.cells[`{i}:{k}`]
			if list then
				for _, seg in list do
					if
						not seen[seg]
						and seg.x1 >= minX
						and seg.x0 <= maxX
						and seg.z1 >= minZ
						and seg.z0 <= maxZ
					then
						seen[seg] = true
						table.insert(found, seg)
					end
				end
			end
		end
	end
	return found
end

return CliffWall
