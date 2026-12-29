-- Écrit en JSON les poses de la marque sur l'avant-bras et de la carte sortie du sac (GestureData.marque), pour trois
-- corpulences, avec la caméra calculée par PossessionCamera. Pour planche_marque.py.
-- Usage : lune run tools/apercus/exporter_marque <fichier.json>
-- Simulation hors de Roblox : corps en blocs, ni vêtements, ni textures, ni lumières du jeu.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local GestureTimeline = require("../../src/shared/logic/GestureTimeline")
local GestureData = require("../../src/shared/data/GestureData")
local Ik = require("../../src/shared/logic/combat/Ik")
local MarqueDessin = require("../../src/shared/logic/MarqueDessin")
local Palette = require("../../src/client/ui/Palette")
local PossessionCamera = require("../../src/shared/logic/PossessionCamera")
local Rig = require("../../src/shared/data/combat/Rig")
local Vec = require("../../src/shared/logic/combat/Vec")

-- Tailles des membres, comme dans dessiner.py.
local TAILLES = {
	UpperTorso = { 1.5, 1.55, 0.85 },
	LowerTorso = { 1.45, 0.72, 0.85 },
	Head = { 1.05, 1.15, 1.05 },
	UpperArm = { 0.5, 1.15, 0.55 },
	LowerArm = { 0.45, 1.05, 0.5 },
	Hand = { 0.4, 0.55, 0.45 },
	UpperLeg = { 0.72, 1.5, 0.75 },
	LowerLeg = { 0.62, 1.05, 0.68 },
	Foot = { 0.62, 0.5, 1.05 },
}

type Corps = { nom: string, tronc: { number }, membre: { number }, chapeau: boolean? }
local CORPS: { Corps } = {
	{ nom = "moyen", tronc = { 1, 1, 1 }, membre = { 1, 1, 1 } },
	{ nom = "fin", tronc = { 0.74, 1.04, 0.8 }, membre = { 0.7, 1.05, 0.75 } },
	{
		nom = "large, grand chapeau",
		tronc = { 1.32, 1, 1.18 },
		membre = { 1.75, 0.95, 1.65 },
		chapeau = true,
	},
}

local function v(p)
	return { p.x, p.y, p.z }
end
local function frame(f)
	return { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) }
end
local function court(nom: string): string
	return (string.gsub(string.gsub(nom, "Right", ""), "Left", ""))
end
local function facteur(corps: Corps, nom: string): { number }
	if nom == "Head" then
		return { 1, 1, 1 }
	end
	return if nom == "UpperTorso" or nom == "LowerTorso" then corps.tronc else corps.membre
end
local function mul(a: { number }, b: { number }): vector
	return vector.create(a[1] * b[1], a[2] * b[2], a[3] * b[3])
end

-- Cinématique directe sur un corps d'autres proportions : ce que fait Roblox avec les mêmes angles.
local function resoudre(corps: Corps, pose: any)
	local frames: any = { HumanoidRootPart = Ik.origin }
	for _, name in Rig.order do
		local j = Rig.joints[name]
		local parent = frames[j.parent]
		local values = pose[name]
		local r = Vec.mul(parent.rot, Vec.euler(values[1], values[2], values[3]))
		local a0 = if j.parent == "HumanoidRootPart"
			then mul(j.a0, { 1, 1, 1 })
			else mul(j.a0, facteur(corps, j.parent))
		if values[4] then
			a0 += vector.create(values[4], values[5], values[6])
		end
		frames[j.part] = {
			pos = parent.pos
				+ Vec.apply(parent.rot, a0)
				- Vec.apply(r, mul(j.a1, facteur(corps, j.part))),
			rot = r,
		}
	end
	return frames
end

-- Caméra du joueur pendant la marche : derrière, un peu au-dessus.
local JEU = { oeil = vector.create(1.6, 3.4, 9.5), vers = vector.create(0, 0.6, 0) }

