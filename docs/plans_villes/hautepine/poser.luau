--!nocheck
-- Pose de Hautépine : relief, bâtiments, garde-corps et arbres. Ce texte part dans hautepine_ville.rbxm avec les
-- données (tools/carte/hautepine_ville.py) ; étapes exactes : docs/reprise/branchement/hautepine.md.
-- En Edit, sous verrou, dans l'ordre, relançable tant que la réponse commence par « à suivre » :
--   local M = require(outil.Poseur)
--   M.terrain(outil, { debut = 1, secondes = 100 })     relief, matières et eau du rectangle figé
--   M.batiments(outil, { debut = 1, secondes = 100 })   avec l'outil commun Poseur, bibliothèque ModelesHautepine
--   M.gardes(outil)                                     rambardes aux bords que les modèles laissent ouverts
--   M.arbres(outil, { debut = 1, secondes = 100 })
--   M.vider()                                           retire Workspace.Carte.Hautepine (le relief reste)
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local HttpService, EncodingService =
	game:GetService("HttpService"), game:GetService("EncodingService")
local Terrain = Workspace.Terrain
local AIR = 1
local VOXEL, CHUNK = 4, 64
local EPAISSEUR = 24 -- cases sous la surface : sous 16, Roblox peut masquer un sol vu de loin
local LIFT = 2 -- la surface affichée passe une demi-case plus haut que le plein
local BAS, HAUT = -512, 3072
local OCTETS = 4 -- par colonne : hauteur (2), matière (1), niveau d'eau (1)
local BIB = "ModelesHautepine"

-- Cases 31 à 34 (libres : `sols` prend 23 à 30, la Côte 40 à 47). Teintes simples, sans image.
local CASES = {
	hp_mousse = { 31, "LeafyGrass", { 84, 112, 58 } },
	hp_aiguilles = { 32, "Ground", { 122, 96, 66 } },
	hp_chemin = { 33, "Ground", { 160, 134, 98 } },
	hp_charbon = { 34, "Slate", { 84, 76, 70 } },
}
-- Nuances des feuillus du Val (tools/studio/installer_vegetation_continent.luau).
local TONS = {
	Feuilles_ombre = Color3.fromRGB(28, 74, 44),
	Feuilles_milieu = Color3.fromRGB(74, 118, 52),
	Feuilles_lumiere = Color3.fromRGB(116, 146, 64),
	Fleurs = Color3.fromRGB(214, 194, 184),
	Tronc = Color3.fromRGB(128, 112, 94),
	Tronc_clair = Color3.fromRGB(211, 201, 188),
}
local BOIS = Color3.fromRGB(68, 55, 42)

local M = {}

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name, e.Parent = nom, parent
	end
	return e
end

local function dossier()
	return enfant(enfant(Workspace, "Carte", "Folder"), "Hautepine", "Folder")
end

local function donnees(outil)
	local info = HttpService:JSONDecode(outil.Poses.Value)
	local textes = {}
	for i = 1, info.morceaux do
		textes[i] = outil.Poses["P" .. i].Value
	end
	return HttpService:JSONDecode(table.concat(textes))
end

-- Case d'origine d'une matière naturelle (raccord avec le continent), lue sur un cube écrit tout en bas puis effacé.
local function origine(info, nom)
	local coin = Vector3.new(info.x0, BAS, info.z0)
	local zone = Region3.new(coin, coin + Vector3.one * VOXEL)
	Terrain:WriteVoxels(zone, VOXEL, { { { Enum.Material[nom] } } }, { { { 1 } } })
	local case =
		Terrain:ReadVoxelChannels(zone, VOXEL, { "SolidMaterialIndex" }).SolidMaterialIndex[1][1][1]
	Terrain:WriteVoxels(zone, VOXEL, { { { Enum.Material.Air } } }, { { { 0 } } })
	return case
end

function M.terrain(outil, reglages)
	local depart = os.clock()
	local info = HttpService:JSONDecode(outil.Terrain.Value)
	local textes = {}
	for i = 1, info.morceaux do
		textes[i] = outil.Terrain["T" .. i].Value
	end
	local sol = EncodingService:Base64Decode(buffer.fromstring(table.concat(textes)))
	for _, c in CASES do
		Terrain:SetMaterialSlot(c[1], Enum.Material[c[2]], "", Color3.fromRGB(table.unpack(c[3])))
	end
	local w, d = info.w, info.d
	local nx, nz = math.ceil(w / CHUNK), math.ceil(d / CHUNK)
	local cases = {}
	for i, nom in info.noms do
		cases[i - 1] = if CASES[nom] then CASES[nom][1] else origine(info, nom)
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

