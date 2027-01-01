--!nocheck
-- Le vrai DeathService et le vrai CombatService, avec un faux serveur : une mort par coup, les objets protégés, la
-- cause, la fuite par la déconnexion, l'arrêt du serveur, l'esquive et l'armure. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local DeathDrops = (require :: any)("../src/shared/logic/DeathDrops")
	local ArmorDefense = (require :: any)("../src/shared/logic/ArmorDefense")
	local ClassData = (require :: any)("../src/shared/data/ClassData")
	local PIECE = { part = { Position = Faux.Vector3.zero }, effects = {} }

	local function item(extra)
		local it = { defId = "epee_01", itemLevel = 10, rarity = "commun", durability = 100 }
		for key, value in extra or {} do
			it[key] = value
		end
		return it
	end
	local function profil(level, extra)
		return (Faux.profil(level, extra))
	end
	local function mondeAvecMort()
		local monde = Faux.monde()
		local Death = monde.service("DeathService")
		Death.start()
		return monde, Death, monde.service("CombatService")
	end
	local function humain(player)
		return player.Character:FindFirstChildOfClass("Humanoid")
	end
	-- Tirage le plus dur : tout ce qui peut tomber tombe.
	local function toutTombe()
		return 0
	end
	local function sac()
		return {
			items = {
				arme = item(),
				histoire = item({ storyItem = true }),
				paye = item({ paid = true }),
			},
			materials = { fer_brut = 7 },
			books = {
				actif = { classId = ClassData.classes[1].id, state = "equipped" },
				libre = { classId = ClassData.classes[2].id, state = "free" },
			},
			equippedWeaponId = "arme",
		}
	end
	local function tue(Death, victime, tueur)
		Death.reportPlayerKill(victime, tueur.UserId, 20)
		humain(victime).Health = 0
		Death.settle(victime, victime.Character)
	end

	describe("MortServeur : tué par un monstre", function()
		it("retire un tiers de niveau et 10 % d'usure, une seule fois", function()
			local monde, _, Combat = mondeAvecMort()
			local data = profil(20, { items = { a = item() } })
			data.xp = 1e8
			local joueur = monde.joueur(1, data)
			Combat.hitPlayer(joueur, humain(joueur), 5, PIECE)
			expect(humain(joueur).Health).to.equal(0)
			-- Un autre coup sur le cadavre dans la même image.
			expect(Combat.hitPlayer(joueur, humain(joueur), 5, PIECE)).to.equal(0)
			monde.avance(1)
			local reste = data.xp
			expect(reste < 1e8).to.equal(true)
			expect(data.items.a.durability).to.equal(90)
			local etat = monde.dernier(joueur, "DeathState")
			expect(etat.cause).to.equal("monster")
			expect(etat.droppedItems).to.equal(0)
			-- Il part avant de réapparaître, bien après : la même mort n'est pas comptée encore.
			monde.avance(6)
			monde.quitte(joueur)
			expect(data.xp).to.equal(reste)
			expect(monde.compte("death_penalty")).to.equal(1)
		end)
		it("compte la mort de qui coupe sa connexion avant le signal", function()
			local monde, _, Combat = mondeAvecMort()
			local data = profil(20)
			data.xp = 1e8
			local joueur = monde.joueur(1, data)
			Combat.hitPlayer(joueur, humain(joueur), 5, PIECE)
			monde.quitte(joueur)
			local apres = data.xp
			expect(apres < 1e8).to.equal(true)
			monde.avance(2)
			expect(data.xp).to.equal(apres)
			expect(monde.compte("death_penalty")).to.equal(1)
		end)
		it("ne coûte rien avant le niveau 5, ni quand le profil manque", function()
			local monde = mondeAvecMort()
			local data = profil(4)
			data.xp = 50
			local joueur = monde.joueur(1, data)
			humain(joueur).Health = 0
			local sansProfil = monde.joueur(2, nil)
			humain(sansProfil).Health = 0
			monde.avance(1)
			expect(data.xp).to.equal(50)
			expect(monde.compte("death_error")).to.equal(0)
			expect(monde.compte("death_no_profile")).to.equal(1)
		end)
		it("nomme le décor quand aucun monstre n'a frappé", function()
			local monde = mondeAvecMort()
			local joueur = monde.joueur(1, profil(20))
			humain(joueur).Health = 0
			monde.avance(1)
			expect(monde.dernier(joueur, "DeathState").cause).to.equal("environment")
		end)
		it(
			"donjon : une seule peine par partie, et une mort normale si le service est en panne",
			function()
				local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
				local DungeonRun = (require :: any)("../src/shared/logic/DungeonRun")
				local avant = ServerConfig.features.dungeons
				ServerConfig.features.dungeons = true
				-- La règle réelle du donjon, sans ses salles : DungeonRun.died dit si la mort se paie.
				local panne, partie = false, nil
				local membres = { [1] = { status = "dedans", down = false, info = {} } }
				partie = { members = membres, rooms = {}, deaths = 0, phase = "pret" }
				local ok, message = pcall(function()
					local monde = Faux.monde({
						doubles = {
							DungeonService = {
								deathCounts = function(player)
									assert(not panne, "panne")
									local mort = DungeonRun.died(partie, player.UserId, 1)[1]
									membres[1].down = false
									return mort == nil or mort.penalty
								end,
							},
						},
					})
					monde.service("DeathService").start()
					local joueur = monde.joueur(1, profil(20))
					local function meurt()
						humain(joueur).Health = 0
						monde.avance(6)
						monde.personnage(joueur, 0, 0, 0)
						return monde.compte("death_penalty")
					end
					expect(meurt()).to.equal(1)
					expect(meurt()).to.equal(1)
					expect(monde.compte("death_spared")).to.equal(1)
					panne = true
					expect(meurt()).to.equal(2)
					expect(monde.compte("death_dungeon_error")).to.equal(1)
				end)
				ServerConfig.features.dungeons = avant
				if not ok then
					error(message, 0)
				end
			end
		)
	end)

	describe("MortServeur : retour au dernier lieu sûr", function()
		it("ramène au point du lieu, puis au feu où l'on s'est reposé", function()
			local monde = mondeAvecMort()
			local depart = monde.create("SpawnLocation")
			depart.Position = Faux.Vector3.new(5, 0, 5)
			depart.Parent = monde.workspace
			local data = profil(20)
			local joueur = monde.joueur(1, data, -20000, 60, 0)
			humain(joueur).Health = 0
			monde.avance(1)
			local corps = monde.personnage(joueur, 0, 0, 0)
			monde.avance(0.2)
			expect(corps:GetPivot().Position.X).to.equal(5)

			monde.piece("camp_du_gue", "FeuDeRepos", -20000, 50, 3)
			corps:PivotTo(Faux.CFrame.new(-20003, 50, 0))
			monde.avance(6)
			expect(data.lastSafe.place).to.equal("camp_du_gue")
			humain(joueur).Health = 0
			monde.avance(1)
			corps = monde.personnage(joueur, 0, 0, 0)
			monde.avance(0.2)
			expect(corps:GetPivot().Position.X).to.equal(-20003)
			-- Arrivé dans une ville : son point vaut mieux que ce feu lointain.
			corps:PivotTo(Faux.CFrame.new(-250, 73, 7150))
			monde.avance(3)
			expect(data.lastSafe).to.equal(nil)
		end)
	end)

	describe("MortServeur : tué par un joueur", function()
		it("fait tomber les objets, jamais les protégés, sans rien perdre ni créer", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data, preneur = profil(20, sac()), profil(20)
			data.xp = 500
			local victime, tueur = monde.joueur(1, data), monde.joueur(2, preneur)
			tue(Death, victime, tueur)
			monde.avance(1)
			expect(data.xp).to.equal(500)
			expect(data.items.arme).to.equal(nil)
			expect(data.equippedWeaponId).to.equal(nil)
			expect(data.items.histoire).to.be.ok()
			expect(data.items.paye).to.be.ok()
			expect(data.books.actif).to.be.ok()
			expect(data.books.libre).to.equal(nil)
			expect(monde.compte("death_penalty")).to.equal(1)
			local id = next(DeathDrops.lots(data))
			expect((Death.pickUp(tueur, id))).to.equal(true)
			expect(preneur.items.arme).to.be.ok()
			expect(preneur.materials.fer_brut).to.equal(7)
			expect(preneur.books.libre.state).to.equal("free")
			expect(next(DeathDrops.lots(data))).to.equal(nil)
			-- Deuxième ramassage du même lot : rien.
			local encore, raison = Death.pickUp(tueur, id)
			expect(encore).to.equal(false)
			expect(raison).to.equal("gone")
			expect(preneur.materials.fer_brut).to.equal(7)
		end)
		it(
			"refuse un ramassage de loin, d'un tiers trop tôt, d'un mort, d'un prisonnier",
			function()
				local monde, Death = mondeAvecMort()
				monde.hasard = toutTombe
				local data = profil(20, sac())
				local victime = monde.joueur(1, data)
				local tueur = monde.joueur(2, profil(20), 500, 0, 0)
				local tiers = monde.joueur(3, profil(20))
				local captif = monde.joueur(
					4,
					profil(20, { crime = { state = "prison", bounty = 0, sentence = 9 } })
				)
				tue(Death, victime, tueur)
				local id = next(DeathDrops.lots(data))
				local function refus(joueur)
					local ok, raison = Death.pickUp(joueur, id)
					expect(ok).to.equal(false)
					return raison
				end
				expect(refus(tueur)).to.equal("too_far")
				expect(refus(tiers)).to.equal("reserved")
				expect(refus(captif)).to.equal("prison")
				expect(refus(victime)).to.equal("dead")
				humain(tiers).Health = 0
				expect(refus(tiers)).to.equal("dead")
				expect(#DeathDrops.lots(data)[id].goods).to.equal(3)
			end
		)
		it("rend à la victime ce que personne n'a ramassé", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data = profil(20, sac())
			local victime, tueur = monde.joueur(1, data), monde.joueur(2, profil(20))
			tue(Death, victime, tueur)
			monde.avance(DeathDrops.LIFETIME_SECONDS + 5, 1)
			expect(data.items.arme).to.be.ok()
			expect(data.materials.fer_brut).to.equal(7)
			expect(data.crime.fallen).to.equal(nil)
		end)
		it("un reste de lot périmé ne part pas au tueur quand la victime s'en va", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data, preneur = profil(20, sac()), profil(20)
			local victime = monde.joueur(1, data)
			local tueur = monde.joueur(2, preneur)
			tue(Death, victime, tueur)
			-- Livre de la même classe racheté entre-temps : celui du lot ne peut pas rentrer.
			data.books.rachat = { classId = ClassData.classes[2].id, state = "free" }
			monde.avance(DeathDrops.LIFETIME_SECONDS + 5, 1)
			expect(next(DeathDrops.lots(data))).to.be.ok()
			monde.quitte(victime)
			expect(preneur.books.libre).to.equal(nil)
			expect(next(DeathDrops.lots(data))).to.be.ok()
		end)
		it("se déconnecter après la mort ne sauve pas les objets", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data, preneur = profil(20, sac()), profil(20)
			local victime, tueur = monde.joueur(1, data), monde.joueur(2, preneur)
			tue(Death, victime, tueur)
			monde.quitte(victime)
			expect(data.items.arme).to.equal(nil)
			expect(preneur.items.arme).to.be.ok()
			expect(preneur.materials.fer_brut).to.equal(7)
		end)
		it("l'arrêt du serveur rend tout, et une coupure brutale aussi au retour", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data = profil(20, sac())
			local victime, tueur = monde.joueur(1, data), monde.joueur(2, profil(20))
			tue(Death, victime, tueur)
			expect(data.items.arme).to.equal(nil)
			-- Ce que ProfileStore aurait écrit juste avant une coupure, relu par un autre serveur.
			local copie = table.clone(data)
			copie.items, copie.materials = table.clone(data.items), table.clone(data.materials)
			copie.books, copie.crime = table.clone(data.books), table.clone(data.crime)
			copie.crime.fallen = table.clone(data.crime.fallen)
			local autre = mondeAvecMort()
			autre.joueur(1, copie)
			expect(copie.items.arme).to.be.ok()
			expect(copie.materials.fer_brut).to.equal(7)

			monde.arret()
			expect(data.items.arme).to.be.ok()
			-- Mourir pendant l'arrêt ne coûte rien.
			monde.avance(6)
			monde.personnage(victime, 0, 0, 0)
			humain(victime).Health = 0
			monde.avance(1)
			expect(monde.compte("death_penalty")).to.equal(1)
		end)
		it(
			"la onzième mort de la même main ne fait plus rien tomber, reconnexions comprises",
			function()
				local monde, Death = mondeAvecMort()
				monde.hasard = toutTombe
				local tueur = monde.joueur(2, profil(20))
				for tour = 1, 11 do
					local data = profil(20, { materials = { fer_brut = 1 } })
					local victime = monde.joueur(1, data)
					monde.avance(6)
					tue(Death, victime, tueur)
					expect(data.materials.fer_brut == nil).to.equal(tour <= 10)
					monde.quitte(victime)
				end
			end
		)
		it(
			"se réinitialiser en plein combat compte pour l'agresseur, pas un monstre mortel",
			function()
				local monde, Death, Combat = mondeAvecMort()
				Death.setContested(function()
					return 2, 20
				end)
				local victime = monde.joueur(1, profil(20, sac()))
				monde.joueur(2, profil(20))
				humain(victime).Health = 0
				monde.avance(1)
				expect(monde.dernier(victime, "DeathState").cause).to.equal("player")
				monde.avance(6)
				monde.personnage(victime, 0, 0, 0)
				Combat.hitPlayer(victime, humain(victime), 5, PIECE)
				monde.avance(1)
				expect(monde.dernier(victime, "DeathState").cause).to.equal("monster")
			end
		)
		it("garde un profil valide pour le schéma, lot ouvert", function()
			local monde, Death = mondeAvecMort()
			monde.hasard = toutTombe
			local data, schema = Faux.profil(20, { materials = { fer_brut = 3 } })
			expect((schema.validate(data))).to.equal(true)
			local victime, tueur = monde.joueur(1, data), monde.joueur(2, profil(20))
			tue(Death, victime, tueur)
			expect(next(DeathDrops.lots(data))).to.be.ok()
			expect((schema.validate(data))).to.equal(true)
		end)
	end)

	describe("MortServeur : blocage 10, esquive et armure pour toutes les attaques", function()
		it("la vraie esquive arrête une attaque de base, puis plus rien ne protège", function()
			local monde, _, Combat = mondeAvecMort()
			monde.service("CombatActionService").start()
			local joueur = monde.joueur(1, profil(20))
			local m1 = { part = PIECE.part, effects = {}, unavoidable = true }
			monde.appelle(joueur, "CombatIntent", "dodge", 0, 0, 0, 0, "front")
			expect(Combat.hitPlayer(joueur, humain(joueur), 0.5, m1)).to.equal(0)
			expect(humain(joueur).Health).to.equal(100)
			monde.avance(0.5)
			expect(Combat.hitPlayer(joueur, humain(joueur), 0.5, m1) > 0).to.equal(true)
		end)
		it("l'armure portée réduit, l'usure l'affaiblit, le plafond tient", function()
			local monde, _, Combat = mondeAvecMort()
			local function tenue(rarity, durability)
				local items, equipment = {}, {}
				for _, slot in { "casque", "plastron", "bottes" } do
					items[slot] = item({
						defId = "armure_plaque_" .. slot .. "_01",
						itemLevel = 20,
						rarity = rarity,
						durability = durability,
						smithName = "A",
						upgrade = 10,
					})
					equipment[slot] = slot
				end
				return { items = items, equipment = equipment }
			end
			local pertes = {}
			for index, extra in
				{ {}, tenue("commun", 100), tenue("commun", 10), tenue("legendaire", 100) }
			do
				local joueur = monde.joueur(index, profil(20, extra))
				pertes[index] = Combat.hitPlayer(joueur, humain(joueur), 0.5, PIECE)
			end
			expect(math.abs(pertes[1] - 50) < 1e-6).to.equal(true)
			expect(pertes[2] < pertes[3]).to.equal(true)
			expect(pertes[3] < pertes[1]).to.equal(true)
			expect(math.abs(pertes[4] - 50 * (1 - ArmorDefense.MAX)) < 1e-6).to.equal(true)
		end)
		it("un profil abîmé ne protège pas et ne casse rien", function()
			local function piece()
				return { slot = "casque", material = "plaque" }
			end
			for _, data in { {}, { equipment = 3 }, { level = 0 / 0, equipment = {}, items = {} } } do
				expect(ArmorDefense.reduction(data, piece)).to.equal(0)
			end
			expect(ArmorDefense.reduction(nil, piece)).to.equal(0)
		end)
		it("refuse un coup abîmé et respecte le plancher d'un duel", function()
			local monde, _, Combat = mondeAvecMort()
			local joueur = monde.joueur(1, profil(20))
			for _, fraction in { 0 / 0, math.huge, -3, 0 } do
				expect(Combat.hitPlayer(joueur, humain(joueur), fraction, PIECE)).to.equal(0)
			end
			Combat.hitPlayer(joueur, humain(joueur), 50, PIECE, { floor = 1 })
			expect(humain(joueur).Health).to.equal(1)
		end)
		it("aucun joueur n'est une cible tant que PvpService ne l'a pas décidé", function()
			local monde, _, Combat = mondeAvecMort()
			local a = monde.joueur(1, profil(20))
			monde.joueur(2, profil(20))
			expect(#Combat.foesNear(a.Character:GetPivot().Position, 1000, a)).to.equal(0)
		end)
	end)
end
