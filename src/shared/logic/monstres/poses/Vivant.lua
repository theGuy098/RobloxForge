--!strict
-- Poses « vivantes » (drapeau animMonstres, éteint) : aiguillage par famille. Une animation qu'aucun module vivant ne
-- refait rend nil, et Poses garde alors le module d'origine.

local Types = require("../../../data/monstres/types")
local VivantAutres = require("./VivantAutres")
local VivantBipede = require("./VivantBipede")
local VivantQuadrupede = require("./VivantQuadrupede")

type Pose = Types.Pose
type Echelle = Types.Echelle

local Vivant = {}

local BIPEDES: { [string]: boolean } = { Bipede = true, BipedeBestial = true, Massif = true }
-- Familles dont le M1 suit Outils.coup : le coup tombe exactement à la fin de la préparation du serveur.
local COUP_JUSTE: { [string]: boolean } = {
	Volant = true,
	Quadrupede = true,
	Bipede = true,
	BipedeBestial = true,
	Massif = true,
	Serpentiforme = true,
}

function Vivant.sample(morphotype: string, anim: string, t: number, params: any): (Pose?, Echelle?)
	if morphotype == "Quadrupede" then
		return VivantQuadrupede.sample(anim, t, params)
	elseif BIPEDES[morphotype] then
		return VivantBipede.sample(anim, t, params)
	end
	return VivantAutres.sample(morphotype, anim, t, params)
end

function Vivant.foulee(morphotype: string, anim: string, hauteur: number, params: any): number?
	if morphotype == "Quadrupede" then
		return VivantQuadrupede.foulee(anim, hauteur, params)
	elseif BIPEDES[morphotype] then
		return VivantBipede.foulee(anim, hauteur, params)
	end
	return VivantAutres.foulee(morphotype, anim, hauteur)
end

function Vivant.coupJuste(morphotype: string): boolean
	return COUP_JUSTE[morphotype] == true
end

return Vivant
