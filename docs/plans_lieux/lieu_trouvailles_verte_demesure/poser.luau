-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_verte_demesure ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_verte_demesure n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_verte_demesure"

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
banc_bois 12403.8 -12423.0 28.6 y=222.30 sol=garder cle=lieu_verte_demesure_1_0
lanterne_pierre 12394.6 -12419.1 208.6 y=222.54 sol=garder cle=lieu_verte_demesure_1_1
banc_bois 7642.4 -3522.4 17.2 y=246.45 sol=garder cle=lieu_verte_demesure_2_0
colonnes_ruinees 7646.8 -3508.0 197.2 y=246.60 sol=garder cle=lieu_verte_demesure_2_1
mur_eboule 7948.2 -4550.1 174.9 y=138.10 sol=garder cle=lieu_verte_demesure_3_0
lanterne_pierre 12139.5 -11269.0 3 y=194.93 sol=garder cle=lieu_verte_demesure_4_0
rocher_petit_a 12148.5 -11270.5 3 y=194.89 sol=garder cle=lieu_verte_demesure_4_1
hamac_liane 9585.9 -3143.2 220.7 y=68.64 sol=garder cle=lieu_verte_demesure_5_0
jarres_provisions 9574.9 -3139.0 220.7 y=68.66 sol=garder cle=lieu_verte_demesure_5_1
puits_oasis 9741.8 -9275.6 49.5 y=85.16 sol=garder cle=lieu_verte_demesure_6_0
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
verte_demesure_1 vue vue 12400 222.3 -12430
verte_demesure_2 vue vue 7640 246.4 -3530
verte_demesure_3 ruine ruine 7950 138.1 -4570
verte_demesure_4 tombe tombe 12140 194.9 -11260
verte_demesure_5 campement campement 9580 68.6 -3150
verte_demesure_6 ruine ruine 9760 85.2 -9260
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
