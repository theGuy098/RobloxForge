--!nocheck
-- Module « Ecrivain » : écrit dans la place le terrain exact de la carte (CarteRelief), en Edit, sous verrou.
-- Installé avec la carte dans ServerStorage._Outils_carte.Monde (tools/carte/empaqueter_monde.luau).
--
--   local E = require(game.ServerStorage._Outils_carte.Monde.Ecrivain:Clone())
--   return E.zone({ x0 = -5120, x1 = -1000, z0 = -6400, z1 = -3000, secondes = 100 })       -- une ville, par tranches
--   return E.couloir({ morceaux = "i,k0,k1;...", secondes = 100, debut = 1 })                -- le long d'une route
--   return E.effacer({ x0 = ..., x1 = ..., z0 = ..., z1 = ... })                             -- remet la zone à vide
-- Chaque appel rend « à suivre : debut = N » tant qu'il reste du travail. Bords arrondis à 4 studs. Refuse tout ce qui
-- touche au Val d'Aube. Rejouable : ce qui se trouvait là est remplacé. À faire AVANT de poser ou d'aplanir.
local Monde = script.Parent or game:GetService("ServerStorage")._Outils_carte.Monde
local CarteRelief = require(Monde.CarteRelief)
local CarteSols = require(Monde.CarteSols)
local Morceau = require(Monde.TerrainContinentMorceau)
local Reglages = Monde:GetAttribute("Epaisseur") or 18

local Terrain = workspace.Terrain
local VOXEL, COTE = 4, 128
local BAS, HAUT = -512, 3072 -- tranche effacée avant l'écriture (studs)
local VAL = { x0 = -4900, x1 = 1748, z0 = 1652, z1 = 9152 }

local Ecrivain = {}
local lecteur

local outils = {
	sols = CarteSols,
	matieres = setmetatable({}, {
		__index = function(_, nom)
			return Enum.Material[nom]
		end,
	}),
	air = Enum.Material.Air,
	voxel = VOXEL,
	epaisseur = Reglages,
	vides = {},
}

function Ecrivain.lecteur()
	lecteur = lecteur or CarteRelief.new(require(Monde.carte))
	return lecteur
end

local function vider(r)
	-- Par tranches de 512 studs : un seul bloc de 3 500 dépasse ce que Studio efface sans figer.
	for y = BAS, HAUT - 512, 512 do
		Terrain:FillBlock(
			CFrame.new((r.x0 + r.x1) / 2, y + 256, (r.z0 + r.z1) / 2),
			Vector3.new(r.x1 - r.x0, 512, r.z1 - r.z0),
			Enum.Material.Air
		)
	end
end

local function ecrire(r, propre)
	outils.lecteur = Ecrivain.lecteur()
	local chantier = Morceau.ouvrir(outils, r)
	while not Morceau.avancer(chantier) do
	end
	if not propre then
		vider(r)
	end
	local m = chantier.resultat
	Terrain:WriteVoxelChannels(
		Region3.new(
			Vector3.new(m.x0, m.y0, m.z0),
			Vector3.new(
				m.x0 + m.largeur * VOXEL,
				m.y0 + m.hauteur * VOXEL,
				m.z0 + m.profondeur * VOXEL
			)
		),
		VOXEL,
		{ SolidMaterial = m.matieres, SolidOccupancy = m.solides, LiquidOccupancy = m.liquides }
	)
	return m.largeur * m.hauteur * m.profondeur
end

local function derouler(rects, o, faire)
	local clock, cases = os.clock(), 0
	for index = o.debut or 1, #rects do
		local r = rects[index]
		assert(
			r.x1 <= VAL.x0 or r.x0 >= VAL.x1 or r.z1 <= VAL.z0 or r.z0 >= VAL.z1,
			"cette zone touche au Val d'Aube : refusé"
		)
		cases += faire(r) or 0
		task.wait()
		if os.clock() - clock > (o.secondes or 100) and index < #rects then
			return `à suivre : debut = {index + 1} sur {#rects} ({math.round(cases / 1e5) / 10} M cases)`
		end
	end
	return `fini : {#rects} morceaux, {math.round(os.clock() - clock)} s, {math.round(cases / 1e5) / 10} M cases`
end

local function decouper(o)
	local x0, x1 = math.round(o.x0 / VOXEL) * VOXEL, math.round(o.x1 / VOXEL) * VOXEL
	local z0, z1 = math.round(o.z0 / VOXEL) * VOXEL, math.round(o.z1 / VOXEL) * VOXEL
	local rects = {}
	for x = x0, x1 - 1, COTE do
		for z = z0, z1 - 1, COTE do
			table.insert(rects, { x0 = x, x1 = math.min(x + COTE, x1), z0 = z, z1 = math.min(z + COTE, z1) })
		end
	end
	return rects
end

function Ecrivain.zone(o)
	return derouler(decouper(o), o, function(r)
		return ecrire(r, o.propre)
	end)
end

function Ecrivain.effacer(o)
	return derouler(decouper(o), o, vider)
end

function Ecrivain.couloir(o)
	local rects = {}
	for i, k0, k1 in string.gmatch(o.morceaux, "([^,;]+),([^,;]+),([^,;]+)") do
		for k = tonumber(k0), tonumber(k1) do
			table.insert(rects, {
				x0 = tonumber(i) * COTE,
				x1 = (tonumber(i) + 1) * COTE,
				z0 = k * COTE,
				z1 = (k + 1) * COTE,
			})
		end
	end
	return derouler(rects, o, if o.effacer then vider else function(r)
		return ecrire(r, o.propre)
	end)
end

return Ecrivain
