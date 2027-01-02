-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_sentier_du_dernier_feu ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_sentier_du_dernier_feu n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_sentier_du_dernier_feu"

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
autel_route -5795.9 -702.1 143.7 y=105.54 sol=garder cle=lieu_r216_0
lanterne_bois -5804.1 -704.5 143.7 y=106.23 sol=garder cle=lieu_r216_1
lanterne_bois -5791.2 -695.0 143.7 y=104.44 sol=garder cle=lieu_r216_2
Buisson_rosier_sauvage_01 -5807.2 -696.8 143.7 y=104.84 sol=garder cle=lieu_r216_3
Buisson_aubepine_01 -5797.4 -688.3 143.7 y=103.24 sol=garder cle=lieu_r216_4
mur_eboule -6290.7 -1231.1 290.8 y=99.43 sol=garder cle=lieu_r217_0
coffre_ferre -6306.0 -1231.7 300.8 y=100.68 sol=garder cle=lieu_r217_1
colonne_tombee -6261.0 -1200.6 320.8 y=102.68 sol=garder cle=lieu_r217_2
lueurs_pierre_levee -6856.3 -1773.7 137.6 y=99.91 sol=garder cle=lieu_r218_0
banc_bois -6859.7 -1784.9 177.6 y=99.49 sol=garder cle=lieu_r218_1
Buisson_aubepine_01 -6851.6 -1764.0 137.6 y=100.73 sol=garder cle=lieu_r218_2
obelisque_balise -8049.9 -2526.6 330.9 y=78.68 sol=garder cle=lieu_r219_0
lanterne_bois -8042.5 -2513.3 330.9 y=79.17 sol=garder cle=lieu_r219_1
lanterne_bois -8065.2 -2525.9 330.9 y=78.11 sol=garder cle=lieu_r219_2
tertre_cairn -8067.7 -2550.2 330.9 y=76.70 sol=garder cle=lieu_r219_3
enclos_steppe -8627.5 -2832.9 141.2 y=64.89 sol=garder cle=lieu_r220_0
charrette -8636.5 -2869.6 171.2 y=66.24 sol=garder cle=lieu_r220_2
menhir_grave -9326.7 -3916.0 266.3 y=71.91 sol=garder cle=lieu_r221_0
banc_bois -9333.3 -3906.4 306.3 y=72.22 sol=garder cle=lieu_r221_1
cactus_colonne -9314.7 -3931.2 266.3 y=73.69 sol=garder cle=lieu_r221_2
rocher_gres_bloc -9489.3 -4547.0 98.8 y=87.43 sol=garder cle=lieu_r222_0
banc_pierre -9476.8 -4558.8 258.8 y=89.19 sol=garder cle=lieu_r222_1
lanterne_pierre -9475.2 -4566.6 78.8 y=89.45 sol=garder cle=lieu_r222_2
cabane_trappeur_a -9109.1 -5776.0 83 y=99.15 sol=garder cle=lieu_r223_0
tas_de_bois -9101.0 -5793.2 173 y=97.58 sol=garder cle=lieu_r223_1
souche_fendue -9099.4 -5756.7 83 y=97.54 sol=garder cle=lieu_r223_2
cercle_fees_pierres -8943.7 -6397.4 85.5 y=106.12 sol=garder cle=lieu_r224_0
lanterne_pierre -8929.1 -6416.3 85.5 y=105.40 sol=garder cle=lieu_r224_1
arche_brisee -9115.7 -7658.0 295.3 y=63.12 sol=garder cle=lieu_r225_0
coffre_ferre -9129.7 -7654.7 295.3 y=62.53 sol=garder cle=lieu_r225_1
champi_petit_amas -9108.7 -7633.7 295.3 y=62.71 sol=garder cle=lieu_r225_2
cercle_fees_champignons -9372.3 -8255.9 88.4 y=56.68 sol=garder cle=lieu_r226_0
banc_bois -9353.7 -8277.4 118.4 y=58.76 sol=garder cle=lieu_r226_1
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
r216 sanctuaire feu -5792 105.5 -707
r217 ruine coffre -6304 99.4 -1226
r218 pierre vue -6854 99.9 -1777
r219 sanctuaire feu -8053 78.7 -2521
r220 ferme récolte -8608 64.9 -2857
r221 pierre vue -9331 71.9 -3916
r222 belvedere vue -9480 87.4 -4555
r223 ferme habitant -9091 99.2 -5774
r224 sanctuaire récolte -8924 106.1 -6396
r225 ruine coffre -9128 63.1 -7652
r226 champignons récolte -9352 56.7 -8255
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
