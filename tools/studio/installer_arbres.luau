--!nocheck
-- Arbres premium : bibliothèque, remplacement des anciens arbres, sous-bois. À lancer en Edit (execute_luau),
-- jamais en Play, sans enregistrer ni publier la place. Plan : src/shared/logic/PlanArbres.lua (testé hors ligne).
--
--   ACTION = "etat"          lecture seule : nombre d'arbres par biome, sous-bois trouvés, coût des trois niveaux.
--   ACTION = "bibliotheque"  charge les lots envoyés dans ReplicatedStorage.ModelesArbres (proche, moyen, loin).
--   ACTION = "remplacer"     range les anciens arbres dans ServerStorage.AnciensModeles.arbres_premium et pose les
--                            neufs au même pied, puis plante les sous-bois. NE PAS LANCER sans l'accord du pilote.
--   ACTION = "apercu"        montre en Edit les niveaux proche et moyen autour de OEIL, comme ArbresLodController en jeu ;
--                            "apercu_fin" les retire.
--   ACTION = "annuler"       détruit les arbres neufs et remet les anciens (la bibliothèque reste).
--
-- Relançable : un arbre déjà posé n'est jamais doublé. Passes de 30 s ; si le résultat dit « pause », relancer.
local ACTION = "etat"
-- Région à traiter : { x, z, rayon } en studs, ou nil pour toute la carte. Une région après l'autre, sans doublon.
local REGION: { number }? = { -40, 272, 480 } -- essai autour d'Anse
local OEIL: Vector3? = nil -- ACTION « apercu » : place de la caméra

-- Identifiants des envois (pilote). PLANCHE : l'image planche_feuilles.png.
local PLANCHE = "rbxassetid://78108480292930"
local LOTS = {
	proche_1 = 76936389514377,
	proche_2 = 115296327285441,
	proche_3 = 93769877723248,
	proche_4 = 127891659484483,
	moyen = 104782935191864,
	loin = 101265266539243,
}

local SECONDES = 30 -- durée d'une passe
local PAR_PAUSE = 20 -- arbres entre deux task.wait
local MARGE_VILLE = 30 -- studs ajoutés au rayon d'une ville : l'agent urbanisme y décide de tout
local MARGE_ROUTE = 20 -- studs entre un tronc et la voie
local MARGE_CAMP = 44 -- studs autour d'un camp de monstres ou d'un repaire
local MARGE_ARBRE = 13 -- studs entre un sous-bois et un arbre isolé
local MARGE_RECOLTE = 14 -- studs autour d'un gisement
local PENTE_MAX = 0.80 -- composante verticale minimale de la normale du sol
local COTE = 1440 -- studs : demi-côté utile du monde
local ENFOUI = 0.35 -- studs : pied légèrement enterré, aucune racine ne flotte sur une pente
-- Rayon des troncs (studs), repris du générateur, et facteur par âge.
local TRONCS = {
	erable_fourchu = 0.74,
	erable_elance = 0.66,
	chene = 1.25,
	orme = 0.8,
	frene = 0.68,
	chataignier = 1.15,
	noyer = 0.92,
	saule = 1.05,
	cerisier = 0.66,
	bouleau = 0.42,
	peuplier = 0.62,
	pommier = 0.55,
	hetre = 0.95,
	acacia = 0.62,
	arbre_mort = 0.92,
	cypres = 0.5,
	pin_sylvestre = 0.72,
	cedre = 1.15,
	sapin = 0.66,
	epicea = 0.58,
}
local TRIS = { proche = 3658, moyen = 977, loin = 317 } -- moyennes de la série (arbres.json)

local Workspace, RS, SS =
	game:GetService("Workspace"),
	game:GetService("ReplicatedStorage"),
	game:GetService("ServerStorage")
local CollectionService, InsertService =
	game:GetService("CollectionService"), game:GetService("InsertService")
local world = Workspace:FindFirstChild("World")
if world == nil then
	return "Workspace.World absent"
end
local debut = os.clock()
local rapport = {}
local function dire(f, ...)
	table.insert(rapport, string.format(f, ...))
end

-- Copie des modules : require garderait l'ancien code en cache.
local copie = Instance.new("Folder")
copie.Name = "_Arbres_modules"
for _, nom in { "data", "logic" } do
	RS.Shared[nom]:Clone().Parent = copie
end
copie.Parent = SS
local function fin()
	copie:Destroy()
	return table.concat(rapport, "\n")
end
local Plan = require(copie.logic.PlanArbres)
local Coloration = require(copie.logic.ColorationArbres)
local Lod = require(copie.logic.ArbresLod)
local Villes = require(copie.data.VillePlanData)

