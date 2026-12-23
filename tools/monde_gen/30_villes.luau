--!nocheck
-- 30_villes.luau : pose les plans de ville calculés par src/shared/logic/VillePlan.lua. À lancer en Edit, sous verrou.
-- Un lieu et un mode à la fois. Idempotent : relancer un mode refait son travail sans doublon. Réversible : « annuler ».
--
-- LIEU : "brechemoulin", "anse_aux_mouettes" ou "port_de_mareval".
-- MODE : "verifier" (défaut) : lecture seule. Empreinte du plan, modèles manquants, décor qui sera rangé.
--        "terrain" : copie le terrain d'origine, puis écrit relief adouci, plateformes, rues, place et champs.
--        "ranger"  : déplace l'ancien décor gênant dans ServerStorage.VillesSauvegarde (rien n'est supprimé).
--        "poser"   : pose les bâtiments par îlot, l'enceinte et les arbres dans Workspace.World.VillesPlan.<lieu>.
--        "annuler" : retire la pose, remet l'ancien décor et l'ancien terrain.
-- Ordre conseillé : verifier, terrain, ranger, poser. Puis tools/studio/relief_bake.luau (minimap) et
-- tools/studio/pnj_controle.luau (postes des PNJ).
--
-- Modèles attendus : ServerStorage.ModelesVilles reçoit les lots importés tels quels (ville_01, campagne_01...). Les
-- bâtiments y sont retrouvés par leur nom <id> et <id>_loin, leurs pièces par classe (l'import renomme les maillages).
-- Réglages d'import appliqués ici (mesurés dans Studio, docs/brief_villes.md) : Color blanc, sinon le gris de l'import
-- assombrit les couleurs par sommet ; SmoothPlastic ; façade vers -Z après le demi-tour de l'import.
local LIEU = "anse_aux_mouettes"
local MODE = "verifier"
local EMPREINTE = "" -- empreinte relue sur l'aperçu (affichée par villes_plan.luau) ; obligatoire hors « verifier »
local VOLUMES = false -- true : boîtes grises pour les modèles absents (essai de masses, à annuler ensuite)
local SLIM = false -- true : îlots en LevelOfDetail SLIM (exige StreamingEnabled, lieu publié, Team Create)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- Le cache de `require` garde l'ancien code : on charge une copie fraîche de Shared.
local copie = Shared:Clone()
copie.Name = "_VillesTmp"
copie.Parent = ServerStorage
local ok, modules = pcall(function()
	return {
		geo = require(copie.logic.VilleGeo),
		plan = require(copie.logic.VillePlan),
		controle = require(copie.logic.VilleControle),
		relief = require(copie.logic.ReliefLocal),
		data = require(copie.data.VillePlanData),
		catalogue = require(copie.data.VilleCatalogue),
	}
end)
copie:Destroy()
if not ok then
	return "ÉCHEC du chargement : " .. tostring(modules)
end
local Geo, VillePlan, Relief, Data = modules.geo, modules.plan, modules.relief, modules.data

local World = workspace:FindFirstChild("World")
if World == nil then
	return "Workspace.World absent"
end
local Terrain = workspace.Terrain
local M = Enum.Material

local DOSSIERS = { -- modèle existant de chaque lieu dans Workspace.World
	brechemoulin = "Brechemoulin",
	anse_aux_mouettes = "AnseAuxMouettes",
	port_de_mareval = "PortDeMareval",
}
local DECORS =
	{ "Vegetation", "DecorCarte", "DecorNature", "RetouchesCarte", "DecorPort", "DecorReperes" }
-- Enceinte de Brèchemoulin telle que posée par 02_villes.lua.
local ANCIENNE_ENCEINTE = { x = 430, z = -720, r = 122, bande = 13 }
local VOXEL = 4
local LOT = 150 -- objets traités entre deux pauses
local MORCEAU = 64 -- studs : côté d'un morceau de terrain écrit d'un coup
local DECALAGE = 2 -- studs entre la hauteur visée et la surface rendue (voir ReliefLocal)

local lieu
for _, l in Data.lieux do
	if l.id == LIEU then
		lieu = l
	end
end
if lieu == nil then
	return "LIEU inconnu : " .. LIEU
end

local compteur = 0
local function souffle()
	compteur += 1
	if compteur % LOT == 0 then
		task.wait()
	end
end
local function dossier(parent, nom)
	local d = parent:FindFirstChild(nom)
	if d == nil then
		d = Instance.new("Folder")
		d.Name = nom
		d.Parent = parent
	end
	return d
end

-- Surface visée ------------------------------------------------------------------------------------------------
local cx, cz, R = lieu.centre.x, lieu.centre.z, lieu.rayon * 1.35
local sol = Geo.solDe(lieu, Relief.hauteur)
local plan = VillePlan.generer(lieu, modules.catalogue, sol)

local empreinte = VillePlan.empreinte(plan)
if plan and MODE ~= "verifier" and MODE ~= "annuler" and EMPREINTE ~= empreinte then
	return string.format(
		"REFUSÉ : empreinte du plan %s, attendue « %s ». Relire l'aperçu.",
		empreinte,
		EMPREINTE
	)
end

-- Index des bâtiments et des rues, pour savoir ce qu'un objet ou une colonne de terrain recouvre.
local batis = Geo.index(40)
local rues = Geo.index(24)
if plan then
	for _, b in plan.batiments do
		batis.ajouter(b.x, b.z, b)
	end
	for _, r in plan.rues do
		for _, p in r.points do
			rues.ajouter(p.x, p.z, { x = p.x, z = p.z, demi = r.largeur / 2, rang = r.rang })
		end
	end
end
local function batimentA(x, z, marge)
	local trouve
	batis.pres(x, z, 40, function(b)
		if Geo.distance(b, x, z) < marge then
			trouve = b
			return true
		end
		return false
	end)
	return trouve
end
local function rueA(x, z, marge)
	local rang
	rues.pres(x, z, 24, function(s)
		if Geo.dist(x, z, s.x, s.z) < s.demi + marge then
			rang = math.min(rang or 9, s.rang)
		end
		return nil
	end)
	return rang
end
local function champA(x, z)
	for _, c in plan.champs do
		if Geo.distance(c, x, z) < 0.5 then
			return c
		end
	end
	return nil
end

-- « verifier » ne crée rien : le dossier de sauvegarde n'apparaît qu'avec un mode qui écrit.
local sauvegarde
if MODE ~= "verifier" then
	sauvegarde = dossier(dossier(ServerStorage, "VillesSauvegarde"), LIEU)
end

-- Rangement ----------------------------------------------------------------------------------------------------
-- Conservés : tout ce qui porte une interaction, un PNJ, une animation, ou un nom de `fixes`.
local GARDES = { NavireDesPasseurs = true, AilesDuMoulin = true, MaisonDeGuilde = true }
if lieu then
	for _, f in lieu.fixes do
		GARDES[f.nom] = true
	end
end
local function garde(objet)
	if
		GARDES[objet.Name]
		or string.sub(objet.Name, 1, 4) == "npc_"
		or string.find(objet.Name, "_npc_", 1, true)
	then
		return true
	end
	if
		objet:GetAttribute("LabelKey")
		or objet:GetAttribute("PromptKey")
		or #CollectionService:GetTags(objet) > 0
	then
		return true
	end
	for _, d in objet:GetDescendants() do
		if d:GetAttribute("LabelKey") or d:GetAttribute("PromptKey") then
			return true
		end
	end
	return false
end
local function position(objet)
	return if objet:IsA("PVInstance") then objet:GetPivot().Position else nil
end
local function dansEnceinte(objet, p)
	local e = ANCIENNE_ENCEINTE
	return LIEU == "brechemoulin"
		and objet:IsA("BasePart")
		and math.abs(Geo.dist(p.X, p.Z, e.x, e.z) - e.r) < e.bande
end

-- Liste { objet, raison } de l'ancien décor à ranger.
local function aRanger()
	local liste = {}
	local ancien = World:FindFirstChild(DOSSIERS[LIEU])
	local function examiner(objet, duLieu)
		local p = position(objet)
		if p == nil or garde(objet) or Geo.dist(p.X, p.Z, cx, cz) > R then
			return
		end
		local raison
		if duLieu and string.match(objet.Name, "^Maison%d*$") then
			raison = "maison"
		elseif duLieu and dansEnceinte(objet, p) then
			raison = "enceinte"
		elseif batimentA(p.X, p.Z, 3) then
			raison = "batiment"
		elseif rueA(p.X, p.Z, 1) then
			raison = "rue"
		elseif champA(p.X, p.Z) then
			raison = "champ"
		end
		if raison then
			table.insert(liste, { objet = objet, raison = raison })
		end
	end
	if ancien then
		for _, o in ancien:GetChildren() do
			examiner(o, true)
		end
	end
	for _, nom in DECORS do
		local d = World:FindFirstChild(nom)
		if d then
			for _, o in d:GetChildren() do
				examiner(o, false)
			end
		end
	end
	return liste
end

-- Modèles ------------------------------------------------------------------------------------------------------
local fiches = {}
for _, m in modules.catalogue do
	fiches[m.id] = m
end
-- { [id] = { proche = pièces, loin = pièces } }. Les parents sont vus avant leurs enfants : le premier nom trouvé gagne.
local bibliotheque = {}
local stock = ServerStorage:FindFirstChild("ModelesVilles")
for _, d in if stock then stock:GetDescendants() else {} do
	-- « x_loin » et « x_loin_loin » désignent la version lointaine de « x ».
	local id = string.gsub(d.Name, "_loin.*$", "")
	if fiches[id] then
		local entree = bibliotheque[id] or {}
		bibliotheque[id] = entree
		local cle = if id == d.Name then "proche" else "loin"
		if entree[cle] == nil then
			local pieces = {}
			for _, p in { d, table.unpack(d:GetDescendants()) } do
				if p:IsA("BasePart") then
					table.insert(pieces, p)
				end
			end
			if #pieces > 0 then
				entree[cle] = pieces
			end
		end
	end
end
local function manquants()
	local vus, liste = {}, {}
	for _, b in plan.batiments do
		if not vus[b.modele] then
			vus[b.modele] = true
			local entree = bibliotheque[b.modele]
			if not (entree and entree.proche and entree.loin) then
				table.insert(liste, b.modele)
			end
		end
	end
	return liste
end

if MODE == "verifier" then
	local defauts, mesures = modules.controle.controler(plan, lieu, sol)
	local parRaison = {}
	for _, r in aRanger() do
		parRaison[r.raison] = (parRaison[r.raison] or 0) + 1
	end
	local texte = {}
	for raison, n in parRaison do
		table.insert(texte, raison .. "=" .. n)
	end
	table.sort(texte)
	local absents = manquants()
	return string.format(
		"%s : empreinte %s, %d bâtiments, %d îlots, %d défaut(s) %s\nà ranger : %s\nmodèles absents : %d (%s)",
		LIEU,
		empreinte,
		mesures.batiments,
		mesures.ilots,
		#defauts,
		table.concat(defauts, " ; "):sub(1, 300),
		table.concat(texte, " "),
		#absents,
		table.concat(absents, ", "):sub(1, 200)
	)
end

-- Terrain ------------------------------------------------------------------------------------------------------
local COIN_BAS = Vector3int16.new(math.floor((cx - R) / VOXEL), -14, math.floor((cz - R) / VOXEL))
local COIN_HAUT = Vector3int16.new(math.ceil((cx + R) / VOXEL), 60, math.ceil((cz + R) / VOXEL))

if MODE == "annuler" then
	local pose = World:FindFirstChild("VillesPlan")
	pose = pose and pose:FindFirstChild(LIEU)
	if pose then
		pose:Destroy()
	end
	local remis = 0
	local ranges = sauvegarde:FindFirstChild("Decor")
	if ranges then
		for _, groupe in ranges:GetChildren() do
			local parent = World:FindFirstChild(groupe.Name)
			for _, o in groupe:GetChildren() do
				o.Parent = parent
				remis += 1
				souffle()
			end
		end
		ranges:Destroy()
	end
	-- Objets gardés mais recalés sur le nouveau sol.
	local recales = 0
	for _, o in World:GetDescendants() do
		if o:GetAttribute("VilleLieu") == LIEU then
			o:PivotTo(o:GetPivot() - Vector3.new(0, o:GetAttribute("VilleDeltaY"), 0))
			o:SetAttribute("VilleLieu", nil)
			o:SetAttribute("VilleDeltaY", nil)
			recales += 1
		end
	end
	local region = sauvegarde:FindFirstChild("Terrain")
	if region then
		Terrain:PasteRegion(region, COIN_BAS, true)
	end
	sauvegarde:Destroy()
	return string.format(
		"%s annulé : %d objets remis, %d recalés, terrain %s",
		LIEU,
		remis,
		recales,
		if region then "restauré" else "intact"
	)
end

if MODE == "terrain" then
	-- La première copie fait foi : relancer « terrain » repart de l'original, jamais d'un état déjà modifié.
	local region = sauvegarde:FindFirstChild("Terrain")
	if region == nil then
		region = Terrain:CopyRegion(Region3int16.new(COIN_BAS, COIN_HAUT))
		region.Name = "Terrain"
		region.Parent = sauvegarde
	else
		Terrain:PasteRegion(region, COIN_BAS, true)
	end
	local MATIERES = {
		ble = M.LeafyGrass,
		labour = M.Mud,
		potager = M.Ground,
		verger = M.Grass,
		pature = M.Grass,
	}
	-- Hauteur et matière d'une colonne ; matière nil : garder celle du terrain.
	local function colonne(x, z)
		local h = sol(x, z)
		local b = batimentA(x, z, 2)
		if b then
			return b.y, M.Ground
		end
		if Geo.dist(x, z, lieu.place.x, lieu.place.z) < lieu.place.r then
			return h, M.Cobblestone
		end
		for _, p in plan.parvis do
			local d = Geo.distance(p, x, z)
			if d <= 0 then
				return h, M.Limestone
			elseif d < 34 and math.abs(h - Relief.hauteur(x, z)) > 6 then
				return h, M.Rock -- talus raide autour d'un parvis taillé dans la pente
			end
		end
		local rang = rueA(x, z, 0)
		if rang then
			local pave = lieu.genre == "ville" or rang == 1
			return h, if pave then M.Cobblestone else M.Ground
		end
		local c = champA(x, z)
		if c then
			return h, MATIERES[c.culture]
		end
		return h, nil
	end
	local y0, y1 = COIN_BAS.Y * VOXEL, COIN_HAUT.Y * VOXEL
	local n = MORCEAU // VOXEL
	local colonnes = 0
	for x0 = COIN_BAS.X * VOXEL, COIN_HAUT.X * VOXEL - VOXEL, MORCEAU do
		for z0 = COIN_BAS.Z * VOXEL, COIN_HAUT.Z * VOXEL - VOXEL, MORCEAU do
			local zone =
				Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + MORCEAU, y1, z0 + MORCEAU))
			local mats, occ = Terrain:ReadVoxels(zone, VOXEL)
			local change = false
			for i = 1, n do
				for k = 1, n do
					local x, z = x0 + (i - 0.5) * VOXEL, z0 + (k - 0.5) * VOXEL
					local dehors = Geo.dist(x, z, cx, cz) > R
					if not dehors then
						local h, matiere = colonne(x, z)
						local ancien = Relief.hauteur(x, z)
						if matiere ~= nil or math.abs(h - ancien) > 0.3 then
							change = true
							colonnes += 1
							local brut = h - DECALAGE
							local ny = #mats[i]
							-- Matière de surface d'origine, pour les colonnes seulement remodelées.
							local origine = M.Grass
							for j = ny, 1, -1 do
								local m = mats[i][j][k]
								if m ~= M.Air and m ~= M.Water then
									origine = m
									break
								end
							end
							for j = 1, ny do
								local y = y0 + (j - 1) * VOXEL
								local f = math.clamp((brut - y) / VOXEL, 0, 1)
								if f > 0 then
									local surface = y + VOXEL * 2 > brut
									mats[i][j][k] = if surface
										then (matiere or origine)
										else M.Ground
									occ[i][j][k] = f
								elseif y + VOXEL <= 0 then
									mats[i][j][k], occ[i][j][k] = M.Water, 1
								else
									mats[i][j][k], occ[i][j][k] = M.Air, 0
								end
							end
						end
					end
				end
			end
			if change then
				Terrain:WriteVoxels(zone, VOXEL, mats, occ)
			end
			task.wait()
		end
	end
	-- Recale sur le nouveau sol ce qui reste en place (postes, lanternes, arbres), une seule fois.
	local recales = 0
	if plan then
		local sources = { World:FindFirstChild(DOSSIERS[LIEU]), World:FindFirstChild("Ressources") }
		for _, nom in DECORS do
			table.insert(sources, World:FindFirstChild(nom))
		end
		for _, source in sources do
			for _, o in source:GetChildren() do
				local p = position(o)
				if p and o:GetAttribute("VilleLieu") == nil and Geo.dist(p.X, p.Z, cx, cz) < R then
					local delta = sol(p.X, p.Z) - Relief.hauteur(p.X, p.Z)
					if math.abs(delta) > 0.3 then
						o:PivotTo(o:GetPivot() + Vector3.new(0, delta, 0))
						o:SetAttribute("VilleLieu", LIEU)
						o:SetAttribute("VilleDeltaY", delta)
						recales += 1
						souffle()
					end
				end
			end
		end
	end
	return string.format(
		"%s : terrain écrit, %d colonnes, %d objets recalés",
		LIEU,
		colonnes,
		recales
	)
