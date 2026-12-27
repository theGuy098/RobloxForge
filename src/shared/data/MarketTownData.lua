--!strict
-- Marchés de la refonte (PD §16.1) : un marché par ville, le même sur tous les serveurs. Reprend les règles de
-- MarketData (taxes, durée, poids) ; seules les villes, la taxe de la capitale et le découpage changent.

local MarketData = require("./MarketData")
local RegionMap = require("./RegionMap")

local MarketTownData: any = table.clone(MarketData)

MarketTownData.cities = {}
for _, town in RegionMap.towns do
	table.insert(MarketTownData.cities, town.id)
end

-- Halle des Échos (Auréval) : plus d'acheteurs, donc plus cher (PD §16.1). Le bonus VIP y vaut aussi la moitié.
MarketTownData.cityRates = {
	aureval = {
		standard = { saleTax = 0.15, listingFee = 0.03 },
		vip = { saleTax = 0.075, listingFee = 0.0125 },
	},
}

-- Un document DataStore par ville et par tranche de marchandises (clé « ville/tranche »). Une marchandise empilable
-- est toujours dans la même tranche : ses acheteurs et ses vendeurs se rencontrent dans une seule écriture.
MarketTownData.shards = 12
-- Annonces par tranche. 400 annonces de 250 octets font 100 Ko : 40 écritures par minute et par tranche tiennent sous
-- la limite de Roblox (4 Mo écrits par minute et par clé).
MarketTownData.maxOrdersPerShard = 400

-- Historique des prix : jours gardés par marchandise, marchandises suivies par tranche.
MarketTownData.historyDays = 7
MarketTownData.historyGoods = 120

-- Une opération confirmée par le profil reste reconnue ce temps (s) : un envoi resté en file ne peut pas la rejouer.
MarketTownData.tombstoneSeconds = 3600
-- Une opération jamais confirmée (serveur coupé, joueur qui ne revient pas) est gardée plus d'un an.
MarketTownData.orphanSeconds = 400 * 86400

-- Opérations en attente d'un même joueur : au-delà, il attend que les premières aboutissent.
MarketTownData.maxPending = 16
-- Un document de marché lu il y a moins de ce délai (s) est montré tel quel.
MarketTownData.viewSeconds = 45
-- Annonces envoyées par page de recherche.
MarketTownData.pageSize = 40
-- Annonces envoyées d'office à l'ouverture du marché (celles du joueur comptent en plus).
MarketTownData.openingListings = 120

return MarketTownData
