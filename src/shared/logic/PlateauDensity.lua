--!strict
-- Densité de végétation sur le dessus du plateau, par secteur (PlateauData.sectors). Logique pure :
-- VegetationController l'interroge pour chaque case. Hors du dessus, ou dans la capitale, rien n'est
-- changé : le pilote renvoie nil et la végétation de base s'applique.
--   foret_dense  : arbres 3 fois plus probables (plafonnés), plus grands, sous-bois, bûches, champignons
--   foret_claire : 35 % des arbres de base, clairières sans arbres et fleurs
--   prairie      : arbres rares, touffes hautes, fleurs, rochers
--   champs       : pas d'arbres, fleurs et touffes

local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)

export type Rule = {
	kind: string,
	treeChance: number, -- probabilité d'un arbre par case (base : 0,55 ou 0,4 près du départ)
	scale: number, -- taille relative des arbres
	undergrowth: boolean, -- buissons supplémentaires
	clearing: boolean, -- clairière : pas d'arbres, plus de fleurs
	tufts: number, -- touffes d'herbe par case
	flowers: number, -- fleurs par case
	logs: boolean, -- bûches au sol
	boulders: boolean, -- rochers
	mushrooms: boolean, -- champignons
}

local PlateauDensity = {}

local CLEARING_SCALE = 260 -- taille des clairières (studs)

-- Clairière : zone où le bruit dépasse un seuil. Déterministe.
function PlateauDensity.isClearing(x: number, z: number): boolean
	return math.noise(x / CLEARING_SCALE + 11.3, z / CLEARING_SCALE - 4.7, 0.5) > 0.24
end

-- Règle de la case qui contient (x, z), ou nil hors du dessus / dans la capitale.
-- `base` : probabilité d'arbre de base de la case (voir VegetationController).
function PlateauDensity.at(x: number, z: number, base: number): Rule?
	if not PlateauData.contains(x, z) then
		return nil
	end
	local sector = PlateauData.sectorAt(x, z)
	if sector == nil or sector.id == "capitale" then
		return nil
	end
	local kind: string = sector.kind
	if kind == "foret_dense" then
		return {
			kind = kind :: string,
			treeChance = math.min(0.95, base * 3),
			scale = 1.3,
			undergrowth = true,
			clearing = false,
			tufts = 2,
			flowers = 1,
			logs = true,
			boulders = false,
			mushrooms = true,
		}
	elseif kind == "foret_claire" then
		local clearing = PlateauDensity.isClearing(x, z)
		return {
			kind = kind :: string,
			treeChance = if clearing then 0 else base * 0.35,
			scale = 1,
			undergrowth = false,
			clearing = clearing,
			tufts = 2,
			flowers = if clearing then 6 else 2,
			logs = false,
			boulders = false,
			mushrooms = false,
		}
	elseif kind == "prairie" then
		return {
			kind = kind :: string,
			treeChance = base * 0.2,
			scale = 0.9,
			undergrowth = false,
			clearing = false,
			tufts = 5,
			flowers = 2,
			logs = false,
			boulders = true,
			mushrooms = false,
		}
	end
	-- champs
	return {
		kind = kind,
		treeChance = 0,
		scale = 1,
		undergrowth = false,
		clearing = false,
		tufts = 3,
		flowers = 2,
		logs = false,
		boulders = false,
		mushrooms = false,
	}
end

return PlateauDensity
