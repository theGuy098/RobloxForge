--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CinematicPlan = Loader.load("logic", "CinematicPlan")
local CameraPath = Loader.load("logic", "CameraPath")
local CinematicData = Loader.load("data", "CinematicData")
local ContinentData = Loader.load("data", "ContinentData")
local BossPhaseData = Loader.load("data", "BossPhaseData")

local TOWN_A = "ville_aureval"
local TOWN_B = "ville_cruxmont"
local BOSS_A = "boss_vieux_crabe_roi"
local BOSS_B = "boss_meunier_fendu"

local function townsOf()
	local list = {}
	for _, def in CinematicData.list do
		if def.kind == "town" then
			table.insert(list, def)
		end
	end
	return list
end

local function bossesOf()
	local list = {}
	for _, def in CinematicData.list do
		if def.kind == "boss" then
			table.insert(list, def)
		end
	end
	return list
end

local function cityById(id)
	for _, city in ContinentData.cities do
		if city.id == id then
			return city
		end
	end
	return nil
end

return function()
	describe("données livrées", function()
		it("ne contient aucun problème de validation", function()
			local issues = CinematicPlan.dataProblems()
			expect(#issues).to.equal(0)
		end)

		it("propose au moins 8 cinématiques", function()
			expect(#CinematicData.list >= 8).to.equal(true)
		end)

		it("présente exactement les 12 boss réels, dans l'ordre du bestiaire", function()
			local bosses = bossesOf()
			expect(#bosses).to.equal(12)
			for i, id in BossPhaseData.order do
				expect(bosses[i].targetId).to.equal(id)
			end
		end)

		it("ne couvre que des villes réelles de ContinentData", function()
			local towns = townsOf()
			expect(#towns).to.equal(4)
			for _, def in towns do
				local city = cityById(def.targetId)
				expect(city ~= nil).to.equal(true)
				expect(city.kind == "ville" or city.kind == "capitale").to.equal(true)
			end
		end)

		it("donne à chaque boss une durée de 4 à 6 secondes", function()
			for _, def in bossesOf() do
				expect(def.duration >= 4).to.equal(true)
				expect(def.duration <= 6).to.equal(true)
			end
		end)

		it("donne à chaque ville un survol de 6 à 8 secondes", function()
			for _, def in townsOf() do
				expect(def.duration >= 6).to.equal(true)
				expect(def.duration <= 8).to.equal(true)
			end
		end)

		it("affiche pour chaque boss un titre « Nom — épithète »", function()
			for _, def in bossesOf() do
				expect(#def.texts).to.equal(1)
				expect(string.find(def.texts[1].text, " — ", 1, true) ~= nil).to.equal(true)
			end
		end)

		it(
			"rend chaque cinématique passable et le joueur invulnérable pendant la lecture",
			function()
				for _, def in CinematicData.list do
					expect(def.skippable).to.equal(true)
					expect(def.playerInvulnerable).to.equal(true)
				end
			end
		)

		it("relie chaque cinématique à un déclencheur unique", function()
			local seen = {}
			for _, def in CinematicData.list do
				expect(seen[def.trigger]).to.equal(nil)
				seen[def.trigger] = true
			end
		end)

		it("ne dépasse jamais 12 secondes", function()
			for _, def in CinematicData.list do
				expect(def.duration <= CinematicData.rules.maxSeconds).to.equal(true)
			end
		end)
	end)

	describe("autorisation de lecture", function()
		it("refuse un identifiant inconnu", function()
			expect(CinematicPlan.shouldPlay("ville_inconnue", {}, {})).to.equal(false)
		end)

		it("autorise la première visite d'une ville seul", function()
			expect(CinematicPlan.shouldPlay(TOWN_A, {}, { groupSize = 1 })).to.equal(true)
		end)

		it("ne rejoue pas une ville déjà vue, sauf option explicite", function()
			local seen = CinematicPlan.markSeen({}, TOWN_A)
			expect(CinematicPlan.shouldPlay(TOWN_A, seen, {})).to.equal(false)
			expect(CinematicPlan.shouldPlay(TOWN_A, seen, { replay = true })).to.equal(true)
		end)

		it("ne lance rien pendant un combat", function()
			expect(CinematicPlan.shouldPlay(TOWN_A, {}, { inCombat = true })).to.equal(false)
			expect(CinematicPlan.shouldPlay(BOSS_A, {}, { inCombat = true })).to.equal(false)
		end)

		it("ne lance pas à plusieurs sans accord, et lance avec accord", function()
			expect(CinematicPlan.shouldPlay(TOWN_A, {}, { groupSize = 3 })).to.equal(false)
			expect(CinematicPlan.shouldPlay(TOWN_A, {}, { groupSize = 3, groupAgreed = true })).to.equal(
				true
			)
		end)

		it("joue toujours un boss, même déjà vu (version courte)", function()
			local seen = CinematicPlan.markSeen({}, BOSS_A)
			expect(CinematicPlan.shouldPlay(BOSS_A, seen, {})).to.equal(true)
		end)

		it(
			"ne bloque pas à cause de la réduction de mouvement (seule la variante change)",
			function()
				expect(CinematicPlan.shouldPlay(BOSS_A, {}, { reducedMotion = true })).to.equal(
					true
				)
			end
		)
	end)

	describe("ensemble des déjà vus", function()
		it("ajoute un identifiant sans modifier l'ensemble d'origine", function()
			local original = {}
			local updated = CinematicPlan.markSeen(original, TOWN_A)
			expect(original[TOWN_A]).to.equal(nil)
			expect(updated[TOWN_A]).to.equal(true)
		end)

		it("ignore un identifiant inconnu", function()
			local updated = CinematicPlan.markSeen({}, "rien")
			expect(next(updated)).to.equal(nil)
		end)

		it("sérialise de façon compacte et triée", function()
			local seen = CinematicPlan.markSeen(CinematicPlan.markSeen({}, TOWN_B), TOWN_A)
			expect(CinematicPlan.serialize(seen)).to.equal(TOWN_A .. "," .. TOWN_B)
		end)

		it("relit ce qu'il a écrit (aller-retour)", function()
			local seen = CinematicPlan.markSeen(CinematicPlan.markSeen({}, BOSS_B), TOWN_A)
			local restored = CinematicPlan.deserialize(CinematicPlan.serialize(seen))
			expect(restored[BOSS_B]).to.equal(true)
			expect(restored[TOWN_A]).to.equal(true)
		end)

		it(
			"ignore au relire les identifiants retirés des données et les valeurs non textuelles",
			function()
				local restored = CinematicPlan.deserialize("ville_supprimee," .. TOWN_A)
				expect(restored["ville_supprimee"]).to.equal(nil)
				expect(restored[TOWN_A]).to.equal(true)
				expect(next(CinematicPlan.deserialize(nil))).to.equal(nil)
			end
		)
	end)

	describe("variantes", function()
		it("joue la version complète d'un boss jamais vu", function()
			local variant = CinematicPlan.variantFor(BOSS_A, {}, false)
			expect(variant.variant).to.equal("full")
			expect(variant.duration).to.equal(CinematicPlan.get(BOSS_A).duration)
		end)

		it("joue une version courte de 2 secondes pour un boss déjà vu", function()
			local seen = CinematicPlan.markSeen({}, BOSS_A)
			local variant = CinematicPlan.variantFor(BOSS_A, seen, false)
			expect(variant.variant).to.equal("short")
			expect(variant.duration).to.equal(2)
			expect(CameraPath.validate(variant.path)).to.equal(true)
			expect(variant.texts[1].text).to.equal(CinematicPlan.get(BOSS_A).texts[1].text)
		end)

		it(
			"remplace la lecture par un plan fixe à mouvement réduit, de 3 secondes au plus",
			function()
				local variant = CinematicPlan.variantFor(TOWN_A, {}, true)
				expect(variant.variant).to.equal("reduced")
				expect(variant.duration <= 3).to.equal(true)
				local first = variant.path[1].pos
				local last = variant.path[#variant.path].pos
				expect(first.x).to.equal(last.x)
				expect(first.y).to.equal(last.y)
				expect(first.z).to.equal(last.z)
				expect(CameraPath.validate(variant.path)).to.equal(true)
			end
		)

		it("ne modifie pas la définition d'origine en produisant une variante", function()
			local before = CinematicPlan.get(BOSS_A).duration
			CinematicPlan.variantFor(BOSS_A, CinematicPlan.markSeen({}, BOSS_A), true)
			expect(CinematicPlan.get(BOSS_A).duration).to.equal(before)
		end)

		it("renvoie nil pour un identifiant inconnu", function()
			expect(CinematicPlan.variantFor("nope", {}, false)).to.equal(nil)
		end)
	end)

	describe("file d'attente", function()
		local now = 100

		it("lance tout de suite la première requête quand la voie est libre", function()
			local state, started =
				CinematicPlan.queue(CinematicPlan.newState(), { { id = TOWN_A } }, now)
			expect(started.id).to.equal(TOWN_A)
			expect(state.current.id).to.equal(TOWN_A)
			expect(started.deadline).to.equal(now + 13)
		end)

		it("n'en lance qu'une à la fois", function()
			local state, first =
				CinematicPlan.queue(CinematicPlan.newState(), { { id = TOWN_A } }, now)
			local nextState, second = CinematicPlan.queue(state, { { id = TOWN_B } }, now + 1)
			expect(first.id).to.equal(TOWN_A)
			expect(second).to.equal(nil)
			expect(#nextState.pending).to.equal(1)
		end)

		it("lance un boss avant une ville en attente", function()
			local state = CinematicPlan.queue(CinematicPlan.newState(), { { id = TOWN_A } }, now)
			state = CinematicPlan.queue(state, { { id = TOWN_B }, { id = BOSS_A } }, now + 1)
			local nextState, started = CinematicPlan.finish(state, TOWN_A, now + 7)
			expect(started.id).to.equal(BOSS_A)
			expect(#nextState.pending).to.equal(1)
		end)

		it("ignore une requête déjà en file ou en cours", function()
			local state = CinematicPlan.queue(CinematicPlan.newState(), { { id = TOWN_A } }, now)
			state = CinematicPlan.queue(state, { { id = TOWN_A }, { id = TOWN_B } }, now)
			state = CinematicPlan.queue(state, { { id = TOWN_B } }, now)
			expect(#state.pending).to.equal(1)
		end)

		it("ignore un identifiant inconnu", function()
			local state, started =
				CinematicPlan.queue(CinematicPlan.newState(), { { id = "inconnu" } }, now)
			expect(started).to.equal(nil)
			expect(state.current).to.equal(nil)
		end)

		it("borne la file à maxPending", function()
			local requests = {}
			for _, def in bossesOf() do
				if def.id ~= BOSS_A then
					table.insert(requests, { id = def.id })
				end
			end
			local state = CinematicPlan.queue(CinematicPlan.newState(), { { id = BOSS_A } }, now)
			state = CinematicPlan.queue(state, requests, now)
			expect(#state.pending).to.equal(CinematicData.rules.maxPending)
		end)

		it("remplace une ville en attente par un boss quand la file est pleine", function()
			local state = CinematicPlan.queue(CinematicPlan.newState(), { { id = BOSS_A } }, now)
			local towns = {}
			for _, def in townsOf() do
				table.insert(towns, { id = def.id })
			end
			state = CinematicPlan.queue(state, towns, now)
			expect(#state.pending).to.equal(4)
			state = CinematicPlan.queue(state, { { id = BOSS_B } }, now)
			expect(#state.pending).to.equal(4)
			local bossQueued = false
			for _, item in state.pending do
				if item.id == BOSS_B then
					bossQueued = true
				end
			end
			expect(bossQueued).to.equal(true)
		end)

		it("ne remplace jamais une requête de même priorité quand la file est pleine", function()
			local state = CinematicPlan.queue(CinematicPlan.newState(), { { id = BOSS_A } }, now)
			local bosses = {}
			for _, def in bossesOf() do
				if def.id ~= BOSS_A then
					table.insert(bosses, { id = def.id })
				end
			end
			state = CinematicPlan.queue(state, bosses, now)
			local before = #state.pending
			state = CinematicPlan.queue(state, { { id = "boss_wyrm_de_la_faille" } }, now)
			expect(#state.pending).to.equal(before)
		end)

		it("libère la voie par le minuteur de sécurité après 13 secondes", function()
			local state = CinematicPlan.queue(
				CinematicPlan.newState(),
				{ { id = TOWN_A }, { id = TOWN_B } },
				now
			)
			local early, nothing = CinematicPlan.tick(state, now + 12.9)
			expect(early.current.id).to.equal(TOWN_A)
			expect(nothing).to.equal(nil)
			local late, started = CinematicPlan.tick(state, now + 13)
			expect(late.current.id).to.equal(TOWN_B)
			expect(started.id).to.equal(TOWN_B)
		end)

		it("ignore la fin signalée pour une autre cinématique", function()
			local state = CinematicPlan.queue(
				CinematicPlan.newState(),
				{ { id = TOWN_A }, { id = TOWN_B } },
				now
			)
			local nextState, started = CinematicPlan.finish(state, TOWN_B, now + 2)
			expect(nextState.current.id).to.equal(TOWN_A)
			expect(started).to.equal(nil)
		end)

		it("ne modifie pas l'état d'origine et transporte les champs de la requête", function()
			local anchor = { x = 1, y = 2, z = 3 }
			local state = CinematicPlan.queue(
				CinematicPlan.newState(),
				{ { id = TOWN_A, anchor = anchor, yaw = 90 } },
				now
			)
			local before = state.current
			CinematicPlan.finish(state, TOWN_A, now + 1)
			expect(state.current).to.equal(before)
			expect(state.current.anchor).to.equal(anchor)
			expect(state.current.yaw).to.equal(90)
		end)
	end)
end
