-- Installe le héron debout (ReplicatedStorage.MonsterVisuals.faune_heron_debout) et le sac de dos
-- (ReplicatedStorage.ObjetsTenus.sac_dos). ÉCRIT par art/blender/petits_objets/petits_objets.py d'après installer_faune.luau.
-- Avant : envoyer art/export/petits_objets/petits_objets.glb (3D Importer), laisser le modèle dans Workspace ou
-- ServerStorage, ou noter son numéro dans ASSET. Puis lancer ce script en Edit. Relançable.
local ASSET = "" -- à envoyer

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local ESPECES: { [string]: any } = {
	faune_heron_debout = { morpho = "Bipede", dx = 0.0, h = 3.23, p = { Racine = { 0, 0, 0 }, Bassin = { 0, 0.18, 1.66 }, Poitrine = { 0, -0.1, 1.84 }, Cou = { 0, -0.4, 2.02 }, Tete = { 0, -0.5, 3.0 }, HancheG = { 0.17, 0.14, 1.58 }, GenouG = { 0.18, 0.34, 0.84 }, PiedG = { 0.19, 0.12, 0.09 }, HancheD = { -0.17, 0.14, 1.58 }, GenouD = { -0.18, 0.34, 0.84 }, PiedD = { -0.19, 0.12, 0.09 } }, c = { aile = { 100, 116, 140 }, bec = { 236, 178, 62 }, blanc = { 232, 234, 232 }, dos = { 126, 142, 162 }, noir = { 46, 48, 60 }, oeil = { 250, 214, 70 }, patte = { 172, 142, 80 } }, m = { Bassin = { dos = { 0.0, 0.27, 1.74 }, blanc = { 0.0, 0.1, 1.65 }, aile = { 0.0, 0.23, 1.806 }, noir = { -0.002, 0.51, 1.592 } }, Cou = { blanc = { -0.006, -0.508, 2.319 }, noir = { 0.0, -0.619, 2.483 } }, Tete = { blanc = { -0.004, -0.589, 3.09 }, bec = { 0.0, -1.109, 3.03 }, noir = { 0.0, -0.323, 3.091 }, oeil = { 0.0, -0.7, 3.085 } }, HancheG = { blanc = { 0.17, 0.151, 1.444 }, patte = { 0.175, 0.294, 1.024 } }, GenouG = { patte = { 0.174, 0.24, 0.486 } }, PiedG = { patte = { 0.19, 0.025, 0.066 } }, HancheD = { blanc = { -0.17, 0.151, 1.444 }, patte = { -0.185, 0.294, 1.024 } }, GenouD = { patte = { -0.187, 0.24, 0.486 } }, PiedD = { patte = { -0.19, 0.025, 0.066 } } } },
	sac_dos = { morpho = "Objet", dx = 10.0, h = 1.892, p = { Racine = { 0, 0, 0 } }, c = { cuir = { 142, 86, 50 }, fonce = { 94, 58, 36 }, laiton = { 214, 168, 86 }, rouge = { 168, 84, 58 }, toile = { 206, 186, 146 } }, m = { Racine = { cuir = { 0.0, 0.393, 0.044 }, fonce = { 0.0, 0.392, 0.204 }, laiton = { 0.0, 0.407, -0.02 }, rouge = { 0.0, 0.84, 0.83 }, toile = { 0.0, 0.84, 0.83 } } }, matieres = { cuir = "Leather", fonce = "Leather", laiton = "Metal", rouge = "Fabric", toile = "Fabric" } },
}
-- <<< fin des donnees generees

local IMPORT = "_PetitsObjetsImport"
local TOLERANCE = 0.1 -- ecart maximal (studs) entre une piece et sa place attendue

local SQUELETTES: { [string]: { { string } } } = {}

local function chaine(liste, parent, noms)
	for _, nom in noms do
		table.insert(liste, { nom, parent })
		parent = nom
	end
end

