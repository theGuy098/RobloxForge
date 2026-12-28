--!nocheck
-- Pose de la Côte (Port-de-Mareval, Anse-aux-Mouettes). Envoyé à Roblox avec les données du plan, dans un seul modèle
-- (tools/carte/villes/cote_envoi.py) : un appel court suffit dans Studio. En Edit, sous verrou, relançable.
--   local M = require(outil.Poseur)
--   M.terrain(outil, { debut = 1, secondes = 100 })   relief, matières et eau du rectangle, morceau par morceau
--   M.poses(outil, { debut = 1, secondes = 100 })     bâtiments, quais, décor ; la même clé est remplacée
--   M.vider(outil)                                    retire la pose précédente du lieu (Workspace.Carte.Cote.<lieu>)
--   M.textures()                                      images du sol, voir TEXTURES
-- Aucune variante dans les cases du terrain : elles s'affichent en blanc sur téléphone. Une image passe seulement par
-- MaterialService:SetBaseMaterialOverride (dalles 11 à 13 du banc, bonnes sur téléphone le 27 décembre). Ce remplacement
-- vaut pour TOUT le jeu : jamais une matière du Val d'Aube (Grass, LeafyGrass, Ground, Rock, Mud, Cobblestone).
-- Cases 40 à 47 (Terrain:SetMaterialSlot) réservées à la Côte.
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local CollectionService, HttpService =
	game:GetService("CollectionService"), game:GetService("HttpService")
local EncodingService, MaterialService =
	game:GetService("EncodingService"), game:GetService("MaterialService")
local Terrain = Workspace.Terrain
local AIR = 1
local VOXEL, CHUNK = 4, 64
local EPAISSEUR = 24 -- cases sous la surface : sous 16, Roblox peut masquer un sol vu de loin
local LIFT = 2 -- la surface affichée passe une demi-case plus haut que le plein
local BAS, HAUT = -512, 3072
local OCTETS = 4 -- par colonne : hauteur (2), matière (1), niveau d'eau (1)

-- case : matière de base, couleur affichée, base et teinte quand son image est posée (M.textures).
-- Teintes d'images presque grises : Roblox exagère les tons chauds (pavé orange, terre rose vus le 28/12).
local CASES = {
	Cobblestone = { 40, "Cobblestone", { 126, 116, 100 }, "Pavement", { 186, 186, 185 } },
	Limestone = { 41, "Limestone", { 206, 194, 168 }, "Limestone", { 214, 210, 204 } },
	Rock = { 42, "Rock", { 138, 134, 126 } },
	Sand = { 43, "Sand", { 204, 182, 138 } },
	Ground = { 44, "Ground", { 128, 106, 78 }, "Asphalt", { 104, 98, 90 } },
	Grass = { 45, "Grass", { 98, 120, 82 } },
	LeafyGrass = { 46, "LeafyGrass", { 84, 106, 58 } },
	Mud = { 47, "Mud", { 104, 92, 74 } },
}
-- matière remplacée -> images déjà en ligne (SolsData) et carreau en studs.
local TEXTURES = {
	Pavement = { "Cote_pave", 111151090652910, 81415108090536, 112990342850098, 13 },
	Limestone = { "Cote_falaise", 139695974053590, 129627418071552, 114968807548623, 24 },
	Asphalt = { "Cote_terre_battue", 137773354234812, 118098697408652, 115868563316267, 16 },
}
-- Fenêtres et lanternes de jour : verre éteint. NightLightsController les allume le soir (pièces « Glow »).
local VITRE_JOUR = Color3.fromRGB(84, 78, 68)

local M = {}

-- Vrai si la matière porte déjà la bonne image, même posée sous un autre nom (Base_pavement, Base_limestone de `sols`).
local function imagee(base)
	local nom = MaterialService:GetBaseMaterialOverride(Enum.Material[base])
	local v = MaterialService:FindFirstChild(nom)
	return nom == TEXTURES[base][1]
		or (v ~= nil and string.match(v.ColorMap, "%d+$") == tostring(TEXTURES[base][2]))