end

if MODE == "ranger" then
	local decor = dossier(sauvegarde, "Decor")
	local liste = aRanger()
	for _, r in liste do
		-- Le sous-dossier porte le nom du parent d'origine : « annuler » s'en sert.
		local groupe = dossier(decor, r.objet.Parent.Name)
		r.objet:SetAttribute("VilleRaison", r.raison)
		r.objet.Parent = groupe
		souffle()
	end
	return string.format("%s : %d objets rangés dans ServerStorage.VillesSauvegarde", LIEU, #liste)
end

if MODE ~= "poser" then
	return "MODE inconnu : " .. MODE
end

-- Pose ---------------------------------------------------------------------------------------------------------
if sauvegarde:FindFirstChild("Terrain") == nil then
	return "REFUSÉ : lancer d'abord « terrain »"
end
local absents = manquants()
if #absents > 0 and not VOLUMES then
	return string.format(
		"REFUSÉ : %d modèles absents de ServerStorage.ModelesVilles (%s)",
		#absents,
		table.concat(absents, ", "):sub(1, 300)
	)
end
local racine = dossier(World, "VillesPlan")
local ancienne = racine:FindFirstChild(LIEU)
if ancienne then
	ancienne:Destroy()
end
local pose = Instance.new("Folder")
pose.Name = LIEU
pose:SetAttribute("Empreinte", empreinte)
pose.Parent = racine

local function regler(piece, ombre, collision)
	piece.Anchored = true
	piece.CanTouch = false
	piece.CastShadow = ombre
	piece.CanCollide = collision
	piece.CanQuery = collision
end
local BLANC = Color3.new(1, 1, 1)
-- Centre de la boîte englobante des pièces, dans les axes du lot importé.
local function centreDe(pieces)
	local bas, haut = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in pieces do
		local demi = p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local coin = p.CFrame * Vector3.new(demi.X * sx, demi.Y * sy, demi.Z * sz)
					bas, haut = bas:Min(coin), haut:Max(coin)
				end
			end
		end
	end
	return (bas + haut) / 2
end
-- Copies des pièces d'un bâtiment, posées pour que l'emprise soit au sol sur `cf`, façade vers -Z de `cf`.
local function exemplaire(b, cf, loin)
	local entree = bibliotheque[b.modele]
	local pieces = entree and entree[if loin then "loin" else "proche"]
	if pieces == nil then
		local p = Instance.new("Part")
		p.Name = if loin then "Loin" else "Murs"
		p.Size = Vector3.new(b.w, b.h, b.d)
		p.CFrame = cf * CFrame.new(0, b.h / 2, 0)
		p.Color = Color3.fromRGB(170, 160, 145)
		return { p }
	end
	local fiche = fiches[b.modele]
	local c = if loin then fiche.cl else fiche.c
	local cible = cf * CFrame.new(c[1], c[2], c[3])
	if fiche.retourner then
		cible *= CFrame.Angles(0, math.pi, 0)
	end
	local origine = CFrame.new(centreDe(pieces)):Inverse()
	local sortie = {}
	for _, p in pieces do
		local n = p:Clone()
		n:ClearAllChildren()
		n.CFrame = cible * origine * p.CFrame
		n.Color = BLANC
		n.Material = Enum.Material.SmoothPlastic
		if string.sub(p.Name, 1, 6) == "Vitres" then
			n.Name = "Vitres" -- nom suivi par l'éclairage de nuit
		end
		table.insert(sortie, n)
	end
	return sortie
end

-- Un îlot = Proche (murs, toits), Vitres (à part : l'éclairage de nuit les modifie, SLIM l'interdit), Loin.
local ilots = {}
for i, ilot in plan.ilots do
	local m = Instance.new("Model")
	m.Name = string.format("Ilot_%03d", i)
	m:SetAttribute("CentreX", ilot.x)
	m:SetAttribute("CentreZ", ilot.z)
	for _, nom in { "Proche", "Vitres", "Loin" } do
		local sous = Instance.new("Model")
		sous.Name = nom
		sous.Parent = m
	end
	ilots[i] = m
end
for _, b in plan.batiments do
	local cf = CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.yaw, 0)
	local ilot = ilots[b.ilot]
	for _, d in exemplaire(b, cf, false) do
		local vitre = d.Name == "Vitres"
		regler(d, not vitre, not vitre)
		d:SetAttribute("Modele", b.modele)
		d.Parent = if vitre then ilot.Vitres else ilot.Proche
	end
	for _, d in exemplaire(b, cf, true) do
		regler(d, false, false)
		-- Caché par défaut : sans le contrôleur client, seule la version proche se voit.
		d.Transparency = 1
		d.Parent = ilot.Loin
	end
	souffle()
