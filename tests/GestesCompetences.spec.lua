--!nocheck
-- Un geste par compétence de classe : impact à l'instant annoncé, retour en garde, corps respecté,
-- et aucune compétence qui ressemble à une autre.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AnimDef = Loader.load("logic", "combat/AnimDef")
local Categories = Loader.load("data", "combat/Categories")
local ClassData = Loader.load("data", "ClassData")
local Gestes = Loader.load("logic", "combat/GestesCompetences")
local Ik = Loader.load("logic", "combat/Ik")
local Moveset = Loader.load("logic", "combat/Moveset")
local Poses = Loader.load("data", "combat/PosesCompetences")
local Rig = Loader.load("data", "combat/Rig")
local SkillData = Loader.load("data", "SkillData")
local Vec = Loader.load("logic", "combat/Vec")
local VfxRules = Loader.load("logic", "VfxRules")

local armeDe = {}
for _, classe in ClassData.classes do
	armeDe[classe.id] = classe.weaponCategory
end

local function chaque(visite)
	for classe, liste in SkillData.classes do
		for _, skill in liste do
			local impact = VfxRules.timing(skill.animation.windup)
			visite(skill, classe, armeDe[classe] or "epees", impact)
		end
	end
end

local function refuser(liste)
	if #liste > 0 then
		error(
			#liste .. " problèmes :\n  " .. table.concat(liste, "\n  ", 1, math.min(#liste, 30)),
			0
		)
	end
end

local DEMI = { Head = { 0.6, 0.6, 0.6 }, UpperTorso = { 1, 0.8, 0.5 } }

-- Enfoncement de l'arme dans la tête ou le buste, et point le plus bas de sa pointe et des pieds.
local function mesures(anim, moveset)
	local dedans, quand, pointe, pied, tete, bas = 0, 0, 9, 9, 9, 0
	for i = 0, math.ceil(anim.duration * 45) do
		local t = math.min(i / 45, anim.duration)
		local f = Ik.solve(AnimDef.sample(anim, t))
		local main = f[moveset.weaponSide .. "Hand"]
		local axe = Vec.apply(main.rot, vector.create(0, 0, -1))
		for k = 0, 10 do
			local p = main.pos + axe * (0.6 + (moveset.weaponLength - 0.6) * k / 10)
			for nom, demi in DEMI do
				local l = Vec.invApply(f[nom].rot, p - f[nom].pos)
				local d = math.min(
					demi[1] - math.abs(l.x),
					demi[2] - math.abs(l.y),
					demi[3] - math.abs(l.z)
				)
				if d > dedans then
					dedans, quand = d, t
				end
			end
		end
		local bout = main.pos.y + axe.y * moveset.weaponLength - Rig.floorY
		if bout < pointe then
			pointe, bas = bout, t
		end
		tete = math.min(tete, f.Head.pos.y - 0.6 - Rig.floorY)
		for _, cote in { "Right", "Left" } do
			local a = Rig.joints[cote .. "Ankle"].a0
			local jambe = f[cote .. "LowerLeg"]
			local cheville = jambe.pos + Vec.apply(jambe.rot, vector.create(a[1], a[2], a[3]))
			pied = math.min(pied, cheville.y - Rig.floorY - Rig.ankleHeight)
		end
	end
	return dedans, quand, pointe, pied, tete, bas
end

-- Silhouette à un instant : position des pièces mobiles et du bout de l'arme.
local PIECES = { "Head", "UpperTorso", "RightHand", "LeftHand", "RightLowerLeg", "LeftLowerLeg" }
local function silhouette(anim, t, moveset)
	local f = Ik.solve(AnimDef.sample(anim, t))
	local points = {}
	for i, nom in PIECES do
		points[i] = f[nom].pos
	end
	local main = f[moveset.weaponSide .. "Hand"]
	table.insert(
		points,
		main.pos + Vec.apply(main.rot, vector.create(0, 0, -1)) * moveset.weaponLength
	)
	return points
end
local function ecart(a, b)
	local pire = 0
	for i, p in a do
		pire = math.max(pire, vector.magnitude(p - b[i]))
	end
	return pire
end

