--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Locale = Loader.load("logic", "Locale")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")

-- Clés ajoutées pour les écrans traduits (journal de quêtes, succès, récompense, réglages).
-- Chacune doit exister en français et en anglais, avec un texte non vide et les mêmes paramètres de format.
local CLES_AJOUTEES = {
	"ui_quetes_tutoriel",
	"ui_quetes_passer_etape",
	"ui_quetes_passer_tutoriel",
	"ui_quetes_suivie",
	"ui_quetes_statut",
	"ui_quetes_ne_plus_suivre",
	"ui_quetes_suivre",
	"ui_quetes_action_indisponible",
	"ui_quetes_suivi",
	"ui_quetes_journal_indisponible",
	"ui_quetes_aucune",
	"ui_quetes_section",
	"ui_quetes_pourcentage",
	"ui_succes_paliers_avant_connexion",
	"ui_succes_bilan",
	"ui_succes_secrets",
	"ui_succes_section",
	"ui_succes_termine",
	"ui_succes_progression",
	"ui_succes_prochain_palier",
	"ui_succes_indisponible",
	"ui_recompense_titre",
	"ui_recompense_indisponible",
	"ui_recompense_du_jour",
	"ui_recompense_recue",
	"ui_recompense_reclamer",
	"ui_recompense_reclamation_cours",
	"ui_recompense_plus_tard",
	-- Libellés produits par QuestViewModel (W13_T5) : sections, statuts, catégories, paliers, durées, récompense.
	"ui_quetes_vm_section_active",
	"ui_quetes_vm_section_available",
	"ui_quetes_vm_section_locked",
	"ui_quetes_vm_section_done",
	"ui_quetes_vm_source_main",
	"ui_quetes_vm_source_side",
	"ui_quetes_vm_source_periodic",
	"ui_quetes_vm_status_active",
	"ui_quetes_vm_status_available",
	"ui_quetes_vm_status_done",
	"ui_quetes_vm_status_locked_level",
	"ui_quetes_vm_categorie_combat",
	"ui_quetes_vm_categorie_exploration",
	"ui_quetes_vm_categorie_artisanat",
	"ui_quetes_vm_categorie_recolte",
	"ui_quetes_vm_categorie_social",
	"ui_quetes_vm_categorie_histoire",
	"ui_quetes_vm_categorie_collection",
	"ui_quetes_vm_palier_bronze",
	"ui_quetes_vm_palier_argent",
	"ui_quetes_vm_palier_or",
	"ui_quetes_vm_palier_aucun",
	"ui_quetes_vm_palier_sur",
	"ui_quetes_vm_duree_moins_minute",
	"ui_quetes_vm_duree_heures_minutes",
	"ui_quetes_vm_duree_minutes",
	"ui_quetes_vm_ecus",
	"ui_quetes_vm_materiau",
	"ui_quetes_vm_serie_un_jour",
	"ui_quetes_vm_serie_jours",
	"ui_quetes_vm_prochaine_recompense",
	"ui_reglages_titre",
	"ui_reglages_accessibilite",
	"ui_reglages_taille_texte",
	"ui_reglages_daltonisme",
	"ui_reglages_daltonisme_aucun",
	"ui_reglages_daltonisme_protanopie",
	"ui_reglages_daltonisme_deuteranopie",
	"ui_reglages_daltonisme_tritanopie",
	"ui_reglages_reduire_mouvements",
	"ui_reglages_oui",
	"ui_reglages_non",
	"ui_reglages_volumes",
	"ui_reglages_volume_general",
	"ui_reglages_volume_musique",
	"ui_reglages_volume_effets",
	"ui_reglages_volume_voix",
	"ui_reglages_volume_ambiance",
	"ui_reglages_volume_interface",
	"ui_reglages_qualite",
	"ui_reglages_qualite_auto",
	"ui_reglages_qualite_bas",
	"ui_reglages_qualite_moyen",
	"ui_reglages_qualite_haut",
	"ui_reglages_langue",
}

-- Préfixes des clés d'interface traduites dans ce lot. Le contrôle par lecture du fichier s'applique à eux.
local PREFIXES = { "ui_quetes_", "ui_succes_", "ui_recompense_", "ui_reglages_", "ui_chargement_" }

