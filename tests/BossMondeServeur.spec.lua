--!nocheck
-- Le vrai WorldService et le vrai LootService sur un faux serveur : délai des boss, partage selon la participation,
-- fait « monsterKilled » avec espèce et région. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Bestiary = (require :: any)("../src/shared/data/Bestiary")

	local function nothing() end

	-- Monde local avec un camp ; `faits`, `recompenses` et `materiaux` gardent ce que le serveur a donné.
	local function mondeAvecCamp(nameKey, continent)
		local faits, recompenses, materiaux, pieces = {}, {}, {}, {}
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
					addMaterial = function(player, _id, n)
						materiaux[player.UserId] = (materiaux[player.UserId] or 0) + n
						return true
					end,
					grantDrop = function(player)
						pieces[player.UserId] = (pieces[player.UserId] or 0) + 1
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
					levelOf = function()
						return 20
					end,
					referenceDamage = function()
						return 100
					end,
					destinyBonus = function()
						return 0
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
		local world = monde.create("Model")
		world:SetAttribute("Continent", continent == true)
		if nameKey then
			local camps = monde.create("Folder")
			camps.Name = "Camps"
			camps.Parent = world
			local camp = monde.create("Part")
			camp.Name = "Camp"
			camp.Position = Faux.Vector3.new(5000, 0, 5000)
			camp:SetAttribute("Level", 10)
			camp:SetAttribute("Count", 1)
			camp:SetAttribute("Radius", 10)
			camp:SetAttribute("NameKey", nameKey)
			camp.Parent = camps
		end
		local WorldService = monde.service("WorldService")
		WorldService.start(world)
		local Combat = monde.service("CombatService")
		local function cibles()
			return Combat.foesNear(Faux.Vector3.new(5000, 0, 5000), 200)
		end
		return monde,
			{
				WorldService = WorldService,
				cibles = cibles,
				faits = faits,
				recompenses = recompenses,
				materiaux = materiaux,
				pieces = pieces,
			}
	end

	local function joueur(monde, id)
		return monde.joueur(id, Faux.profil(20), 0, 0, 0)
	end

	local function boss(monde, outils)
		local espece = Bestiary.zones[1].bosses[1]
		return outils.WorldService.spawnSpecial(
			{ species = espece, boss = true },
			20,
			Faux.Vector3.new(5000, 0, 5000),
			0,
			monde.workspace
		)
	end

	local function frappe(outils, player, amount)
		outils.cibles()[1].damage(amount, player)
	end

	describe("BossMonde : réapparition", function()
		it("un monstre ordinaire revient en quelques secondes, un boss non", function()
			local monde, outils = mondeAvecCamp("monster_crab")
			local a = joueur(monde, 1)
			frappe(outils, a, 1e9)
			expect(#outils.cibles()).to.equal(0)
			monde.avance(7)
			expect(#outils.cibles()).to.equal(1)

			monde, outils = mondeAvecCamp("monster_vieux_crabe_roi")
			a = joueur(monde, 1)
			frappe(outils, a, 1e9)
			monde.avance(7)
			expect(#outils.cibles()).to.equal(0)
			monde.avance(900, 1)
			expect(#outils.cibles()).to.equal(1)
		end)
		it("un boss du bestiaire attend aussi son délai", function()
			local monde, outils = mondeAvecCamp(nil)
			boss(monde, outils)
			frappe(outils, joueur(monde, 1), 1e9)
			monde.avance(600, 1)
			expect(#outils.cibles()).to.equal(0)
		end)
	end)

	describe("BossMonde : participation", function()
		local function total(map)
			local sum = 0
			for _, n in map do
				sum += n
			end
			return sum
		end
		local function tueBoss(coups, camp)
			local monde, outils = mondeAvecCamp(camp)
			monde.hasard = function()
				return 0.04
			end
			local joueurs = {}
			for index in coups do
				joueurs[index] = joueur(monde, index)
			end
			if not camp then
				boss(monde, outils)
			end
			local vie = outils.cibles()[1].part:GetAttribute("MaxHealth")
			for index, part in coups do
				frappe(outils, joueurs[index], math.ceil(vie * part))
			end
			expect(#outils.cibles()).to.equal(0)
			return outils
		end

		for _, camp in { false, "monster_vieux_crabe_roi" } do
			local nom = camp or "boss du bestiaire"
			it(nom .. " : récompense partagée selon les dégâts, rien en plus", function()
				local seul = tueBoss({ 1 }, camp or nil)
				local deux = tueBoss({ 0.75, 0.25 }, camp or nil)
				expect(math.abs(deux.recompenses[1] - 0.75) < 0.01).to.equal(true)
				expect(math.abs(deux.recompenses[2] - 0.25) < 0.01).to.equal(true)
				expect(total(seul.materiaux) > 0).to.equal(true)
				expect(total(deux.materiaux)).to.equal(total(seul.materiaux))
				expect(total(deux.pieces)).to.equal(total(seul.pieces))
			end)
		end
		it("un coup de passage (moins de 5 %) ne donne rien, même en dernier", function()
			local outils = tueBoss({ 0.98, 0.03 })
			expect(outils.recompenses[1]).to.equal(1)
			expect(outils.recompenses[2]).to.equal(nil)
		end)
		it("chaque participant voit le boss compté, le monde une seule fois", function()
			local outils = tueBoss({ 0.5, 0.5 })
			local boss_, monde_ = 0, 0
			for _, fait in outils.faits do
				boss_ += if fait.name == "bossKilled" then 1 else 0
				monde_ += if fait.name == "kill" then 1 else 0
			end
			expect(boss_).to.equal(2)
			expect(monde_).to.equal(1)
		end)
		it("les équipements sont répartis, jamais copiés", function()
			local monde, outils = mondeAvecCamp(nil)
			local a, b = joueur(monde, 1), joueur(monde, 2)
			monde.service("LootService").sharedDrop(
				{ { player = a, share = 0.5 }, { player = b, share = 0.5 } },
				"boss",
				{ ecus = 0, materials = {}, equipment = { { id = 1 }, { id = 2 }, { id = 3 } } }
			)
			expect(total(outils.pieces)).to.equal(3)
			expect(outils.pieces[1] > 0 and outils.pieces[2] > 0).to.equal(true)
		end)
		it("un boss qui se soigne oublie les anciens coups", function()
			local monde, outils = mondeAvecCamp(nil)
			local a, b = joueur(monde, 1), joueur(monde, 2)
			local monstre = boss(monde, outils)
			monde.personnage(a, 5004, 0, 5000)
			frappe(outils, a, monstre.maxHealth / 2)
			monde.avance(1)
			monde.personnage(a, 0, 0, 0)
			-- Le joueur s'éloigne : le boss abandonne et retrouve sa vie.
			for _ = 1, 40 do
				monde.avance(1, 0.5)
				if monstre.health == monstre.maxHealth then
					break
				end
			end
			expect(monstre.health).to.equal(monstre.maxHealth)
			frappe(outils, b, 1e9)
			expect(outils.recompenses[1]).to.equal(nil)
			expect(outils.recompenses[2]).to.equal(1)
		end)
	end)

	describe("BossMonde : échelle selon le nombre (drapeau bossEchelle)", function()
		local function deuxFrappeurs(actif)
			local avant = ServerConfig.features.bossEchelle
			ServerConfig.features.bossEchelle = actif
			local monde, outils = mondeAvecCamp(nil)
			local monstre = boss(monde, outils)
			local vie, degats = monstre.maxHealth, monstre.body.damageFactor
			frappe(outils, joueur(monde, 1), 1)
			frappe(outils, joueur(monde, 2), 1)
			ServerConfig.features.bossEchelle = avant
			return monstre.maxHealth / vie, monstre.body.damageFactor / degats
		end
		it("éteint : rien ne change", function()
			local vie, degats = deuxFrappeurs(false)
			expect(vie).to.equal(1)
			expect(degats).to.equal(1)
		end)
		it("allumé : plus de vie et un peu plus de dégâts à deux", function()
			local vie, degats = deuxFrappeurs(true)
			expect(vie > 1.5 and vie < 2).to.equal(true)
			expect(degats > 1).to.equal(true)
		end)
	end)

	describe("BossMonde : boss de meute du continent", function()
		it("tué, il ne revient pas parce que sa case a été vidée puis repeuplée", function()
			-- Une case de meute tirée « boss » (WorldService.fillCell) et en campagne.
			local monde, _outils = mondeAvecCamp(nil, true)
			local Spawning = (require :: any)("../src/shared/logic/Spawning")
			local ContinentData = (require :: any)("../src/shared/data/ContinentData")
			local spawning = Spawning.new(Bestiary, ContinentData)
			local x, z
			for cx = -400, 400 do
				for cz = 20, 440 do
					local px, pz = (cx + 0.5) * 140, (cz + 0.5) * 140
					if
						(cx * 73856093 + cz * 19349663) % 2147483647 % 45 == 0
						and spawning.zoneAt(px, pz)
						-- Une région dont le boss n'est pas retiré (première génération).
						and #spawning.bosses(spawning.zoneAt(px, pz).id) > 0
					then
						x, z = px, pz
						break
					end
				end
				if x then
					break
				end
			end
			-- Le sol est sous le point demandé : chaque case pose sa meute chez elle.
			monde.workspace.Raycast = function(_, origin)
				return { Position = Faux.Vector3.new(origin.X, 0, origin.Z), Material = "Grass" }
			end
			local a = joueur(monde, 1)
			local Combat = monde.service("CombatService")
			local function bossVivant()
				for _, cible in Combat.foesNear(Faux.Vector3.new(x, 0, z), 70) do
					if cible.part:GetAttribute("Boss") == true then
						return cible
					end
				end
				return nil
			end
			monde.personnage(a, x, 0, z)
			monde.avance(3)
			expect(bossVivant()).to.be.ok()
			bossVivant().damage(1e12, a)
			monde.personnage(a, x + 3000, 0, z)
			monde.avance(3)
			monde.personnage(a, x, 0, z)
			monde.avance(3)
			expect(bossVivant()).to.equal(nil)
			monde.personnage(a, x + 3000, 0, z)
			monde.avance(1900, 2)
			monde.personnage(a, x, 0, z)
			monde.avance(3)
			expect(bossVivant()).to.be.ok()
		end)
	end)

	describe("BossMonde : fait « monsterKilled »", function()
		it("porte l'espèce et la région, aussi dans le monde local", function()
			local monde, outils = mondeAvecCamp("monster_crab")
			frappe(outils, joueur(monde, 1), 1e9)
			local fait
			for _, f in outils.faits do
				if f.name == "monsterKilled" then
					fait = f.payload
				end
			end
			expect(fait.species).to.equal("crabe_de_roche")
			expect(fait.region).to.equal("rives")
		end)
	end)
end
