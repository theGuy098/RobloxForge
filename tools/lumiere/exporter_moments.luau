--!nocheck
-- Exporte les valeurs finales du cycle (DayNight + LightingRig) à quelques heures, en Luau compact à coller dans Studio.
-- Usage : lune run tools/lumiere/exporter_moments.luau 6 12 16.6 17.8 18.6 0f   (« f » : dans un sous-bois)
local process = require("@lune/process")
local DayNight = require("../../src/shared/logic/DayNight")
local LightingRig = require("../../src/shared/logic/LightingRig")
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
}
local function texte(v)
	if type(v) == "table" then
		return string.format("{%d,%d,%d}", v[1] + 0.5, v[2] + 0.5, v[3] + 0.5)
	end
	return string.format("%.4g", v)
end
for _, arg in process.args do
	local heure = tonumber((string.gsub(arg, "f", ""))) :: number
	local light = DayNight.lighting(heure)
	local goals = LightingRig.goals(light, {
		tier = tier,
		forest = if string.find(arg, "f") then 1 else 0,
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