-- Lit un fichier source du dépôt. Seul Lune peut lire les fichiers : dans Studio, renvoie nil et le
-- contrôle par lecture est passé (la couverture explicite ci-dessous reste vérifiée).
local function lireSource(chemin: string): string?
	if game ~= nil then
		return nil
	end
	local fs = require("@lune/fs")
	return fs.readFile(chemin)
end

local function commencePar(cle: string, prefixe: string): boolean
	return string.sub(cle, 1, #prefixe) == prefixe
end

local function enFrancais()
	Strings.setLanguage("fr")
end

return function()
	describe("Couverture des textes d'interface traduits", function()
		beforeEach(enFrancais)

		describe("clés ajoutées : présentes en français et en anglais", function()
			it("chaque clé ajoutée existe dans la table française", function()
				for _, cle in CLES_AJOUTEES do
					expect(Strings.has(cle)).to.equal(true)
				end
			end)

			it("chaque clé ajoutée existe dans la table anglaise", function()
				for _, cle in CLES_AJOUTEES do
					expect(StringsEn[cle]).to.be.ok()
				end
			end)

			it("aucun texte ajouté n'est vide, en français comme en anglais", function()
				for _, cle in CLES_AJOUTEES do
					expect(Strings.get(cle) ~= "").to.equal(true)
					expect(StringsEn[cle] ~= "").to.equal(true)
				end
			end)

			it("le français reste le texte d'origine pour les clés ajoutées", function()
				expect(Strings.get("ui_reglages_titre")).to.equal("Réglages")
				expect(Strings.get("ui_recompense_reclamer")).to.equal("Réclamer")
				expect(Strings.get("ui_quetes_suivre")).to.equal("Suivre")
			end)

			it("les libellés courts ont une formulation anglaise propre", function()
				expect(StringsEn["ui_recompense_reclamer"]).to.equal("Claim")
				expect(StringsEn["ui_reglages_langue"]).to.equal("Language")
				expect(StringsEn["ui_reglages_daltonisme"]).to.equal("Colorblind mode")
			end)
		end)

		describe("paramètres de format : identiques en français et en anglais", function()
			it("chaque clé ajoutée garde les mêmes spécificateurs que le français", function()
				for _, cle in CLES_AJOUTEES do
					local fr = Strings.get(cle)
					expect(Locale.sameSpecifiers(fr, StringsEn[cle])).to.equal(true)
				end
			end)

			it("une clé avec paramètres reste formatée en anglais", function()
				Strings.setLanguage("en")
				expect(Strings.get("ui_quetes_suivi", "Premiers pas")).to.equal(
					"Tracking: Premiers pas"
				)
				expect(Strings.get("ui_quetes_pourcentage", 40)).to.equal("40%")
				Strings.setLanguage("fr")
			end)

			it("une clé avec paramètres reste formatée en français", function()
				expect(Strings.get("ui_quetes_pourcentage", 40)).to.equal("40 %")
				expect(Strings.get("ui_succes_bilan", 3, 10, 1)).to.equal(
					"Succès débloqués : 3 / 10 · terminés : 1"
				)
			end)
		end)

		describe("balayage du français : aucune clé d'interface sans traduction", function()
			it("chaque clé ui_ du français a une traduction anglaise de même format", function()
				local source = lireSource("src/shared/data/Strings.lua")
				if source == nil then
					-- Studio ne lit pas les fichiers : tools/lune/verifier_traductions.luau fait ce contrôle sous Lune.
					return
				end
				local frTable = Locale.parseTable(source)
				local comptees = 0
				for cle, frText in frTable do
					local concernee = false
					for _, prefixe in PREFIXES do
						if commencePar(cle, prefixe) then
							concernee = true
						end
					end
					if concernee then
						comptees += 1
						local enText = StringsEn[cle]
						expect(enText ~= nil).to.equal(true)
						expect(Locale.sameSpecifiers(frText, enText)).to.equal(true)
					end
				end
				-- Garde-fou : le lot compte au moins toutes les clés ajoutées ici.
				expect(comptees >= #CLES_AJOUTEES).to.equal(true)
			end)
		end)
	end)
end
