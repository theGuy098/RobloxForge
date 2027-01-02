-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_de_braise ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_de_braise n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_de_braise"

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
sanctuaire_bambou 17121.9 15005.6 259.3 y=18.56 sol=garder cle=lieu_r177_0
lanterne_bois 17098.5 15011.3 259.3 y=18.70 sol=garder cle=lieu_r177_1
lanterne_bois 17102.2 14991.6 259.3 y=18.86 sol=garder cle=lieu_r177_2
menhir_incline 17063.5 14281.1 84.3 y=27.26 sol=garder cle=lieu_r178_0
banc_bois 17070.5 14271.7 124.3 y=28.06 sol=garder cle=lieu_r178_1
champi_petit_amas 17056.0 14296.4 84.3 y=26.63 sol=garder cle=lieu_r178_2
ponton_mangrove 16795.3 12917.7 319.4 y=126.99 sol=garder cle=lieu_r179_0
lanterne_bois 16802.4 12937.0 319.4 y=126.07 sol=garder cle=lieu_r179_1
banc_bois 16776.8 12917.7 139.4 y=129.02 sol=garder cle=lieu_r179_2
foyer_marmite 16293.4 12417.1 109.9 y=158.72 sol=garder cle=lieu_r180_0
couchage_feutre 16286.2 12409.1 179.9 y=158.18 sol=garder cle=lieu_r180_1
couchage_feutre 16294.0 12427.5 29.9 y=157.51 sol=garder cle=lieu_r180_2
cabane_marais_pilotis 16270.8 12425.3 109.9 y=157.36 sol=garder cle=lieu_r180_3
canoe_8 16293.9 12436.1 179.9 y=156.88 sol=garder cle=lieu_r180_4
epave_mangrove 16382.8 10982.9 320.4 y=300.61 sol=garder cle=lieu_r181_0
coffre_ferre 16360.8 11001.2 280.4 y=301.54 sol=garder cle=lieu_r181_1
tonneaux_port 16363.1 10964.2 280.4 y=300.32 sol=garder cle=lieu_r181_2
sanctuaire_bambou 16222.7 10306.6 107.1 y=290.97 sol=garder cle=lieu_r182_0
lanterne_bois 16245.6 10289.1 107.1 y=293.26 sol=garder cle=lieu_r182_1
lanterne_bois 16251.5 10308.2 107.1 y=294.95 sol=garder cle=lieu_r182_2
foyer_marmite 15556.5 9183.9 316.5 y=340.62 sol=garder cle=lieu_r183_0
couchage_feutre 15563.0 9191.5 26.5 y=338.32 sol=garder cle=lieu_r183_1
couchage_feutre 15551.3 9174.9 236.5 y=340.10 sol=garder cle=lieu_r183_2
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
r177 sanctuaire feu 17100 18.6 15001
r178 pierre vue 17068 27.3 14281
r179 belvedere vue 16787 127.0 12927
r180 campement habitant 16293 158.7 12417
r181 epave coffre 16356 300.6 10988
r182 sanctuaire feu 16249 291.0 10299
r183 campement habitant 15556 340.6 9184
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
