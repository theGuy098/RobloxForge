--!nocheck
-- Scène d'essai de la lumière (refonte) : une anse, un chenal, une falaise et un sous-bois dense, posés LOIN du Val
-- d'Aube (centre 6000, 60, 7000). À coller dans un ModuleScript de ServerStorage puis à appeler en Edit :
--   local T = require(module) ; T.terrain() ; T.arbres(biblio, coloration) ; T.regler(moment) ; T.rayons(...) ; T.effacer()
-- Après `regler`, attendre 8 s avant toute capture : reflets et brume suivent la carte d'environnement avec retard.
-- `biblio` : dossier avec `proche` et `moyen` (mêmes modèles que tools/studio/installer_arbres.luau, « bibliotheque »).
local T = {}
local Lighting = game:GetService("Lighting")
local Terrain = workspace.Terrain
T.C = Vector3.new(6000, 60, 7000)
local DEMI = 480 -- studs : demi-côté du terrain d'essai
local BAS, HAUT = -24, 136
local AXE = Vector3.new(-0.968, 0, 0.25) -- azimut du soleil couchant (latitude 38)

local function lisse(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Distance normalisée au bord de l'eau : < 1 dans l'eau.
local function eau(x, z)
	local n = math.noise(x / 60, z / 60, 3) * 0.22
	local lac = math.sqrt((x / 135) ^ 2 + (z / 72) ^ 2) + n
	-- chenal étroit vers l'est
	local cx = x - 100
	local axe = -cx * 0.26 + math.sin(cx / 22) * 5
	local chenal = if cx > 0 and cx < 150
		then math.abs(z - axe) / (15 + math.noise(cx / 25, 7) * 6)
		else 9
	return math.min(lac, chenal)
end
T.eau = eau
function T.hauteur(x, z)
	local e = eau(x, z)
	local r = math.sqrt(x * x + z * z)
	local h
	if e < 1 then
		h = -12 * lisse(1, 0.45, e)
	else
		h = 3.5 * lisse(1, 1.12, e)
			+ 5 * lisse(1.1, 2.6, e)
			+ math.noise(x / 45, z / 45, 9) * 3 * lisse(1.05, 1.6, e)
	end
	-- collines hors de l'axe du soleil
	if r > 1 then
		local ecart = math.abs(z / r - math.abs(x / r) * 0.25)
		h += 55 * lisse(230, 470, r) * lisse(0.16, 0.5, ecart) * (0.8 + math.noise(
			x / 90,
			z / 90,
			1
		) * 0.8)
	end
	-- falaise au couchant, à gauche du soleil
	local fx, fz = (x + 265) / 62, (z - 150) / 48
	local f = math.sqrt(fx * fx + fz * fz) + math.noise(x / 24, z / 24, 5) * 0.35
	local roche = 78 * lisse(1.05, 0.62, f) * (0.8 + math.noise(x / 15, z / 15, 2) * 0.45)
	return h + roche, roche > 4
end
local function matiere(x, z, h, roche, y)
	if roche then
		return if y > h - 5 and h > 62 then Enum.Material.Grass else Enum.Material.Rock
	end
	local e = eau(x, z)
	if e < 1.05 then
		return if math.noise(x / 9, z / 9, 4) > 0.18
			then Enum.Material.Rock
			else Enum.Material.Ground
	end
	if math.noise(x / 16, z / 16, 6) > 0.28 then
		return Enum.Material.Ground
	end
	return if math.noise(x / 30, z / 30, 8) > 0
		then Enum.Material.LeafyGrass
		else Enum.Material.Grass
end
function T.terrain()
	local pas = 80
	for ox = -DEMI, DEMI - pas, pas do
		for oz = -DEMI, DEMI - pas, pas do
			local nx, ny, nz = pas / 4, (HAUT - BAS) / 4, pas / 4
			local mat, occ, liq = table.create(nx), table.create(nx), table.create(nx)
			for i = 1, nx do
				mat[i], occ[i], liq[i] = {}, {}, {}
				for j = 1, ny do
					mat[i][j], occ[i][j], liq[i][j] =
						table.create(nz), table.create(nz), table.create(nz)
				end
				for k = 1, nz do
					local x, z = ox + (i - 0.5) * 4, oz + (k - 0.5) * 4
					local h, roche = T.hauteur(x, z)
					for j = 1, ny do
						local y = BAS + (j - 1) * 4
						local o = math.clamp((h - y) / 4, 0, 1)
						occ[i][j][k] = o
						mat[i][j][k] = if o > 0
							then matiere(x, z, h, roche, y + 2)
							else Enum.Material.Air
						liq[i][j][k] = if y < 0 and o < 1 then 1 else 0
					end
				end
			end
			local a = T.C + Vector3.new(ox, BAS, oz)
			Terrain:WriteVoxelChannels(
				Region3.new(a, a + Vector3.new(pas, HAUT - BAS, pas)),
				4,
				{ SolidMaterial = mat, SolidOccupancy = occ, LiquidOccupancy = liq }
			)
		end
		task.wait()
	end
end
function T.effacer()
	for x = -DEMI, DEMI - 160, 160 do
		Terrain:FillBlock(
			CFrame.new(T.C + Vector3.new(x + 80, (BAS + HAUT) / 2, 0)),
			Vector3.new(168, HAUT - BAS + 16, 2 * DEMI + 16),
			Enum.Material.Air
		)
		task.wait()
	end
	local d = workspace:FindFirstChild("_Test_lumiere_refonte")
	if d then
		d:Destroy()
	end
end
function T.dossier(nom)
	local r = workspace:FindFirstChild("_Test_lumiere_refonte") or Instance.new("Folder")
	r.Name = "_Test_lumiere_refonte"
	r.Parent = workspace
	if nom == nil then
		return r
	end
	local d = r:FindFirstChild(nom) or Instance.new("Folder")
	d.Name = nom
	d.Parent = r
	return d
end
local TONS = { -- ombre, milieu, lumière, tronc
	{ { 44, 66, 30 }, { 66, 94, 38 }, { 98, 128, 50 }, { 84, 62, 46 } },
	{ { 50, 70, 28 }, { 78, 100, 36 }, { 116, 134, 48 }, { 92, 70, 52 } },
	{ { 34, 56, 34 }, { 48, 78, 42 }, { 70, 104, 54 }, { 74, 54, 42 } },
}
function T.arbre(biblio, nom, x, z, echelle, niveau, rng)
	local src = biblio[niveau]:FindFirstChild(nom)
	if not src then
		return
	end
	local m = src:Clone()
	local ton = TONS[if string.match(nom, "^sapin")
			or string.match(nom, "^epicea")
			or string.match(nom, "^pin")
		then 3
		else rng:NextInteger(1, 2)]
	for _, p in m:GetChildren() do
		local c = if p.Name == "Feuilles_ombre"
			then ton[1]
			elseif p.Name == "Feuilles_milieu" then ton[2]
			elseif p.Name == "Feuilles_lumiere" then ton[3]
			else ton[4]
		p.Color = Color3.fromRGB(c[1], c[2], c[3])
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Color = p.Color
		end
	end
	m:ScaleTo(echelle)
	local h = T.hauteur(x, z)
	m:PivotTo(
		CFrame.new(T.C + Vector3.new(x, h - 0.6, z)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	)
	return m
end
-- Forêt : rive nord et sud, chenal bordé, sous-bois dense au sud ; ouverture basse dans l'axe du soleil.
function T.arbres(biblio)
	local rng = Random.new(41)
	local d = T.dossier("Arbres")
	d:ClearAllChildren()
	local poses, lot = {}, {}
	local RIVES = {
		"saule_03",
		"erable_fourchu_02",
		"frene_02",
		"hetre_02",
		"chene_03",
		"orme_02",
		"bouleau_03",
	}
	local GRANDS = {
		"sapin_04",
		"epicea_04",
		"sapin_03",
		"epicea_03",
		"pin_sylvestre_04",
		"hetre_04",
		"orme_04",
	}
	local BOIS = {
		"chene_04",
		"hetre_04",
		"chataignier_04",
		"orme_04",
		"chene_03",
		"chataignier_03",
		"saule_04",
	}
	local function essayer(x, z, liste, ecart, emin, emax)
		local e = eau(x, z)
		if e < 1.06 then
			return
		end
		local h, roche = T.hauteur(x, z)
		if roche and h < 60 then
			return
		end
		for _, p in poses do
			if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < ecart * ecart then
				return
			end
		end
		table.insert(poses, { x, z })
		local proche = math.sqrt(x * x + z * z) < 250
		local m = T.arbre(
			biblio,
			liste[rng:NextInteger(1, #liste)],
			x,
			z,
			rng:NextNumber(emin, emax),
			if proche then "proche" else "moyen",
			rng
		)
		if m then
			table.insert(lot, m)
		end
		if #lot >= 15 then
			for _, a in lot do
				a.Parent = d
			end
			table.clear(lot)
			task.wait()
		end
	end
	-- sous-bois dense (scène de nuit) : z de -95 à -250
	for _ = 1, 700 do
		essayer(rng:NextNumber(-130, 110), rng:NextNumber(-255, -88), BOIS, 17, 1.15, 1.5)
	end
	-- bords du chenal : grands conifères
	for _ = 1, 260 do
		local cx = rng:NextNumber(5, 170)
		local bord = -cx * 0.26 + rng:NextNumber(-46, 46)
		essayer(100 + cx, bord, GRANDS, 12, 1, 1.35)
	end
	-- autour du lac
	for _ = 1, 1500 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local r = rng:NextNumber(80, 300)
		local x, z = math.cos(a) * r * 1.2, math.sin(a) * r
		local rr = math.sqrt(x * x + z * z)
		local ecart = math.abs(z / rr - math.abs(x / rr) * 0.25)
		if ecart < 0.1 then
			if rr > 210 then
				essayer(x, z, RIVES, 22, 0.55, 0.8) -- trouée du soleil : arbres bas et lointains
			end
		else
			essayer(
				x,
				z,
				if x > 40 or rng:NextNumber() < 0.45 then GRANDS else RIVES,
				15,
				0.9,
				1.25
			)
		end
	end
	for _, a in lot do
		a.Parent = d
	end
	return #poses
end
local function effet(classe, nom)
	local e = Lighting:FindFirstChildOfClass(classe) or Instance.new(classe)
	if nom and e.Name ~= nom then
		e.Name = nom
	end
	e.Parent = Lighting
	return e
end
local function ecrire(o, v)
	for k, x in v do
		o[k] = if type(x) == "table" then Color3.fromRGB(x[1], x[2], x[3]) else x
	end
end
-- m = { L = Lighting, A = Atmosphere, G = étalonnage, B = bloom, R = SunRays, N = nuages, E = eau, S = ciel }
function T.regler(m)
	ecrire(Lighting, m.L or {})
	ecrire(effet("Atmosphere"), m.A or {})
	ecrire(effet("ColorCorrectionEffect"), m.G or {})
	ecrire(effet("BloomEffect"), m.B or {})
	ecrire(effet("SunRaysEffect"), m.R or {})
	ecrire(effet("Sky"), m.S or {})
	effet("ColorGradingEffect").TonemapperPreset = Enum.TonemapperPreset.Default
	local n = Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	n.Parent = Terrain
	ecrire(n, m.N or {})
	ecrire(Terrain, m.E or {})
end
local TEX = { "rbxassetid://91931261808603", "rbxassetid://101207251559014" }
-- Rayons : p = { hauts = { {x, y, z, longueur, l0, l1}, ... }, couleur, alpha, emission, eclat, pente }
function T.rayons(p)
	local d = T.dossier("Rayons")
	d:ClearAllChildren()
	if p == nil then
		return
	end
	local s = Lighting:GetSunDirection()
	if p.sens then
		s = p.sens
	end
	local plat = Vector3.new(s.X, 0, s.Z).Unit
	local elev = math.max(math.asin(math.clamp(s.Y, -1, 1)), math.rad(p.pente or 0))
	local dir = -(plat * math.cos(elev) + Vector3.yAxis * math.sin(elev))
	for i, h in p.hauts do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
			true, false, false, false, false
		part.Transparency, part.Size = 1, Vector3.one
		part.CFrame = CFrame.new(T.C + Vector3.new(h[1], h[2], h[3]))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = part, part
		a1.Position = dir * h[4]
		for c, couche in p.couches or { { 1, 1 } } do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.FaceCamera, b.Segments = true, 12 -- transparence lue aux bouts des segments : jamais 1
			b.CurveSize0, b.CurveSize1 = 0, 0
			b.Width0, b.Width1 = h[5] * couche[1], h[6] * couche[1]
			b.LightEmission, b.LightInfluence, b.Brightness = p.emission, 0, p.eclat
			b.Texture = if p.sansTexture then "" else TEX[(i + c) % 2 + 1]
			b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
			b.ZOffset = p.z or 0
			b.Color = ColorSequence.new(Color3.fromRGB(table.unpack(p.couleur)))
			local t = 1 - p.alpha * couche[2]
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.12, t),
				NumberSequenceKeypoint.new(0.5, 1 - (1 - t) * 0.75),
				NumberSequenceKeypoint.new(1, 1),
			})
			b.Parent = part
		end
		part.Parent = d
	end
end
-- Vue : caméra et cible en coordonnées locales.
function T.vue(x, y, z, cx, cy, cz, fov)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = fov or 70
	cam.CFrame = CFrame.lookAt(T.C + Vector3.new(x, y, z), T.C + Vector3.new(cx, cy, cz))
end
return T
