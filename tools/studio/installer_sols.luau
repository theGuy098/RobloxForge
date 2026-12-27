-- Matières peintes du terrain (SolsData). Rejouable : variantes et cases mises à jour, jamais doublées.
-- "installer" : MaterialVariant + cases du terrain. "peindre" : dans la zone, remplace les matières d'origine par
-- les cases de la région (la forme du sol et l'eau ne changent pas), après avoir gardé les matières d'origine dans
-- ServerStorage.Sauvegarde_Sols. "retablir" : remet ces matières d'origine et retire la sauvegarde.
-- SolsData est lu dans ServerStorage._Test_sols, sinon dans ReplicatedStorage.Shared.data.

local REGLAGES = {
	mode = "installer",
	region = "val_daube",
	-- Val d'Aube entier ; la zone est découpée depuis son coin, garder les mêmes bords pour rétablir.
	x0 = -2252,
	x1 = 1748,
	z0 = 5152,
	z1 = 9152,
	budget = 60, -- secondes par appel ; relancer avec `debut` = le numéro rendu
	debut = 1,
	fin = 256, -- dernier morceau
}

local VOXEL = 4 -- studs
local BLOC = 64 -- voxels par côté d'un morceau

local MaterialService = game:GetService("MaterialService")
local Terrain = workspace.Terrain
local essai = game:GetService("ServerStorage"):FindFirstChild("_Test_sols")
local module = (essai and essai:FindFirstChild("SolsData"))
	or (game:GetService("ReplicatedStorage") :: any).Shared.data.SolsData
local Sols = require(module:Clone()) :: any

if REGLAGES.mode == "installer" then
	for nom, m in Sols.matieres do
		local variante = MaterialService:FindFirstChild(Sols.PREFIXE .. nom)
			or Instance.new("MaterialVariant")
		variante.Name = Sols.PREFIXE .. nom
		variante.BaseMaterial = Enum.Material[m.base]
		variante.ColorMap = `rbxassetid://{m.couleur}`
		variante.NormalMap = `rbxassetid://{m.relief}`
		variante.RoughnessMap = `rbxassetid://{m.rugosite}`
		variante.StudsPerTile = m.carreau
		variante.MaterialPattern = Enum.MaterialPattern.Organic -- tourne et décale chaque carreau : pas de motif répété
		variante.Parent = MaterialService
	end
	for _, c in Sols.cases do
		local m = Sols.matieres[c.matiere]
		Terrain:SetMaterialSlot(
			c.numero,
			Enum.Material[m.base],
			if Sols.VARIANTES then Sols.PREFIXE .. c.matiere else "", -- images blanches sur téléphone, voir SolsData
			Color3.fromRGB(table.unpack(if Sols.VARIANTES then c.teinte else c.secours))
		)
	end
	return "matières et cases installées"
end

-- Tracés du Val d'Aube, « largeur;x,z;... » (studs), tirés de src/shared/data/carte/Routes.lua.
local ROUTES =
	"13;-228,7124;-283,7011;-304,6958;-318,6934;-338,6915;-383,6882;-401,6861;-469,6754;-495,6689;-510,6666;-552,6629;-576,6615;-711,6576;-822,6559;-849,6562;-902,6580;-930,6584;-1000,6575;-1056,6573;-1112,6568;-1196,6571;-1251,6564;-1279,6562;-1335,6568;-1362,6565;-1388,6554;-1516,6467;-1541,6456;-1609,6440;-1682,6397;-1803,6362;-1871,6347;-1936,6321;-1991,6309;-2016,6296;-2035,6276;-2078,6203;-2112,6126;-2155,6055;-2177,6003;-2193,5980;-2248,5937;-2267,5916;-2310,5844;-2344,5767|12;-230,7130;-204,7140;-177,7147;-121,7149;-68,7168;-18,7193;36,7237;83,7268;102,7288;138,7348;175,7389;192,7412;232,7501;252,7554;264,7579;283,7599;328,7632;347,7653;377,7701;432,7764;476,7818;504,7850;524,7902;531,7914;552,7932;588,7954;619,7982;652,8008;703,8056;709,8068;710,8082;702,8138;706,8193;698,8234;698,8248;706,8275;720,8300;729,8310;775,8341;784,8352;796,8377;814,8459;823,8543;822,8557;804,8594;801,8608;802,8622;807,8635;827,8672;831,8699;829,8727;821,8754;800,8806;804,8875;784,8928;771,9010;749,9091;738,9117;716,9153;705,9179;699,9248"
local BAS_COTE = 10 -- studs au-delà de la demi-largeur : bord effiloché compris (CarteSols, `road`)
local EPAISSEUR = 130 -- studs lus sous le point le plus bas : le terrain a 96 studs d'épaisseur
local MARGE_HAUTE = 60 -- studs au-dessus du point le plus haut trouvé au rayon
local ENCODAGE = Enum.CompressionAlgorithm.Zstd

local EncodingService = game:GetService("EncodingService")
local ServerStorage = game:GetService("ServerStorage")

local segments = {}
for trace in string.gmatch(ROUTES, "[^|]+") do
	local parts = string.split(trace, ";")
	local limite = (tonumber(parts[1]) :: number) / 2 + BAS_COTE
	for k = 2, #parts - 1 do
		local a, b = string.split(parts[k], ","), string.split(parts[k + 1], ",")
		table.insert(
			segments,
			{ tonumber(a[1]), tonumber(a[2]), tonumber(b[1]), tonumber(b[2]), limite }
		)
	end
end

local function surRoute(proches: { any }, x: number, z: number): boolean
	for _, s in proches do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local t = math.clamp(
			((x - s[1]) * dx + (z - s[2]) * dz) / math.max(dx * dx + dz * dz, 1e-6),
			0,
			1
		)
		local ex, ez = x - s[1] - dx * t, z - s[2] - dz * t
		if ex * ex + ez * ez < s[5] * s[5] then
			return true
		end
	end
	return false
end

-- Case d'origine de chaque matière, lue dans le terrain plutôt que supposée.
local region = Sols.regions[REGLAGES.region]
local echange: { [number]: number } = {}
local terre
for numero = 2, 22 do
	local base = Terrain:GetMaterialSlot(numero)
	if base and region[base.Name] then
		echange[numero] = Sols.cases[region[base.Name]].numero
		if base == Enum.Material.Ground then
			terre = numero
		end
	end
end
local chemin = Sols.cases[region.route].numero

local sauvegarde = ServerStorage:FindFirstChild("Sauvegarde_Sols")
if not sauvegarde then
	sauvegarde = Instance.new("Folder")
	sauvegarde.Name = "Sauvegarde_Sols"
	sauvegarde.Parent = ServerStorage
end

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include
rayon.FilterDescendantsInstances = { Terrain }
rayon.IgnoreWater = true

local cote = BLOC * VOXEL
local large = math.ceil((REGLAGES.x1 - REGLAGES.x0) / cote)
local long = math.ceil((REGLAGES.z1 - REGLAGES.z0) / cote)
local depart, changes, morceaux = os.clock(), 0, 0

for numero = REGLAGES.debut, math.min(REGLAGES.fin, large * long) do
	if os.clock() - depart > REGLAGES.budget then
		return `à suivre : debut = {numero} sur {large * long}, {changes} voxels`
	end
	local x = REGLAGES.x0 + (numero - 1) % large * cote
	local z = REGLAGES.z0 + (numero - 1) // large * cote
	local x2, z2 = math.min(x + cote, REGLAGES.x1), math.min(z + cote, REGLAGES.z1)
	local garde = sauvegarde:FindFirstChild(`{x}_{z}`)

	if REGLAGES.mode == "retablir" then
		if garde then
			local y0, y1 = garde:GetAttribute("y0"), garde:GetAttribute("y1")
			local zone = Region3.new(
				Vector3.new(x, y0, z),
				Vector3.new(garde:GetAttribute("x2"), y1, garde:GetAttribute("z2"))
			)
			local lu =
				Terrain:ReadVoxelChannels(zone, VOXEL, { "SolidMaterialIndex", "SolidOccupancy" })
			local copie = EncodingService:DecompressBuffer(
				EncodingService:Base64Decode(buffer.fromstring(garde.Value)),
				ENCODAGE
			)
			local place = 0
			for a = 1, lu.Size.X do
				for b = 1, lu.Size.Y do
					local ligne = lu.SolidMaterialIndex[a][b]
					for c = 1, lu.Size.Z do
						-- Le sol a pu être remodelé depuis : seules nos cases sont remises à l'origine.
						local avant = buffer.readu8(copie, place)
						if ligne[c] > 22 and avant > 1 then
							ligne[c] = avant
							changes += 1
						end
						place += 1
					end
				end
			end
			Terrain:WriteVoxelChannels(
				zone,
				VOXEL,
				{ SolidMaterialIndex = lu.SolidMaterialIndex, SolidOccupancy = lu.SolidOccupancy }
			)
			garde:Destroy()
		end
	else
		local bas, haut = math.huge, -math.huge
		for i = 0, 8 do
			for j = 0, 8 do
				local sol = workspace:Raycast(
					Vector3.new(x + (x2 - x) * i / 8, 3000, z + (z2 - z) * j / 8),
					Vector3.new(0, -4000, 0),
					rayon
				)
				if sol then
					bas, haut = math.min(bas, sol.Position.Y), math.max(haut, sol.Position.Y)
				end
			end
		end
		if bas < math.huge then
			local y0 = math.floor((bas - EPAISSEUR) / VOXEL) * VOXEL
			local y1 = math.ceil((haut + MARGE_HAUTE) / VOXEL) * VOXEL
			local zone = Region3.new(Vector3.new(x, y0, z), Vector3.new(x2, y1, z2))
			local lu =
				Terrain:ReadVoxelChannels(zone, VOXEL, { "SolidMaterialIndex", "SolidOccupancy" })
			local index = lu.SolidMaterialIndex
			local proches = {}
			for _, s in segments do
				if
					math.max(s[1], s[3]) > x - s[5]
					and math.min(s[1], s[3]) < x2 + s[5]
					and math.max(s[2], s[4]) > z - s[5]
					and math.min(s[2], s[4]) < z2 + s[5]
				then
					table.insert(proches, s)
				end
			end
			local copie = buffer.create(lu.Size.X * lu.Size.Y * lu.Size.Z)
			local place, touche = 0, 0
			for a = 1, lu.Size.X do
				local route = table.create(lu.Size.Z, false)
				if #proches > 0 then
					for c = 1, lu.Size.Z do
						route[c] = surRoute(proches, x + (a - 0.5) * VOXEL, z + (c - 0.5) * VOXEL)
					end
				end
				for b = 1, lu.Size.Y do
					local ligne = index[a][b]
					for c = 1, lu.Size.Z do
						local avant = ligne[c]
						if avant ~= 0 then
							buffer.writeu8(copie, place, avant)
							local nouveau = echange[avant]
							if nouveau then
								ligne[c] = if avant == terre and route[c] then chemin else nouveau
								touche += 1
							end
						end
						place += 1
					end
				end
			end
			if touche > 0 then
				if not garde then -- une zone déjà peinte garde sa première sauvegarde, la vraie
					garde = Instance.new("StringValue")
					garde.Name = `{x}_{z}`
					garde.Value = buffer.tostring(
						EncodingService:Base64Encode(
							EncodingService:CompressBuffer(copie, ENCODAGE, 9)
						)
					)
					garde:SetAttribute("y0", y0)
					garde:SetAttribute("y1", y1)
					garde:SetAttribute("x2", x2)
					garde:SetAttribute("z2", z2)
					garde.Parent = sauvegarde
				end
				Terrain:WriteVoxelChannels(
					zone,
					VOXEL,
					{ SolidMaterialIndex = index, SolidOccupancy = lu.SolidOccupancy }
				)
				changes += touche
				morceaux += 1
			end
		end
	end
	task.wait()
end
local octets = 0
for _, garde in sauvegarde:GetChildren() do
	octets += #garde.Value
end
if #sauvegarde:GetChildren() == 0 then
	sauvegarde:Destroy()
end
return `{REGLAGES.mode} fini : {changes} voxels, {morceaux} morceaux, sauvegarde {octets // 1024} Ko, {math.round(
	os.clock() - depart
)} s`
