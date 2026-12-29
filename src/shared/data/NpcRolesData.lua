--!strict
-- Quatre grands rôles (plan §9) que la réputation, les factions et l'amitié cherchent dans le monde. Positions en
-- studs ; `y` : sol attendu. Ce qu'ils disent est dans textes/NpcRoles (rien sur ce qu'ils cachent, plan §3).

export type Role = {
	id: string,
	lieu: string,
	nomLieu: string,
	name: string,
	title: string,
	female: boolean,
	x: number,
	y: number,
	z: number,
	vers: { number },
	source: string,
}

local NpcRolesData = {}

NpcRolesData.roles = {
	{
		id = "tour_commandante",
		lieu = "poste_commandante",
		nomLieu = "Auréval",
		name = "Commandante Brune Estoc",
		title = "Commandante",
		female = true,
		x = -942,
		y = 118.3,
		z = -1044,
		vers = { -934, -1038 },
		source = "même poste que dans data/histoire/Chapitre1 (la Tour n'est pas posée)",
	},
	{
		id = "tour_cuisinier",
		lieu = "cuisine_de_la_guilde",
		nomLieu = "Auréval",
		name = "Cuisinier Gaspard",
		title = "Cuisinier",
		female = false,
		x = -926,
		y = 118.3,
		z = -1052,
		vers = { -934, -1038 },
		source = "inventé, à côté de la commandante",
	},
	{
		id = "aureval_personne",
		lieu = "ville_basse",
		nomLieu = "Auréval",
		name = "Personne",
		title = "Sans-Sceau",
		female = false,
		x = -752,
		y = 103.4,
		z = 858,
		vers = { -765, 850 },
		source = "inventé : place de la Halte, faute de Ville Basse tracée",
	},
	{
		id = "port_de_mareval_passeur",
		lieu = "quai_des_passeurs",
		nomLieu = "Port-de-Mareval",
		name = "Capitaine Orsa Venn",
		title = "Capitaine",
		female = true,
		x = -27882,
		y = 5,
		z = 1284,
		vers = { -27896, 1246 },
		source = "quai du trois-mâts des passeurs (mareval_plan.json)",
	},
} :: { Role }

return NpcRolesData
