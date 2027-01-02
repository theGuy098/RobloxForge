-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_mer_de_sable ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_mer_de_sable n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_mer_de_sable"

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
banc_pierre 1421.8 21377.8 12.8 y=301.63 sol=garder cle=lieu_mer_de_sable_1_0
lanterne_pierre 4516.7 25410.8 207.9 y=111.95 sol=garder cle=lieu_mer_de_sable_2_0
cactus_colonne 4536.2 25402.8 207.9 y=113.13 sol=garder cle=lieu_mer_de_sable_2_1
jarres_provisions 2029.4 18033.0 5.3 y=42.59 sol=garder cle=lieu_mer_de_sable_3_0
rocher_petit_a 2038.1 18030.2 5.3 y=42.92 sol=garder cle=lieu_mer_de_sable_3_1
ruine_escalier_sable -4923.5 17619.9 320.5 y=44.59 sol=garder cle=lieu_mer_de_sable_4_0
menhir_grave 8879.0 25240.0 174.5 y=164.78 sol=garder cle=lieu_mer_de_sable_5_0
tente_toile_a -1309.3 27392.0 181.7 y=21.19 sol=garder cle=lieu_mer_de_sable_6_0
foyer_marmite -1309.8 27377.0 181.7 y=20.23 sol=garder cle=lieu_mer_de_sable_6_1
caisses_port -1324.0 27370.4 181.7 y=19.73 sol=garder cle=lieu_mer_de_sable_6_2
foyer_marmite -13975.0 18029.8 153 y=75.22 sol=garder cle=lieu_mer_de_sable_7_0
sel_cubes -13985.2 18019.0 153 y=75.75 sol=garder cle=lieu_mer_de_sable_7_1
sel_cubes -13960.7 18032.6 243 y=73.52 sol=garder cle=lieu_mer_de_sable_7_2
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
mer_de_sable_1 vue vue 1420 301.6 21370
mer_de_sable_2 vue vue 4520 112.0 25400
mer_de_sable_3 secret secret 2030 42.6 18040
mer_de_sable_4 ruine ruine -4940 44.6 17640
mer_de_sable_5 tombe tombe 8880 164.8 25230
mer_de_sable_6 campement campement -1310 21.2 27370
mer_de_sable_7 campement campement -13970 75.2 18020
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
