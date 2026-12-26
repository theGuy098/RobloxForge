--!strict
-- Ambiance du Val d'Aube : niveaux voulus de chaque couche selon le lieu, l'heure, l'eau et le vent.
-- Logique pure (aucun appel Roblox). Appliquée par AudioBaladeController.

local Data = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("AudioAmbianceData")
		else "../data/AudioAmbianceData"
)

export type Context = {
	night: boolean,
	x: number,
	z: number,
	-- Distance à l'eau la plus proche (studs) ; nil s'il n'y en a pas.
	water: number?,
	-- Vent visible (Wind.calm, 0,3 à 1) et rafale (Wind.gust, 0 à 1).
	calm: number,
	gust: number,
	-- Sous un toit ou dans une cave : le vent se tait.
	indoors: boolean?,
}

local AudioAmbiance = {}

local function clamp01(v: number): number
	return math.max(0, math.min(1, v))
end

-- Poids d'un lieu : 1 dans le rayon, décroissance linéaire jusqu'à radius + fade.
function AudioAmbiance.placeWeight(
	place: { x: number, z: number, radius: number, fade: number },
	x: number,
	z: number
): number
	local d = math.sqrt((x - place.x) ^ 2 + (z - place.z) ^ 2)
	if d <= place.radius then
		return 1
	end
	if place.fade <= 0 then
		return 0
	end
	return clamp01(1 - (d - place.radius) / place.fade)
end

function AudioAmbiance.isNight(clock: number): boolean
	return clock < 6 or clock >= 19
end

-- Force du vent entendu : base + calme + rafale, de 0 à 1.
function AudioAmbiance.windLevel(calm: number, gust: number): number
	local w = Data.wind
	return clamp01(w.base + w.calm * clamp01((calm - 0.3) / 0.7) + w.gust * clamp01(gust))
end

-- Niveaux voulus (0 à 1) de chaque couche, avant famille et budget.
function AudioAmbiance.targets(c: Context): { [string]: number }
	local village = AudioAmbiance.placeWeight(Data.places.village, c.x, c.z)
	local forge = AudioAmbiance.placeWeight(Data.places.forge, c.x, c.z)
	local colosse = AudioAmbiance.placeWeight(Data.places.colosse, c.x, c.z)
	local wind = AudioAmbiance.windLevel(c.calm, c.gust)
	if c.indoors then
		wind *= 0.2
	end
	local open = 1 - village * 0.6
	local water = 0
	local near = 0
	if c.water ~= nil then
		local w = Data.water
		water = clamp01(1 - (c.water - w.near) / (w.far - w.near))
		near = clamp01(1 - (c.water - w.near) / (w.mid - w.near))
	end
	local night = if c.night then 1 else 0
	return {
		-- Herbe en plaine et le jour ; feuilles dès qu'on s'approche du village (haies, vergers) et la nuit.
		vent_herbe = wind * open * (1 - 0.35 * night),
		vent_feuilles = wind * (0.35 + 0.65 * village) * 0.8,
		riviere_loin = water * (1 - near),
		riviere_pres = near,
		forge = forge * (1 - night * 0.5),
		feu = 0,
		-- Grillons la nuit, plus bas dans le village (lumières, gens).
		grillons = night * (1 - village * 0.55) * (1 - colosse * 0.8),
		colosse = colosse,
	}
end

-- Dans chaque famille, la somme des poids ne dépasse pas 1 (fondu égal, jamais deux couches pleines).
function AudioAmbiance.normalize(levels: { [string]: number }): { [string]: number }
	local sums: { [string]: number } = {}
	for name, level in levels do
		local layer = Data.layers[name]
		if layer then
			sums[layer.family] = (sums[layer.family] or 0) + level
		end
	end
	local out: { [string]: number } = {}
	for name, level in levels do
		local layer = Data.layers[name]
		local sum = if layer then sums[layer.family] else 0
		out[name] = if sum > 1 then level / sum else level
	end
	return out
end

-- Garde au plus `max` couches audibles ; les plus faibles pondérées par leur priorité sont coupées.
function AudioAmbiance.budget(levels: { [string]: number }, max: number): { [string]: number }
	local audible: { string } = {}
	for name, level in levels do
		if level > 0.02 then
			table.insert(audible, name)
		end
	end
	table.sort(audible, function(a, b)
		local sa = levels[a] / Data.layers[a].priority
		local sb = levels[b] / Data.layers[b].priority
		if sa == sb then
			return a < b
		end
		return sa > sb
	end)
	local out: { [string]: number } = {}
	for index, name in audible do
		if index <= max then
			out[name] = levels[name]
		end
	end
	return out
end

-- Tout en un : niveaux finaux d'un contexte, pour une plateforme.
function AudioAmbiance.levels(c: Context, mobile: boolean): { [string]: number }
	local max = if mobile then Data.maxLoops.mobile else Data.maxLoops.pc
	return AudioAmbiance.budget(AudioAmbiance.normalize(AudioAmbiance.targets(c)), max)
end

-- Avance d'un pas de fondu.
function AudioAmbiance.fade(current: number, target: number, dt: number): number
	local step = dt / math.max(Data.fadeSeconds, 0.01)
	if current < target then
		return math.min(target, current + step)
	end
	return math.max(target, current - step)
end

-- Fichier de cloche selon la distance, nil au-delà de la portée.
function AudioAmbiance.bellFile(distance: number): string?
	if distance > Data.bell.maxDistance then
		return nil
	end
	return if distance > Data.bell.farFrom then "amb_cloche_b" else "amb_cloche_a"
end

-- Heure de sonnerie franchie entre deux horloges (0 à 24), nil sinon. Gère le passage de minuit.
function AudioAmbiance.bellHour(previous: number, now: number): number?
	for _, hour in Data.bellHours do
		local crossed = if now >= previous
			then previous < hour and now >= hour
			else (previous < hour or now >= hour)
		if crossed and math.abs(((now - previous + 12) % 24) - 12) < 1 then
			return hour
		end
	end
	return nil
end

return AudioAmbiance
