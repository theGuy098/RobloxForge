--!strict
-- Vue de l'écran de chargement au démarrage du client. Elle affiche LoadingScreen (titre, astuces,
-- barre) dès que possible, puis le ferme quand le monde est prêt.
--
-- Contrat avec le reste du jeu (attributs du LocalPlayer) :
--   « MondePret » = true        : le monde est prêt, l'écran se ferme.
--   « ChargementProgression »   : nombre de 0 à 1, transmis à LoadingScreen.setProgress.
-- LoadingScreenView.markWorldReady() ferme aussi l'écran, pour un appel direct depuis le code.
--
-- Règle de sécurité : l'écran n'est JAMAIS bloquant. start() rend la main tout de suite, et l'écran
-- se ferme au plus tard après MAX_SECONDS, même si le monde ne signale rien. Une erreur de chargement
-- du module LoadingScreen n'empêche pas le jeu de démarrer.

local Players = game:GetService("Players")

-- Fermeture automatique : garde-fou quand le signal « MondePret » n'arrive jamais.
local MAX_SECONDS = 20
local READY_ATTRIBUTE = "MondePret"
local PROGRESS_ATTRIBUTE = "ChargementProgression"

local LoadingScreenView = {}

local started = false
-- Vrai dès que l'écran doit disparaître, même si LoadingScreen n'est pas encore chargé.
local closed = false
-- Module LoadingScreen une fois chargé ; nil avant.
local screen: any = nil

-- Ferme l'écran. Idempotent : un second appel ne fait rien.
local function close()
	if closed then
		return
	end
	closed = true
	local module = screen
	if module ~= nil then
		pcall(function()
			module.hide()
		end)
	end
end

-- Relaie l'avancement du chargement au module d'écran, ou ignore une valeur absente ou invalide.
local function forwardProgress(player: Player, module: any)
	local value = player:GetAttribute(PROGRESS_ATTRIBUTE)
	if type(value) == "number" then
		pcall(function()
			module.setProgress(value)
		end)
	end
end

-- Chargement et affichage, hors du fil principal : le require peut attendre les dossiers partagés.
local function run()
	local player = Players.LocalPlayer
	if player == nil then
		return
	end

	local ok, module = pcall(function()
		return require(script.Parent.LoadingScreen)
	end)
	if not ok then
		warn("[RobloxForge] écran de chargement indisponible : " .. tostring(module))
		closed = true
		return
	end
	-- Fermé pendant le chargement du module (monde déjà prêt, ou délai dépassé) : rien à afficher.
	if closed then
		return
	end
	screen = module

	local shown, showError = pcall(function()
		module.show()
	end)
	if not shown then
		warn("[RobloxForge] affichage du chargement impossible : " .. tostring(showError))
		closed = true
		return
	end
	-- show() peut attendre l'interface du joueur : si la fermeture est arrivée entre-temps, on masque.
	if closed then
		close()
		return
	end

	forwardProgress(player, module)
	player:GetAttributeChangedSignal(PROGRESS_ATTRIBUTE):Connect(function()
		forwardProgress(player, module)
	end)

	-- Le signal peut déjà être posé ; sinon on attend son changement.
	if player:GetAttribute(READY_ATTRIBUTE) == true then
		close()
		return
	end
	player:GetAttributeChangedSignal(READY_ATTRIBUTE):Connect(function()
		if player:GetAttribute(READY_ATTRIBUTE) == true then
			close()
		end
	end)
end

-- Démarre l'affichage du chargement. Sans effet au second appel.
function LoadingScreenView.start()
	if started then
		return
	end
	started = true
	task.spawn(run)
	-- Garde-fou : quoi qu'il arrive, l'écran ne reste pas plus de MAX_SECONDS.
	task.delay(MAX_SECONDS, close)
end

-- Ferme l'écran parce que le monde est prêt. À appeler une seule fois ou plusieurs fois sans effet.
function LoadingScreenView.markWorldReady()
	close()
end

return LoadingScreenView
