-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_du_fer ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_du_fer n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_du_fer"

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
foyer_marmite 15004.7 8800.3 151.5 y=470.09 sol=garder cle=lieu_r184_0
couchage_feutre 15012.1 8807.7 71.5 y=467.36 sol=garder cle=lieu_r184_2
canoe_8 15017.7 8814.1 221.5 y=465.07 sol=garder cle=lieu_r184_4
foyer_marmite 15652.7 8921.7 313.4 y=373.11 sol=garder cle=lieu_r185_0
couchage_feutre 15662.4 8926.3 23.4 y=371.50 sol=garder cle=lieu_r185_1
canoe_8 15641.0 8908.0 23.4 y=376.56 sol=garder cle=lieu_r185_4
autel_route 16801.0 8451.8 47.6 y=196.95 sol=garder cle=lieu_r186_0
brasero 16810.8 8449.9 47.6 y=197.22 sol=garder cle=lieu_r186_1
brasero 16800.0 8461.7 47.6 y=197.51 sol=garder cle=lieu_r186_2
ossements_brules 17231.9 7937.9 257.2 y=133.14 sol=garder cle=lieu_r187_0
banc_pierre 17213.3 7933.7 77.2 y=133.09 sol=garder cle=lieu_r187_1
rocher_basalte_bloc 18065.2 6880.5 74.6 y=85.17 sol=garder cle=lieu_r188_0
banc_pierre 18085.6 6877.8 234.6 y=84.22 sol=garder cle=lieu_r188_1
lanterne_pierre 18086.1 6868.4 54.6 y=84.47 sol=garder cle=lieu_r188_2
foyer_marmite 18507.7 6346.6 235.1 y=53.86 sol=garder cle=lieu_r189_0
couchage_feutre 18505.2 6357.1 305.1 y=52.46 sol=garder cle=lieu_r189_1
couchage_feutre 18515.8 6340.1 155.1 y=53.39 sol=garder cle=lieu_r189_2
fumerolle_double 18527.3 6360.4 235.1 y=52.18 sol=garder cle=lieu_r189_3
jarres_provisions 18509.5 6365.0 235.1 y=52.84 sol=garder cle=lieu_r189_4
mur_eboule 18792.8 5038.1 98.7 y=59.90 sol=garder cle=lieu_r190_0
coffre_ferre 18809.3 5040.7 98.7 y=62.62 sol=garder cle=lieu_r190_1
tronc_calcine_a 18795.7 5064.0 98.7 y=58.80 sol=garder cle=lieu_r190_2
obsidienne_dalle 18910.8 4378.8 108.3 y=82.70 sol=garder cle=lieu_r191_0
tronc_petrifie_a 18914.2 4414.5 108.3 y=82.08 sol=garder cle=lieu_r191_2
autel_route 19518.2 3167.6 45 y=86.73 sol=garder cle=lieu_r192_0
brasero 19528.1 3166.1 45 y=87.62 sol=garder cle=lieu_r192_1
brasero 19516.8 3177.5 45 y=86.61 sol=garder cle=lieu_r192_2
rocher_basalte_bloc 19505.4 3154.8 45 y=86.16 sol=garder cle=lieu_r192_3
ossements_brules 20031.3 2739.5 203.2 y=152.05 sol=garder cle=lieu_r193_0
banc_pierre 20017.2 2719.4 23.2 y=153.78 sol=garder cle=lieu_r193_1
rocher_basalte_bloc 20580.2 1498.9 277.2 y=61.87 sol=garder cle=lieu_r194_0
banc_pierre 20556.5 1517.1 77.2 y=62.22 sol=garder cle=lieu_r194_1
lanterne_pierre 20565.5 1527.3 257.2 y=64.99 sol=garder cle=lieu_r194_2
foyer_marmite 20515.5 823.9 272.4 y=78.92 sol=garder cle=lieu_r195_0
couchage_feutre 20519.9 833.7 342.4 y=78.69 sol=garder cle=lieu_r195_1
couchage_feutre 20518.1 813.7 192.4 y=79.30 sol=garder cle=lieu_r195_2
fumerolle_double 20539.5 822.9 272.4 y=77.04 sol=garder cle=lieu_r195_3
jarres_provisions 20528.0 837.3 272.4 y=78.47 sol=garder cle=lieu_r195_4
mur_eboule 20601.3 -448.7 65.5 y=41.22 sol=garder cle=lieu_r196_0
coffre_ferre 20613.8 -437.5 65.5 y=41.31 sol=garder cle=lieu_r196_1
tronc_calcine_a 20594.1 -423.4 65.5 y=40.00 sol=garder cle=lieu_r196_2
obsidienne_dalle 20760.5 -1087.3 248.9 y=46.79 sol=garder cle=lieu_r197_0
tronc_petrifie_a 20785.7 -1124.8 248.9 y=42.35 sol=garder cle=lieu_r197_2
autel_route 21692.9 -1881.7 26.7 y=34.98 sol=garder cle=lieu_r198_0
brasero 21697.8 -1889.8 26.7 y=33.09 sol=garder cle=lieu_r198_1
brasero 21683.9 -1870.5 26.7 y=36.73 sol=garder cle=lieu_r198_2
rocher_basalte_bloc 21684.8 -1897.8 26.7 y=32.48 sol=garder cle=lieu_r198_3
epave_mangrove 22267.7 -2287.4 279.1 y=34.95 sol=garder cle=lieu_r199_0
coffre_ferre 22236.1 -2279.4 239.1 y=40.04 sol=garder cle=lieu_r199_1
tonneaux_port 22260.6 -2312.6 239.1 y=34.63 sol=garder cle=lieu_r199_2
foyer_marmite 22065.0 -3482.9 142.9 y=71.28 sol=garder cle=lieu_r200_0
couchage_feutre 22057.6 -3489.7 212.9 y=69.75 sol=garder cle=lieu_r200_1
couchage_feutre 22071.1 -3474.4 62.9 y=70.61 sol=garder cle=lieu_r200_2
jarres_provisions 22049.6 -3485.7 142.9 y=69.21 sol=garder cle=lieu_r200_4
mur_eboule 21597.8 -3993.6 321.1 y=60.40 sol=garder cle=lieu_r201_0
coffre_ferre 21583.8 -3984.3 321.1 y=61.41 sol=garder cle=lieu_r201_1
tronc_calcine_a 21578.1 -4010.7 321.1 y=63.67 sol=garder cle=lieu_r201_2
obsidienne_dalle 20281.7 -4204.2 182.9 y=56.03 sol=garder cle=lieu_r202_0
tronc_petrifie_a 20312.9 -4200.7 182.9 y=54.41 sol=garder cle=lieu_r202_2
autel_route 19614.2 -4338.2 336 y=96.32 sol=garder cle=lieu_r203_0
brasero 19606.9 -4341.4 336 y=94.85 sol=garder cle=lieu_r203_2
foyer_marmite 18415.1 -4877.6 109.6 y=192.09 sol=garder cle=lieu_r204_0
couchage_feutre 18407.9 -4885.7 179.6 y=192.99 sol=garder cle=lieu_r204_1
couchage_feutre 18415.6 -4867.2 29.6 y=189.92 sol=garder cle=lieu_r204_2
jarres_provisions 18399.0 -4886.7 109.6 y=194.67 sol=garder cle=lieu_r204_4
mur_eboule 18034.0 -5220.7 254.7 y=285.25 sol=garder cle=lieu_r205_0
coffre_ferre 18019.9 -5229.8 254.7 y=285.73 sol=garder cle=lieu_r205_1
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
r184 campement habitant 15001 470.1 8788
r185 campement habitant 15653 373.1 8922
r186 sanctuaire feu 16805 196.9 8456
r187 ossements vue 17215 133.1 7934
r188 belvedere vue 18082 85.2 6880
r189 campement feu 18508 53.9 6347
r190 ruine coffre 18809 59.9 5036
r191 pierre vue 18925 82.7 4374
r192 sanctuaire feu 19522 86.7 3172
r193 ossements vue 20018 152.1 2721
r194 belvedere vue 20559 61.9 1514
r195 campement feu 20515 78.9 824
r196 ruine coffre 20616 41.2 -442
r197 pierre vue 20752 46.8 -1100
r198 sanctuaire feu 21696 35.0 -1876
r199 epave coffre 22242 35.0 -2292
r200 campement feu 22068 71.3 -3487
r201 ruine coffre 21588 60.4 -3981
r202 pierre vue 20281 56.0 -4213
r203 sanctuaire feu 19610 96.3 -4328
r204 campement feu 18415 192.1 -4878
r205 ruine coffre 18019 285.2 -5225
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
