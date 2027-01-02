-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_trouvailles_confins_brises ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_trouvailles_confins_brises n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_trouvailles_confins_brises"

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
banc_pierre -27225.7 -10225.6 225.2 y=211.19 sol=garder cle=lieu_confins_brises_1_0
rocher_granit_dalle -27208.7 -10239.8 45.2 y=209.42 sol=garder cle=lieu_confins_brises_1_1
monolithe_runique -18968.1 -11738.8 348.1 y=256.06 sol=garder cle=lieu_confins_brises_2_0
arbre_tordu_a -18981.3 -11739.5 348.1 y=255.13 sol=garder cle=lieu_confins_brises_2_1
charrette -11702.6 -25666.0 104.6 y=33.02 sol=garder cle=lieu_confins_brises_3_0
rocher_petit_a -11690.7 -25672.5 64.6 y=31.41 sol=garder cle=lieu_confins_brises_3_1
tronc_petrifie_a -15085.7 -22443.6 112.1 y=68.06 sol=garder cle=lieu_confins_brises_4_0
bouclier_plante -15086.6 -22461.6 132.1 y=70.85 sol=garder cle=lieu_confins_brises_4_1
foyer_marmite -10428.0 -21000.7 84.8 y=49.72 sol=garder cle=lieu_confins_brises_5_0
rocher_petit_a -10428.2 -21009.8 84.8 y=50.58 sol=garder cle=lieu_confins_brises_5_1
rocher_petit_a -10429.8 -20991.8 174.8 y=48.92 sol=garder cle=lieu_confins_brises_5_2
etendard_dechire -10448.1 -21011.6 84.8 y=53.98 sol=garder cle=lieu_confins_brises_5_3
tente_toile_a -20611.1 -18446.0 0.3 y=47.84 sol=garder cle=lieu_confins_brises_6_0
caisses_port -20633.0 -18421.9 0.3 y=45.56 sol=garder cle=lieu_confins_brises_6_1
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
confins_brises_1 vue vue -27220 211.2 -10220
confins_brises_2 vue vue -18970 256.1 -11730
confins_brises_3 ruine ruine -11690 33.0 -25660
confins_brises_4 tombe tombe -15070 68.1 -22450
confins_brises_5 campement campement -10420 49.7 -21000
confins_brises_6 campement campement -20620 47.8 -18420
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
