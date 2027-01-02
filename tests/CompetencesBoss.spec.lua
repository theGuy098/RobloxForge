--!nocheck
-- Drapeaux pageCompetences et pageBoss : chances du butin, texte des compétences, boss connus côté serveur (faux
-- serveur), puis les vraies pages dans le Roblox simulé, contrôlées comme InterfaceMobile.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local BossButin = Loader.load("logic", "BossButin")
	local CompetenceTexte = Loader.load("logic", "CompetenceTexte")

	describe("butin affiché", function()
		it("trois tirages d'équipement, chacun 40 % du précédent", function()
			local chances = BossButin.equipmentChances()
			expect(#chances).to.equal(BossButin.TRIES)
			expect(chances[1]).to.equal(BossButin.EQUIP_CHANCE)
			expect(math.abs(chances[2] - chances[1] * BossButin.EQUIP_DECAY) < 1e-9).to.equal(true)
		end)
		it("fiche et matériaux uniques réunis", function()
			local rows = BossButin.drops(
				{ loot = { { material = "a", chance = 0.6, min = 2, max = 3 } } },
				{ { "b", 0.03, 1, 1 } }
			)
			expect(#rows).to.equal(2)
			expect(rows[1].chance).to.equal(0.6)
			expect(rows[2].id).to.equal("b")
			expect(rows[2].chance).to.equal(0.03)
		end)
		it("chaque compétence a une phrase anglaise", function()
			local SkillData = Loader.load("data", "SkillData")
			local Skills = Loader.load("logic", "Skills")
			local skills = Skills.new(SkillData)
			local ClassData = Loader.load("data", "ClassData")
			local count = 0
			for _, class in ClassData.classes do
				for _, def in skills.forClass(class.id) do
					count += 1
					expect(#CompetenceTexte.english(def) > 8).to.equal(true)
				end
			end
			expect(count > 0).to.equal(true)
		end)
	end)

	if game ~= nil then
		return
	end

	local Serveur = (require :: any)("./support/FauxServeur")
	local Bestiary = (require :: any)("../src/shared/data/Bestiary")

	local function serveur()
		local monde = Serveur.monde({})
		local service = monde.service("BossConnusService")
		local player = monde.joueur(1, Serveur.profil(20), 0, 0, 0)
		return monde, service, player, monde.profils[player]
	end

	local function known(list)
		local out = {}
		for _, row in list.bosses do
			if row.known then
				table.insert(out, row)
			end
		end
		return out
	end

	describe("boss connus, côté serveur", function()
		it("un nouveau joueur ne reçoit que des inconnus, sans nom ni identifiant", function()
			local _, service, _, data = serveur()
			local list = service.list(data)
			expect(#list.bosses >= 3).to.equal(true)
			for _, row in list.bosses do
				expect(row.known).to.equal(false)
				expect(next(row, next(row))).to.equal(nil)
			end
		end)
		it("vu puis battu : connu, compté, chances venues des données", function()
			local _, service, player, data = serveur()
			local boss = Bestiary.zones[1].bosses[1]
			service.meet(player, boss.id)
			expect(known(service.list(data))[1].kills).to.equal(0)
			service.receive(player, "kill", { species = boss.id })
			service.receive(player, "kill", { species = "gelatin" })
			local rows = known(service.list(data))
			expect(#rows).to.equal(1)
			expect(rows[1].kills).to.equal(1)
			expect(rows[1].name).to.equal(boss.name)
			expect(rows[1].drops[1].chance).to.equal(boss.loot[1].chance)
			expect(rows[1].equipment[1]).to.equal(BossButin.EQUIP_CHANCE)
			local DataSchema = Loader.load("logic", "DataSchema")
			expect(#data.storyFlags["boss_" .. boss.id] <= DataSchema.LIMITS.flagValue).to.equal(
				true
			)
		end)
		it("tous les drapeaux tiennent dans la limite de clé", function()
			local DataSchema = Loader.load("logic", "DataSchema")
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses do
					expect(#("boss_" .. boss.id) <= (DataSchema.LIMITS.id or 64)).to.equal(true)
				end
			end
		end)
	end)

	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")

	-- Liste que le serveur enverrait après deux rencontres (dont la Cave) : les vrais nombres.
	local function sample()
		local _, service, player, data = serveur()
		service.meet(player, Bestiary.zones[1].bosses[1].id)
		service.receive(player, "kill", { species = Bestiary.zones[2].bosses[1].id })
		data.storyFlags.donjon_cave_qui_respire = "2,1,0"
		return service.list(data)
	end

	local function faults(world, scene, step, out)
		for _, message in world.errors do
			table.insert(out, step .. " : erreur " .. string.sub(message, 1, 400))
		end
		for _, message in world.avertissements do
			table.insert(out, step .. " : avertissement " .. string.sub(message, 1, 300))
		end
		table.clear(world.errors)
		table.clear(world.avertissements)
		for turn = 0, 30 do
			if turn > 0 and not Controle.defile(world) then
				break
			end
			for _, line in Controle.fautes(world, scene, Faux) do
				table.insert(out, step .. " : " .. line)
			end
			if #out > 8 then
				break
			end
		end
	end

	local function open(size, language, page, module, setup)
		for _, ecran in Scenes.ecrans do
			if ecran.name == size then
				local world = Scenes.ouvre(ecran, language)
				local textes = world.module("src/shared/data/textes/CompetencesBoss.lua")
				local extra = world.module("src/shared/data/StringsExtra.lua")
				for key, value in textes.fr do
					extra.fr[key] = value
				end
				for key, value in textes.en do
					extra.en[key] = value
				end
				if setup then
					setup(world)
				end
				Scenes.repos(world)
				world.fait(function()
					local built = world.module(module)
					world.pages.register(nil, built.id, built.titleKey, built.build)
					world.pages.open(page)
				end)
				world.avance(1.2)
				return world
			end
		end
		error("écran inconnu " .. size)
	end

	local function rows(world)
		local found = {}
		Scenes.trouve(world, function(node)
			if node.Name == "Row" then
				table.insert(found, node)
			end
			return false
		end)
		return found
	end

	local function walk(size, language, page, module, setup, picks)
		local world = open(size, language, page, module, setup)
		local scene = { name = page, fenetre = true, page = page }
		local out = {}
		faults(world, scene, "liste", out)
		for _, index in picks do
			local row = rows(world)[index]
			if row then
				world.fire(row, "Activated")
				world.avance(0.5)
				faults(world, scene, "fiche " .. index, out)
				local back = Scenes.trouve(world, function(node)
					return node.Name == "Back"
				end)
				if back then
					world.fire(back, "Activated")
					world.avance(0.5)
				end
			end
		end
		return table.concat(out, "\n"), world
	end

	local COMPETENCES = "src/client/ui/pages/CompetencesPage.lua"
	local BOSS = "src/client/ui/pages/BossPage.lua"

	describe("pages Compétences et Boss sur téléphone", function()
		local payload = sample()
		local function boss(world)
			world.reponses.BossListe = payload
		end
		for _, case in { { "640x360", "fr" }, { "844x390", "en" } } do
			it(`compétences : aucune faute sur {case[1]}`, function()
				local out, world =
					walk(case[1], case[2], "competences", COMPETENCES, nil, { 1, 2, 5 })
				expect(out).to.equal("")
				expect(#rows(world) > 0).to.equal(true)
			end)
			it(`boss : aucune faute sur {case[1]}`, function()
				local out, world =
					walk(case[1], case[2], "boss", BOSS, boss, { 1, 2, 3, #payload.bosses })
				expect(out).to.equal("")
				expect(#rows(world) >= 3).to.equal(true)
			end)
		end
		it("nouveau joueur : pages propres", function()
			local function neuf(world)
				world.fait(function()
					local state = world.module("src/client/controllers/State.lua")
					state.classes, state.forge = {}, {}
				end)
				local inconnus = {}
				for index = 1, #payload.bosses do
					inconnus[index] = { known = false }
				end
				world.reponses.BossListe = { bosses = inconnus }
			end
			local out = walk("640x360", "fr", "competences", COMPETENCES, neuf, {})
			expect(out).to.equal("")
			out = walk("640x360", "fr", "boss", BOSS, neuf, { 1 })
			expect(out).to.equal("")
		end)
	end)
end
