--!strict
-- Entrées de catalogue des créatures rares (creatures_rares.lua), calculées à partir de leur rig (rigs_fiches.lua) :
-- morphotype, style d'attaque et allure. Sans elles, ces modèles n'auraient ni foulées ni attaques propres.
-- Fusionné dans catalogue.lua.

local CreaturesRares = require("./creatures_rares")
local RigsFiches = require("./rigs_fiches")
local Types = require("./types")

type MonstreDef = Types.MonstreDef

local CatalogueRares = {}

-- Style d'attaque du rig -> membre qui frappe et portée.
local ATTAQUES: { [string]: { membre: string, portee: string, coups: number } } = {
	morsure = { membre = "Morsure", portee = "Melee", coups = 1 },
	griffes = { membre = "Griffes", portee = "Melee", coups = 2 },
}
local ATTAQUE_DEFAUT = { membre = "Tete", portee = "Melee", coups = 1 }
-- Allure lourde : plus lente, préparation plus longue (l'attaque se voit venir de loin).
local LOURDES = { lourd = true, rampant = true }

function CatalogueRares.construire(): { [string]: MonstreDef }
	local sortie: { [string]: MonstreDef } = {}
	for _, creature in CreaturesRares.list do
		local rig = (RigsFiches :: any)[creature.id]
		local lourd = LOURDES[rig.allure] == true
		local attaque = ATTAQUES[rig.style] or ATTAQUE_DEFAUT
		local taille = creature.size[2]
		sortie[creature.id] = {
			id = creature.id,
			morphotype = rig.morphotype,
			apparence = creature.id,
			taille = taille,
			vitesseMarche = if lourd then 3.2 else 4.2,
			vitesseCourse = if lourd then 10 else 13,
			animParams = {
				vitesse = if lourd then 0.8 else 1,
				amplitude = if lourd then 0.9 else 1.05,
				posture = 0,
				-- Style du M1 et allure conseillés par la fiche (rigs_fiches) : sans eux, tous les rares marchent
				-- et frappent comme le morphotype par défaut (Styles.animParams les reprend).
				style = rig.style,
				allure = rig.allure,
			},
			m1 = {
				portee = attaque.portee,
				membre = attaque.membre,
				coups = attaque.coups,
				cadenceKey = if lourd then "lente" else "normale",
			} :: any,
			charge = {
				longueur = if lourd then 10 else 12,
				preparation = if lourd then 1.15 else 0.9,
			},
			cone = { angle = 90, portee = 8 + taille * 0.5, preparation = 1 },
		}
	end
	return sortie
end

return CatalogueRares
