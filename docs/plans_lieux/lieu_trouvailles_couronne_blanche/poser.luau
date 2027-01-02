-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_couronne_blanche ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_couronne_blanche n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_couronne_blanche"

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
banc_bois 10612.7 -22227.5 160.2 y=266.87 sol=garder cle=lieu_couronne_blanche_1_0
cairn_petit 10621.1 -22221.3 340.2 y=266.94 sol=garder cle=lieu_couronne_blanche_1_1
banc_bois -1412.8 -26857.5 200.1 y=79.22 sol=garder cle=lieu_couronne_blanche_2_0
serac_petit -1424.4 -26854.3 20.1 y=79.88 sol=garder cle=lieu_couronne_blanche_2_1
bloc_glace_petit 6100.5 -26388.0 356.7 y=6.55 sol=garder cle=lieu_couronne_blanche_3_0
barriere_champ 9490.8 -24259.0 355.1 y=13.60 sol=garder cle=lieu_couronne_blanche_4_0
barriere_champ 9491.4 -24265.9 355.1 y=13.89 sol=garder cle=lieu_couronne_blanche_4_1
canoe_8 9504.3 -24252.8 55.1 y=13.62 sol=garder cle=lieu_couronne_blanche_4_2
epee_plantee_a 4125.5 -20263.4 145.6 y=7.48 sol=garder cle=lieu_couronne_blanche_5_0
cairn_petit 4118.1 -20268.5 145.6 y=6.97 sol=garder cle=lieu_couronne_blanche_5_1
bloc_glace_petit -6462.4 -26870.6 46.3 y=46.65 sol=garder cle=lieu_couronne_blanche_6_0
bloc_glace_petit -6470.1 -26866.8 86.3 y=45.86 sol=garder cle=lieu_couronne_blanche_6_1
bloc_glace_petit -6471.3 -26858.3 126.3 y=46.25 sol=garder cle=lieu_couronne_blanche_6_2
cabane_trappeur_a 4237.3 -22888.2 352.8 y=57.32 sol=garder cle=lieu_couronne_blanche_7_0
tas_de_bois 4247.1 -22869.9 62.8 y=54.97 sol=garder cle=lieu_couronne_blanche_7_1
foyer_marmite 4230.9 -22876.9 352.8 y=56.67 sol=garder cle=lieu_couronne_blanche_7_2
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
couronne_blanche_1 vue vue 10610 266.9 -22220
couronne_blanche_2 vue vue -1410 79.2 -26850
couronne_blanche_3 secret secret 6100 6.5 -26380
couronne_blanche_4 ruine ruine 9490 13.6 -24250
couronne_blanche_5 tombe tombe 4130 7.5 -20270
couronne_blanche_6 campement campement -6460 46.6 -26860
couronne_blanche_7 campement campement 4230 57.3 -22870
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
