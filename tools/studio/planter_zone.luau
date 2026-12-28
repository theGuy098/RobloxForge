--!nocheck
-- Plante une région : plan de src/shared/logic/PlanVegetation.lua et PlantationData.lua sur le sol réel, avec les arbres à
-- petites feuilles (bibliothèque de remplacer_arbres.luau) et les buissons et rochers du dépôt. En Edit, sous verrou.
-- Aucun script du jeu n'est nécessaire : version moyenne près des chemins et du village, version loin ailleurs.
-- Les deux modules sont lus dans ReplicatedStorage.Shared, ou dans ServerStorage._Test_vegetation (dossiers logic et data).
--   "buissons" : charge buissons et rochers dans la bibliothèque     "compter" : calcule sans rien poser
--   "planter"  : pose ; l'ancienne plantation va dans ServerStorage._Arbres_avant ; "revenir" la remet
--   "mesurer"  : triangles et appels vus depuis POINTS
local ACTION, REGION = "compter", "val_d_aube"
local PRES_ROUTE, PRES_VILLAGE = 50, 330 -- studs : version moyenne en deçà
local ENFOUI, POUSSE = 0.35, 4 -- studs : aucune racine en l'air ; une pousse plus basse se traverse
local PENTE_MAX = 0.78 -- composante verticale minimale de la normale
local FERTILE = { Grass = true, LeafyGrass = true, Ground = true, Mud = true }
local LOTS = { 108385012818239, 126078155384256, 75451546364207, 93576200332767 } -- buissons_a, b, c, rochers
-- Buissons et roches : couleurs accordées aux arbres (les couleurs du dépôt sont trop vives).
local TONS = {
	Trunk = { 104, 88, 70 },
	Foliage_A = { 40, 70, 40 },
	Foliage_B = { 78, 110, 54 },
	Rock = { 138, 134, 124 },
	RockB = { 104, 101, 94 },
	Moss = { 82, 104, 56 },
}
local ACCENTS = {
	genet = { 214, 178, 62 },
	aubepine = { 222, 216, 204 },
	troene = { 220, 214, 200 },
	framboisier = { 160, 62, 58 },
	rosier = { 200, 142, 150 },
	eglantier = { 206, 158, 162 },
	bruyere = { 158, 112, 148 },
	myrtilles = { 84, 92, 132 },
	roseaux = { 122, 92, 62 },
	fougeres = { 96, 122, 58 },
}
local DOSSIERS = { val_d_aube = "ValDAube" }
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local biblio = SS.ArbresPetitesFeuilles
local region = workspace.Carte[DOSSIERS[REGION]]
local modules = SS:FindFirstChild("_Test_vegetation")
if modules == nil or modules:FindFirstChild("logic") == nil then
	modules = RS.Shared
end
local copie = Instance.new("Folder") -- copie neuve : require garderait l'ancien code en cache
for nom, module in { logic = "PlanVegetation", data = "PlantationData" } do
	local d = Instance.new("Folder")
	d.Name, d.Parent = nom, copie
	modules[nom][module]:Clone().Parent = d
end
copie.Parent = SS
local Plan = require(copie.logic.PlanVegetation)
local zone = require(copie.data.PlantationData)[REGION]
copie:Destroy()

