--!nonstrict
-- Installeur « premium » de Brèchemoulin : Guilde des Enclumes, grand moulin (tour + ailes) et enceinte modulaire.
-- À lancer en Edit via execute_luau, APRÈS envoi des 2 GLB (art/export/premium/maisons_moulin/maisons_moulin_lot01.glb et lot02.glb)
-- et saisie de leurs identifiants dans IDS. Jamais de Play, jamais de sauvegarde de la place.
--   ACTION = "install" : range les anciennes pièces dans ServerStorage.AnciensModeles.maisons_moulin, pose les modèles neufs.
--   ACTION = "revert"  : détruit les modèles neufs (attribut PremiumMM) et remet les anciennes pièces à leur place.
--   ACTION = "status"  : compte les pièces et dit si l'installation est active.
-- Idempotent : « install » relancé commence par défaire l'installation précédente (l'ancien état reste celui d'origine).
-- Lots de 150 instances au plus par déplacement, avec task.wait().
local ACTION = "status"
local IDS = { lot01 = 0, lot02 = 0 } -- ids d'assets des GLB (renseignés par le pilote après l'envoi)
local INSTALL_GATE = false -- true : comble la brèche (3 segments) de l'enceinte par la porte de ville

local ServerStorage = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")
local CS = game:GetService("CollectionService")

-- DATA-BEGIN (généré par art/blender/premium_maisons_moulin.py --export, voir manifest.json)
local DATA = {
	GuildeDesEnclumes = {
		center = { 0.65, 13.0, -1.025 },
		size = { 30.3, 36.0, 20.85 },
		tris = 1346,
	},
	MoulinBrechemoulin = {
		center = { 1.315, 21.4, 0.0 },
		size = { 20.79, 48.8, 18.16 },
		tris = 960,
	},
	AilesDuMoulin = { center = { 0.0, 0.0, 0.0 }, size = { 35.0, 35.0, 1.1 }, tris = 324 },
	Mur1 = { center = { 0.0, 5.5, 0.0 }, size = { 16.0, 21.0, 4.9 }, tris = 68 },
	Mur2 = { center = { 0.0, 5.5, -0.26 }, size = { 32.24, 21.0, 5.94 }, tris = 120 },
	Mur3 = { center = { 0.0, 5.5, -1.035 }, size = { 48.36, 21.0, 6.97 }, tris = 172 },
	MurTour3 = { center = { 0.0, 15.4, 0.0 }, size = { 48.36, 40.8, 14.04 }, tris = 272 },
	PorteBrechemoulin = { center = { 0.0, 15.4, -1.045 }, size = { 45.9, 40.8, 14.05 }, tris = 370 },
}
-- DATA-END

local CENTER = Vector2.new(430, -720) -- centre de l'enceinte (comme tools/monde_gen/02_villes.lua)
local RING_R, RING_N, TOWER_EVERY = 122, 48, 6
local MILL_XZ = Vector3.new(600, 0, -640)
local MILL_SAILS_TAG = "OrreWindmill" -- MapAnimController fait tourner les pièces portant ce tag (autour de leur centre)
local BATCH = 150

local M = Enum.Material
local ANCIEN = "maisons_moulin"

local function fail(msg)
	return "ERREUR : " .. msg
end

local function brech()
	local w = workspace:FindFirstChild("World")
	return w and w:FindFirstChild("Brechemoulin")
end

local function archive(create)
	local root = ServerStorage:FindFirstChild("AnciensModeles")
	if not root and create then
		root = Instance.new("Folder")
		root.Name = "AnciensModeles"
		root.Parent = ServerStorage
	end
	if not root then
		return nil
	end
	local f = root:FindFirstChild(ANCIEN)
	if not f and create then
		f = Instance.new("Folder")
		f.Name = ANCIEN
		f.Parent = root
	end
	return f
end

local function near(a, b, tol)
	return math.abs(a - b) <= (tol or 0.15)
end

