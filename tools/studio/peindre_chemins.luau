-- Place, ruelles et chemins du Val d'Aube : cases peintes de SolsData, sans changer la forme du sol. En Edit, sous
-- verrou. Plan : docs/refonte/donnees/plan_val_daube.json (rues, place) et src/shared/data/carte/Routes.lua (routes).
-- "installer" : variantes et cases (SolsData, comme installer_sols.luau). "peindre" : relançable, garde la première
-- sauvegarde de chaque morceau (matière + remplissage) dans ServerStorage.Sauvegarde_Chemins. "retablir" : la remet.
-- Rangé dans un ModuleScript : return function(reglages) ; appelé seul, il suffit d'ôter la première et la dernière ligne.
return function(reglages: { mode: string, budget: number?, debut: number?, sols: any })
	local VOXEL, BLOC = 4, 48 -- studs ; voxels par côté d'un morceau
	local FOND = 3 -- voxels repeints sous la surface
	local SOUS, SUR = 40, 24 -- studs lus sous et sur le sol du morceau
	local COEUR_MINI = 3 -- studs : sous 2,83 (demi-diagonale d'une case), un chemin en biais se couperait
	local X0, X1, Z0, Z1 = -2300, 1748, 5140, 9200 -- calés sur 4 studs, garder les mêmes pour rétablir

	-- « type,largeur;x,z;... » : r = route de campagne, v = rue du village, p = accès d'une porte, u = usure sur la place.
	local TRACES = {
		"r,13;-228,7124;-283,7011;-304,6958;-318,6934;-338,6915;-383,6882;-401,6861;-469,6754;-495,6689;-510,6666;-552,6629;-576,6615;-711,6576;-822,6559;-849,6562;-902,6580;-930,6584;-1000,6575;-1056,6573;-1112,6568;-1196,6571;-1251,6564;-1279,6562;-1335,6568;-1362,6565;-1388,6554;-1516,6467;-1541,6456;-1609,6440;-1682,6397;-1803,6362;-1871,6347;-1936,6321;-1991,6309;-2016,6296;-2035,6276;-2078,6203;-2112,6126;-2155,6055;-2177,6003;-2193,5980;-2248,5937",
		"r,12;-230,7130;-204,7140;-177,7147;-121,7149;-68,7168;-18,7193;36,7237;83,7268;102,7288;138,7348;175,7389;192,7412;232,7501;252,7554;264,7579;283,7599;328,7632;347,7653;377,7701;432,7764;476,7818;504,7850;524,7902;531,7914;552,7932;588,7954;619,7982;652,8008;703,8056;709,8068;710,8082;702,8138;706,8193;698,8234;698,8248;706,8275;720,8300;729,8310;775,8341;784,8352;796,8377;814,8459;823,8543;822,8557;804,8594;801,8608;802,8622;807,8635;827,8672;831,8699;829,8727;821,8754;800,8806;804,8875;784,8928;771,9010;749,9091;738,9117",
		"v,9;-150,7084;-90,7062;-20,7050;60,7058;140,7046;215,7058",
		"v,7;-206,7050;-196,7000;-168,6950;-150,6905;-158,6862;-150,6830", -- jusqu'à la berge : le lavoir
		"v,8;-262,7092;-330,7078;-410,7088;-500,7070;-580,7084",
		"v,7;40,7056;32,7010;4,6970;-70,6950;-100,6912;-151,6893", -- rejoint la ruelle du lavoir
		"f,6;-580,7084;-622,7090", -- f : le chemin se perd dans le pré
		"f,6;215,7058;256,7066",
		"p,6;-179,7163;-177,7147",
		"p,6;-140,7158;-141,7148",
		"p,8;-299,7136;-268,7128", -- auberge
		"p,7;-21,7031;-20,7050", -- cour de la forge
		"p,6;-40,7026;-30,7036;-20,7050",
		"p,6;3,7074;6,7053",
		"p,6;-60,7074;-62,7057",
		"p,6;-57,7143;-62,7156;-66,7168",
		"p,8;-136,7040;-150,7056;-164,7066", -- halle vers la place
		"u,7;-283,7011;-228,7100;-215,7135;-177,7147",
		"u,7;-268,7128;-225,7118;-212,7090;-150,7084",
		"u,6;-206,7050;-212,7090;-262,7092",
	}
	local PLACE = {
		{ -278, 7122 },
		{ -262, 7078 },
		{ -212, 7046 },
		{ -160, 7056 },
		{ -140, 7092 },
		{ -152, 7130 },
		{ -196, 7158 },
		{ -236, 7180 },
		{ -274, 7168 },
	}
	local VILLAGE = { -520, 240, 6880, 7240 } -- bords x puis z : ici la terre brute des assises est repeinte

	local MaterialService, ServerStorage =
		game:GetService("MaterialService"), game:GetService("ServerStorage")
	local EncodingService = game:GetService("EncodingService")
	local Terrain, Sols = workspace.Terrain, reglages.sols
	local ENCODAGE = Enum.CompressionAlgorithm.Zstd

	if reglages.mode == "installer" then
		for nom, m in Sols.matieres do
			local v = MaterialService:FindFirstChild(Sols.PREFIXE .. nom)
				or Instance.new("MaterialVariant")
			v.Name, v.BaseMaterial = Sols.PREFIXE .. nom, Enum.Material[m.base]
			v.ColorMap, v.NormalMap = `rbxassetid://{m.couleur}`, `rbxassetid://{m.relief}`
			v.RoughnessMap, v.StudsPerTile = `rbxassetid://{m.rugosite}`, m.carreau
			v.MaterialPattern, v.Parent = Enum.MaterialPattern.Organic, MaterialService
		end
		for _, c in Sols.cases do
			local teinte =
				Color3.fromRGB(table.unpack(if Sols.VARIANTES then c.teinte else c.secours))
			local variante = if Sols.VARIANTES then Sols.PREFIXE .. c.matiere else ""
			Terrain:SetMaterialSlot(
				c.numero,
				Enum.Material[Sols.matieres[c.matiere].base],
				variante,
				teinte
			)
		end
		return "variantes et cases installées"
	end

	local ici = Sols.regions.val_daube
	local PAVE, USE = Sols.cases[ici.pave].numero, Sols.cases[ici.pave_use].numero
	local CHEMIN, LISIERE = Sols.cases[ici.route].numero, Sols.cases[ici.lisiere].numero
	local BATTUE = Sols.cases[ici.battue].numero
	local RIVE, FALAISE = Sols.cases[ici.Mud].numero, Sols.cases[ici.Rock].numero
	local GROUND = 14 -- case d'origine de la terre, posée par poser_village.luau sous les bâtiments
	local RANG = { [LISIERE] = 1, [CHEMIN] = 2, [BATTUE] = 3, [USE] = 4, [PAVE] = 5 }

	local segments = {}
	for _, trace in TRACES do
		local parts = string.split(trace, ";")
		local tete = string.split(parts[1], ",")
		for k = 2, #parts - 1 do
			local a, b = string.split(parts[k], ","), string.split(parts[k + 1], ",")
			table.insert(segments, {
				genre = tete[1],
				demi = tonumber(tete[2]) / 2,
				x = tonumber(a[1]),
				z = tonumber(a[2]),
				dx = tonumber(b[1]) - tonumber(a[1]),
				dz = tonumber(b[2]) - tonumber(a[2]),
			})
		end
	end
	local function axe(s, x, z)
		local t =
			math.clamp(((x - s.x) * s.dx + (z - s.z) * s.dz) / (s.dx * s.dx + s.dz * s.dz), 0, 1)
		return math.sqrt((x - s.x - s.dx * t) ^ 2 + (z - s.z - s.dz * t) ^ 2)
	end
	local function bordPlace(x, z) -- distance signée, négative sur la place
		local mini, dedans = math.huge, false
		for i, a in PLACE do
			local b = PLACE[i % #PLACE + 1]
			mini = math.min(
				mini,
				axe({ x = a[1], z = a[2], dx = b[1] - a[1], dz = b[2] - a[2] }, x, z)
			)
			if
				(a[2] > z) ~= (b[2] > z)
				and x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1]
			then
				dedans = not dedans
			end
		end
		return if dedans then -mini else mini
	end

	local function choisir(proches, x, z, avecPlace)
		local grain = math.noise(x * 0.293 + 0.5, z * 0.271 + 0.5, 97.1)
		local moyen = math.noise(x / 17 + 0.3, z / 17 + 0.7, 33.3)
		local large = math.noise(x / 43 + 0.1, z / 43 + 0.6, 12.9)
		local case, rang = nil, 0
		local function proposer(n)
			if RANG[n] > rang then
				case, rang = n, RANG[n]
			end
		end
		local bord = if avecPlace then bordPlace(x, z) else math.huge
		local usure = false
		for _, s in proches do
			local a = axe(s, x, z)
			if s.genre == "u" then
				usure = usure or a < s.demi * 0.7 + 4 * moyen
			elseif s.genre == "f" then
				if a < 3 + 3 * grain then
					proposer(LISIERE)
				end
			else
				local coeur = math.max(COEUR_MINI, s.demi * 0.85 + 2.2 * grain + 1.5 * moyen)
				if a < coeur then
					-- Pierres de plus en plus rares en s'éloignant de la place ; le milieu, usé, est tassé et lisse.
					local pierres = 1 - bord / 60 + 0.9 * moyen + 0.5 * grain
					local milieu = a < math.max(2, coeur * 0.62) + 1.2 * grain
					if
						s.genre ~= "p"
						and pierres > 0.5
						and not (milieu and bord > 12 and moyen > -0.15)
					then
						proposer(USE)
					else
						proposer(if milieu then BATTUE else CHEMIN)
					end
				elseif a < coeur + 3.4 + 2.5 * grain then
					proposer(LISIERE)
				end
			end
		end
		local e = bord + 5 * moyen + 4 * grain
		if e < -8 then
			proposer(
				if (usure and large + 0.6 * grain > -0.2) or moyen + 0.3 * grain > 0.4
					then USE
					else PAVE
			)
		elseif e < -1 then
			proposer(USE)
		elseif e < 2.5 then
			proposer(if grain > 0 then USE else CHEMIN)
		elseif e < 8 then
			proposer(LISIERE)
		end
		return case, grain
	end

	local garde = ServerStorage:FindFirstChild("Sauvegarde_Chemins") or Instance.new("Folder")
	garde.Name, garde.Parent = "Sauvegarde_Chemins", ServerStorage
	local cote = BLOC * VOXEL
	local large, long = math.ceil((X1 - X0) / cote), math.ceil((Z1 - Z0) / cote)
	local rayon = RaycastParams.new()
	rayon.FilterType, rayon.IgnoreWater = Enum.RaycastFilterType.Include, true
	rayon.FilterDescendantsInstances = { Terrain }
	local depart, total, morceaux = os.clock(), 0, 0
	for numero = reglages.debut or 1, large * long do
		if os.clock() - depart > (reglages.budget or 40) then
			return `à suivre : debut = {numero} sur {large * long}, {total} cases`
		end
		local x, z = X0 + (numero - 1) % large * cote, Z0 + (numero - 1) // large * cote
		local vieux = garde:FindFirstChild(`{x}_{z}`)
		if reglages.mode == "retablir" then
			if vieux then
				local taille, y0 = vieux:GetAttribute("taille"), vieux:GetAttribute("y0")
				local zone =
					Region3.new(Vector3.new(x, y0, z), Vector3.new(x, y0, z) + taille * VOXEL)
				local lu = Terrain:ReadVoxelChannels(
					zone,
					VOXEL,
					{ "SolidMaterialIndex", "SolidOccupancy" }
				)
				local copie = EncodingService:DecompressBuffer(
					EncodingService:Base64Decode(buffer.fromstring(vieux.Value)),
					ENCODAGE
				)
				local place = 0
				for a = 1, taille.X do
					for b = 1, taille.Y do
						for c = 1, taille.Z do
							-- Seules nos cases reviennent : un sol refait depuis par un autre outil reste.
							if
								RANG[lu.SolidMaterialIndex[a][b][c]]
								and buffer.readu8(copie, place) > 1
							then
								lu.SolidMaterialIndex[a][b][c] = buffer.readu8(copie, place)
							end
							place += 2
						end
					end
				end
				Terrain:WriteVoxelChannels(zone, VOXEL, {
					SolidMaterialIndex = lu.SolidMaterialIndex,
					SolidOccupancy = lu.SolidOccupancy,
				})
				vieux:Destroy()
				morceaux += 1
				task.wait()
			end
			continue
		end

		local village = x < VILLAGE[2]
			and x + cote > VILLAGE[1]
			and z < VILLAGE[4]
			and z + cote > VILLAGE[3]
		local proches = {}
		for _, s in segments do
			local m = s.demi + 10
			if
				math.max(s.x, s.x + s.dx) > x - m
				and math.min(s.x, s.x + s.dx) < x + cote + m
				and math.max(s.z, s.z + s.dz) > z - m
				and math.min(s.z, s.z + s.dz) < z + cote + m
			then
				table.insert(proches, s)
			end
		end
		if #proches == 0 and not village then
			continue
		end
		local bas, haut = math.huge, -math.huge
		for i = 0, 12 do
			for j = 0, 12 do
				local r = workspace:Raycast(
					Vector3.new(x + cote * i / 12, 3000, z + cote * j / 12),
					Vector3.yAxis * -4000,
					rayon
				)
				if r then
					bas, haut = math.min(bas, r.Position.Y), math.max(haut, r.Position.Y)
				end
			end
		end
		if bas == math.huge then
			continue
		end
		local y0, y1 =
			math.floor((bas - SOUS) / VOXEL) * VOXEL, math.ceil((haut + SUR) / VOXEL) * VOXEL
		if vieux then -- même boîte que la sauvegarde : elle dit la matière d'origine de chaque colonne
			y0 = vieux:GetAttribute("y0")
			y1 = y0 + vieux:GetAttribute("taille").Y * VOXEL
		end
		local zone = Region3.new(Vector3.new(x, y0, z), Vector3.new(x + cote, y1, z + cote))
		local lu = Terrain:ReadVoxelChannels(
			zone,
			VOXEL,
			{ "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
		)
		local index, plein, eau, taille =
			lu.SolidMaterialIndex, lu.SolidOccupancy, lu.LiquidOccupancy, lu.Size
		local copie
		if vieux then
			copie = EncodingService:DecompressBuffer(
				EncodingService:Base64Decode(buffer.fromstring(vieux.Value)),
				ENCODAGE
			)
		else
			copie = buffer.create(taille.X * taille.Y * taille.Z * 2)
			local place = 0
			for a = 1, taille.X do
				for b = 1, taille.Y do
					for c = 1, taille.Z do
						buffer.writeu8(copie, place, index[a][b][c])
						buffer.writeu8(copie, place + 1, math.round(plein[a][b][c] * 255))
						place += 2
					end
				end
			end
		end
		-- Surface de chaque colonne, et matière d'origine (-1 sous l'eau).
		local dessus, avant = {}, {}
		for a = 1, taille.X do
			dessus[a], avant[a] = {}, {}
			for c = 1, taille.Z do
				local b = taille.Y
				while b > 1 and plein[a][b][c] <= 0 do
					b -= 1
				end
				dessus[a][c] = b
				local origine = 0
				if eau[a][b][c] > 0 or b < taille.Y and eau[a][b + 1][c] > 0 then
					origine = -1
				end
				local n = taille.Y
				while origine == 0 and n > 0 do
					origine =
						buffer.readu8(copie, (((a - 1) * taille.Y + n - 1) * taille.Z + c - 1) * 2)
					n -= 1
				end
				avant[a][c] = origine
			end
		end
		local change = 0
		for a = 1, taille.X do
			for c = 1, taille.Z do
				local ancien = avant[a][c]
				if ancien > 1 then -- ni vide ni lit de rivière
					local px, pz = x + (a - 0.5) * VOXEL, z + (c - 0.5) * VOXEL
					local case, grain = choisir(proches, px, pz, village)
					local dansVillage = village
						and px > VILLAGE[1]
						and px < VILLAGE[2]
						and pz > VILLAGE[3]
						and pz < VILLAGE[4]
					if not case and dansVillage and ancien == GROUND then
						case = if grain > 0.1 then CHEMIN else BATTUE
					elseif not case and dansVillage and ancien ~= CHEMIN then
						for _, v in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
							local n = avant[a + v[1]] and avant[a + v[1]][c + v[2]]
							if n == GROUND and grain > -0.25 then
								case = LISIERE
							end
						end
					elseif not case and ancien == CHEMIN then
						case = LISIERE -- ancien bas-côté effiloché : il devient l'herbe piétinée du bord
					end
					if case == LISIERE and (ancien == RIVE or ancien == FALAISE) then
						case = nil
					end
					local present = index[a][dessus[a][c]][c]
					if not case and RANG[present] then
						case = ancien -- peint lors d'un passage précédent, plus voulu
					end
					if case and case ~= present then
						for b = math.max(1, dessus[a][c] - FOND), dessus[a][c] do
							if index[a][b][c] > 1 then
								index[a][b][c] = case
							end
						end
						change += 1
					end
				end
			end
		end
		if change > 0 then
			if not vieux then
				vieux = Instance.new("StringValue")
				vieux.Name = `{x}_{z}`
				vieux.Value = buffer.tostring(
					EncodingService:Base64Encode(EncodingService:CompressBuffer(copie, ENCODAGE, 9))
				)
				vieux:SetAttribute("y0", y0)
				vieux:SetAttribute("taille", taille)
				vieux.Parent = garde
			end
			Terrain:WriteVoxelChannels(
				zone,
				VOXEL,
				{ SolidMaterialIndex = index, SolidOccupancy = plein }
			)
			total += change
			morceaux += 1
		end
		task.wait()
	end
	local octets = 0
	for _, v in garde:GetChildren() do
		octets += #v.Value
	end
	if octets == 0 then
		garde:Destroy()
	end
	return `{reglages.mode} fini : {total} cases, {morceaux} morceaux, sauvegarde {octets // 1024} Ko, {math.round(
		os.clock() - depart
	)} s`
end