end
for _, m in ilots do
	if SLIM then
		m.Proche.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
		m.Loin:Destroy()
	end
	CollectionService:AddTag(m, "VilleIlot")
	m.Parent = pose
	task.wait()
end

-- Enceinte : les pans d'origine sont copiés sur le nouveau rayon, ouverts au droit des rues principales.
local pans = 0
if lieu.enceinte then
	local decor = sauvegarde:FindFirstChild("Decor")
	local origine = decor and decor:FindFirstChild(DOSSIERS[LIEU])
	local groupes = {} -- un pan de 7,5 degrés et ses créneaux
	local e, a = lieu.enceinte, ANCIENNE_ENCEINTE
	for _, p in if origine then origine:GetChildren() else {} do
		if p:GetAttribute("VilleRaison") == "enceinte" then
			local angle = math.atan2(p.Position.Z - a.z, p.Position.X - a.x)
			local cle = math.round(math.deg(angle) / 7.5) % 48
			groupes[cle] = groupes[cle] or { pieces = {} }
			table.insert(groupes[cle].pieces, p)
			if math.round(p.Size.X) == 9 then
				groupes[cle].tour = true
			elseif math.round(p.Size.X) == 16 then
				groupes[cle].pan = p
			end
		end
	end
	local simple, tour
	for cle = 0, 47 do
		local g = groupes[cle]
		if g and g.pan then
			if g.tour then
				tour = tour or g
			else
				simple = simple or g
			end
		end
	end
	if simple and tour then
		local mur = Instance.new("Model")
		mur.Name = "Enceinte"
		local n = math.floor(2 * math.pi * e.r / 15.6)
		local function ouvert(i)
			local t = i / n * 2 * math.pi
			local x, z = e.x + e.r * math.cos(t), e.z + e.r * math.sin(t)
			local porte = false
			rues.pres(x, z, 30, function(s)
				porte = porte or (s.rang == 1 and Geo.dist(x, z, s.x, s.z) < s.demi + 8)
				return porte
			end)
			return porte, x, z, t
		end
		for i = 0, n - 1 do
			local porte, x, z, t = ouvert(i)
			if not porte then
				-- Une tour de chaque côté des portes.
				local g = if ouvert((i + 1) % n) or ouvert((i - 1) % n) then tour else simple
				local pan = g.pan
				local base = CFrame.new(a.x, 0, a.z)
					* CFrame.Angles(0, -math.atan2(pan.Position.Z - a.z, pan.Position.X - a.x), 0)
				local ancienSol = Relief.hauteur(pan.Position.X, pan.Position.Z)
				local cible = CFrame.new(e.x, sol(x, z) - ancienSol, e.z)
					* CFrame.Angles(0, -t, 0)
					* CFrame.new(e.r - a.r, 0, 0)
				for _, p in g.pieces do
					local c = p:Clone()
					c.CFrame = cible * base:ToObjectSpace(p.CFrame)
					c.Parent = mur
				end
				pans += 1
				souffle()
			end
		end
		mur.Parent = pose
	end
