--!strict
-- Réglages de la minicarte, gardés le temps de la partie en attributs du joueur (aucune sauvegarde dans la balade).

local Players = game:GetService("Players")

local CarteReglages = {}

local TOURNE, PORTEE = "CarteTourne", "CartePortee"
-- Rayon du monde montré (studs) : proche, moyen, large.
CarteReglages.RAYONS = { 90, 170, 340 }
local MOYEN = 2

function CarteReglages.tourne(): boolean
	return Players.LocalPlayer:GetAttribute(TOURNE) == true
end

function CarteReglages.mettreTourne(oui: boolean)
	Players.LocalPlayer:SetAttribute(TOURNE, oui)
end

function CarteReglages.portee(): number
	local valeur = Players.LocalPlayer:GetAttribute(PORTEE)
	return if type(valeur) == "number" and CarteReglages.RAYONS[valeur] ~= nil
		then valeur
		else MOYEN
end

-- Passe à la portée suivante, puis revient à la plus proche.
function CarteReglages.changerPortee()
	Players.LocalPlayer:SetAttribute(PORTEE, CarteReglages.portee() % #CarteReglages.RAYONS + 1)
end

return CarteReglages
