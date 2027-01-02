-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_montee_des_pelerins ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_montee_des_pelerins n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_montee_des_pelerins"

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
serac_petit 6585.9 -20759.2 152.1 y=115.60 sol=garder cle=lieu_r227_0
banc_pierre 6583.9 -20776.3 312.1 y=113.90 sol=garder cle=lieu_r227_1
lanterne_pierre 6574.8 -20778.9 132.1 y=113.78 sol=garder cle=lieu_r227_2
foyer_marmite 7138.1 -20344.2 289.1 y=158.40 sol=garder cle=lieu_r228_0
couchage_feutre 7122.5 -20349.4 209.1 y=161.67 sol=garder cle=lieu_r228_2
cairn_grand 8147.9 -20493.8 207.6 y=229.53 sol=garder cle=lieu_r229_0
lanterne_bois 8127.2 -20496.6 207.6 y=225.56 sol=garder cle=lieu_r229_1
lanterne_bois 8151.2 -20504.6 207.6 y=229.33 sol=garder cle=lieu_r229_2
cairn_petit 8124.2 -20489.4 207.6 y=224.92 sol=garder cle=lieu_r229_3
cairn_petit 8161.7 -20497.6 247.6 y=231.38 sol=garder cle=lieu_r229_4
epave_proue 8790.4 -20758.9 84.4 y=249.28 sol=garder cle=lieu_r230_0
coffre_ferre 8816.0 -20739.6 14.4 y=248.84 sol=garder cle=lieu_r230_1
bloc_glace_petit 8776.3 -20733.5 14.4 y=250.25 sol=garder cle=lieu_r230_2
cairn_grand 10162.6 -20419.0 150.6 y=363.57 sol=garder cle=lieu_r231_0
banc_bois 10153.4 -20441.4 190.6 y=363.49 sol=garder cle=lieu_r231_1
serac_petit 10172.6 -20404.1 150.6 y=364.94 sol=garder cle=lieu_r231_2
foyer_marmite 10545.1 -19861.0 280.2 y=447.22 sol=garder cle=lieu_r232_0
couchage_feutre 10546.3 -19871.3 200.2 y=446.25 sol=garder cle=lieu_r232_2
cairn_petit 10850.9 -19132.2 167.7 y=666.58 sol=garder cle=lieu_r233_0
cairn_petit 11332.4 -18934.5 21.3 y=856.97 sol=garder cle=lieu_r234_0
serac_petit 11252.5 -18480.5 4.4 y=1221.12 sol=garder cle=lieu_r235_0
banc_pierre 11266.0 -18476.7 164.4 y=1223.96 sol=garder cle=lieu_r235_1
lanterne_pierre 11275.3 -18480.3 344.4 y=1224.17 sol=garder cle=lieu_r235_2
foyer_marmite 10995.8 -18228.8 191.3 y=1407.85 sol=garder cle=lieu_r236_0
couchage_feutre 10985.8 -18227.8 261.3 y=1409.07 sol=garder cle=lieu_r236_1
couchage_feutre 11006.2 -18227.8 111.3 y=1405.22 sol=garder cle=lieu_r236_2
foyer_marmite 11412.1 -17846.0 166 y=1589.76 sol=garder cle=lieu_r237_0
couchage_feutre 11401.4 -17844.5 236 y=1587.54 sol=garder cle=lieu_r237_1
cairn_petit 10726.5 -17593.0 24.5 y=1810.63 sol=garder cle=lieu_r238_0
lanterne_pierre 10929.3 -17122.0 6.6 y=2008.84 sol=garder cle=lieu_r239_0
banc_bois 10944.3 -17122.8 46.6 y=2010.94 sol=garder cle=lieu_r239_1
foyer_marmite 10346.7 -16596.4 204.9 y=1999.96 sol=garder cle=lieu_r240_0
hamac_liane 10340.2 -16586.8 284.9 y=1999.92 sol=garder cle=lieu_r240_1
hamac_liane 10357.5 -16599.2 134.9 y=2000.00 sol=garder cle=lieu_r240_2
tronc_couche_a 10355.1 -16578.3 204.9 y=1999.80 sol=garder cle=lieu_r240_3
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
r227 belvedere vue 6585 115.6 -20772
r228 campement habitant 7128 158.4 -20341
r229 sanctuaire feu 8133 229.5 -20503
r230 epave coffre 8798 249.3 -20731
r231 pierre vue 10161 363.6 -20435
r232 campement habitant 10545 447.2 -19861
r233 cairn vue 10862 666.6 -19139
r234 cairn vue 11344 857.0 -18929
r235 belvedere vue 11261 1221.1 -18475
r236 campement habitant 10996 1407.8 -18229
r237 campement habitant 11412 1589.8 -17846
r238 cairn vue 10731 1810.6 -17583
r239 pierre vue 10935 2008.8 -17119
r240 campement feu 10345 2000.0 -16601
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
