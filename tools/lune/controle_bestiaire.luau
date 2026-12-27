-- Relit art/export/bestiaire/studio/*.lua et contrôle chaque monstre avec les règles du jeu (Vfx, Styles).
-- lune run tools/lune/controle_bestiaire.luau
local Couleurs = require("../../art/export/bestiaire/studio/couleurs_bestiaire")
local Effets = require("../../art/export/bestiaire/studio/effets_bestiaire")
local Rigs = require("../../art/export/bestiaire/studio/rigs_bestiaire")
local StylesB = require("../../art/export/bestiaire/studio/styles_bestiaire")
local Styles = require("../../src/shared/logic/monstres/Styles")
local Vfx = require("../../src/shared/logic/Vfx")

local fautes, monstres, effets = 0, 0, 0
local function faute(id: string, texte: string)
	fautes += 1
	print(`  {id} : {texte}`)
end
for id, rig in Rigs :: any do
	monstres += 1
	local vus = { Racine = true }
	for _, os in rig.squelette do
		if not vus[os[2]] then
			faute(id, `parent {os[2]} absent avant {os[1]}`)
		end
		vus[os[1]] = true
	end
	for art, roles in rig.parties do
		if not vus[art] or not rig.pivots[art] then
			faute(id, `articulation {art} inconnue`)
		end
		for role in roles do
			if not (Couleurs :: any)[id][role] then
				faute(id, `couleur de {role} absente`)
			end
		end
	end
	local style = (StylesB :: any)[id]
	if not table.find(Styles.GESTES, style.m1) or not table.find(Styles.ALLURES, style.allure) then
		faute(id, "style inconnu")
	end
end
for id, effet in Effets :: any do
	effets += 1
	local erreurs = Vfx.validate(effet, string.sub(id, 1, 5) == "aura_")
	if #erreurs > 0 then
		faute(id, table.concat(erreurs, ", "))
	end
end
print(`{monstres} monstres, {effets} effets, {fautes} faute(s)`)