-- Par paquets de 30 : le sol est déjà fait (sol=garder), l'ordre ne change rien. La même clé est remplacée.
function M.batiments(outil, reglages)
	local depart = os.clock()
	local d = donnees(outil)
	local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
	for index = reglages.debut or 1, #d.poses, 30 do
		if os.clock() - depart > (reglages.secondes or 100) then
			return string.format("à suivre : debut = %d sur %d", index, #d.poses)
		end
		local fin = math.min(index + 29, #d.poses)
		poser({ dossier = "Hautepine", bib = BIB, poses = table.concat(d.poses, "\n", index, fin) })
		for k = index, fin do
			local cle = string.match(d.poses[k], "cle=(%S+)")
			local m = dossier():FindFirstChild(cle)
			for role, c in m and d.teintes[cle] or {} do
				local piece = m.Visuel:FindFirstChild(role)
				if piece then
					piece.Color = Color3.fromRGB(c[1], c[2], c[3])
				end
			end
		end
	end
	return string.format("%d poses, %d s", #d.poses, os.clock() - depart)
end

local function piece(parent, nom, taille, cadre)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = nom, taille, cadre
	p.Anchored, p.CanTouch = true, false
	p.Material, p.Color = Enum.Material.WoodPlanks, BOIS
	p.Parent = parent
	return p
end

function M.gardes(outil)
	local vieux = dossier():FindFirstChild("GardeCorps")
	if vieux then
		vieux:Destroy()
	end
	local rang = enfant(dossier(), "GardeCorps", "Folder")
	local liste = donnees(outil).gardes
	for _, g in liste do
		local a, b = Vector3.new(g[1], g[2], g[3]), Vector3.new(g[4], g[5], g[6])
		local long = (b - a).Magnitude
		local droite = (b - a).Unit
		local haut = (Vector3.yAxis - droite * droite.Y).Unit
		local milieu = (a + b) / 2
		local paroi = piece(
			rang,
			"Paroi",
			Vector3.new(long, 6, 0.6),
			CFrame.fromMatrix(milieu + haut * 3, droite, haut)
		)
		paroi.Transparency, paroi.CastShadow = 1, false
		local lisse = piece(
			rang,
			"Lisse",
			Vector3.new(long, 0.35, 0.35),
			CFrame.fromMatrix(milieu + haut * 3.5, droite, haut)
		)
		lisse.CanCollide = false
		local n = math.max(1, math.ceil(long / 1.5))
		for i = 0, n do
			local pied = a:Lerp(b, i / n)
			local potelet = piece(
				rang,
				"Potelet",
				Vector3.new(0.3, 3.5, 0.3),
				CFrame.new(pied + Vector3.yAxis * 1.75)
			)
			potelet.CanCollide = false
		end
	end
	return #liste .. " garde-corps"
end

function M.arbres(outil, reglages)
	local depart = os.clock()
	local liste = donnees(outil).arbres
	local bib = ServerStorage[BIB]
	local feuillus = ServerStorage.ArbresPetitesFeuilles
	local function source(nom, niveau)
		return feuillus[niveau]:FindFirstChild(nom)
			or bib:FindFirstChild(nom .. if niveau == "moyen" then "_LOD1" else "_LOD2")
	end
	for _, a in liste do
		assert(source(a[1], a[6]), "arbre absent des bibliothèques : " .. a[1] .. " " .. a[6])
	end
	local rang = enfant(dossier(), "Arbres", "Folder")
	local rayons = RaycastParams.new()
	rayons.FilterType, rayons.IgnoreWater = Enum.RaycastFilterType.Include, true
	rayons.FilterDescendantsInstances = { Terrain }
	if (reglages.debut or 1) == 1 then
		rang:ClearAllChildren()
	end
	local sansSol = 0
	for index = reglages.debut or 1, #liste do
		if os.clock() - depart > (reglages.secondes or 100) then
			return string.format("à suivre : debut = %d sur %d", index, #liste)
		end
		local nom, x, z, lacet, echelle, niveau = table.unpack(liste[index])
		local sol = Workspace:Raycast(Vector3.new(x, 2500, z), Vector3.yAxis * -5000, rayons)
		if not sol then
			sansSol += 1
			continue
		end
		local m = source(nom, niveau):Clone()
		m.Name = nom .. "_" .. index
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				if TONS[p.Name] and feuillus[niveau]:FindFirstChild(nom) then
					p.Color = TONS[p.Name]
					local sa = p:FindFirstChildOfClass("SurfaceAppearance")
					if sa then
						sa.Color = TONS[p.Name]
					end
				end
				if niveau == "loin" then
					p.CastShadow = false
				end
			end
		end
		m:ScaleTo(echelle)
		local enfonce = math.max((m:GetAttribute("Sol") or 0) * echelle, 0.3)
		m:PivotTo(CFrame.new(x, sol.Position.Y - enfonce, z) * CFrame.Angles(0, math.rad(lacet), 0))
		m.Parent = rang
		if index % 40 == 0 then
			task.wait()
		end
	end
	return string.format("%d arbres, %d sans sol, %d s", #liste, sansSol, os.clock() - depart)
end

function M.vider()
	dossier():Destroy()
	return "Workspace.Carte.Hautepine retiré"
end

return M
