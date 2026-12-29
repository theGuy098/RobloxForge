--!nocheck
-- Installe les 38 monstres des fiches (GLB riggés, art/export/rigs_fiches) dans ReplicatedStorage.MonsterVisuals.
-- À lancer en mode Edit (barre de commande ou MCP execute_luau) :
--   return require(game.ReplicatedStorage.Shared.logic.monstres.InstallateurRigsFiches).installerTout()
-- Pour chaque monstre : charge l'asset (InsertService:LoadAsset), retrouve les maillages « Monstre_<id>__<Articulation>__<rôle> »,
-- calcule la similitude Blender -> Studio par les positions, crée un Part par articulation, les Motor6D (squelette du morphotype),
-- les soudures, puis applique couleur et matériau par rôle (rigs_fiches_couleurs). Le modèle installé :
-- PrimaryPart « Racine » (ancrée) à l'origine, avant -Z, haut +Y, gauche -X, hauteur = hauteur du rig * ECHELLE.
-- Idempotent : un monstre déjà installé est ignoré (option force = true pour le refaire).

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Installateur = {}

-- Studs par mètre de modèle. Choisi pour que la médiane des fiches (2,2 m) approche celle du catalogue (3,6 studs).
Installateur.ECHELLE = 1.7
local _TOLERANCE = 0.1 -- écart maximal (mètres du modèle) entre une pièce et sa place attendue

local function point(t)
	return Vector3.new(t[1], t[2], t[3])
end

-- Repère de Blender (avant -Y, gauche +X) -> repère du jeu (avant -Z, gauche -X).
local function versJeu(v)
	return Vector3.new(-v.X, v.Z, v.Y)
end

local function appliquer(m, v)
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m, v)
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m)
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), moindres carrés sur des paires { blender, studio }.
local function similitude(paires)
	local origine = paires[1][2]
	local cb, cs = Vector3.zero, Vector3.zero
	for _, p in paires do
		cb += p[1]
		cs += p[2] - origine
	end
	cb /= #paires
	cs /= #paires
	local r = { Vector3.zero, Vector3.zero, Vector3.zero }
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		r[1] += s * b.X
		r[2] += s * b.Y
		r[3] += s * b.Z
	end
	for _ = 1, 40 do
		local det = r[1]:Dot(r[2]:Cross(r[3]))
		if math.abs(det) < 1e-9 then
			return nil, "pièces alignées ou confondues"
		end
		local inverse = { r[2]:Cross(r[3]) / det, r[3]:Cross(r[1]) / det, r[1]:Cross(r[2]) / det }
		local g = math.sqrt(norme(inverse) / norme(r))
		local ecart = 0
		for i = 1, 3 do
			local suivant = (r[i] * g + inverse[i] / g) / 2
			ecart += (suivant - r[i]).Magnitude
			r[i] = suivant
		end
		if ecart < 1e-6 then
			break
		end
	end
	if r[1]:Dot(r[2]:Cross(r[3])) < 0 then
		return nil, "import en miroir (gauche et droite inversées)"
	end
	local haut, bas = 0, 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		haut += s:Dot(appliquer(r, b))
		bas += b:Dot(b)
	end
	local k = haut / bas
	local residu = 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		residu = math.max(residu, (s - appliquer(r, b) * k).Magnitude / k)
	end
	return { r = r, k = k, residu = residu, cb = cb, cs = cs, origine = origine }
end

-- Position d'un point Studio importé, ramenée dans le repère Blender du rig.
local function versBlender(sim, s)
	return sim.cb + appliquerTransposee(sim.r, s - sim.origine - sim.cs) / sim.k
end

