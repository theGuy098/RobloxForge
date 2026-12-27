--!nocheck
-- Remplace les arbres posés du Val d'Aube par ceux à petites feuilles (art/blender/vegetation/serie2.py), essence par
-- essence : même pied, même orientation, même hauteur, même nuance de région. À lancer en Edit, sous verrou.
-- Aucun script du jeu n'est nécessaire : version moyenne près des routes et du village, version loin ailleurs.
-- Les anciens arbres vont dans ServerStorage._Anciens_arbres/<essence> ; "revenir" les remet.
--   "bibliotheque" (remplace la bibliothèque) | "compter" | "remplacer" | "revenir"
--   "actualiser" : repose les arbres déjà remplacés avec la bibliothèque du moment (tous, ou ceux d'une ESSENCE)
local ACTION, ESSENCE = "compter", "erable"
local LOTS = { 119904687502522, 78643302779465, 90194650657122 } -- arbres_lot1 à 3
local PLANCHE_A, PLANCHE_B = "rbxassetid://135679401955712", "rbxassetid://76677331821771"
local ECORCE, RELIEF = "rbxassetid://120981039626918", "rbxassetid://103077911287513"
local MAT = "rbxassetid://122044125330147" -- image blanche : rugosité 1
local PRES_ROUTE, PRES_VILLAGE = 70, 300 -- studs : version moyenne en deçà
local VILLAGE = Vector3.new(-250, 0, 7150)
local POUSSE = 4 -- studs : une pousse plus basse se traverse
-- Triangles par modèle : { moyen, loin } (sortie de serie2.py).
local TRIS = {
	erable_a = { 3461, 478 },
	erable_b = { 3434, 500 },
	erable_j = { 1709, 269 },
	chene_a = { 3437, 528 },
	chene_b = { 3644, 532 },
	chene_j = { 2123, 322 },
	chataignier_a = { 3125, 468 },
	chataignier_b = { 3152, 466 },
	chataignier_j = { 1766, 279 },
	orme_a = { 2900, 433 },
	orme_j = { 1694, 261 },
	hetre_a = { 3644, 517 },
	hetre_b = { 3581, 523 },
	hetre_j = { 1916, 310 },
	frene_a = { 2903, 433 },
	frene_b = { 2969, 451 },
	bouleau_a = { 2921, 441 },
	bouleau_b = { 2978, 442 },
	bouleau_j = { 1649, 270 },
	saule_a = { 1967, 478 },
	cerisier_a = { 1571, 259 },
	pommier_a = { 1481, 237 },
	noyer_a = { 2750, 413 },
	peuplier_a = { 3014, 499 },
}
-- Axes x, z des routes, comme dans planter_zone.luau.
local ROUTES = {
	-- stylua: ignore
	{ -228, 7124, -318, 6934, -383, 6882, -401, 6861, -469, 6754, -495, 6689, -510, 6666, -552, 6629, -576, 6615, -711, 6576, -822, 6559, -849, 6562, -902, 6580, -930, 6584, -1112, 6568, -1196, 6571, -1279, 6562, -1335, 6568, -1362, 6565, -1388, 6554, -1516, 6467, -1541, 6456, -1609, 6440, -1682, 6397, -1871, 6347, -1936, 6321, -1991, 6309, -2016, 6296, -2035, 6276, -2078, 6203, -2112, 6126, -2155, 6055, -2177, 6003, -2193, 5980, -2248, 5937, -2267, 5916 },
	-- stylua: ignore
	{ -230, 7130, -177, 7147, -121, 7149, -68, 7168, -18, 7193, 36, 7237, 83, 7268, 102, 7288, 138, 7348, 192, 7412, 264, 7579, 283, 7599, 328, 7632, 347, 7653, 377, 7701, 504, 7850, 531, 7914, 588, 7954, 652, 8008, 703, 8056, 709, 8068, 702, 8138, 706, 8193, 698, 8248, 706, 8275, 720, 8300, 775, 8341, 796, 8377, 814, 8459, 823, 8543, 822, 8557, 804, 8594, 802, 8622, 827, 8672, 831, 8699, 829, 8727, 800, 8806, 804, 8875, 784, 8928, 771, 9010, 749, 9091, 705, 9179 },
}

local SS, AssetService = game:GetService("ServerStorage"), game:GetService("AssetService")
local arbres = workspace.Carte.ValDAube.Arbres
local function dossier(nom, parent)
	local d = parent:FindFirstChild(nom) or Instance.new("Folder")
	d.Name, d.Parent = nom, parent
	return d
end
local NOM_BIBLIOTHEQUE = "ArbresPetitesFeuilles"
if ACTION == "bibliotheque" and SS:FindFirstChild(NOM_BIBLIOTHEQUE) then
	SS[NOM_BIBLIOTHEQUE]:Destroy()
end
local bibliotheque = dossier(NOM_BIBLIOTHEQUE, SS)

if ACTION == "bibliotheque" then
	local n = 0
	for _, id in LOTS do
		local charge = game:GetService("InsertService"):LoadAsset(id)
		for _, p in charge:GetDescendants() do
			local nom, niveau, role = string.match(p.Name, "^(%l+_%l)_(%l+)__(.+)$")
			if not p:IsA("MeshPart") or nom == nil then
				continue
			end
			local rang = dossier(niveau, bibliotheque)
			local m = rang:FindFirstChild(nom) or Instance.new("Model")
			m.Name = nom
			local q = p:Clone()
			q:ClearAllChildren()
			q.Name, q.Material = role, Enum.Material.SmoothPlastic
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
			-- De près, sans l'ombre de la couche du milieu, les feuilles brillent en blanc à contre-jour.
			q.CastShadow = string.sub(role, 1, 5) == "Tronc"
				or role == "Feuilles_lumiere"
				or (role == "Feuilles_milieu" and niveau == "moyen")
			local sa = Instance.new("SurfaceAppearance")
			if string.sub(role, 1, 5) == "Tronc" then
				local forme = AssetService:CreateMeshPartAsync(
					q.MeshContent,
					{ CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition }
				)
				q:ApplyMesh(forme)
				q.CanCollide, q.CanQuery = true, true
				sa.ColorMap, sa.NormalMap = ECORCE, RELIEF
			else
				local essence = string.match(nom, "^%l+")
				sa.ColorMap = if essence == "erable" or essence == "saule"
					then PLANCHE_A
					else PLANCHE_B
				sa.AlphaMode = Enum.AlphaMode.Transparency
				sa.RoughnessMap = MAT -- sans elle, le soleil bas fait un reflet blanc sur les feuilles à contre-jour
				q.DoubleSided = true
			end
			sa.Parent = q
			q.Parent = m
			m.WorldPivot = CFrame.identity
			m.Parent = rang
			n += 1
		end
		charge:Destroy()
	end
	return n
		.. " pièces, "
		.. #bibliotheque.moyen:GetChildren()
		.. " moyens, "
		.. #bibliotheque.loin:GetChildren()
		.. " loin"
end

-- Nuance d'un arbre : même calcul que ColorationArbres.varier, palette val_d_aube (écorce : gris brun, plus d'orange).
local OMBRE, MILIEU, LUMIERE = { 28, 74, 44 }, { 74, 118, 52 }, { 116, 146, 64 }
local TRONC, FLEURS, CLAIRE = { 128, 112, 94 }, { 214, 194, 184 }, { 238, 232, 222 }
local function mixer(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end
local function rgb(c, f)
	return Color3.fromRGB(math.min(255, c[1] * f), math.min(255, c[2] * f), math.min(255, c[3] * f))
end
local function couleurs(graine)
	local n = math.floor(math.abs(graine)) % 6
	local s, pas = n / 5 * 2 - 1, math.abs(n / 5 * 2 - 1) * 0.10
	local clarte = 1 + 0.07 * (((n * 5 + 2) % 6) / 5 * 2 - 1)
	local o, m, l = OMBRE, MILIEU, LUMIERE
	if s >= 0 then
		o, m = mixer(OMBRE, MILIEU, pas), mixer(MILIEU, LUMIERE, pas)
	else
		m, l = mixer(MILIEU, OMBRE, pas), mixer(LUMIERE, MILIEU, pas)
	end
	return {
		Feuilles_ombre = rgb(o, clarte),
		Feuilles_milieu = rgb(m, clarte),
		Feuilles_lumiere = rgb(l, clarte),
		Fleurs = rgb(FLEURS, 1),
		Tronc = rgb(TRONC, 2 - clarte),
		Tronc_clair = rgb(mixer(TRONC, CLAIRE, 0.75), 2 - clarte),
	}
end

local function pres(p)
	if (p - VILLAGE).Magnitude < PRES_VILLAGE + math.abs(p.Y) then
		return true
	end
	for _, axe in ROUTES do
		for i = 1, #axe - 3, 2 do
			local ax, az, dx, dz = axe[i], axe[i + 1], axe[i + 2] - axe[i], axe[i + 3] - axe[i + 1]
			local t = math.clamp(((p.X - ax) * dx + (p.Z - az) * dz) / (dx * dx + dz * dz), 0, 1)
			if (p.X - ax - dx * t) ^ 2 + (p.Z - az - dz * t) ^ 2 < PRES_ROUTE ^ 2 then
				return true
			end
		end
	end
	return false
end
local function essenceDe(modele)
	return string.match(string.gsub(modele, "^erable_fourchu", "erable"), "^%l+")
end
local function choix(m)
	local ancien = m:GetAttribute("Modele")
	local e, age, g = essenceDe(ancien), string.sub(ancien, -2), m:GetAttribute("Graine")
	local forme = if age == "01" and TRIS[e .. "_j"]
		then "j"
		elseif TRIS[e .. "_b"] and g // 7 % 2 == 1 then "b"
		else "a"
	return e .. "_" .. forme, if pres(m:GetPivot().Position) then "moyen" else "loin"
end
local function haut(m)
	local y = -math.huge
	for _, p in m:GetChildren() do
		if string.sub(p.Name, 1, 5) == "Feuil" then
			y = math.max(y, p.Position.Y + p.Size.Y / 2)
		end
	end
	return y - m:GetPivot().Position.Y
end

if ACTION == "compter" then
	local total, moyens, n = 0, 0, 0
	for _, m in arbres:GetChildren() do
		local nom, niveau = m:GetAttribute("Modele"), m:GetAttribute("Niveau")
		if niveau == nil then
			nom, niveau = choix(m)
		end
		total += TRIS[nom][if niveau == "moyen" then 1 else 2]
		moyens += if niveau == "moyen" then 1 else 0
		n += 1
	end
	return string.format("%d arbres, %d en version moyenne, %d triangles en tout", n, moyens, total)
end

if ACTION == "actualiser" then
	local n, tris = 0, 0
	for _, vieux in arbres:GetChildren() do
		local nom, niveau = vieux:GetAttribute("Modele"), vieux:GetAttribute("Niveau")
		if niveau == nil or (ESSENCE ~= "tout" and essenceDe(nom) ~= ESSENCE) then
			continue
		end
		local m = bibliotheque[niveau][nom]:Clone()
		m.Name = vieux.Name
		for cle, valeur in vieux:GetAttributes() do
			m:SetAttribute(cle, valeur)
		end
		local tons = couleurs(vieux:GetAttribute("Graine"))
		for _, p in m:GetChildren() do
			p.Color, p.SurfaceAppearance.Color = tons[p.Name], tons[p.Name]
		end
		m:ScaleTo(haut(vieux) / haut(m))
		m:PivotTo(vieux:GetPivot())
		for _, p in m:GetChildren() do
			if p.CanCollide and p.Size.Y < POUSSE then
				p.CanCollide, p.CanQuery = false, false
			end
		end
		for _, t in vieux:GetTags() do
			m:AddTag(t)
		end
		vieux:Destroy()
		m.Parent = arbres
		n += 1
		tris += TRIS[nom][if niveau == "moyen" then 1 else 2]
		if n % 40 == 0 then
			task.wait()
		end
	end
	return string.format("%s : %d arbres actualisés, %d triangles", ESSENCE, n, tris)
end

local anciens = dossier(ESSENCE, dossier("_Anciens_arbres", SS))
if ACTION == "revenir" then
	for _, m in arbres:GetChildren() do
		if
			m:GetAttribute("Niveau")
			and string.match(m:GetAttribute("Modele"), "^%l+") == ESSENCE
		then
			m:Destroy()
		end
	end
	for _, m in anciens:GetChildren() do
		m.Parent = arbres
	end
	return ESSENCE .. " : anciens arbres remis"
end

local n, tris, moyens = 0, 0, 0
for _, vieux in arbres:GetChildren() do
	if
		vieux:GetAttribute("Niveau") ~= nil
		or essenceDe(vieux:GetAttribute("Modele")) ~= ESSENCE
	then
		continue
	end
	local nom, niveau = choix(vieux)
	local m = bibliotheque[niveau][nom]:Clone()
	m.Name = "Arbre_" .. nom
	for cle, valeur in vieux:GetAttributes() do
		m:SetAttribute(cle, valeur)
	end
	m:SetAttribute("AncienModele", vieux:GetAttribute("Modele"))
	m:SetAttribute("Modele", nom)
	m:SetAttribute("Niveau", niveau)
	local tons = couleurs(vieux:GetAttribute("Graine"))
	for _, p in m:GetChildren() do
		p.Color, p.SurfaceAppearance.Color = tons[p.Name], tons[p.Name]
	end
	m:ScaleTo(haut(vieux) / haut(m))
	m:PivotTo(vieux:GetPivot())
	for _, p in m:GetChildren() do
		if p.CanCollide and p.Size.Y < POUSSE then
			p.CanCollide, p.CanQuery = false, false
		end
	end
	m:AddTag("ArbrePremium")
	vieux.Parent = anciens
	m.Parent = arbres
	n += 1
	tris += TRIS[nom][if niveau == "moyen" then 1 else 2]
	moyens += if niveau == "moyen" then 1 else 0
	if n % 40 == 0 then
		task.wait()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Arbres à petites feuilles : " .. ESSENCE)
return string.format("%s : %d remplacés, %d moyens, %d triangles", ESSENCE, n, moyens, tris)
