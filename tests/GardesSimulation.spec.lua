--!nocheck
-- Les vrais GardesService, CrimeService, PrisonService et PvpService avec de faux joueurs : crime, sommation,
-- arrestation, peine, travail ou évasion, sortie, y compris déconnecté. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Crime = (require :: any)("../src/shared/logic/Crime")
	local Prison = (require :: any)("../src/shared/logic/Prison")
	local PrisonData = (require :: any)("../src/shared/data/PrisonData")
	local GardesData = (require :: any)("../src/shared/data/GardesData")
	local ServicesVilleData = (require :: any)("../src/shared/data/ServicesVilleData")

	local FLAGS = { "pvp", "crime", "prison", "gardes" }
	local POSTE = ServicesVilleData.villes.hautepine.poste
	local AU_POSTE = { POSTE[1] + 25, POSTE[3] }
	local WILD = { -29840, -5520 }

	local function criminel(data)
		Crime.murder(data, { victimId = 99, level = data.level, day = 1, witnesses = 0 })
	end

	local function avec(flags, scenario)
		local avant = {}
		for _, flag in FLAGS do
			avant[flag] = ServerConfig.features[flag]
			ServerConfig.features[flag] = flags[flag] == true
		end
		local ok, message = pcall(function()
			-- Le faux serveur ne connaît pas les énumérations d'interface.
			local monde = Faux.monde({ services = {} })
			local w = { monde = monde }
			local holder = monde.service("PlayerService")
			holder.setReclaimer = function(reclaim)
				monde.reclaim = reclaim
			end
			w.Death = monde.service("DeathService")
			w.Death.start()
			w.Combat = monde.service("CombatService")
			w.Gardes = monde.service("GardesService")
			w.Prison = monde.service("PrisonService")
			w.Crime = monde.service("CrimeService")
			w.Pvp = monde.service("PvpService")
			local function getData(player)
				return monde.profils[player]
			end
			local function now()
				return monde.clock
			end
			w.corps = {}
			w.Gardes.start({
				getData = getData,
				now = now,
				ground = function(_, _, hint)
					return hint
				end,
				makeGuard = function(id)
					local model = monde.create("Model")
					model.Name = id
					local root = monde.create("Part")
					root.Name = "HumanoidRootPart"
					root.Parent = model
					model.Parent = monde.workspace
					w.corps[id] = model
					return model
				end,
			})
			w.Prison.start({
				getData = getData,
				now = now,
				moveTo = function(player, position)
					player.Character:PivotTo(Faux.CFrame.new(position.X, position.Y, position.Z))
				end,
				moveToTown = function(player, x, z)
					player.Character:PivotTo(Faux.CFrame.new(x, 0, z))
				end,
			})
			w.Crime.start({ getData = getData })
			w.Pvp.start({ getData = getData, now = now })

			function w.joueur(id, at, data)
				data = data or Faux.profil(20)
				data.ecus = 10000
				return monde.joueur(id, data, at[1], 0, at[2]), data
			end
			function w.ou(player)
				return player.Character:FindFirstChild("HumanoidRootPart").Position
			end
			function w.pose(player, at)
				player.Character:PivotTo(Faux.CFrame.new(at[1], 0, at[2]))
			end
			function w.etat(player)
				return Crime.read(monde.profils[player]).state
			end
			-- Le prisonnier remue dans sa cellule pendant `seconds` : c'est du temps de jeu.
			function w.purge(players, seconds)
				local side = 3
				for _ = 1, math.ceil(seconds / 5) do
					side = -side
					for _, player in players do
						if w.etat(player) == "prison" then
							local at = w.ou(player)
							player.Character:PivotTo(Faux.CFrame.new(at.X + side, at.Y, at.Z))
						end
					end
					monde.avance(5)
				end
			end
			function w.notices(player)
				local list = {}
				for _, push in monde.pushes do
					if
						push.player == player
						and push.name == "CrimeState"
						and push.payload.notice
					then
						table.insert(list, push.payload.notice)
					end
				end
				return table.concat(list, " ")
			end
			scenario(w, monde)
			for _, kind in
				{
					"gardes_watch_error",
					"crime_watch_error",
					"prison_watch_error",
					"pvp_watch_error",
					"gardes_model_error",
					"warn",
				}
			do
				expect(monde.compte(kind)).to.equal(0)
			end
		end)
		for _, flag in FLAGS do
			ServerConfig.features[flag] = avant[flag]
		end
		if not ok then
			error(message, 0)
		end
	end
	local ALL = { pvp = true, crime = true, prison = true, gardes = true }

	describe("Gardes en ville", function()
		it("drapeau éteint : aucun garde, aucune pièce", function()
			avec({ crime = true, prison = true }, function(w, monde)
				local a, data = w.joueur(1, AU_POSTE)
				criminel(data)
				monde.avance(60)
				expect(w.etat(a)).to.equal("criminel")
				expect(next(w.corps)).to.equal(nil)
				expect(#monde.collection:GetTagged("CellulePrison")).to.equal(0)
			end)
		end)
		it("l'innocent reste libre, même collé au garde", function()
			avec(ALL, function(w, monde)
				local a = w.joueur(1, AU_POSTE)
				monde.avance(90)
				expect(w.etat(a)).to.equal("innocent")
				expect(w.notices(a)).to.equal("")
			end)
		end)
		it("sommation, poursuite, arrestation, travail, peine, sortie", function()
			avec(ALL, function(w, monde)
				local a, data = w.joueur(1, AU_POSTE)
				criminel(data)
				monde.avance(10 + 3)
				expect(w.notices(a)).to.equal("sommation")
				expect(w.etat(a)).to.equal("criminel")
				monde.avance(20)
				expect(w.notices(a)).to.equal("sommation poursuite arrestation")
				expect(w.etat(a)).to.equal("prison")
				-- Dans sa cellule, posée par GardesService.
				local cell = monde.dernier(a, "PrisonState").cell
				local point = GardesData.cellules[cell]
				expect(math.abs(w.ou(a).X - point[1]) < 1).to.equal(true)
				expect(math.abs(w.ou(a).Z - point[3]) < 1).to.equal(true)
				local before = Crime.read(data).sentence
				expect(monde.appelle(a, "PrisonWork", "casser_pierres").ok).to.equal(true)
				monde.avance(PrisonData.activities.casser_pierres.seconds + 1)
				expect(monde.appelle(a, "PrisonWorkDone").ok).to.equal(true)
				expect(Crime.read(data).sentence < before).to.equal(true)
				w.purge({ a }, PrisonData.sentenceMax)
				expect(w.etat(a)).to.equal("innocent")
				expect(math.abs(w.ou(a).X - 5850) < 1).to.equal(true)
			end)
		end)
		it("qui se rend ou quitte la ville pendant la sommation n'est pas pris de force", function()
			avec(ALL, function(w, monde)
				local a, data = w.joueur(1, AU_POSTE)
				local b, other = w.joueur(2, AU_POSTE)
				criminel(data)
				criminel(other)
				monde.avance(12)
				expect(monde.appelle(a, "CrimeSurrender").ok).to.equal(true)
				w.pose(b, WILD)
				monde.avance(30)
				expect(w.etat(a)).to.equal("prison")
				expect(w.etat(b)).to.equal("criminel")
				expect(string.find(w.notices(b), "arrestation")).to.equal(nil)
			end)
		end)
		it("endort les gardes quand plus personne n'est là", function()
			avec(ALL, function(w, monde)
				local a = w.joueur(1, AU_POSTE)
				monde.avance(1)
				local guard = w.corps.garde_hautepine_1
				expect(guard.Parent).to.be.ok()
				w.pose(a, WILD)
				monde.avance(1)
				expect(guard.Parent).to.equal(nil)
			end)
		end)
	end)

	describe("Sortir de prison, toujours", function()
		it(
			"déconnecté : le temps hors ligne compte, même si le serveur s'est arrêté",
			function()
				avec(ALL, function(w, monde)
					local a, data = w.joueur(1, AU_POSTE)
					criminel(data)
					monde.avance(40)
					expect(w.etat(a)).to.equal("prison")
					-- Coupure sans rappel de départ : seul le dernier tampon reste.
					local saved = table.clone(data.crime)
					monde.quitte(a)
					monde.unix += 30
					local b = w.joueur(3, WILD)
					monde.quitte(b)
					expect(saved.seenAt > 0).to.equal(true)
					data.crime = saved
					local again = w.joueur(1, WILD, data)
					expect(w.etat(again)).to.equal("prison")
					local left = Crime.read(data).sentence
					expect(left < saved.sentence).to.equal(true)
					monde.quitte(again)
					monde.unix += PrisonData.sentenceMax
					local free = w.joueur(1, WILD, data)
					expect(w.etat(free)).to.equal("innocent")
				end)
			end
		)
		it("évasion à deux : dehors, hors de la ville, sans être repris aussitôt", function()
			avec(ALL, function(w, monde)
				monde.hasard = function()
					return 0.9
				end
				local a, data = w.joueur(1, AU_POSTE)
				local b, other = w.joueur(2, AU_POSTE)
				criminel(data)
				criminel(other)
				monde.avance(70)
				expect(w.etat(a)).to.equal("prison")
				expect(w.etat(b)).to.equal("prison")
				for _, stage in PrisonData.escape.stages do
					expect(monde.appelle(a, "PrisonEscape", stage).ok).to.equal(true)
					expect(monde.appelle(b, "PrisonEscape", stage).ok).to.equal(true)
				end
				for _, player in { a, b } do
					expect(w.etat(player)).to.equal("criminel")
					expect(w.ou(player).X).to.equal(GardesData.sortieEvasion.x)
					expect(w.ou(player).Z).to.equal(GardesData.sortieEvasion.z)
				end
				monde.avance(60)
				expect(w.etat(a)).to.equal("criminel")
			end)
		end)
		it("quatre essais abandonnés ne ferment pas l'Égout", function()
			avec(ALL, function(w, monde)
				local prisoners = {}
				for id = 1, 5 do
					local player, data = w.joueur(id, WILD)
					criminel(data)
					Prison.jail(data, "capture")
					w.Prison.place(player)
					prisoners[id] = player
				end
				for id = 1, 4 do
					expect(monde.appelle(prisoners[id], "PrisonEscape", "grille").ok).to.equal(true)
					monde.avance(PrisonData.escape.windowSeconds + 1)
				end
				expect(monde.appelle(prisoners[5], "PrisonEscape", "grille").ok).to.equal(true)
			end)
		end)
		it("plusieurs prisonniers : chacun sa cellule, tous sortent", function()
			avec(ALL, function(w, monde)
				local prisoners, cells = {}, {}
				for id = 1, 6 do
					local player, data = w.joueur(id, WILD)
					criminel(data)
					Prison.jail(data, "capture")
					w.Prison.place(player)
					local cell = monde.dernier(player, "PrisonState").cell
					expect(cells[cell]).to.equal(nil)
					cells[cell] = true
					prisoners[id] = player
				end
				w.purge(prisoners, PrisonData.sentenceMax + 10)
				for _, player in prisoners do
					expect(w.etat(player)).to.equal("innocent")
				end
			end)
		end)
	end)
end
