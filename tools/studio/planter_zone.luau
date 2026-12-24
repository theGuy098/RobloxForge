--!nocheck
-- Plante une région de la carte : bibliothèque des 80 arbres, puis la version lointaine de chaque arbre du plan
-- (src/shared/logic/PlanVegetation.lua) sur le sol réel. À lancer en Edit, sous verrou, après le terrain et les modèles.
-- Près du joueur, ArbresLodController montre les versions proche et moyenne (étiquette ArbrePremium, mêmes attributs
-- que tools/studio/installer_arbres.luau). Modules lus dans ReplicatedStorage.Shared, ou dans une copie temporaire
-- ServerStorage._Test_pose (dossiers logic et data) que l'appelant détruit ensuite.
--   "bibliotheque"  charge les lots envoyés dans ReplicatedStorage.ModelesArbres ; relancer jusqu'à « complète »
--   "compter"       calcule le plan sans rien poser
--   "planter"       retire l'ancienne plantation du dossier et pose la nouvelle
--   "apercu"        montre en Edit les versions proche et moyenne autour de OEIL ; "apercu_fin" les retire
--   "annuler"       retire la plantation
local ACTION = "compter"
local OEIL = Vector3.new(-250, 78, 7150)

local BIOME = "val_d_aube" -- palette de couleurs (PalettesArbres)
local DOSSIER = "ValDAube"
local ZONE = {
	x0 = -2248,
	x1 = 1744,
	z0 = 5160,
	z1 = 9144,
	graine = 4107,
	village = { x = -250, z = 7150, r = 900 },
	place = { { -250, 7118 }, { -214, 7168 }, { -296, 7176 }, { -262, 7212 } },
	bois = { x = 420, z = 8250, r = 260 }, -- dans la forêt de feuillus du plan des biomes
	-- Axes x, z des routes qui traversent la zone (src/shared/data/carte/Routes.lua, simplifiés à 3 studs) : la terre
	-- d'un chemin et celle d'un sous-bois sont la même matière, seul le tracé les distingue.
	routes = {
		-- stylua: ignore
		{ -228, 7124, -318, 6934, -383, 6882, -401, 6861, -469, 6754, -495, 6689, -510, 6666, -552, 6629, -576, 6615, -711, 6576, -822, 6559, -849, 6562, -902, 6580, -930, 6584, -1112, 6568, -1196, 6571, -1279, 6562, -1335, 6568, -1362, 6565, -1388, 6554, -1516, 6467, -1541, 6456, -1609, 6440, -1682, 6397, -1871, 6347, -1936, 6321, -1991, 6309, -2016, 6296, -2035, 6276, -2078, 6203, -2112, 6126, -2155, 6055, -2177, 6003, -2193, 5980, -2248, 5937, -2267, 5916 },
		-- stylua: ignore
		{ -230, 7130, -177, 7147, -121, 7149, -68, 7168, -18, 7193, 36, 7237, 83, 7268, 102, 7288, 138, 7348, 192, 7412, 264, 7579, 283, 7599, 328, 7632, 347, 7653, 377, 7701, 504, 7850, 531, 7914, 588, 7954, 652, 8008, 703, 8056, 709, 8068, 702, 8138, 706, 8193, 698, 8248, 706, 8275, 720, 8300, 775, 8341, 796, 8377, 814, 8459, 823, 8543, 822, 8557, 804, 8594, 802, 8622, 827, 8672, 831, 8699, 829, 8727, 800, 8806, 804, 8875, 784, 8928, 771, 9010, 749, 9091, 705, 9179 },
	},
	forets = { { x = -1300, z = 5750, r = 640 }, { x = 450, z = 8400, r = 560 } }, -- plan des biomes
	reserves = {
		{ x = -100, z = 7450, r = 230 }, -- Colosse
		{ x = -1580, z = 5450, r = 160 }, -- Champ des Lueurs
	},
}

-- Envois : docs/boucle_agents.md, « ARBRES EN LIGNE ».
local PLANCHE = "rbxassetid://78108480292930"
local LOTS = {
	{ "proche", 76936389514377 },
	{ "proche", 115296327285441 },
	{ "proche", 93769877723248 },
	{ "proche", 127891659484483 },
	{ "moyen", 104782935191864 },
	{ "loin", 101265266539243 },
}
local ROLES = {
	"Feuilles_ombre",
	"Feuilles_milieu",
	"Feuilles_lumiere",
	"Tronc_clair",
	"Tronc",
	"Fleurs",
	"Fruits",
}
local PORTE_OMBRE = { Tronc = true, Tronc_clair = true, Feuilles_lumiere = true }
local FERTILE = { Grass = true, LeafyGrass = true, Ground = true, Mud = true }
local DEMI_ROUTE = 7.5 -- studs : moitié de la chaussée et de son bord usé
local PENTE_MAX = 0.80 -- composante verticale minimale de la normale
local ENFOUI = 0.35 -- studs : aucune racine ne flotte sur une pente
local TRIS = { proche = 3658, moyen = 977, loin = 317 } -- moyennes de la série
local SECONDES, PAR_PAUSE = 60, 40

