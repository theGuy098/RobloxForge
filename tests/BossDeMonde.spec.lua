--!nocheck
-- Les boss de monde : le vrai WorldService sur un faux serveur (heure, corps, vie, paie unique, disparition)
-- et les lieux sur le relief. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Data = (require :: any)("../src/shared/data/BossDeMondeData")
	local Textes = (require :: any)("../src/shared/data/textes/BossDeMonde")
	local CombatConfig = (require :: any)("../src/shared/data/CombatConfig")
	local Bestiary = (require :: any)("../src/shared/data/Bestiary")
	local Retires = (require :: any)("../src/shared/data/monstres/retires")
	local Flow = (require :: any)("../src/shared/logic/WorldEventFlow")
	local Region = (require :: any)("../src/shared/logic/Region")
	local RegionMap = (require :: any)("../src/shared/data/RegionMap")
	local CarteRelief = (require :: any)("../src/shared/logic/CarteRelief")

	local CRABE = "vieux_crabe_roi"
	local LIEU = Data.lieux[CRABE]
	local PV =
		math.floor(100 / CombatConfig.attackCooldown * Data.fiches[CRABE].healthSeconds + 0.5)

	local function nothing() end

	local function avecDrapeaux(monde, essai)
		local features = ServerConfig.features
		local avant = { features.bossDeMonde, features.bossTelegraph, features.terrainContinent }
		features.bossDeMonde, features.bossTelegraph, features.terrainContinent = monde, true, true
		local ok, err = pcall(essai)
		features.bossDeMonde, features.bossTelegraph, features.terrainContinent =
			avant[1], avant[2], avant[3]
		if not ok then
			error(err, 0)
		end
	end

	local function monter()
		local faits, recompenses = {}, {}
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
					addMaterial = function()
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
		-- Le début de la prochaine fenêtre du crabe.
		local jour = math.floor(monde.unix / 86400) + 1
		monde.unix = jour * 86400 + Flow.bosses[1].offset - 30
		monde.workspace.Raycast = function(_, origin, direction)
			if direction.Y < -100 and origin.Y > 0 and origin.Y + direction.Y <= 0 then
				return { Position = Faux.Vector3.new(origin.X, 0, origin.Z), Material = "Rock" }
			end
			return nil
		end
		local world = monde.create("Model")
		local WorldService = monde.service("WorldService")
		WorldService.start(world)
		local Combat = monde.service("CombatService")
		local outils = { faits = faits, recompenses = recompenses }
		function outils.cibles(x, z)
			return Combat.foesNear(Faux.Vector3.new(x or LIEU.x, 0, z or LIEU.z), 100)
		end
		function outils.boss()
			return outils.cibles()[1]
		end
		function outils.vie()
			return outils.boss().part:GetAttribute("Health")
		end
		function outils.joueur(id)
			local player = monde.joueur(id, Faux.profil(20), 0, 0, 0)
			monde.personnage(player, LIEU.x + 8, 0, LIEU.z + 8)
			return player
		end
		function outils.abattre(joueurs)
			local part = outils.boss().part
			for _ = 1, 400 do
				for _, player in joueurs do
					local cible = outils.boss()
					if cible == nil or cible.part ~= part or part:GetAttribute("Health") <= 0 then
						return
					end
					cible.damage(math.ceil(PV / 25), player)
				end
				for _, player in joueurs do
					player.Character:FindFirstChildOfClass("Humanoid").Health = 100
				end
				monde.avance(1, 0.2)
			end
		end
		return monde, outils
	end

	describe("BossDeMonde : données", function()
		it("a une fiche, un lieu et des textes pour chaque boss annoncé", function()
			local especes = {}
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses do
					especes[boss.id] = true
				end
			end
			for _, def in Flow.bosses do
				local fiche, lieu = Data.fiches[def.id], Data.lieux[def.id]
				assert(fiche ~= nil and lieu ~= nil, def.id)
				assert(especes[def.id], def.id)
				local corps = if Retires.retiree(def.id) then Data.corps[def.id] else def.id
				assert(corps ~= nil and not Retires.retiree(corps), def.id)
				assert(Textes.fr[fiche.nameKey] or def.id == CRABE, def.id)
				for _, skill in fiche.skills do
					assert(Textes.en[skill.name], skill.name)
					assert(skill.windup >= 1.2, skill.id)
				end
			end
		end)

		it("pose chacun au sec, au plat, hors des villes et loin des points d'histoire", function()
			local relief = CarteRelief.new((require :: any)("../src/shared/data/carte"))
			local points, vus = {}, {}
			local function parcourir(valeur)
				if type(valeur) ~= "table" or vus[valeur] then
					return
				end
				vus[valeur] = true
				if type(valeur.x) == "number" and type(valeur.z) == "number" then
					table.insert(points, valeur)
				end
				for _, dedans in valeur do
					parcourir(dedans)
				end
			end
			for numero = 2, 8 do
				parcourir((require :: any)("../src/server/histoire/Chapitre" .. numero))
			end
			parcourir((require :: any)("../src/server/donjons/CrypteDesTroisCouronnes").entree)
			assert(#points > 150, "points d'histoire introuvables")
			for id, lieu in Data.lieux do
				assert(Region.regionAt(lieu.x, lieu.z) == lieu.region, id .. " : région")
				local h = relief.height(lieu.x, lieu.z)
				for dx = -60, 60, 20 do
					for dz = -60, 60, 20 do
						local near, water = relief.sample(lieu.x + dx, lieu.z + dz)
						assert(water == nil and math.abs(near - h) < 6, id .. " : sol")
					end
				end
				for _, town in RegionMap.towns do
					local d = math.sqrt((lieu.x - town.x) ^ 2 + (lieu.z - town.z) ^ 2)
					assert(d > town.radius + 400, id .. " : ville " .. town.id)
				end
				for _, point in points do
					local d = (lieu.x - point.x) ^ 2 + (lieu.z - point.z) ^ 2
					assert(d > 300 ^ 2, id .. " : histoire")
				end
			end
		end)
	end)

	describe("BossDeMonde : dans le monde", function()
		it("drapeau éteint : personne n'apparaît", function()
			avecDrapeaux(false, function()
				local monde, outils = monter()
				monde.avance(120, 1)
				expect(#outils.cibles()).to.equal(0)
			end)
		end)

		it("apparaît à l'heure, avec sa vie, et s'en va à la fin de sa fenêtre", function()
			avecDrapeaux(true, function()
				local monde, outils = monter()
				monde.avance(10, 1)
				expect(#outils.cibles()).to.equal(0)
				monde.avance(30, 1)
				expect(#outils.cibles()).to.equal(1)
				expect(outils.boss().part:GetAttribute("Species")).to.equal(CRABE)
				expect(outils.boss().part:GetAttribute("BossPilote")).to.equal(true)
				expect(outils.vie()).to.equal(PV)
				monde.avance(1480, 5)
				expect(#outils.cibles()).to.equal(1)
				monde.avance(40, 1)
				expect(#outils.cibles()).to.equal(0)
			end)
		end)

		it("donne au Cerf Blanc un corps permis, sous son nom", function()
			avecDrapeaux(true, function()
				local monde, outils = monter()
				local cerf = Data.lieux.cerf_blanc_des_brumes
				monde.unix = math.floor(monde.unix / 86400) * 86400 + Flow.bosses[3].offset + 5
				monde.avance(6, 1)
				local part = outils.cibles(cerf.x, cerf.z)[1].part
				assert(not Retires.retiree(part:GetAttribute("Species")), "corps interdit")
				local Strings = (require :: any)("../src/shared/data/Strings")
				expect(part:GetAttribute("DisplayName")).to.equal(
					Strings.get("monster_cerf_blanc_des_brumes")
				)
			end)
		end)

		it("grossit avec les joueurs, paie chacun une fois et ne revient pas", function()
			avecDrapeaux(true, function()
				local monde, outils = monter()
				monde.avance(40, 1)
				local a, b, c = outils.joueur(1), outils.joueur(2), outils.joueur(3)
				-- Le troisième a déjà été payé pour cette apparition sur un autre serveur.
				local debut = math.floor(monde.unix / 86400) * 86400 + Flow.bosses[1].offset
				monde.profils[c].bossDeMonde = { [CRABE] = debut }
				for _, player in { a, b, c } do
					outils.boss().damage(10, player)
				end
				expect(outils.boss().part:GetAttribute("MaxHealth") > PV * 1.5).to.equal(true)
				outils.abattre({ a, b, c })
				monde.avance(10, 1)
				expect(outils.recompenses[1] > 0).to.equal(true)
				expect(outils.recompenses[2] > 0).to.equal(true)
				expect(outils.recompenses[3]).to.equal(nil)
				expect(monde.profils[a].bossDeMonde[CRABE]).to.equal(debut)
				expect(#outils.cibles()).to.equal(0)
				monde.avance(300, 5)
				expect(#outils.cibles()).to.equal(0)
			end)
		end)
	end)
end
