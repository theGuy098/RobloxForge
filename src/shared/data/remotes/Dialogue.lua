--!strict
-- Remotes des conversations avec les PNJ. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`. Les noms et la forme suivent RemoteDefinitions.lua.
--
-- Le client ne fait que demander l'ouverture d'une conversation (DialogueOpen) ou choisir une réponse par
-- son index (DialogueChoose). Le serveur répond par DialogueNode, qui ne contient que le nœud courant et
-- ses réponses accessibles : aucun autre nœud ni condition n'est jamais envoyé au client.

local DialogueTrees = (require :: any)(
	if game ~= nil then script.Parent.Parent.DialogueTrees else "../DialogueTrees"
)
local DialogueTree = (require :: any)(
	if game ~= nil
		then script.Parent.Parent.Parent.logic.DialogueTree
		else "../../logic/DialogueTree"
)

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Identifiants de PNJ ayant un arbre livré : un PNJ sans arbre ne peut pas ouvrir de conversation.
local knownNpcIds: { string } = {}
for npcId in DialogueTrees.trees do
	table.insert(knownNpcIds, npcId)
end

return function(validators: any): { Definition }
	return {
		-- Ouvrir la conversation avec un PNJ (identifiant livré). Le serveur vérifie la distance.
		{
			name = "DialogueOpen",
			kind = "event",
			args = { validators.oneOf(knownNpcIds) },
			rate = { capacity = 4, refill = 1 },
		},
		-- Choisir la réponse d'index donné (0 = sortie de secours). Bornes : 0 à MAX_CHOICES.
		{
			name = "DialogueChoose",
			kind = "event",
			args = { validators.integer(0, DialogueTree.MAX_CHOICES) },
			rate = { capacity = 8, refill = 4 },
		},
		-- Nœud courant (serveur vers client) : { ok, reason?, npcId, speaker, text, options, ended }.
		{
			name = "DialogueNode",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