end

function M.cases()
	for _, c in CASES do
		local pose = c[4] and imagee(c[4])
		local couleur = if pose then c[5] else c[3]
		Terrain:SetMaterialSlot(
			c[1],
			Enum.Material[if pose then c[4] else c[2]],
			"",
			Color3.fromRGB(table.unpack(couleur))
		)
	end
end

-- N'écrase jamais le remplacement d'un autre agent : il est rendu dans la liste, à trancher avec `sols`.
function M.textures()
	local dits = {}
	for base, t in TEXTURES do
		local matiere = Enum.Material[base]
		local pris = MaterialService:GetBaseMaterialOverride(matiere)
		if imagee(base) then
			table.insert(dits, base .. " = " .. pris)
			continue
		end
		if pris ~= "" and pris ~= base and pris ~= t[1] then
			table.insert(dits, base .. " déjà remplacée par " .. pris)
			continue
		end
		local v = MaterialService:FindFirstChild(t[1])
		if not v then
			v = Instance.new("MaterialVariant")
			v.Name, v.BaseMaterial, v.StudsPerTile = t[1], matiere, t[5]
			v.ColorMap = "rbxassetid://" .. t[2]
			v.NormalMap = "rbxassetid://" .. t[3]
			v.RoughnessMap = "rbxassetid://" .. t[4]
			v.MaterialPattern = Enum.MaterialPattern.Organic
			v.Parent = MaterialService
		end
		MaterialService:SetBaseMaterialOverride(matiere, t[1])
		table.insert(dits, base .. " = " .. t[1])
	end
	M.cases()
	return table.concat(dits, " ; ")
end

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name = nom
		e.Parent = parent
	end
	return e
end

-- Case d'origine d'une matière (nom suivi de « @ » dans le plan : raccord avec le continent). Lue sur un cube écrit
-- tout en bas du rectangle, que la suite efface.
local function origine(info, nom)
	local coin = Vector3.new(info.x0, BAS, info.z0)
	local zone = Region3.new(coin, coin + Vector3.one * VOXEL)
	Terrain:WriteVoxels(zone, VOXEL, { { { Enum.Material[nom] } } }, { { { 1 } } })
	local case =
		Terrain:ReadVoxelChannels(zone, VOXEL, { "SolidMaterialIndex" }).SolidMaterialIndex[1][1][1]
	Terrain:WriteVoxels(zone, VOXEL, { { { Enum.Material.Air } } }, { { { 0 } } })
	return case
end

function M.vider(outil)
	local info = HttpService:JSONDecode(outil.Poses.Value)
	local carte = Workspace:FindFirstChild("Carte")
	local cote = carte and carte:FindFirstChild("Cote")
	local vieux = cote and cote:FindFirstChild(info.lieu)
	if vieux then
		vieux:Destroy()
	end
	return if vieux then "ancienne pose retirée" else "rien à retirer"
end

