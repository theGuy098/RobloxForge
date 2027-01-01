--!nocheck
-- Le vrai DungeonService, joué sous Lune avec un hôte factice : entrée, coupure, retour, mort, choix, récompenses.
-- Ne tourne pas dans Studio (le service y a ses vraies dépendances).
local HORS_ROBLOX = game == nil
local SYLVE = "souterrains_de_la_sylve"
local PHARE = "galeries_du_phare"
-- Les donjons côté serveur, joués par les mêmes règles.
local CAS = {
	{
		nom = "Sylve",
		id = SYLVE,
		niveau = 24,
		apres = "c1_05",
		flag = "cerf_sylve",
		prend = "bois",
		autre = "veille",
	},
	{
		nom = "Phare",
		id = PHARE,
		niveau = 36,
		apres = "c2_05",
		flag = "lueur_galeries",
		prend = "noire",
		autre = "allumee",
	},
}

local function charger(hote)
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local monde =
		{ now = 1000, wall = 1800000000, pousses = {}, remotes = {}, faits = {}, objets = {} }
	monde.xp, monde.joueurs, monde.data = {}, {}, {}
	monde.marques = {}
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/remotes/RemoteService"] = {
			on = function(nom, f)
				monde.remotes[nom] = f
			end,
			push = function(joueur, nom, charge)
				table.insert(monde.pousses, { joueur = joueur.UserId, nom = nom, charge = charge })
			end,
		},
	}
	local noeud
	noeud = function(chemin)
		return setmetatable({ chemin = chemin }, {
			__index = function(_, cle)
				if cle == "Parent" then
					return noeud((string.gsub(chemin, "/[^/]+$", "")))
				elseif cle == "WaitForChild" then
					return function(_, nom)
						return noeud(chemin .. "/" .. nom)
					end
				end
				return noeud(chemin .. "/" .. cle)
			end,
		})
	end
	local source = fs.readFile("src/server/services/DungeonService.lua")
	local service = luau.load(source, {
		debugName = "DungeonService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return noeud("src/shared")
						end,
					}
				end,
			},
			script = noeud("src/server/services/DungeonService"),
			require = function(cible)
				return doublures[cible.chemin] or require("../" .. cible.chemin)
			end,
			task = { spawn = function() end, wait = function() end },
		},
	})()

	function monde.arrive(id, profil)
		local joueur = { UserId = id }
		monde.joueurs[id] = joueur
		monde.data[id] = profil
			or {
				level = 12,
				storyFlags = {},
				consumables = {},
				mainQuest = { done = { c0_05 = true } },
			}
		return joueur
	end
	function monde.quitte(joueur)
		service.onLeaving(joueur)
		monde.joueurs[joueur.UserId] = nil
	end
	-- L'hôte factice pose les joueurs où le test le demande et retient les ennemis.
	monde.ou, monde.ennemis, monde.appels, monde.pare = {}, {}, {}, false
	local vide = function() end
	local h = {
		open = function(id, plan, _, appels)
			monde.id, monde.plan = id, plan
			monde.appels = appels
			return if hote and hote.open then hote.open(monde, id) ~= false else true
		end,
		place = function(_, joueur, salle)
			monde.ou[joueur.UserId] = salle
		end,
		release = function(_, joueur)
			monde.ou[joueur.UserId] = nil
		end,
		where = function(_, joueur)
			local salle = monde.ou[joueur.UserId]
			local r = if salle and salle ~= "dehors" then monde.plan.byId[salle] else nil
			return { alive = true, x = r and r.x or 0, z = r and r.z + 10 or 0, room = r and r.id }
		end,
		foes = function(_, evenement)
			for _, ennemi in evenement.foes do
				monde.ennemis[ennemi.key] = evenement.room
			end
		end,
		clear = function(_, salle)
			for cle, ou in monde.ennemis do
				if ou == salle then
					monde.ennemis[cle] = nil
				end
			end
		end,
		close = function()
			monde.ferme = true
		end,
		choice = function()
			monde.choixPose = true
		end,
		door = vide,
		mark = function(_, cle, etat)
			monde.marques[cle] = etat
		end,
		chant = function(_, cles)
			monde.chant = cles
		end,
		breath = function(_, phase)
			monde.souffle = phase
		end,
		push = vide,
		boss = vide,
	}
	service.start({
		host = h,
		getData = function(joueur)
			return if monde.joueurs[joueur.UserId] then monde.data[joueur.UserId] else nil
		end,
		playerOf = function(id)
			return monde.joueurs[id]
		end,
		near = function(joueur)
			return monde.ou[joueur.UserId] == nil
		end,
		damagePerSecond = function()
			return 100
		end,
		rewardKill = function(joueur, _, facteur)
			monde.xp[joueur.UserId] = (monde.xp[joueur.UserId] or 0) + facteur
		end,
		foeLoot = vide,
		materials = function(joueur, origine, liste)
			table.insert(monde.objets, { joueur = joueur.UserId, origine = origine, liste = liste })
		end,
		emit = function(joueur, nom, charge)
			table.insert(monde.faits, { joueur = joueur.UserId, nom = nom, charge = charge })
		end,
		strike = function()
			return monde.pare
		end,
		groupOf = function(joueur)
			return monde.groupe and monde.groupe[joueur.UserId]
		end,
		wayOf = function()
			return nil
		end,
		changed = vide,
		now = function()
			return monde.now
		end,
		wall = function()
			return monde.wall
		end,
	})
	monde.service = service
	function monde.avance(secondes, pas)
		local fin = monde.now + secondes
		while monde.now < fin do
			monde.now += pas or 0.25
			service.step()
		end
	end
	function monde.compte(nom, id, filtre)
		local n = 0
		for _, fait in monde.faits do
			if fait.nom == nom and (id == nil or fait.joueur == id) then
				n += if filtre == nil or filtre(fait.charge) then 1 else 0
			end
		end
		return n
	end
	function monde.butin(id, origine)
		local n = 0
		for _, objet in monde.objets do
			if objet.joueur == id and objet.origine == origine then
				n += 1
			end
		end
		return n
	end
	-- Va jusqu'au bout avec les joueurs donnés ; s'arrête quand le boss est rendormi.
	function monde.finir(joueurs)
		monde.avance(1)
		for _, salle in monde.plan.path do
			for _, joueur in joueurs do
				monde.ou[joueur.UserId] = salle
			end
			for _ = 1, 4000 do
				monde.avance(0.25)
				for cle in table.clone(monde.ennemis) do
					monde.ennemis[cle] = nil
					local ids = {}
					for _, joueur in joueurs do
						table.insert(ids, joueur.UserId)
					end
					monde.appels.foeDown(cle, ids)
				end
				local rangee = table.find(monde.plan.path, salle)
				if monde.plan.byId[salle].puzzle then
					local enigme = monde.plan.byId[salle].puzzle
					-- Une suite ne se joue qu'après l'avoir entendue.
					for _, cle in (if enigme.chant then monde.chant or {} else enigme.keys) do
						monde.appels.used(joueurs[1], "repere", cle)
					end
				elseif salle == monde.plan.boss then
					for _, joueur in joueurs do
						monde.appels.bossHit(joueur, 50)
					end
				end
				if monde.compte("dungeonCleared") > 0 then
					return
				end
				if rangee < #monde.plan.path and monde.passe(rangee) then
					break
				end
			end
		end
	end
	-- La suite est ouverte si plus aucun ennemi n'attend et que le service dit la salle finie (vue du joueur).
	function monde.passe(rangee)
		return service.salleFinie(monde.id, monde.plan.path[rangee])
	end
	return monde
