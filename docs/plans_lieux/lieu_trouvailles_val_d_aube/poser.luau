-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_val_d_aube ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_val_d_aube n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_val_d_aube"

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
rocher_moyen_a -25.8 3840.2 202.2 y=320.12 sol=garder cle=lieu_val_d_aube_1_0
banc_pierre -40.2 3834.2 292.2 y=321.70 sol=garder cle=lieu_val_d_aube_1_1
banc_bois -4574.5 3847.1 38.1 y=97.36 sol=garder cle=lieu_val_d_aube_2_0
Buisson_aubepine_01 -4588.2 3849.0 218.1 y=96.35 sol=garder cle=lieu_val_d_aube_2_1
Buisson_aubepine_01 -4568.7 3835.0 218.1 y=96.66 sol=garder cle=lieu_val_d_aube_2_2
rocher_petit_a -6535.5 -408.9 139.2 y=95.11 sol=garder cle=lieu_val_d_aube_3_0
rocher_petit_a -6518.9 -394.5 209.2 y=96.72 sol=garder cle=lieu_val_d_aube_3_1
rocher_petit_a -6521.1 -425.5 279.2 y=94.65 sol=garder cle=lieu_val_d_aube_3_2
rocher_petit_a -6504.5 -411.1 349.2 y=96.18 sol=garder cle=lieu_val_d_aube_3_3
Buisson_rosier_sauvage_01 -6513.5 -417.6 139.2 y=95.34 sol=garder cle=lieu_val_d_aube_3_4
tombe_stele 3783.8 -3576.5 43.6 y=165.02 sol=garder cle=lieu_val_d_aube_4_0
rocher_petit_a 3789.6 -3583.4 43.6 y=165.12 sol=garder cle=lieu_val_d_aube_4_1
rocher_petit_a 3775.9 -3571.8 123.6 y=165.40 sol=garder cle=lieu_val_d_aube_4_2
foyer_marmite -3123.4 7004.6 235.1 y=85.54 sol=garder cle=lieu_val_d_aube_5_0
tas_de_bois -3136.4 7012.6 295.1 y=84.69 sol=garder cle=lieu_val_d_aube_5_1
banc_bois -3121.5 6991.3 165.1 y=85.46 sol=garder cle=lieu_val_d_aube_5_2
mur_eboule -6061.6 3243.7 35.3 y=88.72 sol=garder cle=lieu_val_d_aube_6_0
brasero -6054.6 3253.5 35.3 y=88.37 sol=garder cle=lieu_val_d_aube_6_1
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
val_d_aube_1 vue vue -30 320.1 3830
val_d_aube_2 vue vue -4580 97.4 3840
val_d_aube_3 ruine ruine -6520 95.1 -410
val_d_aube_4 tombe tombe 3790 165.0 -3570
val_d_aube_5 campement campement -3130 85.5 7000
val_d_aube_6 ruine ruine -6050 88.7 3260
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