local function image(corps: Corps, geste: any, objet: any, def: any, t: number, palier: number)
	local pose = AnimDef.sample(def, t) :: any
	local bones = resoudre(corps, pose)
	local shot: any = { t = t, bones = {}, tailles = {}, parts = {}, marque = {} }
	for name, f in bones do
		shot.bones[name] = frame(f)
		if name ~= "HumanoidRootPart" then
			shot.tailles[name] = v(mul(TAILLES[court(name)], facteur(corps, name)))
		end
	end
	for index, p in GestureTimeline.place(objet, bones, t) do
		local f: any = frame({ pos = p.pos, rot = p.rot })
		local piece = objet.parts[index]
		f.size, f.color, f.clear = v(p.size), Palette.object[p.color], p.clear
		f.glow, f.shape = piece.glow == true, piece.shape or "block"
		table.insert(shot.parts, f)
	end
	local bras = bones.LeftLowerArm
	local taille = mul(TAILLES.LowerArm, facteur(corps, "LeftLowerArm"))
	local allume = if geste.id == "menu" then math.clamp((t - 0.15) / 0.25, 0, 1) else 0
	for _, trait in MarqueDessin.pieces(palier, taille) do
		local f: any = frame({
			pos = bras.pos + Vec.apply(bras.rot, trait.pos),
			rot = Vec.mul(bras.rot, Vec.euler(0, 0, math.deg(trait.tourne))),
		})
		f.size = v(trait.taille)
		local k = MarqueDessin.eclat(trait.v, allume)
		local a, b = Palette.gold.core, Palette.object.markCore
		f.color = {}
		for i = 1, 3 do
			f.color[i] = a[i] * 0.62 + (b[i] - a[i] * 0.62) * k
		end
		table.insert(shot.marque, f)
	end

	local vue = geste.camera
	local cible = if vue.cible == "marque"
		then bras.pos
		else (bones.RightHand.pos + bones.LeftHand.pos) * 0.5
	local k = math.clamp((t - vue.debut) / (vue.fin - vue.debut), 0, 1)
	k = k * k * (3 - 2 * k)
	local a = math.clamp((t - vue.fin) / math.max(0.01, geste.duration - vue.fin), 0, 1)
	local oeil, regard = PossessionCamera.cadrer(
		bones.Head.pos,
		vector.create(0, 0, -1),
		vector.create(0, 1, 0),
		cible,
		1,
		vue,
		a
	)
	local jeu = vector.normalize(JEU.vers - JEU.oeil)
	local pos = JEU.oeil + (oeil - JEU.oeil) * k
	local dir = vector.normalize(jeu + (regard - jeu) * k)
	shot.oeil, shot.vers, shot.k = v(pos), v(pos + dir), k
	shot.tete = vector.magnitude(pos - bones.Head.pos)
	shot.marqueVue = vue.cible == "marque"
	shot.chapeau = corps.chapeau == true
	return shot
end

local sortie: any = { gestes = {}, paliers = {} }
for _, id in { "menu", "map" } do
	local geste = GestureData.marque.gestes[id]
	local objet = GestureData.marque.objets[geste.object :: string]
	local def, report =
		GestureTimeline.compile({ id = id, duration = geste.duration, keys = geste.keys })
	print(id, "main", report.hand, "pied", report.foot)
	local instants = if id == "menu"
		then { 0, 0.07, 0.15, 0.24, 0.32, 0.42, 0.55 }
		else { 0, 0.1, 0.26, 0.36, 0.44, 0.52, 0.64, 0.76, 0.9 }
	for index, corps in CORPS do
		local shots = {}
		for _, t in instants do
			table.insert(shots, image(corps, geste, objet, def, t, ({ 3, 1, 6 })[index]))
		end
		table.insert(
			sortie.gestes,
			{ id = id, corps = corps.nom, shots = shots, reveal = geste.reveal }
		)
	end
	if id == "menu" then
		for palier = 1, 6 do
			local shot = image(CORPS[1], geste, objet, def, geste.duration, palier)
			shot.niveau = MarqueDessin.NIVEAUX[palier]
			table.insert(sortie.paliers, shot)
		end
	end
end
fs.writeFile(process.args[1], serde.encode("json", sortie))
