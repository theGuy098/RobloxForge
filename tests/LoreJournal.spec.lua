--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LoreJournal = Loader.load("logic", "LoreJournal")
local Bestiary = Loader.load("data", "Bestiary")

return function()
	-- Catalogue réel : le bestiaire complet, sans entrée supplémentaire.
	local catalog = LoreJournal.catalog(Bestiary)

	-- Nombre d'espèces et de boss du Bestiary, compté directement dans les données.
	local function countSpeciesAndBosses()
		local count = 0
		for _, zone in Bestiary.zones do
			count += #zone.species + #(zone.bosses or {})
		end
		return count
	end

	-- Tous les déblocages du catalogue, pour les tests de taille et d'aller-retour.
	local function unlockAll(cat)
		local state = LoreJournal.emptyState()
		for _, entry in cat.entries do
			state = (LoreJournal.unlock(state, entry.id, cat))
		end
		return state
	end

	describe("catalogue du bestiaire", function()
		it("crée une entrée par espèce et par boss, sans problème", function()
			local _, problems = LoreJournal.catalog(Bestiary)
			expect(#problems).to.equal(0)
			expect(#catalog.entries).to.equal(countSpeciesAndBosses())
		end)

		it("range les entrées par identifiant, avec un index cohérent", function()
			local consistent = true
			for position, entry in catalog.entries do
				if catalog.index[entry.id] ~= position then
					consistent = false
				end
				if position > 1 and catalog.entries[position - 1].id >= entry.id then
					consistent = false
				end
			end
			expect(consistent).to.equal(true)
		end)

		it("donne à chaque entrée la zone de chasse comme habitat", function()
			local zone = Bestiary.zones[1]
			local species = zone.species[1]
			local entry = catalog.byId["monstre:" .. species.id]
			expect(entry.habitat).to.equal(zone.name)
			expect(entry.name).to.equal(species.name)
			expect(entry.category).to.equal("bestiaire")
		end)

		it("reprend la silhouette, les niveaux et la taille de l'espèce dans le texte", function()
			local zone = Bestiary.zones[1]
			local species = zone.species[1]
			local note = catalog.byId["monstre:" .. species.id].note
			expect(string.find(note, species.silhouette, 1, true)).to.be.ok()
			expect(string.find(note, tostring(zone.minLevel), 1, true)).to.be.ok()
			expect(string.find(note, tostring(zone.maxLevel), 1, true)).to.be.ok()
			expect(string.find(note, string.format("%.1f", species.size), 1, true)).to.be.ok()
		end)

		it("donne au boss le niveau de la zone plus le décalage du Bestiary", function()
			local zone, boss
			for _, candidate in Bestiary.zones do
				if candidate.bosses ~= nil and #candidate.bosses > 0 then
					zone = candidate
					boss = candidate.bosses[1]
					break
				end
			end
			expect(boss).to.be.ok()
			local level = tostring(zone.maxLevel + Bestiary.bossLevelOffset)
			expect(string.find(catalog.byId["monstre:" .. boss.id].note, level, 1, true)).to.be.ok()
		end)

		it("cite la variante d'un boss par le nom de son espèce, sans rien inventer", function()
			local found = nil
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses or {} do
					if boss.variantOf ~= nil then
						found = boss
						break
					end
				end
				if found ~= nil then
					break
				end
			end
			expect(found).to.be.ok()
			local note = catalog.byId["monstre:" .. found.id].note
			expect(string.find(note, "Variante de", 1, true)).to.be.ok()
		end)

		it("génère le même catalogue à chaque appel", function()
			local again = LoreJournal.catalog(Bestiary)
			expect(#again.entries).to.equal(#catalog.entries)
			expect(again.entries[1].note).to.equal(catalog.entries[1].note)
		end)

		it("relie chaque espèce à ses entrées par monstre", function()
			local species = Bestiary.zones[1].species[1]
			local linked = LoreJournal.entriesFor(species.id, catalog)
			expect(#linked).to.equal(1)
			expect(linked[1].id).to.equal("monstre:" .. species.id)
		end)
	end)

	describe("entrées fournies par l'appelant", function()
		local lieu = {
			id = "lieu_aureval",
			category = "lieux",
			name = "Auréval",
			note = "Capitale posée sur le plateau central.",
		}

		it("ajoute une entrée valide au catalogue", function()
			local extended, problems = LoreJournal.catalog(Bestiary, { lieu })
			expect(#problems).to.equal(0)
			expect(extended.byId.lieu_aureval.name).to.equal("Auréval")
		end)

		it("refuse un identifiant déjà utilisé", function()
			local clash = {
				id = "monstre:" .. Bestiary.zones[1].species[1].id,
				category = "lieux",
				name = "X",
				note = "Y",
			}
			local extended, problems = LoreJournal.catalog(Bestiary, { clash })
			expect(#problems).to.equal(1)
			expect(#extended.entries).to.equal(#catalog.entries)
		end)

		it("refuse une catégorie inconnue", function()
			local bad = { id = "bizarre", category = "recettes", name = "X", note = "Y" }
			local _, problems = LoreJournal.catalog(Bestiary, { bad })
			expect(#problems).to.equal(1)
		end)

		it("réserve la catégorie bestiaire aux données du Bestiary", function()
			local bad = { id = "faux_monstre", category = "bestiaire", name = "X", note = "Y" }
			local _, problems = LoreJournal.catalog(Bestiary, { bad })
			expect(#problems).to.equal(1)
		end)

		it("refuse une entrée sans nom ni texte", function()
			local bad = { id = "vide", category = "livres", name = "", note = "" }
			local _, problems = LoreJournal.catalog(Bestiary, { bad })
			expect(#problems).to.equal(1)
		end)
	end)

	describe("normalisation", function()
		it("ignore la casse et les accents", function()
			expect(LoreJournal.normalize("Brèchemoulin")).to.equal("brechemoulin")
		end)

		it("traite les majuscules accentuées et les ligatures", function()
			expect(LoreJournal.normalize("ÉTÉ Œuf")).to.equal("ete oeuf")
		end)

		it("remplace l'apostrophe typographique par la droite", function()
			expect(LoreJournal.normalize("Auréval’s")).to.equal("aureval's")
		end)

		it("réduit les espaces multiples", function()
			expect(LoreJournal.normalize("a   b")).to.equal("a b")
		end)
	end)

	describe("déblocage et progression", function()
		it("débloque une entrée sans modifier l'état reçu", function()
			local empty = LoreJournal.emptyState()
			local id = catalog.entries[1].id
			local nextState, changed, reason = LoreJournal.unlock(empty, id, catalog)
			expect(changed).to.equal(true)
			expect(reason).to.equal(nil)
			expect(LoreJournal.isUnlocked(nextState, id)).to.equal(true)
			expect(LoreJournal.isUnlocked(empty, id)).to.equal(false)
		end)

		it("refuse un second déblocage de la même entrée", function()
			local id = catalog.entries[1].id
			local once = LoreJournal.unlock(LoreJournal.emptyState(), id, catalog)
			local _, changed, reason = LoreJournal.unlock(once, id, catalog)
			expect(changed).to.equal(false)
			expect(reason).to.equal("already_unlocked")
		end)

		it("refuse une entrée inconnue", function()
			local _, changed, reason =
				LoreJournal.unlock(LoreJournal.emptyState(), "inconnue", catalog)
			expect(changed).to.equal(false)
			expect(reason).to.equal("entry_unknown")
		end)

		it("donne l'avancement de chaque catégorie, même vide", function()
			local progress = LoreJournal.progress(LoreJournal.emptyState(), catalog)
			expect(progress.bestiaire.total).to.equal(#catalog.entries)
			expect(progress.bestiaire.unlocked).to.equal(0)
			expect(progress.livres.total).to.equal(0)
		end)

		it("compte les déblocages dans la bonne catégorie", function()
			local state =
				LoreJournal.unlock(LoreJournal.emptyState(), catalog.entries[1].id, catalog)
			local progress = LoreJournal.progress(state, catalog)
			expect(progress.bestiaire.unlocked).to.equal(1)
		end)
	end)

	describe("liste, recherche et tri", function()
		it("trie par nom normalisé", function()
			local listing = LoreJournal.list(unlockAll(catalog), catalog)
			local ordered = true
			for index = 2, #listing do
				local previous = LoreJournal.normalize(listing[index - 1].entry.name)
				local current = LoreJournal.normalize(listing[index].entry.name)
				if previous > current then
					ordered = false
				end
			end
			expect(ordered).to.equal(true)
		end)

		it("ne cherche que dans les entrées débloquées", function()
			local withLieu, _ = LoreJournal.catalog(Bestiary, {
				{
					id = "lieu_aureval",
					category = "lieux",
					name = "Auréval",
					note = "Capitale posée sur le plateau central.",
				},
			})
			local hidden =
				LoreJournal.list(LoreJournal.emptyState(), withLieu, { query = "aureval" })
			expect(#hidden).to.equal(0)
			local state = LoreJournal.unlock(LoreJournal.emptyState(), "lieu_aureval", withLieu)
			local found = LoreJournal.list(state, withLieu, { query = "AUREVAL" })
			expect(#found).to.equal(1)
			expect(found[1].entry.id).to.equal("lieu_aureval")
		end)

		it("filtre par catégorie", function()
			local listing =
				LoreJournal.list(unlockAll(catalog), catalog, { category = "bestiaire" })
			expect(#listing).to.equal(#catalog.entries)
			expect(#LoreJournal.list(unlockAll(catalog), catalog, { category = "livres" })).to.equal(
				0
			)
		end)

		it("signale pour chaque élément s'il est débloqué", function()
			local id = catalog.entries[1].id
			local state = LoreJournal.unlock(LoreJournal.emptyState(), id, catalog)
			local listing = LoreJournal.list(state, catalog)
			local unlockedCount = 0
			for _, item in listing do
				if item.unlocked then
					unlockedCount += 1
				end
			end
			expect(unlockedCount).to.equal(1)
		end)

		it("trie par catégorie puis par nom quand on le demande", function()
			local extended = LoreJournal.catalog(Bestiary, {
				{
					id = "lieu_gue",
					category = "lieux",
					name = "Gué",
					note = "Un passage peu profond.",
				},
			})
			local listing = LoreJournal.list(unlockAll(extended), extended, { sort = "category" })
			local rank = {}
			for position, name in LoreJournal.CATEGORIES do
				rank[name] = position
			end
			local grouped = true
			for index = 2, #listing do
				if
					rank[listing[index - 1].entry.category] > rank[listing[index].entry.category]
				then
					grouped = false
				end
			end
			expect(grouped).to.equal(true)
			expect(listing[#listing].entry.category).to.equal("lieux")
		end)
	end)

	describe("sérialisation compacte", function()
		it("écrit un préfixe de version suivi d'un caractère par six entrées", function()
			local text = LoreJournal.serialize(LoreJournal.emptyState(), catalog)
			expect(string.sub(text, 1, 3)).to.equal("L1:")
			expect(#text).to.equal(3 + math.ceil(#catalog.entries / 6))
		end)

		it("tient tout le bestiaire débloqué en moins de 3 Ko", function()
			local text = LoreJournal.serialize(unlockAll(catalog), catalog)
			expect(#text).to.be.lessThan(3072)
		end)

		it("relit exactement ce qui a été écrit", function()
			local state = LoreJournal.emptyState()
			for position = 1, #catalog.entries, 7 do
				state = (LoreJournal.unlock(state, catalog.entries[position].id, catalog))
			end
			local text = LoreJournal.serialize(state, catalog)
			local restored, reason = LoreJournal.deserialize(text, catalog)
			expect(reason).to.equal(nil)
			for _, entry in catalog.entries do
				expect(LoreJournal.isUnlocked(restored, entry.id)).to.equal(
					LoreJournal.isUnlocked(state, entry.id)
				)
			end
		end)

		it("relit le bestiaire entièrement débloqué", function()
			local full = unlockAll(catalog)
			local restored = LoreJournal.deserialize(LoreJournal.serialize(full, catalog), catalog)
			local count = 0
			for _, entry in catalog.entries do
				if LoreJournal.isUnlocked(restored, entry.id) then
					count += 1
				end
			end
			expect(count).to.equal(#catalog.entries)
		end)

		it("est déterministe : même état, même texte", function()
			local state = unlockAll(catalog)
			expect(LoreJournal.serialize(state, catalog)).to.equal(
				LoreJournal.serialize(state, catalog)
			)
		end)

		it("refuse un texte d'un autre format", function()
			local _, reason = LoreJournal.deserialize("L9:AAAA", catalog)
			expect(reason).to.equal("format_inconnu")
		end)

		it("refuse une longueur qui ne correspond pas au catalogue", function()
			local _, reason = LoreJournal.deserialize("L1:AA", catalog)
			expect(reason).to.equal("longueur_invalide")
		end)

		it("refuse un caractère hors de l'alphabet", function()
			local body = string.rep("A", math.ceil(#catalog.entries / 6) - 1) .. "!"
			local _, reason = LoreJournal.deserialize("L1:" .. body, catalog)
			expect(reason).to.equal("caractere_invalide")
		end)
	end)
end
