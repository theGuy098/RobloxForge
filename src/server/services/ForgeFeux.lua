--!strict
-- Les feux de la trempe que le joueur apprend chez les maîtres (plan directeur §5.1 et §15.4). Ce module reste sur le
-- serveur : un joueur ne reçoit que les feux qu'il connaît déjà (secret d'auteur). Chacun a un avantage et un défaut ;
-- comme tous les choix de la forge, il déplace des points sans en donner.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ForgeGestes = require(Shared.logic.ForgeGestes)
local ForgeGestesData = require(Shared.data.ForgeGestesData)
local ServerConfig = require(Shared.data.ServerConfig)

local ForgeFeux = {}

export type Feu =
	{ id: string, code: string, points: ForgeGestesData.Points, fr: string, en: string }

-- `id` : aussi le nom de la technique dans profil.mentor.techniques, précédé de « feu_ ».
ForgeFeux.feux = {
	{
		id = "seve",
		code = "b",
		points = { souplesse = 2, durete = -1, eclat = -1 },
		fr = "Sève",
		en = "Sap",
	},
	{
		id = "mer",
		code = "c",
		points = { durete = 2, eclat = -2 },
		fr = "Eau de mer",
		en = "Seawater",
	},
	{
		id = "vase",
		code = "d",
		points = { poids = 2, tranchant = -1, eclat = -1 },
		fr = "Vase noire",
		en = "Black mud",
	},
	{
		id = "vent",
		code = "e",
		points = { souplesse = 1, tranchant = 1, poids = -2 },
		fr = "Vent",
		en = "Wind",
	},
	{ id = "sable", code = "f", points = { eclat = 2, souplesse = -2 }, fr = "Sable", en = "Sand" },
	{
		id = "neige",
		code = "g",
		points = { tranchant = 2, souplesse = -2 },
		fr = "Neige",
		en = "Snow",
	},
	{
		id = "feu",
		code = "h",
		points = { eclat = 2, durete = 1, poids = -3 },
		fr = "Feu vivant",
		en = "Living fire",
	},
	{
		id = "rien",
		code = "i",
		points = { tranchant = 2, eclat = 1, durete = -3 },
		fr = "Le vide",
		en = "The void",
	},
} :: { Feu }
ForgeFeux.TECHNIQUE = "feu_"

ForgeFeux.regles = ForgeGestes.new(ForgeFeux.feux :: any)

-- Effets d'un objet en jeu. La signature d'un objet ne change jamais : lue une fois, gardée tant qu'il existe.
local NEUTRE = ForgeGestes.effets({})
local memoire: { [any]: ForgeGestes.Effets } = setmetatable({}, { __mode = "k" }) :: any

function ForgeFeux.effetsDe(item: any): ForgeGestes.Effets
	if (ServerConfig.features :: any).forgeGestes ~= true or type(item) ~= "table" then
		return NEUTRE
	end
	local effets = memoire[item]
	if effets == nil then
		effets = ForgeFeux.regles.effetsDe(item)
		memoire[item] = effets
	end
	return effets
end

return ForgeFeux