end

return function()
	if not HORS_ROBLOX then
		return
	end

	describe("DungeonService", function()
		it(
			"joue la première visite d'un bout à l'autre et écrit le choix une seule fois",
			function()
				local m = charger()
				local joueur = m.arrive(1)
				expect(m.service.request(joueur, "cave_qui_respire", "histoire").ok).to.equal(true)
				m.finir({ joueur })
				expect(m.compte("dungeonCleared", 1)).to.equal(1)
				expect(m.butin(1, "donjon")).to.equal(1)
				expect(m.choixPose).to.equal(true)
				-- Le boss compte pour les succès, une fois, sans autre paiement que celui du donjon.
				expect(m.compte("bossKilled", 1, function(c)
					return c.target == "dormeur"
				end)).to.equal(1)
				expect(m.compte("bossKilled")).to.equal(1)
				expect(m.data[1].storyFlags.dormeur).to.equal(nil)
				m.appels.used(joueur, "choix", "nimporte")
				expect(m.data[1].storyFlags.dormeur).to.equal(nil)
				m.appels.used(joueur, "choix", "tue")
				m.appels.used(joueur, "choix", "libre")
				expect(m.data[1].storyFlags.dormeur).to.equal("tue")
				expect(m.compte("choiceMade", 1, function(c)
					return c.target == "dormeur" and c.value == "tue"
				end)).to.equal(1)
				expect(m.compte("choiceMade")).to.equal(1)
				expect(m.butin(1, "donjon_choix")).to.equal(1)
				expect(string.sub(m.data[1].storyFlags.donjon_cave_qui_respire, 1, 4)).to.equal(
					"1,1,"
				)
				m.appels.used(joueur, "sortie", "")
				m.avance(1)
				expect(m.ferme).to.equal(true)
			end
		)

		it(
			"ramène devant le choix celui qui est parti sans choisir, sans rien redonner",
			function()
				local m = charger()
				local joueur = m.arrive(1)
				m.service.request(joueur, "cave_qui_respire", "histoire")
				m.finir({ joueur })
				m.service.leave(joueur, "abandon")
				m.avance(1)
				local objets, faits = #m.objets, m.compte("dungeonCleared")
				m.ou[1], m.choixPose = nil, false
				expect(m.service.request(joueur, "cave_qui_respire", "histoire").ok).to.equal(true)
				m.avance(1)
				expect(m.ou[1]).to.equal(m.plan.boss)
				expect(m.choixPose).to.equal(true)
				m.appels.used(joueur, "choix", "libre")
				expect(m.data[1].storyFlags.dormeur).to.equal("libre")
				expect(#m.objets).to.equal(objets)
				expect(m.compte("dungeonCleared")).to.equal(faits)
			end
		)

		it("reconnaît un choix fait par la scène de l'histoire, sans verser deux fois", function()
			local m = charger()
			local joueur = m.arrive(1)
			m.service.request(joueur, "cave_qui_respire", "histoire")
			m.finir({ joueur })
			m.data[1].storyFlags.dormeur = "libre"
			m.avance(1)
			m.appels.used(joueur, "choix", "tue")
			expect(m.data[1].storyFlags.dormeur).to.equal("libre")
			expect(m.compte("choiceMade")).to.equal(0)
			expect(m.butin(1, "donjon_choix")).to.equal(0)
		end)

		it("ne propose pas le choix à un ami dont l'histoire n'en est pas là", function()
			local m = charger()
			m.groupe = { [1] = "g", [2] = "g" }
			local hote = m.arrive(1)
			local ami = m.arrive(2, { level = 10, storyFlags = {}, consumables = {} })
			m.service.request(hote, "cave_qui_respire", "histoire")
			local partie = m.id
			m.service.request(ami, "cave_qui_respire", "histoire")
			expect(m.id).to.equal(partie) -- même groupe, même partie
			m.finir({ hote, ami })
			expect(m.compte("dungeonCleared", 2)).to.equal(1)
			m.appels.used(ami, "choix", "tue")
			expect(m.data[2].storyFlags.dormeur).to.equal(nil)
		end)

		it(
			"refuse l'Héroïque si la préparation est dépensée pendant la construction",
			function()
				local m = charger({
					open = function(monde)
						monde.data[1].consumables.potion_soin_sup = nil
					end,
				})
				local joueur = m.arrive(1)
				m.data[1].consumables.potion_soin_sup = 1
				m.data[1].storyFlags.donjon_cave_qui_respire = "3,2,0"
				local reponse = m.service.request(joueur, "cave_qui_respire", "heroique")
				expect(reponse.ok).to.equal(false)
				expect(reponse.reason).to.equal("preparation")
				expect(m.service.isInside(joueur)).to.equal(false)
				-- L'instance vide se referme d'elle-même.
				m.avance(1)
				expect(m.ferme).to.equal(true)
			end
		)

		it("prend une préparation, une seule, et refuse une difficulté fermée", function()
			local m = charger()
			local joueur = m.arrive(1)
			m.data[1].consumables.potion_soin_sup = 2
			local ferme = m.service.request(joueur, "cave_qui_respire", "heroique")
			expect(ferme.reason).to.equal("difficulte_fermee")
			m.data[1].storyFlags.donjon_cave_qui_respire = "3,2,0"
			expect(m.service.request(joueur, "cave_qui_respire", "heroique").ok).to.equal(true)
			expect(m.data[1].consumables.potion_soin_sup).to.equal(1)
			m.avance(1)
			expect(m.service.request(joueur, "cave_qui_respire", "heroique").reason).to.equal(
				"deja_dedans"
			)
			expect(m.data[1].consumables.potion_soin_sup).to.equal(1)
		end)

		it("ne bâtit pas deux donjons pour deux demandes pendant la construction", function()
			local m
			local seconde
			m = charger({
				open = function(monde)
					seconde =
						monde.service.request(monde.joueurs[1], "cave_qui_respire", "histoire")
				end,
			})
			m.arrive(1)
			expect(m.service.request(m.joueurs[1], "cave_qui_respire", "histoire").ok).to.equal(
				true
			)
			expect(seconde.ok).to.equal(false)
		end)

		it("garde la part d'un joueur coupé, la verse à son retour, une seule fois", function()
			local m = charger()
			m.groupe = { [1] = "g", [2] = "g" }
			local a, b = m.arrive(1), m.arrive(2)
			m.service.request(a, "cave_qui_respire", "histoire")
			m.service.request(b, "cave_qui_respire", "histoire")
			-- b frappe jusqu'au boss, puis coupe : sa part doit l'attendre.
			local frappe = m.appels.bossHit
			local coupe = false
			m.appels.bossHit = function(joueur, montant)
				frappe(joueur, montant)
				if joueur == b and not coupe and m.now > 1000 then
					m.coups = (m.coups or 0) + 1
					if m.coups == 40 then -- le boss tombe en 144 coups de 50 à deux
						coupe = true
						m.quitte(b)
					end
				end
			end
			m.finir({ a, b })
			expect(coupe).to.equal(true)
			expect(m.compte("dungeonCleared", 1)).to.equal(1)
			expect(m.compte("dungeonCleared", 2)).to.equal(0)
			local profil = m.data[2]
			b = m.arrive(2, profil)
			m.service.onReady(b)
			m.service.onReady(b)
			m.avance(2)
			expect(m.compte("dungeonCleared", 2)).to.equal(1)
			expect(m.butin(2, "donjon")).to.equal(1)
		end)

		it("verse deux parts de suite avec un seul butin de boss", function()
			-- Deux victoires dans l'heure : la seconde garde l'expérience, pas le butin du boss.
			local m = charger()
			local joueur = m.arrive(1)
			m.service.request(joueur, "cave_qui_respire", "histoire")
			m.finir({ joueur })
			m.appels.used(joueur, "choix", "tue")
			m.appels.used(joueur, "sortie", "")
			m.avance(1)
			local xp = m.xp[1]
			m.faits, m.ou[1] = {}, nil
			m.wall += 600
			m.service.request(joueur, "cave_qui_respire", "histoire")
			m.finir({ joueur })
			expect(m.compte("dungeonCleared", 1)).to.equal(1)
			expect(m.butin(1, "donjon")).to.equal(1)
			expect(m.xp[1] > xp + 25).to.equal(true)
			expect(string.sub(m.data[1].storyFlags.donjon_cave_qui_respire, 1, 2)).to.equal("2,")
		end)

		it("demande le niveau du lieu pour ouvrir, pas pour rejoindre son groupe", function()
			local m = charger()
			m.groupe = { [1] = "g", [2] = "g" }
			local petit = m.arrive(2, { level = 3, storyFlags = {}, consumables = {} })
			expect(m.service.request(petit, "cave_qui_respire", "histoire").reason).to.equal(
				"niveau"
			)
			local grand = m.arrive(1)
			expect(m.service.request(grand, "cave_qui_respire", "histoire").ok).to.equal(true)
			expect(m.service.request(petit, "cave_qui_respire", "histoire").ok).to.equal(true)
		end)

		it("ne compte la mort qu'une fois par partie, et toujours dehors", function()
			local m = charger()
			local joueur = m.arrive(1)
			expect(m.service.deathCounts(joueur, "corps0")).to.equal(true)
			m.service.request(joueur, "cave_qui_respire", "histoire")
			m.avance(1)
			expect(m.service.deathCounts(joueur, "corps1")).to.equal(true)
			expect(m.service.deathCounts(joueur, "corps1")).to.equal(true) -- même corps, même réponse
			m.avance(8)
			expect(m.service.deathCounts(joueur, "corps2")).to.equal(false)
			m.avance(8)
			expect(m.ou[1]).to.equal("escalier")
		end)

		it("libère celui qui a quitté les lieux par un autre chemin", function()
			local m = charger()
			local joueur = m.arrive(1)
			m.service.request(joueur, "cave_qui_respire", "histoire")
			m.avance(1)
			m.ou[1] = "dehors"
			m.avance(6)
			expect(m.service.isInside(joueur)).to.equal(false)
			m.ou[1] = nil
			expect(m.service.request(joueur, "cave_qui_respire", "histoire").ok).to.equal(true)
		end)

		for _, cas in CAS do
			for _, nombre in { 1, 3, 5 } do
				it(
					`{cas.nom} à {nombre} : défaite, coupure, reprise, départ, récompense et choix une fois`,
					function()
						local m = charger()
						m.groupe = {}
						local joueurs = {}
						for i = 1, nombre do
							m.groupe[i] = "g"
							joueurs[i] = m.arrive(i, {
								level = cas.niveau,
								storyFlags = {},
								consumables = {},
								mainQuest = { done = { [cas.apres] = true } },
							})
							expect(m.service.request(joueurs[i], cas.id, "histoire").ok).to.equal(
								true
							)
						end
						-- Tout le monde tombe dans la première salle de combat.
						m.avance(1)
						for _, joueur in joueurs do
							m.ou[joueur.UserId] = m.plan.path[2]
						end
						m.avance(2)
						expect(next(m.ennemis) ~= nil).to.equal(true)
						for _, joueur in joueurs do
							m.service.deathCounts(joueur, "corps" .. joueur.UserId)
						end
						expect(next(m.ennemis)).to.equal(nil)
						expect(m.service.salleFinie(m.id, m.plan.path[2])).to.equal(false)
						m.avance(8)
						expect(m.ou[1]).to.equal(m.plan.path[1])
						-- Une coupure : le premier revient dans la même partie avec son profil.
						local partie, profil = m.id, m.data[1]
						m.quitte(joueurs[1])
						m.avance(2)
						joueurs[1] = m.arrive(1, profil)
						m.ou[1] = nil
						m.service.onReady(joueurs[1])
						m.avance(2)
						expect(m.service.isInside(joueurs[1])).to.equal(true)
						expect(m.id).to.equal(partie)
						-- Le dernier s'en va (à plusieurs) ; les autres reprennent et finissent.
						if nombre > 1 then
							m.service.leave(table.remove(joueurs), "abandon")
						end
						m.finir(joueurs)
						if cas.id == SYLVE then
							expect(m.chant ~= nil and #m.chant == 4).to.equal(true)
						else
							expect(m.marques.vanne_1).to.be.ok()
						end
						for _, joueur in joueurs do
							local id = joueur.UserId
							expect(m.compte("dungeonCleared", id)).to.equal(1)
							expect(m.butin(id, "donjon")).to.equal(1)
							m.appels.used(joueur, "choix", "tue") -- issue d'un autre donjon
							expect(m.data[id].storyFlags[cas.flag]).to.equal(nil)
							m.appels.used(joueur, "choix", cas.prend)
							m.appels.used(joueur, "choix", cas.autre)
							expect(m.data[id].storyFlags[cas.flag]).to.equal(cas.prend)
							expect(m.butin(id, "donjon_choix")).to.equal(1)
							expect(m.data[id].storyFlags.dormeur).to.equal(nil)
							expect(m.data[id].storyFlags.phare).to.equal(nil)
						end
						if nombre > 1 then
							expect(m.compte("dungeonCleared", nombre)).to.equal(0)
						end
						m.avance(5)
						expect(m.compte("dungeonCleared")).to.equal(#joueurs)
					end
				)
			end
		end

		it("Phare : la vanne ne tient qu'à marée basse", function()
			local m = charger()
			local joueur = m.arrive(1)
			m.data[1].level = 36
			m.service.request(joueur, PHARE, "histoire")
			m.avance(1)
			for _, salle in m.plan.path do
				m.ou[1] = salle
				m.avance(1)
				if m.plan.byId[salle].puzzle then
					break
				end
				for _ = 1, 10 do
					for cle in table.clone(m.ennemis) do
						m.ennemis[cle] = nil
						m.appels.foeDown(cle, { 1 })
					end
					m.avance(2)
				end
			end
			local function jusqua(phase)
				for _ = 1, 100 do
					m.avance(0.25)
					if m.souffle == phase then
						return
					end
				end
			end
			jusqua("expire")
			m.appels.used(joueur, "repere", "vanne_1")
			expect(m.marques.vanne_1).to.equal("eteint")
			jusqua("retient")
			m.appels.used(joueur, "repere", "vanne_1")
			expect(m.marques.vanne_1).to.equal("allume")
		end)

		it("Sylve : une fausse note éteint toutes les pierres", function()
			local m = charger()
			local joueur = m.arrive(1)
			m.data[1].level = 24
			m.service.request(joueur, SYLVE, "histoire")
			m.avance(1)
			for _, salle in m.plan.path do
				m.ou[1] = salle
				m.avance(1)
				if m.plan.byId[salle].puzzle then
					break
				end
				for _ = 1, 10 do
					for cle in table.clone(m.ennemis) do
						m.ennemis[cle] = nil
						m.appels.foeDown(cle, { 1 })
					end
					m.avance(2)
				end
			end
			m.avance(4)
			local suite = m.chant
			m.appels.used(joueur, "repere", suite[1])
			expect(m.marques[suite[1]]).to.equal("allume")
			m.appels.used(joueur, "repere", suite[3])
			expect(m.marques[suite[1]]).to.equal("eteint")
		end)
	end)
end
