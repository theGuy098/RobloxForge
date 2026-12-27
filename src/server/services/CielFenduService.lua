--!strict
-- Ciel de chaque joueur : fendu ou non, et branches refermées. Deux attributs du joueur, lus par CielFenduController.
-- La correspondance entre un chapitre et sa branche reste ici : elle ne part jamais chez le joueur.

local Players = game:GetService("Players")

local CielFenduService = {}

-- Chapitre terminé -> branches (numéros de CielFenduTrace, ordre de docs/refonte/donnees/carte_orrevane.json).
local BRANCHES: { [number]: { number } } = {
	[1] = { 5 },
	[2] = { 1 },
	[3] = { 4 },
	[4] = { 2 },
	[5] = { 3 },
	[7] = { 6, 7 },
	[8] = { 8 },
}

-- `seen` : le joueur a vécu la nuit où le ciel s'est fendu.
function CielFenduService.setSeen(player: Player, seen: boolean)
	if player.Parent == Players then
		player:SetAttribute("CielFendu", seen)
	end
end

-- À appeler au chargement du profil et à chaque fin de chapitre. `chapters` : { [numéro] = vrai si terminé }.
function CielFenduService.setChapters(player: Player, chapters: { [number]: boolean })
	local closed: { number } = {}
	for chapter, branches in BRANCHES do
		if chapters[chapter] == true then
			for _, branch in branches do
				table.insert(closed, branch)
			end
		end
	end
	table.sort(closed)
	if player.Parent == Players then
		player:SetAttribute("CielBranches", table.concat(closed, ","))
	end
end

return CielFenduService
