--!nocheck
-- Calcule les images clés des gestes de compétence et les écrit en JSON pour planche_competences.py.
-- lune run tools/lune/planche_competences <sortie.json> [classe,classe] [categorie imposee]
local fs = require("@lune/fs")
local net = require("@lune/serde")
local process = require("@lune/process")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local Categories = require("../../src/shared/data/combat/Categories")
local ClassData = require("../../src/shared/data/ClassData")
local Gestes = require("../../src/shared/logic/combat/GestesCompetences")
local Ik = require("../../src/shared/logic/combat/Ik")
local SkillData = require("../../src/shared/data/SkillData")

local armes = {}
for _, classe in ClassData.classes do
	armes[classe.id] = classe.weaponCategory
end
local voulues = {}
for nom in string.gmatch(process.args[2] or "", "[^,]+") do
	table.insert(voulues, nom)
end

local function v(p)
	return { p.x, p.y, p.z }
end

local sortie = {}
for _, classe in voulues do
	local categorie = process.args[3] or armes[classe] or "epees"
	local moveset = Categories.get(categorie).moveset
	for _, skill in SkillData.classes[classe] do
		local windup = math.clamp(skill.animation.windup, 0.12, 0.4)
		local anim = Gestes.build(skill.id, categorie, windup)
		local images = {}
		local cles = anim.keyposes
		local elan, impact, suite
		for i, cle in cles do
			if math.abs(cle.t - windup) < 0.002 then
				elan, impact, suite = cles[2].t, cle.t, cles[i + 1].t
			end
		end
		for _, t in
			{
				0,
				elan,
				(elan * 0.4 + impact * 0.6),
				impact,
				suite,
				suite + (anim.duration - suite) * 0.6,
			}
		do
			local pieces = {}
			for nom, f in Ik.solve(AnimDef.sample(anim, t)) do
				pieces[nom] = { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) }
			end
			table.insert(images, { t = t, pieces = pieces })
		end
		table.insert(sortie, {
			id = skill.id,
			nom = skill.name,
			cote = moveset.weaponSide,
			longueur = moveset.weaponLength,
			famille = moveset.family,
			images = images,
		})
	end
end
fs.writeFile(process.args[1], net.encode("json", sortie))
