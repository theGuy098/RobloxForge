-- Expérience des métiers face à la chasse. Aucun hasard.   Usage : lune run simulations/experience_metiers
local Data = require("../src/shared/data/ExperienceMetiersData")
local Progression = require("../src/shared/logic/Progression")
local ProgressionData = require("../src/shared/data/ProgressionData")

local progression = Progression.new(ProgressionData.xp)
-- Gestes par heure d'un joueur appliqué (params.json : matériaux, commandes, lieux, blessés).
local CADENCE = { forge = 25, commerce = 24, exploration = 5, soins = 40 }

print(
	"source      | min/geste | par jour | minutes de chasse par jour | heures de jeu pour le plein"
)
local total, heures = 0, 0
for _, nom in { "forge", "commerce", "exploration", "soins" } do
	local s = Data.sources[nom]
	local minutes = s.minutes * s.parJour
	local h = s.parJour / CADENCE[nom]
	total += minutes
	heures += h
	print(
		string.format("%-11s | %9.2f | %8d | %26.1f | %.2f", nom, s.minutes, s.parJour, minutes, h)
	)
end
print(string.format("total       |           |          | %26.1f | %.2f", total, heures))
for _, niveau in { 10, 30, 60, 100, 150 } do
	local xp = total * progression.xpPerMinute(niveau)
	print(
		string.format(
			"niveau %3d : %.0f expérience au maximum par jour = %.2f niveau ; 2 h de chasse = %.2f niveau",
			niveau,
			xp,
			xp / progression.xpRequired(niveau),
			120 * progression.xpPerMinute(niveau) / progression.xpRequired(niveau)
		)
	)
end