-- Pièces de l'ancienne enceinte et de l'ancien moulin (enfants directs de Brechemoulin).
local function classify(p)
	if not p:IsA("BasePart") or p:IsA("MeshPart") then
		return nil
	end
	local s = p.Size
	if p.Material == M.Cobblestone and near(s.X, 16.4) and near(s.Y, 16) then
		return "body"
	elseif p.Material == M.Cobblestone and near(s.X, 2.6) and near(s.Y, 2.4) and near(s.Z, 4.2) then
		return "merlon"
	elseif p.Material == M.Brick and near(s.X, 9) and near(s.Y, 26) then
		return "tower"
	elseif p.Material == M.Slate and near(s.X, 11) and near(s.Y, 4) and near(s.Z, 11) then
		return "cap"
	elseif p.Material == M.Plaster and p.Shape == Enum.PartType.Cylinder and near(s.X, 7.2) then
		return "mill"
	elseif p.Material == M.RoofShingles and p.Shape == Enum.PartType.Ball and near(s.X, 11) then
		return "mill"
	end
	return nil
end

local function moveBatches(list, parent)
	local n = 0
	for _, inst in list do
		inst.Parent = parent
		n += 1
		if n % BATCH == 0 then
			task.wait()
		end
	end
end

local function revert()
	local b = brech()
	if not b then
		return fail("Workspace.World.Brechemoulin introuvable")
	end
	local made = {}
	for _, c in b:GetChildren() do
		if c:GetAttribute("PremiumMM") then
			table.insert(made, c)
		end
	end
	for _, c in made do
		c:Destroy()
	end
	local f = archive(false)
	local back = 0
	if f then
		local list = f:GetChildren()
		moveBatches(list, b)
		back = #list
		f:Destroy()
		local root = ServerStorage:FindFirstChild("AnciensModeles")
		if root and #root:GetChildren() == 0 then
			root:Destroy()
		end
	end
	return string.format(
		"revert : %d modèles neufs détruits, %d anciennes pièces remises",
		#made,
		back
	)
end

-- Lecture de l'état d'origine (à faire AVANT de ranger quoi que ce soit).
local function readOld(b)
	local old =
		{ loose = {}, present = {}, gy = 36, mill = {}, guildeCF = nil, ailes = nil, guilde = nil }
	for _, c in b:GetChildren() do
		local k = classify(c)
		if k then
			table.insert(old.loose, c)
			if k == "body" then
				local ang = math.atan2(c.Position.Z - CENTER.Y, c.Position.X - CENTER.X)
				local i = math.floor(ang / (2 * math.pi) * RING_N + 0.5) % RING_N
				old.present[i] = true
				old.gy = c.Position.Y - 5
			elseif k == "mill" then
				table.insert(old.mill, c)
			end
		elseif c:IsA("Model") and c.Name == "GuildeDesEnclumes" then
			old.guilde = c
			for _, p in c:GetDescendants() do
				if p:IsA("Part") and near(p.Size.Y, 7) and p.Material == M.Cobblestone then
					old.guildeCF = p.CFrame * CFrame.new(0, 2.5, 0) -- repère maison : centre au sol, façade -Z
					break
				end
			end
		elseif c:IsA("Model") and c.Name == "AilesDuMoulin" then
			old.ailes = c
		end
	end
	local minY = math.huge
	for _, p in old.mill do
		if p.Shape == Enum.PartType.Cylinder then
			minY = math.min(minY, p.Position.Y)
		end
	end
	old.millY = (minY < math.huge) and (minY - 4) or 34.5
	return old
end

-- Contrat brief_villes : couleurs par sommet (COLOR_0 sRGB) ; la pièce doit être blanche et lisse pour ne pas les teinter.
-- Pièces : Mur_<nom> (solide), Toit_<nom>, Vitres_<nom>, Voile_<nom> (ailes). On les reconnaît par leur préfixe, pas par le nom exact.
local function pieceOf(name)
	return string.match(name, "^(%a+)_") or name
end

