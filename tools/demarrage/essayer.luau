--!nocheck
-- Essai du démarrage sans Studio : lune run tools/demarrage/essayer [balade|val_daube|tranche]
local process = require("@lune/process")
local Essai = require("./essai")

local total = 0
for _, profil in if process.args[1] then { process.args[1] } else { "balade", "val_daube", "tranche" } do
	local resultat = Essai.lance(profil)
	local charges = 0
	for _ in resultat.charges do
		charges += 1
	end
	print(
		`== {profil} : {#resultat.liste} modules envoyés, {charges} chargés, {#resultat.problemes} problème(s)`
	)
	for _, ligne in resultat.problemes do
		print("   " .. ligne)
	end
	total += #resultat.problemes
end
if total > 0 then
	process.exit(1)
end