if ACTION == "buissons" then
	local rang = biblio:FindFirstChild("buissons") or Instance.new("Folder")
	rang:ClearAllChildren()
	rang.Name, rang.Parent = "buissons", biblio
	local n = 0
	for _, id in LOTS do
		local charge = game:GetService("InsertService"):LoadAsset(id)
		for _, d in charge:GetDescendants() do
			local nom = string.gsub(d.Name, "^Carte_", "")
			local plante = string.sub(nom, 1, 7) == "Buisson"
			local roche = string.sub(nom, 1, 7) == "rocher_" or nom == "dalles_empilees"
			if
				not d:IsA("Model")
				or not (plante or roche)
				or string.find(nom, "LOD")
				or rang:FindFirstChild(nom)
			then
				continue
			end
			local m = Instance.new("Model")
			m.Name = nom
			local pied, bas = Vector3.zero, math.huge -- les lots rangent les modèles en grille : le pied est au tronc
			for _, q in d:GetDescendants() do
				if q:IsA("MeshPart") then
					local role = string.gsub(q.Name, "%d+$", "")
					local ton = TONS[role]
					if ton == nil then
						ton = TONS.Foliage_B
						for cle, c in ACCENTS do
							if string.find(nom, cle) then
								ton = c
							end
						end
					end
					local p = q:Clone()
					p:ClearAllChildren()
					p.Name = role
					p.Material = if roche and role ~= "Moss"
						then Enum.Material.Slate
						else Enum.Material.SmoothPlastic
					p.Color = Color3.fromRGB(ton[1], ton[2], ton[3])
					p.TextureID, p.DoubleSided = "", plante
					p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, roche, roche
					p.CastShadow = roche or role == "Foliage_B"
					p.RenderFidelity = Enum.RenderFidelity.Automatic
					p.Parent = m
					bas = math.min(bas, p.Position.Y - p.Size.Y / 2)
					if
						role == "Trunk"
						or role == "Rock"
						or (pied == Vector3.zero and role == "Foliage_A")
					then
						pied = Vector3.new(p.Position.X, 0, p.Position.Z)
					end
				end
			end
			if #m:GetChildren() > 0 then
				m.WorldPivot = CFrame.new(pied + Vector3.yAxis * (math.max(bas, -0.3) + 0.2))
				m:PivotTo(CFrame.identity)
				m.Parent = rang
				n += 1
			end
		end
		charge:Destroy()
	end
	return n .. " buissons et rochers"
end

local anciens = SS:FindFirstChild("_Arbres_avant")
if ACTION == "revenir" then
	region.Arbres:Destroy()
	anciens.Name, anciens.Parent = "Arbres", region
	return "ancienne plantation remise"
end

if ACTION == "mesurer" then
	local POINTS = {
		{
			"place du village vers le clocher",
			Vector3.new(-262, 80, 7060),
			Vector3.new(-100, 95, 7440),
		},
		{
			"route du Festival vers le village",
			Vector3.new(-1500, 78, 6490),
			Vector3.new(-470, 74, 6735),
		},
		{
			"colline du Colosse vers le sud",
			Vector3.new(60, 150, 7560),
			Vector3.new(500, 90, 8450),
		},
	}
	local lignes = {}
	for _, p in POINTS do
		local cf = CFrame.lookAt(p[2], p[3])
		local tris, moyens, loins, bas = 0, 0, 0, 0
		for _, m in region.Arbres:GetChildren() do
			local v = cf:PointToObjectSpace(m:GetPivot().Position)
			local d = v.Magnitude
			-- téléphone en paysage : 70° de haut en bas, 108° de gauche à droite ; diffusion coupée à 768 studs
			if d < 768 and (d < 20 or (v.Z < 0 and math.abs(v.X) < -v.Z * 1.38 + 14)) then
				tris += m:GetAttribute("Triangles")
				local niveau = m:GetAttribute("Niveau")
				moyens += if niveau == "moyen" then 1 else 0
				loins += if niveau == "loin" then 1 else 0
				bas += if niveau == "buisson" then 1 else 0
			end
		end
		table.insert(
			lignes,
			string.format(
				"%s : %d triangles (%d moyens, %d loin, %d buissons)",
				p[1],
				tris,
				moyens,
				loins,
				bas
			)
		)
	end
	return table.concat(lignes, "\n")
end

local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { workspace.Terrain }
local lus, essais = {}, 0
local function sol(x, z)
	local cle = (x // 4) * 65536 + z // 4
	local connu = lus[cle]
	if connu == nil then
		essais += 1
		if essais % 20000 == 0 then
			task.wait()
		end
		local r = workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -2500, 0), rayons)
		if r == nil then
			connu = false
		else
			local nom = r.Material.Name
			connu = {
				r.Position.Y,
				if nom == "Water"
					then "eau"
					elseif Plan.versChemin(zone, x, z) < 0 then "route"
					elseif FERTILE[nom] and r.Normal.Y > PENTE_MAX then "pre"
					else "roche",
			}
		end
		lus[cle] = connu
	end
	if connu then
		return connu[1], connu[2]
	end
	return nil, nil
end
local debut = os.clock()
local plants = Plan.plan(zone, sol)
local n, arbresN = {}, 0
for _, p in plants do
	n[p.genre] = (n[p.genre] or 0) + 1
	arbresN += if p.buisson or p.genre == "rocher" then 0 else 1
