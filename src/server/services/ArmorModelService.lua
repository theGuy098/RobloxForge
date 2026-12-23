--!strict
-- Charge au démarrage les maillages d'armure uploadés (un asset Model par pièce, voir ArmorModelIds) dans
-- ReplicatedStorage.ArmorVisuals.<id>, là où ArmorBuilder les prend. Le client voit le dossier une fois rempli.
-- Ce service ne lève jamais d'erreur : un échec est signalé par warn, et la pièce garde ses Parts d'origine.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorBuilder = require(Shared.logic.ArmorBuilder)
local ArmorModelLoader = require(Shared.logic.ArmorModelLoader)

local ArmorModelService = {}

-- Chargements simultanés au plus (limite de l'API InsertService).
local PARALLELE = 4
-- Nouvelles tentatives après un échec de chargement, espacées de ATTENTE_REESSAI secondes.
local REESSAIS = 3
local ATTENTE_REESSAI = 2
local PAUSE_SCRUTATION = 0.25

-- Dossier ReplicatedStorage.ArmorVisuals, créé s'il manque.
local function dossierVisuels(): Instance
	local existant = ReplicatedStorage:FindFirstChild(ArmorModelLoader.dossier)
	if existant ~= nil then
		return existant
	end
	local dossier = Instance.new("Folder")
	dossier.Name = ArmorModelLoader.dossier
	dossier.Parent = ReplicatedStorage
	return dossier
end

-- Charge l'asset avec ses nouvelles tentatives. Renvoie le conteneur (à détruire par l'appelant) et son
-- premier Model, ou nil et le motif de l'échec.
local function chargerAvecReessais(assetId: number): (Instance?, Instance?, string)
	local motif = "aucune tentative"
	for tentative = 0, REESSAIS do
		if tentative > 0 then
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

-- Charge une pièce et la range dans le dossier. Renvoie true si le patron est en place.
local function traiter(dossier: Instance, id: string, assetId: number): boolean
	local conteneur, modele, motif = chargerAvecReessais(assetId)
	if conteneur == nil or modele == nil then
		warn(`[ArmorModelService] {id} : chargement impossible ({motif})`)
		return false
	end
	-- L'import GLB range chaque maillage dans un sous-modèle « <nom>_Node » : on remonte les MeshPart au premier
	-- niveau du modèle (leur position dans le monde ne change pas), puis on retire les coquilles vides.
	for _, descendant in modele:GetDescendants() do
		if descendant:IsA("MeshPart") and descendant.Parent ~= modele then
			descendant.Parent = modele
		end
	end
	for _, enfant in modele:GetChildren() do
		if not enfant:IsA("BasePart") then
			enfant:Destroy()
		end
	end
	local noms: { string } = {}
	for _, enfant in modele:GetChildren() do
		table.insert(noms, enfant.Name)
	end
	if not ArmorModelLoader.isValidTemplate(noms, id) then
		conteneur:Destroy()
		warn(
			`[ArmorModelService] {id} : aucun MeshPart « {id}__<Os>__<rôle> », Parts d'origine gardées`
		)
		return false
	end
	modele.Name = id
	-- Les GLB arrivent gris : couleurs et matières du thème de la pièce (même palette que les armures en Parts).
	ArmorBuilder.recolor(modele, id)
	modele.Parent = dossier
	conteneur:Destroy()
	return true
end

function ArmorModelService.start()
	local dossier = dossierVisuels()
	local existants: { [string]: boolean } = {}
	for _, enfant in dossier:GetChildren() do
		existants[enfant.Name] = true
	end
	local ids = ArmorModelLoader.ids()
	local aCharger = ArmorModelLoader.plan(existants, ids)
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
				local id = aCharger[suivant]
				if id == nil then
					break
				end
				local assetId = ArmorModelLoader.assetId(id)
				local ok, pret = pcall(function(): boolean
					return assetId ~= nil and traiter(dossier, id, assetId)
				end)
				if ok and pret then
					reussis += 1
				else
					echecs += 1
					if not ok then
						warn(`[ArmorModelService] {id} : erreur inattendue ({tostring(pret)})`)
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
				"[ArmorModelService] %d chargés, %d en échec, %d déjà présents (sur %d)",
				reussis,
				echecs,
				#ids - nombre,
				#ids
			)
		)
	end)
end

return ArmorModelService