-- Met à plat, règle matière/collisions et fixe le pivot de conception (centre de boîte moins `center`).
local function prepare(model, key, collision)
	local spec = DATA[key]
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") and d.Parent ~= model then
			d.Parent = model
		end
	end
	for _, c in model:GetChildren() do
		if not c:IsA("MeshPart") then
			c:Destroy()
		end
	end
	local cf = model:GetBoundingBox()
	model.WorldPivot =
		CFrame.new(cf.Position - Vector3.new(spec.center[1], spec.center[2], spec.center[3]))
	local pieces = 0
	for _, p in model:GetChildren() do
		local piece = pieceOf(p.Name)
		p.Color = Color3.new(1, 1, 1)
		p.Material = M.SmoothPlastic
		p.Anchored = true
		p.CastShadow = (piece == "Mur" or piece == "Toit")
		p.CanCollide = piece == "Mur"
		p.CanTouch = false
		p.CanQuery = true
		p.RenderFidelity = Enum.RenderFidelity.Automatic
		p.CollisionFidelity = piece == "Mur" and Enum.CollisionFidelity[collision]
			or Enum.CollisionFidelity.Box
		p:SetAttribute("Role", piece)
		pieces += 1
	end
	model.Name = key
	model:SetAttribute("PremiumMM", true)
	model:SetAttribute("Source", key)
	return pieces
end

local function loadLot(id)
	local ok, container = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok then
		return nil, tostring(container)
	end
	local byName = {}
	for _, d in container:GetDescendants() do
		if d:IsA("Model") and DATA[d.Name] then
			byName[d.Name] = d
		end
	end
	return byName, container
end

local function groupWall(present)
	-- tours tous les TOWER_EVERY segments (triplets centrés sur la tour), puis triplets, paires et singletons dans les tronçons restants.
	local mods, assigned = {}, {}
	for i = 0, RING_N - 1, TOWER_EVERY do
		local a, c = (i - 1) % RING_N, (i + 1) % RING_N
		if present[i] and present[a] and present[c] and not assigned[a] and not assigned[c] then
			assigned[a], assigned[i], assigned[c] = true, true, true
			table.insert(mods, { kind = "MurTour3", first = i - 1, n = 3 })
		end
	end
	local function free(i)
		i %= RING_N
		return present[i] and not assigned[i]
	end
	for s = 0, RING_N - 1 do
		if free(s) and not free(s - 1) then
			local len = 0
			while free(s + len) and len < RING_N do
				len += 1
			end
			local at = 0
			while at < len do
				local take = math.min(3, len - at)
				table.insert(mods, { kind = "Mur" .. take, first = s + at, n = take })
				at += take
			end
		end
	end
	return mods
end

