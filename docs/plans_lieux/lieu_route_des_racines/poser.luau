-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_des_racines ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_des_racines n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_des_racines"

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
autel_route 22262.1 -3375.2 327.2 y=61.64 sol=garder cle=lieu_r206_0
brasero 22268.3 -3370.0 327.2 y=60.61 sol=garder cle=lieu_r206_1
brasero 22254.9 -3378.7 327.2 y=61.40 sol=garder cle=lieu_r206_2
sanctuaire_bambou 22971.1 -3059.0 167.6 y=35.75 sol=garder cle=lieu_r207_0
lanterne_bois 22966.0 -3082.6 167.6 y=36.74 sol=garder cle=lieu_r207_1
lanterne_bois 22985.6 -3078.4 167.6 y=37.04 sol=garder cle=lieu_r207_2
menhir_incline 23753.1 -2937.7 355.5 y=39.27 sol=garder cle=lieu_r208_0
banc_bois 23762.6 -2930.9 35.5 y=40.16 sol=garder cle=lieu_r208_1
champi_petit_amas 23737.7 -2944.9 355.5 y=40.41 sol=garder cle=lieu_r208_2
ponton_mangrove 25895.5 -2619.1 175.2 y=18.22 sol=garder cle=lieu_r209_0
lanterne_bois 25878.4 -2630.5 175.2 y=17.56 sol=garder cle=lieu_r209_1
banc_bois 25910.5 -2629.9 355.2 y=19.47 sol=garder cle=lieu_r209_2
foyer_marmite 27038.1 -3082.3 68.9 y=47.83 sol=garder cle=lieu_r210_0
couchage_feutre 27038.0 -3093.1 138.9 y=47.00 sol=garder cle=lieu_r210_1
couchage_feutre 27031.7 -3074.1 348.9 y=45.99 sol=garder cle=lieu_r210_2
canoe_8 27026.0 -3067.7 138.9 y=44.68 sol=garder cle=lieu_r210_4
epave_mangrove 27231.4 -3700.5 286.4 y=31.59 sol=garder cle=lieu_r211_0
coffre_ferre 27212.9 -3693.3 246.4 y=34.75 sol=garder cle=lieu_r211_1
tonneaux_port 27233.0 -3729.3 246.4 y=32.41 sol=garder cle=lieu_r211_2
sanctuaire_bambou 27040.7 -4896.3 137.9 y=54.54 sol=garder cle=lieu_r212_0
lanterne_bois 27051.3 -4923.1 137.9 y=51.26 sol=garder cle=lieu_r212_1
lanterne_bois 27066.2 -4909.7 137.9 y=50.88 sol=garder cle=lieu_r212_2
menhir_incline 26623.0 -5421.0 326.1 y=51.99 sol=garder cle=lieu_r213_0
banc_bois 26628.0 -5410.4 6.1 y=53.01 sol=garder cle=lieu_r213_1
champi_petit_amas 26613.1 -5434.9 326.1 y=50.05 sol=garder cle=lieu_r213_2
ponton_mangrove 25989.8 -6554.0 138.2 y=29.65 sol=garder cle=lieu_r214_0
lanterne_bois 25983.1 -6573.4 138.2 y=28.52 sol=garder cle=lieu_r214_1
banc_bois 26008.3 -6553.6 318.2 y=30.27 sol=garder cle=lieu_r214_2
foyer_marmite 25566.5 -7085.6 324.8 y=28.78 sol=garder cle=lieu_r215_0
couchage_feutre 25577.0 -7083.1 34.8 y=28.52 sol=garder cle=lieu_r215_1
couchage_feutre 25560.1 -7093.9 244.8 y=27.99 sol=garder cle=lieu_r215_2
cabane_marais_pilotis 25580.3 -7105.3 324.8 y=27.26 sol=garder cle=lieu_r215_3
canoe_8 25555.3 -7100.9 34.8 y=27.57 sol=garder cle=lieu_r215_4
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
r206 sanctuaire feu 22259 61.6 -3370
r207 sanctuaire feu 22976 35.8 -3080
r208 pierre vue 23753 39.3 -2934
r209 belvedere vue 25897 18.2 -2631
r210 campement habitant 27038 47.8 -3082
r211 epave coffre 27217 31.6 -3707
r212 sanctuaire feu 27059 54.5 -4916
r213 pierre vue 26621 52.0 -5418
r214 belvedere vue 25998 29.6 -6563
r215 campement habitant 25567 28.8 -7086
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
