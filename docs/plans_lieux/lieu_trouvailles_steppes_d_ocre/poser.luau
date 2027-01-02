-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_steppes_d_ocre ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_steppes_d_ocre n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_steppes_d_ocre"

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
rocher_gres_bloc -18500.8 15949.2 150.7 y=192.45 sol=garder cle=lieu_steppes_d_ocre_1_0
banc_pierre -18493.4 15936.1 330.7 y=193.89 sol=garder cle=lieu_steppes_d_ocre_1_1
arbre_tordu_a -8349.9 -509.0 180.3 y=196.03 sol=garder cle=lieu_steppes_d_ocre_2_0
rocher_granit_dalle -8365.0 -513.9 180.3 y=193.71 sol=garder cle=lieu_steppes_d_ocre_2_1
sel_cubes -14126.6 16051.2 149.6 y=34.00 sol=garder cle=lieu_steppes_d_ocre_3_0
sel_croute -14106.4 16050.3 149.6 y=33.43 sol=garder cle=lieu_steppes_d_ocre_3_1
puits_pierre -11696.0 14879.2 146.7 y=39.80 sol=garder cle=lieu_steppes_d_ocre_4_0
sel_croute -11707.2 14863.5 146.7 y=40.20 sol=garder cle=lieu_steppes_d_ocre_4_1
cairn_grand -12163.0 9191.0 212.5 y=283.45 sol=garder cle=lieu_steppes_d_ocre_5_0
jarres_provisions -9828.9 4911.1 353.2 y=147.79 sol=garder cle=lieu_steppes_d_ocre_6_0
foyer_marmite -9831.0 4927.9 353.2 y=147.01 sol=garder cle=lieu_steppes_d_ocre_6_1
couchage_feutre -9819.6 4917.2 53.2 y=148.64 sol=garder cle=lieu_steppes_d_ocre_6_2
couchage_feutre -9839.3 4913.8 283.2 y=147.28 sol=garder cle=lieu_steppes_d_ocre_6_3
rocher_petit_a -13717.6 5798.2 32.8 y=71.78 sol=garder cle=lieu_steppes_d_ocre_7_0
rocher_petit_a -13723.3 5807.9 92.8 y=70.50 sol=garder cle=lieu_steppes_d_ocre_7_1
rocher_petit_a -13721.8 5817.6 152.8 y=69.29 sol=garder cle=lieu_steppes_d_ocre_7_2
rocher_petit_a -13713.5 5823.0 212.8 y=69.50 sol=garder cle=lieu_steppes_d_ocre_7_3
rocher_petit_a -13696.7 5812.1 272.8 y=71.34 sol=garder cle=lieu_steppes_d_ocre_7_4
rocher_petit_a -13698.2 5802.4 332.8 y=71.32 sol=garder cle=lieu_steppes_d_ocre_7_5
rocher_petit_a -13706.5 5797.0 62.8 y=72.15 sol=garder cle=lieu_steppes_d_ocre_7_6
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
steppes_d_ocre_1 vue vue -18490 192.4 15930
steppes_d_ocre_2 vue vue -8350 196.0 -520
steppes_d_ocre_3 secret secret -14120 34.0 16040
steppes_d_ocre_4 ruine ruine -11690 39.8 14870
steppes_d_ocre_5 tombe tombe -12170 283.4 9180
steppes_d_ocre_6 campement campement -9830 147.8 4920
steppes_d_ocre_7 ruine ruine -13710 71.8 5810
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
