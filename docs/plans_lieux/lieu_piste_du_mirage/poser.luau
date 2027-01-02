-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_piste_du_mirage ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_piste_du_mirage n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_piste_du_mirage"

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
foyer_marmite -281.8 19319.9 26.4 y=38.34 sol=garder cle=lieu_r142_0
couchage_feutre -274.6 19311.8 96.4 y=38.34 sol=garder cle=lieu_r142_1
couchage_feutre -292.1 19321.6 306.4 y=38.33 sol=garder cle=lieu_r142_2
jarres_provisions -295.2 19315.4 26.4 y=38.59 sol=garder cle=lieu_r142_4
carcasse_chariot_a 396.9 19298.8 222 y=37.63 sol=garder cle=lieu_r143_0
coffre_peint 382.5 19289.3 182 y=37.86 sol=garder cle=lieu_r143_1
jarres_provisions 410.4 19286.3 212 y=37.52 sol=garder cle=lieu_r143_2
ruine_arche_sable 1652.1 18861.5 221.5 y=45.57 sol=garder cle=lieu_r144_0
ruine_escalier_sable 1701.5 18852.4 191.5 y=48.83 sol=garder cle=lieu_r144_1
banc_pierre 1637.5 18857.0 41.5 y=45.70 sol=garder cle=lieu_r144_2
puits_oasis 2278.9 18665.4 205.3 y=48.92 sol=garder cle=lieu_r145_0
lanterne_bois 2266.1 18657.1 205.3 y=48.90 sol=garder cle=lieu_r145_1
lanterne_bois 2280.5 18650.3 205.3 y=49.05 sol=garder cle=lieu_r145_2
jarres_provisions 2291.2 18654.1 205.3 y=48.09 sol=garder cle=lieu_r145_3
foyer_marmite 3521.6 18212.0 358.8 y=43.11 sol=garder cle=lieu_r146_0
couchage_feutre 3531.7 18208.2 68.8 y=42.27 sol=garder cle=lieu_r146_1
couchage_feutre 3511.7 18208.8 278.8 y=43.03 sol=garder cle=lieu_r146_2
jarres_provisions 3511.8 18201.8 358.8 y=42.79 sol=garder cle=lieu_r146_4
carcasse_chariot_a 4191.2 18240.2 215.9 y=32.78 sol=garder cle=lieu_r147_0
coffre_peint 4178.8 18218.3 175.9 y=33.49 sol=garder cle=lieu_r147_1
jarres_provisions 4206.8 18218.3 205.9 y=34.30 sol=garder cle=lieu_r147_2
ruine_arche_sable 5544.4 18176.5 8.2 y=44.26 sol=garder cle=lieu_r148_0
ruine_escalier_sable 5509.0 18169.5 338.2 y=40.88 sol=garder cle=lieu_r148_1
banc_pierre 5554.8 18193.2 188.2 y=45.38 sol=garder cle=lieu_r148_2
puits_oasis 6211.8 18205.9 160.8 y=56.44 sol=garder cle=lieu_r149_0
lanterne_bois 6208.5 18191.0 160.8 y=55.41 sol=garder cle=lieu_r149_1
lanterne_bois 6223.6 18196.3 160.8 y=55.55 sol=garder cle=lieu_r149_2
jarres_provisions 6228.5 18206.4 160.8 y=55.85 sol=garder cle=lieu_r149_3
ponton_mangrove 7751.2 18102.8 349.7 y=59.25 sol=garder cle=lieu_r150_0
lanterne_bois 7767.1 18115.8 349.7 y=63.49 sol=garder cle=lieu_r150_1
banc_bois 7735.2 18112.0 169.7 y=60.53 sol=garder cle=lieu_r150_2
foyer_marmite 9254.4 18629.9 151 y=66.65 sol=garder cle=lieu_r151_0
couchage_feutre 9239.4 18626.1 221 y=66.55 sol=garder cle=lieu_r151_1
cabane_marais_pilotis 9246.3 18663.1 151 y=74.20 sol=garder cle=lieu_r151_3
epave_mangrove 10001.1 18757.5 40.8 y=34.20 sol=garder cle=lieu_r152_0
coffre_ferre 10015.3 18771.3 0.8 y=35.65 sol=garder cle=lieu_r152_1
tonneaux_port 9974.2 18767.8 0.8 y=35.52 sol=garder cle=lieu_r152_2
sanctuaire_bambou 11442.0 18945.5 172.9 y=37.87 sol=garder cle=lieu_r153_0
lanterne_bois 11434.8 18922.4 172.9 y=39.47 sol=garder cle=lieu_r153_1
lanterne_bois 11454.6 18924.9 172.9 y=38.97 sol=garder cle=lieu_r153_2
menhir_incline 12082.7 19119.7 336 y=32.91 sol=garder cle=lieu_r154_0
banc_bois 12089.4 19129.2 16 y=32.45 sol=garder cle=lieu_r154_1
champi_petit_amas 12070.6 19107.7 336 y=34.15 sol=garder cle=lieu_r154_2
ponton_mangrove 13359.9 19581.6 173.6 y=25.23 sol=garder cle=lieu_r155_0
lanterne_bois 13343.1 19569.6 173.6 y=26.87 sol=garder cle=lieu_r155_1
banc_bois 13375.1 19571.2 353.6 y=25.94 sol=garder cle=lieu_r155_2
foyer_marmite 14016.7 19648.4 2.9 y=28.43 sol=garder cle=lieu_r156_0
couchage_feutre 14026.5 19643.9 72.9 y=28.26 sol=garder cle=lieu_r156_1
couchage_feutre 14006.5 19645.9 282.9 y=28.29 sol=garder cle=lieu_r156_2
cabane_marais_pilotis 14015.5 19624.5 2.9 y=28.16 sol=garder cle=lieu_r156_3
canoe_8 13998.4 19643.3 72.9 y=28.38 sol=garder cle=lieu_r156_4
epave_mangrove 15334.9 19899.3 212.6 y=41.18 sol=garder cle=lieu_r157_0
coffre_ferre 15323.5 19878.7 172.6 y=39.77 sol=garder cle=lieu_r157_1
tonneaux_port 15366.5 19897.4 172.6 y=42.83 sol=garder cle=lieu_r157_2
sanctuaire_bambou 15964.5 20111.3 324.7 y=73.80 sol=garder cle=lieu_r158_0
lanterne_bois 15960.0 20135.1 324.7 y=73.67 sol=garder cle=lieu_r158_1
lanterne_bois 15943.6 20123.5 324.7 y=73.91 sol=garder cle=lieu_r158_2
menhir_incline 17077.9 20716.8 198.3 y=35.36 sol=garder cle=lieu_r159_0
banc_bois 17059.2 20720.9 238.3 y=35.89 sol=garder cle=lieu_r159_1
champi_petit_amas 17093.4 20712.8 198.3 y=35.65 sol=garder cle=lieu_r159_2
ponton_mangrove 17399.0 20171.2 97.7 y=20.34 sol=garder cle=lieu_r160_0
lanterne_bois 17406.5 20152.0 97.7 y=22.17 sol=garder cle=lieu_r160_1
banc_bois 17412.8 20183.5 277.7 y=21.60 sol=garder cle=lieu_r160_2
foyer_marmite 17384.4 18833.5 244.2 y=34.25 sol=garder cle=lieu_r161_0
couchage_feutre 17383.6 18844.2 314.2 y=33.32 sol=garder cle=lieu_r161_1
couchage_feutre 17391.5 18825.8 164.2 y=33.92 sol=garder cle=lieu_r161_2
cabane_marais_pilotis 17406.0 18844.0 244.2 y=34.85 sol=garder cle=lieu_r161_3
canoe_8 17397.6 18819.9 314.2 y=34.36 sol=garder cle=lieu_r161_4
epave_mangrove 17383.5 18154.3 119.7 y=22.65 sol=garder cle=lieu_r162_0
coffre_ferre 17399.7 18143.0 79.7 y=24.18 sol=garder cle=lieu_r162_1
tonneaux_port 17388.5 18182.6 79.7 y=24.58 sol=garder cle=lieu_r162_2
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
r142 campement feu -282 38.3 19320
r143 epave coffre 396 37.6 19285
r144 ruine vue 1645 45.6 18853
r145 sanctuaire récolte 2274 48.9 18655
r146 campement feu 3522 43.1 18212
r147 epave coffre 4193 32.8 18215
r148 ruine vue 5547 44.3 18192
r149 sanctuaire récolte 6215 56.4 18196
r150 belvedere vue 7749 59.2 18115
r151 campement habitant 9254 66.7 18630
r152 epave coffre 10001 34.2 18773
r153 sanctuaire feu 11445 37.9 18924
r154 pierre vue 12081 32.9 19123
r155 belvedere vue 13361 25.2 19570
r156 campement habitant 14017 28.4 19648
r157 epave coffre 15338 41.2 19878
r158 sanctuaire feu 15952 73.8 20129
r159 pierre vue 17075 35.4 20708
r160 belvedere vue 17411 20.3 20170
r161 campement habitant 17384 34.2 18833
r162 epave coffre 17399 22.6 18157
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
