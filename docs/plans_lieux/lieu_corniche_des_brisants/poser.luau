-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_corniche_des_brisants ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_corniche_des_brisants n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_corniche_des_brisants"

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
epave_barque_14 -27556.2 2552.9 193.3 y=44.32 sol=garder cle=lieu_r108_0
tonneaux_port -27570.8 2544.6 133.3 y=44.07 sol=garder cle=lieu_r108_1
coffre_ferre -27550.8 2560.1 163.3 y=44.33 sol=garder cle=lieu_r108_2
foyer_marmite -27400.9 3050.5 178 y=69.66 sol=garder cle=lieu_r109_0
couchage_feutre -27410.9 3049.2 248 y=70.54 sol=garder cle=lieu_r109_1
couchage_feutre -27382.2 3058.2 98 y=63.51 sol=garder cle=lieu_r109_2
canoe_8 -27390.1 3055.9 218 y=65.37 sol=garder cle=lieu_r109_4
caisses_port -27417.1 3057.0 178 y=70.11 sol=garder cle=lieu_r109_5
ancre_12 -27240.5 4325.9 287.6 y=26.18 sol=garder cle=lieu_r110_0
banc_pierre -27251.0 4339.5 87.6 y=25.80 sol=garder cle=lieu_r110_1
lanterne_pierre -27251.4 4347.5 267.6 y=25.15 sol=garder cle=lieu_r110_2
autel_route -27107.1 4985.0 126 y=3.78 sol=garder cle=lieu_r111_0
lanterne_bois -27105.3 4973.9 126 y=4.69 sol=garder cle=lieu_r111_1
lanterne_bois -27095.9 4986.8 126 y=4.53 sol=garder cle=lieu_r111_2
rocher_petit_a -27116.0 4982.9 126 y=3.23 sol=garder cle=lieu_r111_3
rocher_petit_a -27108.0 4995.6 216 y=3.15 sol=garder cle=lieu_r111_4
pilotis_groupe -26570.9 6234.2 302.4 y=8.54 sol=garder cle=lieu_r112_0
tas_planches -26577.8 6219.6 332.4 y=8.44 sol=garder cle=lieu_r112_1
coffre_ferre -26574.4 6243.6 302.4 y=8.70 sol=garder cle=lieu_r112_2
menhir_incline -26378.2 6886.7 90.1 y=38.65 sol=garder cle=lieu_r113_0
banc_bois -26372.2 6876.7 130.1 y=38.29 sol=garder cle=lieu_r113_1
epave_barque_14 -25712.3 8100.4 338.7 y=15.65 sol=garder cle=lieu_r114_0
tonneaux_port -25715.9 8117.1 278.7 y=15.99 sol=garder cle=lieu_r114_1
coffre_ferre -25723.6 8093.0 308.7 y=14.99 sol=garder cle=lieu_r114_2
foyer_marmite -25756.5 8800.9 109.6 y=16.67 sol=garder cle=lieu_r115_0
couchage_feutre -25763.7 8792.8 179.6 y=15.31 sol=garder cle=lieu_r115_1
couchage_feutre -25756.0 8811.3 29.6 y=15.99 sol=garder cle=lieu_r115_2
tente_toile_a -25773.5 8806.9 109.6 y=15.92 sol=garder cle=lieu_r115_3
canoe_8 -25758.9 8824.0 149.6 y=15.21 sol=garder cle=lieu_r115_4
caisses_port -25774.9 8785.1 109.6 y=15.00 sol=garder cle=lieu_r115_5
ancre_12 -25735.3 10177.9 290 y=17.27 sol=garder cle=lieu_r116_0
banc_pierre -25745.3 10191.9 90 y=17.38 sol=garder cle=lieu_r116_1
lanterne_pierre -25740.3 10199.9 270 y=17.43 sol=garder cle=lieu_r116_2
autel_route -25725.6 10890.2 108.8 y=13.03 sol=garder cle=lieu_r117_0
lanterne_bois -25720.6 10880.1 108.8 y=13.52 sol=garder cle=lieu_r117_1
lanterne_bois -25715.5 10895.2 108.8 y=12.80 sol=garder cle=lieu_r117_2
rocher_petit_a -25733.6 10885.6 108.8 y=13.06 sol=garder cle=lieu_r117_3
rocher_petit_a -25729.7 10900.1 198.8 y=12.02 sol=garder cle=lieu_r117_4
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
r108 epave coffre -27547 44.3 2545
r109 campement feu -27401 69.7 3046
r110 belvedere vue -27249 26.2 4336
r111 sanctuaire feu -27102 3.8 4982
r112 ruine coffre -26579 8.5 6240
r113 pierre vue -26374 38.6 6887
r114 epave coffre -25724 15.7 8102
r115 campement feu -25757 16.7 8801
r116 belvedere vue -25743 17.3 10188
r117 sanctuaire feu -25720 13.0 10888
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
