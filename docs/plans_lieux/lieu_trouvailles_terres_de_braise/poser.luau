-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_terres_de_braise ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_terres_de_braise n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_terres_de_braise"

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
tronc_petrifie_a 4599.2 8887.0 177.4 y=545.30 sol=garder cle=lieu_terres_de_braise_1_0
banc_pierre 4591.9 8871.6 327.4 y=545.12 sol=garder cle=lieu_terres_de_braise_1_1
banc_pierre 8946.3 44.9 52.4 y=476.66 sol=garder cle=lieu_terres_de_braise_2_0
rocher_basalte_bloc 8937.3 63.2 232.4 y=477.65 sol=garder cle=lieu_terres_de_braise_2_1
mur_eboule 12063.3 448.8 160.5 y=235.82 sol=garder cle=lieu_terres_de_braise_3_0
brasero 12067.7 436.6 160.5 y=238.04 sol=garder cle=lieu_terres_de_braise_3_1
obsidienne_dalle 13434.1 230.8 12.9 y=280.86 sol=garder cle=lieu_terres_de_braise_4_0
epee_plantee_a 13447.8 250.3 12.9 y=280.57 sol=garder cle=lieu_terres_de_braise_4_1
fumerolle_double 5777.0 8690.0 270.1 y=315.39 sol=garder cle=lieu_terres_de_braise_5_0
couchage_feutre 5762.0 8705.0 330.1 y=315.71 sol=garder cle=lieu_terres_de_braise_5_1
couchage_feutre 18597.8 6990.6 254.5 y=44.79 sol=garder cle=lieu_terres_de_braise_6_0
couchage_feutre 18607.0 6987.1 224.5 y=44.34 sol=garder cle=lieu_terres_de_braise_6_1
couchage_feutre 18610.6 6978.0 194.5 y=43.22 sol=garder cle=lieu_terres_de_braise_6_2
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
terres_de_braise_1 vue vue 4600 545.3 8870
terres_de_braise_2 vue vue 8940 476.7 40
terres_de_braise_3 ruine ruine 12070 235.8 430
terres_de_braise_4 tombe tombe 13450 280.9 260
terres_de_braise_5 campement campement 5760 315.4 8690
terres_de_braise_6 campement campement 18600 44.8 6980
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
