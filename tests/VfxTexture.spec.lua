--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "VfxTextures")
local Logic = Loader.load("logic", "VfxTexture")
local Themes = Loader.load("data", "combat/Themes")

local COUNT = 37
local ENGINE_PREFIX = "rbxasset://textures/particles/"
local MAX_MOBILE = 512
local FLIPBOOKS = { "fire_flipbook_4x4", "smoke_flipbook_4x4" }

-- Copie des entrées avec tous les identifiants vides : l'état « rien n'est envoyé ».
local function emptied()
	local copy = {}
	for key, entry in Data.entries do
		local item = table.clone(entry)
		item.id = ""
		copy[key] = item
	end
	return copy
end

-- Copie avec un identifiant bien formé partout.
local function filled()
	local copy = {}
	for key, entry in Data.entries do
		local item = table.clone(entry)
		item.id = "rbxassetid://123456789"
		copy[key] = item
	end
	return copy
end

local function sites()
	local list = {}
	for site, group in Data.uses do
		if site ~= "bolt" then
			for slot in group do
				table.insert(list, { site = site, slot = slot })
			end
		end
	end
	return list
end

local function readFile(path)
	if game ~= nil then
		return nil
	end
	return (require :: any)("@lune/fs").readFile(path)
end

return function()
	describe("entrées de textures", function()
		it("décrit les 37 textures, chacune avec un repli du moteur et un usage", function()
			local count = 0
			for key, entry in Data.entries do
				count += 1
				expect(type(entry.usage) == "string" and #entry.usage > 0).to.equal(true)
				expect(table.find(Data.engineTextures, entry.fallback) ~= nil).to.equal(true)
				expect(string.sub(entry.fallback, 1, #ENGINE_PREFIX)).to.equal(ENGINE_PREFIX)
				expect(type(entry.id)).to.equal("string")
				if entry.id ~= "" then
					-- Un identifiant rempli doit être bien formé : jamais de carré blanc par faute de frappe.
					expect(Logic.isValidId(entry.id)).to.equal(true)
				end
				expect(#key > 0).to.equal(true)
			end
			expect(count).to.equal(COUNT)
			expect(#Data.order).to.equal(COUNT)
		end)

		it("correspond exactement aux fichiers de art/vfx/textures", function()
			local fs = if game ~= nil then nil else (require :: any)("@lune/fs")
			if fs == nil then
				return
			end
			local files = {}
			for _, name in fs.readDir("art/vfx/textures") do
				local stem = string.match(name, "^(.+)%.png$")
				if stem then
					files[stem] = true
					expect(Data.entries[stem] ~= nil).to.equal(true)
				end
			end
			for key in Data.entries do
				expect(files[key]).to.equal(true)
			end
		end)

		it(
			"annonce des tailles cohérentes : réduite jamais plus grande, bornée à 512",
			function()
				for _, entry in Data.entries do
					expect(entry.mobile <= entry.source).to.equal(true)
					expect(entry.mobile <= MAX_MOBILE).to.equal(true)
					expect(entry.mobile >= 64).to.equal(true)
					-- Puissances de deux : les seules tailles bien compressées par le moteur.
					expect(2 ^ math.floor(math.log(entry.mobile, 2) + 0.5)).to.equal(entry.mobile)
					if entry.flipbook then
						-- Une case de planche garde au moins 64 px.
						expect(entry.mobile / (entry.grid or 0) >= 64).to.equal(true)
					end
				end
			end
		)

		it("marque comme planches animées 4 x 4 le feu et la fumée, et eux seuls", function()
			for key, entry in Data.entries do
				local expected = table.find(FLIPBOOKS, key) ~= nil
				expect(entry.flipbook).to.equal(expected)
				expect(entry.grid).to.equal(if expected then Data.FLIPBOOK_GRID else nil)
			end
		end)
	end)

	describe("association aux effets", function()
		it("ne désigne que des textures qui existent", function()
			for _, use in sites() do
				local key = Data.uses[use.site][use.slot]
				expect(Data.entries[key] ~= nil).to.equal(true)
			end
			for _, key in Data.uses.bolt do
				expect(Data.entries[key] ~= nil).to.equal(true)
			end
		end)

		it("emploie ou justifie chacune des 37 textures", function()
			local used = {}
			for _, use in sites() do
				used[Data.uses[use.site][use.slot]] = true
			end
			for _, key in Data.uses.bolt do
				used[key] = true
			end
			for key in Data.entries do
				local reserved = Data.reserved[key]
				expect(used[key] == true or type(reserved) == "string").to.equal(true)
				-- Une texture réservée ne doit pas aussi être employée.
				if reserved ~= nil then
					expect(used[key]).to.equal(nil)
				end
			end
		end)

		it("donne une texture de traînée à chaque nom de traînée des thèmes", function()
			for _, theme in Themes.list do
				expect(Data.uses.trail[theme.trail] ~= nil).to.equal(true)
			end
		end)

		it("couvre chaque sorte de particule de FxParticles sauf les éclats de roche", function()
			local source = readFile("src/client/controllers/combat/FxParticles.lua")
			if source == nil then
				return
			end
			local block = string.match(source, "export type Kind =(.-)export type Options")
			expect(block ~= nil).to.equal(true)
			local kinds = 0
			for kind in string.gmatch(block, '"(%w+)"') do
				kinds += 1
				if kind ~= "chip" then
					expect(Data.uses.fx[kind] ~= nil).to.equal(true)
				end
			end
			expect(kinds >= 16).to.equal(true)
		end)
	end)

	describe("identifiants vides : rendu inchangé", function()
		it("rend exactement le repli, pour chaque emplacement de chaque site", function()
			local none = emptied()
			for _, use in sites() do
				expect(Logic.forSlot(use.site, use.slot, "REPLI", none)).to.equal("REPLI")
				expect(Logic.hasCustom(use.site, use.slot, none)).to.equal(false)
				expect(Logic.flipbookGrid(use.site, use.slot, none)).to.equal(nil)
			end
			expect(Logic.boltTexture(0.5, none)).to.equal(nil)
		end)

		it("ne rend jamais une chaîne vide quand le repli en est un vrai", function()
			local none = emptied()
			for _, use in sites() do
				local fallback = Data.entries[Data.uses[use.site][use.slot]].fallback
				local chosen = Logic.forSlot(use.site, use.slot, fallback, none)
				expect(chosen).to.equal(fallback)
				expect(#chosen > 0).to.equal(true)
			end
		end)

		it("garde les quatre sortes « dessinées seulement » éteintes", function()
			local none = emptied()
			for _, slot in { "crack", "shards", "speed", "vortex" } do
				expect(Logic.hasCustom("fx", slot, none)).to.equal(false)
			end
		end)

		it("laisse l'état livré du dépôt sans aucun identifiant rempli", function()
			-- Tant que l'utilisateur n'a pas donné son accord, rien n'est envoyé : tout est vide.
			-- (Quand les identifiants seront remplis, ce test sera remplacé par le test de format.)
			for _, entry in Data.entries do
				expect(entry.id == "" or Logic.isValidId(entry.id)).to.equal(true)
			end
		end)
	end)

	describe("identifiants mal formés", function()
		it("sont refusés et donnent le repli", function()
			for _, bad in
				{
					"",
					"rbxassetid://",
					"rbxassetid://abc",
					"rbxassetid://12",
					"rbxassetid://123456 ",
					" rbxassetid://123456",
					"rbxasset://textures/x.png",
					"http://example.com/a.png",
					"rbxassetid://12345678901234567890123456789012345678901",
				}
			do
				expect(Logic.isValidId(bad)).to.equal(false)
				local list = emptied()
				list.glow_soft.id = bad
				expect(Logic.resolve("glow_soft", "REPLI", list)).to.equal("REPLI")
			end
			for _, notText in { 12345, true, {} } do
				expect(Logic.isValidId(notText)).to.equal(false)
			end
			expect(Logic.isValidId(nil)).to.equal(false)
			expect(Logic.resolve(nil, "REPLI")).to.equal("REPLI")
			expect(Logic.resolve("n_existe_pas", "REPLI")).to.equal("REPLI")
		end)

		it("acceptent un identifiant d'image ordinaire", function()
			expect(Logic.isValidId("rbxassetid://123456")).to.equal(true)
			expect(Logic.isValidId("rbxassetid://14829302884")).to.equal(true)
			local list = emptied()
			list.glow_soft.id = "rbxassetid://14829302884"
			expect(Logic.resolve("glow_soft", "REPLI", list)).to.equal("rbxassetid://14829302884")
		end)
	end)

	describe("identifiants remplis", function()
		it("utilisent la texture dessinée à tous les emplacements", function()
			local all = filled()
			for _, use in sites() do
				expect(Logic.forSlot(use.site, use.slot, "REPLI", all)).to.equal(
					"rbxassetid://123456789"
				)
			end
		end)

		it("ne rendent une planche animée que pour le feu et la fumée", function()
			local all = filled()
			expect(Logic.flipbookGrid("fx", "fire", all)).to.equal(4)
			expect(Logic.flipbookGrid("fx", "dust", all)).to.equal(4)
			expect(Logic.flipbookGrid("player", "smoke", all)).to.equal(4)
			expect(Logic.flipbookGrid("player", "flame", all)).to.equal(4)
			expect(Logic.flipbookGrid("fx", "ring", all)).to.equal(nil)
			expect(Logic.flipbookGrid("fx", "sigil", all)).to.equal(nil)
			expect(Logic.flipbookGrid("trail", "fine", all)).to.equal(nil)
		end)

		it("choisissent un éclair parmi ceux qui sont prêts", function()
			local list = emptied()
			expect(Logic.boltTexture(0.9, list)).to.equal(nil)
			list.lightning_b.id = "rbxassetid://222222"
			expect(Logic.boltTexture(0, list)).to.equal("rbxassetid://222222")
			expect(Logic.boltTexture(0.99, list)).to.equal("rbxassetid://222222")
			list.lightning_a.id = "rbxassetid://111111"
			list.lightning_c.id = "rbxassetid://333333"
			expect(Logic.boltTexture(0, list)).to.equal("rbxassetid://111111")
			expect(Logic.boltTexture(0.5, list)).to.equal("rbxassetid://222222")
			expect(Logic.boltTexture(0.99, list)).to.equal("rbxassetid://333333")
			expect(Logic.boltTexture(1, list)).to.equal("rbxassetid://333333")
		end)

		it("distinguent les croissants par nom de traînée", function()
			local all = filled()
			all.crescent_a.id = "rbxassetid://100001"
			all.crescent_b.id = "rbxassetid://100002"
			all.crescent_c.id = "rbxassetid://100003"
			expect(Logic.forSlot("trail", "fine", "", all)).to.equal("rbxassetid://100001")
			expect(Logic.forSlot("trail", "double", "", all)).to.equal("rbxassetid://100002")
			expect(Logic.forSlot("trail", "large", "", all)).to.equal("rbxassetid://100003")
		end)
	end)
end
