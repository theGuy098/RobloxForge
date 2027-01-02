-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_basses_fanges ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_basses_fanges n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_basses_fanges"

local depart = os.clock()
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")

local function enfant(parent, nom)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new("Folder")
		e.Name, e.Parent = nom, parent
	end
	return e
end
local lieux = enfant(enfant(Workspace, "Carte"), "Lieux")
if VIDER then
	local d = lieux:FindFirstChild(GROUPE)
	if d then
		d:Destroy()
	end
	return GROUPE .. " retiré"
end

local POSES = [[
banc_bois 13769.3 21208.0 355.2 y=138.83 sol=garder cle=lieu_basses_fanges_1_0
lanterne_bois 13760.5 21205.2 175.2 y=138.94 sol=garder cle=lieu_basses_fanges_1_1
lanterne_bois 13778.5 21206.7 175.2 y=138.23 sol=garder cle=lieu_basses_fanges_1_2
banc_bois 24017.9 6411.3 80.8 y=190.42 sol=garder cle=lieu_basses_fanges_2_0
pilotis_groupe 24029.7 6413.2 260.8 y=189.91 sol=garder cle=lieu_basses_fanges_2_1
cercle_fees_champignons 14716.0 11309.0 87.5 y=287.75 sol=garder cle=lieu_basses_fanges_3_0
cabane_marais_pilotis 10732.8 23788.0 114.9 y=47.96 sol=garder cle=lieu_basses_fanges_4_0
tas_planches 10727.8 23758.3 154.9 y=46.90 sol=garder cle=lieu_basses_fanges_4_1
epave_barque_14 15939.5 12625.7 208.6 y=39.77 sol=garder cle=lieu_basses_fanges_5_0
foyer_marmite 26546.5 8702.6 248.5 y=46.68 sol=garder cle=lieu_basses_fanges_6_0
couchage_feutre 26540.0 8710.8 318.5 y=47.38 sol=garder cle=lieu_basses_fanges_6_1
caisses_port 26550.0 8691.0 248.5 y=45.83 sol=garder cle=lieu_basses_fanges_6_2
foyer_marmite 12811.8 18973.2 345.5 y=26.26 sol=garder cle=lieu_basses_fanges_7_0
lanterne_bois 12802.5 18972.9 345.5 y=25.77 sol=garder cle=lieu_basses_fanges_7_1
canoe_8 12823.1 18977.2 15.5 y=26.02 sol=garder cle=lieu_basses_fanges_7_2
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Workspace.Terrain }

local groupe = enfant(lieux, GROUPE)
local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
local restent, sans_sol = {}, 0
for ligne in string.gmatch(POSES, "[^\n]+") do
	local _, x, z = table.unpack(string.split(ligne, " "))
	local point = Vector3.new(tonumber(x), 2500, tonumber(z))
	if not Workspace:Raycast(point, Vector3.yAxis * -5000, sonde) then
		sans_sol += 1 -- terrain pas encore écrit ici : relancer le script après l'avoir écrit
	elseif not groupe:FindFirstChild(string.match(ligne, "cle=(%S+)")) then
		table.insert(restent, ligne)
	end
end
local paquet, faits = {}, 0
for i, ligne in restent do
	table.insert(paquet, ligne)
	if #paquet == 10 or i == #restent then
		poser({ dossier = "Lieux." .. GROUPE, bib = "ModelesLieux", poses = table.concat(paquet, "\n") })
		faits += #paquet
		table.clear(paquet)
		if os.clock() - depart > SECONDES and i < #restent then
			return string.format("à suivre : relancer (%d posés, %d restent)", faits, #restent - faits)
		end
	end
end

-- Repères invisibles : un par lieu, avec sa raison de s'arrêter (à brancher : coffre, habitant, récolte).
local reperes = enfant(groupe, "Reperes")
reperes:ClearAllChildren()
for ligne in string.gmatch([[
basses_fanges_1 vue vue 13770 138.8 21200
basses_fanges_2 vue vue 24010 190.4 6410
basses_fanges_3 secret secret 14740 287.8 11310
basses_fanges_4 ruine ruine 10750 48.0 23780
basses_fanges_5 tombe tombe 15950 39.8 12620
basses_fanges_6 campement campement 26540 46.7 8700
basses_fanges_7 campement campement 12810 26.3 18980
]], "[^\n]+") do
	local v = string.split(ligne, " ")
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = "lieu_" .. v[1], true, false, false, 1
	p.Size, p.Position = Vector3.one, Vector3.new(tonumber(v[4]), tonumber(v[5]) + 2, tonumber(v[6]))
	p:SetAttribute("Genre", v[2])
	p:SetAttribute("Raison", v[3])
	p.Parent = reperes
end

return string.format(
	"%s posé : %d modèles neufs, %d en attente de terrain, %d s",
	GROUPE,
	faits,
	sans_sol,
	os.clock() - depart
)