function M.terrain(outil, reglages)
	local depart = os.clock()
	local info = HttpService:JSONDecode(outil.Terrain.Value)
	local textes = {}
	for i = 1, info.morceaux do
		textes[i] = outil.Terrain["T" .. i].Value
	end
	local sol = EncodingService:Base64Decode(buffer.fromstring(table.concat(textes)))
	M.cases()
	local w, d = info.w, info.d
	local nx, nz = math.ceil(w / CHUNK), math.ceil(d / CHUNK)
	local cases = {}
	for i, nom in info.noms do
		local base = string.match(nom, "^(%a+)@$")
		cases[i - 1] = if base then origine(info, base) else CASES[nom][1]
	end
	for index = reglages.debut or 1, nx * nz do
		if os.clock() - depart > (reglages.secondes or 100) then
			return string.format("à suivre : debut = %d sur %d", index, nx * nz)
		end
		local i, j = (index - 1) % nx, (index - 1) // nx
		local lw, ld = math.min(CHUNK, w - i * CHUNK), math.min(CHUNK, d - j * CHUNK)
		local cx, cz = info.x0 + i * CHUNK * VOXEL, info.z0 + j * CHUNK * VOXEL
		local mini, maxi = math.huge, -math.huge
		for b = 0, ld - 1 do
			for a = 0, lw - 1 do
				local o = ((j * CHUNK + b) * w + i * CHUNK + a) * OCTETS
				local h = buffer.readu16(sol, o) / 50 - 200
				local e = buffer.readu8(sol, o + 3)
				mini, maxi = math.min(mini, h), math.max(maxi, h, if e > 0 then (e - 1) / 10 else h)
			end
		end
		local y0 = math.floor(mini / VOXEL) - EPAISSEUR
		local tall = math.ceil(maxi / VOXEL) + 2 - y0
		local matieres, pleins, eaux = table.create(lw), table.create(lw), table.create(lw)
		for a = 1, lw do
			local mp, sp, ep = table.create(tall), table.create(tall), table.create(tall)
			for y = 1, tall do
				mp[y], sp[y], ep[y] =
					table.create(ld, AIR), table.create(ld, 0), table.create(ld, 0)
			end
			for b = 1, ld do
				local o = ((j * CHUNK + b - 1) * w + i * CHUNK + a - 1) * OCTETS
				local h = buffer.readu16(sol, o) / 50 - 200
				local case = cases[buffer.readu8(sol, o + 2)]
				local e = buffer.readu8(sol, o + 3)
				local niveau = if e > 0 then (e - 1) / 10 else nil
				local surface = math.floor(h / VOXEL) - y0 + 1
				for y = math.max(1, surface - EPAISSEUR), tall do
					local centre = (y0 + y - 0.5) * VOXEL
					local plein = math.clamp(0.5 + (h - LIFT - centre) / VOXEL, 0, 1)
					if plein > 0.004 then
						mp[y][b], sp[y][b] = case, plein
					end
					if niveau and plein < 1 then
						local liquide = math.clamp(0.5 + (niveau - centre) / VOXEL, 0, 1)
						if liquide > 0.004 then
							ep[y][b] = liquide
						end
					elseif plein <= 0.004 then
						break
					end
				end
			end
			matieres[a], pleins[a], eaux[a] = mp, sp, ep
		end
		Terrain:FillBlock(
			CFrame.new(cx + lw * VOXEL / 2, (BAS + HAUT) / 2, cz + ld * VOXEL / 2),
			Vector3.new(lw * VOXEL, HAUT - BAS, ld * VOXEL),
			Enum.Material.Air
		)
		Terrain:WriteVoxelChannels(
			Region3.new(
				Vector3.new(cx, y0 * VOXEL, cz),
				Vector3.new(cx + lw * VOXEL, (y0 + tall) * VOXEL, cz + ld * VOXEL)
			),
			VOXEL,
			{ SolidMaterialIndex = matieres, SolidOccupancy = pleins, LiquidOccupancy = eaux }
		)
		task.wait()
	end
	return string.format("terrain fini : %d morceaux, %d s", nx * nz, os.clock() - depart)
end

