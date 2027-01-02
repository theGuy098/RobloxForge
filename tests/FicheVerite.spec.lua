--!nocheck
-- La fiche du personnage dit la vérité : chaque chiffre est comparé à ce que les VRAIS services appliquent
-- (ProgressionService, CombatService) sur le faux serveur. Lune seulement.
local Faux = game == nil and (require :: any)("./support/FauxServeur") or nil
local function shared(path)
	return (require :: any)("../src/shared/" .. path)
end

return function()
	if game ~= nil then
		return
	end
	local CharacterSheet = shared("logic/CharacterSheet")
	local ItemCompare = shared("logic/ItemCompare")
	local Stats = shared("logic/Stats")
	local Classes = shared("logic/Classes")
	local Destiny = shared("logic/Destiny")
	local ClassData = shared("data/ClassData")
	local CombatConfig = shared("data/CombatConfig")
	local DestinyData = shared("data/DestinyData")
	local ProgressionData = shared("data/ProgressionData")
	local ServerConfig = shared("data/ServerConfig")
	local WeaponCatalog = shared("data/WeaponCatalog")
	local ArmorData = shared("data/ArmorData")

	local stats =
		Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
	local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
	local destiny = Destiny.new(DestinyData)

	local epee
	for _, weapon in WeaponCatalog.weapons do
		if weapon.category == "epees" and weapon.itemLevel == 7 then
			epee = weapon
			break
		end
	end

	local ATTRIBUTS = {
		RepasForce = 0.08,
		RepasEndurance = 0.05,
		ArbreDegats = 0.04,
		ArbreEndurance = 0.06,
		ArbreSubis = 0.03,
	}

	-- Le serveur et la fiche sur le même profil.
	local function mesure(objets, attributs)
		local monde =
			Faux.monde({ doubles = { ProgressionService = false, CombatService = false } })
		local data = Faux.profil(30)
		data.classId = "epeiste"
		data.stats.Force = 12
		data.destiny = {}
		for _, track in DestinyData.tracks do
			data.destiny[track.id] = 100000
		end
		data.equipment = data.equipment or {}
		local equipment = { weapon = nil, armor = {} }
		for slot, item in objets do
			data.items[slot] = item
			local descriptor = table.clone(item)
			descriptor.id = item.defId
			descriptor.kind = if slot == "arme" then "weapon" else "armor"
			if slot == "arme" then
				data.equippedWeaponId = slot
				equipment.weapon = descriptor
			else
				data.equipment[slot] = slot
				equipment.armor[slot] = descriptor
			end
		end
		local joueur = monde.joueur(1, data)
		for name, value in attributs do
			joueur:SetAttribute(name, value)
		end
		local Progression = monde.service("ProgressionService")
		local Combat = monde.service("CombatService")
		local branches, general = {}, {}
		for _, track in DestinyData.tracks do
			branches[track.id] = { level = (destiny.levelOf(data.destiny[track.id])) }
		end
		for _, kind in DestinyData.bonusKinds do
			general[kind] = destiny.bonus(data.destiny, kind)
		end
		local weapon = equipment.weapon
		local sections = CharacterSheet.build(
			{
				level = data.level,
				classId = data.classId,
				stats = data.stats,
			},
			equipment,
			{
				stats = stats,
				classes = classes,
				destin = general,
				branches = branches,
				attributs = attributs,
				referenceHp = CharacterSheet.healthPool(stats, data.level),
				cooldown = if weapon then CombatConfig.autoAttack.epees.cooldown else nil,
				criticalChance = CombatConfig.criticalChance,
				criticalMultiplier = CombatConfig.criticalMultiplier,
			}
		)
		local lines = {}
		for _, section in sections do
			for _, line in section.lines do
				lines[line.label] = line.value
			end
		end
		return lines, joueur, Progression, Combat, monde
	end

	local function arme(extra)
		local item = { defId = epee.id, itemLevel = 30, rarity = "rare" }
		for key, value in extra or {} do
			item[key] = value
		end
		return item
	end

	local function tenue(extra)
		local objets = {}
		for _, slot in ArmorData.slots do
			local item = {
				defId = "armure_cuir_" .. slot .. "_01",
				itemLevel = 30,
				rarity = "epique",
			}
			for key, value in extra or {} do
				item[key] = value
			end
			objets[slot] = item
		end
		return objets
	end

	local CAS = {
		{ nom = "arme neuve", objets = { arme = arme() }, attributs = {} },
		{
			nom = "arme forgée, signée, de qualité et usée",
			objets = {
				arme = arme({ upgrade = 6, quality = 90, smithName = "Kaïn", durability = 20 }),
			},
			attributs = ATTRIBUTS,
		},
		{
			nom = "arme brisée et tenue forgée usée",
			objets = (function()
				local objets =
					tenue({ upgrade = 4, quality = 10, smithName = "Kaïn", durability = 55 })
				objets.arme = arme({ durability = 0 })
				return objets
			end)(),
			attributs = ATTRIBUTS,
		},
	}

	describe("la fiche face au serveur", function()
		for _, cas in CAS do
			it("dégâts, " .. cas.nom, function()
				local lines, joueur, Progression = mesure(cas.objets, cas.attributs)
				local coup = Progression.damageOf(joueur)
					* (1 + Progression.destinyBonus(joueur, "degats", "epees"))
					* Progression.weaponFactor(joueur)
				expect(lines["Dégâts de base"]).to.equal(ItemCompare.formatNumber(coup, 1))
				local dps = coup
					* (1 + CombatConfig.criticalChance * (CombatConfig.criticalMultiplier - 1))
					/ CombatConfig.autoAttack.epees.cooldown
				expect(lines["DPS théorique"]).to.equal(ItemCompare.formatNumber(dps, 1))
			end)

			it("défense et vie, " .. cas.nom, function()
				local lines, joueur, _, Combat, monde = mesure(cas.objets, cas.attributs)
				expect(lines["Protection de l'armure"]).to.equal(
					ItemCompare.formatNumber(Combat.armorOf(joueur) * 100) .. " %"
				)
				if cas.objets.casque then
					expect(Combat.armorOf(joueur) > 0).to.equal(true)
				end
				local pool = Combat.healthPool(joueur)
				expect(lines["Vie de référence"]).to.equal(ItemCompare.formatNumber(pool, 0))
				-- Un vrai coup du serveur : la part de vie perdue donne le multiplicateur appliqué.
				local personnage = monde.personnage(joueur, 0, 0, 0)
				local humanoid = personnage:FindFirstChildOfClass("Humanoid")
				humanoid.Health = 100
				local perdu = Combat.hitPlayer(joueur, humanoid, 0.1)
				local multiplicateur = perdu / (0.1 * 100)
				expect(lines["Multiplicateur de dégâts reçus"]).to.equal(
					"x" .. ItemCompare.formatNumber(multiplicateur, 2)
				)
				expect(lines["Vie effective"]).to.equal(
					ItemCompare.formatNumber(pool / multiplicateur, 0)
				)
			end)
		end

		it("sans le drapeau forgeGestes, la lame ne change rien", function()
			expect(ServerConfig.features.forgeGestes).to.equal(false)
			local lame = { points = { durete = 9, tranchant = 9 } }
			local avec = mesure({ arme = arme({ lame = lame }) }, {})
			local sans = mesure({ arme = arme() }, {})
			expect(avec["Dégâts de base"]).to.equal(sans["Dégâts de base"])
		end)
	end)
end
