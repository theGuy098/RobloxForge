-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_du_sel ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_du_sel n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_du_sel"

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
rocher_gres_bloc -16431.7 10887.9 359.1 y=42.75 sol=garder cle=lieu_r118_0
banc_pierre -16426.1 10912.5 159.1 y=40.53 sol=garder cle=lieu_r118_1
lanterne_pierre -16416.9 10910.7 339.1 y=40.16 sol=garder cle=lieu_r118_2
pilotis_groupe -17286.1 9447.8 104.9 y=62.30 sol=garder cle=lieu_r119_0
coffre_ferre -17278.7 9444.7 104.9 y=61.67 sol=garder cle=lieu_r119_2
menhir_incline -17639.3 8911.3 149.1 y=69.13 sol=garder cle=lieu_r120_0
banc_bois -17654.6 8899.9 189.1 y=69.03 sol=garder cle=lieu_r120_1
epave_barque_14 -18700.5 8170.1 3.7 y=80.83 sol=garder cle=lieu_r121_0
tonneaux_port -18696.7 8186.7 303.7 y=81.70 sol=garder cle=lieu_r121_1
coffre_ferre -18713.9 8168.1 333.7 y=80.39 sol=garder cle=lieu_r121_2
foyer_marmite -19033.7 7627.8 105.3 y=81.10 sol=garder cle=lieu_r122_0
couchage_feutre -19040.2 7619.2 175.3 y=79.70 sol=garder cle=lieu_r122_1
couchage_feutre -19033.9 7638.2 25.3 y=81.29 sol=garder cle=lieu_r122_2
canoe_8 -19039.1 7645.9 145.3 y=82.06 sol=garder cle=lieu_r122_4
caisses_port -19049.5 7615.5 105.3 y=79.05 sol=garder cle=lieu_r122_5
ancre_12 -19864.4 6886.9 34.7 y=75.03 sol=garder cle=lieu_r123_0
banc_pierre -19847.0 6897.8 194.7 y=80.53 sol=garder cle=lieu_r123_1
lanterne_pierre -19832.9 6884.8 14.7 y=77.80 sol=garder cle=lieu_r123_2
autel_route -20444.8 7069.2 199.3 y=111.93 sol=garder cle=lieu_r124_0
lanterne_bois -20455.0 7064.3 199.3 y=112.92 sol=garder cle=lieu_r124_1
lanterne_bois -20439.9 7059.0 199.3 y=111.67 sol=garder cle=lieu_r124_2
rocher_petit_a -20449.4 7077.1 199.3 y=110.96 sol=garder cle=lieu_r124_3
rocher_petit_a -20434.9 7073.1 289.3 y=110.34 sol=garder cle=lieu_r124_4
pilotis_groupe -21468.5 7819.0 53.1 y=92.87 sol=garder cle=lieu_r125_0
coffre_ferre -21458.5 7819.0 53.1 y=91.76 sol=garder cle=lieu_r125_2
menhir_incline -21876.6 8298.8 199.7 y=145.86 sol=garder cle=lieu_r126_0
banc_bois -21888.0 8296.5 239.7 y=145.45 sol=garder cle=lieu_r126_1
epave_barque_14 -22796.7 9202.8 111.7 y=26.47 sol=garder cle=lieu_r127_0
tonneaux_port -22782.1 9194.0 51.7 y=26.08 sol=garder cle=lieu_r127_1
coffre_ferre -22794.4 9216.1 81.7 y=26.69 sol=garder cle=lieu_r127_2
foyer_marmite -23082.9 9804.1 230.3 y=19.88 sol=garder cle=lieu_r128_0
couchage_feutre -23086.2 9814.3 300.3 y=19.40 sol=garder cle=lieu_r128_1
couchage_feutre -23074.2 9798.3 150.3 y=19.37 sol=garder cle=lieu_r128_2
canoe_8 -23064.9 9798.1 270.3 y=19.48 sol=garder cle=lieu_r128_4
caisses_port -23083.8 9824.0 230.3 y=20.05 sol=garder cle=lieu_r128_5
ancre_12 -23977.7 10802.1 79 y=17.59 sol=garder cle=lieu_r129_0
banc_pierre -23961.9 10795.3 239 y=16.56 sol=garder cle=lieu_r129_1
lanterne_pierre -23962.1 10785.8 59 y=16.97 sol=garder cle=lieu_r129_2
autel_route -24411.2 11287.1 225.2 y=9.17 sol=garder cle=lieu_r130_0
lanterne_bois -24422.5 11287.1 225.2 y=10.10 sol=garder cle=lieu_r130_1
lanterne_bois -24407.7 11279.3 225.2 y=9.20 sol=garder cle=lieu_r130_2
rocher_petit_a -24411.9 11296.3 225.2 y=9.10 sol=garder cle=lieu_r130_3
rocher_petit_a -24400.6 11286.4 315.2 y=8.44 sol=garder cle=lieu_r130_4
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
r118 belvedere vue -16429 42.8 10909
r119 ruine coffre -17275 62.3 9450
r120 pierre vue -17635 69.1 8904
r121 epave coffre -18711 80.8 8177
r122 campement feu -19029 81.1 7626
r123 belvedere vue -19851 75.0 6897
r124 sanctuaire feu -20447 111.9 7063
r125 ruine coffre -21460 92.9 7825
r126 pierre vue -21878 145.9 8295
r127 epave coffre -22787 26.5 9210
r128 campement feu -23083 19.9 9804
r129 belvedere vue -23966 17.6 10798
r130 sanctuaire feu -24415 9.2 11283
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
