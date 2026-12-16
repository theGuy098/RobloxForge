--!strict
-- Finitions cosmétiques jouées quand on achève un adversaire. Aucun effet sur le combat.
-- La mise en scène de chaque identifiant est dans client/controllers/FinisherEffects.lua.

export type Finisher = {
	id: string,
	name: string,
	-- "commune", "rare", "epique" ou "legendaire" (mêmes clés que Theme.colors.rarity).
	rarity: string,
	-- Durée totale en secondes.
	duration: number,
}

local list: { Finisher } = {
	{ id = "givre", name = "Givre brisé", rarity = "commune", duration = 2.4 },
	{ id = "petrification", name = "Statue d'éboulis", rarity = "rare", duration = 3.2 },
	{ id = "racines", name = "Étreinte sylvestre", rarity = "rare", duration = 3.4 },
	{ id = "corbeaux", name = "Nuée de corbeaux", rarity = "epique", duration = 3.2 },
	{ id = "chaines", name = "Chaînes de l'Abîme", rarity = "epique", duration = 3.3 },
	{ id = "rupture", name = "Rupture de la trame", rarity = "legendaire", duration = 3.0 },
	{ id = "prisme", name = "Cage prismatique", rarity = "legendaire", duration = 3.6 },
	{ id = "etoile", name = "Étoile effondrée", rarity = "legendaire", duration = 3.2 },
}

local FinisherData = {
	list = list,
	default = "givre",
	-- Attribut posé sur le joueur : finition équipée (non sauvegardée pour l'instant).
	attribute = "Finisher",
	rules = {
		-- Un monstre ordinaire déclenche la finition une fois sur N ; un boss ou un joueur, toujours.
		monsterOneIn = 4,
		-- Délai minimal entre deux finitions automatiques d'un même joueur (hors boss et joueurs).
		cooldownSeconds = 6,
		broadcastRadius = 150,
	},
	-- Textes de la section de la page Test.
	ui = {
		title = "Finitions",
		preview = "Voir",
		equipped = "%s (équipée)",
		chosen = "Finition équipée : %s",
		refused = "Le serveur a refusé ce choix.",
	},
}

return FinisherData
