--!nocheck
-- Donjons d'histoire des chapitres 3 à 5 : plans, boss, espèces, textes et récompenses, puis parties jouées par le
-- vrai DungeonService à 1, 3 et 5 (défaite, coupure, abandon, choix), branché en mémoire avec les lignes de
-- docs/reprise/branchement/donjons_3_5.md. Les parties chronométrées sont dans DungeonSimulation. Sous Lune seulement.
local HORS_ROBLOX = game == nil

local FICHIERS = { "MaraisDesNoyes", "KourganeDuPremierKhan", "ArchivesEnsablees" }

-- Lignes à ajouter dans DungeonService, sous la déclaration de `all` et `defs`.
local function branchement(): string
	local lignes = {
		"if (require(Shared.data.ServerConfig) :: any).features.donjonsChapitres == true then",
		"	local DungeonEntrees = require(script.Parent.Parent.donjons.DungeonEntrees) :: any",
		"	local ouverts = (require(Shared.logic.StoryFlow) :: any).DUNGEONS",
		"	for _, def in {",
	}
	for _, nom in FICHIERS do
		table.insert(lignes, `		require(script.Parent.Parent.donjons.{nom}) :: any,`)
	end
	for _, ligne in
		{
			"	} do",
			"		table.insert(all, def)",
			"		defs[def.id] = def",
			"		DungeonChoix[def.id] = def.choix",
			"		DungeonEntrees[def.id] = def.entree",
			"		ouverts[def.id] = def.levelMin",
			"	end",
			"end",
		}
	do
		table.insert(lignes, ligne)
	end
	return table.concat(lignes, "\n")
end

