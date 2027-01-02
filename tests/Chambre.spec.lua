--!nocheck
-- Chambre : les règles (logic/Chambre) et le vrai ChambreService sous Lune, dans ses trois façons de tourner. La
-- pièce 3D, la réservation et la téléportation sont des doubles : ProfileStore et TeleportService ne sont PAS
-- éprouvés ici.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local ChambreData = require("../src/shared/data/ChambreData")
	local HouseData = require("../src/shared/data/HouseData")
	local Chambre = require("../src/shared/logic/Chambre")
	local HousePlan = require("../src/shared/logic/HousePlan")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/Chambre")(Validators)
	local Textes = require("../src/shared/data/textes/Chambre")

	local DOOR = ChambreData.door
	local NOW = 1800000000

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local result = {}
		for k, v in value do
			result[k] = copy(v)
		end
		return result
	end

	local function rich()
		local data, schema = Faux.profil(1)
		data.ecus = 100000
		data.materials = {}
		for _, def in HouseData.items do
			for _, need in def.cost.materials do
				data.materials[need.id] = 500
			end
		end
		data.materials.planche_cendre = 1000
		data.materials.lingot_fer = 1000
		return data, schema
	end

	-- Combien de meubles de ce genre, posés et au carton.
	local function owned(data)
		local counts = {}
		for _, item in Chambre.layout(data).items do
			counts[item.id] = (counts[item.id] or 0) + 1
		end
		for id, n in data.chambre.carton do
			counts[id] = (counts[id] or 0) + n
		end
		return counts
	end

	local function act(data, kind, extra)
		local action = extra or {}
		action.kind = kind
		return Chambre.apply(data, action, NOW)
	end

	describe("Chambre, les règles", function()
		it(
			"un ancien profil reste valide, le carton de départ n'est donné qu'une fois",
			function()
				local data, schema = rich()
				expect(data.chambre).to.equal(nil)
				expect((schema.validate(data))).to.equal(true)
				Chambre.ensure(data)
				expect(data.chambre.carton.lit).to.equal(1)
				expect((schema.validate(data))).to.equal(true)
				data.chambre.carton = {}
				Chambre.ensure(data)
				expect(data.chambre.carton.lit).to.equal(nil)
			end
		)

		it(
			"le carton est gratuit, l'achat est payé au juste prix, un refus ne change rien",
			function()
				local data = rich()
				expect(act(data, "place", { id = "lit", x = 0, z = 0, rot = 0 })).to.equal(nil)
				expect(data.ecus).to.equal(100000)
				expect(act(data, "place", { id = "chaise", x = 6, z = 6, rot = 0 })).to.equal(nil)
				expect(data.ecus).to.equal(100000 - 30)
				expect(data.materials.planche_cendre).to.equal(999)
				local before = copy(data)
				expect(act(data, "place", { id = "chaise", x = 6, z = 6, rot = 0 })).to.equal(
					"occupe"
				)
				expect(act(data, "place", { id = "dragon", x = 1, z = 1, rot = 0 })).to.equal(
					"inconnu"
				)
				expect(act(data, "remove", { id = "chaise", x = 7, z = 6 })).to.equal("introuvable")
				data.ecus = 10
				expect(act(data, "place", { id = "chaise", x = 8, z = 8, rot = 0 })).to.equal(
					"moyens"
				)
				data.ecus = before.ecus
				expect(data.house).to.equal(before.house)
				expect(data.materials.planche_cendre).to.equal(before.materials.planche_cendre)
				expect(act(data, "remove", { id = "chaise", x = 6, z = 6 })).to.equal(nil)
				expect(data.chambre.carton.chaise).to.equal(1)
				expect(data.ecus).to.equal(before.ecus)
			end
		)

		it("ce qui est proposé à un échange n'est pas dépensé", function()
			local data = rich()
			data.ecus = 100
			local refusal = Chambre.apply(
				data,
				{ kind = "place", id = "chaise", x = 6, z = 6, rot = 0 },
				NOW,
				function(key)
					return if key == "ecus" then 90 else 0
				end
			)
			expect(refusal).to.equal("moyens")
			expect(data.ecus).to.equal(100)
		end)

		it(
			"agrandir : payé une seule fois, aucun meuble perdu ni doublé jusqu'à la grande maison",
			function()
				local data, schema = rich()
				Chambre.ensure(data)
				-- Des meubles de mur contre les quatre murs : la porte se déplace quand la pièce grandit.
				for _, spot in { { 0, 0 }, { 19, 5 }, { 0, 10 }, { 3, 19 }, { 15, 19 } } do
					expect(act(data, "place", { id = "lampe", x = spot[1], z = spot[2], rot = 0 })).to.equal(
						nil
					)
				end
				act(data, "place", { id = "lit", x = 5, z = 5, rot = 0 })
				local total = owned(data)
				local spent = 0
				for level = 2, 4 do
					local before = data.ecus
					expect(act(data, "upgrade", { value = level })).to.equal(nil)
					expect(act(data, "upgrade", { value = level })).to.equal("niveau")
					spent += before - data.ecus
					expect(Chambre.layout(data).tier).to.equal(level)
					expect((HousePlan.validate(Chambre.layout(data)))).to.equal(true)
					for id, n in total do
						expect(owned(data)[id]).to.equal(n)
					end
				end
				expect(spent).to.equal(1500 + 4000 + 9000)
				expect((schema.validate(data))).to.equal(true)
				expect(act(data, "upgrade", { value = 5 })).to.equal("niveau")
			end
		)

		it("jardin : à partir de la maison, une fois par jour", function()
			local data = rich()
			expect(act(data, "garden")).to.equal("niveau")
			act(data, "upgrade", { value = 2 })
			act(data, "upgrade", { value = 3 })
			local before = data.materials[ChambreData.garden.material]
			expect(act(data, "garden")).to.equal(nil)
			expect(act(data, "garden")).to.equal("deja")
			expect(data.materials[ChambreData.garden.material]).to.equal(
				before + ChambreData.garden.count
			)
			expect(Chambre.apply(data, { kind = "garden" }, NOW + 86400)).to.equal(nil)
		end)

		it("textes dans les deux langues, remotes bornés", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for key in Textes.en do
				expect(Textes.fr[key]).to.be.ok()
			end
			expect(#definitions).to.equal(11)
		end)
	end)

	-- Un serveur. `options` : dépendances de ChambreService.
	local function serveur(options)
		local s = { built = {}, doors = 0, flushed = 0, pvp = {} }
		local m = Faux.monde({
			doubles = {
				TradeGel = {
					frozenEcus = function()
						return 0
					end,
					frozenQuantity = function()
						return 0
					end,
				},
				PvpService = {
					inCombat = function(player)
						return s.pvp[player] == true
					end,
				},
				ChambrePiece = {
					door = function()
						s.doors += 1
					end,
					build = function(_, slot, view, use)
						local room = { open = true, view = view, use = use }
						function room.Destroy()
							room.open = false
						end
						s.built[slot] = room
						return room
					end,
				},
				DataService = {
					get = function(player)
						return s.m.profils[player]
					end,
					flush = function()
						s.flushed += 1
						return true
					end,
				},
				BossConnusService = {
					list = function()
						return { bosses = { { known = true, kills = 2 }, { known = false } } }
					end,
				},
				NomMagasin = function(name)
					return name
				end,
			},
		})
		s.m = m
		s.service = m.service("ChambreService")
		local deps = copy(options or {})
		for key, value in options or {} do
			deps[key] = value
		end
		deps.now = function()
			return m.unix
		end
		s.service.start(deps)

		function s.join(id, data, away)
			local profile = data or rich()
			local x = if away then DOOR.x + 500 else DOOR.x
			return m.joueur(id, profile, x, DOOR.y, DOOR.z), profile
		end
		function s.call(player, name, ...)
			return m.appelle(player, name, ...)
		end
		function s.at(player)
			return player.Character.HumanoidRootPart.Position
		end
		return s
	end

	local function flagged(run)
		local features = ServerConfig.features :: any
		local before = features.chambre
		features.chambre = true
		local ok, err = pcall(run)
		features.chambre = before
		assert(ok, tostring(err))
	end

	describe("Chambre, sur le même serveur (placeId = 0)", function()
		it("entrer à la porte, meubler, se reposer, sortir au même endroit", function()
			flagged(function()
				local s = serveur()
				expect(s.doors).to.equal(1)
				local far = s.join(9, nil, true)
				expect(s.call(far, "ChambreEntrer", 0).reason).to.equal("loin")
				local player, data = s.join(1)
				expect(s.call(player, "ChambrePoser", "lit", 0, 0, 0).reason).to.equal("chez_toi")
				expect(s.call(player, "ChambreEntrer", 0).ok).to.equal(true)
				expect(s.at(player).X > 80000).to.equal(true)
				local answer = s.call(player, "ChambrePoser", "lit", 0, 0, 0)
				expect(answer.ok).to.equal(true)
				expect(answer.vue.carton.lit).to.equal(nil)
				expect(answer.vue.trophies).to.equal(1)
				expect(s.service.rest(player)).to.equal(true)
				expect(data.lastSafe.z).to.equal(DOOR.z)
				expect(s.call(player, "ChambreSortir").ok).to.equal(true)
				expect(s.at(player).X).to.equal(DOOR.x)
				expect(s.built[1].open).to.equal(false)
			end)
		end)

		it("refus en combat et en prison", function()
			flagged(function()
				local s = serveur()
				local player, data = s.join(1)
				s.pvp[player] = true
				expect(s.call(player, "ChambreEntrer", 0).reason).to.equal("combat")
				s.pvp[player] = nil
				data.crime.state = "prison"
				expect(s.call(player, "ChambreEntrer", 0).reason).to.equal("prison")
			end)
		end)

		it(
			"un invité visite, ne touche à rien, et ressort quand le propriétaire le veut ou s'en va",
			function()
				flagged(function()
					local s = serveur()
					local owner = s.join(1)
					local guest = s.join(2)
					expect(s.call(guest, "ChambreEntrer", 1).reason).to.equal("pas_invite")
					s.call(owner, "ChambreInviter", 2)
					expect(s.call(guest, "ChambreEntrer", 1).ok).to.equal(true)
					expect(s.call(guest, "ChambrePoser", "lit", 0, 0, 0).reason).to.equal(
						"chez_toi"
					)
					expect(s.call(guest, "ChambreEtat").vue.own).to.equal(false)
					s.call(owner, "ChambreExpulser", 2)
					expect(s.at(guest).X).to.equal(DOOR.x)
					s.call(owner, "ChambreInviter", 2)
					s.call(guest, "ChambreEntrer", 1)
					s.m.quitte(owner)
					expect(s.at(guest).X).to.equal(DOOR.x)
					expect(s.built[1].open).to.equal(false)
				end)
			end
		)

		it("drapeau éteint : ni porte ni remote", function()
			local s = serveur()
			expect(s.doors).to.equal(0)
			local player = s.join(1)
			expect(pcall(s.call, player, "ChambreEtat")).to.equal(false)
		end)
	end)

	describe("Chambre, dans une seconde place (placeId rempli)", function()
		local function world()
			local w = { trips = {}, notes = {}, fail = false, sources = {} }
			function w.deps(here, private)
				return {
					placeId = 777,
					here = here,
					privateServerId = private,
					reserve = function()
						return true, "code-1", "prive-1"
					end,
					teleport = function(player, place, code, data)
						if w.fail then
							return false
						end
						table.insert(
							w.trips,
							{ id = player.UserId, place = place, code = code, data = data }
						)
						return true
					end,
					sourcePlace = function(player)
						local s = w.sources[player.UserId]
						return if s then s[1] else 0, if s then s[2] else nil
					end,
					save = function(key, record)
						w.notes[key] = copy(record)
						return true
					end,
					onFail = function(run)
						w.failed = run
					end,
					load = function(key)
						return true, copy(w.notes[key])
					end,
				}
			end
			return w
		end

		it(
			"départ sauvegardé vers le serveur privé ; échec : on reste et rien ne bouge",
			function()
				flagged(function()
					local w = world()
					local s = serveur(w.deps(100, ""))
					local player, data = s.join(1)
					local before = copy(data)
					w.fail = true
					expect(s.call(player, "ChambreEntrer", 0).reason).to.equal("teleport")
					expect(s.at(player).X).to.equal(DOOR.x)
					expect(data.house).to.equal(before.house)
					expect(data.ecus).to.equal(before.ecus)
					w.fail = false
					expect(s.call(player, "ChambreEntrer", 0).ok).to.equal(true)
					expect(s.flushed >= 1).to.equal(true)
					expect(w.trips[1].place).to.equal(777)
					expect(w.trips[1].code).to.equal("code-1")
					expect(w.notes["prive-1"].owner).to.equal(1)
					expect(w.notes["prive-1"].place).to.equal(100)
				end)
			end
		)

		it(
			"dans la seconde place : chambre du propriétaire, invité admis, inconnu et serveur public renvoyés",
			function()
				flagged(function()
					local w = world()
					w.notes["prive-1"] = { owner = 1, guests = { ["2"] = true }, place = 100 }
					local s = serveur(w.deps(777, "prive-1"))
					expect(s.doors).to.equal(0)
					local owner, data = s.join(1)
					s.service.arrived(owner)
					expect(s.at(owner).X > 80000).to.equal(true)
					expect(s.call(owner, "ChambrePoser", "coffre", 0, 0, 0).ok).to.equal(true)
					local guest = s.join(2)
					s.service.arrived(guest)
					expect(s.call(guest, "ChambreEtat").vue.inside).to.equal(true)
					local stranger = s.join(3)
					s.service.arrived(stranger)
					expect(w.trips[#w.trips].id).to.equal(3)
					expect(w.trips[#w.trips].place).to.equal(100)
					w.fail = true
					expect(s.call(owner, "ChambreSortir").reason).to.equal("teleport")
					expect(s.call(owner, "ChambreEtat").vue.own).to.equal(true)
					w.fail = false
					expect(s.call(owner, "ChambreSortir").ok).to.equal(true)
					expect(w.trips[#w.trips].data.chambre).to.equal("porte")
					expect(Chambre.layout(data).items[1].id).to.equal("coffre")
					expect(data.chambre.carton.coffre).to.equal(nil)
				end)
			end
		)

		it(
			"au retour en ville, on arrive devant la porte ; une autre origine ne déplace personne",
			function()
				flagged(function()
					local w = world()
					local s = serveur(w.deps(100, ""))
					w.sources[1] = { 777, { chambre = "porte" } }
					w.sources[2] = { 555, { chambre = "porte" } }
					local player = s.join(1, nil, true)
					local other = s.join(2, nil, true)
					s.service.arrived(player)
					s.service.arrived(other)
					expect(math.abs(s.at(player).X - DOOR.x) < 1).to.equal(true)
					expect(s.at(other).X).to.equal(DOOR.x + 500)
				end)
			end
		)
	end)
end
