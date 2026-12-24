--!nocheck
-- Pose l'eau vivante d'une rivière : lit de sable près des rives, puis bandes (haut-fond, courant, éclats, écume).
-- Ne s'exécute pas tel quel : `python tools/eau/assembler.py` y colle EauData, Eau et le tracé, puis on lance le
-- résultat dans Studio. Relançable sans doublon : Workspace.Carte.Eau.<rivière> est refait, le lit se repeint pareil.
-- Ne touche jamais au terrain hors de l'eau, ni aux volumes : seulement à la matière du fond.
local CollectionService = game:GetService("CollectionService")
local terrain = workspace.Terrain
local genre = EauData.types[TYPE]

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { terrain }

-- Niveau de l'eau à cet endroit, ou nil si c'est à sec.
local function niveau(x, z)
	local r = workspace:Raycast(Vector3.new(x, HAUT, z), Vector3.new(0, -HAUT - 50, 0), params)
	return if r and r.Material == Enum.Material.Water then r.Position.Y else nil
end

-- 1. Sections : centre de l'eau, demi-largeur à gauche et à droite du tracé.
local sections = {}
for _, r in Eau.reperes(Eau.lire(TRACE), EauData.TRONCON) do
	if r.x >= X_MIN and r.x <= X_MAX then
		local nx, nz = -r.dz, r.dx
		-- Le tracé peut frôler une rive : on part du point mouillé le plus proche du tracé.
		local depart
		for d = 0, 24, 2 do
			for _, s in { d, -d } do
				if depart == nil and niveau(r.x + nx * s, r.z + nz * s) then
					depart = s
				end
			end
		end
		if depart then
			local bords, haut = {}, -math.huge
			for i, sens in { 1, -1 } do
				local d = depart
				local y = niveau(r.x + nx * d, r.z + nz * d)
				while y and math.abs(d - depart) < 70 do
					haut = math.max(haut, y)
					d += sens
					y = niveau(r.x + nx * d, r.z + nz * d)
				end
				bords[i] = d - sens * 0.5
			end
			table.insert(
				sections,
				{ r = r, nx = nx, nz = nz, g = bords[1], d = bords[2], y = haut }
			)
		else
			table.insert(sections, false)
		end
	end
end
-- Lissage des rives : sans lui, une bosse d'un voxel plie toute la bande.
for i = 2, #sections - 1 do
	local a, s, b = sections[i - 1], sections[i], sections[i + 1]
	if a and s and b then
		s.gl = math.max(s.g, (a.g + 2 * s.g + b.g) / 4) -- jamais en deçà de l'eau
		s.dl = math.min(s.d, (a.d + 2 * s.d + b.d) / 4)
	end
end

-- 2. Lit : matière du fond selon la profondeur.
local slotDe = {}
for i = 2, 63 do
	local ok, base, variante = pcall(terrain.GetMaterialSlot, terrain, i)
	if ok and base then
		if variante and variante ~= "" then
			slotDe[variante] = i
		elseif not slotDe[base.Name] then
			slotDe[base.Name] = i
		end
	end
