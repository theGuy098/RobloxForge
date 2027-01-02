-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_de_l_est ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_de_l_est n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_de_l_est"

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
lueurs_pierre_levee 2907.0 -1192.2 216.3 y=126.00 sol=garder cle=lieu_r91_0
banc_bois 2898.4 -1187.1 256.3 y=126.69 sol=garder cle=lieu_r91_1
Buisson_aubepine_01 2917.5 -1194.9 216.3 y=125.00 sol=garder cle=lieu_r91_2
epouvantail_a 3397.1 -1604.1 46.1 y=112.34 sol=garder cle=lieu_r92_0
gerbes_ble 3404.2 -1602.8 66.1 y=111.78 sol=garder cle=lieu_r92_1
gerbes_ble 3394.5 -1595.5 16.1 y=111.82 sol=garder cle=lieu_r92_2
bottes_foin 3381.8 -1593.9 46.1 y=111.08 sol=garder cle=lieu_r92_3
charrette_foin 3412.4 -1619.9 116.1 y=108.99 sol=garder cle=lieu_r92_4
rocher_moyen_a 4492.1 -2314.4 251.1 y=108.11 sol=garder cle=lieu_r93_0
banc_pierre 4479.4 -2306.7 51.1 y=108.44 sol=garder cle=lieu_r93_1
lanterne_pierre 4474.4 -2300.5 231.1 y=108.08 sol=garder cle=lieu_r93_2
foyer_marmite 4938.3 -2748.0 31.3 y=136.04 sol=garder cle=lieu_r94_0
couchage_feutre 4944.7 -2756.6 101.3 y=136.35 sol=garder cle=lieu_r94_1
couchage_feutre 4928.2 -2745.4 311.3 y=134.51 sol=garder cle=lieu_r94_2
tas_de_bois 4932.7 -2761.0 31.3 y=136.82 sol=garder cle=lieu_r94_3
charrette 4918.4 -2749.9 91.3 y=134.95 sol=garder cle=lieu_r94_4
foyer_marmite 5824.8 -3631.0 216.5 y=117.95 sol=garder cle=lieu_r95_0
hamac_liane 5817.4 -3624.2 296.5 y=119.99 sol=garder cle=lieu_r95_1
hamac_liane 5834.8 -3635.9 146.5 y=116.22 sol=garder cle=lieu_r95_2
arche_temple 6145.9 -4188.3 68.7 y=78.16 sol=garder cle=lieu_r96_0
coffre_peint 6163.1 -4177.3 68.7 y=78.81 sol=garder cle=lieu_r96_1
colonnes_ruinees 6115.6 -4151.8 88.7 y=81.74 sol=garder cle=lieu_r96_2
idole_geante 6858.0 -5264.7 240.9 y=80.78 sol=garder cle=lieu_r97_0
brasero 6836.4 -5263.0 240.9 y=79.47 sol=garder cle=lieu_r97_1
brasero 6848.1 -5283.9 240.9 y=79.79 sol=garder cle=lieu_r97_2
terrasse_bambou_a 7291.7 -5756.6 17.1 y=79.47 sol=garder cle=lieu_r98_0
jarres_provisions 7312.8 -5728.6 17.1 y=83.76 sol=garder cle=lieu_r98_1
banc_bois 7289.9 -5721.5 177.1 y=82.30 sol=garder cle=lieu_r98_2
lanterne_pierre 8319.8 -6411.6 184.1 y=145.64 sol=garder cle=lieu_r99_0
banc_bois 8309.0 -6422.9 224.1 y=142.80 sol=garder cle=lieu_r99_1
foyer_marmite 8916.9 -6677.5 352.6 y=170.23 sol=garder cle=lieu_r100_0
hamac_liane 8929.0 -6693.1 72.6 y=173.00 sol=garder cle=lieu_r100_1
hamac_liane 8906.9 -6685.9 282.6 y=168.74 sol=garder cle=lieu_r100_2
arche_temple 10112.5 -7079.2 0.5 y=94.33 sol=garder cle=lieu_r101_0
coffre_peint 10108.6 -7059.1 0.5 y=98.36 sol=garder cle=lieu_r101_1
colonnes_ruinees 10071.4 -7084.8 20.5 y=94.81 sol=garder cle=lieu_r101_2
idole_geante 10730.4 -6860.4 165.6 y=102.87 sol=garder cle=lieu_r102_0
brasero 10723.2 -6880.9 165.6 y=99.60 sol=garder cle=lieu_r102_1
brasero 10753.0 -6863.9 165.6 y=102.31 sol=garder cle=lieu_r102_2
terrasse_bambou_a 12024.5 -6857.8 172.2 y=110.65 sol=garder cle=lieu_r103_0
jarres_provisions 12025.8 -6888.9 172.2 y=110.71 sol=garder cle=lieu_r103_1
banc_bois 12048.1 -6874.8 332.2 y=108.55 sol=garder cle=lieu_r103_2
lanterne_pierre 12708.0 -6950.9 334.5 y=144.77 sol=garder cle=lieu_r104_0
banc_bois 12716.6 -6945.7 14.5 y=146.88 sol=garder cle=lieu_r104_1
champi_petit_amas 12697.9 -6962.3 334.5 y=142.20 sol=garder cle=lieu_r104_2
foyer_marmite 14067.9 -6304.8 144.8 y=143.39 sol=garder cle=lieu_r105_0
hamac_liane 14060.3 -6302.7 224.8 y=144.19 sol=garder cle=lieu_r105_1
hamac_liane 14072.9 -6292.7 74.8 y=143.68 sol=garder cle=lieu_r105_2
tronc_couche_a 14053.5 -6284.3 144.8 y=144.36 sol=garder cle=lieu_r105_3
lanterne_pierre 15501.0 -6089.6 36.4 y=288.37 sol=garder cle=lieu_r106_0
banc_bois 15509.7 -6094.7 76.4 y=289.68 sol=garder cle=lieu_r106_1
champi_petit_amas 15483.2 -6090.1 36.4 y=288.43 sol=garder cle=lieu_r106_2
foyer_marmite 16168.9 -6080.1 173.4 y=373.80 sol=garder cle=lieu_r107_0
hamac_liane 16158.3 -6075.3 253.4 y=372.97 sol=garder cle=lieu_r107_1
hamac_liane 16179.0 -6071.9 103.4 y=373.97 sol=garder cle=lieu_r107_2
tronc_couche_a 16166.0 -6055.3 173.4 y=372.09 sol=garder cle=lieu_r107_3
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
r91 pierre vue 2905 126.0 -1195
r92 champ récolte 3407 112.3 -1594
r93 belvedere vue 4480 108.1 -2312
r94 campement feu 4938 136.0 -2748
r95 campement feu 5822 118.0 -3635
r96 ruine coffre 6165 78.2 -4181
r97 sanctuaire vue 6842 80.8 -5273
r98 ferme récolte 7301 79.5 -5725
r99 pierre vue 8319 145.6 -6427
r100 campement feu 8917 170.2 -6678
r101 ruine coffre 10113 94.3 -7059
r102 sanctuaire vue 10735 102.9 -6878
r103 ferme récolte 12038 110.7 -6887
r104 pierre vue 12706 144.8 -6947
r105 campement feu 14068 143.4 -6305
r106 pierre vue 15503 288.4 -6086
r107 campement feu 16169 373.8 -6080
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
