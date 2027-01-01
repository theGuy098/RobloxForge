--!strict
-- Contrats de la Tour au-delà du Val d'Aube (drapeau `contratsRegions`). Données seules : logic/ContratsRegions.
--
-- Un fichier par région. Chaque ligne : { genre, niveau, cible, q, fr, en [, donjon, debout] } avec
--   chasse       cible = espèce (avec `donjon` si elle ne vit que là)     fait « kill »
--   recolte      cible = lot de la région                                 fait « gather »
--   livraison    cible = { départ, arrivée } (lieux de RegionMap)         faits « reach », dans l'ordre
--   exploration  cible = { lieux }                                        faits « reach »
--   donjon, boss cible = donjon (le boss tombe quand le donjon est fini)  fait « dungeon »
-- `q` : qui demande ; `fr`, `en` : { la situation, pourquoi }.
-- Ajouter un contrat à la fin d'un fichier : son rang dans la liste fait partie de son identifiant.

local Catalogue = {}

Catalogue.regions = {
	require("./MarchesSylvestres"),
	require("./CoteDesBrisants"),
	require("./BassesFanges"),
	require("./SteppesOcre"),
	require("./MerDeSable"),
	require("./CouronneBlanche"),
	require("./VerteDemesure"),
	require("./TerresDeBraise"),
	require("./ConfinsBrises"),
} :: { any }

-- Premier niveau de chaque tranche au-delà de 20 ; la tranche n est le « palier » 3 + n de la Tour. Les tranches
-- s'ouvrent au niveau d'entrée des donjons : un contrat de donjon affiché est toujours faisable.
Catalogue.tranches = { 21, 30, 42, 58, 75, 100, 125, 145, 165 }

-- Donjons cités : drapeau en plus de `dungeons`, niveau d'entrée, noms (recopiés de textes/Donjon*).
Catalogue.donjons = {
	souterrains_de_la_sylve = {
		niveau = 20,
		fr = "Souterrains de la Sylve",
		en = "Beneath the Greywood",
	},
	galeries_du_phare = { niveau = 30, fr = "Galeries du Phare", en = "The Lighthouse Galleries" },
	marais_des_noyes = {
		niveau = 42,
		drapeau = "donjonsChapitres",
		fr = "Marais des Noyés",
		en = "Marsh of the Drowned",
	},
	kourgane_du_premier_khan = {
		niveau = 58,
		drapeau = "donjonsChapitres",
		fr = "Kourgane du Premier Khan",
		en = "Kurgan of the First Khan",
	},
	archives_ensablees = {
		niveau = 75,
		drapeau = "donjonsChapitres",
		fr = "Archives Ensablées",
		en = "The Buried Archives",
	},
	col_gele = { niveau = 100, drapeau = "donjonsFin", fr = "Col Gelé", en = "Frozen Pass" },
	temple_colosse = {
		niveau = 125,
		drapeau = "donjonsFin",
		fr = "Temple-Colosse",
		en = "Colossus Temple",
	},
	faille_d_ardent = {
		niveau = 145,
		drapeau = "donjonsFin",
		fr = "Faille d'Ardent",
		en = "Ardent's Rift",
	},
	enclume_fendue = {
		niveau = 165,
		drapeau = "donjonsFin",
		fr = "Enclume Fendue",
		en = "The Split Anvil",
	},
} :: { [string]: { niveau: number, drapeau: string?, fr: string, en: string } }

-- Lettre de la région puis rang : deux caractères, qui tiennent dans le carnet (Rangs, « rendus »).
local RANGS = "0123456789abcdefghijklmnopqrstuvwxyz"
function Catalogue.code(region: number, index: number): string
	return string.char(96 + region) .. string.sub(RANGS, index, index)
end

return Catalogue
