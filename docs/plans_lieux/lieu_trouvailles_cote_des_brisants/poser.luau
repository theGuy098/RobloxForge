-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_cote_des_brisants ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_cote_des_brisants n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_cote_des_brisants"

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
banc_pierre -21886.7 19037.3 24.7 y=107.02 sol=garder cle=lieu_cote_des_brisants_1_0
lanterne_pierre -21896.6 19039.6 204.7 y=105.22 sol=garder cle=lieu_cote_des_brisants_1_1
rocher_calcaire_dalle -20516.7 16014.9 221.8 y=303.99 sol=garder cle=lieu_cote_des_brisants_2_0
banc_bois -20526.0 16004.5 41.8 y=305.15 sol=garder cle=lieu_cote_des_brisants_2_1
muret_travee -21677.4 9733.4 238.3 y=65.54 sol=garder cle=lieu_cote_des_brisants_3_0
muret_travee -21705.5 9740.7 328.3 y=63.71 sol=garder cle=lieu_cote_des_brisants_3_1
muret_travee -21692.8 9720.3 328.3 y=66.05 sol=garder cle=lieu_cote_des_brisants_3_2
banc_pierre -21694.0 9733.7 58.3 y=64.94 sol=garder cle=lieu_cote_des_brisants_3_3
tombe_stele -21225.0 17767.5 213.7 y=33.48 sol=garder cle=lieu_cote_des_brisants_4_0
ancre_12 -21239.1 17773.3 243.7 y=33.28 sol=garder cle=lieu_cote_des_brisants_4_1
tente_toile_a -24727.8 10226.8 317.2 y=89.11 sol=garder cle=lieu_cote_des_brisants_5_0
canoe_8 -24727.6 10248.7 17.2 y=87.91 sol=garder cle=lieu_cote_des_brisants_5_1
caisses_port -24748.2 10229.7 317.2 y=87.12 sol=garder cle=lieu_cote_des_brisants_5_2
foyer_marmite -24245.5 12285.3 220.5 y=21.64 sol=garder cle=lieu_cote_des_brisants_6_0
squelette_bete -24237.7 12294.5 220.5 y=22.02 sol=garder cle=lieu_cote_des_brisants_6_1
tonneaux_port -24260.1 12291.3 220.5 y=21.20 sol=garder cle=lieu_cote_des_brisants_6_2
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
cote_des_brisants_1 vue vue -21890 107.0 19030
cote_des_brisants_2 vue vue -20530 304.0 16000
cote_des_brisants_3 ruine ruine -21700 65.5 9730
cote_des_brisants_4 tombe tombe -21230 33.5 17760
cote_des_brisants_5 campement campement -24740 89.1 10240
cote_des_brisants_6 campement campement -24250 21.6 12280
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
