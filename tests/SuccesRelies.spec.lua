--!nocheck
-- Les faits de succès sont émis par les services et font avancer des succès. Le comportement tourne sous Lune avec
-- le faux serveur ; les points d'envoi des services trop lourds à lancer sont relus dans leur source.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Achievements = Loader.load("logic", "Achievements")
local SuccesFaits = Loader.load("logic", "SuccesFaits")
local GameEventMap = Loader.load("logic", "GameEventMap")
local AchievementData = Loader.load("data", "AchievementData")
local ServerConfig = Loader.load("data", "ServerConfig")

-- Fait → { service, appel qui l'émet }. `SuccesEnvois` désigne les envois faits par le module commun.
local ENVOIS = {
	playerDied = { "DeathService", "SuccesEnvois.mort", 'send(player, "playerDied"' },
	damageDealt = {
		"CombatActionService",
		"SuccesEnvois.degats",
		'cumuler(player, "damageDealt"',
	},
	damageTaken = { "CombatService", "SuccesEnvois.subi", 'cumuler(player, "damageTaken"' },
	comboHit = { "CombatActionService", "SuccesEnvois.combo", 'cumuler(player, "comboHit"' },
	parried = { "CombatActionService", "SuccesEnvois.parade", 'send(player, "parried"' },
	perfectDodge = {
		"CombatActionService",
		"SuccesEnvois.esquive",
		'send(player, "perfectDodge"',
	},
	walked = { "NpcService", "SuccesEnvois.marche", 'cumuler(player, "walked"' },
	zoneEntered = { "NpcService", "SuccesEnvois.marche", 'send(player, "zoneEntered"' },
	poiReached = { "NpcService", 'SuccesEnvois.envoyer, player, "poiReached"' },
	bossEngaged = { "WorldService", "SuccesEnvois.combat", 'send(player, "bossEngaged"' },
	bossPhaseCleared = {
		"ReperesMonstresService",
		"SuccesEnvois.combat",
		'send(other, "bossPhaseCleared"',
	},
	bossKilled = { "WorldService", "SuccesEnvois.bossTue" },
	monsterKilled = { "ReperesMonstresService", "SuccesEnvois.monstre" },
	lootCollected = { "LootService", "{ boss = boss }" },
	resourceGathered = { "GatherService", '"resourceGathered"' },
	chestOpened = { "ChestService", '"chestOpened"' },
	goldEarned = { "ProgressionService", 'SuccesEnvois.cumuler, player, "goldEarned"' },
	wildlifeSeen = { "WorldService", 'SuccesEnvois.envoyer, player, "wildlifeSeen"' },
	forgeLevel = { "ForgeService", "SuccesEnvois.objets", 'send(player, "forgeLevel"' },
	weaponsOwned = { "ForgeService", "SuccesEnvois.objets", 'send(player, "weaponsOwned"' },
	armorOwned = { "ForgeGestesService", "SuccesEnvois.objets", 'send(player, "armorOwned"' },
	legendaryObtained = {
		"LootService",
		"SuccesEnvois.objets",
		'send(player, "legendaryObtained"',
	},
	skillLevel = { "CraftingService", "SuccesEnvois.metiers", 'send(player, "skillLevel"' },
	partyJoined = { "PartyService", "SuccesEnvois.groupe", 'send(member, "partyJoined"' },
	guildJoined = { "GuildeJoueursService", 'SuccesEnvois.envoyer, player, "guildJoined"' },
	marketSale = { "MarketService", "SuccesEnvois.ventes", 'send(seller, "marketSale"' },
	citiesAllied = { "ReputationService", "SuccesEnvois.allies", 'send(player, "citiesAllied"' },
	introSeen = { "OuvertureService", 'SuccesEnvois.envoyer, player, "introSeen"' },
	destinyXp = { "DestinyService", 'SuccesEnvois.cumuler, player, "destinyXp"' },
	classChosen = { "ClassService", 'SuccesEnvois.envoyer, player, "classChosen"' },
	bookObtained = { "ClassService", 'SuccesEnvois.envoyer, player, "bookObtained"' },
}

-- Une charge telle que le hub la voit, pour vérifier qu'un succès avance.
local CHARGES = {
	playerDied = { zone = "zone_rives", boss = "vieux_crabe_roi" },
	damageDealt = { amount = 9, boss = "vieux_crabe_roi" },
	damageTaken = { amount = 9 },
	comboHit = { amount = 1 },
	parried = {},
	perfectDodge = { boss = "vieux_crabe_roi" },
	walked = { amount = 9, zone = "zone_rives" },
	zoneEntered = { zone = "zone_rives" },
	poiReached = { zone = "zone_rives" },
	bossEngaged = { target = "vieux_crabe_roi" },
	bossPhaseCleared = { target = "vieux_crabe_roi" },
	bossKilled = { target = "vieux_crabe_roi", solo = true, duration = 10, finalBlow = true },
	monsterKilled = { zone = "zone_rives", elite = true, night = true },
	lootCollected = { boss = "vieux_crabe_roi" },
	resourceGathered = { target = "m", amount = 1, zone = "zone_rives" },
	chestOpened = { target = "c", zone = "zone_rives" },
	goldEarned = { amount = 9, zone = "zone_rives" },
	wildlifeSeen = { zone = "zone_rives" },
	forgeLevel = { value = 3 },
	weaponsOwned = { value = 1 },
	armorOwned = { value = 1 },
	legendaryObtained = {},
	skillLevel = { value = 3 },
	partyJoined = {},
	guildJoined = {},
	marketSale = {},
	citiesAllied = { value = 1 },
	introSeen = {},
	destinyXp = { amount = 9 },
	classChosen = {},
	bookObtained = {},
}

local function avance(fait, charge)
	local signals = SuccesFaits.signals(fait, charge)
	local plan = GameEventMap.plan(fait, charge)
	for _, signal in if plan then plan.stats else {} do
		table.insert(signals, signal)
	end
	local suivi = Achievements.new(AchievementData)
	for _, signal in signals do
		suivi:record(signal.stat, signal.delta, signal.key)
	end
	return #suivi:serialize() > 0
end

return function()
	describe("SuccesRelies : la liste des faits", function()
		it("chaque nouveau fait a un service qui l'émet", function()
			for fait in SuccesFaits.NOUVEAUX do
				expect(ENVOIS[fait] ~= nil).to.equal(true)
			end
		end)

		it("chaque fait de la liste fait avancer au moins un succès", function()
			local muets = {}
			for fait in ENVOIS do
				if not avance(fait, CHARGES[fait]) then
					table.insert(muets, fait)
				end
			end
			expect(table.concat(muets, " ")).to.equal("")
		end)
	end)

	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local Faux = (require :: any)("./support/FauxServeur")

	describe("SuccesRelies : les services appellent", function()
		it("chaque point d'envoi est dans son service", function()
			local commun = fs.readFile("src/server/services/SuccesEnvois.lua")
			local absents = {}
			for fait, envoi in ENVOIS do
				local source = fs.readFile(`src/server/services/{envoi[1]}.lua`)
				if
					not string.find(source, envoi[2], 1, true)
					or (envoi[3] and not string.find(commun, envoi[3], 1, true))
				then
					table.insert(absents, fait)
				end
			end
			expect(table.concat(absents, " ")).to.equal("")
		end)
	end)

	local function avecDrapeau(valeur, essai)
		local avant = ServerConfig.features.rewards
		ServerConfig.features.rewards = valeur
		local ok, err = pcall(essai)
		ServerConfig.features.rewards = avant
		if not ok then
			error(err, 0)
		end
	end

	local function monde()
		local faits = {}
		local m = Faux.monde({
			doubles = {
				GameEvents = {
					emit = function(player, fait, charge)
						table.insert(faits, { player = player, fait = fait, charge = charge })
					end,
					quest = function() end,
				},
			},
		})
		local function de(fait)
			local list = {}
			for _, entry in faits do
				if entry.fait == fait then
					table.insert(list, entry)
				end
			end
			return list
		end
		return m, m.service("SuccesEnvois"), faits, de
	end

	local function boss(phase)
		local attributs = { Boss = true, Species = "vieux_crabe_roi", BossPhase = phase }
		local part = {}
		function part:GetAttribute(nom)
			return attributs[nom]
		end
		return part, attributs
	end

	describe("SuccesRelies : drapeau éteint", function()
		it("ne retient et n'émet rien", function()
			avecDrapeau(false, function()
				local m, Envois, faits = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local part = boss(2)
				Envois.envoyer(joueur, "introSeen")
				Envois.cumuler(joueur, "damageDealt", 50)
				Envois.mort(joueur, "monster")
				Envois.combat({}, part, "vieux_crabe_roi", joueur)
				Envois.marche(joueur, 0, 0)
				Envois.objets(joueur, { items = {}, forgeLevel = 3 })
				Envois.groupe(joueur, { 1, 2 })
				local charge = { target = "x" }
				Envois.bossTue({}, part, joueur, joueur, 1, charge)
				Envois.monstre(charge, true, function()
					error("heure lue")
				end)
				Envois.butinDe(charge, "x")
				m.avance(5)
				expect(#faits).to.equal(0)
				expect(charge.solo).to.equal(nil)
				expect(charge.elite).to.equal(nil)
				expect(charge.boss).to.equal(nil)
			end)
		end)
	end)

	describe("SuccesRelies : envois", function()
		it("cumule les compteurs fréquents sur 2 secondes", function()
			avecDrapeau(true, function()
				local m, Envois, faits, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				for _ = 1, 30 do
					Envois.cumuler(joueur, "damageDealt", 1.5)
				end
				m.avance(1)
				expect(#faits).to.equal(0)
				m.avance(1.5)
				expect(#de("damageDealt")).to.equal(1)
				expect(de("damageDealt")[1].charge.amount).to.equal(45)
			end)
		end)

		it("ne compte ni les joueurs frappés ni le mannequin", function()
			avecDrapeau(true, function()
				local m, Envois, faits = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local part = boss()
				Envois.degats(joueur, { part = part, player = joueur }, 10)
				Envois.degats(joueur, { part = part, key = "mannequin_entrainement" }, 10)
				Envois.combo(joueur, { { part = part, player = joueur } })
				Envois.subi(joueur, 10, nil, joueur)
				Envois.mort(joueur, "player")
				m.avance(3)
				expect(#faits).to.equal(0)
			end)
		end)

		it("engagement une fois par combat, phases, victoire et retour", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local part, attributs = boss(1)
				local combat = {}
				Envois.combat(combat, part, "vieux_crabe_roi", joueur)
				Envois.combat(combat, part, "vieux_crabe_roi", joueur)
				expect(#de("bossEngaged")).to.equal(1)
				attributs.BossPhase = 2
				Envois.combat(combat, part, "vieux_crabe_roi", joueur)
				Envois.combat(combat, part, "vieux_crabe_roi", joueur)
				expect(#de("bossPhaseCleared")).to.equal(1)
				m.avance(10)
				Envois.subi(joueur, 30, { part = part })
				Envois.mort(joueur, "monster")
				expect(de("playerDied")[1].charge.boss).to.equal("vieux_crabe_roi")
				m.avance(10)
				local charge = { target = "vieux_crabe_roi" }
				Envois.bossTue(combat, part, joueur, joueur, 1, charge)
				expect(charge.solo).to.equal(true)
				expect(charge.finalBlow).to.equal(true)
				expect(charge.downed).to.equal(true)
				expect(math.floor(charge.duration + 0.5)).to.equal(20)
				expect(#de("bossPhaseCleared")).to.equal(2)
			end)
		end)

		it("une esquive et une parade comptent une fois", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local source = { part = boss() }
				Envois.esquive(joueur, source, 5)
				Envois.esquive(joueur, source, 5)
				Envois.parade(joueur, source, 7)
				Envois.parade(joueur, source, 7)
				expect(#de("perfectDodge")).to.equal(1)
				expect(#de("parried")).to.equal(1)
			end)
		end)

		it("compte les mètres à pied, pas les transports ni la monture", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				Envois.marche(joueur, 0, 0)
				Envois.marche(joueur, 100, 0)
				Envois.marche(joueur, 5000, 0)
				joueur:SetAttribute("Mounted", 40)
				Envois.marche(joueur, 5100, 0)
				m.avance(3)
				expect(de("walked")[1].charge.amount).to.equal(28)
				expect(#de("walked")).to.equal(1)
			end)
		end)

		it("rejoindre en boucle ne paie pas", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local chef = m.joueur(1, (Faux.profil(5)))
				local ami = m.joueur(2, (Faux.profil(5)))
				Envois.groupe(ami, { 1, 2 })
				expect(#de("partyJoined")).to.equal(2)
				for _ = 1, 10 do
					m.avance(700, 10)
					Envois.groupe(ami, { 1, 2 })
					Envois.groupe(chef, { 2, 1 })
				end
				expect(#de("partyJoined")).to.equal(2)
				-- Un autre compagnon, trop tôt puis après le délai.
				m.joueur(3, (Faux.profil(5)))
				m.joueur(4, (Faux.profil(5)))
				Envois.groupe(ami, { 3, 2 })
				Envois.groupe(ami, { 4, 2 })
				local duSien = 0
				for _, entry in de("partyJoined") do
					duSien += if entry.player == ami then 1 else 0
				end
				-- `ami` : la première fois et avec le 3e ; le 4e, trop tôt, ne compte que pour lui-même.
				expect(duSien).to.equal(2)
				expect(#de("partyJoined")).to.equal(5)
			end)
		end)

		it("se vendre à soi-même ne compte pas", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				Envois.ventes({
					{ sellerId = "1", buyerId = "1" },
					{ sellerId = "1", buyerId = "2" },
					{ sellerId = "9", buyerId = "1" },
				}, { ["1"] = joueur })
				expect(#de("marketSale")).to.equal(1)
			end)
		end)

		it("possessions, métiers, alliés et objet légendaire", function()
			avecDrapeau(true, function()
				local m, Envois, _, de = monde()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local arme = Loader.load("data", "WeaponCatalog").weapons[1].id
				local data =
					{ forgeLevel = 4, items = { a = { defId = arme }, b = { defId = arme } } }
				Envois.objets(joueur, data, { rarity = "legendaire" })
				Envois.metiers(joueur, { skills = { a = { level = 2 }, b = { level = 7 } } })
				Envois.allies(joueur, { x = { points = 1600 }, y = { points = 10 } })
				expect(de("forgeLevel")[1].charge.value).to.equal(4)
				expect(de("weaponsOwned")[1].charge.value).to.equal(1)
				expect(de("skillLevel")[1].charge.value).to.equal(7)
				expect(de("citiesAllied")[1].charge.value).to.equal(1)
				expect(#de("legendaryObtained")).to.equal(1)
			end)
		end)

		it("les vrais CombatService et DeathService signalent coups et mort", function()
			avecDrapeau(true, function()
				local m, _, _, de = monde()
				local Death = m.service("DeathService")
				Death.start()
				local Combat = m.service("CombatService")
				local joueur = m.joueur(1, (Faux.profil(20)))
				local humain = joueur.Character:FindFirstChildOfClass("Humanoid")
				Combat.hitPlayer(joueur, humain, 0.2, {
					part = { Position = Faux.Vector3.zero, GetAttribute = function() end },
					effects = {},
				})
				m.avance(3)
				expect(de("damageTaken")[1].charge.amount > 0).to.equal(true)
				Combat.hitPlayer(joueur, humain, 5, {
					part = { Position = Faux.Vector3.zero, GetAttribute = function() end },
					effects = {},
				})
				m.avance(1)
				expect(#de("playerDied")).to.equal(1)
			end)
		end)
	end)

	describe("SuccesRelies : le hub", function()
		local function hub()
			local stats = {}
			local muet = { receive = function() end }
			local doubles = {
				GameEvents = false,
				RewardService = {
					notifyStat = function(_, stat, delta, key)
						table.insert(
							stats,
							if key then `{stat}:{key}={delta}` else `{stat}={delta}`
						)
					end,
				},
			}
			for _, nom in
				{
					"QuestService",
					"StoryService",
					"GuildeService",
					"QueteRareService",
					"BossConnusService",
				}
			do
				doubles[nom] = muet
			end
			doubles.ReputationService = muet
			local m = Faux.monde({ doubles = doubles })
			return m, m.service("GameEvents"), stats
		end

		it("ajoute les signaux et la zone, sans toucher à la charge", function()
			avecDrapeau(true, function()
				local m, Events, stats = hub()
				local joueur = m.joueur(1, (Faux.profil(5)))
				local zone = Loader.load("logic", "LocalZones")
				local charge = { target = "c" }
				local attendu = zone.zoneAt(0, 0)
				Events.emit(joueur, "chestOpened", charge)
				Events.emit(joueur, "playerDied", {})
				expect(charge.zone).to.equal(nil)
				expect(table.find(stats, "deaths=1") ~= nil).to.equal(true)
				if attendu then
					expect(table.find(stats, `zone_chests_opened:{attendu}=1`) ~= nil).to.equal(
						true
					)
				end
			end)
		end)

		it("drapeau éteint : aucun signal", function()
			avecDrapeau(false, function()
				local m, Events, stats = hub()
				local joueur = m.joueur(1, (Faux.profil(5)))
				Events.emit(joueur, "playerDied", {})
				Events.emit(joueur, "chestOpened", { target = "c" })
				expect(#stats).to.equal(0)
			end)
		end)
	end)
end
