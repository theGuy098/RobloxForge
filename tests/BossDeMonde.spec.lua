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
	local Rares = (require :: any)("../src/shared/data/monstres/creatures_rares")
	local Assets = (require :: any)("../src/shared/data/monstres/rigs_fiches_assets")
	local Materiaux = (require :: any)("../src/shared/data/MaterialData")
	local Flow = (require :: any)("../src/shared/logic/WorldEventFlow")
	local Region = (require :: any)("../src/shared/logic/Region")
	local RegionMap = (require :: any)("../src/shared/data/RegionMap")
	local CarteRelief = (require :: any)("../src/shared/logic/CarteRelief")

	local CRABE = "vieux_crabe_roi"
	local PERIODE = Data.horaires[1].period
	local DungeonBoss = (require :: any)("./support/Loader").load("logic", "DungeonBoss")
	local Telegraph = (require :: any)("./support/Loader").load("logic", "Telegraph")
	local Schedule = (require :: any)("../src/shared/logic/WorldBossSchedule")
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
		local tour = math.floor(monde.unix / PERIODE) + 1
		monde.unix = tour * PERIODE + Data.horaires[1].offset - 30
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

	-- Combat simulé (même joueur moyen que tests/BossNouveaux) : les morts reviennent au bout de RETOUR secondes.
	local STEP = 0.1
	local DPS = 100
	local UPTIME = 0.6 -- part du temps où l'on frappe vraiment
	local WALK = 16 -- studs par seconde
	local REACTION = 0.35 -- secondes pour voir la zone
	local REGEN = 0.01
	local POTION = { heal = 0.35, cooldown = 10, count = 4 }
	local RETOUR = 20 -- secondes avant qu'un joueur tombé revienne, en groupe
	local MOYEN = { dodge = 0.7, parry = 0.1 }

	local function hasard(seed)
		local state = seed % 2147483646 + 1
		return function()
			state = (state * 48271) % 2147483647
			return state / 2147483647
		end
	end

	local function dedans(zones, point)
		for _, zone in zones do
			if Telegraph.contains(zone.shape, point) then
				return true
			end
		end
		return false
	end

	-- Zones d'une annonce rangées par instant d'impact.
	local function vagues(zones)
		local parInstant, liste = {}, {}
		for _, zone in zones do
			local at = zone.startedAt + zone.windup
			local cle = math.floor(at * 100 + 0.5)
			if parInstant[cle] == nil then
				parInstant[cle] = { at = at, zones = {} }
				table.insert(liste, parInstant[cle])
			end
			table.insert(parInstant[cle].zones, zone)
		end
		table.sort(liste, function(a, b)
			return a.at < b.at
		end)
		return liste
	end

	-- Le point sûr le plus proche, à portée de marche.
	local function refuge(from, zones, portee)
		if not dedans(zones, from) then
			return { x = from.x, z = from.z }
		end
		for rayon = 1, math.floor(portee) do
			for pas = 0, 23 do
				local angle = pas * math.pi / 12
				local point = {
					x = from.x + math.cos(angle) * rayon,
					z = from.z + math.sin(angle) * rayon,
				}
				if not dedans(zones, point) then
					return point
				end
			end
		end
		return nil
	end

	local function combat(def, joueurs, skill, seed)
		local rng = hasard(seed)
		local now = 1000
		local fight = DungeonBoss.new(def, {
			players = joueurs,
			health = def.healthSeconds * DPS,
			damage = 1,
			x = 0,
			z = 0,
		}, now)
		DungeonBoss.wake(fight, now)
		local bots = {}
		for id = 1, joueurs do
			bots[id] = {
				userId = id,
				x = (id - (joueurs + 1) / 2) * 7,
				z = -18,
				hp = 1,
				potions = POTION.count,
				potionAt = 0,
				moves = {},
			}
		end
		local bilan = { victoire = false, recu = 0, morts = 0, phases = 1 }
		local debut = now
		local lire

		-- Après un long écart, le joueur se rapproche pour frapper.
		local function replacer(bot)
			local dx, dz = fight.x - bot.x, fight.z - bot.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d > 20 then
				local pas = math.min(d - 16, WALK * STEP)
				bot.x += dx / d * pas
				bot.z += dz / d * pas
			end
		end

		lire = function(events)
			for _, event in events do
				if event.kind == "annonce" then
					for _, bot in bots do
						local ici = { x = bot.x, z = bot.z }
						local avant = now + REACTION
						bot.moves = {}
						for _, vague in vagues(event.zones) do
							if rng() < skill.dodge then
								local point = refuge(ici, vague.zones, WALK * (vague.at - avant))
								if point ~= nil then
									table.insert(
										bot.moves,
										{ at = avant, x = point.x, z = point.z }
									)
									ici = point
								end
							end
							avant = vague.at + STEP
						end
					end
				elseif event.kind == "coup" then
					for _, userId in event.hits do
						local bot = bots[userId]
						if bot.hp <= 0 then
							continue
						end
						if event.parry and rng() < skill.parry then
							lire(DungeonBoss.stagger(fight, now))
						else
							bot.hp -= event.damage
							bilan.recu += event.damage
							if bot.hp <= 0 then
								bilan.morts += 1
								bot.backAt = now + RETOUR
								bot.moves = {}
							end
						end
					end
				elseif event.kind == "phase" then
					bilan.phases = math.max(bilan.phases, event.phase)
				elseif event.kind == "calme" then
					bilan.victoire = true
				end
			end
		end

		while not bilan.victoire and now - debut < 900 do
			now += STEP
			local debout = {}
			for _, bot in bots do
				if bot.hp <= 0 and joueurs > 1 and now >= bot.backAt then
					bot.hp, bot.x, bot.z = 1, fight.x, fight.z - 20
				end
				if bot.hp > 0 then
					while bot.moves[1] ~= nil and now >= bot.moves[1].at do
						local move = table.remove(bot.moves, 1)
						bot.x, bot.z = move.x, move.z
					end
					if #fight.zones == 0 then
						replacer(bot)
					end
					bot.hp = math.min(1, bot.hp + REGEN * STEP)
					if bot.hp < 0.45 and bot.potions > 0 and now >= bot.potionAt then
						bot.potions -= 1
						bot.potionAt = now + POTION.cooldown
						bot.hp += POTION.heal
					end
					table.insert(debout, bot)
				end
			end
			if #debout == 0 then
				break
			end
			lire(DungeonBoss.tick(fight, now, debout))
			for _, bot in debout do
				if bot.hp > 0 then
					local _, events = DungeonBoss.hurt(fight, DPS * UPTIME * STEP, now)
					lire(events)
				end
			end
		end
		bilan.secondes = now - debut
		return bilan
	end

	-- Les zones d'une attaque, boss en (0,0) tourné vers +z, joueur visé à 20 studs devant lui.
	local function plan(def, skill)
		local fight =
			DungeonBoss.new(def, { players = 1, health = 100, damage = 1, x = 0, z = 0 }, 0)
		DungeonBoss.wake(fight, 0)
		fight.dirX, fight.dirZ = 0, 1
		fight.readyAt = 0
		fight.def = table.clone(def)
		fight.machine.currentAttacks = function()
			return { skill.id }
		end
		for _, event in DungeonBoss.tick(fight, 0.1, { { userId = 1, x = 0, z = 20 } }) do
			if event.kind == "annonce" then
				return vagues(event.zones)
			end
		end
		error("aucune annonce pour " .. def.id .. " " .. skill.id)
	end

	describe("BossDeMonde : horaires et durée", function()
		it("ne fait jamais se recouvrir deux boss, et éteint garde les trois anciens", function()
			expect(#Data.horaires).to.equal(7)
			expect(#Schedule.conflicts(Data.horaires)).to.equal(0)
			expect(#Flow.bosses).to.equal(3)
			expect(Data.annonces({})).to.equal(nil)
		end)

		it("laisse toujours une issue, et ne tue pas d'un coup", function()
			for _, def in Data.horaires do
				local fiche = Data.fiches[def.id]
				for id, skill in fiche.skills do
					local liste = plan(fiche, skill)
					for x = -30, 30, 10 do
						for z = -20, 45, 10 do
							local ici, avant, total = { x = x, z = z }, REACTION, 0
							for _, vague in liste do
								local point = refuge(ici, vague.zones, WALK * (vague.at - avant))
								assert(point, `{def.id} {id} : pas d'issue depuis ({x}, {z})`)
								ici, avant = point, vague.at + STEP
								if dedans(vague.zones, { x = x, z = z }) then
									total += skill.damage * 1.45 * 1.15
								end
							end
							assert(total < 0.95, `{def.id} {id} : mortel sans bouger en ({x}, {z})`)
						end
					end
				end
			end
		end)

		it("ne demande que des gestes que son corps sait jouer", function()
			local dossier = "../src/shared/logic/monstres/poses/attaques/"
			local familles = {
				Bipede = (require :: any)(dossier .. "Bipede"),
				Volant = (require :: any)(dossier .. "Volant"),
				Flottant = (require :: any)(dossier .. "Flottant"),
			}
			local rigs = (require :: any)("../src/shared/data/monstres/rigs_fiches")
			for id, emprunt in Data.modeles do
				local rig = rigs[emprunt.modele]
				local famille = familles[rig and rig.morphotype] or familles.Bipede
				for nom, skill in Data.fiches[id].skills do
					assert(famille[skill.gesture], `{id} {nom} : geste {skill.gesture} inconnu`)
				end
			end
		end)

		it("dure de 4 à 8 minutes à 3, 6 et 12, et se gagne à trois", function()
			for _, def in Data.horaires do
				local fiche = Data.fiches[def.id]
				local ligne = "    " .. def.id
				for _, joueurs in { 3, 6, 12 } do
					local gagnes, durees = 0, {}
					for essai = 1, 4 do
						local bilan = combat(fiche, joueurs, MOYEN, essai * 7919 + joueurs)
						if bilan.victoire then
							gagnes += 1
							table.insert(durees, bilan.secondes)
						end
					end
					table.sort(durees)
					local mediane = durees[math.ceil(#durees / 2)] or 0
					ligne ..= string.format(
						" | %d : %d %%, %d s",
						joueurs,
						gagnes / 4 * 100,
						mediane
					)
					if joueurs > 1 then
						assert(gagnes >= 3, `{def.id} à {joueurs} : trop dur`)
						assert(
							mediane >= 240 and mediane <= 480,
							`{def.id} à {joueurs} : {mediane} s`
						)
					end
				end
				print(ligne)
			end
		end)
	end)

	describe("BossDeMonde : données", function()
		it("a une fiche, un lieu et des textes pour chaque boss annoncé", function()
			local especes = {}
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses do
					especes[boss.id] = true
				end
			end
			for _, def in Data.horaires do
				local fiche, lieu = Data.fiches[def.id], Data.lieux[def.id]
				assert(fiche ~= nil and lieu ~= nil, def.id)
				local emprunt = Data.modeles[def.id]
				local corps = def.id
				if emprunt ~= nil then
					corps = emprunt.modele
					assert(Rares.byKey[Rares.nameKey(corps)] and Assets[corps], def.id)
					assert(Data.butin[def.id], def.id)
					for _, drop in Data.butin[def.id] do
						assert(Materiaux.byId[drop.id], drop.id)
					end
				else
					assert(especes[def.id], def.id)
					if Retires.retiree(def.id) then
						corps = Data.corps[def.id]
					end
					assert(corps ~= nil and not Retires.retiree(corps), def.id)
				end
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
				for _, contenu in valeur do
					parcourir(contenu)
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
				monde.unix = math.floor(monde.unix / PERIODE) * PERIODE
					+ Data.horaires[5].offset
					+ 5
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
				local debut = math.floor(monde.unix / PERIODE) * PERIODE + Data.horaires[1].offset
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