-- ------------------------------------------------------------------------------------------ bibliothèque
local ROLES = {
	"Feuilles_ombre",
	"Feuilles_milieu",
	"Feuilles_lumiere",
	"Tronc_clair",
	"Tronc",
	"Fleurs",
	"Fruits",
}
-- La couche claire, seule à porter une ombre, abrite les feuilles de dessous : sans elle, elles brillent en blanc à
-- contre-jour (essais 1531 à 1536). L'ombre au sol garde ses trous de lumière et coûte la moitié.
local PORTE_OMBRE = { Tronc = true, Tronc_clair = true, Feuilles_lumiere = true }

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

local function preparer(source, nom)
	local m = Instance.new("Model")
	m.Name = nom
	for _, d in source:GetDescendants() do
		if not d:IsA("MeshPart") then
			continue
		end
		local role = "Tronc"
		for _, r in ROLES do
			if string.sub(d.Name, -#r) == r then
				role = r
				break
			end
		end
		local p = d:Clone()
		p:ClearAllChildren()
		p.Name = role
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.CastShadow = PORTE_OMBRE[role] == true
		if string.sub(role, 1, 5) == "Tronc" and p.Size.Y >= POUSSE then
			rendreSolide(p)
		end
		if string.sub(role, 1, 5) == "Feuil" or role == "Fleurs" then
			local sa = Instance.new("SurfaceAppearance")
			sa.ColorMap = PLANCHE
			sa.RoughnessMap = PLANCHE -- gris clair : des feuilles mates
			sa.AlphaMode = Enum.AlphaMode.Transparency
			sa.Parent = p
			p.TextureID, p.DoubleSided = "", true
		end
		p.Parent = m
	end
	-- tous les arbres d'un lot sont écrits autour de l'origine : elle est le pied, commun aux trois niveaux
	m.WorldPivot = CFrame.new()
	return m
end

local function bibliotheque()
	if PLANCHE == "" then
		dire("PLANCHE vide : identifiant de planche_feuilles.png manquant")
		return
	end
	local racine = RS:FindFirstChild("ModelesArbres") or Instance.new("Folder")
	racine.Name = "ModelesArbres"
	racine.Parent = RS
	for lot, id in LOTS do
		local niveau = string.match(lot, "^%l+")
		local rang = racine:FindFirstChild(niveau) or Instance.new("Folder")
		rang.Name = niveau
		rang.Parent = racine
		if id == 0 or rang:GetAttribute("Lot_" .. lot) == id then
			dire("%s : %s", lot, if id == 0 then "identifiant manquant" else "déjà chargé")
			continue
		end
		local charge
		for _ = 1, 5 do
			local ok, r = pcall(InsertService.LoadAsset, InsertService, id)
			if ok then
				charge = r
				break
			end
			task.wait(2)
		end
		if charge == nil then
			dire("%s : chargement refusé", lot)
			continue
		end
		local n = 0
		for _, d in charge:GetDescendants() do
			local nom = string.gsub(string.gsub(d.Name, "_moyen$", ""), "_loin$", "")
			if
				d:IsA("Model")
				and string.match(nom, "^[%l_]+_%d%d$")
				and TRONCS[string.sub(nom, 1, -4)]
			then
				local vieux = rang:FindFirstChild(nom)
				if vieux then
					vieux:Destroy()
				end
				preparer(d, nom).Parent = rang
				n += 1
				if n % PAR_PAUSE == 0 then
					task.wait()
				end
			end
		end
		charge:Destroy()
		rang:SetAttribute("Lot_" .. lot, id)
		dire("%s : %d arbres", lot, n)
	end
end

-- ------------------------------------------------------------------------------------------ terrain
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include
rayon.FilterDescendantsInstances = { Workspace.Terrain }
rayon.IgnoreWater = false
local FERTILE = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Snow] = true,
}
local ROUTE = {
	{ -620, 640 },
	{ -420, 520 },
	{ -180, 380 },
	{ 0, 250 },
	{ 60, 20 },
	{ 40, -220 },
	{ 180, -460 },
	{ 430, -720 },
}

local function distRoute(px, pz)
	local best = math.huge
	for i = 1, #ROUTE - 1 do
		local ax, az, bx, bz = ROUTE[i][1], ROUTE[i][2], ROUTE[i + 1][1], ROUTE[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2))
	end
	return best
end

local function enVille(x, z)
	for _, l in Villes.lieux do
		if (x - l.centre.x) ^ 2 + (z - l.centre.z) ^ 2 < (l.rayon + MARGE_VILLE) ^ 2 then
			return true
		end
	end
	return false
