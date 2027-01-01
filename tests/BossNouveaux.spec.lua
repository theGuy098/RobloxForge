--!nocheck
-- Boss de data/boss : fiches valides, attaques esquivables, et combats simulés par le vrai moteur (DungeonBoss)
-- pour un joueur seul moyen et un groupe de trois. Les dégâts sont des parts des PV maximum et les PV du boss des
-- secondes de coups : le résultat vaut pour un joueur au niveau du boss.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DungeonBoss = Loader.load("logic", "DungeonBoss")
local BossPhases = Loader.load("logic", "BossPhases")
local Telegraph = Loader.load("logic", "Telegraph")
local Catalogue = if game == nil
	then require("../src/shared/data/boss/Catalogue")
	else require(game:GetService("ReplicatedStorage").Shared.data.boss.Catalogue :: any)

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
								table.insert(bot.moves, { at = avant, x = point.x, z = point.z })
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

	while not bilan.victoire and now - debut < 600 do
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

local function serie(def, joueurs, skill, n)
	local gagnes, recu, morts, durees = 0, 0, 0, {}
	for essai = 1, n do
		local bilan = combat(def, joueurs, skill, essai * 7919 + joueurs)
		recu += bilan.recu / joueurs
		morts += bilan.morts
		if bilan.victoire then
			gagnes += 1
			table.insert(durees, bilan.secondes)
		end
	end
	table.sort(durees)
	return {
		victoires = gagnes / n,
		recu = recu / n,
		morts = morts / n,
		min = durees[1] or 0,
		mediane = durees[math.ceil(#durees / 2)] or 0,
		max = durees[#durees] or 0,
	}
end

-- Les zones d'une attaque, boss en (0,0) tourné vers +z, joueur visé à 20 studs devant lui.
local function plan(def, skill)
	local fight = DungeonBoss.new(def, { players = 1, health = 100, damage = 1, x = 0, z = 0 }, 0)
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

return function()
	describe("Les boss sans combat jusqu'ici", function()
		it("restent fermés tant que le drapeau est éteint", function()
			for _, def in Catalogue.liste do
				expect(Catalogue.pour(def.id, nil)).to.equal(nil)
				expect(Catalogue.pour(def.id, {})).to.equal(nil)
				expect(Catalogue.pour(def.id, { bossPhasesNouveaux = false })).to.equal(nil)
				expect(Catalogue.pour(def.id, { bossPhasesNouveaux = true })).to.equal(def)
			end
		end)

		it("ont des fiches valides, annoncées et traduites", function()
			expect(#Catalogue.liste).to.equal(12)
			for _, def in Catalogue.liste do
				local problemes = BossPhases.problems({ id = def.id, phases = def.phases :: any })
				expect(table.concat(problemes, ", ")).to.equal("")
				expect(#def.phases >= 2 and #def.phases <= 4).to.equal(true)
				local jouees = {}
				for index, phase in def.phases do
					expect(def.rest[index]).to.be.ok()
					expect(def.textes.fr[phase.announce]).to.be.ok()
					expect(def.textes.en[phase.announce]).to.be.ok()
					for _, id in phase.attacks do
						assert(def.skills[id], def.id .. " : attaque inconnue " .. id)
						jouees[id] = true
					end
				end
				for id, skill in def.skills do
					assert(jouees[id], def.id .. " : attaque jamais jouée " .. id)
					expect(def.textes.fr[skill.name]).to.be.ok()
					expect(def.textes.en[skill.name]).to.be.ok()
					expect(skill.windup >= 1.2).to.equal(true)
					expect(skill.damage <= 0.25).to.equal(true)
					for _, forme in skill.shapes do
						expect(#Telegraph.shapeProblems(forme)).to.equal(0)
					end
				end
			end
		end)

		it("ne demandent que des gestes que leur corps sait jouer", function()
			if game ~= nil then
				return
			end
			local dossier = "../src/shared/logic/monstres/poses/attaques/"
			local familles = {
				Bipede = (require :: any)(dossier .. "Bipede"),
				Volant = (require :: any)(dossier .. "Volant"),
				Flottant = (require :: any)(dossier .. "Flottant"),
			}
			local rigs = (require :: any)("../src/shared/data/monstres/rigs_fiches")
			for _, def in Catalogue.liste do
				local rig = def.species and rigs[def.species]
				local morphotype = if rig then rig.morphotype else "Bipede"
				local famille = familles[morphotype] or familles.Bipede
				for id, skill in def.skills do
					assert(famille[skill.gesture], `{def.id} {id} : geste {skill.gesture} inconnu`)
				end
			end
		end)

		it("laissent toujours le temps d'esquiver et ne tuent pas d'un coup", function()
			for _, def in Catalogue.liste do
				for id, skill in def.skills do
					local liste = plan(def, skill)
					-- De partout où l'on peut se tenir, chaque vague a un refuge à portée de marche.
					for x = -30, 30, 5 do
						for z = -20, 45, 5 do
							local ici, avant, total = { x = x, z = z }, REACTION, 0
							for _, vague in liste do
								local point = refuge(ici, vague.zones, WALK * (vague.at - avant))
								assert(point, `{def.id} {id} : pas d'issue depuis ({x}, {z})`)
								ici, avant = point, vague.at + STEP
								-- Qui ne bouge pas : ce que la vague retire au pire (groupe de dix, colère).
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

		it("durent de 2 à 5 minutes, se gagnent, et ne sont jamais donnés", function()
			print(
				"    boss | seul : victoires, médiane, min-max, PV reçus | trois : idem | immobile"
			)
			for _, def in Catalogue.liste do
				local seul = serie(def, 1, MOYEN, 60)
				local trois = serie(def, 3, MOYEN, 40)
				local immobile = serie(def, 1, { dodge = 0, parry = 0 }, 10)
				print(
					string.format(
						"    %-24s | %3d %% %3d s (%d-%d) %.1f | %3d %% %3d s (%d-%d) %.1f, morts %.1f | %d %%",
						def.id,
						seul.victoires * 100,
						seul.mediane,
						seul.min,
						seul.max,
						seul.recu,
						trois.victoires * 100,
						trois.mediane,
						trois.min,
						trois.max,
						trois.recu,
						trois.morts,
						immobile.victoires * 100
					)
				)
				for _, resultat in { seul, trois } do
					assert(resultat.victoires >= 0.85, def.id .. " : trop dur")
					assert(
						resultat.mediane >= 120 and resultat.mediane <= 300,
						def.id .. " : durée"
					)
					assert(
						resultat.min >= 110 and resultat.max <= 330,
						def.id .. " : durée extrême"
					)
					assert(resultat.recu >= 0.6, def.id .. " : gratuit")
				end
				assert(immobile.victoires <= 0.1, def.id .. " : se gagne sans esquiver")
			end
		end)
	end)
end
