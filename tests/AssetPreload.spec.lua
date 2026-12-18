--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AssetPreload = Loader.load("logic", "AssetPreload")

local function context(zone: string?, equipped: { string }?): any
	local set = {}
	for _, id in equipped or {} do
		set[id] = true
	end
	return { zone = zone, equipped = set }
end

-- Liste de `count` assets d'une famille, identifiants numérotés pour rester triables.
local function many(prefix: string, count: number, kind: string, zone: string?): { any }
	local list = {}
	for index = 1, count do
		table.insert(
			list,
			{ id = `{prefix}_{string.format("%03d", index)}`, kind = kind, zone = zone }
		)
	end
	return list
end

local function allIds(batches: { any }): { string }
	local ids = {}
	for _, batch in batches do
		for _, id in batch.ids do
			table.insert(ids, id)
		end
	end
	return ids
end

local function contains(list: { string }, id: string): boolean
	return table.find(list, id) ~= nil
end

return function()
	describe("priorités", function()
		it("place l'interface et les sons de combat en priorité 1", function()
			expect(AssetPreload.priorityOf({ id = "ui_bouton", kind = "ui" }, context("rives"))).to.equal(
				1
			)
			expect(AssetPreload.priorityOf({ id = "coup_1", kind = "combat" }, context("rives"))).to.equal(
				1
			)
		end)

		it("place l'arme équipée en priorité 1 et l'arme rangée en priorité 3", function()
			local entry = { id = "epee_rouillee", kind = "arme" }
			expect(AssetPreload.priorityOf(entry, context("rives", { "epee_rouillee" }))).to.equal(
				1
			)
			expect(AssetPreload.priorityOf(entry, context("rives", {}))).to.equal(3)
		end)

		it("place un asset de la zone courante en priorité 2", function()
			local entry = { id = "decor_rives", kind = "modele", zone = "rives" }
			expect(AssetPreload.priorityOf(entry, context("rives"))).to.equal(2)
		end)

		it("ne donne pas la priorité de zone à un asset d'une autre zone", function()
			local entry = { id = "decor_sylve", kind = "modele", zone = "sylve_grise" }
			expect(AssetPreload.priorityOf(entry, context("rives"))).to.equal(3)
		end)

		it("force la priorité 1 si l'asset est marqué critique", function()
			local entry = { id = "musique_menu", kind = "musique", critical = true }
			expect(AssetPreload.priorityOf(entry, context("rives"))).to.equal(1)
		end)
	end)

	describe("découpage en lots", function()
		it("range les lots par priorité, du critique au reste", function()
			local manifest = {
				{ id = "decor_loin", kind = "modele", zone = "col_noir" },
				{ id = "ui_panneau", kind = "ui" },
				{ id = "decor_ici", kind = "modele", zone = "rives" },
			}
			local batches = AssetPreload.plan(manifest, context("rives"))
			expect(batches[1].priority).to.equal(1)
			expect(batches[1].ids[1]).to.equal("ui_panneau")
			expect(batches[2].priority).to.equal(2)
			expect(batches[3].priority).to.equal(3)
		end)

		it("ne dépasse jamais 25 assets par lot", function()
			local batches = AssetPreload.plan(many("texture", 60, "texture", nil), context("rives"))
			for _, batch in batches do
				expect(#batch.ids <= AssetPreload.BATCH_SIZE).to.be.ok()
			end
		end)

		it("découpe 60 assets de même priorité en 25, 25 et 10", function()
			local batches = AssetPreload.plan(many("texture", 60, "texture", nil), context("rives"))
			expect(#batches).to.equal(3)
			expect(#batches[1].ids).to.equal(25)
			expect(#batches[2].ids).to.equal(25)
			expect(#batches[3].ids).to.equal(10)
		end)

		it("ne mélange jamais deux priorités dans un même lot", function()
			local manifest = {}
			for _, item in many("ui", 3, "ui", nil) do
				table.insert(manifest, item)
			end
			for _, item in many("decor", 3, "modele", "rives") do
				table.insert(manifest, item)
			end
			local batches = AssetPreload.plan(manifest, context("rives"))
			expect(#batches).to.equal(2)
			expect(batches[1].priority).to.equal(1)
			expect(batches[2].priority).to.equal(2)
		end)

		it("trie les identifiants de façon déterministe", function()
			local manifest = { { id = "b", kind = "texture" }, { id = "a", kind = "texture" } }
			local batches = AssetPreload.plan(manifest, context(nil))
			expect(batches[1].ids[1]).to.equal("a")
			expect(batches[1].ids[2]).to.equal("b")
		end)

		it("donne le même plan quel que soit l'ordre d'entrée", function()
			local forward = { { id = "x", kind = "ui" }, { id = "y", kind = "texture" } }
			local backward = { { id = "y", kind = "texture" }, { id = "x", kind = "ui" } }
			local first = allIds(AssetPreload.plan(forward, context("rives")))
			local second = allIds(AssetPreload.plan(backward, context("rives")))
			expect(first[1]).to.equal(second[1])
			expect(first[2]).to.equal(second[2])
		end)

		it("ignore les entrées mal formées et les doublons", function()
			local manifest = {
				{ id = "ok", kind = "ui" },
				{ id = "ok", kind = "ui" },
				{ id = "", kind = "ui" },
				{ kind = "ui" },
				"texte",
				42,
			}
			local ids = allIds(AssetPreload.plan(manifest, context("rives")))
			expect(#ids).to.equal(1)
			expect(ids[1]).to.equal("ok")
		end)

		it("renvoie aucun lot pour un manifeste vide", function()
			expect(#AssetPreload.plan({}, context("rives"))).to.equal(0)
		end)

		it("garde chaque asset valide exactement une fois", function()
			local manifest = many("son", 30, "sfx", "rives")
			local ids = allIds(AssetPreload.plan(manifest, context("rives")))
			expect(#ids).to.equal(30)
			expect(contains(ids, "son_030")).to.be.ok()
		end)
	end)

	describe("repli", function()
		it("donne un repli silencieux pour les sons", function()
			expect(AssetPreload.fallbackFor("sfx")).to.equal("silence")
			expect(AssetPreload.fallbackFor("musique")).to.equal("silence")
		end)

		it("donne une forme neutre pour un modèle indisponible", function()
			expect(AssetPreload.fallbackFor("modele")).to.equal("boite_neutre")
		end)

		it("donne une texture unie pour une texture indisponible", function()
			expect(AssetPreload.fallbackFor("texture")).to.equal("texture_unie")
		end)

		it("prend le silence pour une famille inconnue ou invalide", function()
			expect(AssetPreload.fallbackFor("inconnu")).to.equal("silence")
			expect(AssetPreload.fallbackFor(nil)).to.equal("silence")
		end)
	end)

	describe("délai d'abandon", function()
		it("ne donne pas expiré avant 8 s", function()
			expect(AssetPreload.isExpired(100, 107.9)).to.never.equal(true)
		end)

		it("donne expiré à 8 s", function()
			expect(AssetPreload.isExpired(100, 108)).to.be.ok()
		end)

		it("considère expiré un instant invalide, pour ne pas attendre", function()
			expect(AssetPreload.isExpired(0 / 0, 5)).to.be.ok()
			expect(AssetPreload.isExpired(0, nil)).to.be.ok()
		end)
	end)

	describe("avancement", function()
		it("vaut 0 au départ", function()
			expect(AssetPreload.progress({ total = 10, loaded = 0, failed = 0 })).to.equal(0)
		end)

		it("compte les échecs comme traités", function()
			expect(AssetPreload.progress({ total = 10, loaded = 6, failed = 4 })).to.equal(1)
		end)

		it("vaut 1 quand il n'y a rien à charger", function()
			expect(AssetPreload.progress({ total = 0, loaded = 0, failed = 0 })).to.equal(1)
		end)

		it("reste entre 0 et 1 même avec des compteurs incohérents", function()
			expect(AssetPreload.progress({ total = 4, loaded = 9, failed = 2 })).to.equal(1)
			expect(AssetPreload.progress({ total = 4, loaded = -3, failed = 0 })).to.equal(0)
		end)

		it("suit la proportion chargée", function()
			expect(AssetPreload.progress({ total = 8, loaded = 3, failed = 1 })).to.be.near(0.5)
		end)
	end)
end
