-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_du_gel ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_du_gel n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_du_gel"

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
foyer_marmite -858.7 -12302.7 264.2 y=54.65 sol=garder cle=lieu_r163_0
couchage_feutre -855.7 -12292.4 334.2 y=54.31 sol=garder cle=lieu_r163_1
couchage_feutre -854.7 -12312.4 184.2 y=54.79 sol=garder cle=lieu_r163_2
abri_voyageur -842.8 -12301.1 264.2 y=54.63 sol=garder cle=lieu_r163_3
tas_de_bois -846.9 -12319.7 354.2 y=54.66 sol=garder cle=lieu_r163_4
menhir_grave -613.8 -12897.9 40.2 y=64.21 sol=garder cle=lieu_r164_0
banc_bois -598.5 -12902.9 80.2 y=66.05 sol=garder cle=lieu_r164_1
cabane_trappeur_a 187.0 -13971.9 238.7 y=83.54 sol=garder cle=lieu_r165_0
tas_de_bois 172.5 -13959.6 328.7 y=82.22 sol=garder cle=lieu_r165_1
souche_fendue 186.1 -13993.5 238.7 y=83.59 sol=garder cle=lieu_r165_2
arche_brisee 524.4 -14557.0 247.8 y=146.12 sol=garder cle=lieu_r166_0
champi_petit_amas 518.1 -14528.2 247.8 y=144.32 sol=garder cle=lieu_r166_2
foyer_marmite 318.6 -15746.9 309 y=265.10 sol=garder cle=lieu_r167_0
couchage_feutre 328.0 -15741.7 19 y=263.19 sol=garder cle=lieu_r167_1
couchage_feutre 314.6 -15756.6 229 y=266.41 sol=garder cle=lieu_r167_2
menhir_grave 171.4 -16352.8 293.6 y=371.20 sol=garder cle=lieu_r168_0
banc_bois 167.9 -16345.8 333.6 y=370.32 sol=garder cle=lieu_r168_1
foyer_marmite 671.9 -17832.2 331.8 y=234.58 sol=garder cle=lieu_r169_0
couchage_feutre 679.8 -17825.7 41.8 y=235.49 sol=garder cle=lieu_r169_1
couchage_feutre 661.7 -17834.3 251.8 y=233.25 sol=garder cle=lieu_r169_2
tas_de_bois 655.2 -17843.4 61.8 y=232.41 sol=garder cle=lieu_r169_4
cairn_grand -84.9 -18996.6 119.7 y=85.90 sol=garder cle=lieu_r170_0
lanterne_bois -81.9 -19007.5 119.7 y=84.83 sol=garder cle=lieu_r170_1
lanterne_bois -74.0 -18993.6 119.7 y=85.50 sol=garder cle=lieu_r170_2
cairn_petit -93.6 -19007.7 119.7 y=85.37 sol=garder cle=lieu_r170_3
cairn_petit -80.6 -18982.9 159.7 y=85.87 sol=garder cle=lieu_r170_4
cairn_grand -12.1 -19670.4 273.3 y=77.82 sol=garder cle=lieu_r171_0
banc_bois -17.5 -19660.1 313.3 y=77.81 sol=garder cle=lieu_r171_1
serac_petit -16.0 -19686.3 273.3 y=76.19 sol=garder cle=lieu_r171_2
serac_petit 552.7 -20784.0 46.6 y=50.21 sol=garder cle=lieu_r172_0
banc_pierre 569.7 -20781.3 206.6 y=49.33 sol=garder cle=lieu_r172_1
lanterne_pierre 574.6 -20789.3 26.6 y=49.32 sol=garder cle=lieu_r172_2
foyer_marmite 1200.5 -20991.9 201.8 y=34.91 sol=garder cle=lieu_r173_0
couchage_feutre 1192.7 -20984.5 271.8 y=35.19 sol=garder cle=lieu_r173_1
couchage_feutre 1210.9 -20992.8 121.8 y=34.55 sol=garder cle=lieu_r173_2
tas_de_bois 1222.0 -20991.9 291.8 y=34.57 sol=garder cle=lieu_r173_4
cairn_grand 2423.4 -21526.0 37.7 y=25.24 sol=garder cle=lieu_r174_0
lanterne_bois 2434.7 -21524.6 37.7 y=27.11 sol=garder cle=lieu_r174_1
lanterne_bois 2422.0 -21514.8 37.7 y=26.29 sol=garder cle=lieu_r174_2
cairn_petit 2433.3 -21536.2 37.7 y=26.92 sol=garder cle=lieu_r174_3
cairn_petit 2410.5 -21519.8 77.7 y=24.18 sol=garder cle=lieu_r174_4
epave_proue 2997.3 -21862.3 102.4 y=36.48 sol=garder cle=lieu_r175_0
coffre_ferre 3034.1 -21858.5 32.4 y=34.54 sol=garder cle=lieu_r175_1
bloc_glace_petit 2998.2 -21840.4 32.4 y=34.92 sol=garder cle=lieu_r175_2
cairn_grand 4191.8 -22201.2 348 y=5.24 sol=garder cle=lieu_r176_0
banc_bois 4200.3 -22193.2 28 y=5.39 sol=garder cle=lieu_r176_1
serac_petit 4177.8 -22212.3 348 y=5.16 sol=garder cle=lieu_r176_2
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
r163 campement feu -859 54.6 -12303
r164 pierre vue -611 64.2 -12895
r165 ferme habitant 172 83.5 -13981
r166 ruine coffre 511 146.1 -14562
r167 campement feu 319 265.1 -15747
r168 pierre vue 166 371.2 -16356
r169 campement habitant 667 234.6 -17822
r170 sanctuaire feu -80 85.9 -19000
r171 pierre vue -27 77.8 -19670
r172 belvedere vue 565 50.2 -20781
r173 campement habitant 1200 34.9 -20992
r174 sanctuaire feu 2427 25.2 -21521
r175 epave coffre 3019 36.5 -21844
r176 pierre vue 4191 5.2 -22197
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
