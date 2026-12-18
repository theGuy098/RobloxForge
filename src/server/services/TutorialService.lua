--!strict
-- Tutoriel côté serveur : garde en mémoire la machine TutorialPlan de chaque joueur et la recopie dans le
-- profil (`data.tutorial`). La machine doit rester la même instance pendant la session : ses délais
-- d'indice et de « passer » sont mesurés depuis sa création, et les recréer à chaque événement
-- remettrait ces délais à zéro.
--
-- Ce service ne décide d'aucune récompense et n'écoute aucun remote : l'entrée unique des événements est
-- QuestService.notify, qui met à jour le tutoriel et la quête principale en une seule écriture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TutorialPlan = require(Shared.logic.TutorialPlan)
local TutorialData = require(Shared.data.TutorialData)
local DataService = require(script.Parent.Parent.persistence.DataService)

local TutorialService = {}

-- Une machine par joueur présent sur ce serveur. Effacée à la déconnexion (TutorialService.forget).
local plans: { [Player]: any } = {}

-- Machine d'état du joueur, créée à partir de sa sauvegarde la première fois qu'on en a besoin.
function TutorialService.planOf(player: Player, data: DataService.PlayerData): any
	local plan = plans[player]
	if plan == nil then
		-- os.clock suit le temps écoulé sur ce serveur : suffisant pour des délais de quelques minutes.
		plan = TutorialPlan.new(TutorialData, data.tutorial, os.clock)
		plans[player] = plan
	end
	return plan
end

-- Machine déjà en mémoire, sans en créer une : nil si le joueur n'a encore rien déclenché.
function TutorialService.peek(player: Player): any?
	return plans[player]
end

-- Recopie l'état de la machine dans le profil. Un seul endroit écrit `data.tutorial`.
function TutorialService.commit(data: DataService.PlayerData, plan: any)
	data.tutorial = plan:serialize()
end

function TutorialService.forget(player: Player)
	plans[player] = nil
end

return TutorialService