local Workspace, RS, SS =
	game:GetService("Workspace"),
	game:GetService("ReplicatedStorage"),
	game:GetService("ServerStorage")
local CollectionService, InsertService =
	game:GetService("CollectionService"), game:GetService("InsertService")
local debut = os.clock()
local modules = SS:FindFirstChild("_Test_pose") or RS.Shared
local copie = Instance.new("Folder")
for _, nom in { "logic", "data" } do
	modules[nom]:Clone().Parent = copie
end
copie.Parent = SS -- copie neuve : require garderait l'ancien code en cache
local Plan = require(copie.logic.PlanVegetation)
local Coloration = require(copie.logic.ColorationArbres)
local Lod = require(copie.logic.ArbresLod)
copie:Destroy()

local function surRoute(x, z)
	for _, axe in ZONE.routes do
		for i = 1, #axe - 3, 2 do
			local ax, az, dx, dz = axe[i], axe[i + 1], axe[i + 2] - axe[i], axe[i + 3] - axe[i + 1]
			local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
			if (x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2 < DEMI_ROUTE ^ 2 then
				return true
			end
		end
	end
	return false
end
local function sorteDe(r)
	local nom = r.Material.Name
	if nom == "Water" then
		return "eau"
	elseif surRoute(r.Position.X, r.Position.Z) then
		return "route"
	end
	return if FERTILE[nom] and r.Normal.Y > PENTE_MAX then "pre" else "roche"
end

local POUSSE = 4 -- studs : une pousse plus basse se traverse
-- Un tronc arrête le joueur suivant sa vraie forme, fourche et racines comprises ; aucun bloc invisible autour.
local function rendreSolide(p)
	local forme = game:GetService("AssetService"):CreateMeshPartAsync(
		p.MeshContent,
		{ CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition }
	)
	p:ApplyMesh(forme)
	p.CanCollide, p.CanQuery = true, true
end

if ACTION == "bibliotheque" then
	local racine = RS:FindFirstChild("ModelesArbres") or Instance.new("Folder")
	racine.Name, racine.Parent = "ModelesArbres", RS
	local reste = 0
	for _, lot in LOTS do
		local rang = racine:FindFirstChild(lot[1]) or Instance.new("Folder")
		rang.Name, rang.Parent = lot[1], racine
		if rang:GetAttribute("Lot_" .. lot[2]) then
			continue
		elseif os.clock() - debut > SECONDES then
			reste += 1
			continue
		end
		local ok, charge = pcall(InsertService.LoadAsset, InsertService, lot[2])
		if not ok then
			reste += 1
			continue
		end
		for _, d in charge:GetDescendants() do
			local nom = string.gsub(string.gsub(d.Name, "_moyen$", ""), "_loin$", "")
			if
				not (
					d:IsA("Model")
					and string.match(nom, "^[%l_]+_%d%d$")
					and not rang:FindFirstChild(nom)
				)
			then
				continue
			end
			local m = Instance.new("Model")
			m.Name = nom
			for _, q in d:GetDescendants() do
				if not q:IsA("MeshPart") then
					continue
				end
				local role = "Tronc"
				for _, r in ROLES do
					if string.sub(q.Name, -#r) == r then
						role = r
						break
					end
				end
				local p = q:Clone()
				p:ClearAllChildren()
				p.Name, p.Material = role, Enum.Material.SmoothPlastic
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				p.CastShadow = PORTE_OMBRE[role] == true
				-- La version loin est celle du serveur : c'est elle qui arrête, même cachée par une version proche.
				if lot[1] == "loin" and string.sub(role, 1, 5) == "Tronc" then
					rendreSolide(p)
				end
				if string.sub(role, 1, 5) == "Feuil" or role == "Fleurs" then
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap, sa.RoughnessMap = PLANCHE, PLANCHE
					sa.AlphaMode = Enum.AlphaMode.Transparency
					sa.Parent = p
					p.TextureID, p.DoubleSided = "", true
				end
				p.Parent = m
			end
			if #m:GetChildren() > 0 then
				m.WorldPivot = CFrame.identity
				m.Parent = rang
			end
		end
		charge:Destroy()
		rang:SetAttribute("Lot_" .. lot[2], true)
		task.wait()
	end
	local n = {}
	for _, rang in racine:GetChildren() do
		table.insert(n, rang.Name .. " " .. #rang:GetChildren())
	end
	return (if reste == 0 then "complète : " else reste .. " lots à relancer : ")
		.. table.concat(n, ", ")
end

local carte = Workspace:FindFirstChild("Carte") or Instance.new("Folder")
carte.Name, carte.Parent = "Carte", Workspace
local region = carte:FindFirstChild(DOSSIER) or Instance.new("Folder")
region.Name, region.Parent = DOSSIER, carte
local arbres = region:FindFirstChild("Arbres")

local vieux = Workspace:FindFirstChild("_Test_arbres_apercu")
if vieux then
	vieux:Destroy()
end
local function cacher(m, k)
	for _, p in m:GetChildren() do
		if p:IsA("MeshPart") then
			p.LocalTransparencyModifier = k
		end
	end
end
if ACTION == "apercu" or ACTION == "apercu_fin" then
	local poses, fiches = arbres:GetChildren(), {}
	for i, m in poses do
		cacher(m, 0)
		local p = m:GetPivot().Position
		fiches[i] = { x = p.X, z = p.Z, niveau = "loin" }
	end
	if ACTION == "apercu_fin" then
		return "aperçu retiré"
	end
	local d, n = Instance.new("Folder"), { proche = 0, moyen = 0 }
	d.Name = "_Test_arbres_apercu"
	for _, ch in Lod.changements(fiches, OEIL.X, OEIL.Z, 1) do
		local base = poses[ch.indice]
		local c = RS.ModelesArbres[ch.niveau][base:GetAttribute("Modele")]:Clone()
		c:ScaleTo(base:GetScale())
		c:PivotTo(base:GetPivot())
		Coloration.appliquer(c, Coloration.pour(BIOME, base:GetAttribute("Graine")))
		c.Parent = d
		cacher(base, 1)
		n[ch.niveau] += 1
	end
	d.Parent = Workspace
	return string.format("aperçu : %d proches, %d moyens", n.proche, n.moyen)
elseif ACTION == "annuler" then
	if arbres then
		arbres:Destroy()
	end
	return "plantation retirée"
end

-- Sol réel, lu une fois par case de 4 studs.
local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { Workspace.Terrain }
local lus, essais = {}, 0
local function sol(x, z)
	local cle = (x // 4) * 65536 + z // 4
	local connu = lus[cle]
	if connu == nil then
		essais += 1
		if essais % 20000 == 0 then
			task.wait()
		end
		local r = Workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -2500, 0), rayons)
		connu = if r then { r.Position.Y, sorteDe(r) } else false
		lus[cle] = connu
	end
	if connu then
		return connu[1], connu[2]
	end
	return nil, nil
end
local plants = Plan.plan(ZONE, sol)
local n = {}
for _, p in plants do
	n[p.genre] = (n[p.genre] or 0) + 1
end
local texte = {}
for genre, combien in n do
	table.insert(texte, genre .. " " .. combien)
end
table.sort(texte)
local resume = string.format("%d arbres (%s)", #plants, table.concat(texte, ", "))
if ACTION == "compter" then
	return resume
end

if arbres then
	arbres:Destroy()
end
arbres = Instance.new("Folder")
arbres.Name, arbres.Parent = "Arbres", region
local source, poses, manquants = RS.ModelesArbres.loin, 0, 0
for _, p in plants do
	local base = source:FindFirstChild(p.modele)
	if base == nil then
		manquants += 1
		continue
	end
	local g = Coloration.graine(p.x, p.z)
	local m = base:Clone()
	m.Name = "Arbre_" .. p.modele
	m:SetAttribute("Modele", p.modele)
	m:SetAttribute("Biome", BIOME)
	m:SetAttribute("Graine", g)
	Coloration.appliquer(m, Coloration.pour(BIOME, g))
	m.WorldPivot = CFrame.identity
	m:ScaleTo(p.echelle)
	for _, q in m:GetChildren() do
		if q:IsA("BasePart") and q.CanCollide and q.Size.Y < POUSSE then
			q.CanCollide, q.CanQuery = false, false
		end
	end
	m:PivotTo(CFrame.new(p.x, p.y - ENFOUI, p.z) * CFrame.Angles(0, (g % 628) / 100, 0))
	CollectionService:AddTag(m, "ArbrePremium")
	m.Parent = arbres
	poses += 1
	if poses % PAR_PAUSE == 0 then
		task.wait()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Arbres " .. DOSSIER)
return string.format(
	"%s ; %d posés, %d modèles manquants, %d triangles en version lointaine, %d s",
	resume,
	poses,
	manquants,
	poses * TRIS.loin,
	os.clock() - debut
)
