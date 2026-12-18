--!nocheck
-- Vérifie la cohérence FR/EN des tables de textes : clés manquantes, clés en trop, spécificateurs
-- de format différents. Lancer depuis la racine du dépôt :  lune run tools/lune/verifier_traductions
-- Code de sortie 1 s'il reste au moins un écart.

local fs = require("@lune/fs")
local process = require("@lune/process")
local Locale = require("../../src/shared/logic/Locale")
local StringsEn = require("../../src/shared/data/StringsEn")
local MarketStringsEn = require("../../src/shared/data/MarketStringsEn")

-- Chaque paire : le fichier français (relu comme texte, car il n'expose que Strings.get) et sa table anglaise.
local paires = {
	{ nom = "Strings", fichierFr = "src/shared/data/Strings.lua", en = StringsEn },
	{
		nom = "MarketStrings",
		fichierFr = "src/shared/data/MarketStrings.lua",
		en = MarketStringsEn,
	},
}

local function compterCles(textes: { [string]: string }): number
	local count = 0
	for _ in textes do
		count += 1
	end
	return count
end

local total = 0
for _, paire in paires do
	local frTable = Locale.parseTable(fs.readFile(paire.fichierFr))
	local rapport = Locale.verify(frTable, paire.en)
	local ecarts = Locale.countEcarts(rapport)
	total += ecarts

	print(
		string.format(
			"%-14s %d clés FR, %d clés EN, %d écart(s)",
			paire.nom,
			compterCles(frTable),
			compterCles(paire.en),
			ecarts
		)
	)
	for _, cle in rapport.missing do
		print("  manquante dans EN : " .. cle)
	end
	for _, cle in rapport.extra do
		print("  en trop dans EN   : " .. cle)
	end
	for _, cle in rapport.formatMismatch do
		print("  format différent  : " .. cle)
	end
end

-- Les exceptions de format ne sont pas des écarts, mais elles sont rappelées pour ne pas les oublier.
local exceptions = {}
for cle in Locale.FORMAT_EXCEPTIONS do
	table.insert(exceptions, cle)
end
table.sort(exceptions)
for _, cle in exceptions do
	print("exception de format connue : " .. cle)
end

if total > 0 then
	print(string.format("%d écart(s) à corriger.", total))
	process.exit(1)
end
print("Aucun écart : traductions complètes et cohérentes.")
