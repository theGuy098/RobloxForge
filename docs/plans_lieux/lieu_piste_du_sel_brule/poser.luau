-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_piste_du_sel_brule ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_piste_du_sel_brule n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_piste_du_sel_brule"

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
foyer_marmite -13990.7 12884.8 117.7 y=35.11 sol=garder cle=lieu_r131_0
couchage_feutre -13998.9 12877.8 187.7 y=35.29 sol=garder cle=lieu_r131_1
couchage_feutre -13988.7 12895.0 37.7 y=34.84 sol=garder cle=lieu_r131_2
yourte_nomade_a -14008.4 12894.1 117.7 y=34.67 sol=garder cle=lieu_r131_3
abreuvoir_steppe -13988.4 12910.7 207.7 y=34.27 sol=garder cle=lieu_r131_4
ruine_mur_sable -13447.1 13380.8 299.7 y=35.28 sol=garder cle=lieu_r132_0
coffre_peint -13466.4 13387.2 299.7 y=35.60 sol=garder cle=lieu_r132_1
obelisque_balise -12333.2 14206.0 144.6 y=71.89 sol=garder cle=lieu_r133_0
lanterne_bois -12328.7 14185.9 144.6 y=74.46 sol=garder cle=lieu_r133_1
lanterne_bois -12315.6 14195.2 144.6 y=74.46 sol=garder cle=lieu_r133_2
tertre_cairn -12311.7 14222.5 144.6 y=73.20 sol=garder cle=lieu_r133_3
menhir_grave -11654.3 14454.6 348 y=60.74 sol=garder cle=lieu_r134_0
banc_bois -11645.8 14462.6 28 y=59.75 sol=garder cle=lieu_r134_1
rocher_gres_bloc -10490.7 15349.1 182.1 y=38.14 sol=garder cle=lieu_r135_0
banc_pierre -10499.4 15330.5 342.1 y=40.17 sol=garder cle=lieu_r135_1
lanterne_pierre -10508.5 15332.8 162.1 y=39.18 sol=garder cle=lieu_r135_2
foyer_marmite -9898.4 15718.0 345.2 y=38.95 sol=garder cle=lieu_r136_0
couchage_feutre -9887.7 15716.7 55.2 y=39.51 sol=garder cle=lieu_r136_1
couchage_feutre -9907.3 15712.5 265.2 y=38.17 sol=garder cle=lieu_r136_2
yourte_nomade_a -9893.3 15698.6 345.2 y=39.27 sol=garder cle=lieu_r136_3
abreuvoir_steppe -9919.0 15702.2 75.2 y=38.65 sol=garder cle=lieu_r136_4
ruine_mur_sable -8510.2 16016.6 359.6 y=82.88 sol=garder cle=lieu_r137_0
coffre_peint -8519.3 16036.5 359.6 y=84.80 sol=garder cle=lieu_r137_1
foyer_marmite -7864.7 16335.5 324.3 y=80.39 sol=garder cle=lieu_r138_0
couchage_feutre -7854.2 16338.1 34.3 y=79.95 sol=garder cle=lieu_r138_1
couchage_feutre -7871.1 16327.3 244.3 y=80.73 sol=garder cle=lieu_r138_2
jarres_provisions -7867.0 16321.6 324.3 y=82.33 sol=garder cle=lieu_r138_4
carcasse_chariot_a -6758.1 17203.9 26.7 y=51.67 sol=garder cle=lieu_r139_0
coffre_peint -6757.7 17223.5 346.7 y=50.57 sol=garder cle=lieu_r139_1
jarres_provisions -6785.4 17219.0 16.7 y=52.48 sol=garder cle=lieu_r139_2
ruine_arche_sable -6052.6 17255.1 347.2 y=62.67 sol=garder cle=lieu_r140_0
ruine_escalier_sable -6083.2 17235.9 317.2 y=59.31 sol=garder cle=lieu_r140_1
banc_pierre -6048.8 17274.5 167.2 y=63.52 sol=garder cle=lieu_r140_2
puits_oasis -4361.8 18125.4 143.9 y=47.30 sol=garder cle=lieu_r141_0
lanterne_bois -4357.1 18105.4 143.9 y=46.48 sol=garder cle=lieu_r141_1
lanterne_bois -4344.2 18114.8 143.9 y=45.36 sol=garder cle=lieu_r141_2
jarres_provisions -4342.4 18126.0 143.9 y=46.07 sol=garder cle=lieu_r141_3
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
r131 campement habitant -13991 35.1 12885
r132 ruine coffre -13464 35.3 13391
r133 sanctuaire feu -12323 71.9 14192
r134 pierre vue -11655 60.7 14459
r135 belvedere vue -10496 38.1 15334
r136 campement habitant -9898 39.0 15718
r137 ruine coffre -8515 82.9 16037
r138 campement feu -7865 80.4 16336
r139 epave coffre -6772 51.7 17224
r140 ruine vue -6056 62.7 17271
r141 sanctuaire récolte -4352 47.3 18112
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
