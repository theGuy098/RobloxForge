--!strict
-- Avancement du projet, affiché dans la console Studio (Output) au lancement.
-- Mis à jour à chaque phase ; ne contient aucune règle de gameplay.

export type PhaseState = "termine" | "en_cours" | "a_faire"

export type Phase = {
	id: string,
	name: string,
	state: PhaseState,
	note: string?,
}

local ProjectStatus: { phases: { Phase } } = {
	phases = {
		{ id = "0", name = "Cadrage et environnement", state = "termine", note = "validée" },
		{
			id = "1",
			name = "Bible du monde",
			state = "termine",
			note = "validée",
		},
		{
			id = "2",
			name = "Bible des systèmes et économie",
			state = "termine",
			note = "validée",
		},
		{
			id = "3",
			name = "Architecture serveur et persistance",
			state = "termine",
			note = "validée ; testée en Studio (sauf sauvegarde réelle)",
		},
		{
			id = "G",
			name = "Prototype gris (zone de test jouable, en continu dès la phase 4)",
			state = "en_cours",
			note = "slimes, bibliothécaire ; le combat réel arrive plus tard",
		},
		{
			id = "4",
			name = "Niveaux et points de stats",
			state = "termine",
			note = "validée ; testée en Studio ; test de 30 min à faire",
		},
		{
			id = "5",
			name = "Classes et livres",
			state = "termine",
			note = "validée ; testée en Studio",
		},
		{
			id = "6",
			name = "Équipement, matériaux, forge",
			state = "en_cours",
			note = "forge testée en Studio ; catalogue complet (312 armes) à venir ; en attente de validation",
		},
		{
			id = "7",
			name = "Artisanat, commerce, alchimie, soin",
			state = "en_cours",
			note = "artisanat, consommables et marchand testés en Studio ; en attente de validation",
		},
		{ id = "8", name = "Marché entre joueurs", state = "a_faire" },
		{
			id = "A",
			name = "Production artistique (armes, armures, monstres, monde, effets)",
			state = "a_faire",
		},
		{ id = "9", name = "Quêtes rares, épiques, légendaires", state = "a_faire" },
		{ id = "10", name = "Continents et serveurs", state = "a_faire" },
		{ id = "11", name = "Interface et expérience", state = "a_faire" },
		{ id = "12", name = "Polish, performance, sécurité", state = "a_faire" },
	},
}

return ProjectStatus