local function neutraliser(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function hauteurModele(modele)
	local bas, haut = math.huge, -math.huge
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, s = item.CFrame, item.Size
			local demi = (
				math.abs(cf.RightVector.Y) * s.X
				+ math.abs(cf.UpVector.Y) * s.Y
				+ math.abs(cf.LookVector.Y) * s.Z
			) / 2
			bas = math.min(bas, cf.Position.Y - demi)
			haut = math.max(haut, cf.Position.Y + demi)
		end
	end
	return haut - bas
end

-- Maillages de l'asset chargé : trouve["Articulation__rôle"] = { MeshPart, ... }.
local function collecter(racine, motif)
	local trouve = {}
	for _, item in racine:GetDescendants() do
		if item:IsA("MeshPart") then
			local art, role = string.match(item.Name, motif)
			if art then
				local cle = art .. "__" .. role
				trouve[cle] = trouve[cle] or {}
				table.insert(trouve[cle], item)
			end
		end
	end
	return trouve
end

local function habiller(mesh, couleur, garderTexture)
	mesh:ClearAllChildren()
	if couleur then
		mesh.Color = Color3.new(couleur[1], couleur[2], couleur[3])
		mesh.Material = Enum.Material[couleur[4]] or Enum.Material.Plastic
		mesh.Transparency = couleur[5] or 0
	end
	if not garderTexture then
		mesh.TextureID = ""
	end
end

local function construire(id, rig, squelette, trouve, sim, couleurs, ech, garder)
	local modele = Instance.new("Model")
	modele.Name = id
	modele:SetAttribute("Morphotype", rig.morphotype)
	modele:SetAttribute("Style", rig.style)
	modele:SetAttribute("Allure", rig.allure)
	modele:SetAttribute("Hauteur", rig.hauteur * ech)
	local arts = {}
	local function articulation(nom)
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame = CFrame.new(versJeu(point(rig.pivots[nom])) * ech)
		part.Transparency = 1
		part.CastShadow = false
		part.Anchored = false
		neutraliser(part)
		part.Parent = modele
		arts[nom] = part
		return part
	end
	local racine = articulation("Racine")
	racine.Anchored = true
	modele.PrimaryPart = racine
	for _, os_ in squelette do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.Parent = part
	end
	for art, parRoles in rig.parties do
		for role, _centre in parRoles do
			local source = trouve[art .. "__" .. role][1]
			local mesh = source:Clone()
			mesh.Name = source.Name
			local peau = garder == role
			habiller(mesh, couleurs and couleurs[role], peau)
			if peau then
				mesh.DoubleSided = true
			end
			neutraliser(mesh)
			mesh.Anchored = false
			local cf = source.CFrame
			local function redresser(v)
				return versJeu(appliquerTransposee(sim.r, v))
			end
			mesh.Size = source.Size / sim.k * ech
			-- position d'après le maillage importé (centre de sa boîte), pas d'après `centre` dont la définition peut différer
			mesh.CFrame = CFrame.fromMatrix(
				versJeu(versBlender(sim, cf.Position)) * ech,
				redresser(cf.RightVector),
				redresser(cf.UpVector),
				redresser(-cf.LookVector)
			)
			local soudure = Instance.new("Weld")
			soudure.Name = "Soudure"
			soudure.Part0 = arts[art]
			soudure.Part1 = mesh
			soudure.C0 = arts[art].CFrame:ToObjectSpace(mesh.CFrame)
			soudure.Parent = mesh
			mesh.Parent = modele
		end
	end
	return modele
end

-- Charge un GLB et le monte dans MonsterVisuals sous `def.id`. `def` : { id, rig, squelette, couleurs, assetId,
-- echelle, motif (nom des maillages), peau (rôle qui garde sa texture, facultatif) }. Sert aussi au bestiaire.
function Installateur.monter(def, force)
	local id, rig, squelette, assetId = def.id, def.rig, def.squelette, def.assetId
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	if not visuels then
		visuels = Instance.new("Folder")
		visuels.Name = "MonsterVisuals"
		visuels.Parent = ReplicatedStorage
	end
	if visuels:FindFirstChild(id) then
		if not force then
			return true, "déjà installé"
		end
		visuels[id]:Destroy()
	end
	local ok, asset = pcall(function()
		return InsertService:LoadAsset(assetId)
	end)
	if not ok then
		return false, "chargement de l'asset : " .. tostring(asset)
	end
	local trouve = collecter(asset, def.motif)
	local manquants, doubles, paires = {}, 0, {}
	for art, parRoles in rig.parties do
		for role, centre in parRoles do
			local liste = trouve[art .. "__" .. role]
			if not liste then
				table.insert(manquants, art .. "__" .. role)
			elseif #liste > 1 then
				doubles += 1
			else
				table.insert(paires, { point(centre), liste[1].CFrame.Position })
			end
		end
	end
	if #manquants > 0 or doubles > 0 or #paires < 4 then
		asset:Destroy()
		return false,
			string.format(
				"maillages manquants [%s], doubles %d, paires %d",
				table.concat(manquants, ","),
				doubles,
				#paires
			)
	end
	local sim, erreur = similitude(paires)
	if not sim then
		asset:Destroy()
		return false, erreur
	end
	-- L'importer Roblox convertit 1 m en 1 stud pour un GLB : l'échelle estimée (bruitée par la définition des centres)
	-- est remplacée par 1. Le contrôle de cohérence porte sur la hauteur finale (plus bas), pas sur l'écart des centres.
	local kEstime = sim.k
	sim.k = 1
	if sim.residu > 0.6 * rig.hauteur then
		asset:Destroy()
		return false,
			string.format("pièces déplacées ou déformées (écart %.3f m)", sim.residu)
	end
	local modele = construire(
		id,
		rig,
		squelette,
		trouve,
		sim,
		def.couleurs,
		def.echelle,
		def.peau
	)
	asset:Destroy()
	local h, attendu = hauteurModele(modele), rig.hauteur * def.echelle
	modele.Parent = visuels
	local drapeau = math.abs(h - attendu) > 0.2 * attendu and " [HAUTEUR A VERIFIER]" or ""
	return true,
		string.format(
			"%d maillages, échelle estimée %.3f, écart %.3f, hauteur %.2f studs (attendu %.2f)%s",
			#paires,
			kEstime,
			sim.residu,
			h,
			attendu,
			drapeau
		)
end

function Installateur.installer(id, force)
	local D = ReplicatedStorage.Shared.data.monstres
	local rig = require(D.rigs_fiches)[id]
	local assetId = require(D.rigs_fiches_assets)[id]
	if not rig or not assetId then
		return false, "monstre ou asset inconnu"
	end
	local squelette = require(D.squelettes)[rig.morphotype]
	if not squelette then
		return false, "pas de squelette " .. tostring(rig.morphotype)
	end
	return Installateur.monter({
		id = id,
		rig = rig,
		squelette = squelette,
		couleurs = require(D.rigs_fiches_couleurs)[id],
		assetId = assetId,
		echelle = Installateur.ECHELLE,
		motif = "^Monstre_.-__(%w+)__(%w+)",
	}, force)
end

-- Place, sous le nom de chaque espèce du bestiaire attribuée (rigs_fiches_attribution), une copie du modèle de sa fiche
-- dans ReplicatedStorage.MonsterVisuals : le client y cherche le modèle par identifiant d'espèce, sans autre changement.
-- Un modèle déjà présent sous ce nom est remplacé, sauf un gabarit ModeleV2. Renvoie le nombre d'espèces habillées.
function Installateur.attribuer()
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	if not visuels then
		return 0, "MonsterVisuals absent"
	end
	local n, manquants = 0, {}
	local attribution = require(ReplicatedStorage.Shared.data.monstres.rigs_fiches_attribution)
	-- Une attribution retirée du tableau retire aussi sa copie (marquée « Fiche »), sauf un gabarit ModeleV2.
	for _, gabarit in visuels:GetChildren() do
		if
			gabarit:GetAttribute("Fiche") ~= nil
			and attribution[gabarit.Name] == nil
			and gabarit:GetAttribute("ModeleV2") ~= true
		then
			gabarit:Destroy()
		end
	end
	for espece, fiche in attribution do
		local source = visuels:FindFirstChild(fiche)
		if source then
			local ancien = visuels:FindFirstChild(espece)
			if ancien and ancien:GetAttribute("ModeleV2") == true then
				continue -- le modèle refait par « bestiaire » remplace la fiche : on n'y touche pas
			end
			if ancien then
				ancien:Destroy()
			end
			local copie = source:Clone()
			copie.Name = espece
			copie:SetAttribute("Fiche", fiche)
			copie.Parent = visuels
			n += 1
		else
			table.insert(manquants, fiche)
		end
	end
	return n,
		#manquants > 0 and ("fiches non installées : " .. table.concat(manquants, ",")) or nil
end

function Installateur.installerTout(options)
	options = options or {}
	local ids = {}
	for id in require(ReplicatedStorage.Shared.data.monstres.rigs_fiches) do
		if not options.seulement or table.find(options.seulement, id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local lignes, ok = {}, 0
	for _, id in ids do
		local fait, reussi, message = pcall(Installateur.installer, id, options.force)
		if not fait then
			message = "erreur : " .. tostring(reussi)
			reussi = false
		end
		if reussi then
			ok += 1
		end
		table.insert(
			lignes,
			string.format("%s %s : %s", reussi and "[ok]" or "[--]", id, tostring(message))
		)
	end
	pcall(function()
		game:GetService("ChangeHistoryService"):SetWaypoint("Monstres des fiches installés")
	end)
	table.insert(lignes, 1, string.format("Monstres des fiches : %d / %d installés", ok, #ids))
	return table.concat(lignes, "\n")
end

return Installateur