do
	local b = {}
	chaine(b, "Racine", { "Bassin", "Poitrine", "Cou", "Tete" })
	for _, cote in { "G", "D" } do
		chaine(b, "Bassin", { "Hanche" .. cote, "Genou" .. cote, "Pied" .. cote })
	end
	SQUELETTES.Bipede = b
	SQUELETTES.Objet = {}
end

local function point(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- Repere de Blender (avant -Y, gauche +X) -> repere du jeu (avant -Z, gauche -X).
local function versJeu(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Z, v.Y)
end

local function appliquer(m: { Vector3 }, v: Vector3): Vector3
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m: { Vector3 }, v: Vector3): Vector3
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m: { Vector3 }): number
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), moindres carres sur des paires { blender, studio }.
local function similitude(paires: { { Vector3 } }): (any, string?)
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
			return nil, "pieces alignees ou confondues"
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
		return nil, "import en miroir (gauche et droite inversees)"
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
	return { r = r, k = k, residu = residu }
end

-- Charge les lots listes dans FauneModelIds (s'il existe) sous ServerStorage._FauneImport.
local function chargerLots(compte: { charges: number, erreurs: { string } }): Instance?
	if ASSET == "" then
		return nil
	end
	local ids = { petits_objets = ASSET }
	local dossier = ServerStorage:FindFirstChild(IMPORT) or Instance.new("Folder")
	dossier.Name = IMPORT
	dossier.Parent = ServerStorage
	for lot, assetId in ids do
		local deja = dossier:FindFirstChild(lot)
		if assetId ~= "" and not deja then
			local numero = tonumber(string.match(assetId, "%d+"))
			local charge, modele = pcall(function()
				return InsertService:LoadAsset(numero :: number)
			end)
			if charge then
				modele.Name = lot
				modele.Parent = dossier
				compte.charges += 1
			else
				table.insert(compte.erreurs, lot .. " : " .. tostring(modele))
			end
		end
	end
	return dossier
end

-- Maillages importes par espece : trouve[id]["Articulation__role"] = { MeshPart, ... }.
local function collecter(): { [string]: { [string]: { MeshPart } } }
	local trouve = {}
	local archive = ServerStorage:FindFirstChild("MonstresAvantRig")
	for _, conteneur in { Workspace, ServerStorage } do
		for _, item in conteneur:GetDescendants() do
			if not item:IsA("MeshPart") or item:FindFirstChild("Soudure") then
				continue -- un maillage deja soude appartient a un modele installe
			end
			if archive and item:IsDescendantOf(archive) then
				continue
			end
			local id, art, role = string.match(item.Name, "^Monstre_(.-)__(%w+)__(%a+)")
			if id and ESPECES[id] then
				trouve[id] = trouve[id] or {}
				local cle = (art :: string) .. "__" .. (role :: string)
				trouve[id][cle] = trouve[id][cle] or {}
				table.insert(trouve[id][cle], item)
			end
		end
	end
	return trouve
end

local function hauteur(modele: Instance): number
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

local function neutraliser(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function construire(id: string, rig: any, trouve: any, sim: any): Model
	local modele = Instance.new("Model")
	modele.Name = id
	local arts = {}
	local function articulation(nom: string): Part
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame =
			CFrame.new(if nom == "Racine" then Vector3.zero else versJeu(point(rig.p[nom])))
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
	for _, os_ in SQUELETTES[rig.morpho] do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.Parent = part
	end
	for art, parRoles in rig.m do
		for role, centre in parRoles do
			local source: MeshPart = trouve[art .. "__" .. role][1]
			local mesh: MeshPart = source:Clone()
			mesh.Name = source.Name
			mesh:ClearAllChildren()
			local rgb = rig.c[role]
			mesh.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
			mesh.Material = if rig.matieres then (Enum.Material :: any)[rig.matieres[role]] else Enum.Material.Plastic
			mesh.Transparency = 0
			mesh.CastShadow = source.Size.Magnitude / sim.k > 0.8 -- pas d'ombre portee pour les petites pieces
			neutraliser(mesh)
			mesh.Anchored = false
			-- rotation importee ramenee dans le repere du jeu : C . R^-1 . rotation
			local cf = source.CFrame
			local function redresser(v)
				return versJeu(appliquerTransposee(sim.r, v))
			end
			mesh.Size = source.Size / sim.k
			mesh.CFrame = CFrame.fromMatrix(
				versJeu(point(centre)),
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

local function ranger(ancien: Instance)
	if ancien:FindFirstChildWhichIsA("Motor6D", true) then
		ancien:Destroy() -- un rig precedent est simplement remplace
		return
	end
	local archive = ServerStorage:FindFirstChild("MonstresAvantRig")
	if not archive then
		archive = Instance.new("Folder")
		archive.Name = "MonstresAvantRig"
		archive.Parent = ServerStorage
	end
	if archive:FindFirstChild(ancien.Name) then
		ancien.Name ..= "_" .. os.time()
	end
	ancien.Parent = archive
end

local function installer(id: string, rig: any, trouve: any, visuels: Instance): (boolean, string)
	if not trouve then
		return false, "aucun maillage importe trouve"
	end
	local manquants, doubles, paires = {}, {}, {}
	for art, parRoles in rig.m do
		for role, centre in parRoles do
			local cle = art .. "__" .. role
			local liste = trouve[cle]
			if not liste then
				table.insert(manquants, cle)
			elseif #liste > 1 then
				table.insert(doubles, cle)
			else
				table.insert(
					paires,
					{ point(centre) + Vector3.new(rig.dx, 0, 0), liste[1].CFrame.Position }
				)
			end
		end
	end
	if #manquants > 0 then
		table.sort(manquants)
		return false, "maillages manquants : " .. table.concat(manquants, ", ")
	end
	if #doubles > 0 then
		return false, string.format("%d maillages en double (GLB importe deux fois ?)", #doubles)
	end
	local sim, erreur = similitude(paires)
	if not sim then
		return false, erreur or "similitude impossible"
	end
	if sim.residu > TOLERANCE then
		return false, string.format("pieces deplacees ou deformees (ecart %.3f stud)", sim.residu)
	end
	local modele = construire(id, rig, trouve, sim)
	if rig.morpho == "Objet" then
		visuels = ReplicatedStorage:FindFirstChild("ObjetsTenus")
		if not visuels then
			visuels = Instance.new("Folder")
			visuels.Name = "ObjetsTenus"
			visuels.Parent = ReplicatedStorage
		end
		modele.WorldPivot = modele.PrimaryPart.CFrame
	end
	local ancien = visuels:FindFirstChild(id)
	if ancien then
		ranger(ancien)
	end
	modele.Parent = visuels
	local h = hauteur(modele)
	return true,
		string.format(
			"%d maillages, echelle d'import %.4f, ecart %.4f, hauteur %.2f (attendue %.2f)",
			#paires,
			sim.k,
			sim.residu,
			h,
			rig.h
		)
end

local compte: { charges: number, erreurs: { string } } = { charges = 0, erreurs = {} }
local dossierImport = chargerLots(compte)
local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
assert(visuels, "ReplicatedStorage.MonsterVisuals introuvable")
local trouves = collecter()
local ids = {}
for id in ESPECES do
	table.insert(ids, id)
end
table.sort(ids)

local lignes, installes = {}, 0
for _, id in ids do
	if trouves[id] then
		local ok, fait, detail = pcall(installer, id, ESPECES[id], trouves[id], visuels)
		if not ok then
			fait, detail = false, "erreur : " .. tostring(fait)
		end
		if fait then
			installes += 1
		end
		table.insert(lignes, string.format("%s %s : %s", fait and "[ok]" or "[--]", id, detail))
	end
end
if dossierImport and installes > 0 and #lignes == installes then
	dossierImport:Destroy()
end
pcall(function()
	ChangeHistoryService:SetWaypoint("Petits objets installes")
end)
table.insert(
	lignes,
	1,
	string.format(
		"Petits objets : %d installes (%d connus, %d lots charges)",
		installes,
		#ids,
		compte.charges
	)
)
for _, e in compte.erreurs do
	table.insert(lignes, "[chargement] " .. e)
end
return table.concat(lignes, "\n")
