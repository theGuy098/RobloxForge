-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_du_midi ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_du_midi n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_du_midi"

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
epouvantail_a -3572.9 6868.8 230.5 y=58.05 sol=garder cle=lieu_r4_0
gerbes_ble -3562.4 6867.1 200.5 y=58.65 sol=garder cle=lieu_r4_2
bottes_foin -3558.4 6857.4 230.5 y=58.64 sol=garder cle=lieu_r4_3
rocher_moyen_a -4414.8 7749.3 98.9 y=54.35 sol=garder cle=lieu_r5_0
banc_pierre -4397.4 7738.5 258.9 y=59.99 sol=garder cle=lieu_r5_1
lanterne_pierre -4400.7 7729.7 78.9 y=58.30 sol=garder cle=lieu_r5_2
foyer_marmite -4359.6 8408.0 286.5 y=61.11 sol=garder cle=lieu_r6_0
couchage_feutre -4353.6 8407.2 356.5 y=61.66 sol=garder cle=lieu_r6_1
autel_route -4248.6 9686.8 62.4 y=56.24 sol=garder cle=lieu_r7_0
lanterne_bois -4237.9 9683.4 62.4 y=60.10 sol=garder cle=lieu_r7_1
mur_eboule -4465.2 10325.7 214.3 y=81.90 sol=garder cle=lieu_r8_0
coffre_ferre -4468.1 10310.8 224.3 y=80.40 sol=garder cle=lieu_r8_1
lueurs_pierre_levee -4662.0 11532.4 294.4 y=81.12 sol=garder cle=lieu_r9_0
banc_bois -4657.9 11541.5 334.4 y=81.36 sol=garder cle=lieu_r9_1
Buisson_aubepine_01 -4667.0 11523.7 294.4 y=81.09 sol=garder cle=lieu_r9_2
epouvantail_a -4333.9 12159.2 274.1 y=81.52 sol=garder cle=lieu_r10_0
gerbes_ble -4339.2 12168.6 294.1 y=81.48 sol=garder cle=lieu_r10_1
gerbes_ble -4338.4 12151.5 244.1 y=81.82 sol=garder cle=lieu_r10_2
foyer_marmite -4481.8 13493.9 90 y=78.48 sol=garder cle=lieu_r11_0
couchage_feutre -4480.8 13483.9 160 y=78.58 sol=garder cle=lieu_r11_1
couchage_feutre -4479.8 13503.9 10 y=78.67 sol=garder cle=lieu_r11_2
jarres_provisions -4486.8 13503.9 90 y=78.14 sol=garder cle=lieu_r11_4
ruine_arche_sable -4440.6 14131.2 303.7 y=80.66 sol=garder cle=lieu_r12_0
banc_pierre -4463.6 14145.4 123.7 y=76.60 sol=garder cle=lieu_r12_2
foyer_marmite -4084.7 15432.0 97.9 y=78.20 sol=garder cle=lieu_r13_0
couchage_feutre -4090.7 15417.7 167.9 y=76.69 sol=garder cle=lieu_r13_1
couchage_feutre -4086.3 15442.4 17.9 y=78.15 sol=garder cle=lieu_r13_2
carcasse_chariot_a -4054.9 16102.7 134.5 y=76.22 sol=garder cle=lieu_r14_0
coffre_peint -4041.1 16087.6 94.5 y=76.64 sol=garder cle=lieu_r14_1
jarres_provisions -4036.9 16115.3 124.5 y=76.85 sol=garder cle=lieu_r14_2
ruine_arche_sable -3975.1 17446.2 121.6 y=50.22 sol=garder cle=lieu_r15_0
banc_pierre -3963.9 17429.9 301.6 y=55.01 sol=garder cle=lieu_r15_2
obelisque_brise -3661.4 18027.1 301.5 y=51.24 sol=garder cle=lieu_r16_0
cactus_colonne -3638.8 18044.8 301.5 y=52.53 sol=garder cle=lieu_r16_2
foyer_marmite -3462.9 19359.1 102.8 y=54.10 sol=garder cle=lieu_r17_0
couchage_feutre -3469.0 19350.2 172.8 y=52.26 sol=garder cle=lieu_r17_1
couchage_feutre -3463.6 19369.5 22.8 y=54.49 sol=garder cle=lieu_r17_2
jarres_provisions -3470.4 19371.1 102.8 y=53.76 sol=garder cle=lieu_r17_4
carcasse_chariot_a -3003.7 19855.5 187.1 y=39.05 sol=garder cle=lieu_r18_0
coffre_peint -3010.0 19839.4 147.1 y=39.44 sol=garder cle=lieu_r18_1
jarres_provisions -2985.4 19853.0 177.1 y=39.42 sol=garder cle=lieu_r18_2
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
r4 champ récolte -3584 58.0 6860
r5 belvedere vue -4400 54.4 7742
r6 campement feu -4371 61.1 8402
r7 sanctuaire feu -4240 56.2 9702
r8 ruine coffre -4473 81.9 10314
r9 pierre vue -4670 81.1 11536
r10 champ récolte -4348 81.5 12160
r11 campement feu -4477 78.5 13494
r12 ruine vue -4466 80.7 14138
r13 campement feu -4085 78.2 15432
r14 epave coffre -4036 76.2 16101
r15 ruine vue -3961 50.2 17438
r16 pierre vue -3665 51.2 18029
r17 campement feu -3463 54.1 19359
r18 epave coffre -2996 39.0 19844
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
