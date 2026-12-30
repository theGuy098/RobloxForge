--!strict
-- Les tables des noms anglais (lourdes) : ce module n'est chargé que par les profils au drapeau `nomsAnglais`.
-- Il se branche sur noms/Noms, le point d'entrée léger que les pages appellent. Une table par famille
-- (noms/Noms*.lua), clé = le texte français exact ; les grosses familles générées sont composées par morceaux.

local Noms = require("./Noms")
local Matieres = require("./NomsMatieres")
local Armures = require("./NomsArmures")
local Gens = require("./NomsGens")

local Tables = {}

local FAMILLES: { { [string]: string } } = {
	require("./NomsArmes"),
	require("./NomsMonstres"),
	require("./NomsCombat"),
	require("./NomsDivers"),
	require("./NomsButins"),
	require("./NomsQuetes"),
}

-- Traduction pure (sans drapeau ni langue) : nil si le nom n'est pas connu.
function Tables.en(francais: string): string?
	for _, famille in FAMILLES do
		local anglais = famille[francais]
		if anglais then
			return anglais
		end
	end
	local compose = Gens.traduire(francais, Tables.en)
		or Armures.traduire(francais)
		or Matieres.traduire(francais)
	if compose then
		return compose
	end
	-- « <titre d'ultime> : <arme> ».
	local titre, arme = string.match(francais, "^(.-) : (.+)$")
	if titre then
		local a, b = Tables.en(titre :: string), Tables.en(arme :: string)
		return if a and b then `{a}: {b}` else nil
	end
	return nil
end

Noms.brancher(Tables.en)

-- Côté client : les invites et les étiquettes posées par le serveur (en français) passent aussi à l'anglais.
function Tables.start()
	local Invites = game:GetService("ProximityPromptService")
	Invites.PromptShown:Connect(function(invite: ProximityPrompt)
		invite.ObjectText = Noms.dire(invite.ObjectText)
	end)
	local function etiquette(objet: Instance)
		if
			objet:IsA("TextLabel")
			and objet.RichText
			and objet:FindFirstAncestorOfClass("BillboardGui")
		then
			task.defer(function()
				objet.Text = Noms.balises(objet.Text)
			end)
		end
	end
	workspace.DescendantAdded:Connect(etiquette)
	for _, objet in workspace:GetDescendants() do
		etiquette(objet)
	end
end

return Tables