local function install()
	local b = brech()
	if not b then
		return fail("Workspace.World.Brechemoulin introuvable")
	end
	if next(DATA) == nil then
		return fail(
			"DATA vide : relancer art/blender/premium_maisons_moulin.py --export puis réintégrer le manifeste"
		)
	end
	if IDS.lot01 == 0 or IDS.lot02 == 0 then
		return fail("IDS.lot01 / IDS.lot02 à renseigner (assets GLB envoyés par le pilote)")
	end
	revert() -- idempotence : repart de l'état d'origine
	local lot1, c1 = loadLot(IDS.lot01)
	if not lot1 then
		return fail("LoadAsset lot01 : " .. tostring(c1))
	end
	local lot2, c2 = loadLot(IDS.lot02)
	if not lot2 then
		return fail("LoadAsset lot02 : " .. tostring(c2))
	end
	for _, k in { "GuildeDesEnclumes", "MoulinBrechemoulin", "AilesDuMoulin" } do
		if not lot1[k] then
			return fail("modèle absent du lot01 : " .. k)
		end
	end
	local old = readOld(b)
	if not old.guildeCF then
		return fail("fondation de la guilde introuvable")
	end
	local before = #b:GetDescendants()
	-- 1. ranger l'ancien
	local store = archive(true)
	local list = {}
	for _, p in old.loose do
		table.insert(list, p)
	end
	if old.guilde then
		table.insert(list, old.guilde)
	end
	local oldPivot = old.ailes and old.ailes:GetPivot() or CFrame.new(600, old.millY + 33, -631.5)
	if old.ailes then
		table.insert(list, old.ailes)
	end
	moveBatches(list, store)
	local made, parts = {}, 0
	local function put(model, cf)
		model:PivotTo(cf)
		model.Parent = b
		table.insert(made, model)
		parts += #model:GetChildren()
	end
	-- 2. guilde (mêmes emprise, orientation et porte : x=+9 en façade)
	prepare(lot1.GuildeDesEnclumes, "GuildeDesEnclumes", "Box")
	put(lot1.GuildeDesEnclumes, old.guildeCF)
	-- 3. moulin : façade -Z du modèle tournée vers +Z du monde (côté des ailes), porte côté +X du modèle = -X du monde (vers la ville)
	prepare(lot1.MoulinBrechemoulin, "MoulinBrechemoulin", "Hull")
	put(
		lot1.MoulinBrechemoulin,
		CFrame.new(MILL_XZ.X, old.millY, MILL_XZ.Z) * CFrame.Angles(0, math.pi, 0)
	)
	-- 4. ailes : même nom, même pivot (le moyeu) ; tag pour que MapAnimController les fasse tourner
	prepare(lot1.AilesDuMoulin, "AilesDuMoulin", "Box")
	for _, p in lot1.AilesDuMoulin:GetChildren() do
		p.CanCollide = false
		p.CastShadow = false
		CS:AddTag(p, MILL_SAILS_TAG)
	end
	put(lot1.AilesDuMoulin, CFrame.new(oldPivot.Position))
	-- 5. enceinte
	local walls = 0
	if next(old.present) ~= nil then
		local mods = groupWall(old.present)
		for n, m in mods do
			local model = lot2[m.kind]
			if model then
				local clone = model:Clone()
				prepare(clone, m.kind, "PreciseConvexDecomposition")
				local a = (m.first + (m.n - 1) / 2) / RING_N * 2 * math.pi
				local pos = Vector3.new(
					CENTER.X + RING_R * math.cos(a),
					old.gy,
					CENTER.Y + RING_R * math.sin(a)
				)
				put(clone, CFrame.lookAt(pos, Vector3.new(CENTER.X, old.gy, CENTER.Y)))
				clone.Name = string.format("Rempart_%02d_%s", n, m.kind)
				walls += 1
				if n % 10 == 0 then
					task.wait()
				end
			end
		end
		if INSTALL_GATE and lot2.PorteBrechemoulin then
			local gap = {}
			for i = 0, RING_N - 1 do
				if not old.present[i] then
					table.insert(gap, i)
				end
			end
			if #gap == 3 then
				local gate = lot2.PorteBrechemoulin:Clone()
				prepare(gate, "PorteBrechemoulin", "PreciseConvexDecomposition")
				local a = gap[2] / RING_N * 2 * math.pi
				local pos = Vector3.new(
					CENTER.X + RING_R * math.cos(a),
					old.gy,
					CENTER.Y + RING_R * math.sin(a)
				)
				put(gate, CFrame.lookAt(pos, Vector3.new(CENTER.X, old.gy, CENTER.Y)))
				walls += 1
			end
		end
	end
	c1:Destroy()
	c2:Destroy()
	for _, m in made do
		m:SetAttribute("PremiumMM", true)
	end
	local after = #b:GetDescendants()
	return string.format(
		"install : %d modèles neufs (%d MeshParts, dont %d modules d'enceinte) ; descendants de Brechemoulin %d -> %d ; anciennes pièces rangées : %d",
		#made,
		parts,
		walls,
		before,
		after,
		#list
	)
end

local function status()
	local b = brech()
	if not b then
		return fail("Brechemoulin introuvable")
	end
	local neufs, parts = 0, 0
	for _, c in b:GetChildren() do
		if c:GetAttribute("PremiumMM") then
			neufs += 1
			parts += #c:GetChildren()
		end
	end
	local f = archive(false)
	return string.format(
		"status : installation %s ; modèles neufs %d (%d pièces) ; anciennes pièces rangées %d ; descendants %d ; IDS %s",
		neufs > 0 and "ACTIVE" or "absente",
		neufs,
		parts,
		f and #f:GetChildren() or 0,
		#b:GetDescendants(),
		IDS.lot01 ~= 0 and "renseignés" or "à renseigner"
	)
end

if ACTION == "install" then
	return install()
elseif ACTION == "revert" then
	return revert()
end
return status()
