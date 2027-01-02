--!strict
-- L'écurie : quelles montures un profil possède, comment il les obtient, laquelle il monte, et quand le
-- bouton à l'écran se montre. Calcul pur : MountService tient le profil et la position.
-- Champ du profil : mounts = { owned = { [id] = true }, chosen = id? }, absent tant qu'on n'a rien.

local MountData = require("../data/MountData")
local Rigs = require("../data/montures/RigsMontures")

local Ecurie = {}

-- Montures offertes par une quête finie (plan directeur, actes 0 et 4). Relues à chaque contrôle : une
-- quête finie avant l'arrivée de l'écurie compte aussi.
Ecurie.OFFERTES = {
	{ quete = "c0_10", monture = "mule_de_bat" }, -- la mule de Nell
	{ quete = "c4_03", monture = "etalon_de_mareval" }, -- le cheval sans nom, avec Baïrek
}

-- Le dresseur Baïrek, à Selvent (server/histoire/Chapitre4) : on achète près de lui.
Ecurie.DRESSEUR = { x = -15251, z = 11970, portee = 30 }

export type Offer = { id: string, price: number }

local function find(id: any): any
	for _, mount in MountData.list do
		if mount.id == id then
			return mount
		end
	end
	return nil
end

function Ecurie.possede(data: any, id: string): boolean
	local field = data.mounts
	return type(field) == "table" and type(field.owned) == "table" and field.owned[id] == true
end

-- Montures possédées, dans l'ordre de MountData.
function Ecurie.possedees(data: any): { string }
	local list: { string } = {}
	for _, mount in MountData.list do
		if Ecurie.possede(data, mount.id) then
			table.insert(list, mount.id)
		end
	end
	return list
end

-- La monture qu'on appelle : celle qui a été choisie, sinon la première possédée.
function Ecurie.choisie(data: any): string?
	local field = data.mounts
	if type(field) == "table" and type(field.chosen) == "string" then
		if Ecurie.possede(data, field.chosen) then
			return field.chosen
		end
	end
	return Ecurie.possedees(data)[1]
end

-- Donne une monture. Faux si elle est inconnue ou déjà là.
function Ecurie.donner(data: any, id: string): boolean
	if find(id) == nil or Ecurie.possede(data, id) then
		return false
	end
	local field = if type(data.mounts) == "table" then data.mounts else {}
	field.owned = if type(field.owned) == "table" then field.owned else {}
	field.owned[id] = true
	data.mounts = field
	return true
end

-- Donne les montures des quêtes finies ; renvoie celles qui sont nouvelles.
function Ecurie.recompenses(data: any): { string }
	local new: { string } = {}
	local quest = data.mainQuest
	local done = type(quest) == "table" and quest.done
	if type(done) ~= "table" then
		return new
	end
	for _, gift in Ecurie.OFFERTES do
		if done[gift.quete] == true and Ecurie.donner(data, gift.monture) then
			table.insert(new, gift.monture)
		end
	end
	return new
end

-- En vente chez le dresseur : les montures à prix dont le modèle existe (pas de blocs contre des écus).
function Ecurie.enVente(): { Offer }
	local offers: { Offer } = {}
	for _, mount in MountData.list do
		if mount.price > 0 and Rigs[mount.id] ~= nil then
			table.insert(offers, { id = mount.id, price = mount.price })
		end
	end
	return offers
end

function Ecurie.presDuDresseur(x: number, z: number): boolean
	local seller = Ecurie.DRESSEUR
	return (x - seller.x) ^ 2 + (z - seller.z) ^ 2 <= seller.portee ^ 2
end

-- Achat unique : le débit et la monture vont ensemble, une monture déjà possédée ne se repaie pas.
function Ecurie.acheter(data: any, id: string, pres: boolean): (boolean, string?)
	local price: number? = nil
	for _, offer in Ecurie.enVente() do
		if offer.id == id then
			price = offer.price
		end
	end
	if price == nil then
		return false, "not_for_sale"
	end
	if Ecurie.possede(data, id) then
		return false, "already_owned"
	end
	if not pres then
		return false, "too_far"
	end
	if type(data.ecus) ~= "number" or not (data.ecus >= price) then
		return false, "not_enough"
	end
	data.ecus -= price
	Ecurie.donner(data, id)
	return true, nil
end

function Ecurie.choisir(data: any, id: string): (boolean, string?)
	if not Ecurie.possede(data, id) then
		return false, "not_owned"
	end
	data.mounts.chosen = id
	return true, nil
end

-- Ce que la page Écurie affiche.
function Ecurie.vue(data: any, pres: boolean)
	local offers: { Offer } = {}
	for _, offer in Ecurie.enVente() do
		if not Ecurie.possede(data, offer.id) then
			table.insert(offers, offer)
		end
	end
	return {
		owned = Ecurie.possedees(data),
		chosen = Ecurie.choisie(data),
		offers = offers,
		ecus = data.ecus,
		near = pres,
	}
end

-- Libellé du bouton à l'écran : « monter », « pied » (descendre ou annuler l'appel), ou nil (caché).
function Ecurie.bouton(
	monte: boolean,
	appelle: boolean,
	montures: number,
	empechement: string?
): string?
	if monte or appelle then
		return "pied"
	end
	if montures > 0 and empechement == nil then
		return "monter"
	end
	return nil
end

return Ecurie