return function()
	describe("gestes des compétences de classe", function()
		it("donne un geste à chaque compétence, sans pose de repli ni geste orphelin", function()
			local mauvais, connus = {}, {}
			chaque(function(skill, classe)
				connus[skill.id] = true
				if not Gestes.existe(skill.id) then
					table.insert(mauvais, skill.id .. " : aucun geste")
				end
				if not Poses.allures[classe] then
					table.insert(mauvais, classe .. " : aucune allure")
				end
			end)
			for id in Poses.gestes do
				if not connus[id] then
					table.insert(mauvais, id .. " : compétence inconnue")
				end
			end
			refuser(mauvais)
			expect(Gestes.build("inconnue.rien", "epees", 0.2)).to.equal(nil)
		end)

		it("frappe à l'instant annoncé, après un élan, et rend la garde", function()
			local mauvais = {}
			chaque(function(skill, _, arme, impact)
				local anim = Gestes.build(skill.id, arme, impact)
				for _, message in AnimDef.validate(anim) do
					table.insert(mauvais, message)
				end
				local coups = AnimDef.markerTimes(anim, "Hit")
				if #coups ~= 1 or math.abs(coups[1] - impact) > 0.001 then
					table.insert(mauvais, skill.id .. " : impact décalé")
				end
				if anim.keyposes[2].t >= impact - 0.03 then
					table.insert(mauvais, skill.id .. " : pas d'élan")
				end
				if anim.duration > 1.2 or anim.duration < impact + 0.3 then
					table.insert(mauvais, skill.id .. " : durée " .. anim.duration)
				end
				-- Au retour, le corps ne se dévisse pas : plus de demi-tour après le dernier appui.
				local avant = anim.keyposes[#anim.keyposes - 1].joints.Root.rot[2]
				local apres = anim.keyposes[#anim.keyposes].joints.Root.rot[2]
				if math.abs(apres - avant) > 90 then
					table.insert(mauvais, skill.id .. " : se dévisse au retour")
				end
				local garde = Moveset.get(arme).common.idle.keyposes[1].joints
				for _, cle in { anim.keyposes[1], anim.keyposes[#anim.keyposes] } do
					for nom, joint in cle.joints do
						local a = Vec.euler(joint.rot[1], joint.rot[2], joint.rot[3])
						local r = garde[nom].rot
						local angle = Vec.angle(Vec.relative(a, Vec.euler(r[1], r[2], r[3])))
						if angle > 1 then
							table.insert(mauvais, skill.id .. " : garde non rendue, " .. nom)
						end
					end
				end
			end)
			refuser(mauvais)
		end)

		it("respecte les articulations, le corps et le sol avec l'arme de la classe", function()
			local mauvais = {}
			local function limite(valeur, max, texte)
				if valeur > max then
					table.insert(mauvais, string.format("%s : %.2f", texte, valeur))
				end
			end
			chaque(function(skill, _, arme, impact)
				local anim = Gestes.build(skill.id, arme, impact)
				local rapport = Gestes.reports[string.format("%s|%s|%.3f", skill.id, arme, impact)]
				limite(rapport.handError, 0.45, skill.id .. " main hors de portée")
				limite(rapport.offError, 0.55, skill.id .. " autre main hors de portée")
				limite(rapport.footError, 0.25, skill.id .. " pied hors de portée")
				for _, cle in anim.keyposes do
					for _, cote in { "Right", "Left" } do
						local genou = cle.joints[cote .. "Knee"].rot[1]
						local coude = cle.joints[cote .. "Elbow"].rot[1]
						if genou > 0 or genou < -151 or coude < 0 or coude > 149 then
							table.insert(mauvais, skill.id .. " : articulation retournée")
						end
					end
				end
				local dedans, quand, pointe, pied, tete, bas =
					mesures(anim, Categories.get(arme).moveset)
				limite(
					dedans,
					0.3,
					string.format("%s arme dans le corps à %.2f s", skill.id, quand)
				)
				limite(-pointe, 0.4, string.format("%s arme sous le sol à %.2f s", skill.id, bas))
				limite(-pied, 0.3, skill.id .. " pied sous le sol")
				limite(1.5 - tete, 0, skill.id .. " tête trop basse")
			end)
			refuser(mauvais)
		end)

		it("ne donne jamais la même silhouette à deux compétences", function()
			local vues, mauvais = {}, {}
			chaque(function(skill, classe, _, impact)
				-- Même arme pour toutes : seul le geste compte.
				local anim = Gestes.build(skill.id, "epees", impact)
				local moveset = Categories.get("epees").moveset
				local elan = silhouette(anim, anim.keyposes[2].t, moveset)
				local frappe = silhouette(anim, impact, moveset)
				for id, autre in vues do
					local d = math.max(ecart(elan, autre.elan), ecart(frappe, autre.frappe))
					local minimum = if autre.classe == classe then 1 else 0.6
					if d < minimum then
						table.insert(mauvais, string.format("%s = %s (%.2f)", skill.id, id, d))
					end
				end
				vues[skill.id] = { elan = elan, frappe = frappe, classe = classe }
			end)
			refuser(mauvais)
		end)

		it("marche avec les douze armes (compétences des niveaux 1 à 20)", function()
			local mauvais = {}
			local corpsVus = {}
			for _, arme in Categories.order do
				-- Les quatre bâtons tiennent le même corps : un seul calcul suffit tant que c'est vrai.
				local corps = Categories.get(arme).moveset
				if corpsVus[corps] then
					continue
				end
				corpsVus[corps] = true
				chaque(function(skill, classe, _, impact)
					local commune = false
					for _, def in ClassData.classes do
						commune = commune or (def.id == classe and def.rarity == "commune")
					end
					if not commune or skill.level > 20 then
						return
					end
					local moveset = Categories.get(arme).moveset
					local anim = Gestes.build(skill.id, arme, impact)
					local dedans, quand, pointe, pied, _, bas = mesures(anim, moveset)
					if dedans > 0.3 or pointe < -0.4 or pied < -0.3 then
						table.insert(
							mauvais,
							string.format(
								"%s avec %s : corps %.2f à %.2f s, pointe %.2f à %.2f s, pied %.2f",
								skill.id,
								arme,
								dedans,
								quand,
								pointe,
								bas,
								pied
							)
						)
					end
				end)
			end
			refuser(mauvais)
		end)
	end)
end
