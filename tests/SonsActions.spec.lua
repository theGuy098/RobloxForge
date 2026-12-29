--!nocheck
-- Toute clé de son demandée dans src existe. Relit les sources avec Lune ; dans Studio le relevé est sauté.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Events = Loader.load("logic", "AudioEvents")
local Data = Loader.load("data", "AudioEventsData")
local SfxData = Loader.load("data", "SfxData")
local Assets = Loader.load("data", "AudioAssets")

local function sources(): { string }
	local out = {}
	if game ~= nil then
		return out
	end
	local fs = (require :: any)("@lune/fs")
	local function walk(path)
		for _, name in fs.readDir(path) do
			local child = `{path}/{name}`
			if fs.isDir(child) then
				walk(child)
			elseif string.match(name, "%.lua$") then
				table.insert(out, fs.readFile(child))
			end
		end
	end
	walk("src")
	return out
end

local function asked(pattern: string): { string }
	local found = {}
	for _, text in sources() do
		for key in string.gmatch(text, pattern) do
			table.insert(found, key)
		end
	end
	return found
end

return function()
	it("les bruitages de combat et de menu demandés existent", function()
		-- `sound` désigne aussi une clé de CuisineData.sounds (gestes de cuisine).
		local cooking = Loader.load("data", "CuisineData").sounds
		for _, pattern in
			{
				'SfxController%.combat%(%s*"(%a+)"',
				'%f[%a]sound%(context, "(%a+)"',
				'%f[%a]sound = "(%a+)",',
				'%f[%a]sounds = "(%a+)"',
			}
		do
			for _, key in asked(pattern) do
				-- HitFeelData `sound` désigne une recette de combat ; les replis désignent un son.
				local known = SfxData.combat[key] or SfxData.sounds[key] or cooking[key]
				expect(known and key or `inconnu : {key}`).to.equal(key)
			end
		end
		for _, key in asked("SfxData%.ui%.(%a+)") do
			expect(SfxData.ui[key]).to.be.ok()
		end
	end)

	it("les événements nommés demandés existent", function()
		for _, pattern in
			{
				'SfxController%.action%(%s*"([%a_%.]+)"',
				'jouerSon%(%s*"([%a_%.]+)"',
				'%f[%a]son = "([%a_]+%.[%a_]+)"',
				'"(%a+%.[%a_]+)", nil, true%)',
			}
		do
			for _, key in asked(pattern) do
				expect(Data.events[key]).to.be.ok()
			end
		end
		for _, key in asked('sound = "(donjon_[%a_]+)"') do
			expect(Data.events[Events.cooking(key)]).to.be.ok()
		end
		if game == nil then
			local Cuisine = Loader.load("data", "CuisineData")
			local Forge = Loader.load("data", "ForgeGestesData")
			for _, name in Cuisine.sounds do
				expect(Data.events[Events.cooking(name)]).to.be.ok()
			end
			for _, name in Forge.sons do
				expect(Data.events[name]).to.be.ok()
			end
		end
	end)

	it("chaque réaction du serveur désigne un événement déclaré", function()
		local memory = {}
		local function play(remote, payload)
			local name = Events.reaction(remote, payload, memory)
			if name then
				expect(Data.events[name]).to.be.ok()
			end
			return name
		end
		expect(play("DeathState", {})).to.equal("joueur.mort")
		expect(play("AchievementUnlocked", {})).to.equal("ui.succes")
		expect(play("ChestOpened", {})).to.equal("coffre.ouvrir")
		expect(play("PlayFinisher", {})).to.equal("combat.finisher")
		expect(play("LootReceived", { ecus = 3, materials = {}, equipment = {} })).to.equal(nil)
		expect(play("LootReceived", { materials = { { count = 2 } } })).to.equal("butin.objet")
		for _, phase in { "attente", "touche", "prise", "casse", "echappe", "echappee", "trop_tot" } do
			expect(play("PecheEtat", { phase = phase })).to.be.ok()
		end
		expect(play("PecheEtat", { phase = "trop_tot" })).to.equal(nil)
		for _, kind in { "minerai", "arbre", "herbe", "champignon", "champ", "berge", "verger" } do
			expect(Data.events[Events.prompt(kind)]).to.be.ok()
		end
		expect(Events.prompt(nil)).to.equal("ui.interagir")
	end)

	it("les huit monstres du Val ont une voix, et une réplique sonne", function()
		local count = 0
		for id, bete in Data.betes do
			count += 1
			expect(Events.bete(id)).to.be.ok()
			expect(bete.pitch >= 0.5 and bete.pitch <= 2).to.equal(true)
			expect(bete.volume > 0 and bete.volume <= 1).to.equal(true)
			if bete.repli then
				expect(SfxData.sounds[bete.repli]).to.be.ok()
			end
		end
		expect(count).to.equal(8)
		if game == nil then
			local Reperes = Loader.load("data", "ReperesMonstresData")
			for _, id in Reperes.regions.val_d_aube.especes do
				expect(Events.bete(id)).to.be.ok()
			end
		end
		expect(Events.bete("inconnu")).to.equal(nil)
		local cue = Events.withoutSound(SfxData.monsters.attack, "splat")
		expect(#cue).to.equal(#SfxData.monsters.attack - 1)
		local node = { ok = true, text = "bonjour" }
		expect(Events.reaction("DialogueNode", node, {})).to.equal("dialogue.replique")
		expect(Events.reaction("DialogueNode", { ok = true, ended = true }, {})).to.equal(nil)
	end)

	it("l'ambiance ne prend que la moitié des voix du téléphone", function()
		local max = SfxData.limits.mobile.maxVoices
		expect(SfxData.canPlay(true, 0, max // 2, false, true)).to.equal(false)
		expect(SfxData.canPlay(true, 0, max // 2, false)).to.equal(true)
		expect(SfxData.canPlay(true, 0, max, true)).to.equal(true)
	end)

	it("le sac ne sonne qu'au changement", function()
		local memory = {}
		local function forge(items, materials, ecus, weapon)
			return Events.reaction("ForgeChanged", {
				items = items,
				materials = { { count = materials } },
				ecus = ecus,
				equippedWeaponId = weapon,
			}, memory)
		end
		expect(forge({ {} }, 5, 10, "a")).to.equal(nil)
		expect(forge({ {} }, 5, 10, "a")).to.equal(nil)
		expect(forge({ {}, {} }, 2, 10, "a")).to.equal("forge.fini")
		expect(forge({ {}, {} }, 1, 10, "a")).to.equal("forge.marteau")
		expect(forge({ {}, {} }, 1, 10, "b")).to.equal("equip.objet")
		expect(forge({ {}, {}, {} }, 1, 4, "b")).to.equal("ui.achat")
		local function craft(count, ecus)
			return Events.reaction(
				"CraftingChanged",
				{ consumables = { { count = count } }, materials = {}, ecus = ecus },
				memory
			)
		end
		expect(craft(1, 10)).to.equal(nil)
		expect(craft(2, 10)).to.equal("artisanat.fait")
		expect(craft(1, 10)).to.equal("objet.boire")
		expect(craft(2, 4)).to.equal("ui.achat")
	end)

	it("les fichiers cités sont connus et un identifiant vide reste muet sans erreur", function()
		for _, event in Data.events do
			for _, file in event.files or {} do
				expect(Assets.files[file]).to.be.ok()
			end
		end
		expect(Events.resolve("repas.manger", 0).kind).to.equal("native")
		Assets.ids.act_manger = "rbxassetid://1"
		expect(Events.resolve("repas.manger", 0).kind).to.equal("file")
		Assets.ids.act_manger = ""
		expect(Events.resolve("repas.manger", 0).kind).to.equal("native")
		Assets.ids.act_manger = nil
		for index = 1, 4 do
			for _, family in { "herbe", "terre", "pierre", "bois", "eau" } do
				expect(Assets.files[Assets.stepName(`step_{family}_{index}`)]).to.be.ok()
			end
		end
	end)
end
