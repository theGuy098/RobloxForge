--!nocheck
-- Exporte les valeurs finales du cycle (DayNight + LightingRig) à quelques heures, en Luau compact à coller dans Studio.
-- Usage : lune run tools/lumiere/exporter_moments.luau 6 12 16.6 17.8 18.6 0f   (« f » : dans un sous-bois)
-- Ambiances : 12@mer_de_sable, 16.6@couronne_blanche+neige, 0@auberge (régions, météo, « apres_pluie », intérieurs)
local process = require("@lune/process")
local DayNight = require("../../src/shared/logic/DayNight")
local LightingRig = require("../../src/shared/logic/LightingRig")
local LightingMoodsData = require("../../src/shared/data/LightingMoodsData")
local Weather = require("../../src/shared/logic/Weather")
local QualityPresets = require("../../src/shared/data/QualityPresets")
local tier = LightingRig.tierOf(QualityPresets.byId.haut)
local GROUPES = {
	{ "L", "lighting" },
	{ "A", "atmosphere" },
	{ "G", "grade" },
	{ "B", "bloom" },
	{ "R", "rays" },
	{ "N", "clouds" },
	{ "E", "water" },
	{ "S", "sky" },
}
local function texte(v)
	if type(v) == "table" then
		return string.format("{%d,%d,%d}", v[1] + 0.5, v[2] + 0.5, v[3] + 0.5)
	end
	return string.format("%.4g", v)
end
for _, arg in process.args do
	local moment, suite = string.match(arg, "^([%d%.]+f?)@?(.*)$")
	local heure = tonumber((string.gsub(moment, "f", ""))) :: number
	local moods, visibility = {}, 1
	for nom in string.gmatch(suite, "[%w_]+") do
		local mood = if nom == "apres_pluie"
			then LightingMoodsData.afterRain
			else LightingMoodsData.regions[nom]
				or LightingMoodsData.weather[nom]
				or LightingMoodsData.interiors[nom]
		if mood == nil then
			error("ambiance inconnue : " .. nom)
		end
		table.insert(moods, { mood = mood, weight = 1 })
		if LightingMoodsData.weather[nom] then
			visibility = Weather.effects(nom, 1).visibility
		end
	end
	local light = DayNight.lighting(heure)
	local goals = LightingRig.goals(light, {
		tier = tier,
		forest = if string.find(moment, "f") then 1 else 0,
		moods = moods,
		visibility = visibility,
	})
	goals.lighting.ClockTime = light.sunClock
	goals.lighting.FogColor, goals.lighting.FogEnd = nil, nil
	local parts = {}
	for _, g in GROUPES do
		local champs = {}
		for k, v in goals[g[2]] do
			table.insert(champs, k .. "=" .. texte(v))
		end
		table.sort(champs)
		table.insert(parts, g[1] .. "={" .. table.concat(champs, ",") .. "}")
	end
	print('["' .. arg .. '"]={' .. table.concat(parts, ",") .. "},")
end
