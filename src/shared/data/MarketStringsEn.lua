--!strict
-- Textes anglais du marché : mêmes clés que MarketStrings.lua (français).
-- Les noms de villes restent en français (noms propres du monde, voir docs/localisation.md).

local texts: { [string]: string } = {
	menu = "Market",
	loading = "Loading the market...",
	retry = "Refresh",
	not_in_city = "The market is only open in towns. Go to a town or to the capital.",
	elsewhere = "You have goods in storage at: %s",
	header = "Market of %s  -  %d Écus  -  load %d / %d",
	local_notice = "Listings specific to this server. If you leave it, they are removed and their contents stay in your storage.",

	tab_buy = "Buy",
	tab_sell = "Sell",
	tab_orders = "My listings",
	tab_deposit = "My storage",

	city_brechemoulin = "Brèchemoulin",
	city_hautepine = "Hautepine",
	city_croquevase = "Croquevase",
	city_cruxmont = "Cruxmont",
	city_aureval = "Aureval",
	city_cantelame = "Cantelame",
	city_brasillon = "Brasillon",
	city_vigile_sur_neige = "Vigile-sur-Neige",

	book_name = "Book: %s",
	item_name = "%s (%s, lv. %d)",
	item_damaged = " - damaged",

	offer_sell = "For sale: %d from %d Écus",
	offer_none = "No listings",
	offer_buy = "Wanted: %d up to %d Écus",
	owned = "You have %d",
	choose = "Choose",
	close = "Close",

	quantity = "Quantity",
	price = "Unit price",
	buy_now = "Buy now",
	buy_order = "Place a buy order",
	buy_hint = "Immediate purchase: at the price shown at most. Buy order: %d Écus locked until a seller accepts.",
	sell_listing = "List for sale",
	sell_now = "Sell now",
	sell_hint = "Listing: %d Écus listing fee (non-refundable), %d %% sales tax. Immediate sale: tax only, at the best buy order.",

	sell_empty = "You have nothing to sell.",
	orders_empty = "No listings in this town.",
	orders_count = "Active listings (all towns): %d / %d",
	order_sell = "Sale: %s x%d at %d Écus - expires in %d h",
	order_buy = "Purchase: %s x%d at %d Écus - expires in %d h",
	cancel = "Cancel",

	deposit_empty = "Your storage in this town is empty.",
	deposit_ecus = "%d Écus",
	deposit_goods = "%s x%d",
	deposit_heavy = "%s x%d  (too heavy for now)",
	take_ecus = "Withdraw",
	take = "Take %d",

	done_filled = "Trade completed: %d unit(s).",
	done_posted = "Listing placed (%d unit(s) already traded).",
	done_cancel = "Listing cancelled: its contents are in your storage.",
	done_claim = "Removed from storage.",

	err_not_in_city = "You must be in a town.",
	err_unknown_item = "Unknown goods.",
	err_invalid_quantity = "Invalid quantity.",
	err_invalid_price = "Invalid price.",
	err_order_too_large = "Total amount too high.",
	err_missing_goods = "You don't have enough.",
	err_not_enough_ecus = "Not enough Écus.",
	err_order_limit = "Maximum number of listings reached.",
	err_unique_item = "No buy order for a unique item.",
	err_no_offer = "No offer at this price.",
	err_own_order = "That's your own listing.",
	err_unknown_order = "This listing no longer exists.",
	err_nothing_to_claim = "Nothing to withdraw.",
	err_already_owned = "You already own a book of this class.",
	err_book_limit = "You can't carry any more books.",
	err_too_heavy = "Too heavy: empty your bag first.",
	err_generic = "Action impossible.",
}

return texts
