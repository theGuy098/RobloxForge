-- Recopie art/export/montures/<id>/rig.json dans src/shared/data/montures/RigsMontures.lua (squelette, assise,
-- boîtes de la monture de remplacement). À relancer si un modèle change :  lune run tools/montures/generer_rigs
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local DOSSIER = "art/export/montures"
local lignes = {
	"--!strict",
	"-- Squelettes des montures modélisées. Fichier produit par tools/montures/generer_rigs.luau : ne pas le retoucher.",
	"-- Repère du jeu : X droite, Y haut, avant -Z, studs, Racine au sol. `c0` : Motor6D depuis le parent (C1 identité).",
	"",
	"export type Articulation = { nom: string, parent: string?, c0: { number } }",
	"export type Boite = { art: string, centre: { number }, taille: { number } }",
	"-- `harnais` : dessus de l'étrier et anneau du mors, côté droit ; absent des modèles plus anciens.",
	"export type Harnais = { etrier: { number }, mors: { number } }",
	"export type Rig = { hauteur: number, assise: { number }, harnais: Harnais?, articulations: { Articulation }, boites: { Boite } }",
	"",
	"local Rigs: { [string]: Rig } = {}",
	"",
}
local function v(t: { number }): string
	return string.format("{ %g, %g, %g }", t[1], t[2], t[3])
end
local ids = fs.readDir(DOSSIER)
table.sort(ids)
for _, id in ids do
	local chemin = `{DOSSIER}/{id}/rig.json`
	if fs.isFile(chemin) then
		local rig = serde.decode("json", fs.readFile(chemin))
		table.insert(lignes, `Rigs.{id} = \{`)
		table.insert(lignes, string.format("\thauteur = %g,", rig.hauteur))
		table.insert(lignes, `\tassise = {v(rig.cavalier.assise)},`)
		if rig.harnais then
			local etrier = rig.harnais.pied or rig.harnais.etrier -- dessus de l'étrier
			table.insert(
				lignes,
				`\tharnais = \{ etrier = {v(etrier)}, mors = {v(rig.harnais.mors)} },`
			)
		end
		table.insert(lignes, "\tarticulations = {")
		for _, a in rig.articulations do
			local parent = if type(a.parent) == "string" then `"{a.parent}"` else "nil"
			table.insert(lignes, `\t\t\{ nom = "{a.nom}", parent = {parent}, c0 = {v(a.c0)} },`)
		end
		table.insert(lignes, "\t},")
		table.insert(lignes, "\tboites = {")
		for _, p in rig.pieces do
			table.insert(
				lignes,
				`\t\t\{ art = "{p.articulation}", centre = {v(p.centre)}, taille = {v(p.taille)} },`
			)
		end
		table.insert(lignes, "\t},")
		table.insert(lignes, "}")
		table.insert(lignes, "")
	end
end
table.insert(lignes, "return Rigs")
table.insert(lignes, "")
fs.writeFile("src/shared/data/montures/RigsMontures.lua", table.concat(lignes, "\n"))
