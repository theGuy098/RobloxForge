--!nocheck
-- 20_camps_supplementaires.luau : pose des camps de monstres supplémentaires dans Workspace.World.Camps, au même
-- format d'attributs que 03_vegetation.lua (CAMPS) : Part invisible nommé NameKey, attributs Level, Count, Radius,
-- NameKey. Attributs en plus : Species (id du bestiaire), Boss (camp d'un boss), Supplementaire = true.
-- Les camps existants (gélatin, crabe, loup) ne sont jamais touchés ; les camps posés par ce script le sont
-- (Supplementaire = true) : le relancer ne crée pas de doublon.
--
-- MODE = "carte"  : ne modifie rien, renvoie la carte des positions choisies (valeur par défaut).
-- MODE = "poser"  : pose les camps.
-- Données : ReplicatedStorage.Shared.data.monstres.camps_supplementaires (src/shared/data/monstres/).
--
-- Règles de choix d'une position, pour chaque camp dans l'ordre des données (niveaux croissants) :
--  * à la distance visée d'Anse-aux-Mouettes, à 80 studs près ; les niveaux croissent donc quand on s'éloigne ;
--  * à plus de MARGE studs (bord à bord) des villes, des routes, des camps existants, des camps déjà choisis,
--    et à ENTRE_CAMPS centre à centre des camps déjà choisis ;
--  * sol plat sur tout le camp : écart de hauteur <= PENTE_HAUTEUR_MAX sur 9 points, normales Y >= PENTE_NORMALE_MIN ;
--  * hors de l'eau : ni Water au sol, ni altitude < ALTITUDE_MIN (plage), ni rivière à moins de MARGE + RIVIERE_LARGEUR,
--    ni altitude > ALTITUDE_MAX (montagne) ;
--  * à l'intérieur de la carte, marge de bord BORD.
-- Graine fixe : la même carte à chaque lancement tant que le terrain ne change pas.
local MODE = "carte"

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Donnees = require(ReplicatedStorage.Shared.data.monstres.camps_supplementaires)
local World = workspace:FindFirstChild("World")

-- Géométrie du monde local : mêmes tables que tools/monde_gen/01_terrain.lua et 03_vegetation.lua.
local VILLES = { { 0, 250, 130 }, { -620, 650, 150 }, { 430, -720, 145 }, { 600, -640, 30 } } -- x, z, rayon
local CAMPS_EXISTANTS = { { 230, 200, 45 }, { 330, 640, 45 }, { -420, -330, 55 } }
local ROUTE = {
	{ -620, 640 },
	{ -420, 520 },
	{ -180, 380 },
	{ 0, 250 },
	{ 60, 20 },
	{ 40, -220 },
	{ 180, -460 },
	{ 430, -720 },
}
local RIVIERE =
	{ { 820, -1536 }, { 760, -900 }, { 860, -300 }, { 700, 200 }, { 760, 560 }, { 720, 900 } }
local RIVIERE_LARGEUR = 75 -- demi-largeur d'influence de la rivière (01_terrain : lissage de 18 à 75 studs)
local DEMI_CARTE = 1536
local BORD = 150 -- studs gardés libres le long du bord de la carte
local ALTITUDE_MIN = 6 -- studs : en dessous, plage ou eau
local ALTITUDE_MAX = 70 -- studs : au-dessus, montagne
local PENTE_HAUTEUR_MAX = 3 -- studs d'écart entre les 9 points d'un camp
local PENTE_NORMALE_MIN = 0.9
local PAS_ANGLE = 5 -- degrés entre deux directions essayées
local TOLERANCE_DISTANCE = 80 -- studs autour de la distance visée
local PAS_DISTANCE = 20
local GRAINE = 20

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
params.IgnoreWater = false

local function sol(x, z)
	return workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), params)
end

local function distanceSegments(px, pz, ligne)
	local meilleur = math.huge
	for i = 1, #ligne - 1 do
		local ax, az, bx, bz = ligne[i][1], ligne[i][2], ligne[i + 1][1], ligne[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
		meilleur = math.min(meilleur, math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2))
	end
	return meilleur
end

local function libre(x, z, rayon, choisis)
	local marge = Donnees.MARGE
	for _, v in VILLES do
		if (x - v[1]) ^ 2 + (z - v[2]) ^ 2 < (v[3] + rayon + marge) ^ 2 then
			return false
		end
	end
	for _, c in CAMPS_EXISTANTS do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < (c[3] + rayon + marge) ^ 2 then
			return false
		end
	end
	for _, c in choisis do
		if (x - c.x) ^ 2 + (z - c.z) ^ 2 < Donnees.ENTRE_CAMPS ^ 2 then
			return false
		end
	end
	if distanceSegments(x, z, ROUTE) < rayon + marge then
		return false
	end
	if distanceSegments(x, z, RIVIERE) < rayon + marge + RIVIERE_LARGEUR then
		return false
	end
	return math.abs(x) < DEMI_CARTE - BORD and math.abs(z) < DEMI_CARTE - BORD
