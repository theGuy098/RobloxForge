--!strict
-- Mesure les images par seconde sur une fenêtre glissante des 90 dernières images. Le calcul se
-- fait à chaque image sans créer de table : un tableau réutilisé et une somme tenue à jour.
-- Purement local au client, aucune écriture vers le serveur.

local RunService = game:GetService("RunService")

-- 90 images : environ 1,5 s à 60 i/s, 3 s à 30 i/s. Assez pour lisser sans réagir trop tard.
local WINDOW_FRAMES = 90
-- Une image plus longue que cette durée (pause, changement d'onglet, sortie de veille) compte
-- comme une image à 2 i/s, pour qu'un seul gros coup ne fasse pas chuter la moyenne.
local MAX_FRAME_SECONDS = 0.5

local PerfMonitor = {}

local deltas: { number } = table.create(WINDOW_FRAMES, 0)
local head = 0 -- position de la dernière image écrite (1 à WINDOW_FRAMES)
local count = 0 -- nombre d'images dans la fenêtre (monte jusqu'à WINDOW_FRAMES)
local total = 0 -- somme des durées de la fenêtre
local connection: RBXScriptConnection? = nil

-- Recalcule la somme à partir de zéro une fois par tour de fenêtre : les additions et soustractions
-- répétées finiraient par dériver à cause des arrondis flottants.
local function recomputeTotal()
	local sum = 0
	for i = 1, WINDOW_FRAMES do
		sum += deltas[i]
	end
	total = sum
end

local function record(delta: number)
	local seconds = math.min(delta, MAX_FRAME_SECONDS)
	head = head % WINDOW_FRAMES + 1
	if count == WINDOW_FRAMES then
		-- La case écrite est la plus ancienne : on retire sa durée avant de la remplacer.
		total -= deltas[head]
	else
		count += 1
	end
	deltas[head] = seconds
	total += seconds
	if head == WINDOW_FRAMES then
		recomputeTotal()
	end
end

-- Démarre la mesure. Sans effet si elle tourne déjà.
function PerfMonitor.start()
	if connection ~= nil then
		return
	end
	connection = RunService.RenderStepped:Connect(function(delta: number)
		-- Une durée nulle ou invalide ne peut pas donner de FPS : on l'ignore.
		if delta > 0 and delta == delta then
			record(delta)
		end
	end)
end

function PerfMonitor.stop()
	if connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
end

-- Images par seconde moyennes sur la fenêtre, ou nil tant qu'aucune image n'a été mesurée.
function PerfMonitor.fps(): number?
	if count == 0 or total <= 0 then
		return nil
	end
	return count / total
end

return PerfMonitor
