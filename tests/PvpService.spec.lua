--!nocheck
-- Les vrais PvpService, CrimeService, PrisonService, CombatService et DeathService avec de faux joueurs : zones avant
-- les dégâts, crime, prime, prison, départ en plein combat, meurtres répétés. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Crime = (require :: any)("../src/shared/logic/Crime")

	-- Loin de toute ville ; Hautépine et ses abords ; la Tour.
	local WILD = { -29840, -5520 }
	local TOWN = { -1000, -10750 }
	local GUARDED = { -1000 + 1700 + 400, -10750 }

	local FLAGS = { "pvp", "crime", "prison" }

	-- Lance `scenario` avec les drapeaux voulus, puis les remet.
	local function avec(flags, scenario)
		local avant = {}
		for _, flag in FLAGS do
			avant[flag] = ServerConfig.features[flag]
			ServerConfig.features[flag] = flags[flag] == true
		end
		local ok, message = pcall(function()
			local monde = Faux.monde()
			local w = { monde = monde }
			local holder = monde.service("PlayerService")
			holder.setReclaimer = function(reclaim)
				monde.reclaim = reclaim
			end
			w.Death = monde.service("DeathService")
			w.Death.start()
			w.Combat = monde.service("CombatService")
			w.Prison = monde.service("PrisonService")
			w.Crime = monde.service("CrimeService")
			w.Pvp = monde.service("PvpService")
			local deps = {
				getData = function(player)
					return monde.profils[player]
				end,
				now = function()
					return monde.clock
				end,
			}
			if flags.prison then
				w.Prison.start({
					getData = deps.getData,
					now = deps.now,
					moveTo = function(player, position)
						player.Character:PivotTo(
							Faux.CFrame.new(position.X, position.Y, position.Z)
						)
					end,
					moveToTown = function(player, x, z)
						player.Character:PivotTo(Faux.CFrame.new(x, 0, z))
					end,
				})
			end
			if flags.crime then
				w.Crime.start({ getData = deps.getData })
			end
			w.Pvp.start(deps)

			-- Joueur prêt, sorti de sa protection d'arrivée, en mode attaque.
			function w.joueur(id, level, at, extra)
				at = at or WILD
				local data = Faux.profil(level or 20, extra)
				data.ecus = 10000
				local player = monde.joueur(id, data, at[1], 0, at[2])
				return player, data
			end
			function w.pose(player, at, y)
				player.Character:PivotTo(Faux.CFrame.new(at[1], y or 0, at[2]))
			end
			function w.pret(...)
				monde.avance(61)
				for _, player in { ... } do
					monde.appelle(player, "PvpSetHostile", true)
				end
			end
			function w.coup(a, v, amount)
				local root = v.Character:FindFirstChild("HumanoidRootPart")
				for _, foe in w.Combat.foesNear(root.Position, 8, a) do
					if foe.player == v then
						foe.damage(amount or 100, a)
						return true
					end
				end
				return false
			end
			function w.vie(player)
				return player.Character:FindFirstChildOfClass("Humanoid").Health
			end
			function w.tue(a, v)
				for _ = 1, 40 do
					if w.vie(v) <= 0 or not w.coup(a, v, 1000) then
						break
					end
				end
				monde.avance(1)
			end
			function w.reapparait(player, at)
				monde.personnage(player, at[1], 0, at[2])
				monde.avance(1.5)
			end
			scenario(w, monde)
			expect(monde.compte("pvp_watch_error")).to.equal(0)
			expect(monde.compte("crime_watch_error")).to.equal(0)
			expect(monde.compte("prison_watch_error")).to.equal(0)
			expect(monde.compte("warn")).to.equal(0)
		end)
		for _, flag in FLAGS do
			ServerConfig.features[flag] = avant[flag]
		end
		if not ok then
			error(message, 0)
		end
	end
	local ALL = { pvp = true, crime = true, prison = true }

	describe("PvpService : la porte", function()
		it("drapeau éteint : aucun joueur n'en blesse un autre", function()
			avec({ crime = true, prison = true }, function(w, monde)
				local a, b = w.joueur(1), w.joueur(2)
				monde.avance(61)
				w.Pvp.setHostile(a, true)
				expect((w.Pvp.canHurt(a, b))).to.equal(false)
				expect(w.coup(a, b)).to.equal(false)
				expect(w.vie(b)).to.equal(100)
			end)
		end)
		it("laisse passer en terres sauvages, jamais en ville ni à l'arrivée", function()
			avec(ALL, function(w, monde)
				local a, b = w.joueur(1), w.joueur(2)
				expect(select(2, w.Pvp.canHurt(a, b))).to.equal("arrival_attacker")
				monde.avance(61)
				expect(select(2, w.Pvp.canHurt(a, b))).to.equal("peaceful")
				w.pret(a)
				expect((w.Pvp.canHurt(a, b))).to.equal(true)
				expect(w.coup(a, b)).to.equal(true)
				expect(w.vie(b) < 100).to.equal(true)
				expect(w.Pvp.inCombat(b)).to.equal(true)
				w.pose(a, TOWN)
				w.pose(b, TOWN)
				expect(select(2, w.Pvp.canHurt(a, b))).to.equal("safe_zone")
				expect(w.coup(a, b)).to.equal(false)
				expect(monde.dernier(a, "PvpState").refusal).to.equal("safe_zone")
				-- Qui sort de la ville a un instant avant d'être frappé.
				w.pose(a, WILD)
				w.pose(b, WILD)
				expect(select(2, w.Pvp.canHurt(a, b))).to.equal("not_warned")
				monde.avance(6)
				expect((w.Pvp.canHurt(a, b))).to.equal(true)
			end)
		end)
		it("redemande la zone à l'instant du coup (projectile, brûlure)", function()
			avec(ALL, function(w)
				local a, b = w.joueur(1), w.joueur(2)
				w.pret(a)
				local foes = w.Combat.foesNear(b.Character:GetPivot().Position, 8, a)
				expect(#foes).to.equal(1)
				w.pose(b, TOWN)
				foes[1].damage(100, a)
				expect(w.vie(b)).to.equal(100)
			end)
		end)
		it("ne fait rien perdre à la victime de qui la dépasse de plus de 30 niveaux", function()
			avec(ALL, function(w, monde)
				local a = w.joueur(1, 80)
				local b, data = w.joueur(2, 20, WILD, { materials = { fer_brut = 5 } })
				monde.hasard = function()
					return 0
				end
				w.pret(a)
				w.tue(a, b)
				expect(monde.dernier(b, "DeathState").cause).to.equal("player")
				expect(data.materials.fer_brut).to.equal(5)
			end)
		end)
	end)

	describe("PvpService : crime, prime, prison", function()
		it("suspect puis recherché ; le même mort ne gonfle pas deux fois la prime", function()
			avec(ALL, function(w, monde)
				local a, da = w.joueur(1, 20, GUARDED)
				local b = w.joueur(2, 20, GUARDED)
				w.pret(a)
				w.coup(a, b, 10)
				expect(Crime.read(da).state).to.equal("suspect")
				expect(monde.dernier(a, "CrimeState").state).to.equal("suspect")
				w.tue(a, b)
				expect(Crime.read(da).state).to.equal("criminel")
				local prime = Crime.read(da).bounty
				expect(prime > 0).to.equal(true)
				w.reapparait(b, GUARDED)
				-- Protégé à la réapparition.
				expect(w.coup(a, b)).to.equal(false)
				monde.avance(61)
				w.tue(a, b)
				expect(monde.compte("death_penalty")).to.equal(2)
				expect(Crime.read(da).bounty).to.equal(prime)
				expect(monde.compte("crime_murder")).to.equal(2)
			end)
		end)
		it("tué dix fois par la même main : plus rien ne tombe à la onzième", function()
			avec(ALL, function(w, monde)
				monde.hasard = function()
					return 0
				end
				local a = w.joueur(1)
				local b, data = w.joueur(2)
				w.pret(a)
				for tour = 1, 11 do
					data.materials.fer_brut = 1
					w.tue(a, b)
					expect(data.materials.fer_brut == nil).to.equal(tour <= 10)
					w.reapparait(b, WILD)
					monde.avance(61)
				end
			end)
		end)
		it("riposter n'est pas un crime ; frapper un recherché non plus", function()
			avec(ALL, function(w)
				local a, da = w.joueur(1, 20, GUARDED)
				local b, db = w.joueur(2, 20, GUARDED)
				w.pret(a)
				w.coup(a, b, 10)
				expect(w.coup(b, a, 10)).to.equal(true)
				expect(Crime.read(db).state).to.equal("innocent")
				expect(Crime.read(da).state).to.equal("suspect")
			end)
		end)
		it("un chasseur sous contrat envoie sa cible en cellule, payé une fois", function()
			avec(ALL, function(w, monde)
				local TOWER = { -3800, -5400 }
				local cell = monde.piece("Cellule O1", "CellulePrison", 9500, 0, -16500)
				local hunter, dh = w.joueur(1, 20, TOWER)
				local target, dt = w.joueur(2, 20, TOWER)
				Crime.murder(dt, { victimId = 77, level = 20, day = 1 })
				local board = monde.appelle(hunter, "BountyBoard")
				expect(board.entries[1].userId).to.equal(2)
				expect(monde.appelle(hunter, "BountyTake", 2).ok).to.equal(true)
				w.pose(hunter, WILD)
				w.pose(target, WILD)
				w.pret(hunter)
				local avant = dh.ecus
				w.tue(hunter, target)
				expect(Crime.read(dt).state).to.equal("prison")
				expect(Crime.read(dh).state).to.equal("innocent")
				expect(dh.ecus > avant).to.equal(true)
				expect(dh.ecus - avant).to.equal(10000 - dt.ecus)
				expect(monde.dernier(hunter, "CrimeState").notice).to.equal("paie")
				w.reapparait(target, WILD)
				expect(target.Character:GetPivot().Position.X).to.equal(cell.Position.X)
				-- Un prisonnier ne frappe ni n'est frappé.
				expect((w.Pvp.canHurt(hunter, target))).to.equal(false)
			end)
		end)
		it("amende et reddition : au guichet seulement", function()
			avec(ALL, function(w, monde)
				local a, da = w.joueur(1)
				Crime.murder(da, { victimId = 77, level = 20, day = 1 })
				expect(monde.appelle(a, "CrimeFine").reason).to.equal("too_far")
				expect(monde.appelle(a, "CrimeSurrender").reason).to.equal("too_far")
				w.pose(a, TOWN)
				local paid = monde.appelle(a, "CrimeFine")
				expect(paid.ok).to.equal(true)
				expect(da.ecus).to.equal(10000 - paid.paid)
				Crime.murder(da, { victimId = 78, level = 20, day = 1 })
				expect(monde.appelle(a, "CrimeSurrender").ok).to.equal(true)
				expect(Crime.read(da).state).to.equal("prison")
			end)
		end)
		it("peine : travail, temps de jeu, puis sortie à Vigile-sur-Neige", function()
			avec(ALL, function(w, monde)
				local a, da = w.joueur(1, 20, TOWN)
				Crime.murder(da, { victimId = 77, level = 20, day = 1 })
				monde.appelle(a, "CrimeSurrender")
				local peine = Crime.read(da).sentence
				-- Immobile : la peine n'avance pas.
				monde.avance(20)
				expect(Crime.read(da).sentence).to.equal(peine)
				expect(monde.appelle(a, "PrisonWork", "casser_pierres").ok).to.equal(true)
				expect(monde.appelle(a, "PrisonWorkDone").reason).to.equal("too_soon")
				monde.avance(21)
				expect(monde.appelle(a, "PrisonWorkDone").ok).to.equal(true)
				expect(Crime.read(da).sentence < peine).to.equal(true)
				for tour = 1, 200 do
					if Crime.read(da).state ~= "prison" then
						break
					end
					w.pose(a, { TOWN[1] + (tour % 2) * 10, TOWN[2] })
					monde.avance(5)
				end
				expect(Crime.read(da).state).to.equal("innocent")
				expect(monde.dernier(a, "PrisonState").event).to.equal("freed")
			end)
		end)
		it("évasion à deux : la ronde passe, ou les deux sortent recherchés", function()
			avec(ALL, function(w, monde)
				local a, da = w.joueur(1, 20, TOWN)
				local b, db = w.joueur(2, 20, TOWN)
				for _, data in { da, db } do
					Crime.murder(data, { victimId = 77, level = 20, day = 1 })
				end
				monde.appelle(a, "CrimeSurrender")
				monde.appelle(b, "CrimeSurrender")
				local hasard = 0
				monde.hasard = function()
					return hasard
				end
				expect(monde.appelle(a, "PrisonEscape", "grille").step).to.equal("waiting")
				expect(monde.appelle(b, "PrisonEscape", "grille").step).to.equal("caught")
				expect(monde.appelle(a, "PrisonEscape", "grille").reason).to.equal("cooldown")
				monde.avance(181)
				hasard = 0.9
				for _, stage in { "grille", "egout", "porte" } do
					monde.appelle(a, "PrisonEscape", stage)
					expect(monde.appelle(b, "PrisonEscape", stage).ok).to.equal(true)
				end
				expect(Crime.read(da).state).to.equal("criminel")
				expect(Crime.read(db).state).to.equal("criminel")
				expect(Crime.read(da).bounty > 0).to.equal(true)
			end)
		end)
	end)

	describe("PvpService : partir en plein combat", function()
		local function bagarre(w, _monde)
			local a, da = w.joueur(1, 20, GUARDED)
			local b, db = w.joueur(2, 20, GUARDED, { materials = { fer_brut = 4 } })
			w.pret(a)
			w.coup(a, b, 50)
			return a, da, b, db
		end
		local function corps(monde)
			return monde.workspace:FindFirstChild("Corps_J2")
		end
		it("le corps reste, tombe une seule fois, et coûte comme une mort", function()
			avec(ALL, function(w, monde)
				monde.hasard = function()
					return 0
				end
				local a, da, b, db = bagarre(w, monde)
				monde.quitte(b)
				expect(corps(monde)).to.be.ok()
				expect(monde.profils[b]).to.equal(db)
				local at = corps(monde):FindFirstChild("HumanoidRootPart").Position
				for _ = 1, 20 do
					for _, foe in w.Combat.foesNear(at, 8, a) do
						foe.damage(1000, a)
					end
				end
				expect(corps(monde)).to.equal(nil)
				expect(monde.profils[b]).to.equal(nil)
				expect(db.materials.fer_brut).to.equal(nil)
				expect(da.materials.fer_brut).to.equal(4)
				expect(monde.compte("death_penalty")).to.equal(1)
				expect(Crime.read(da).state).to.equal("criminel")
			end)
		end)
		it("s'il tient 20 secondes, rien n'est perdu et le profil se ferme", function()
			avec(ALL, function(w, monde)
				local _, _, b, db = bagarre(w, monde)
				monde.quitte(b)
				monde.avance(21)
				expect(corps(monde)).to.equal(nil)
				expect(monde.profils[b]).to.equal(nil)
				expect(db.materials.fer_brut).to.equal(4)
				expect(monde.compte("death_penalty")).to.equal(0)
			end)
		end)
		it("revenir reprend le corps avec la vie qui restait", function()
			avec(ALL, function(w, monde)
				local _, _, b = bagarre(w, monde)
				local vie = w.vie(b)
				monde.quitte(b)
				monde.avance(5)
				monde.reclaim(2)
				expect(corps(monde)).to.equal(nil)
				expect(monde.profils[b]).to.equal(nil)
				local retour = w.joueur(2, 20, GUARDED)
				monde.avance(0.2)
				expect(math.abs(w.vie(retour) - vie) < 1e-6).to.equal(true)
			end)
		end)
		it("hors combat, on part sans laisser de corps", function()
			avec(ALL, function(w, monde)
				local _, _, b = bagarre(w, monde)
				monde.avance(16)
				monde.quitte(b)
				expect(corps(monde)).to.equal(nil)
				expect(monde.profils[b]).to.equal(nil)
			end)
		end)
		it("se jeter dans le vide compte pour l'agresseur, crime compris", function()
			avec(ALL, function(w, monde)
				local _, da, b = bagarre(w, monde)
				b.Character:FindFirstChildOfClass("Humanoid").Health = 0
				monde.avance(1)
				expect(monde.dernier(b, "DeathState").cause).to.equal("player")
				expect(Crime.read(da).state).to.equal("criminel")
				expect(monde.compte("crime_murder")).to.equal(1)
			end)
		end)
	end)
end
