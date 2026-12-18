--!strict
-- Préchargement des assets par lots (côté client).
--
-- La planification (priorités, lots de 25, replis) est dans shared/logic/AssetPreload. Ce contrôleur
-- demande à ContentProvider de charger chaque lot, dans l'ordre de priorité, sans jamais bloquer le
-- démarrage : tout tourne dans une tâche séparée.
--
-- Budget : BUDGET_SECONDS au total. Au-delà, les lots restants sont abandonnés et le jeu continue. Roblox
-- ne permet pas d'interrompre un PreloadAsync déjà lancé : le lot en cours finit en arrière-plan, et son
-- instance temporaire est alors laissée au ramasse-miettes.
--
-- Sans manifeste, start() ne fait rien. Le drapeau `preload` de ServerConfig.features reste à false tant
-- que la liste d'assets n'est pas branchée.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetPreload = require(Shared.logic.AssetPreload)
local SfxCustom = require(Shared.data.SfxCustom)

local PreloadController = {}

-- Temps total accordé au préchargement, en secondes. Au-delà, le jeu n'attend plus rien.
PreloadController.BUDGET_SECONDS = 10
-- Période de vérification pendant qu'un lot charge, en secondes.
local POLL = 0.1

local running = false
local cancelled = false
local lastProgress = 1

-- Instance temporaire qui porte l'identifiant, selon la famille. Une famille inconnue n'a pas d'instance.
local function instanceFor(kind: string, url: string): Instance?
	if kind == "sfx" or kind == "musique" or kind == "voix" or kind == "combat" then
		local sound = Instance.new("Sound")
		sound.SoundId = url
		return sound
	elseif kind == "ui" or kind == "texture" then
		local image = Instance.new("ImageLabel")
		image.Image = url
		return image
	elseif kind == "modele" or kind == "arme" then
		local mesh = Instance.new("MeshPart")
		mesh.MeshId = url
		return mesh
	end
	return nil
end

-- Identifiant de repli quand le résolveur n'en propose pas : un « rbxassetid:// » tel quel, ou le son
-- généré dans SfxCustom. Les autres identifiants restent sans URL et sont comptés comme échoués.
local function defaultResolve(id: string): string?
	if string.sub(id, 1, 13) == "rbxassetid://" then
		return id
	end
	local sound = SfxCustom.sounds[id]
	return if sound then sound.asset else nil
end

-- Charge les assets du manifeste par lots, dans l'ordre de priorité. Renvoie l'avancement de 0 à 1.
-- `context` décrit la zone et les armes équipées ; `resolve` donne l'URL d'un identifiant, ou nil.
function PreloadController.run(
	manifest: { any },
	context: { zone: string?, equipped: { [string]: boolean } },
	resolve: ((string) -> string?)?
): number
	local resolver: (string) -> string? = if resolve then resolve else defaultResolve
	local kindOf: { [string]: string } = {}
	for _, raw in manifest do
		if type(raw) == "table" and type(raw.id) == "string" and type(raw.kind) == "string" then
			kindOf[raw.id] = raw.kind
		end
	end

	local batches = AssetPreload.plan(manifest, context)
	local total = 0
	for _, batch in batches do
		total += #batch.ids
	end
	local progress = { total = total, loaded = 0, failed = 0 }

	-- Temps réellement écoulé, cumulé à partir de ce que task.wait renvoie : il suit le temps réel même
	-- quand le jeu ralentit, contrairement à un compteur de tours de boucle.
	local spent = 0
	for _, batch in batches do
		if cancelled or spent >= PreloadController.BUDGET_SECONDS then
			break
		end

		local instances: { Instance } = {}
		for _, id in batch.ids do
			local url = resolver(id)
			local instance = if url then instanceFor(kindOf[id] or "", url) else nil
			if instance then
				table.insert(instances, instance)
			end
		end

		local finished = false
		local succeeded = false
		if #instances > 0 then
			task.spawn(function()
				succeeded = pcall(function()
					ContentProvider:PreloadAsync(instances)
				end)
				finished = true
			end)
			while not finished and not cancelled and spent < PreloadController.BUDGET_SECONDS do
				spent += task.wait(POLL)
			end
		else
			finished = true
			succeeded = true
		end

		if finished then
			if succeeded then
				progress.loaded += #instances
			end
			for _, instance in instances do
				instance:Destroy()
			end
		end
	end

	-- Ce qui n'a pas été chargé (abandonné, sans URL ou hors budget) compte comme traité, comme dans AssetPreload.
	progress.failed = total - progress.loaded
	return AssetPreload.progress(progress)
end

-- Lance le préchargement en tâche séparée. Sans manifeste, rien ne se passe.
function PreloadController.start(
	manifest: { any }?,
	context: { zone: string?, equipped: { [string]: boolean } }?,
	resolve: ((string) -> string?)?
)
	if manifest == nil or running then
		return
	end
	running = true
	cancelled = false
	task.spawn(function()
		local ok, result = pcall(
			PreloadController.run,
			manifest,
			context or { zone = nil, equipped = {} },
			resolve
		)
		running = false
		if ok then
			lastProgress = result
		else
			warn("[PreloadController] préchargement interrompu : " .. tostring(result))
		end
	end)
end

-- Arrête le préchargement à la prochaine vérification : les lots pas encore envoyés ne partent pas.
function PreloadController.cancel()
	cancelled = true
end

-- Avancement du dernier préchargement, de 0 à 1 (1 tant que rien n'a été demandé).
function PreloadController.progress(): number
	return lastProgress
end

return PreloadController
