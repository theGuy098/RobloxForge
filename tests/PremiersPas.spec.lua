--!nocheck
-- Premiers pas (drapeau `premiersPas`) : une phrase par système, une fois, jamais en combat ni par-dessus un autre
-- avis ; gardée dans le profil.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PremiersPas = Loader.load("logic", "PremiersPas")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")

local function textes()
	if game ~= nil then
		return (require :: any)(game:GetService("ReplicatedStorage").Shared.data.textes.PremiersPas)
	end
	return (require :: any)("../src/shared/data/textes/PremiersPas")
end

local function prete()
	local file = PremiersPas.new()
	PremiersPas.load(file, {})
	return file
end

return function()
	describe("PremiersPas : textes", function()
		it("chaque phrase existe en français et en anglais, courte et en une ligne", function()
			local t = textes()
			for _, id in PremiersPas.IDS do
				for _, lang in { "fr", "en" } do
					local text = t[lang]["premiers_" .. id]
					expect(text ~= nil).to.equal(true)
					expect(utf8.len(text) <= 70).to.equal(true)
					expect(string.find(text, "\n") == nil).to.equal(true)
				end
			end
			for key in t.fr do
				expect(t.en[key] ~= nil).to.equal(true)
			end
		end)
	end)

	describe("PremiersPas : la file", function()
		it("ne dit rien avant d'avoir reçu le profil", function()
			local file = PremiersPas.new()
			PremiersPas.offer(file, "vu_forge", 0)
			expect(PremiersPas.step(file, 0, false, false)).to.never.be.ok()
			PremiersPas.load(file, {})
			expect(PremiersPas.step(file, 1, false, false)).to.equal("vu_forge")
		end)

		it("chaque phrase n'est dite qu'une fois", function()
			local file = prete()
			PremiersPas.offer(file, "vu_forge", 0)
			expect(PremiersPas.step(file, 0, false, false)).to.equal("vu_forge")
			local id, lue = PremiersPas.step(file, PremiersPas.VISIBLE, false, false)
			expect(id).to.never.be.ok()
			expect(lue).to.equal("vu_forge")
			PremiersPas.offer(file, "vu_forge", 100)
			expect(PremiersPas.step(file, 100, false, false)).to.never.be.ok()
		end)

		it("jamais en combat, ni juste après, ni par-dessus un autre avis", function()
			local file = prete()
			PremiersPas.offer(file, "vu_sac", 0)
			expect(PremiersPas.step(file, 0, true, false)).to.never.be.ok()
			expect(PremiersPas.step(file, 1, false, false)).to.never.be.ok()
			expect(PremiersPas.step(file, 10, false, true)).to.never.be.ok()
			expect(PremiersPas.step(file, 11, false, false)).to.equal("vu_sac")
		end)

		it("coupée avant d'être lue, elle revient ; lue, elle ne revient pas", function()
			local file = prete()
			PremiersPas.offer(file, "vu_sac", 0)
			PremiersPas.step(file, 0, false, false)
			local id, lue = PremiersPas.step(file, 1, true, false)
			expect(id).to.never.be.ok()
			expect(lue).to.never.be.ok()
			expect(PremiersPas.step(file, 10, false, false)).to.equal("vu_sac")
			local _, ensuite = PremiersPas.step(file, 14, false, true)
			expect(ensuite).to.equal("vu_sac")
		end)

		it("laisse un silence entre deux phrases et oublie une occasion trop vieille", function()
			local file = prete()
			PremiersPas.offer(file, "vu_forge", 0)
			PremiersPas.offer(file, "vu_sac", 0)
			expect(PremiersPas.step(file, 0, false, false)).to.equal("vu_sac")
			expect(PremiersPas.close(file, 2)).to.equal("vu_sac")
			expect(PremiersPas.step(file, 3, false, false)).to.never.be.ok()
			expect(PremiersPas.step(file, 2 + PremiersPas.GAP, false, false)).to.equal("vu_forge")
			PremiersPas.close(file, 30)
			PremiersPas.offer(file, "vu_peche", 30)
			expect(PremiersPas.step(file, 31 + PremiersPas.TTL, false, false)).to.never.be.ok()
		end)

		it("reconnaît le système d'une invite", function()
			local function avec(tag)
				return function(name)
					return name == tag
				end
			end
			expect(PremiersPas.fromPrompt(true, avec(""))).to.equal("vu_recolte")
			expect(PremiersPas.fromPrompt(false, avec("Forge"))).to.equal("vu_forge")
			expect(PremiersPas.fromPrompt(false, avec("Workstation"))).to.equal("vu_metiers")
			expect(PremiersPas.fromPrompt(false, avec("FeuCuisine"))).to.equal("vu_cuisine")
			expect(PremiersPas.fromPrompt(false, avec("Chest"))).to.never.be.ok()
		end)
	end)

	describe("PremiersPas : côté serveur", function()
		local function partie(allume)
			local Faux = (require :: any)("./support/FauxServeur")
			local ServerConfig = Loader.load("data", "ServerConfig")
			local features = ServerConfig.features
			local avant = { quests = features.quests, premiersPas = features.premiersPas }
			features.quests, features.premiersPas = true, allume
			local ok, result = pcall(function()
				local m = Faux.monde({
					services = {
						Lighting = { ClockTime = 12 },
						ServerStorage = { FindFirstChild = function() end },
					},
					doubles = {
						GameEvents = { emit = function() end, quest = function() end },
						NpcService = setmetatable({}, {
							__index = function()
								return function() end
							end,
						}),
					},
				})
				local data = Faux.profil(1)
				local joueur = m.joueur(1, data, 0, 5, 0)
				m.service("QuestService").start()
				m.avance(3)
				m.appelle(joueur, "TutorialSignal", "vu_forge")
				m.avance(1)
				return { data = data, etat = m.dernier(joueur, "QuestState") }
			end)
			features.quests, features.premiersPas = avant.quests, avant.premiersPas
			if not ok then
				error(result, 0)
			end
			return result
		end

		it("note la phrase lue quand le drapeau est allumé", function()
			if game ~= nil then
				return
			end
			local jeu = partie(true)
			expect(jeu.data.tutorial.done.vu_forge).to.equal(true)
		end)

		it("éteint : rien de plus dans le profil ni dans l'état envoyé", function()
			if game ~= nil then
				return
			end
			local jeu = partie(false)
			expect(jeu.data.tutorial.done.vu_forge).to.never.be.ok()
			if jeu.etat ~= nil then
				expect(jeu.etat.premiersPas).to.never.be.ok()
			end
		end)
	end)

	describe("PremiersPas : gardé dans le profil", function()
		it("survit à la sauvegarde sans toucher au tutoriel", function()
			local function horloge()
				return 0
			end
			local plan = TutorialPlan.new(TutorialData, nil, horloge)
			local avant = plan:current().id
			expect(plan:mark("vu_forge")).to.equal(true)
			expect(plan:mark("vu_forge")).to.equal(false)
			expect(plan:mark("deplacement")).to.equal(false)
			local repris = TutorialPlan.new(TutorialData, plan:serialize(), horloge)
			expect(repris:marks()[1]).to.equal("vu_forge")
			expect(#repris:marks()).to.equal(1)
			expect(repris:current().id).to.equal(avant)
		end)

		it("le serveur n'accepte que les phrases connues, jamais celle du retour", function()
			if game ~= nil then
				return
			end
			local fs = (require :: any)("@lune/fs")
			local remote = fs.readFile("src/shared/data/remotes/Quests.lua")
			for _, id in PremiersPas.IDS do
				local attendu = not PremiersPas.SESSION_ONLY[id]
				expect(string.find(remote, `"{id}"`, 1, true) ~= nil).to.equal(attendu)
			end
		end)
	end)
end