end
local peints = {}
local CANAUX = { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
local function peindre(s)
	local c = Vector3.new(s.r.x, s.y, s.r.z)
	local m = 44
	local region = Region3.new(c - Vector3.new(m, 20, m), c + Vector3.new(m, 6, m)):ExpandToGrid(4)
	local v = terrain:ReadVoxelChannels(region, 4, CANAUX)
	local base = region.CFrame.Position - region.Size / 2
	local n = v.Size
	local change = false
	for x = 1, n.X do
		for z = 1, n.Z do
			local surface
			for y = n.Y, 1, -1 do
				local solide, eau = v.SolidOccupancy[x][y][z], v.LiquidOccupancy[x][y][z]
				if eau > 0 and not surface then
					surface = base.Y + (y - 1 + math.min(1, eau + solide)) * 4
				end
				if solide > 0.05 then
					if surface then
						local prof = surface - (base.Y + (y - 1 + solide) * 4)
						local px, pz = base.X + x * 4, base.Z + z * 4
						-- Lisière irrégulière entre les matières.
						prof += math.noise(px / 23, pz / 23, 7.3) * 2.4
						local nom = Eau.fond(genre.lit, math.max(0, prof))
						local slot = slotDe[nom]
						for k = y, math.max(1, y - 1), -1 do
							if
								slot
								and v.SolidOccupancy[x][k][z] > 0
								and v.SolidMaterialIndex[x][k][z] ~= slot
							then
								v.SolidMaterialIndex[x][k][z] = slot
								change = true
								peints[nom] = (peints[nom] or 0) + 1
							end
						end
					end
					break
				end
			end
		end
	end
	if change then
		terrain:WriteVoxelChannels(region, 4, {
			SolidMaterialIndex = v.SolidMaterialIndex,
			SolidOccupancy = v.SolidOccupancy,
			LiquidOccupancy = v.LiquidOccupancy,
		})
	end
end
if PEINDRE then
	for i, s in sections do
		if s then
			peindre(s)
			if i % 4 == 0 then
				task.wait()
			end
		end
	end
end

-- 3. Bandes.
local carte = workspace:FindFirstChild("Carte") or workspace
local racine = carte:FindFirstChild("Eau")
if not racine then
	racine = Instance.new("Folder")
	racine.Name = "Eau"
	racine.Parent = carte
end
local ancien = racine:FindFirstChild(NOM)
if ancien then
	ancien:Destroy()
end
local dossier = Instance.new("Folder")
dossier.Name = NOM

local function point(s, cote, y)
	return Vector3.new(s.r.x + s.nx * cote, y, s.r.z + s.nz * cote)
end
-- Une bande de a à b. `versHaut` : direction (à plat) vers laquelle pointe le haut de l'image.
local function bande(piece, c, a, b, ta, tb, la, lb, ha, hb)
	local function attache(p, sens, haut)
		local x = sens.Unit
		local y = (haut - x * haut:Dot(x)).Unit
		local at = Instance.new("Attachment")
		at.CFrame = piece.CFrame:ToObjectSpace(CFrame.fromMatrix(p, x, y))
		at.Parent = piece
		return at
	end
	local longueur = (b - a).Magnitude
	local beam = Instance.new("Beam")
	beam.Name = c.nom
	beam.Attachment0, beam.Attachment1 = attache(a, ta, ha), attache(b, tb, hb)
	beam.CurveSize0, beam.CurveSize1 = longueur / 3, longueur / 3
	beam.Width0, beam.Width1 = la, lb
	beam.Segments = 10
	beam.FaceCamera = false
	beam.Texture = c.texture
	-- Étiré : un nombre entier d'images par tronçon, donc aucun raccord visible entre deux tronçons.
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = math.max(1, math.round(longueur / c.repetition))
	beam.TextureSpeed = c.vitesse / c.repetition
	beam.Color = ColorSequence.new(Color3.fromRGB(c.teinte[1], c.teinte[2], c.teinte[3]))
	beam.Transparency = c.fondu or NumberSequence.new(c.transparence)
	beam.LightInfluence = 1
	beam.LightEmission = c.emission
	beam:SetAttribute("Palier", c.palier)
	beam.Parent = piece
	return beam
end
local function sens(i, cle)
	local a, b = sections[i - 1], sections[i + 1]
	a = if a and a[cle] then a else sections[i]
	b = if b and b[cle] then b else sections[i]
	return point(b, b[cle], 0) - point(a, a[cle], 0)
end

local nb, obstacles = 0, 0
for i = 1, #sections - 1 do
	local s, t = sections[i], sections[i + 1]
	if s and t then
		for _, u in { s, t } do
			u.gl, u.dl = u.gl or u.g, u.dl or u.d
			u.m = (u.gl + u.dl) / 2
		end
	end
end
for i = 1, #sections - 1 do
	local s, t = sections[i], sections[i + 1]
	if s and t then
		local milieu = (point(s, s.m, s.y) + point(t, t.m, t.y)) / 2
		local piece = Instance.new("Part")
		piece.Name = "Troncon"
		piece.Anchored = true
		piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow =
			false, false, false, false
		piece.Transparency = 1
		piece.Size = Vector3.new(1, 1, 1)
		piece.CFrame = CFrame.new(milieu)
		piece:SetAttribute("TypeEau", TYPE)
		local ls, lt = s.gl - s.dl, t.gl - t.dl
		local ns, nt = Vector3.new(s.nx, 0, s.nz), Vector3.new(t.nx, 0, t.nz)
		for _, c in genre.couches do
			local wa, wb = Eau.largeur(c, ls), Eau.largeur(c, lt)
			if c.lieu == "milieu" then
				bande(
					piece,
					c,
					point(s, s.m, s.y + c.hauteur),
					point(t, t.m, t.y + c.hauteur),
					sens(i, "m"),
					sens(i + 1, "m"),
					wa,
					wb,
					ns,
					nt
				)
				nb += 1
			else
				for _, rive in { { "gl", 1 }, { "dl", -1 } } do
					local cle, k = rive[1], rive[2]
					bande(
						piece,
						c,
						point(s, s[cle] + k * (c.debord - wa / 2), s.y + c.hauteur),
						point(t, t[cle] + k * (c.debord - wb / 2), t.y + c.hauteur),
						sens(i, cle),
						sens(i + 1, cle),
						wa,
						wb,
						ns * k,
						nt * k
					)
					nb += 1
				end
			end
		end
		-- Écume derrière les rochers et les piles qui sortent de l'eau.
		local o = EauData.obstacle
		local axe = point(t, t.m, 0) - point(s, s.m, 0)
		local filtre = OverlapParams.new()
		filtre.FilterDescendantsInstances = { terrain, racine }
		local vus = 0
		local boite = CFrame.lookAt(milieu, milieu + axe)
		for _, p in
			workspace:GetPartBoundsInBox(boite, Vector3.new(ls - 4, 0.6, axe.Magnitude), filtre)
		do
			local large = math.min(p.ExtentsSize.X, p.ExtentsSize.Z)
			if vus < o.parTroncon and p.CanCollide and large < o.largeurMax then
				vus += 1
				obstacles += 1
				local dir = axe.Unit
				local a = Vector3.new(p.Position.X, s.y + o.hauteur, p.Position.Z)
					- dir * large * 0.6
				bande(
					piece,
					{
						nom = "Remous",
						texture = o.texture,
						teinte = { 240, 246, 244 },
						emission = 0,
						palier = 1,
						repetition = o.repetition,
						vitesse = o.vitesse,
						transparence = o.transparence,
						fondu = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.15, o.transparence),
							NumberSequenceKeypoint.new(1, 1),
						}),
					},
					a,
					a + dir * (o.longueur + large),
					dir,
					dir,
					large + o.marge * 2,
					large + o.marge * 4,
					ns,
					ns
				)
			end
		end
		CollectionService:AddTag(piece, EauData.ETIQUETTE)
		piece.Parent = dossier
	end
end
dossier.Parent = racine

local r = { "sections " .. #sections, "bandes " .. nb, "obstacles " .. obstacles }
for nom, n in peints do
	table.insert(r, nom .. "=" .. n)
end
local niveaux = {}
for _, s in sections do
	table.insert(niveaux, if s then string.format("%d:%.1f/%.0f", s.r.x, s.y, s.g - s.d) else "sec")
end
return table.concat(r, " ") .. "\n" .. table.concat(niveaux, " ")
