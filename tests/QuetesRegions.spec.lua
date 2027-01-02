--!nocheck
-- Quêtes des régions (drapeau `quetesRegions`) : habitants déjà posés, quêtes du récit et villes qui existent,
-- récompenses à l'échelle, métiers possibles sur place, et chaque quête finissable de la demande au retour.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Joueur = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)
local Donnees = (require :: any)("../src/server/histoire/QuetesRegions")
local Q = Loader.load("logic", "QuetesRegions")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DataSchema = Loader.load("logic", "DataSchema")
local Defaults = Loader.load("data", "PlayerDefaults")
local SideQuestData = Loader.load("data", "SideQuestData")
local Reputation = Loader.load("data", "ReputationData")
local Lieux = Loader.load("data", "histoire/Lieux")

local TOUT = { recolte = true, recolteRegions = true, peche = true, forgeGestes = true }
local recompense = Q.recompense(SideQuestData.quests)
local schema = DataSchema.new(Defaults)

local function joueur(quete)
	local data = schema.default(1800000000)
	data.unspentPoints += (quete.level - data.level) * Defaults.pointsPerLevel
	data.level = quete.level
	data.mainQuest = { index = 1, count = 0, done = { [quete.apres] = true } }
	return data
end

-- Joue une scène en prenant la réponse `choix` au dernier nœud ; renvoie vrai si elle est menée à bout.
local function scene(data, tree, choix)
	local sessions = DialogueFlow.newSessions()
	local env = {
		now = 1800000000,
		isMaterial = function()
			return true
		end,
		isConsumable = function()
			return true
		end,
		newId = function()
			return "x"
		end,
	}
	local function request()
		return {
			now = os.clock(),
			context = DialogueFlow.contextOf(data, {}, {}),
			player = { x = 0, y = 0, z = 0 },
			npc = { x = 0, y = 0, z = 0 },
			commit = function(t, effects)
				return DialogueFlow.applyEffects(data, t, effects, env) ~= nil
			end,
			refresh = function()
				return DialogueFlow.contextOf(data, {}, {})
			end,
		}
	end
	local result = DialogueFlow.open(sessions, 1, tree, request())
	for _ = 1, 5 do
		local options = result.view.options
		local index = options[math.min(choix or 1, #options)].index
		result = DialogueFlow.choose(sessions, 1, index, request())
		assert(result.ok, tree.id)
		if result.ended then
			return result.completed == true
		end
	end
	error("scène sans fin : " .. tree.id)
end

local function jouer(pack, quete, choix)
	local data = joueur(quete)
	assert(Q.ouverte(quete, data), quete.id .. " fermée")
	assert(scene(data, pack.scenes[quete.offre]), quete.id)
	assert(Q.accepter(quete, data, 5), quete.id)
	local fini = false
	for _ = 1, 40 do
		local step = Q.etape(quete, data)
		if step == nil then
			break
		end
		if step.path == nil then
			fini = #Q.fait(pack, data, step.type, step.kind, 99) == 1
		else
			local entry
			for _, candidate in Q.points(pack, data) do
				if candidate.quete == quete then
					entry = candidate
				end
			end
			assert(pack.points[entry.id], quete.id)
			if entry.scene then
				assert(scene(data, pack.scenes[entry.scene], choix), quete.id)
			end
			fini = Q.avancer(quete, data, 1)
		end
		assert(schema.validate(data), quete.id)
	end
	return fini, data
end

return function()
	local pack = Q.assembler(Donnees, TOUT, recompense)

	describe("QuetesRegions : les données", function()
		it("4 à 6 quêtes variées par ville, 28 au moins", function()
			local par, sortes = {}, {}
			for _, quete in pack.quetes do
				par[quete.ville] = (par[quete.ville] or 0) + 1
				sortes[quete.sorte] = true
			end
			for ville in Donnees.villes do
				expect(par[ville] >= 4 and par[ville] <= 6).to.equal(true)
				expect(table.find(Reputation.cities, ville)).to.be.ok()
			end
			for _, sorte in { "enquete", "escorte", "reparation", "choix", "objet", "metier" } do
				expect(sortes[sorte]).to.equal(true)
			end
			expect(#pack.quetes >= 28).to.equal(true)
		end)

		it("chaque habitant est posé par le récit, près du point de départ", function()
			for _, source in Donnees.quetes do
				local centre = Donnees.postes[source.chez] or Donnees.villes[source.ville]
				local trouve = false
				for _, person in Joueur.Recit.people do
					if string.find(source.qui.fr, person.name, 1, true) then
						local x, z = person.x, person.z
						if x == nil then
							x, z = Lieux.position(person)
						end
						if math.abs(x - centre.x) < 20 and math.abs(z - centre.z) < 20 then
							trouve = true
						end
					end
				end
				assert(trouve, source.id .. " : " .. source.qui.fr)
			end
		end)

		it("ouvertes par une quête écrite du récit, à un niveau qui la suit", function()
			for _, quete in pack.quetes do
				local avant = Joueur.Recit.byId[quete.apres]
				expect(avant).to.be.ok()
				expect(quete.level >= avant.level).to.equal(true)
			end
		end)

		it("récompenses dans l'échelle des quêtes secondaires existantes", function()
			local haut = 0
			for _, quest in SideQuestData.quests do
				haut = math.max(haut, quest.reward.xp)
			end
			for _, quete in pack.quetes do
				expect(quete.reward.xp > 0 and quete.reward.xp <= haut).to.equal(true)
				expect(quete.reward.ecus > 0).to.equal(true)
			end
		end)

		it("le métier demandé existe dans la région de la ville", function()
			local regions = {}
			for _, nom in
				{
					"SteppesOcre",
					"MerDeSable",
					"CouronneBlanche",
					"VerteDemesure",
					"TerresDeBraise",
					"ConfinsBrises",
				}
			do
				table.insert(regions, (require :: any)("../src/shared/data/recolte/" .. nom))
			end
			for _, source in Donnees.quetes do
				if source.metier and source.metier ~= "forge" then
					local centre = Donnees.villes[source.ville]
					local best, bestD = nil, math.huge
					for _, region in regions do
						local c = region.center
						local d = (c[1] - centre.x) ^ 2 + (c[2] - centre.z) ^ 2
						if d < bestD then
							best, bestD = region, d
						end
					end
					assert(best.kinds[source.metier], source.id .. " : pas de " .. source.metier)
				end
			end
		end)

		it("métiers éteints : un geste simple, rien de bloqué", function()
			local sans = Q.assembler(Donnees, {}, recompense)
			for _, quete in sans.quetes do
				for _, step in quete.etapes do
					expect(step.path).to.be.ok()
				end
			end
		end)
	end)

	describe("QuetesRegions : de la demande au retour", function()
		it("chaque quête se finit, avec chaque réponse, métiers allumés ou non", function()
			for _, features in { TOUT, {} } do
				local p = Q.assembler(Donnees, features, recompense)
				for _, quete in p.quetes do
					for choix = 1, 2 do
						local fini, data = jouer(p, quete, choix)
						expect(fini).to.equal(true)
						expect(data.sideQuests.done[quete.id]).to.equal(true)
						expect(Q.ouverte(quete, data)).to.equal(false)
					end
				end
			end
		end)

		it(
			"« Plus tard » n'accepte rien, et sans la quête du récit rien n'est proposé",
			function()
				local quete = pack.quetes[1]
				local data = joueur(quete)
				expect(scene(data, pack.scenes[quete.offre], 2)).to.equal(false)
				data.mainQuest.done = {}
				expect(#Q.points(pack, data)).to.equal(0)
			end
		)
	end)
end