end

-- Arbres des parcs : copies des essences déjà présentes sur la carte (mêmes maillages, donc mêmes appels de dessin).
local essences = {}
for _, nom in { "Arbre_chataignier", "Arbre_erable_lobes", "Arbre_charme" } do
	local source = World.Vegetation:FindFirstChild(nom)
	if source then
		table.insert(essences, source)
	end
end
local bois = Instance.new("Folder")
bois.Name = "Arbres"
for i, p in if #essences > 0 then plan.arbres else {} do
	local source = essences[i % #essences + 1]
	local pivot = source:GetPivot()
	local copieArbre = source:Clone()
	for _, cle in { "VilleLieu", "VilleDeltaY" } do
		copieArbre:SetAttribute(cle, nil)
	end
	-- L'écart entre le pivot et le sol de l'arbre d'origine est conservé.
	local y = sol(p.x, p.z) + pivot.Position.Y - Relief.hauteur(pivot.Position.X, pivot.Position.Z)
	copieArbre:PivotTo(CFrame.new(p.x, y, p.z) * CFrame.Angles(0, i * 2.4, 0) * pivot.Rotation)
	copieArbre.Parent = bois
	souffle()
end
bois.Parent = pose

return string.format(
	"%s posé : %d bâtiments, %d îlots, %d pans d'enceinte, %d arbres, %d modèles en volume gris",
	LIEU,
	#plan.batiments,
	#ilots,
	pans,
	#bois:GetChildren(),
	#absents
)
