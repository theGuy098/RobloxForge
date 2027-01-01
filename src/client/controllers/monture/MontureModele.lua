--!strict
-- Construit la monture affichée : le gabarit ReplicatedStorage.MountVisuals.<id> s'il est installé
-- (un Model avec la pièce « Racine » et des Motor6D nommés comme les articulations), sinon une monture
-- simple de remplacement faite de blocs, sur le même squelette : elle s'anime pareil. Purement visuel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Allures = require(Shared.logic.montures.Allures)
local Rigs = require(Shared.data.montures.RigsMontures)

export type Monture = {
	modele: Model,
	racine: BasePart,
	moteurs: { [string]: Motor6D },
	echelle: number,
	hauteur: number, -- studs, échelle comprise
	assise: Vector3, -- dessus de la selle au repos, repère de la monture
	selle: BasePart?, -- pièce de l'articulation Colonne : elle porte la selle
	selleRepos: CFrame, -- selle dans le repère de cette pièce
	parties: { BasePart },
	renes: { BasePart }, -- gauche puis droite, du mors à la main
	mors: { CFrame }, -- anneaux du mors dans le repère de la pièce de la tête
}

local MontureModele = {}

local ROBES: { [string]: Color3 } = {
	mule_de_bat = Color3.fromRGB(112, 88, 70),
	jument_des_plaines = Color3.fromRGB(150, 92, 52),
	cerf_des_sylves = Color3.fromRGB(128, 104, 72),
	etalon_de_mareval = Color3.fromRGB(58, 52, 50),
	chameau_des_dunes = Color3.fromRGB(186, 152, 100),
	loup_des_futaies = Color3.fromRGB(120, 122, 128),
	bete_des_neiges = Color3.fromRGB(222, 228, 232),
	lezard_de_brasillon = Color3.fromRGB(150, 62, 38),
	buffle_des_tourbieres = Color3.fromRGB(62, 54, 46),
}
local CUIR = Color3.fromRGB(84, 46, 30)
local SABOT = Color3.fromRGB(40, 32, 28)

local function neutre(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
end

local function vecteur(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function remplacement(id: string): (Model, { [string]: BasePart })
	local rig, echelle = Allures.rigDe(id)
	local modele = Instance.new("Model")
	modele.Name = id
	local arts: { [string]: BasePart } = {}
	local repos: { [string]: Vector3 } = {}
	for _, a in rig.articulations do
		local part = Instance.new("Part")
		part.Name = a.nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.Transparency = 1
		part.CastShadow = false
		neutre(part)
		local parent = a.parent
		repos[a.nom] = (if parent then repos[parent] else Vector3.zero) + vecteur(a.c0) * echelle
		part.CFrame = CFrame.new(repos[a.nom])
		part.Parent = modele
		arts[a.nom] = part
		if parent then
			local moteur = Instance.new("Motor6D")
			moteur.Name = a.nom
			moteur.Part0 = arts[parent]
			moteur.Part1 = part
			moteur.C0 = CFrame.new(vecteur(a.c0) * echelle)
			moteur.Parent = part
		end
	end
	local function bloc(art: string, centre: Vector3, taille: Vector3, couleur: Color3)
		local part = Instance.new("Part")
		part.Name = "Bloc"
		part.Size = taille
		part.Color = couleur
		part.Material = Enum.Material.SmoothPlastic
		neutre(part)
		part.CFrame = CFrame.new(centre)
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = arts[art]
		soudure.Part1 = part
		soudure.Parent = part
		part.Parent = modele
	end
	local robe = ROBES[id] or ROBES.jument_des_plaines
	for _, b in rig.boites do
		local taille = vecteur(b.taille) * echelle
		-- La tête du modèle englobe oreilles ou bois : un bloc plus étroit.
		local etroite =
			Vector3.new(math.min(taille.X, 1.3 * echelle), taille.Y * 0.8, taille.Z * 0.85)
		local couleur = if string.find(b.art, "^Patte") then SABOT else robe
		bloc(
			b.art,
			vecteur(b.centre) * echelle,
			if b.art == "Tete" then etroite else taille * 0.9,
			couleur
		)
	end
	bloc(
		"Colonne",
		vecteur(rig.assise) * echelle - Vector3.new(0, 0.2, 0),
		Vector3.new(1.4, 0.4, 1.7) * echelle,
		CUIR
	)
	local racine = arts.Racine
	racine.Anchored = true
	modele.PrimaryPart = racine
	return modele, arts
end

local function gabarit(id: string): Model?
	local dossier = ReplicatedStorage:FindFirstChild("MountVisuals")
	local modele = dossier and dossier:FindFirstChild(id)
	if modele ~= nil and modele:IsA("Model") and modele:FindFirstChild("Racine") ~= nil then
		return modele:Clone()
	end
	return nil
end

function MontureModele.creer(id: string, parent: Instance): Monture
	local modele: Model
	local echelle = 1
	local rig: Rigs.Rig, echelleRig = Allures.rigDe(id)
	local copie = gabarit(id)
	if copie ~= nil and Rigs[id] ~= nil then
		modele = copie
	else
		if copie ~= nil then
			copie:Destroy()
		end
		modele = (remplacement(id))
		echelle = echelleRig
	end
	local racine = modele:FindFirstChild("Racine") :: BasePart
	racine.Anchored = true
	modele.PrimaryPart = racine
	local moteurs: { [string]: Motor6D } = {}
	local parties: { BasePart } = {}
	for _, item in modele:GetDescendants() do
		if item:IsA("Motor6D") then
			moteurs[item.Name] = item
		elseif item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			if item.Transparency < 1 then
				table.insert(parties, item)
			end
		end
	end
	local assise = vecteur(rig.assise) * echelle
	local colonne = moteurs.Colonne
	local selle = colonne and colonne.Part1
	local selleRepos = CFrame.identity
	if selle ~= nil then
		selleRepos = selle.CFrame:ToObjectSpace(racine.CFrame * CFrame.new(assise))
	end
	-- Rênes : deux lanières replacées à chaque image. Anneaux du mors relevés au repos.
	local renes: { BasePart } = {}
	local mors: { CFrame } = {}
	local tete = moteurs.Tete and moteurs.Tete.Part1
	if tete ~= nil then
		local _, _, anneau = Allures.harnais(id)
		for _, s in { -1, 1 } do
			local lieu = racine.CFrame * CFrame.new(anneau[1] * s, anneau[2], anneau[3])
			table.insert(mors, tete.CFrame:ToObjectSpace(lieu))
			local rene = Instance.new("Part")
			rene.Name = "Rene"
			rene.Color = CUIR
			rene.Material = Enum.Material.SmoothPlastic
			rene.Size = Vector3.new(0.09, 0.09, 1)
			neutre(rene)
			rene.Anchored = true
			rene.CastShadow = false
			rene.CFrame = lieu
			rene.Parent = modele
			table.insert(renes, rene)
			table.insert(parties, rene)
		end
	end
	modele.Parent = parent
	return {
		modele = modele,
		racine = racine,
		moteurs = moteurs,
		echelle = echelle,
		hauteur = rig.hauteur * echelle,
		assise = assise,
		selle = selle,
		selleRepos = selleRepos,
		parties = parties,
		renes = renes,
		mors = mors,
	}
end

return MontureModele
