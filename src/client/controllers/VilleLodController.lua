--!strict
-- Échange les villes entre version proche et version lointaine, selon la distance à la caméra (drapeau
-- `villesLointaines` : sans lui rien n'appelle `start`).
--
-- Villes posées (Workspace.Carte) : tout Model qui a un « Visuel ». Ses versions lointaines sont des modèles rangés dans
-- ReplicatedStorage.ModelesLointains.lod1 et lod2, au même nom et au même repère que le modèle proche. Loin, une copie
-- locale est montrée et les visuels proches sont rendus transparents ; les collisions, portes et points ne changent
-- pas. Modèle lointain absent : le proche reste. Choix du niveau et travail par image : shared/logic/VillesLod.
--
-- Anciens îlots (étiquette VilleIlot) :
-- Les îlots (étiquette VilleIlot) viennent de tools/monde_gen/30_villes.luau : modèles Proche, Vitres et Loin.
-- Rien n'est détruit ni reparenté : l'éclairage de nuit garde ses vitres, les collisions restent en place.
-- Compatible avec le streaming : une pièce qui revient est réglée au passage suivant.
-- Budget mesuré hors ligne : docs/urbanisme.md.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VillesLod = require(ReplicatedStorage:WaitForChild("Shared").logic.VillesLod)
local QualityController = require(script.Parent.QualitySafe)

local BIBLIOTHEQUE = "ModelesLointains"
local VITRE = "Glow" -- fenêtres éclairées : gardées si la version lointaine n'en a pas

local TAG = "VilleIlot"
local NEAR = 180 -- studs : distance des îlots complets en qualité haute
local NEAR_MIN = 110 -- studs : jamais moins, même en qualité très basse
local MARGIN = 20 -- studs d'hystérésis, contre le clignotement à la limite
local REACH = 55 -- studs : demi-côté maximal d'un îlot (VillePlan.ILOT_MAX / 2)
local PERIOD = 0.25 -- secondes entre deux passages
local SWAPS_PER_STEP = 4 -- îlots échangés au plus par passage, pour étaler le coût

type State = { near: boolean, count: number }

local VilleLodController = {}

local states: { [Instance]: State } = {}
local connections: { RBXScriptConnection } = {}

type Fiche = {
	x: number,
	z: number,
	rayon: number,
	niveau: number,
	dispo1: boolean,
	dispo2: boolean,
	base: Instance,
	visuel: Model,
	nom: string,
	copie: Model?,
	garde: string?, -- nom des pièces proches laissées visibles
}

local fiches: { Fiche } = {}
local parVisuel: { [Instance]: Fiche } = {}
local parBase: { [Instance]: Fiche } = {}
local curseur = 0
local dossier: Folder? = nil

local function source(niveau: number, nom: string): Model?
	local bibliotheque = ReplicatedStorage:FindFirstChild(BIBLIOTHEQUE)
	local rang = bibliotheque and bibliotheque:FindFirstChild("lod" .. niveau)
	local modele = rang and rang:FindFirstChild(nom)
	return if modele ~= nil and modele:IsA("Model") then modele else nil
end

-- Le Visuel du bâtiment et ceux de ses intérieurs.
local function visuels(fiche: Fiche): { Instance }
	local liste: { Instance } = { fiche.visuel }
	for _, enfant in fiche.base:GetChildren() do
		local dedans = enfant:FindFirstChild("Visuel")
		if dedans ~= nil then
			table.insert(liste, dedans)
		end
	end
	return liste
end

local function cacher(piece: Instance, fiche: Fiche)
	if piece:IsA("BasePart") then
		local cache = fiche.niveau > 0 and piece.Name ~= fiche.garde
		piece.LocalTransparencyModifier = if cache then 1 else 0
	end
end

local function cacherProche(fiche: Fiche)
	for _, groupe in visuels(fiche) do
		for _, piece in groupe:GetDescendants() do
			cacher(piece, fiche)
		end
	end
end

-- Copie purement visuelle : on ne s'y cogne pas, aucun rayon ne la touche. Reprend les teintes de la maison posée.
local function copier(modele: Model, fiche: Fiche): Model
	local copie = modele:Clone()
	for _, piece in copie:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
			local proche = fiche.visuel:FindFirstChild(piece.Name)
			if proche ~= nil and proche:IsA("BasePart") then
				-- La matière aussi : de jour, les vitres posées ne sont plus en Neon.
				piece.Color, piece.Material = proche.Color, proche.Material
			end
		end
	end
	copie:PivotTo(fiche.visuel:GetPivot())
	return copie
end

local function montrer(fiche: Fiche, niveau: number)
	local copie: Model? = nil
	if niveau > 0 then
		local modele = source(niveau, fiche.nom)
		if modele == nil then
			return
		end
		local neuve = copier(modele, fiche)
		neuve.Parent = dossier
		copie = neuve
	end
	if fiche.copie ~= nil then
		fiche.copie:Destroy()
	end
	fiche.copie, fiche.niveau = copie, niveau
	fiche.garde = if copie ~= nil and copie:FindFirstChild(VITRE, true) == nil then VITRE else nil
	cacherProche(fiche)
end

local function inscrire(visuel: Instance)
	if visuel.Name ~= "Visuel" or not visuel:IsA("Model") or parVisuel[visuel] ~= nil then
		return
	end
	local base = visuel.Parent
	if base == nil then
		return
	end
	local nom = VillesLod.nomModele(base.Name, base:GetAttribute("Modele"))
	local dispo1, dispo2 = source(1, nom) ~= nil, source(2, nom) ~= nil
	if not dispo1 and not dispo2 then
		return -- pas de version lointaine : le proche reste, rien à suivre
	end
	local ou = visuel:GetPivot().Position
	local fiche: Fiche = {
		base = base,
		visuel = visuel,
		nom = nom,
		x = ou.X,
		z = ou.Z,
		rayon = 0,
		niveau = 0,
		dispo1 = dispo1,
		dispo2 = dispo2,
		copie = nil,
		garde = nil,
	}
	parVisuel[visuel], parBase[base] = fiche, fiche
	table.insert(fiches, fiche)
end

local function oublier(visuel: Instance)
	local fiche = parVisuel[visuel]
	if fiche == nil then
		return
	end
	parVisuel[visuel], parBase[fiche.base] = nil, nil
	if fiche.copie ~= nil then
		fiche.copie:Destroy()
		fiche.copie, fiche.niveau = nil, 0
		cacherProche(fiche)
	end
	local i = table.find(fiches, fiche)
	if i ~= nil then
		fiches[i] = fiches[#fiches]
		table.remove(fiches)
	end
end

-- Une pièce arrivée par le streaming sous un modèle déjà lointain (ou sous son intérieur) est cachée à son tour.
local function arrivee(instance: Instance)
	inscrire(instance)
	local visuel = instance.Parent
	if not instance:IsA("BasePart") or visuel == nil or visuel.Name ~= "Visuel" then
		return
	end
	local base = visuel.Parent
	if base == nil then
		return
	end
	local propre = parBase[base]
	if propre ~= nil then
		propre.rayon = 0 -- à remesurer
	end
	local dessus = base.Parent
	local fiche = propre or (if dessus ~= nil then parBase[dessus] else nil)
	if fiche ~= nil and fiche.niveau > 0 then
		cacher(instance, fiche)
	end
end

local function echelle(): number
	local controller = QualityController :: any
	if type(controller.preset) == "function" then
		return controller.preset().viewDistanceScale or 1
	end
	return 1
end

local function passagePoses()
	local camera = Workspace.CurrentCamera
	if camera == nil or #fiches == 0 then
		return
	end
	local oeil = camera.CFrame.Position
	local changements
	changements, curseur = VillesLod.passage(fiches :: any, curseur, oeil.X, oeil.Z, echelle())
	for _, changement in changements do
		local fiche = fiches[changement.indice]
		montrer(fiche, changement.niveau)
	end
	-- Taille mesurée à la demande, une seule par image.
	local fiche = fiches[curseur]
	if fiche ~= nil and fiche.rayon == 0 then
		local taille = fiche.visuel:GetExtentsSize()
		fiche.rayon = math.max(taille.X, taille.Z) / 2
	end
end

-- Suit Workspace.Carte : ce qui y est déjà, par petits paquets, puis ce qui arrive ou repart.
local function suivreCarte()
	local carte = Workspace:WaitForChild("Carte", 60)
	if carte == nil or dossier == nil then
		return
	end
	table.insert(connections, carte.DescendantAdded:Connect(arrivee))
	table.insert(connections, carte.DescendantRemoving:Connect(oublier))
	for i, instance in carte:GetDescendants() do
		inscrire(instance)
		if i % 500 == 0 then
			task.wait()
			if #connections == 0 then
				return -- arrêté entre-temps
			end
		end
	end
end

-- Les vitres et les murs gardent leur propre transparence : LocalTransparencyModifier s'y ajoute.
local function apply(block: Instance, near: boolean): number
	local count = 0
	for _, name in { "Proche", "Vitres", "Loin" } do
		local group = block:FindFirstChild(name)
		if group == nil then
			continue
		end
		for _, part in group:GetChildren() do
			if part:IsA("BasePart") then
				count += 1
				if name == "Loin" then
					part.Transparency = if near then 1 else 0
				else
					part.LocalTransparencyModifier = if near then 0 else 1
				end
			end
		end
	end
	return count
end

local function pieces(block: Instance): number
	local count = 0
	for _, name in { "Proche", "Vitres", "Loin" } do
		local group = block:FindFirstChild(name)
		count += if group ~= nil then #group:GetChildren() else 0
	end
	return count
end

local function nearDistance(): number
	local scale = 1
	local controller = QualityController :: any
	-- QualitySafe rend des valeurs neutres, sans `preset`, si le contrôleur de qualité a échoué.
	if type(controller.preset) == "function" then
		scale = controller.preset().viewDistanceScale or 1
	end
	return math.max(NEAR * scale, NEAR_MIN)
end

local function step()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local limit = nearDistance() + REACH
	local swaps = 0
	for _, block in CollectionService:GetTagged(TAG) do
		-- Sans version lointaine (îlot confié à SLIM), il n'y a rien à échanger.
		if block:FindFirstChild("Loin") == nil then
			continue
		end
		local x, z = block:GetAttribute("CentreX"), block:GetAttribute("CentreZ")
		if type(x) ~= "number" or type(z) ~= "number" then
			continue
		end
		local distance = math.sqrt((x - eye.X) ^ 2 + (z - eye.Z) ^ 2)
		local state = states[block]
		local near = if state ~= nil and state.near
			then distance < limit + MARGIN
			else distance < limit
		if state == nil or state.near ~= near or state.count ~= pieces(block) then
			states[block] = { near = near, count = apply(block, near) }
			swaps += 1
			if swaps >= SWAPS_PER_STEP then
				return
			end
		end
	end
end

function VilleLodController.start()
	if #connections > 0 then
		return
	end
	local d = Instance.new("Folder")
	d.Name = "VillesLointaines"
	d.Parent = Workspace
	dossier = d
	local elapsed = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			passagePoses()
			elapsed += dt
			if elapsed >= PERIOD then
				elapsed = 0
				step()
			end
		end)
	)
	table.insert(
		connections,
		CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(block: Instance)
			states[block] = nil
		end)
	)
	task.spawn(suivreCarte)
end

-- Arrête l'échange et remet partout la version proche.
function VilleLodController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for block in states do
		apply(block, true)
	end
	table.clear(states)
	for _, fiche in fiches do
		if fiche.copie ~= nil then
			fiche.copie, fiche.niveau = nil, 0
			cacherProche(fiche)
		end
	end
	table.clear(fiches)
	table.clear(parVisuel)
	table.clear(parBase)
	curseur = 0
	if dossier ~= nil then
		dossier:Destroy()
		dossier = nil
	end
end

return VilleLodController
