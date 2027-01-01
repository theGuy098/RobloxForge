--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MusicDirector = Loader.load("logic", "MusicDirector")
local MusicData = Loader.load("data", "MusicData")
local ContinentData = Loader.load("data", "ContinentData")

local HOLD = MusicData.timing.combatHoldSeconds
local COOLDOWN = MusicData.timing.switchCooldownSeconds

-- Contexte calme, en exploration dans les Rives, à l'instant 1000 s.
local function calm(overrides: { [string]: any }?): MusicDirector.Context
	local context = {
		now = 1000,
		menu = false,
		victory = false,
		boss = false,
		combat = false,
		inCave = false,
		inTown = false,
		night = false,
		region = "rives",
	}
	for key, value in overrides or {} do
		context[key] = value
	end
	return context
end

-- Mémoire d'une piste jouée depuis `since`, dans l'état `state`.
local function playing(
	track: string,
	state: string,
	since: number,
	lastCombat: number?
): MusicDirector.Memory
	return {
		track = track,
		state = state,
		switchedAt = since,
		lastCombatAt = lastCombat or -math.huge,
		changes = 3,
	}
end

return function()
	describe("état initial", function()
		it("démarre sans piste, dans l'état menu, sans combat mémorisé", function()
			local memory = MusicDirector.initial(0)
			expect(memory.track).to.equal(nil)
			expect(memory.state).to.equal("menu")
			expect(memory.lastCombatAt).to.equal(-math.huge)
			expect(memory.changes).to.equal(0)
		end)

		it("ne met pas de silence au premier lancement de l'exploration", function()
			local decision = MusicDirector.decide(calm(), MusicDirector.initial(1000))
			expect(decision.trackKey).to.equal("musique_exploration_rives")
			expect(decision.startAfter).to.equal(0)
		end)
	end)

	describe("priorité des états", function()
		it("prend le menu avant tout le reste", function()
			local decision = MusicDirector.decide(
				calm({ menu = true, boss = true, combat = true, victory = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("menu")
			expect(decision.trackKey).to.equal("musique_menu")
		end)

		it("place la victoire au-dessus du boss", function()
			local decision = MusicDirector.decide(
				calm({ victory = true, boss = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("victoire")
		end)

		it("place le boss au-dessus du combat", function()
			local decision = MusicDirector.decide(
				calm({ boss = true, combat = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("boss")
			expect(decision.trackKey).to.equal("musique_boss")
		end)

		it("place le combat au-dessus de la grotte", function()
			local decision = MusicDirector.decide(
				calm({ combat = true, inCave = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("combat")
		end)

		it("place la grotte au-dessus de la ville", function()
			local decision = MusicDirector.decide(
				calm({ inCave = true, inTown = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("grotte")
		end)

		it("place la ville au-dessus de la nuit", function()
			local decision = MusicDirector.decide(
				calm({ inTown = true, night = true }),
				MusicDirector.initial(1000)
			)
			expect(decision.state).to.equal("ville")
		end)

		it("joue la musique de nuit hors ville et hors combat", function()
			local decision =
				MusicDirector.decide(calm({ night = true }), MusicDirector.initial(1000))
			expect(decision.state).to.equal("nuit")
			expect(decision.trackKey).to.equal("musique_nuit")
		end)

		it("ne laisse aucun état sans piste", function()
			for _, state in { "menu", "victoire", "boss", "combat", "grotte", "ville", "nuit" } do
				expect(MusicData.tracks[MusicData.states[state]]).to.be.ok()
			end
		end)
	end)

	describe("pistes d'exploration", function()
		it("donne la piste de la région courante", function()
			expect(MusicDirector.trackFor("exploration", "sylve_grise")).to.equal(
				"musique_exploration_sylve_grise"
			)
		end)

		it("prend la piste générique pour une région inconnue", function()
			expect(MusicDirector.trackFor("exploration", "region_inexistante")).to.equal(
				MusicData.fallbackExploration
			)
		end)

		it("prend la piste générique hors continent", function()
			expect(MusicDirector.trackFor("exploration", nil)).to.equal(
				MusicData.fallbackExploration
			)
		end)

		it("ignore la région pour les états qui ne sont pas l'exploration", function()
			expect(MusicDirector.trackFor("combat", "rives")).to.equal("musique_combat")
		end)
	end)

	describe("hystérésis du combat", function()
		it("garde le combat pendant 8 s après la dernière action", function()
			local memory = playing("musique_combat", "combat", 0, 1000)
			local decision = MusicDirector.decide(calm({ now = 1000 + HOLD - 0.5 }), memory)
			expect(decision.state).to.equal("combat")
			expect(decision.trackKey).to.equal("musique_combat")
		end)

		it("revient à l'exploration après 8 s sans combat", function()
			local memory = playing("musique_combat", "combat", 0, 1000)
			local decision = MusicDirector.decide(calm({ now = 1000 + HOLD }), memory)
			expect(decision.state).to.equal("exploration")
			expect(decision.trackKey).to.equal("musique_exploration_rives")
		end)

		it("prolonge le combat tant qu'une action le renouvelle", function()
			local memory = playing("musique_combat", "combat", 0, 1000)
			local _, after = MusicDirector.decide(calm({ now = 1005, combat = true }), memory)
			expect(after.lastCombatAt).to.equal(1005)
			local decision = MusicDirector.decide(calm({ now = 1010 }), after)
			expect(decision.state).to.equal("combat")
		end)

		it("retient la sortie de combat pendant le délai de 12 s entre pistes", function()
			-- Le combat a commencé à 1000 ; la sortie est demandée à 1008, soit 8 s après.
			local memory = playing("musique_combat", "combat", 1000, 1000)
			local decision, after = MusicDirector.decide(calm({ now = 1000 + HOLD }), memory)
			expect(decision.trackKey).to.equal("musique_combat")
			expect(decision.state).to.equal("combat")
			expect(after.track).to.equal("musique_combat")
		end)

		it("applique la sortie de combat une fois le délai de 12 s écoulé", function()
			local memory = playing("musique_combat", "combat", 1000, 1000)
			local decision, after =
				MusicDirector.decide(calm({ now = 1000 + COOLDOWN + 0.5 }), memory)
			expect(decision.trackKey).to.equal("musique_exploration_rives")
			expect(after.track).to.equal("musique_exploration_rives")
		end)
	end)

	describe("délai entre deux changements de piste", function()
		it("retient un changement de piste moins de 12 s après le précédent", function()
			local memory = playing("musique_ville", "ville", 1000)
			local decision = MusicDirector.decide(calm({ now = 1000 + COOLDOWN - 1 }), memory)
			expect(decision.trackKey).to.equal("musique_ville")
			expect(decision.state).to.equal("ville")
		end)

		it("accepte le changement exactement à 12 s", function()
			local memory = playing("musique_ville", "ville", 1000)
			local decision = MusicDirector.decide(calm({ now = 1000 + COOLDOWN }), memory)
			expect(decision.trackKey).to.equal("musique_exploration_rives")
		end)

		it("laisse le boss couper la piste sans attendre", function()
			local memory = playing("musique_exploration_rives", "exploration", 999)
			local decision, after = MusicDirector.decide(calm({ now = 1000, boss = true }), memory)
			expect(decision.trackKey).to.equal("musique_boss")
			expect(after.track).to.equal("musique_boss")
		end)

		it("n'incrémente le compteur que lors d'un vrai changement", function()
			local memory = playing("musique_exploration_rives", "exploration", 0)
			local _, same = MusicDirector.decide(calm({ now = 1000 }), memory)
			expect(same.changes).to.equal(memory.changes)
			local _, changed = MusicDirector.decide(calm({ now = 1000, combat = true }), memory)
			expect(changed.changes).to.equal(memory.changes + 1)
		end)

		it("prend le fondu de sortie de la piste qui se termine", function()
			local memory = playing("musique_ville", "ville", 0)
			local decision = MusicDirector.decide(calm({ now = 1000 }), memory)
			expect(decision.fadeOut).to.equal(MusicData.tracks.musique_ville.fadeOut)
			expect(decision.fadeIn).to.equal(MusicData.tracks.musique_exploration_rives.fadeIn)
		end)
	end)

	describe("silence entre deux pistes d'exploration", function()
		it("impose un silence entre deux régions d'exploration", function()
			local memory = playing("musique_exploration_rives", "exploration", 0)
			local decision =
				MusicDirector.decide(calm({ now = 1000, region = "sylve_grise" }), memory)
			expect(decision.trackKey).to.equal("musique_exploration_sylve_grise")
			expect(decision.startAfter >= MusicData.timing.silenceMinSeconds).to.be.ok()
			expect(decision.startAfter <= MusicData.timing.silenceMaxSeconds).to.be.ok()
		end)

		it("ne met pas de silence quand on passe de l'exploration à la ville", function()
			local memory = playing("musique_exploration_rives", "exploration", 0)
			local decision = MusicDirector.decide(calm({ now = 1000, inTown = true }), memory)
			expect(decision.startAfter).to.equal(0)
		end)

		it("ne met pas de silence quand on sort d'un combat", function()
			local memory = playing("musique_combat", "combat", 0, 0)
			local decision = MusicDirector.decide(calm({ now = 1000 }), memory)
			expect(decision.startAfter).to.equal(0)
		end)

		it("ne met pas de silence si le changement est retenu", function()
			local memory = playing("musique_exploration_rives", "exploration", 995)
			local decision =
				MusicDirector.decide(calm({ now = 1000, region = "sylve_grise" }), memory)
			expect(decision.trackKey).to.equal("musique_exploration_rives")
			expect(decision.startAfter).to.equal(0)
		end)

		it("donne toujours le même silence pour le même contexte", function()
			local memory = playing("musique_exploration_rives", "exploration", 0)
			local first = MusicDirector.decide(calm({ now = 1000, region = "brume_noire" }), memory)
			local second =
				MusicDirector.decide(calm({ now = 1000, region = "brume_noire" }), memory)
			expect(first.startAfter).to.equal(second.startAfter)
		end)

		it("reste dans la plage de 5 à 25 s pour de nombreux tirages", function()
			local inRange = true
			for changes = 0, 199 do
				local silence = MusicDirector.silenceFor("col_noir", changes)
				if silence < 5 or silence > 25 then
					inRange = false
				end
			end
			expect(inRange).to.be.ok()
		end)
	end)

	describe("contrôle des données", function()
		it("donne à chaque piste un fondu d'au moins 0,8 s", function()
			for key, track in MusicData.tracks do
				expect(track.fadeIn >= 0.8).to.be.ok()
				expect(track.fadeOut >= 0.8).to.be.ok()
				expect(track.key).to.equal(key)
			end
		end)

		it("garde des volumes entre 0 et 1 exclus de zéro", function()
			for _, track in MusicData.tracks do
				expect(track.volume > 0).to.be.ok()
				expect(track.volume <= 1).to.be.ok()
			end
		end)

		it("n'invente aucun identifiant d'asset", function()
			for _, track in MusicData.tracks do
				expect(track.assetId).to.equal(nil)
			end
		end)

		it("a une piste d'exploration pour chaque région du continent", function()
			for _, region in ContinentData.regions do
				local key = MusicData.exploration[region.id]
				expect(key).to.be.ok()
				expect(MusicData.tracks[key]).to.be.ok()
			end
		end)
	end)

	describe("cohérence de la décision", function()
		it("ne modifie jamais la mémoire précédente", function()
			local memory = playing("musique_ville", "ville", 0, 500)
			MusicDirector.decide(calm({ now = 1000, combat = true }), memory)
			expect(memory.track).to.equal("musique_ville")
			expect(memory.state).to.equal("ville")
			expect(memory.changes).to.equal(3)
		end)

		it("reste sur une piste valide avec un instant invalide", function()
			local decision = MusicDirector.decide(calm({ now = 0 / 0 }), MusicDirector.initial(0))
			expect(decision.trackKey).to.be.ok()
			expect(type(decision.volume)).to.equal("number")
		end)

		it("rejoue exactement la même suite de décisions", function()
			local function sequence(): { string }
				local memory = MusicDirector.initial(0)
				local keys = {}
				local timeline = {
					calm({ now = 10, region = "rives" }),
					calm({ now = 40, region = "champs_de_sel" }),
					calm({ now = 60, region = "champs_de_sel", combat = true }),
					calm({ now = 80, region = "champs_de_sel" }),
					calm({ now = 200, region = "champs_de_sel" }),
				}
				for _, context in timeline do
					local decision, nextMemory = MusicDirector.decide(context, memory)
					table.insert(keys, decision.trackKey .. "@" .. decision.startAfter)
					memory = nextMemory
				end
				return keys
			end
			local first, second = sequence(), sequence()
			for index = 1, #first do
				expect(first[index]).to.equal(second[index])
			end
		end)

		it("enchaîne une scène complète : exploration, combat, retour, nuit", function()
			local memory = MusicDirector.initial(0)
			local timeline = {
				{ now = 5, context = calm({ now = 5 }) },
				{ now = 60, context = calm({ now = 60, combat = true }) },
				{ now = 66, context = calm({ now = 66 }) },
				{ now = 90, context = calm({ now = 90 }) },
				{ now = 120, context = calm({ now = 120, night = true }) },
			}
			local states = {}
			for _, step in timeline do
				local decision, nextMemory = MusicDirector.decide(step.context, memory)
				table.insert(states, decision.state)
				memory = nextMemory
			end
			expect(states[1]).to.equal("exploration")
			expect(states[2]).to.equal("combat")
			expect(states[3]).to.equal("combat")
			expect(states[4]).to.equal("exploration")
			expect(states[5]).to.equal("nuit")
		end)
	end)

	describe("nouvelle carte", function()
		local RegionMap = Loader.load("data", "RegionMap")
		local AudioMix = Loader.load("logic", "AudioMix")

		it("reconnaît les quatre lieux habités et la route entre eux", function()
			local found = 0
			for _, town in RegionMap.towns do
				if MusicData.lieux[town.id] then
					found += 1
					expect(MusicDirector.lieuAt(town.x, town.z)).to.equal(town.id)
				end
			end
			expect(found).to.equal(4)
			expect(MusicDirector.lieuAt(-1800, 6000)).to.equal("route")
		end)

		it("donne à chaque lieu le morceau du jour, et la nuit le sien", function()
			for lieu, key in MusicData.lieux do
				expect(MusicDirector.trackFor("exploration", lieu)).to.equal(key)
				expect(MusicData.tracks[key].file).to.equal("musique_jour")
			end
			local decision = MusicDirector.decide(
				calm({ night = true, region = "val_daube" }),
				MusicDirector.initial(1000)
			)
			expect(decision.trackKey).to.equal("musique_nuit")
		end)

		it("reconnaît la Cave, bâtie loin de la carte", function()
			expect(MusicDirector.inCave(-70000, -69900)).to.equal(true)
			expect(MusicDirector.inCave(-2950, 5050)).to.equal(false)
		end)

		it("ne demande que des fichiers composés ici", function()
			local known: { [string]: boolean } = {}
			for _, file in MusicData.files do
				known[file] = true
			end
			for _, track in MusicData.tracks do
				if track.file then
					expect(known[track.file]).to.equal(true)
				end
			end
		end)

		it("suit le réglage du joueur, sans le compter deux fois", function()
			expect(AudioMix.musicFactor(nil, nil)).to.equal(1)
			expect(AudioMix.musicFactor(0, 1)).to.equal(0)
			expect(AudioMix.musicFactor(0.5, 0.5)).to.equal(0.5)
			expect(AudioMix.musicFactor(1, nil)).to.equal(2)
		end)
	end)

	describe("regionPoint (monde local de la place)", function()
		local Spawning = Loader.load("logic", "Spawning")
		local Bestiary = Loader.load("data", "Bestiary")
		local LocalWorldData = Loader.load("data", "LocalWorldData")
		local spawning = Spawning.new(Bestiary, ContinentData)

		it("laisse les coordonnées du continent telles quelles", function()
			local x, z = MusicDirector.regionPoint(true, 12, -34, ContinentData.start)
			expect(x).to.equal(12)
			expect(z).to.equal(-34)
		end)

		it("ramène le monde local dans le coin de départ du continent", function()
			local x, z = MusicDirector.regionPoint(false, 0, 250, ContinentData.start)
			expect(x).to.equal(ContinentData.start.x)
			expect(z).to.equal(ContinentData.start.z + 250)
		end)

		it("trouve la région de départ pour chacune des trois villes locales", function()
			for _, city in LocalWorldData.cities do
				local x, z = MusicDirector.regionPoint(false, city.x, city.z, ContinentData.start)
				local zone = spawning.zoneAt(x, z)
				expect(zone ~= nil).to.equal(true)
				expect(zone.region).to.equal("rives")
			end
		end)

		it(
			"sans le décalage, les villes locales tombent dans la couronne antique (le défaut corrigé)",
			function()
				for _, city in LocalWorldData.cities do
					local zone = spawning.zoneAt(city.x, city.z)
					expect(zone.region).to.equal("antique_couronne")
				end
			end
		)
	end)
end
