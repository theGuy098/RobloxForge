--!nocheck
-- Installe les monstres du bestiaire d'Atelier (art/export/bestiaire) dans ReplicatedStorage.MonsterVisuals, puis
-- habille chaque ancienne espèce dont le nouveau modèle est prêt. Les données viennent de
-- `lune run tools/lune/inscrire_bestiaire` : rien à écrire à la main.
-- À lancer en mode Edit (barre de commande ou MCP execute_luau) :
--   return require(game.ReplicatedStorage.Shared.logic.monstres.InstallateurBestiaire).installerTout()
-- Rien n'est détruit : un ancien gabarit d'espèce part dans ServerStorage.MonsterVisualsAnciens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Base = require(script.Parent.InstallateurRigsFiches)

local Installateur = {}

-- Ces modèles sont déjà en studs.
local ECHELLE = 1
local MOTIF = "^Monstre_.-__(%w+)__([%w_]+)"

local function donnees()
	return ReplicatedStorage.Shared.data.monstres
end

-- Rigs et couleurs, découpés en plusieurs modules (limite de taille d'un script Roblox).
local function reunir(prefixe)
	local tout = {}
	for _, module in donnees():GetChildren() do
		if string.match(module.Name, "^" .. prefixe .. "_%d+$") then
			for id, valeur in require(module) do
				tout[id] = valeur
			end
		end
	end
	return tout
end

local function visuels()
	local dossier = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	if not dossier then
		dossier = Instance.new("Folder")
		dossier.Name = "MonsterVisuals"
		dossier.Parent = ReplicatedStorage
	end
	return dossier
end

local function ranger(gabarit)
	local anciens = ServerStorage:FindFirstChild("MonsterVisualsAnciens")
	if not anciens then
		anciens = Instance.new("Folder")
		anciens.Name = "MonsterVisualsAnciens"
		anciens.Parent = ServerStorage
	end
	gabarit.Parent = anciens
end

-- Copie chaque modèle prêt sous le nom des espèces qu'il remplace. Renvoie le nombre d'espèces habillées.
function Installateur.attribuer()
	local remplacements = require(donnees().remplacements)
	local dossier = visuels()
	local n = 0
	for espece, modele in remplacements.modeles do
		local source = dossier:FindFirstChild(modele)
		if remplacements.prets[modele] and source then
			local ancien = dossier:FindFirstChild(espece)
			if ancien and ancien:GetAttribute("Bestiaire") ~= modele then
				ranger(ancien)
				ancien = nil
			end
			if not ancien then
				local copie = source:Clone()
				copie.Name = espece
				copie.Parent = dossier
			end
			n += 1
		end
	end
	return n
end

function Installateur.installerTout(options)
	options = options or {}
	local rigs, couleurs = reunir("bestiaire_rigs"), reunir("bestiaire_couleurs")
	local assets = require(donnees().bestiaire_assets)
	local ids = {}
	for id in assets do
		if not options.seulement or table.find(options.seulement, id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local lignes, ok = {}, 0
	for _, id in ids do
		local rig = rigs[id]
		local fait, reussi, message = false, false, "rig absent : relancer inscrire_bestiaire"
		if rig then
			fait, reussi, message = pcall(Base.monter, {
				id = id,
				rig = rig,
				squelette = rig.squelette,
				couleurs = couleurs[id],
				assetId = assets[id],
				echelle = ECHELLE,
				motif = MOTIF,
				peau = "peau",
			}, options.force)
			if not fait then
				message, reussi = "erreur : " .. tostring(reussi), false
			end
		end
		if reussi then
			local modele = visuels()[id]
			modele:SetAttribute("Bestiaire", id)
			-- Pris tel quel par le client : ni restyle ni teinte de variante.
			modele:SetAttribute("ModeleV2", true)
			ok += 1
		end
		table.insert(
			lignes,
			string.format("%s %s : %s", reussi and "[ok]" or "[--]", id, tostring(message))
		)
	end
	table.insert(
		lignes,
		1,
		string.format(
			"Bestiaire : %d / %d installés, %d espèces habillées",
			ok,
			#ids,
			Installateur.attribuer()
		)
	)
	return table.concat(lignes, "\n")
end

return Installateur
