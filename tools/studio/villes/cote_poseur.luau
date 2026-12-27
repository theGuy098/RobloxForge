--!nocheck
-- Pose de la Côte (Port-de-Mareval, Anse-aux-Mouettes). Envoyé à Roblox avec les données du plan, dans un seul modèle
-- (tools/carte/villes/cote_envoi.py) : un appel court suffit dans Studio. En Edit, sous verrou, relançable.
--   local M = require(outil.Poseur)
--   M.terrain(outil, { debut = 1, secondes = 100 })   relief, matières et eau du rectangle, morceau par morceau
--   M.poses(outil, { debut = 1, secondes = 100 })     bâtiments, quais, décor ; la même clé est remplacée
-- Aucune variante de matière sur le terrain : elles s'affichent en blanc sur téléphone. Les teintes passent par les
-- cases 40 à 47 (Terrain:SetMaterialSlot), réservées à la Côte.
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local CollectionService, HttpService =
	game:GetService("CollectionService"), game:GetService("HttpService")
local EncodingService = game:GetService("EncodingService")
local Terrain = Workspace.Terrain
local AIR = 1
local VOXEL, CHUNK = 4, 64
local EPAISSEUR = 24 -- cases sous la surface : sous 16, Roblox peut masquer un sol vu de loin
local LIFT = 2 -- la surface affichée passe une demi-case plus haut que le plein
local BAS, HAUT = -512, 3072
local OCTETS = 4 -- par colonne : hauteur (2), matière (1), niveau d'eau (1)

-- case : matière de base, teinte (rapport à la couleur d'origine)
local CASES = {
	Cobblestone = { 40, "Cobblestone", { 255, 246, 228 } },
	Limestone = { 41, "Limestone", { 255, 250, 238 } },
	Rock = { 42, "Rock", { 214, 210, 200 } },
	Sand = { 43, "Sand", { 246, 238, 220 } },
	Ground = { 44, "Ground", { 214, 200, 182 } },
	Grass = { 45, "Grass", { 226, 232, 206 } },
	LeafyGrass = { 46, "LeafyGrass", { 220, 226, 200 } },
	Mud = { 47, "Mud", { 220, 212, 198 } },
}

local M = {}

function M.cases()
	for _, c in CASES do
		Terrain:SetMaterialSlot(c[1], Enum.Material[c[2]], "", Color3.fromRGB(table.unpack(c[3])))
	end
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
		cases[i - 1] = CASES[nom][1]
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
	local manque, faits = {}, 0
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
			CFrame.new(p.x, p.y, p.z)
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
		"%d poses en %d s ; absents : %s",
		faits,
		os.clock() - depart,
		table.concat(absents, ", ")
	)
end

return M
