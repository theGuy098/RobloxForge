--!strict
-- Remotes de la forge en cinq gestes (plan directeur §15.4). Le client n'envoie que des intentions : quel choix, quel
-- geste, quel nom. Matières, chances, rareté et objet sont décidés par ForgeGestesService (logic/ForgeSeance).

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Clé de matière (identifiant et rareté), rubrique, étape : tous des identifiants courts.
local ID_MAX = 80
-- Texte brut d'un nom : 24 caractères au plus, comptés par le serveur ; quatre octets par caractère.
local NOM_MAX = 96

return function(validators: any): { Definition }
	local id = validators.string(1, 24)
	return {
		-- Ouvre une forge ou reprend celle qui attend : { ok, raison?, reprise, vue }.
		{
			name = "Forge5Ouvrir",
			kind = "function",
			args = { validators.oneOf({ "ouvrir", "abandonner" }) },
			rate = { capacity = 4, refill = 1 },
		},
		-- (rubrique, choix) : essaie un choix, modifiable tant que le geste n'est pas fait.
		{
			name = "Forge5Choisir",
			kind = "function",
			args = { id, validators.string(1, ID_MAX) },
			rate = { capacity = 12, refill = 4 },
		},
		-- (étape) : fait le geste.
		{
			name = "Forge5Valider",
			kind = "function",
			args = { id },
			rate = { capacity = 4, refill = 1 },
		},
		-- (ticket, sorte de nom, nom) : dernier geste. Un double envoi reçoit la même arme, jamais une deuxième.
		{
			name = "Forge5Finir",
			kind = "function",
			args = {
				validators.integer(1),
				validators.oneOf({ "propose", "libre", "sans" }),
				validators.string(0, NOM_MAX),
			},
			rate = { capacity = 3, refill = 0.5 },
		},
	}
end
