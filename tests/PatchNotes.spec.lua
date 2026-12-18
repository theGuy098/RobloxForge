--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PatchNotes = Loader.load("logic", "PatchNotes")
local PatchNotesData = Loader.load("data", "PatchNotesData")

-- Entrée minimale valide, pour construire des jeux de données de test.
local function entry(version: string, items: { string }?)
	return {
		version = version,
		date = "2026-12-09",
		title = "Version " .. version,
		sections = {
			{ kind = "ajouts", items = items or { "Une nouveauté" } },
		},
	}
end

local function countLines(text: { string }): number
	return #text
end

return function()
	describe("PatchNotes.parseVersion", function()
		it("lit une version M.m.p", function()
			local parts = PatchNotes.parseVersion("1.12.3")
			expect(parts[1]).to.equal(1)
			expect(parts[2]).to.equal(12)
			expect(parts[3]).to.equal(3)
		end)

		it("refuse une version incomplète", function()
			expect((PatchNotes.parseVersion("1.2"))).to.never.be.ok()
		end)

		it("refuse une version avec lettres ou suffixe", function()
			expect((PatchNotes.parseVersion("1.2.3-beta"))).to.never.be.ok()
			expect((PatchNotes.parseVersion("v1.2.3"))).to.never.be.ok()
		end)

		it("refuse une valeur qui n'est pas une chaîne", function()
			expect((PatchNotes.parseVersion(nil))).to.never.be.ok()
			expect((PatchNotes.parseVersion(3))).to.never.be.ok()
		end)
	end)

	describe("PatchNotes.compare", function()
		it("compare 0.10.0 et 0.9.2 par nombres, pas par texte", function()
			expect(PatchNotes.compare("0.10.0", "0.9.2")).to.equal(1)
		end)

		it("renvoie -1 quand la première version est plus ancienne", function()
			expect(PatchNotes.compare("0.1.0", "0.1.1")).to.equal(-1)
		end)

		it("renvoie 0 pour deux versions identiques", function()
			expect(PatchNotes.compare("2.0.0", "2.0.0")).to.equal(0)
		end)

		it("départage sur le premier nombre différent", function()
			expect(PatchNotes.compare("2.0.9", "1.9.9")).to.equal(1)
		end)

		it("renvoie nil si l'une des versions est invalide", function()
			expect((PatchNotes.compare("0.1.0", "abc"))).to.never.be.ok()
			expect((PatchNotes.compare(nil, "0.1.0"))).to.never.be.ok()
		end)
	end)

	describe("PatchNotes.latest", function()
		it("renvoie la version la plus récente, quel que soit l'ordre des données", function()
			local data = { entry("0.9.0"), entry("0.10.0"), entry("0.2.0") }
			expect(PatchNotes.latest(data).version).to.equal("0.10.0")
		end)

		it("renvoie nil sans données", function()
			expect((PatchNotes.latest({}))).to.never.be.ok()
		end)

		it("ignore une entrée à version invalide", function()
			local data = { entry("bogus"), entry("0.1.0") }
			expect(PatchNotes.latest(data).version).to.equal("0.1.0")
		end)

		it("accepte une version 0.0.0 comme seule entrée", function()
			expect(PatchNotes.latest({ entry("0.0.0") }).version).to.equal("0.0.0")
		end)
	end)

	describe("PatchNotes.unseen", function()
		local data = { entry("0.1.0"), entry("0.2.0"), entry("0.10.0") }

		it(
			"renvoie les versions plus récentes que la dernière vue, la plus récente en premier",
			function()
				local result = PatchNotes.unseen(data, "0.1.0")
				expect(#result).to.equal(2)
				expect(result[1].version).to.equal("0.10.0")
				expect(result[2].version).to.equal("0.2.0")
			end
		)

		it("renvoie tout quand aucune version n'a été vue", function()
			expect(#PatchNotes.unseen(data, nil)).to.equal(3)
			expect(#PatchNotes.unseen(data, "")).to.equal(3)
		end)

		it("renvoie tout quand la version vue est invalide", function()
			expect(#PatchNotes.unseen(data, "n'importe quoi")).to.equal(3)
		end)

		it("ne renvoie rien quand la dernière version est déjà vue", function()
			expect(#PatchNotes.unseen(data, "0.10.0")).to.equal(0)
		end)

		it("ne modifie pas les données fournies", function()
			PatchNotes.unseen(data, "0.1.0")
			expect(data[1].version).to.equal("0.1.0")
			expect(data[3].version).to.equal("0.10.0")
		end)

		it("ignore les entrées à version invalide", function()
			local mixed = { entry("0.1.0"), entry("oups") }
			expect(#PatchNotes.unseen(mixed, nil)).to.equal(1)
		end)
	end)

	describe("PatchNotes.validate", function()
		it("accepte les données réelles de PatchNotesData", function()
			local errors = PatchNotes.validate(PatchNotesData)
			expect(#errors).to.equal(0)
		end)

		it("signale une version invalide", function()
			expect(#PatchNotes.validate({ entry("1.0") })).to.equal(1)
		end)

		it("signale une version en double", function()
			expect(#PatchNotes.validate({ entry("1.0.0"), entry("1.0.0") })).to.equal(1)
		end)

		it("signale une date mal formée", function()
			local bad = entry("1.0.0")
			bad.date = "09/12/2026"
			expect(#PatchNotes.validate({ bad })).to.equal(1)
		end)

		it("signale un type de section inconnu", function()
			local bad = entry("1.0.0")
			bad.sections[1].kind = "secret"
			expect(#PatchNotes.validate({ bad })).to.equal(1)
		end)

		it("signale une ligne de plus de 160 caractères", function()
			local bad = entry("1.0.0", { string.rep("a", 161) })
			expect(#PatchNotes.validate({ bad })).to.equal(1)
		end)

		it("accepte une ligne d'exactement 160 caractères", function()
			local ok = entry("1.0.0", { string.rep("a", 160) })
			expect(#PatchNotes.validate({ ok })).to.equal(0)
		end)

		it("signale une section sans ligne", function()
			local bad = entry("1.0.0", {})
			expect(#PatchNotes.validate({ bad })).to.equal(1)
		end)
	end)

	describe("PatchNotes.format", function()
		it("commence par la ligne d'en-tête de la version", function()
			local lines = PatchNotes.format(entry("0.1.0"))
			expect(lines[1]).to.equal("Version 0.1.0 (2026-12-09) : Version 0.1.0")
		end)

		it("affiche le libellé français de chaque section, puis ses lignes", function()
			local lines = PatchNotes.format(entry("0.1.0", { "Premier", "Second" }))
			expect(lines[2]).to.equal("Ajouts :")
			expect(lines[3]).to.equal("  - Premier")
			expect(lines[4]).to.equal("  - Second")
		end)

		it("résume les lignes au-delà de la limite", function()
			local items = { "un", "deux", "trois", "quatre" }
			local lines = PatchNotes.format(entry("0.1.0", items), 2)
			expect(lines[#lines]).to.equal("  … et 2 autres")
			expect(countLines(lines)).to.equal(5)
		end)

		it("utilise le singulier pour une seule ligne masquée", function()
			local lines = PatchNotes.format(entry("0.1.0", { "un", "deux" }), 1)
			expect(lines[#lines]).to.equal("  … et 1 autre")
		end)

		it("applique la limite par défaut quand elle est absente ou invalide", function()
			local items = {}
			for i = 1, 10 do
				items[i] = "ligne " .. i
			end
			local defaultLines = PatchNotes.format(entry("0.1.0", items))
			expect(countLines(defaultLines)).to.equal(1 + 1 + PatchNotes.DEFAULT_MAX_LINES + 1)
			local invalidLines = PatchNotes.format(entry("0.1.0", items), 0)
			expect(countLines(invalidLines)).to.equal(1 + 1 + PatchNotes.DEFAULT_MAX_LINES + 1)
		end)

		it("refuse de mettre en forme une version invalide", function()
			local lines = PatchNotes.format(entry("pas-une-version"))
			expect(lines[1]).to.equal("Note de patch invalide.")
		end)

		it("formate la note initiale sans erreur", function()
			local lines = PatchNotes.format(PatchNotes.latest(PatchNotesData), 8)
			expect(lines[1]).to.equal(
				"Version 0.1.0 (2026-12-09) : Première version jouable (test fermé)"
			)
		end)
	end)

	describe("PatchNotesData (version initiale 0.1.0)", function()
		it("contient exactement une version, la 0.1.0", function()
			expect(#PatchNotesData).to.equal(1)
			expect(PatchNotesData[1].version).to.equal("0.1.0")
		end)

		it("compte au moins 12 lignes de nouveautés, corrections et équilibrage", function()
			local total = 0
			for _, section in PatchNotesData[1].sections do
				total += #section.items
			end
			expect(total >= 12).to.equal(true)
		end)

		it("couvre les trois types de section", function()
			local kinds = {}
			for _, section in PatchNotesData[1].sections do
				kinds[section.kind] = true
			end
			expect(kinds["ajouts"]).to.equal(true)
			expect(kinds["corrections"]).to.equal(true)
			expect(kinds["equilibrage"]).to.equal(true)
		end)
	end)
end
