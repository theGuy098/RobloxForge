--!strict
-- Charge au démarrage les GLB de zone des monstres (un Model par zone, voir MonsterModelIds) dans
-- ReplicatedStorage.MonsterModels.<zoneId>. Ne touche jamais à ReplicatedStorage.MonsterVisuals : ces gabarits
-- restent ceux installés à la main par tools/studio/installer_rigs.luau.
-- Ce service ne lève jamais d'erreur : un échec est signalé par warn, et la zone reste sans modèle.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonsterModelLoader = require(Shared.logic.MonsterModelLoader)

local MonsterModelService = {}

-- Chargements simultanés au plus : limite raisonnable pour InsertService, les GLB de zone pèsent ~10 Mo chacun.
local PARALLELE = 3
-- Nombre total de tentatives par zone (la première comprise), espacées de ATTENTE_REESSAI secondes.
local TENTATIVES = 3
local ATTENTE_REESSAI = 2
local PAUSE_SCRUTATION = 0.25

-- Zones dont le modèle est en place (chargé ici, ou déjà présent dans le dossier au démarrage).
local pretes: { [string]: boolean } = {}
local demarre = false

-- Dossier ReplicatedStorage.MonsterModels, créé s'il manque.
local function dossierModeles(): Instance
	local existant = ReplicatedStorage:FindFirstChild(MonsterModelLoader.dossier)
	if existant ~= nil then
		return existant
	end
	local dossier = Instance.new("Folder")
	dossier.Name = MonsterModelLoader.dossier
	dossier.Parent = ReplicatedStorage
	return dossier
end

-- Charge l'asset avec ses nouvelles tentatives. Renvoie le conteneur (à détruire par l'appelant) et son
-- premier Model, ou nil et le motif de l'échec.
local function chargerAvecReessais(assetId: number): (Instance?, Instance?, string)
	local motif = "aucune tentative"
	for tentative = 1, TENTATIVES do
		if tentative > 1 then
			task.wait(ATTENTE_REESSAI)
		end
		local ok, conteneur = pcall(function()
			return InsertService:LoadAsset(assetId)
		end)
		if not ok then
			motif = tostring(conteneur)
		elseif conteneur == nil then
			motif = "réponse vide"
		else
			local modele = (conteneur :: Instance):FindFirstChildWhichIsA("Model")
			if modele ~= nil then
				return conteneur, modele, ""
			end
			(conteneur :: Instance):Destroy()
			motif = "aucun Model dans l'asset"
		end
	end
	return nil, nil, motif
end

-- Noms de tous les descendants du modèle chargé : les monstres peuvent être rangés plus bas que la racine.
local function nomsPresents(modele: Instance): { string }
	local noms: { string } = {}
	for _, item in modele:GetDescendants() do
		table.insert(noms, item.Name)
	end
	return noms
end

-- Charge une zone et la range dans le dossier. Renvoie true si le modèle de la zone est en place.
local function traiter(dossier: Instance, zoneId: string, assetId: number): boolean
	local conteneur, modele, motif = chargerAvecReessais(assetId)
	if conteneur == nil or modele == nil then
		warn(`[MonsterModelService] {zoneId} : chargement impossible ({motif})`)
		return false
	end

	-- Par sécurité, un asset importé ne doit jamais apporter de script : on les retire avant de le rendre visible.
	for _, item in modele:GetDescendants() do
		if item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end

	-- Bilan des monstres attendus qui ne sont pas dans le GLB : la zone reste utilisable, le reste est gardé.
	local presents = nomsPresents(modele)
	local absents: { string } = {}
	local attendus = MonsterModelLoader.expectedNames(zoneId) or ({} :: { string })
	for _, nom in attendus do
		if MonsterModelLoader.findMonsterNode(zoneId, nom, presents) == nil then
			table.insert(absents, nom)
		end
	end
	if #absents > 0 then
		warn(
			`[MonsterModelService] {zoneId} : {#absents} monstre(s) absent(s) du GLB ({table.concat(
				absents,
				", "
			)})`
		)
	end

	modele.Name = zoneId
	modele.Parent = dossier
	conteneur:Destroy()
	return true
end

-- Rend le modèle d'une zone disponible. Sans effet si le service a déjà été lancé.
function MonsterModelService.start()
	if demarre then
		return
	end
	demarre = true

	local dossier = dossierModeles()
	local existants: { [string]: boolean } = {}
	for _, enfant in dossier:GetChildren() do
		existants[enfant.Name] = true
		pretes[enfant.Name] = true
	end

	-- Contrôle de cohérence des données avant tout chargement : chaque anomalie est signalée une fois.
	for _, probleme in MonsterModelLoader.validate().problems do
		warn(`[MonsterModelService] données : {probleme}`)
	end

	local zones = MonsterModelLoader.zones()
	local aCharger: { string } = {}
	for _, zoneId in MonsterModelLoader.plan(zones) do
		if not existants[zoneId] then
			table.insert(aCharger, zoneId)
		end
	end
	local nombre = #aCharger
	local ouvriers = math.min(PARALLELE, nombre)

	task.spawn(function()
		local suivant = 0
		local reussis = 0
		local echecs = 0
		local termines = 0

		local function ouvrier()
			while true do
				suivant += 1
				local zoneId = aCharger[suivant]
				if zoneId == nil then
					break
				end
				local assetId = MonsterModelLoader.assetFor(zoneId)
				local ok, pret = pcall(function(): boolean
					return assetId ~= nil and traiter(dossier, zoneId, assetId)
				end)
				if ok and pret then
					pretes[zoneId] = true
					reussis += 1
				else
					echecs += 1
					if not ok then
						warn(
							`[MonsterModelService] {zoneId} : erreur inattendue ({tostring(pret)})`
						)
					end
				end
			end
			termines += 1
		end

		for _ = 1, ouvriers do
			task.spawn(ouvrier)
		end
		while termines < ouvriers do
			task.wait(PAUSE_SCRUTATION)
		end
		print(
			string.format(
				"[MonsterModelService] %d zones chargées, %d en échec, %d déjà présentes (sur %d)",
				reussis,
				echecs,
				#zones - nombre,
				#zones
			)
		)
	end)
end

-- Vrai une fois le modèle de la zone en place dans ReplicatedStorage.MonsterModels.
function MonsterModelService.isReady(zoneId: string): boolean
	return pretes[zoneId] == true
end

return MonsterModelService
