-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_marches_sylvestres ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_marches_sylvestres n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_marches_sylvestres"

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
rocher_moyen_a -7201.4 -8792.1 282.2 y=287.27 sol=garder cle=lieu_marches_sylvestres_1_0
banc_bois -7202.4 -8773.4 82.2 y=286.49 sol=garder cle=lieu_marches_sylvestres_1_1
rocher_petit_a -4095.4 -4772.3 71.7 y=51.97 sol=garder cle=lieu_marches_sylvestres_2_0
banc_bois -4098.5 -4753.3 271.7 y=51.15 sol=garder cle=lieu_marches_sylvestres_2_1
pilotis_groupe -4105.5 -4770.4 71.7 y=50.51 sol=garder cle=lieu_marches_sylvestres_2_2
souche_fendue -2161.7 -6162.8 76.6 y=46.06 sol=garder cle=lieu_marches_sylvestres_3_0
coffre_ferre -2165.2 -6152.3 96.6 y=47.03 sol=garder cle=lieu_marches_sylvestres_3_1
tronc_couche_a -7012.1 -10248.9 296.3 y=59.38 sol=garder cle=lieu_marches_sylvestres_4_0
tas_de_bois -7023.8 -10227.5 356.3 y=59.74 sol=garder cle=lieu_marches_sylvestres_4_1
menhir_incline 5242.3 -5590.5 59.1 y=130.17 sol=garder cle=lieu_marches_sylvestres_5_0
champi_petit_amas 5234.1 -5565.1 59.1 y=131.17 sol=garder cle=lieu_marches_sylvestres_5_1
abri_voyageur 2553.5 -9716.1 254 y=84.96 sol=garder cle=lieu_marches_sylvestres_6_0
foyer_marmite 2546.7 -9718.1 254 y=85.07 sol=garder cle=lieu_marches_sylvestres_6_1
foyer_marmite 1445.8 -13426.1 236 y=59.22 sol=garder cle=lieu_marches_sylvestres_7_0
jarres_provisions 1439.4 -13418.4 276 y=60.48 sol=garder cle=lieu_marches_sylvestres_7_1
couchage_feutre 1448.9 -13436.1 176 y=58.60 sol=garder cle=lieu_marches_sylvestres_7_2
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
marches_sylvestres_1 vue vue -7210 287.3 -8780
marches_sylvestres_2 vue vue -4090 52.0 -4760
marches_sylvestres_3 secret secret -2150 46.1 -6160
marches_sylvestres_4 ruine ruine -7030 59.4 -10240
marches_sylvestres_5 tombe tombe 5250 130.2 -5580
marches_sylvestres_6 campement campement 2540 85.0 -9720
marches_sylvestres_7 campement campement 1440 59.2 -13430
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