local function charger()
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local monde =
		{ now = 1000, wall = 1800000000, joueurs = {}, data = {}, faits = {}, objets = {} }
	monde.ou, monde.ennemis, monde.marques, monde.poussees = {}, {}, {}, {}
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/remotes/RemoteService"] = { on = function() end, push = function() end },
		["src/shared/data/ServerConfig"] = { features = { donjonsChapitres = true } },
		["src/shared/logic/StoryFlow"] = { DUNGEONS = {} },
		-- Copies : le branchement y ajoute, sans toucher aux tables partagées par les autres tests.
		["src/server/donjons/DungeonChoix"] = table.clone(
			require("../src/server/donjons/DungeonChoix")
		),
		["src/server/donjons/DungeonEntrees"] = table.clone(
			require("../src/server/donjons/DungeonEntrees")
		),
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
	local repere = "local deps: Deps\n"
	local debut = string.find(source, repere, 1, true)
	assert(debut, "DungeonService a changé : repère de branchement introuvable")
	source = string.sub(source, 1, debut - 1) .. branchement() .. "\n" .. string.sub(source, debut)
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
		return joueur
	end
	local vide = function() end
	service.start({
		host = {
			open = function(id, plan, _, appels)
				monde.id, monde.plan, monde.appels = id, plan, appels
				return true
			end,
			close = function()
				monde.ferme = true
			end,
			place = function(_, joueur, salle)
				monde.ou[joueur.UserId] = salle
			end,
			release = function(_, joueur)
				monde.ou[joueur.UserId] = nil
			end,
			where = function(_, joueur)
				local salle = monde.ou[joueur.UserId]
				local r = if salle then monde.plan.byId[salle] else nil
				-- Dix studs après la porte, au milieu : hors des abris.
				return {
					alive = true,
					x = r and r.x or 0,
					z = r and r.z + 4 or 0,
					room = r and r.id,
				}
			end,
			door = vide,
			mark = function(_, cle, etat)
				monde.marques[cle] = etat
			end,
			breath = vide,
			chant = function(_, cles)
				monde.chant = cles
			end,
			push = function(_, joueur, vitesse)
				if vitesse > 0 then
					monde.poussees[joueur.UserId] = true
				end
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
			boss = vide,
			choice = function()
				monde.choixPose = true
			end,
		},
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
		rewardKill = vide,
		foeLoot = vide,
		materials = function(joueur, origine)
			table.insert(monde.objets, { joueur = joueur.UserId, origine = origine })
		end,
		emit = function(joueur, nom, charge)
			table.insert(monde.faits, { joueur = joueur.UserId, nom = nom, charge = charge })
		end,
		strike = function()
			return false
		end,
		groupOf = function()
			return "g"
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
	monde.ouverts = doublures["src/shared/logic/StoryFlow"].DUNGEONS
	function monde.avance(secondes)
		local fin = monde.now + secondes
		while monde.now < fin do
			monde.now += 0.25
			service.step()
		end
	end
	function monde.compte(nom, id)
		local n = 0
		for _, fait in monde.faits do
			if fait.nom == nom and (id == nil or fait.joueur == id) then
				n += 1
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
	-- Salle après salle : ennemis abattus, énigme jouée comme entendue, boss frappé jusqu'au calme.
	function monde.finir(joueurs)
		monde.avance(1)
		for _, salle in monde.plan.path do
			for _, joueur in joueurs do
				monde.ou[joueur.UserId] = salle
			end
			for _ = 1, 4000 do
				monde.avance(0.25)
				local ids = {}
				for _, joueur in joueurs do
					table.insert(ids, joueur.UserId)
				end
				for cle in table.clone(monde.ennemis) do
					monde.ennemis[cle] = nil
					monde.appels.foeDown(cle, ids)
				end
				local piece = monde.plan.byId[salle]
				if piece.puzzle then
					local cles = if piece.puzzle.chant then monde.chant or {} else piece.puzzle.keys
					for i, cle in cles do
						-- Maintien : chacun tient le sien ; sinon le premier fait tout.
						local qui = if piece.puzzle.kind == "maintien"
							then joueurs[(i - 1) % #joueurs + 1]
							else joueurs[1]
						monde.appels.used(qui, "repere", cle)
					end
				elseif salle == monde.plan.boss then
					for _, joueur in joueurs do
						monde.appels.bossHit(joueur, 50)
					end
				end
				if monde.compte("dungeonCleared") > 0 then
					return
				end
				if salle ~= monde.plan.boss and service.salleFinie(monde.id, salle) then
					break
				end
			end
		end
	end
	return monde
end

return function()
	if not HORS_ROBLOX then
		return
	end
	local Bestiary = require("../src/shared/data/Bestiary")
	local Premiere = require("../src/shared/data/monstres/premiere_generation")
	local Fiches3D = require("../src/shared/data/monstres/rigs_fiches_assets")
	local Materiaux = require("../src/shared/data/MaterialData")
	local Textes = require("../src/shared/data/textes/DonjonsSuite")
	local Communs = require("../src/shared/data/textes/Donjon")
	local Reglages = require("../src/shared/data/donjons/Reglages")
	local DungeonRooms = require("../src/shared/logic/DungeonRooms")
	local BossPhases = require("../src/shared/logic/BossPhases")
	local Sylve = require("../src/server/donjons/SouterrainsDeLaSylve")
	local Fiches = require("../src/server/donjons/DungeonFiches")

	local especes = {}
	for _, zone in Bestiary.zones do
		for _, entry in zone.species do
			especes[entry.id] = true
		end
	end
	local function plafond(rows)
		local total = 0
		for _, row in rows do
			expect(Materiaux.byId[row.id]).to.be.ok()
			total += row.max
		end
		return total
	end
	local function ecrit(cle)
		assert(
			Textes.fr[cle] ~= nil and Textes.en[cle] ~= nil,
			"texte manquant : " .. tostring(cle)
		)
	end

	for _, fichier in FICHIERS do
		local def = require("../src/server/donjons/" .. fichier)

		describe(fichier, function()
			it("suit sa fiche, avec des plans sains et l'énigme toujours présente", function()
				local fiche = Fiches.byId[def.id]
				expect(def.levelMin).to.equal(fiche.levelMin)
				expect(def.levelMax).to.equal(fiche.levelMax)
				expect(def.chapter).to.equal(fiche.chapter)
				for i = 1, 100 do
					local plan = DungeonRooms.build(def, tostring(i), "normale", i % 2 == 0)
					expect(#DungeonRooms.problems(plan)).to.equal(0)
					expect(table.find(plan.path, def.replay.puzzle) ~= nil).to.equal(true)
				end
				local enigme = def.rooms[def.replay.puzzle].puzzle
				expect(enigme.kind).to.equal(fiche.puzzle.kind)
				expect(#enigme.keys).to.equal(fiche.puzzle.count)
				expect(def.rooms[def.branches[2].room].way).to.equal(fiche.way)
			end)

			it("n'emploie que des monstres dont le modèle apparaît aujourd'hui", function()
				for _, room in def.rooms do
					for _, wave in room.waves or {} do
						expect(especes[wave[1]]).to.equal(true)
						expect(Premiere[wave[1]]).to.equal(nil)
					end
				end
				expect(Fiches3D[def.boss.species]).to.be.ok()
			end)

			it("a un boss à trois temps, annoncés et lisibles", function()
				expect(#BossPhases.problems({ id = def.boss.id, phases = def.boss.phases })).to.equal(
					0
				)
				expect(#def.boss.phases).to.equal(3)
				for _, phase in def.boss.phases do
					ecrit(phase.announce)
					for _, name in phase.attacks do
						local skill = def.boss.skills[name]
						ecrit(skill.name)
						expect(skill.gesture ~= nil and skill.sound ~= nil).to.equal(true)
						expect(#skill.shapes > 0 and skill.windup >= 0.9).to.equal(true)
					end
				end
			end)

			it("a tous ses textes en français et en anglais", function()
				for _, cle in { def.nameKey, def.boss.nameKey, def.boss.calmText } do
					ecrit(cle)
				end
				for _, cle in { def.texts.action, def.texts.object, def.texts.indice } do
					ecrit(cle)
				end
				if def.texts.chant then
					ecrit(def.texts.chant)
				end
				for _, resultat in { "allume", "eteint", "resolu" } do
					ecrit(`{def.texts.enigme}_{resultat}`)
				end
				for _, room in def.rooms do
					ecrit(room.nameKey)
				end
				for _, value in def.choix.values do
					expect(def.choix.spots[value] == "boss" or def.choix.spots[value] == "gate").to.equal(
						true
					)
					for _, cle in def.choix.labels[value] do
						ecrit(cle)
					end
				end
				for cle in Textes.fr do
					expect(Communs.fr[cle]).to.equal(nil)
				end
			end)

			it("ne donne pas plus que la Sylve", function()
				local a, b = def.rewards, Sylve.rewards
				expect(a.kills <= b.kills and a.bossDelaySeconds >= b.bossDelaySeconds).to.equal(
					true
				)
				for _, difficulty in Reglages.difficultyOrder do
					expect(plafond(a.boss[difficulty]) <= plafond(b.boss[difficulty])).to.equal(
						true
					)
				end
				expect(plafond(a.chest) <= plafond(b.chest)).to.equal(true)
				expect(plafond(a.way) <= plafond(b.way)).to.equal(true)
				for _, row in def.choix.gives[def.choix.values[2]] do
					expect(Materiaux.byId[row.id]).to.be.ok()
				end
			end)

			for _, nombre in { 1, 3, 5 } do
				it(
					`à {nombre} : défaite, coupure, abandon, récompense et choix une fois`,
					function()
						local m = charger()
						local joueurs = {}
						local prend, autre = def.choix.values[2], def.choix.values[1]
						for i = 1, nombre do
							joueurs[i] = m.arrive(i, {
								level = def.levelMin,
								storyFlags = {},
								consumables = {},
								mainQuest = { done = { [def.choix.after] = true } },
							})
							expect(m.service.request(joueurs[i], def.id, "histoire").ok).to.equal(
								true
							)
						end
						m.avance(1)
						for _, joueur in joueurs do
							m.ou[joueur.UserId] = m.plan.path[2]
						end
						m.avance(14)
						expect(next(m.ennemis) ~= nil).to.equal(true)
						-- La mécanique du lieu tire bien, dans la première salle, loin des abris.
						if def.rooms[m.plan.path[2]].wind then
							expect(m.poussees[1]).to.equal(true)
						end
						for _, joueur in joueurs do
							m.service.deathCounts(joueur, "corps" .. joueur.UserId)
						end
						expect(next(m.ennemis)).to.equal(nil)
						m.avance(8)
						expect(m.ou[1]).to.equal(m.plan.path[1])
						local partie, profil = m.id, m.data[1]
						m.service.onLeaving(joueurs[1])
						m.joueurs[1] = nil
						m.avance(2)
						joueurs[1] = m.arrive(1, profil)
						m.ou[1] = nil
						m.service.onReady(joueurs[1])
						m.avance(2)
						expect(m.service.isInside(joueurs[1])).to.equal(true)
						expect(m.id).to.equal(partie)
						if nombre > 1 then
							m.service.leave(table.remove(joueurs), "abandon")
						end
						m.finir(joueurs)
						expect(m.choixPose).to.equal(true)
						for _, joueur in joueurs do
							local id = joueur.UserId
							expect(m.compte("dungeonCleared", id)).to.equal(1)
							expect(m.butin(id, "donjon")).to.equal(1)
							m.appels.used(joueur, "choix", "nimporte")
							expect(m.data[id].storyFlags[def.choix.flag]).to.equal(nil)
							m.appels.used(joueur, "choix", prend)
							m.appels.used(joueur, "choix", autre)
							expect(m.data[id].storyFlags[def.choix.flag]).to.equal(prend)
							expect(m.butin(id, "donjon_choix")).to.equal(1)
						end
						if nombre > 1 then
							expect(m.compte("dungeonCleared", nombre)).to.equal(0)
						end
						m.avance(5)
						expect(m.compte("dungeonCleared")).to.equal(#joueurs)
					end
				)
			end
		end)
	end
end
