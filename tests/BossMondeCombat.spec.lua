--!nocheck
-- Les boss de data/boss joués dans le monde : le vrai WorldService, MonsterService, CombatService et
-- BossMondeCombat sur un faux serveur. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Catalogue = (require :: any)("../src/shared/data/boss/Catalogue")
	local CombatConfig = (require :: any)("../src/shared/data/CombatConfig")
	local BOSS = "golem_livre_rose"
	local PV =
		math.floor(100 / CombatConfig.attackCooldown * Catalogue.parId[BOSS].healthSeconds + 0.5)
	local MAISON = 5000
	-- Le repaire du gardien (WorldService) et la hauteur de la carte à cet endroit.
	local GARDIEN = { x = 9760, z = -16720 }
	local ALTITUDE = 2000

	local function nothing() end

	local function avecDrapeaux(boss, annonces, essai)
		local features = ServerConfig.features
		local avant = { features.bossPhasesNouveaux, features.bossTelegraph }
		features.bossPhasesNouveaux, features.bossTelegraph = boss, annonces
		local ok, err = pcall(essai)
		features.bossPhasesNouveaux, features.bossTelegraph = avant[1], avant[2]
		if not ok then
			error(err, 0)
		end
	end

	local function monter()
		local faits, recompenses, butins = {}, {}, {}
		local monde
		monde = Faux.monde({
			services = { Lighting = { ClockTime = 12 }, Debris = { AddItem = nothing } },
			doubles = {
				ClassService = {},
				SlimeIntroModel = {},
				FinisherService = { onMonsterKill = nothing },
				ForgeService = {
					pushInitial = nothing,
					lootContext = {
						armor = {},
						weapons = {},
						materials = {},
						categories = { "epees" },
					},
					addMaterial = function(player)
						butins[player.UserId] = (butins[player.UserId] or 0) + 1
						return true
					end,
					grantDrop = function()
						return true
					end,
				},
				GameEvents = {
					emit = function(player, name, payload)
						table.insert(faits, { id = player.UserId, name = name, payload = payload })
					end,
					quest = nothing,
				},
				ProgressionService = {
					levelOf = function(player)
						return if monde.profils[player] then monde.profils[player].level else 0
					end,
					referenceDamage = function()
						return 100
					end,
					destinyBonus = function()
						return 0
					end,
					damageOf = function()
						return 100
					end,
					pushInitial = nothing,
					grant = nothing,
					rewardKill = function(player, _, factor)
						recompenses[player.UserId] = (recompenses[player.UserId] or 0)
							+ (factor or 1)
						return 0, 0
					end,
				},
			},
		})
		monde.workspace.GetServerTimeNow = function()
			return monde.unix
		end
		-- Sol partout, à la hauteur de la carte : un rayon parti trop bas passe sous la montagne et ne touche rien.
		monde.workspace.Raycast = function(_, origin, direction)
			local sol = if origin.X == GARDIEN.x and origin.Z == GARDIEN.z then ALTITUDE else 0
			if direction.Y < -100 and origin.Y > sol and origin.Y + direction.Y <= sol then
				return { Position = Faux.Vector3.new(origin.X, sol, origin.Z), Material = "Rock" }
			end
			return nil
		end
		local world = monde.create("Model")
		local camps = monde.create("Folder")
		camps.Name = "Camps"
		camps.Parent = world
		local camp = monde.create("Part")
		camp.Name = "Camp"
		camp.Position = Faux.Vector3.new(MAISON, 0, MAISON)
		camp:SetAttribute("Level", 19)
		camp:SetAttribute("Count", 2)
		camp:SetAttribute("Radius", 10)
		camp:SetAttribute("NameKey", "monster_" .. BOSS)
		camp.Parent = camps
		local WorldService = monde.service("WorldService")
		WorldService.start(world)
		local Combat = monde.service("CombatService")
		local outils = { faits = faits, recompenses = recompenses, butins = butins }
		function outils.cibles(x, z, y)
			return Combat.foesNear(Faux.Vector3.new(x or MAISON, y or 0, z or MAISON), 100)
		end
		function outils.boss()
			return outils.cibles()[1]
		end
		function outils.vie()
			return outils.boss().part:GetAttribute("Health")
		end
		function outils.compte(nom, id)
			local n = 0
			for _, fait in faits do
				n += if fait.name == nom and (id == nil or fait.id == id) then 1 else 0
			end
			return n
		end
		function outils.messages(nom, player)
			local n = 0
			for _, push in monde.pushes do
				n += if push.name == nom and (player == nil or push.player == player) then 1 else 0
			end
			return n
		end
		-- Place le joueur à quelques pas du repaire, où qu'aille le boss.
		function outils.approche(player)
			local maison = outils.maison
			monde.personnage(player, maison.X + 8, 0, maison.Z + 8)
		end
		function outils.loin(player)
			monde.personnage(player, 0, 0, 0)
		end
		function outils.soigne(joueurs)
			for _, player in joueurs do
				player.Character:FindFirstChildOfClass("Humanoid").Health = 100
			end
		end
		local premier = outils.cibles()[1]
		outils.maison = if premier then premier.part.Position else nil
		return monde, outils
	end

	local function joueur(monde, id, level)
		return monde.joueur(id, Faux.profil(level or 19), 0, 0, 0)
	end

	-- Frappe le boss jusqu'à sa mort : les coups tombent dans le vide pendant les changements de phase.
	local function abattre(monde, outils, joueurs)
		local part = outils.boss().part
		local vieDepart = PV
		for _ = 1, 400 do
			for _, player in joueurs do
				local cible = outils.boss()
				if cible == nil or cible.part ~= part then
					return
				end
				cible.damage(math.ceil(vieDepart / 25), player)
			end
			outils.soigne(joueurs)
			monde.avance(1, 0.2)
		end
	end

	describe("BossMondeCombat : drapeaux éteints", function()
		it("laissent les créatures rares comme avant", function()
			for _, drapeaux in { { false, false }, { true, false }, { false, true } } do
				avecDrapeaux(drapeaux[1], drapeaux[2], function()
					local monde, outils = monter()
					expect(#outils.cibles()).to.equal(2)
					local part = outils.boss().part
					expect(part:GetAttribute("Boss")).to.equal(false)
					expect(part:GetAttribute("BossPilote")).to.equal(nil)
					expect(part:GetAttribute("MaxHealth") < PV / 5).to.equal(true)
					local a = joueur(monde, 1)
					outils.approche(a)
					monde.avance(15, 0.2)
					expect(outils.messages("BossTelegraph")).to.equal(0)
					expect(#outils.cibles(GARDIEN.x, GARDIEN.z, ALTITUDE)).to.equal(0)
				end)
			end
		end)
	end)

	describe("BossMondeCombat : allumé", function()
		it("est seul, avec la vie d'un boss, et dort tant qu'on est loin", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				expect(#outils.cibles()).to.equal(1)
				local part = outils.boss().part
				expect(part:GetAttribute("Boss")).to.equal(true)
				expect(part:GetAttribute("MaxHealth")).to.equal(PV)
				joueur(monde, 1)
				monde.avance(20, 0.2)
				expect(outils.messages("BossPhaseChanged")).to.equal(0)
				expect(outils.messages("BossTelegraph")).to.equal(0)
			end)
		end)

		it("se réveille à l'approche, annonce, puis blesse qui reste dans la zone", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local a = joueur(monde, 1)
				outils.approche(a)
				monde.avance(2, 0.2)
				expect(outils.messages("BossPhaseChanged", a) >= 1).to.equal(true)
				expect(outils.messages("BossTelegraph", a)).to.equal(0)
				local humanoid = a.Character:FindFirstChildOfClass("Humanoid")
				expect(humanoid.Health).to.equal(100)
				monde.avance(3, 0.2)
				local zones = monde.dernier(a, "BossTelegraph")
				expect(zones).to.be.ok()
				expect(zones.boss).to.equal(BOSS)
				expect(#zones.zones > 0).to.equal(true)
				monde.avance(12, 0.2)
				expect(humanoid.Health < 100).to.equal(true)
				-- Les attaques ordinaires restent coupées.
				expect(outils.boss().part:GetAttribute("AttackCount")).to.equal(0)
			end)
		end)

		it("à trois : plus de vie, une seule mort, butin et faits partagés", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local joueurs = { joueur(monde, 1), joueur(monde, 2), joueur(monde, 3) }
				for _, player in joueurs do
					outils.approche(player)
				end
				monde.avance(1, 0.2)
				for _, player in joueurs do
					outils.boss().damage(10, player)
				end
				expect(outils.boss().part:GetAttribute("MaxHealth") > PV * 2).to.equal(true)
				expect(outils.boss().part:GetAttribute("MaxHealth") < PV * 2.4).to.equal(true)
				abattre(monde, outils, joueurs)
				expect(#outils.cibles()).to.equal(0)
				for id = 1, 3 do
					expect(outils.compte("bossKilled", id)).to.equal(1)
					expect(outils.recompenses[id] > 0).to.equal(true)
				end
				expect(outils.compte("bossKilled")).to.equal(3)
				expect(outils.compte("kill")).to.equal(1)
				local total = outils.recompenses[1] + outils.recompenses[2] + outils.recompenses[3]
				-- Une créature rare paie double, partagée : jamais trois fois.
				expect(math.abs(total - 2) < 0.01).to.equal(true)
				-- Il ne revient pas au bout des 90 secondes d'une créature rare, mais après le délai d'un boss.
				for _, player in joueurs do
					outils.loin(player)
				end
				monde.avance(200, 1)
				expect(#outils.cibles()).to.equal(0)
				monde.avance(750, 1)
				expect(#outils.cibles()).to.equal(1)
				expect(outils.vie()).to.equal(PV)
			end)
		end)

		it("ne prend aucun coup pendant un changement de phase", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local a = joueur(monde, 1)
				outils.approche(a)
				monde.avance(1, 0.2)
				outils.boss().damage(PV * 0.5, a)
				local apres = outils.vie()
				expect(outils.boss().part:GetAttribute("BossPhase")).to.equal(2)
				outils.boss().damage(1000, a)
				expect(outils.vie()).to.equal(apres)
				monde.avance(4, 0.2)
				outils.boss().damage(1000, a)
				expect(outils.vie()).to.equal(apres - 1000)
			end)
		end)

		it("rend sa vie quand tout le monde part, et oublie les anciens coups", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local a, b = joueur(monde, 1), joueur(monde, 2)
				outils.approche(a)
				monde.avance(1, 0.2)
				outils.boss().damage(PV * 0.4, a)
				expect(outils.vie() < PV).to.equal(true)
				outils.loin(a)
				monde.avance(4, 0.2)
				expect(outils.vie() < PV).to.equal(true)
				local avant = outils.messages("BossTelegraph")
				monde.avance(6, 0.2)
				expect(outils.vie()).to.equal(PV)
				expect(outils.boss().part:GetAttribute("BossPhase")).to.equal(1)
				monde.avance(20, 0.2)
				expect(outils.messages("BossTelegraph")).to.equal(avant)
				outils.approche(b)
				monde.avance(1, 0.2)
				abattre(monde, outils, { b })
				expect(outils.recompenses[1]).to.equal(nil)
				expect(outils.recompenses[2]).to.equal(2)
				expect(outils.compte("bossKilled")).to.equal(1)
			end)
		end)

		it("mort, il ne se repaie pas et n'annonce plus rien", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local a = joueur(monde, 1)
				outils.approche(a)
				monde.avance(1, 0.2)
				local cible = outils.boss()
				abattre(monde, outils, { a })
				local annonces, paye = outils.messages("BossTelegraph"), outils.recompenses[1]
				cible.damage(1e9, a)
				monde.avance(20, 0.2)
				expect(outils.compte("bossKilled")).to.equal(1)
				expect(outils.compte("kill")).to.equal(1)
				expect(outils.recompenses[1]).to.equal(paye)
				expect(outils.messages("BossTelegraph")).to.equal(annonces)
			end)
		end)

		it("pose le gardien de la forge sur la terrasse, et il s'y réveille", function()
			avecDrapeaux(true, true, function()
				local monde, outils = monter()
				local cibles = outils.cibles(GARDIEN.x, GARDIEN.z, ALTITUDE)
				expect(#cibles).to.equal(1)
				local part = cibles[1].part
				expect(part:GetAttribute("Species")).to.equal("golem_duo_noir_blanc")
				expect(part:GetAttribute("Boss")).to.equal(true)
				expect(part:GetAttribute("BossPilote")).to.equal(true)
				local a = joueur(monde, 1, 191)
				monde.personnage(a, GARDIEN.x, ALTITUDE, GARDIEN.z + 20)
				monde.avance(8, 0.2)
				local zones = monde.dernier(a, "BossTelegraph")
				expect(zones and zones.boss).to.equal("gardien_de_la_forge")
			end)
		end)

		it(
			"garde le gardien à plus de 150 studs de tout point d'histoire et de toute ville",
			function()
				avecDrapeaux(true, true, function()
					local _, outils = monter()
					local repaire = outils.cibles(GARDIEN.x, GARDIEN.z, ALTITUDE)[1].part.Position
					local function loin(x, z)
						return math.sqrt((x - repaire.X) ^ 2 + (z - repaire.Z) ^ 2)
					end
					local points, vus = 0, {}
					local function parcourir(valeur, source)
						if type(valeur) ~= "table" or vus[valeur] then
							return
						end
						vus[valeur] = true
						if type(valeur.x) == "number" and type(valeur.z) == "number" then
							points += 1
							assert(
								loin(valeur.x, valeur.z) > 150,
								`{source} : un point d'histoire en ({valeur.x}, {valeur.z}) est trop près`
							)
						end
						for _, dedans in valeur do
							parcourir(dedans, source)
						end
					end
					for numero = 2, 8 do
						local nom = "Chapitre" .. numero
						parcourir((require :: any)("../src/server/histoire/" .. nom), nom)
					end
					local crypte = (require :: any)("../src/server/donjons/CrypteDesTroisCouronnes")
					parcourir(crypte.entree, "Crypte")
					expect(points > 150).to.equal(true)
					for _, ville in (require :: any)("../src/shared/data/RegionMap").towns do
						expect(loin(ville.x, ville.z) > ville.radius).to.equal(true)
					end
				end)
			end
		)

		it("le pose sur un sol sec et peu pentu", function()
			local CarteRelief = (require :: any)("../src/shared/logic/CarteRelief")
			local relief = CarteRelief.new((require :: any)("../src/shared/data/carte"))
			local bas, haut = math.huge, -math.huge
			for dx = -40, 40, 10 do
				for dz = -40, 40, 10 do
					local hauteur, eau = relief.sample(GARDIEN.x + dx, GARDIEN.z + dz)
					expect(eau).to.equal(nil)
					bas, haut = math.min(bas, hauteur), math.max(haut, hauteur)
				end
			end
			expect(haut - bas < 4).to.equal(true)
			expect(math.abs(relief.height(GARDIEN.x, GARDIEN.z) - ALTITUDE) < 5).to.equal(true)
		end)
	end)
end
