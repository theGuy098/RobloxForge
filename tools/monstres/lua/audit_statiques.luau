-- audit_statiques.luau : que voit-on bouger sur un modèle STATIQUE (sans articulations) ?
-- ModelAnimator ne lit alors que pose.Racine puis pose.Corps (ou Bassin) : un décalage + une rotation du bloc entier.
-- Pour chaque morphotype et chaque animation, amplitude maximale sur 3 s (y en fraction de hauteur, rotations en degrés).
-- Lancer : lune run tools/monstres/lua/audit_statiques tools (depuis la racine du dépôt)
local Poses = require("../../../src/shared/logic/monstres/Poses")
local Catalogue = require("../../../src/shared/data/monstres/catalogue")

local ANIMS = { "repos", "marche", "course", "reaction", "etourdi", "mort", "m1", "charge" }
local par: { [string]: { [string]: any } } = {}
local exemple: { [string]: string } = {}
for id, def in Catalogue :: any do
	local m = def.morphotype
	if exemple[m] == nil then
		exemple[m] = id
		par[m] = {}
		local params = Poses.params(m, def.animParams, 0)
		for _, anim in ANIMS do
			local ay, ax, az, ar = 0, 0, 0, 0
			for i = 0, 120 do
				local pose = Poses.compute(m, anim, i * 0.025, params)
				local r, c = pose.Racine, pose.Corps or pose.Bassin
				for _, t in { r, c } do
					if t then
						ay = math.max(ay, math.abs(t.y or 0))
						ax = math.max(ax, math.abs(t.x or 0) + math.abs(t.z or 0))
						az = math.max(az, math.abs(t.rz or 0))
						ar = math.max(ar, math.abs(t.rx or 0))
					end
				end
			end
			par[m][anim] =
				string.format("y%.3f xz%.3f rx%2.0f rz%2.0f", ay, ax, math.deg(ar), math.deg(az))
		end
	end
end
for m, anims in par do
	print(m, "(" .. exemple[m] .. ")")
	for _, anim in ANIMS do
		print("   ", anim, anims[anim])
	end
end
