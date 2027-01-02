-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_de_la_sylve ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_de_la_sylve n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_de_la_sylve"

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
foyer_marmite -344.9 -4889.8 248.6 y=100.41 sol=garder cle=lieu_r57_0
couchage_feutre -344.8 -4879.0 318.6 y=100.34 sol=garder cle=lieu_r57_1
couchage_feutre -338.5 -4898.0 168.6 y=100.49 sol=garder cle=lieu_r57_2
abri_voyageur -330.0 -4884.0 248.6 y=100.18 sol=garder cle=lieu_r57_3
tas_de_bois -329.0 -4902.9 338.6 y=100.60 sol=garder cle=lieu_r57_4
menhir_grave -306.6 -5600.2 69.6 y=81.72 sol=garder cle=lieu_r58_0
banc_bois -307.8 -5611.3 109.6 y=79.47 sol=garder cle=lieu_r58_1
champi_petit_amas -317.1 -5589.2 69.6 y=82.41 sol=garder cle=lieu_r58_2
cabane_trappeur_a -262.8 -6902.1 151.1 y=81.51 sol=garder cle=lieu_r59_0
tas_de_bois -275.6 -6916.1 241.1 y=77.85 sol=garder cle=lieu_r59_1
souche_fendue -243.6 -6899.6 151.1 y=81.16 sol=garder cle=lieu_r59_2
cercle_fees_pierres -542.4 -7575.0 312.1 y=71.59 sol=garder cle=lieu_r60_0
lanterne_pierre -550.5 -7540.7 312.1 y=66.44 sol=garder cle=lieu_r60_1
arche_brisee -1418.0 -8614.8 298.4 y=91.22 sol=garder cle=lieu_r61_0
coffre_ferre -1431.7 -8610.8 298.4 y=90.20 sol=garder cle=lieu_r61_1
champi_petit_amas -1409.6 -8590.9 298.4 y=91.55 sol=garder cle=lieu_r61_2
cercle_fees_champignons -1597.5 -9284.7 90.8 y=49.23 sol=garder cle=lieu_r62_0
banc_bois -1579.8 -9306.9 120.8 y=50.06 sol=garder cle=lieu_r62_1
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
r57 campement feu -345 100.4 -4890
r58 pierre vue -303 81.7 -5599
r59 ferme habitant -254 81.5 -6918
r60 sanctuaire récolte -565 71.6 -7554
r61 ruine coffre -1430 91.2 -8608
r62 champignons récolte -1577 49.2 -9285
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