end

local interdits = {}
local function interdire(dossier, marge)
	if dossier == nil then
		return
	end
	for _, c in dossier:GetChildren() do
		if c:IsA("PVInstance") then
			local p = c:GetPivot().Position
			table.insert(interdits, { p.X, p.Z, marge })
		end
	end
end
interdire(world:FindFirstChild("Camps"), MARGE_CAMP)
interdire(world:FindFirstChild("Repaires"), MARGE_CAMP)
interdire(world:FindFirstChild("Ressources"), MARGE_RECOLTE)

-- Grands décors déjà posés : un sous-bois ne pousse pas dans un bâtiment ou un rocher.
local autour = OverlapParams.new()
autour.FilterType = Enum.RaycastFilterType.Exclude
autour.FilterDescendantsInstances =
	{ Workspace.Terrain, world:FindFirstChild("Vegetation") or copie }

local connus = {} -- une réponse par case de 1 stud : la recherche des centres repasse souvent au même endroit
local essais = 0
local function libre(x, z)
	local cle = math.floor(x) * 100000 + math.floor(z)
	if connus[cle] ~= nil then
		return connus[cle] or nil
	end
	connus[cle] = false
	essais += 1
	if essais % 1500 == 0 then
		task.wait() -- la recherche des sous-bois lance des milliers de rayons
	end
	if
		math.abs(x) > COTE
		or math.abs(z) > COTE
		or enVille(x, z)
		or distRoute(x, z) < MARGE_ROUTE
	then
		return nil
	end
	for _, i in interdits do
		if (x - i[1]) ^ 2 + (z - i[2]) ^ 2 < i[3] ^ 2 then
			return nil
		end
	end
	local sol = Workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), rayon)
	if
		sol == nil
		or not FERTILE[sol.Material]
		or sol.Normal.Y < PENTE_MAX
		or sol.Position.Y < 3
	then
		return nil
	end
	if
		#Workspace:GetPartBoundsInBox(
			CFrame.new(sol.Position + Vector3.yAxis * 6),
			Vector3.new(7, 8, 7),
			autour
		) > 0
	then
		return nil
	end
	connus[cle] = sol.Position.Y
	return sol.Position.Y
end

-- ------------------------------------------------------------------------------------------ plan complet
local DOSSIERS = {}
for _, nom in { "Vegetation", "DecorNature" } do
	local d = world:FindFirstChild(nom) or Workspace:FindFirstChild(nom)
	if d then
		table.insert(DOSSIERS, d)
	end
end

local function dansRegion(x, z)
	return REGION == nil or (x - REGION[1]) ^ 2 + (z - REGION[2]) ^ 2 < REGION[3] ^ 2
end

local function anciens()
	local out = {}
	for _, dossier in DOSSIERS do
		for _, m in dossier:GetDescendants() do
			if
				m:IsA("Model")
				and string.sub(m.Name, 1, 6) == "Arbre_"
				and not CollectionService:HasTag(m, "ArbrePremium")
			then
				table.insert(out, { modele = m, dossier = dossier })
			end
		end
	end
	return out
end

-- Pied d'un ancien arbre : son pivot peut être au centre, le sol fait foi.
local function pied(m)
	local p = m:GetPivot().Position
	local sol = Workspace:Raycast(Vector3.new(p.X, 700, p.Z), Vector3.new(0, -900, 0), rayon)
	return Vector3.new(p.X, if sol then sol.Position.Y else p.Y, p.Z)
end

-- ------------------------------------------------------------------------------------------ pose
local function poser(modele, biome, voisin, melange, position, echelle, dossier, marque)
	local rang = RS.ModelesArbres.loin
	local source = rang:FindFirstChild(modele)
	if source == nil then
		return nil
	end
	local g = Coloration.graine(position.X, position.Z)
	local m = source:Clone()
	m.Name = "Arbre_" .. modele
	m:SetAttribute("Modele", modele)
	m:SetAttribute("Biome", biome)
	m:SetAttribute("Graine", g)
	m:SetAttribute("Voisin", voisin)
	m:SetAttribute("Melange", melange)
	m:SetAttribute("Pose", marque)
	Coloration.appliquer(m, Coloration.pour(biome, g, voisin, melange))
	m.WorldPivot = CFrame.new()
	m:ScaleTo(echelle)
	for _, q in m:GetChildren() do
		if q:IsA("BasePart") and q.CanCollide and q.Size.Y < POUSSE then
			q.CanCollide, q.CanQuery = false, false
		end
	end
	m:PivotTo(CFrame.new(position - Vector3.yAxis * ENFOUI) * CFrame.Angles(0, (g % 628) / 100, 0))
	m.Parent = dossier
	CollectionService:AddTag(m, "ArbrePremium")
	return m
