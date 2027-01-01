--!nocheck
-- Repaires : un joueur à l'épée de départ, à niveau égal, contre 1, 2 et 4 bêtes, avec les vraies attaques
-- (logic/monstres/Attaques) et la meute retenue (logic/combat/CombatsVal). Sans et avec `combatsVal`.
-- Simplifications : tout le monde à portée, une seule bête frappée à la fois (le cône de l'épée en toucherait
-- plusieurs), 60 % de coups portés, ni garde ni armure. `lune run simulations/combat_val_meute`
local Loader = require("../tests/support/Loader")
local Stats = Loader.load("logic", "Stats")
local Attaques = Loader.load("logic", "monstres/Attaques")
local CombatsVal = Loader.load("logic", "combat/CombatsVal")
local MonsterAI = Loader.load("logic", "MonsterAI")
local Progression = Loader.load("logic", "Progression")
local Equilibrage = Loader.load("data", "monstres/equilibrage")
local Catalogue = Loader.load("data", "monstres/catalogue")
local ProgressionData = Loader.load("data", "ProgressionData")
local MonsterAIData = Loader.load("data", "MonsterAIData")
local CombatConfig = Loader.load("data", "CombatConfig")
local Balance = Loader.load("data", "combat/Balance")
local Bestiary = Loader.load("data", "Bestiary")
local Data = Loader.load("data", "ReperesMonstresData")

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local progression = Progression.new(ProgressionData.xp)
local ai = MonsterAI.new(MonsterAIData)
local attaques = Attaques.new(Equilibrage)
local reglage = Equilibrage.combatsVal

local species = {}
for _, zone in Bestiary.zones do
	for _, s in zone.species do
		species[s.id] = s
	end
end

local COUP = CombatConfig.autoAttack.epees.cooldown
local CRIT = 1 + Balance.critical.chance * (Balance.critical.multiplier - 1)
local DT = 0.05

-- Rend : durée (s), part de vie perdue, instant de la mort (nil si le joueur survit).
local function fight(level, id, count, on, dodges)
	local s = species[id]
	local reference =
		stats.statValue(level, math.floor(stats.totalPoints(level) / #ProgressionData.stats.names))
	local factor = if on then CombatsVal.facteurVie(s.healthFactor, reglage) else s.healthFactor
	local def = Catalogue[id]
	local profil = attaques.profil(def, 4, def.taille or 4)
	local beasts = {}
	for i = 1, count do
		local etat = attaques.nouvelEtat()
		attaques.engager(etat, 0)
		beasts[i] = {
			etat = etat,
			health = reference
				* CombatConfig.killSecondsTarget
				/ CombatConfig.attackCooldown
				* factor,
		}
	end
	local meute = CombatsVal.nouvelleMeute()
	local fraction = ai.damageFraction(level, level, s.damageFactor, false)
	local now, nextHit, credit, lost, death, focus = 0, COUP, 0, 0, nil, 1
	while focus <= count and now < 120 do
		now += DT
		if now >= nextHit then
			nextHit += COUP
			credit += 0.6
			if credit >= 1 then
				credit -= 1
				local beast = beasts[focus]
				attaques.interrompre(beast.etat, "coup", now)
				beast.health -= reference * CRIT
				if beast.health <= 0 then
					CombatsVal.rendre(meute, beast)
					focus += 1
				end
			end
		end
		for i = focus, count do
			local beast = beasts[i]
			local genre = beast.etat.attaque and beast.etat.attaque.genre
			if genre then
				for _ in attaques.avancer(beast.etat, now) do
					if genre == "m1" then
						lost += fraction * profil.m1.degats
					elseif not dodges then
						lost += fraction * profil[genre].degats
					end
				end
			else
				local choice = attaques.choisir(
					beast.etat,
					profil,
					{ etourdi = false, gele = false, ralenti = false },
					profil.largeur / 2 + 3,
					now
				)
				if
					choice
					and (
						not on
						or CombatsVal.demander(
							meute,
							1,
							beast,
							now,
							reglage.attaquants,
							reglage.garde
						)
					)
				then
					attaques.lancer(beast.etat, profil, choice, now, 1)
				end
			end
		end
		if lost >= 1 and not death then
			death = now
		end
	end
	return now, lost, death
end

local function show(level, id, count, on, dodges)
	local time, lost, death = fight(level, id, count, on, dodges)
	return string.format(
		"%4.1f s %3.0f %%%s",
		time,
		lost * 100,
		if death then string.format(" (mort à %.0f s)", death) else ""
	)
end

print("durée et vie perdue (tout tuer) ; avant -> combatsVal")
for _, id in Data.regions.val_d_aube.especes do
	for _, level in { 1, 5, 10, 15, 20 } do
		for _, count in { 1, 2, 4 } do
			print(
				string.format(
					"%-20s niv %2d x%d | subit tout : %s -> %s | esquive charges et cônes : %s",
					id,
					level,
					count,
					show(level, id, count, false, false),
					show(level, id, count, true, false),
					show(level, id, count, true, true)
				)
			)
		end
	end
end

-- Expérience par minute de chasse, avec `between` secondes de trajet entre deux bêtes.
print("\nniveau | trajet (s) | XP/min avant -> après | écart")
for _, level in { 1, 5, 10, 15, 20 } do
	for _, between in { 2, 4, 8 } do
		local before, after, n = 0, 0, 0
		for _, id in Data.regions.val_d_aube.especes do
			local xp = progression.monsterXp(level, level)
			before += xp * 60 / (fight(level, id, 1, false, true) + between)
			after += math.floor(xp * reglage.experience + 0.5) * 60 / (fight(
				level,
				id,
				1,
				true,
				true
			) + between)
			n += 1
		end
		print(
			string.format(
				"%2d | %d | %.0f -> %.0f | %+.0f %%",
				level,
				between,
				before / n,
				after / n,
				(after / before - 1) * 100
			)
		)
	end
end
