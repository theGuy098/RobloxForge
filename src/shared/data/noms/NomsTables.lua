--!strict
-- Les tables des noms anglais (lourdes) : ce module n'est chargé que par les profils au drapeau `nomsAnglais`.
-- Il se branche sur noms/Noms, le point d'entrée léger que les pages appellent. Une table par famille
-- (noms/Noms*.lua), clé = le texte français exact ; les grosses familles générées sont composées par morceaux.

local Noms = require("./Noms")
local Matieres = require("./NomsMatieres")
local Armures = require("./NomsArmures")
local Gens = require("./NomsGens")
local Gabarits = require("./NomsGabarits")
local Repliques = require("./NomsRepliques")
local Habitants = require("../textes/Habitants")

local Tables = {}

local FAMILLES: { { [string]: string } } = {
	require("./NomsArmes"),
	require("./NomsMonstres"),
	require("./NomsCombat"),
	require("./NomsDivers"),
	require("./NomsButins"),
	require("./NomsQuetes"),
	require("./NomsDialogues"),
	Repliques,
}

-- Les habitants du Val d'Aube ont déjà leurs deux langues (textes/Habitants).
local habitants: { [string]: string } = {}
for _, voix in Habitants.voix :: { [string]: any } do
	habitants[voix.fr.nom] = voix.en.nom
	habitants[voix.fr.sur] = voix.en.sur
	habitants[voix.fr.apres] = voix.en.apres
	for rang, phrase in voix.fr.dit do
		habitants[phrase] = voix.en.dit[rang]
	end
end
table.insert(FAMILLES, habitants)

-- Les répliques à trous (« Dehors, le danger a un nom : %s. ») sont reconnues comme des gabarits.
for francais, anglais in Repliques :: { [string]: string } do
	if string.find(francais, "%%[sd]") then
		Gabarits.ajouter(francais, anglais)
	end
end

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
	local gabarit = Gabarits.traduire(francais, Tables.en)
	if gabarit then
		return gabarit
	end
	-- Deux morceaux connus collés par le jeu (salut et humeur, remerciement et récompense).
	local debut = 1
	while true do
		local fin = string.find(francais, "[%.%?!] ", debut)
		if fin == nil then
			break
		end
		local tete = Tables.en(string.sub(francais, 1, fin))
		local suite = tete and Tables.en(string.sub(francais, fin + 2))
		if tete and suite then
			return `{tete} {suite}`
		end
		debut = fin + 1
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
		invite.ActionText = Noms.dire(invite.ActionText)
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