end

local function hauteurModele(nom)
	local rang = RS:FindFirstChild("ModelesArbres")
	local m = rang and rang:FindFirstChild("loin") and rang.loin:FindFirstChild(nom)
	if m == nil then
		return nil
	end
	local _, taille = m:GetBoundingBox()
	return taille.Y
end

local function rangement(dossier)
	local a = SS:FindFirstChild("AnciensModeles") or Instance.new("Folder")
	a.Name = "AnciensModeles"
	a.Parent = SS
	local b = a:FindFirstChild("arbres_premium") or Instance.new("Folder")
	b.Name = "arbres_premium"
	b.Parent = a
	local c = b:FindFirstChild(dossier.Name) or Instance.new("Folder")
	c.Name = dossier.Name
	c.Parent = b
	return c
end

if ACTION == "bibliotheque" then
	bibliotheque()
elseif ACTION == "etat" or ACTION == "remplacer" then
	local liste, dedans, hors, par, plan = anciens(), 0, 0, {}, {}
	for _, a in liste do
		local p = pied(a.modele)
		if not dansRegion(p.X, p.Z) then
			hors += 1
			continue
		end
		if enVille(p.X, p.Z) then
			dedans += 1
			continue
		end
		local lieu = Plan.lieu(p.X, p.Z, p.Y)
		local g = Coloration.graine(p.X, p.Z)
		local c = Plan.choisir(string.sub(a.modele.Name, 7), lieu.biome, g)
		table.insert(plan, { ancien = a, p = p, lieu = lieu, c = c, graine = g })
		par[lieu.biome] = (par[lieu.biome] or 0) + 1
	end
	dire(
		"anciens arbres : %d, dont %d dans une ville (laissés à urbanisme) et %d hors de la région",
		#liste,
		dedans,
		hors
	)
	for biome, n in par do
		dire("  %s : %d remplacés", biome, n)
	end
	local bois = {}
	-- un arbre du sous-bois ne pousse pas dans le houppier d'un arbre isolé
	for _, d in DOSSIERS do
		for _, m in d:GetDescendants() do
			if
				m:IsA("Model")
				and string.sub(m.Name, 1, 6) == "Arbre_"
				and string.sub(m:GetAttribute("Pose") or "", 1, 9) ~= "sous_bois"
			then
				local p = m:GetPivot().Position
				table.insert(interdits, { p.X, p.Z, MARGE_ARBRE })
			end
		end
	end
	for _, b in Plan.sousBois(libre) do
		if dansRegion(b.x, b.z) then
			table.insert(bois, b)
		end
	end
	for _, b in bois do
		dire("sous-bois %s : %d arbres, centre (%d, %d)", b.nom, #b.plants, b.x, b.z)
	end

	if ACTION == "etat" then
		-- coût : pire point de vue sur une grille, trois niveaux avec leurs plafonds, regard dans toutes les directions
		local arbres = {}
		for _, e in plan do
			table.insert(arbres, { x = e.p.X, z = e.p.Z, niveau = "loin" })
		end
		for _, b in bois do
			for _, q in b.plants do
				table.insert(arbres, { x = q.x, z = q.z, niveau = "loin" })
			end
		end
		dire("arbres neufs : %d", #arbres)
		for _, palier in { { "haute", 1 }, { "téléphone (0,7)", 0.7 }, { "basse (0,5)", 0.5 } } do
			local pire, ou, somme, vues = 0, "", 0, 0
			for x = -1200, 1200, 100 do
				for z = -1200, 1200, 100 do
					for _, a in arbres do
						a.niveau = "loin"
					end
					local t, n = 0, { proche = 0, moyen = 0, loin = 0 }
					for _, ch in Lod.changements(arbres, x, z, palier[2]) do
						arbres[ch.indice].niveau = ch.niveau
					end
					for _, a in arbres do
						if (a.x - x) ^ 2 + (a.z - z) ^ 2 < 600 ^ 2 then
							n[a.niveau] += 1
							t += TRIS[a.niveau]
						end
					end
					somme += t
					vues += 1
					if t > pire then
						pire, ou =
							t,
							string.format(
								"(%d, %d) %d proches, %d moyens, %d loin",
								x,
								z,
								n.proche,
								n.moyen,
								n.loin
							)
					end
				end
			end
			task.wait()
			dire(
				"coût %s : pire %d triangles à %s ; moyenne %d",
				palier[1],
				pire,
				ou,
				somme / vues
			)
		end
		return fin()
	end

	if RS:FindFirstChild("ModelesArbres") == nil then
		dire("bibliothèque absente : lancer d'abord ACTION = bibliotheque")
		return fin()
	end
	local n, manquants = 0, 0
	for _, e in plan do
		if os.clock() - debut > SECONDES then
			dire("pause : %d remplacés, relancer", n)
			return fin()
		end
		local vieux = e.ancien.modele
		local _, taille = vieux:GetBoundingBox()
		local h = hauteurModele(e.c.modele)
		-- l'ancienne hauteur guide la nouvelle, sans déformer l'arbre
		local echelle = if h then math.clamp(taille.Y / h, 0.80, 1.15) else 1
		local neuf = poser(
			e.c.modele,
			e.c.biome,
			if e.c.biome == e.lieu.biome then e.lieu.voisin else nil,
			e.lieu.melange,
			e.p,
			echelle,
			e.ancien.dossier,
			"remplacement"
		)
		if neuf then
			vieux.Parent = rangement(e.ancien.dossier)
			n += 1
		else
			manquants += 1
		end
		if n % PAR_PAUSE == 0 then
			task.wait()
		end
	end
	local veg, plantes = DOSSIERS[1], 0
	for _, b in bois do
		local cle = "SousBois_" .. b.nom
		if veg:GetAttribute(cle) ~= true then
			for _, q in b.plants do
				if
					poser(
						q.modele,
						q.biome,
						nil,
						nil,
						Vector3.new(q.x, q.y, q.z),
						1,
						veg,
						"sous_bois_" .. b.nom
					)
				then
					plantes += 1
				end
			end
			veg:SetAttribute(cle, true)
			task.wait()
		end
	end
	dire(
		"terminé : %d remplacés, %d plantés en sous-bois, %d modèles manquants",
		n,
		plantes,
		manquants
	)
	game:GetService("ChangeHistoryService"):SetWaypoint("Arbres premium posés")
elseif ACTION == "apercu" or ACTION == "apercu_fin" then
	local vieux = Workspace:FindFirstChild("_Test_arbres_apercu")
	if vieux then
		vieux:Destroy()
	end
	local neufs = CollectionService:GetTagged("ArbrePremium")
	local function cacher(m, k)
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") then
				p.LocalTransparencyModifier = k
			end
		end
	end
	for _, m in neufs do
		cacher(m, 0)
	end
	if ACTION == "apercu" and OEIL ~= nil then
		local d = Instance.new("Folder")
		d.Name = "_Test_arbres_apercu"
		local fiches, compte, tris = {}, { proche = 0, moyen = 0, loin = #neufs }, 0
		for i, m in neufs do
			local p = m:GetPivot().Position
			fiches[i] = { x = p.X, z = p.Z, niveau = "loin" }
		end
		for _, ch in Lod.changements(fiches, OEIL.X, OEIL.Z, 1) do
			local base = neufs[ch.indice]
			local c = RS.ModelesArbres[ch.niveau][base:GetAttribute("Modele")]:Clone()
			c:ScaleTo(base:GetScale())
			c:PivotTo(base:GetPivot())
			Coloration.appliquer(
				c,
				Coloration.pour(
					base:GetAttribute("Biome"),
					base:GetAttribute("Graine"),
					base:GetAttribute("Voisin"),
					base:GetAttribute("Melange")
				)
			)
			c.Parent = d
			cacher(base, 1)
			compte[ch.niveau] += 1
			compte.loin -= 1
		end
		for k, v in compte do
			tris += v * TRIS[k]
		end
		d.Parent = Workspace
		dire(
			"aperçu : %d proches, %d moyens, %d loin, %d triangles",
			compte.proche,
			compte.moyen,
			compte.loin,
			tris
		)
	end
elseif ACTION == "annuler" then
	local d, r = 0, 0
	for _, dossier in DOSSIERS do
		for _, m in dossier:GetDescendants() do
			if m:IsA("Model") and CollectionService:HasTag(m, "ArbrePremium") then
				m:Destroy()
				d += 1
			end
		end
		for cle in dossier:GetAttributes() do
			if string.sub(cle, 1, 9) == "SousBois_" then
				dossier:SetAttribute(cle, nil)
			end
		end
		for _, vieux in rangement(dossier):GetChildren() do
			vieux.Parent = dossier
			r += 1
			if r % PAR_PAUSE == 0 then
				task.wait()
			end
		end
	end
	dire("annulé : %d arbres neufs détruits, %d anciens remis", d, r)
end
return fin()