end
local resume = {}
for genre, combien in n do
	table.insert(resume, genre .. " " .. combien)
end
table.sort(resume)
local texte = string.format(
	"%d arbres (%s), calcul %.0f s",
	arbresN,
	table.concat(resume, ", "),
	os.clock() - debut
)
if ACTION == "compter" then
	return texte
end

-- Nuance d'un arbre selon sa graine : même calcul que remplacer_arbres.luau, palette val_d_aube.
local OMBRE, MILIEU, LUMIERE = { 28, 74, 44 }, { 74, 118, 52 }, { 116, 146, 64 }
local TRONC, FLEURS, CLAIRE = { 128, 112, 94 }, { 214, 194, 184 }, { 238, 232, 222 }
local function mixer(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end
local function rgb(c, f)
	return Color3.fromRGB(math.min(255, c[1] * f), math.min(255, c[2] * f), math.min(255, c[3] * f))
end
local function couleurs(graine)
	local k = graine % 6
	local s, pas = k / 5 * 2 - 1, math.abs(k / 5 * 2 - 1) * 0.10
	local clarte = 1 + 0.07 * (((k * 5 + 2) % 6) / 5 * 2 - 1)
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

-- L'ancienne plantation sort de l'espace visible avant la nouvelle, et reste entière tant qu'on n'a pas vérifié.
local vieille = region:FindFirstChild("Arbres")
if vieille then
	if anciens then
		anciens:Destroy()
	end
	vieille.Name, vieille.Parent = "_Arbres_avant", SS
end
local arbres = Instance.new("Folder")
arbres.Name, arbres.Parent = "Arbres", region
local TRIS = { moyen = 2750, loin = 420, buisson = 1500, rocher = 1700 }
local village = Vector3.new(zone.village.x, 0, zone.village.z)
local poses, moyens, manquants, total = 0, 0, {}, 0
for i, p in plants do
	local g = (math.floor(p.x) * 73856093 + math.floor(p.z) * 19349663) % 1000003
	local arbre = not p.buisson and p.genre ~= "rocher"
	local niveau = if not arbre
		then (if p.buisson then "buisson" else "rocher")
		elseif (Vector3.new(p.x, 0, p.z) - village).Magnitude < PRES_VILLAGE or Plan.versChemin(
			zone,
			p.x,
			p.z
		) < PRES_ROUTE then "moyen"
		else "loin"
	local base = biblio[if arbre then niveau else "buissons"]:FindFirstChild(p.modele)
	if base == nil then
		manquants[p.modele] = true
		continue
	end
	local m = base:Clone()
	m.Name = if arbre then "Arbre_" .. p.modele else p.modele
	m:SetAttribute("Modele", p.modele)
	m:SetAttribute("Biome", REGION)
	m:SetAttribute("Graine", g)
	m:SetAttribute("Niveau", niveau)
	m:SetAttribute("Genre", p.genre)
	m:SetAttribute("Triangles", TRIS[niveau])
	if arbre then
		local tons = couleurs(g)
		for _, q in m:GetChildren() do
			q.Color, q.SurfaceAppearance.Color = tons[q.Name], tons[q.Name]
		end
		m:AddTag("ArbrePremium")
	end
	m:ScaleTo(p.echelle)
	if arbre then
		for _, q in m:GetChildren() do
			if q.CanCollide and q.Size.Y < POUSSE then
				q.CanCollide, q.CanQuery = false, false
			end
		end
	end
	m:PivotTo(
		CFrame.new(p.x, p.y - ENFOUI * (if niveau == "rocher" then 2.5 else 1), p.z)
			* CFrame.Angles(0, (g % 628) / 100, 0)
	)
	m.Parent = arbres
	poses += 1
	moyens += if niveau == "moyen" then 1 else 0
	total += TRIS[niveau]
	if i % 40 == 0 then
		task.wait()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Plantation " .. REGION)
local absents = {}
for nom in manquants do
	table.insert(absents, nom)
end
return string.format(
	"%s ; %d posés dont %d moyens, %d triangles en tout, %.0f s, absents : %s",
	texte,
	poses,
	moyens,
	total,
	os.clock() - debut,
	table.concat(absents, " ")
)
