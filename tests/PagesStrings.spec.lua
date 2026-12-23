--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Locale = Loader.load("logic", "Locale")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local DestinyData = Loader.load("data", "DestinyData")
local ArmorData = Loader.load("data", "ArmorData")

-- Textes des pages Destin, Boutique et Inventaire (ex-textes en dur) : chaque clé existe en français et
-- en anglais, avec les mêmes paramètres de format.
local CLES_FIXES = {
	"ui_destin_bonus_arme_suffixe",
	"ui_destin_detail",
	"ui_destin_xp_branche",
	"ui_destin_niveau_max",
	"ui_destin_niv",
	"ui_destin_centre",
	"ui_destin_intro",
	"ui_destin_bonus_actuels",
	"ui_inv_titre_ecus",
	"ui_inv_consommables",
	"ui_inv_aucun_consommable",
	"ui_inv_utiliser",
	"ui_inv_materiaux",
	"ui_inv_stockage_indice",
	"ui_inv_aucun_materiau",
	"ui_boutique_type_consommable",
	"ui_boutique_type_materiau",
	"ui_boutique_type_armure",
	"ui_boutique_type_arme",
	"ui_boutique_armure_sous_titre",
	"ui_boutique_niveau",
	"ui_boutique_achete",
	"ui_boutique_vendu",
	"ui_boutique_epuise",
	"ui_boutique_epuise_jour",
	"ui_boutique_restant",
	"ui_boutique_offre_jour",
	"ui_boutique_acheter_prix",
	"ui_boutique_vendre_prix",
	"ui_boutique_tout",
	"ui_boutique_onglet_acheter",
	"ui_boutique_onglet_vendre",
	"ui_boutique_renouvellement_proche",
	"ui_boutique_renouvellement",
}

local function toutesLesCles(): { string }
	local cles = {}
	for _, cle in CLES_FIXES do
		table.insert(cles, cle)
	end
	for _, track in DestinyData.tracks do
		table.insert(cles, "ui_destin_nom_" .. track.id)
		table.insert(cles, "ui_destin_bonus_" .. track.bonus)
	end
	for _, kind in DestinyData.bonusKinds do
		table.insert(cles, "ui_destin_bonus_" .. kind)
	end
	for _, slot in ArmorData.slots do
		table.insert(cles, "ui_destin_nom_" .. slot)
	end
	return cles
end

-- Lit un fichier source du dépôt (Lune seulement ; dans Studio, renvoie nil et le contrôle est passé).
local function lireSource(chemin: string): string?
	if game ~= nil then
		return nil
	end
	local fs = require("@lune/fs")
	return fs.readFile(chemin)
end

-- Fragments qui ne doivent plus apparaître en dur dans les pages : ils passent par Strings.
local INTERDITS = {
	["src/client/ui/pages/DestinyPage.lua"] = {
		'"Destin"',
		"Bonus actuels",
		"Chaque action te",
		"Niv. ",
	},
	["src/client/ui/pages/ShopPage.lua"] = {
		'"Acheter"',
		'"Vendre"',
		"Offre du jour",
		"Restant :",
		'"Épuisé',
	},
	["src/client/ui/pages/InventoryPage.lua"] = {
		'"Consommables"',
		'"Matériaux"',
		'"Utiliser"',
		"Aucun matériau",
	},
}

return function()
	describe("Textes des pages Destin, Boutique et Inventaire", function()
		beforeEach(function()
			Strings.setLanguage("fr")
		end)

		it("chaque clé existe en français et en anglais, non vide", function()
			for _, cle in toutesLesCles() do
				expect(Strings.has(cle)).to.equal(true)
				expect(Strings.get(cle) ~= "").to.equal(true)
				expect(StringsEn[cle]).to.be.ok()
				expect(StringsEn[cle] ~= "").to.equal(true)
			end
		end)

		it("les paramètres de format sont identiques dans les deux langues", function()
			for _, cle in toutesLesCles() do
				expect(Locale.sameSpecifiers(Strings.get(cle), StringsEn[cle])).to.equal(true)
			end
		end)

		it("la boutique formate prix et restant dans les deux langues", function()
			expect(Strings.get("ui_boutique_acheter_prix", 30)).to.equal("Acheter (30)")
			expect(Strings.get("ui_boutique_restant", 3, 12)).to.equal("Restant : 3 / 12")
			Strings.setLanguage("en")
			expect(Strings.get("ui_boutique_acheter_prix", 30)).to.equal("Buy (30)")
			expect(Strings.get("ui_boutique_restant", 3, 12)).to.equal("Left: 3 / 12")
			Strings.setLanguage("fr")
		end)

		it("les pages n'ont plus de texte en dur pour ces libellés", function()
			for chemin, fragments in INTERDITS do
				local source = lireSource(chemin)
				if source ~= nil then
					-- Les commentaires peuvent citer un libellé : on les retire avant de chercher.
					source = string.gsub(source, "%-%-[^\n]*", "")
					for _, fragment in fragments do
						expect(string.find(source, fragment, 1, true)).to.equal(nil)
					end
				end
			end
		end)

		it("le détail d'une branche suit la langue choisie", function()
			Strings.setLanguage("en")
			expect(Strings.get("ui_destin_niv", 2, 10)).to.equal("Lv. 2 / 10")
			Strings.setLanguage("fr")
			expect(Strings.get("ui_destin_niv", 2, 10)).to.equal("Niv. 2 / 10")
		end)
	end)
end
