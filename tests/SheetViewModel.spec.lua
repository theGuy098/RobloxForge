--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SheetViewModel = Loader.load("logic", "SheetViewModel")

local MINUS = "\u{2212}"
local SLOTS = { "casque", "plastron", "bottes" }

local function sectionOf(title, lines)
	return { title = title, lines = lines or {} }
end

local function lineOf(label, value, tooltip)
	return { label = label, value = value, tooltip = tooltip or "" }
end

return function()
	describe("formats signés", function()
		it("écrit une valeur positive avec le signe plus", function()
			local out = SheetViewModel.formatSigned(12)
			expect(out.text).to.equal("+12")
			expect(out.tone).to.equal("positif")
		end)

		it("écrit une valeur négative avec le signe moins typographique", function()
			local out = SheetViewModel.formatSigned(-3)
			expect(out.text).to.equal(MINUS .. "3")
			expect(out.tone).to.equal("negatif")
		end)

		it("écrit zéro sans signe et en ton neutre", function()
			local out = SheetViewModel.formatSigned(0)
			expect(out.text).to.equal("0")
			expect(out.tone).to.equal("neutre")
		end)

		it("n'affiche pas de signe pour une valeur négative qui s'arrondit à zéro", function()
			local out = SheetViewModel.formatSigned(-0.4)
			expect(out.text).to.equal("0")
			expect(out.tone).to.equal("neutre")
		end)

		it("arrondit la moitié vers le haut en valeur absolue", function()
			expect(SheetViewModel.formatSigned(2.5).text).to.equal("+3")
			expect(SheetViewModel.formatSigned(-2.5).text).to.equal(MINUS .. "3")
		end)

		it("garde le nombre de décimales demandé", function()
			expect(SheetViewModel.formatSigned(1.25, 1).text).to.equal("+1,3")
		end)

		it("écrit les grands nombres avec des espaces de milliers", function()
			expect(SheetViewModel.formatSigned(1234.4).text).to.equal("+1 234")
		end)

		it("ramène un nombre de décimales invalide à zéro", function()
			expect(SheetViewModel.formatSigned(5, -1).text).to.equal("+5")
			expect(SheetViewModel.formatSigned(5, 0 / 0).text).to.equal("+5")
		end)

		it("écrit un pourcentage positif et négatif", function()
			expect(SheetViewModel.formatPercent(0.05).text).to.equal("+5 %")
			expect(SheetViewModel.formatPercent(-0.03).text).to.equal(MINUS .. "3 %")
			expect(SheetViewModel.formatPercent(0).text).to.equal("0 %")
		end)

		it("arrondit un pourcentage avec une décimale quand on la demande", function()
			expect(SheetViewModel.formatPercent(0.125, 1).text).to.equal("+12,5 %")
		end)

		it("renvoie nil pour une valeur qui n'est pas un nombre fini", function()
			expect(SheetViewModel.formatSigned(nil)).to.equal(nil)
			expect(SheetViewModel.formatSigned("12")).to.equal(nil)
			expect(SheetViewModel.formatSigned(0 / 0)).to.equal(nil)
			expect(SheetViewModel.formatSigned(math.huge)).to.equal(nil)
			expect(SheetViewModel.formatPercent(-math.huge)).to.equal(nil)
		end)
	end)

	describe("tri des statistiques", function()
		it("suit l'ordre canonique, puis les inconnues par ordre alphabétique", function()
			local sorted = SheetViewModel.sortStats(
				{ Esprit = 3, Force = 10, Zeta = 1, Alpha = 2 },
				{ "Force", "Agilite", "Intelligence", "Esprit" }
			)
			local names = {}
			for _, entry in sorted do
				table.insert(names, entry.name)
			end
			expect(table.concat(names, ",")).to.equal("Force,Esprit,Alpha,Zeta")
		end)

		it("garde la première occurrence d'un nom répété dans l'ordre", function()
			local sorted = SheetViewModel.sortStats({ A = 1, B = 2 }, { "B", "A", "B" })
			expect(sorted[1].name).to.equal("B")
			expect(sorted[2].name).to.equal("A")
		end)

		it("ignore les valeurs qui ne sont pas des nombres finis", function()
			local sorted = SheetViewModel.sortStats({ Force = "12", Agilite = 0 / 0 }, {})
			expect(#sorted).to.equal(0)
		end)

		it("renvoie une liste vide pour une entrée non tabulaire", function()
			expect(#SheetViewModel.sortStats(nil, { "Force" })).to.equal(0)
		end)
	end)

	describe("équipement", function()
		it("sans équipement, tous les emplacements sont libres", function()
			local state = SheetViewModel.equipmentState(nil, SLOTS)
			expect(state.empty).to.equal(true)
			expect(state.hasWeapon).to.equal(false)
			expect(state.filled).to.equal(0)
			expect(state.total).to.equal(4)
			expect(table.concat(state.missingSlots, ",")).to.equal("arme,casque,plastron,bottes")
		end)

		it("compte les pièces portées et liste seulement les emplacements libres", function()
			local state = SheetViewModel.equipmentState({
				weapon = { kind = "weapon", id = "epee" },
				armor = { casque = { kind = "armor" } },
			}, SLOTS)
			expect(state.empty).to.equal(false)
			expect(state.filled).to.equal(2)
			expect(table.concat(state.missingSlots, ",")).to.equal("plastron,bottes")
		end)

		it("sans liste d'emplacements, ne compte que l'arme", function()
			local state =
				SheetViewModel.equipmentState({ weapon = { kind = "weapon", id = "epee" } }, nil)
			expect(state.total).to.equal(1)
			expect(state.filled).to.equal(1)
			expect(#state.missingSlots).to.equal(0)
		end)
	end)

	describe("vue de la fiche", function()
		it("sans équipement, garde les sections et la note de valeur non calculée", function()
			local sections = {
				sectionOf("Attributs", { lineOf("Force", "12") }),
				sectionOf("Offense", {}),
			}
			local view =
				SheetViewModel.build(sections, { "dégâts et DPS : aucune arme équipée" })
			expect(view.valid).to.equal(true)
			expect(#view.sections).to.equal(2)
			expect(view.sections[2].empty).to.equal(true)
			expect(view.notes[1]).to.equal("dégâts et DPS : aucune arme équipée")
		end)

		it("associe chaque section française à sa clé de traduction", function()
			local view = SheetViewModel.build(
				{ sectionOf("Offense", {}), sectionOf("Autre", {}) },
				{}
			)
			expect(view.sections[1].titleKey).to.equal("ui_fiche_section_offense")
			expect(view.sections[2].titleKey).to.equal(nil)
		end)

		it("donne le ton négatif aux valeurs précédées du signe moins", function()
			local view = SheetViewModel.build(
				{ sectionOf("Défense", { lineOf("Bonus", MINUS .. "5 %"), lineOf("Vie", "120") }) },
				{}
			)
			expect(view.sections[1].lines[1].tone).to.equal("negatif")
			expect(view.sections[1].lines[2].tone).to.equal("neutre")
		end)

		it("écarte les lignes mal formées sans effacer les bonnes", function()
			local view = SheetViewModel.build({
				sectionOf(
					"Attributs",
					{ lineOf("Force", "+1"), "texte", { label = 1, value = "2" } }
				),
			}, {})
			expect(#view.sections[1].lines).to.equal(1)
			expect(view.sections[1].lines[1].tone).to.equal("positif")
		end)

		it("ne garde que les notes textuelles et non vides", function()
			local view = SheetViewModel.build({ sectionOf("Attributs", {}) }, { "une note", "", 3 })
			expect(#view.notes).to.equal(1)
		end)

		it("signale une entrée invalide sans lever d'erreur", function()
			local view = SheetViewModel.build(nil, nil)
			expect(view.valid).to.equal(false)
			expect(view.reason).to.equal("invalid_sheet")
			expect(#view.sections).to.equal(0)
		end)

		it("signale une liste de sections vide", function()
			local view = SheetViewModel.build({}, { "profil invalide" })
			expect(view.valid).to.equal(false)
			expect(view.reason).to.equal("no_section")
			expect(view.notes[1]).to.equal("profil invalide")
		end)

		it("donne le même résultat pour les mêmes entrées", function()
			local sections = { sectionOf("Offense", { lineOf("DPS", "3,5") }) }
			local first = SheetViewModel.build(sections, {})
			local second = SheetViewModel.build(sections, {})
			expect(first.sections[1].lines[1].value).to.equal(second.sections[1].lines[1].value)
			expect(first.sections[1].lines[1].tone).to.equal(second.sections[1].lines[1].tone)
		end)
	end)
end