-- Vantaux d'un bâtiment, ouverts quand ils s'ouvrent (même règle que l'outil commun).
local function vantaux(bib, parent)
	local portes = parent:FindFirstChild("Portes")
	if not portes then
		return
	end
	for _, q in portes:GetChildren() do
		local v = bib:FindFirstChild(q:GetAttribute("Vantail"))
		if v then
			local p = v:Clone()
			p.Name = "Porte_" .. q.Name
			local ouvrable = q:GetAttribute("Ouvrable")
			p:SetAttribute("Ouvrable", ouvrable)
			p:SetAttribute("Ouverte", ouvrable)
			p:SetAttribute("AngleOuvert", q:GetAttribute("Ouvert"))
			p:PivotTo(
				CFrame.new(q:GetAttribute("Pivot"))
					* CFrame.Angles(
						0,
						math.rad(
							q:GetAttribute("Lacet")
								+ (if ouvrable then q:GetAttribute("Ouvert") else 0)
						),
						0
					)
			)
			CollectionService:AddTag(p, "PorteCarte")
			p.Parent = parent
		end
	end
	portes:Destroy()
end

function M.poses(outil, reglages)
	local depart = os.clock()
	local info = HttpService:JSONDecode(outil.Poses.Value)
	local textes = {}
	for i = 1, info.morceaux do
		textes[i] = outil.Poses["P" .. i].Value
	end
	local poses = HttpService:JSONDecode(table.concat(textes))
	local bibs = {
		ServerStorage[reglages.bib or "ModelesCote"],
		ServerStorage:FindFirstChild("ModelesVillage"),
	}
	local dossier = enfant(enfant(Workspace, "Carte", "Folder"), "Cote", "Folder")
	dossier = enfant(dossier, info.lieu, "Folder")
	local rayon = RaycastParams.new() -- l'eau affichée, pour les coques
	rayon.FilterType, rayon.IgnoreWater = Enum.RaycastFilterType.Include, false
	rayon.FilterDescendantsInstances = { Terrain }
	local manque, faits, sansEau = {}, 0, 0
	for index = reglages.debut or 1, #poses do
		if os.clock() - depart > (reglages.secondes or 100) then
			return string.format("à suivre : debut = %d sur %d", index, #poses)
		end
		local p = poses[index]
		local source, bib
		for _, b in bibs do
			source, bib = source or b:FindFirstChild(p.nom), bib or (b:FindFirstChild(p.nom) and b)
		end
		if not source then
			manque[p.nom] = true
			continue
		end
		local rang = dossier:FindFirstChild(p.rang) or enfant(dossier, p.rang, "Folder")
		local vieux = rang:FindFirstChild(p.cle)
		if vieux then
			vieux:Destroy()
		end
		local m = source:Clone()
		m.Name = p.cle
		for role, c in p.couleurs or {} do
			local piece = m.Visuel:FindFirstChild(role)
			if piece then
				piece.Color = Color3.fromRGB(c[1], c[2], c[3])
			end
		end
		local vitres = m.Visuel:FindFirstChild("Glow")
		if vitres then
			vitres.Material, vitres.Color = Enum.Material.SmoothPlastic, VITRE_JOUR
		end
		local y = p.y
		if p.flotte then
			local vu = Workspace:Raycast(Vector3.new(p.x, y + 40, p.z), Vector3.yAxis * -60, rayon)
			if vu and vu.Material == Enum.Material.Water and math.abs(vu.Position.Y - y) < 4 then
				y = vu.Position.Y
			else
				sansEau += 1
			end
		end
		vantaux(bib, m)
		for _, nom in p.interieurs or {} do
			local dedans = bib:FindFirstChild(nom)
			if dedans then
				local q = dedans:Clone()
				vantaux(bib, q)
				CollectionService:AddTag(q, "InterieurCarte")
				local points = q:FindFirstChild("Points")
				if points and m:FindFirstChild("Points") then
					for _, a in points:GetChildren() do
						a.Parent = m.Points
					end
					points:Destroy()
				end
				q.Parent = m
			else
				manque[nom] = true
			end
		end
		m.WorldPivot = CFrame.identity
		m:PivotTo(
			CFrame.new(p.x, y, p.z)
				* CFrame.Angles(0, math.rad(p.lacet), 0)
				* CFrame.Angles(0, 0, math.rad(p.roulis or 0))
		)
		m.Parent = rang
		faits += 1
		if faits % 6 == 0 then
			task.wait()
		end
	end
	local absents = {}
	for nom in manque do
		table.insert(absents, nom)
	end
	return string.format(
		"%d poses en %d s ; bateaux sans eau dessous : %d ; absents : %s",
		faits,
		os.clock() - depart,
		sansEau,
		table.concat(absents, ", ")
	)
end

return M
