--!strict
-- Quels repères de service poser (data/ServicesVilleData) : ceux des drapeaux allumés, sans doubler le décor.
-- Logique pure.

export type Repere = {
	sorte: string,
	tag: string,
	nom: string,
	ville: string?,
	x: number,
	y: number,
	z: number,
}
export type Existant = { nom: string, x: number, z: number }

local ServicesVille = {}

local function trie(map: { [string]: any }): { string }
	local cles = {}
	for cle in map do
		table.insert(cles, cle)
	end
	table.sort(cles)
	return cles
end

function ServicesVille.reperes(data: any, drapeaux: { [string]: boolean }): { Repere }
	local liste: { Repere } = {}
	local function ajouter(sorte: string, point: { number }, ville: string?, nom: string?)
		local def = data.sortes[sorte]
		if drapeaux[def.drapeau] then
			table.insert(liste, {
				sorte = sorte,
				tag = def.tag,
				nom = nom or def.tag,
				ville = ville,
				x = point[1],
				y = point[2],
				z = point[3],
			})
		end
	end
	for _, ville in trie(data.villes) do
		for _, sorte in { "coffre", "passeur", "poste" } do
			ajouter(sorte, data.villes[ville][sorte], ville)
		end
	end
	ajouter("tableau", data.tour.tableau)
	ajouter("guichet", data.tour.guichet)
	ajouter("guichet", data.tour.relais)
	for _, nom in trie(data.cellules) do
		ajouter("cellule", data.cellules[nom], nil, nom)
	end
	ajouter("sortie", data.sortie)
	return liste
end

-- Vrai si une pièce portant déjà l'étiquette sert le même endroit. Une cellule se reconnaît à son nom.
function ServicesVille.dejaPose(data: any, repere: Repere, existants: { Existant }): boolean
	for _, autre in existants do
		if repere.sorte == "cellule" then
			if autre.nom == repere.nom then
				return true
			end
		elseif (autre.x - repere.x) ^ 2 + (autre.z - repere.z) ^ 2 <= data.porteeDejaPose ^ 2 then
			return true
		end
	end
	return false
end

return ServicesVille
