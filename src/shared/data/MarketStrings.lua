--!strict
-- Textes du marché (français). Les noms des marchandises viennent de Strings.

local texts: { [string]: string } = {
	menu = "Marché",
	loading = "Chargement du marché...",
	retry = "Actualiser",
	not_in_city = "Le marché n'est ouvert qu'en ville. Rends-toi dans une ville ou à la capitale.",
	elsewhere = "Tu as des affaires en dépôt à : %s",
	header = "Marché de %s  -  %d Écus  -  charge %d / %d",
	local_notice = "Annonces propres à ce serveur. Si tu le quittes, elles sont retirées et leur contenu reste dans ton dépôt.",

	tab_buy = "Acheter",
	tab_sell = "Vendre",
	tab_orders = "Mes annonces",
	tab_deposit = "Mon dépôt",

	city_brechemoulin = "Brèchemoulin",
	city_hautepine = "Hautepine",
	city_croquevase = "Croquevase",
	city_cruxmont = "Cruxmont",
	city_aureval = "Aureval",
	city_cantelame = "Cantelame",
	city_brasillon = "Brasillon",
	city_vigile_sur_neige = "Vigile-sur-Neige",
	city_val_daube = "Val d'Aube",
	city_port_de_mareval = "Port-de-Mareval",
	city_anse_aux_mouettes = "Anse-aux-Mouettes",
	city_selvent = "Selvent",
	city_feuillancre = "Feuillancre",
	city_dernier_feu = "Dernier-Feu",

	book_name = "Livre : %s",
	item_name = "%s (%s, niv. %d)",
	item_damaged = " - abîmé",

	offer_sell = "En vente : %d dès %d Écus",
	offer_none = "Aucune annonce",
	offer_buy = "Demandé : %d jusqu'à %d Écus",
	owned = "Tu en as %d",
	choose = "Choisir",
	close = "Fermer",

	quantity = "Quantité",
	price = "Prix à l'unité",
	buy_now = "Acheter tout de suite",
	buy_order = "Passer un ordre d'achat",
	buy_hint = "Achat immédiat : au prix indiqué au plus. Ordre d'achat : %d Écus bloqués jusqu'à ce qu'un vendeur accepte.",
	sell_listing = "Mettre en annonce",
	sell_now = "Vendre tout de suite",
	sell_hint = "Annonce : %d Écus de frais (non remboursés), taxe de %d %% à la vente. Vente immédiate : taxe seulement, au meilleur ordre d'achat.",

	sell_empty = "Tu n'as rien à vendre.",
	orders_empty = "Aucune annonce dans cette ville.",
	orders_count = "Annonces actives (toutes villes) : %d / %d",
	order_sell = "Vente : %s x%d à %d Écus - expire dans %d h",
	order_buy = "Achat : %s x%d à %d Écus - expire dans %d h",
	cancel = "Annuler",

	deposit_empty = "Ton dépôt dans cette ville est vide.",
	deposit_ecus = "%d Écus",
	deposit_goods = "%s x%d",
	deposit_heavy = "%s x%d  (trop lourd pour l'instant)",
	take_ecus = "Retirer",
	take = "Prendre %d",

	done_filled = "Échange réalisé : %d unité(s).",
	done_posted = "Annonce placée (%d unité(s) déjà échangée(s)).",
	done_cancel = "Annonce annulée : son contenu est dans ton dépôt.",
	done_claim = "Retiré du dépôt.",

	err_not_in_city = "Tu dois être en ville.",
	err_unknown_item = "Marchandise inconnue.",
	err_invalid_quantity = "Quantité invalide.",
	err_invalid_price = "Prix invalide.",
	err_order_too_large = "Montant total trop élevé.",
	err_missing_goods = "Tu n'en as pas assez.",
	err_not_enough_ecus = "Pas assez d'Écus.",
	err_order_limit = "Nombre maximal d'annonces atteint.",
	err_unique_item = "Pas d'ordre d'achat pour un objet unique.",
	err_no_offer = "Aucune offre à ce prix.",
	err_own_order = "C'est ta propre annonce.",
	err_unknown_order = "Cette annonce n'existe plus.",
	err_nothing_to_claim = "Rien à retirer.",
	err_already_owned = "Tu possèdes déjà un livre de cette classe.",
	err_book_limit = "Tu ne peux pas porter plus de livres.",
	err_too_heavy = "C'est trop lourd : vide ton sac d'abord.",
	err_depot_full = "Ton dépôt est plein : retire d'abord tes marchandises.",
	err_wallet_full = "Ta bourse est pleine : le reste t'attend au dépôt.",
	err_generic = "Action impossible.",
}

local MarketStrings = {}

function MarketStrings.get(key: string, ...: any): string
	local template = texts[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	return string.format(template, ...)
end

function MarketStrings.has(key: string): boolean
	return texts[key] ~= nil
end

return MarketStrings