end

-- Sol plat et sec sur 9 points du camp ; renvoie l'altitude au centre ou nil.
local function platEtSec(x, z, rayon)
	local mini, maxi, centre = math.huge, -math.huge, nil
	for i = -1, 1 do
		for j = -1, 1 do
			local h = sol(x + i * rayon * 0.7, z + j * rayon * 0.7)
			if h == nil or h.Material == Enum.Material.Water or h.Normal.Y < PENTE_NORMALE_MIN then
				return nil
			end
			mini, maxi = math.min(mini, h.Position.Y), math.max(maxi, h.Position.Y)
			if i == 0 and j == 0 then
				centre = h.Position.Y
			end
		end
	end
	if maxi - mini > PENTE_HAUTEUR_MAX or mini < ALTITUDE_MIN or maxi > ALTITUDE_MAX then
		return nil
	end
	return centre
end

local function choisir()
	local rng = Random.new(GRAINE)
	local choisis, lignes = {}, {}
	for rang, camp in Donnees.camps do
		local meilleur
		local decalage = rng:NextInteger(0, 359) -- première direction essayée : varie d'un camp à l'autre
		for a = 0, 359, PAS_ANGLE do
			local angle = math.rad((a + decalage) % 360)
			for d = camp.distance - TOLERANCE_DISTANCE, camp.distance + TOLERANCE_DISTANCE, PAS_DISTANCE do
				local x = Donnees.ANSE.x + math.cos(angle) * d
				local z = Donnees.ANSE.z + math.sin(angle) * d
				if libre(x, z, camp.radius, choisis) then
					local y = platEtSec(x, z, camp.radius)
					if y then
						-- Préférence : la distance visée, puis l'éloignement des autres camps pour répartir la carte.
						local ecart = math.abs(d - camp.distance)
						local isolement = math.huge
						for _, c in choisis do
							isolement =
								math.min(isolement, math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2))
						end
						local note = -ecart + math.min(isolement, 600) * 0.5
						if meilleur == nil or note > meilleur.note then
							meilleur = { x = x, y = y, z = z, d = d, note = note }
						end
					end
				end
			end
		end
		if meilleur == nil then
			table.insert(
				lignes,
				string.format(
					"%d %s niveau %d : AUCUNE POSITION valide",
					rang,
					camp.species,
					camp.level
				)
			)
		else
			meilleur.camp = camp
			table.insert(choisis, meilleur)
			table.insert(
				lignes,
				string.format(
					"%d %s niveau %d x=%.0f z=%.0f y=%.1f distance d'Anse %.0f (visée %d) rayon %d x%d%s",
					rang,
					camp.species,
					camp.level,
					meilleur.x,
					meilleur.z,
					meilleur.y,
					meilleur.d,
					camp.distance,
					camp.radius,
					camp.count,
					if camp.boss then " BOSS" else ""
				)
			)
		end
	end
	return choisis, lignes
end

local choisis, lignes = choisir()
if MODE ~= "poser" then
	return "CARTE (rien n'est posé) :\n" .. table.concat(lignes, "\n")
end

assert(World, "Workspace.World absent : lancer 02_villes puis 03_vegetation d'abord")
local dossier = World:FindFirstChild("Camps")
assert(dossier, "Workspace.World.Camps absent : lancer 03_vegetation d'abord")
for _, ancien in dossier:GetChildren() do
	if ancien:GetAttribute("Supplementaire") == true then
		ancien:Destroy()
	end
end
for _, c in choisis do
	local camp = c.camp
	local nameKey = "monster_" .. camp.species
	local p = Instance.new("Part")
	p.Name = nameKey
	p.Anchored = true
	p.Size = Vector3.one
	p.CFrame = CFrame.new(c.x, c.y, c.z)
	p.Material = Enum.Material.Air
	p.Transparency, p.CanQuery, p.CanTouch, p.CanCollide = 1, false, false, false
	p:SetAttribute("Level", camp.level)
	p:SetAttribute("Count", camp.count)
	p:SetAttribute("Radius", camp.radius)
	p:SetAttribute("NameKey", nameKey)
	p:SetAttribute("Species", camp.species)
	p:SetAttribute("Boss", camp.boss == true)
	p:SetAttribute("Supplementaire", true)
	p.Parent = dossier
end
return "POSÉ : " .. #choisis .. " camps\n" .. table.concat(lignes, "\n")
