--!strict
-- Squelettes des montures modélisées. Fichier produit par tools/montures/generer_rigs.luau : ne pas le retoucher.
-- Repère du jeu : X droite, Y haut, avant -Z, studs, Racine au sol. `c0` : Motor6D depuis le parent (C1 identité).

export type Articulation = { nom: string, parent: string?, c0: { number } }
export type Boite = { art: string, centre: { number }, taille: { number } }
export type Rig = {
	hauteur: number,
	assise: { number },
	articulations: { Articulation },
	boites: { Boite },
}

local Rigs: { [string]: Rig } = {}

Rigs.cerf_des_sylves = {
	hauteur = 8.75,
	assise = { 0, 4.8343, -0.0457 },
	articulations = {
		{ nom = "Racine", parent = nil, c0 = { 0, 0, 0 } },
		{ nom = "Bassin", parent = "Racine", c0 = { 0, 4.019, 1.6434 } },
		{ nom = "Colonne", parent = "Bassin", c0 = { 0, 0, -1.0887 } },
		{ nom = "Queue1", parent = "Bassin", c0 = { 0, 0.1979, 0.7126 } },
		{ nom = "HancheArG", parent = "Bassin", c0 = { -0.4919, 0.092, 0.0767 } },
		{ nom = "HancheArD", parent = "Bassin", c0 = { 0.4919, 0.092, 0.0767 } },
		{ nom = "Poitrine", parent = "Colonne", c0 = { 0, -0.0495, -1.2372 } },
		{ nom = "Queue2", parent = "Queue1", c0 = { 0, 0, 0.2969 } },
		{ nom = "GenouArG", parent = "HancheArG", c0 = { -0.102, -1.2401, -0.4132 } },
		{ nom = "GenouArD", parent = "HancheArD", c0 = { 0.102, -1.2401, -0.4132 } },
		{ nom = "Cou", parent = "Poitrine", c0 = { 0, 0.3959, -0.4454 } },
		{ nom = "EpauleAvG", parent = "Poitrine", c0 = { -0.4553, -0.287, -0.4454 } },
		{ nom = "PatteArG", parent = "GenouArG", c0 = { 0.0297, -1.0096, 0.8908 } },
		{ nom = "EpauleAvD", parent = "Poitrine", c0 = { 0.4553, -0.287, -0.4454 } },
		{ nom = "PatteArD", parent = "GenouArD", c0 = { -0.0297, -1.0096, 0.8908 } },
		{ nom = "Tete", parent = "Cou", c0 = { 0, 1.9102, -0.6434 } },
		{ nom = "CoudeAvG", parent = "EpauleAvG", c0 = { -0.0891, -1.9796, 0.2375 } },
		{ nom = "CoudeAvD", parent = "EpauleAvD", c0 = { 0.0891, -1.9796, 0.2375 } },
		{ nom = "Machoire", parent = "Tete", c0 = { 0, -0.2573, -0.2969 } },
		{ nom = "PatteAvG", parent = "CoudeAvG", c0 = { 0, -1.0491, 0.0396 } },
		{ nom = "PatteAvD", parent = "CoudeAvD", c0 = { 0, -1.0491, 0.0396 } },
	},
	boites = {
		{ art = "Bassin", centre = { 0, 4.0016, 1.9143 }, taille = { 1.445, 1.571, 1.4807 } },
		{ art = "Colonne", centre = { 0, 3.7994, 0.4086 }, taille = { 1.8191, 2.7902, 2.5375 } },
		{ art = "Cou", centre = { 0, 4.935, -1.1295 }, taille = { 1.3202, 2.5737, 1.9542 } },
		{
			art = "CoudeAvD",
			centre = { 0.5444, 1.307, -0.8904 },
			taille = { 0.294, 1.2669, 0.3296 },
		},
		{
			art = "CoudeAvG",
			centre = { -0.5444, 1.307, -0.8904 },
			taille = { 0.294, 1.2669, 0.3296 },
		},
		{
			art = "EpauleAvD",
			centre = { 0.4665, 3.1378, -1.0465 },
			taille = { 0.5158, 2.6871, 1.0002 },
		},
		{
			art = "EpauleAvG",
			centre = { -0.4665, 3.1378, -1.0465 },
			taille = { 0.5158, 2.6871, 1.0002 },
		},
		{
			art = "GenouArD",
			centre = { 0.5939, 2.4334, 1.7186 },
			taille = { 0.4186, 1.2709, 1.3293 },
		},
		{
			art = "GenouArG",
			centre = { -0.5939, 2.4334, 1.7186 },
			taille = { 0.4186, 1.2709, 1.3293 },
		},
		{
			art = "HancheArD",
			centre = { 0.5609, 3.6273, 1.6508 },
			taille = { 0.5821, 1.966, 1.3399 },
		},
		{
			art = "HancheArG",
			centre = { -0.5648, 3.5954, 1.6508 },
			taille = { 0.59, 1.9022, 1.3399 },
		},
		{
			art = "Machoire",
			centre = { -0.0093, 5.9202, -2.3282 },
			taille = { 0.3575, 0.4853, 0.7903 },
		},
		{
			art = "PatteArD",
			centre = { 0.5724, 1.0744, 2.0479 },
			taille = { 0.3196, 2.1488, 0.7422 },
		},
		{
			art = "PatteArG",
			centre = { -0.5724, 1.0744, 2.0479 },
			taille = { 0.3196, 2.1488, 0.7422 },
		},
		{
			art = "PatteAvD",
			centre = { 0.5526, 0.3764, -0.9702 },
			taille = { 0.3196, 0.7528, 0.5259 },
		},
		{
			art = "PatteAvG",
			centre = { -0.5526, 0.3764, -0.9702 },
			taille = { 0.3196, 0.7528, 0.5259 },
		},
		{ art = "Poitrine", centre = { 0, 3.7813, -1.0573 }, taille = { 1.4302, 2.0132, 1.7429 } },
		{ art = "Queue1", centre = { 0, 4.2526, 2.576 }, taille = { 0.3761, 0.3551, 0.5719 } },
		{ art = "Queue2", centre = { 0, 3.9422, 2.7797 }, taille = { 0.3761, 0.7967, 0.4141 } },
		{ art = "Tete", centre = { 0, 7.2226, -1.9286 }, taille = { 3.1672, 3.0548, 2.1161 } },
	},
}

Rigs.jument_des_plaines = {
	hauteur = 6.55,
	assise = { 0, 4.4788, 0.0576 },
	articulations = {
		{ nom = "Racine", parent = nil, c0 = { 0, 0, 0 } },
		{ nom = "Bassin", parent = "Racine", c0 = { 0, 3.6653, 1.8037 } },
		{ nom = "Colonne", parent = "Bassin", c0 = { 0, 0, -1.15 } },
		{ nom = "Queue1", parent = "Bassin", c0 = { 0, 0.3354, 0.7476 } },
		{ nom = "HancheArG", parent = "Bassin", c0 = { -0.5252, 0.1054, 0.0849 } },
		{ nom = "HancheArD", parent = "Bassin", c0 = { 0.5252, 0.1054, 0.0849 } },
		{ nom = "Poitrine", parent = "Colonne", c0 = { 0, -0.0479, -1.2938 } },
		{ nom = "Queue2", parent = "Queue1", c0 = { 0, -0.8625, 0.5175 } },
		{ nom = "GenouArG", parent = "HancheArG", c0 = { -0.1265, -1.1884, -0.4107 } },
		{ nom = "GenouArD", parent = "HancheArD", c0 = { 0.1265, -1.1884, -0.4107 } },
		{ nom = "Cou", parent = "Poitrine", c0 = { 0, 0.3354, -0.4792 } },
		{ nom = "EpauleAvG", parent = "Poitrine", c0 = { -0.4792, -0.2684, -0.4888 } },
		{ nom = "PatteArG", parent = "GenouArG", c0 = { 0.0288, -0.9967, 0.9009 } },
		{ nom = "EpauleAvD", parent = "Poitrine", c0 = { 0.4792, -0.2684, -0.4888 } },
		{ nom = "PatteArD", parent = "GenouArD", c0 = { -0.0288, -0.9967, 0.9009 } },
		{ nom = "Tete", parent = "Cou", c0 = { 0, 1.7922, -1.1788 } },
		{ nom = "CoudeAvG", parent = "EpauleAvG", c0 = { -0.115, -1.8209, 0.2492 } },
		{ nom = "CoudeAvD", parent = "EpauleAvD", c0 = { 0.115, -1.8209, 0.2492 } },
		{ nom = "Machoire", parent = "Tete", c0 = { 0, -0.4792, -0.23 } },
		{ nom = "PatteAvG", parent = "CoudeAvG", c0 = { 0, -0.9296, 0.0479 } },
		{ nom = "PatteAvD", parent = "CoudeAvD", c0 = { 0, -0.9296, 0.0479 } },
	},
	boites = {
		{ art = "Bassin", centre = { 0, 3.5994, 2.0839 }, taille = { 1.5717, 1.6672, 1.6803 } },
		{ art = "Colonne", centre = { 0, 3.4408, 0.5311 }, taille = { 2.2117, 2.7738, 2.515 } },
		{ art = "Cou", centre = { -0.0335, 4.5615, -1.372 }, taille = { 1.0254, 2.8026, 2.2837 } },
		{
			art = "CoudeAvD",
			centre = { 0.5942, 1.1879, -0.8784 },
			taille = { 0.3321, 1.1405, 0.375 },
		},
		{
			art = "CoudeAvG",
			centre = { -0.5942, 1.1879, -0.8784 },
			taille = { 0.3321, 1.1405, 0.375 },
		},
		{
			art = "EpauleAvD",
			centre = { 0.4981, 2.9149, -1.0494 },
			taille = { 0.5761, 2.6005, 1.105 },
		},
		{
			art = "EpauleAvG",
			centre = { -0.4981, 2.9149, -1.0494 },
			taille = { 0.5761, 2.6005, 1.105 },
		},
		{
			art = "GenouArD",
			centre = { 0.6517, 2.1419, 1.8915 },
			taille = { 0.4729, 1.2643, 1.394 },
		},
		{
			art = "GenouArG",
			centre = { -0.6517, 2.1419, 1.8915 },
			taille = { 0.4729, 1.2643, 1.394 },
		},
		{
			art = "HancheArD",
			centre = { 0.606, 3.2866, 1.8417 },
			taille = { 0.6624, 1.898, 1.4613 },
		},
		{
			art = "HancheArG",
			centre = { -0.606, 3.2866, 1.8417 },
			taille = { 0.6624, 1.898, 1.4613 },
		},
		{ art = "Machoire", centre = { 0, 5.0305, -2.7879 }, taille = { 0.3642, 0.8392, 0.9746 } },
		{
			art = "PatteArD",
			centre = { 0.6339, 0.9366, 2.237 },
			taille = { 0.4208, 1.8732, 0.7761 },
		},
		{
			art = "PatteArG",
			centre = { -0.6339, 0.9366, 2.237 },
			taille = { 0.4208, 1.8732, 0.7761 },
		},
		{
			art = "PatteAvD",
			centre = { 0.6052, 0.3472, -0.9591 },
			taille = { 0.4208, 0.6943, 0.575 },
		},
		{
			art = "PatteAvG",
			centre = { -0.6052, 0.3472, -0.9591 },
			taille = { 0.4208, 0.6943, 0.575 },
		},
		{ art = "Poitrine", centre = { 0, 3.4342, -1.0124 }, taille = { 1.4987, 2.0094, 1.7084 } },
		{
			art = "Queue1",
			centre = { -0.0133, 3.572, 2.8997 },
			taille = { 0.5101, 1.1001, 0.9006 },
		},
		{ art = "Queue2", centre = { 0, 2.3684, 3.2111 }, taille = { 0.8206, 2.1981, 0.5777 } },
		{ art = "Tete", centre = { 0, 5.5718, -2.7658 }, taille = { 0.7167, 1.9564, 1.4683 } },
	},
}

Rigs.mule_de_bat = {
	hauteur = 6.55,
	assise = { 0, 4.1685, 0.1168 },
	articulations = {
		{ nom = "Racine", parent = nil, c0 = { 0, 0, 0 } },
		{ nom = "Bassin", parent = "Racine", c0 = { 0, 3.3254, 1.8112 } },
		{ nom = "Colonne", parent = "Bassin", c0 = { 0, 0, -1.0386 } },
		{ nom = "Queue1", parent = "Bassin", c0 = { 0, 0.2473, 0.7418 } },
		{ nom = "HancheArG", parent = "Bassin", c0 = { -0.4916, 0.0866, 0.0381 } },
		{ nom = "HancheArD", parent = "Bassin", c0 = { 0.4916, 0.0866, 0.0381 } },
		{ nom = "Poitrine", parent = "Colonne", c0 = { 0, -0.0494, -1.2364 } },
		{ nom = "Queue2", parent = "Queue1", c0 = { 0, -0.8407, 0.3462 } },
		{ nom = "GenouArG", parent = "HancheArG", c0 = { -0.1217, -1.0262, -0.3645 } },
		{ nom = "GenouArD", parent = "HancheArD", c0 = { 0.1217, -1.0262, -0.3645 } },
		{ nom = "Cou", parent = "Poitrine", c0 = { 0, 0.3462, -0.4451 } },
		{ nom = "EpauleAvG", parent = "Poitrine", c0 = { -0.4649, -0.1978, -0.4451 } },
		{ nom = "PatteArG", parent = "GenouArG", c0 = { 0.0198, -0.9199, 0.8309 } },
		{ nom = "EpauleAvD", parent = "Poitrine", c0 = { 0.4649, -0.1978, -0.4451 } },
		{ nom = "PatteArD", parent = "GenouArD", c0 = { -0.0198, -0.9199, 0.8309 } },
		{ nom = "Tete", parent = "Cou", c0 = { 0, 1.5331, -0.9397 } },
		{ nom = "CoudeAvG", parent = "EpauleAvG", c0 = { -0.1286, -1.6717, 0.2176 } },
		{ nom = "CoudeAvD", parent = "EpauleAvD", c0 = { 0.1286, -1.6717, 0.2176 } },
		{ nom = "Machoire", parent = "Tete", c0 = { 0, -0.4253, -0.267 } },
		{ nom = "PatteAvG", parent = "CoudeAvG", c0 = { 0, -0.8506, 0.0396 } },
		{ nom = "PatteAvD", parent = "CoudeAvD", c0 = { 0, -0.8506, 0.0396 } },
	},
	boites = {
		{ art = "Bassin", centre = { 0, 3.2898, 2.0938 }, taille = { 1.5035, 1.5986, 1.5813 } },
		{ art = "Colonne", centre = { 0, 3.3816, 0.6737 }, taille = { 2.908, 2.8451, 2.453 } },
		{ art = "Cou", centre = { 0, 4.307, -1.0997 }, taille = { 0.91, 2.7549, 2.0755 } },
		{
			art = "CoudeAvD",
			centre = { 0.5935, 1.1098, -0.6913 },
			taille = { 0.3101, 1.0683, 0.3477 },
		},
		{
			art = "CoudeAvG",
			centre = { -0.5935, 1.1098, -0.6913 },
			taille = { 0.3101, 1.0683, 0.3477 },
		},
		{
			art = "EpauleAvD",
			centre = { 0.4817, 2.6993, -0.8418 },
			taille = { 0.5391, 2.4101, 1.0176 },
		},
		{
			art = "EpauleAvG",
			centre = { -0.4817, 2.6993, -0.8418 },
			taille = { 0.5391, 2.4101, 1.0176 },
		},
		{
			art = "GenouArD",
			centre = { 0.6133, 1.99, 1.8641 },
			taille = { 0.4416, 1.1871, 1.2933 },
		},
		{
			art = "GenouArG",
			centre = { -0.6133, 1.99, 1.8641 },
			taille = { 0.4416, 1.1871, 1.2933 },
		},
		{
			art = "HancheArD",
			centre = { 0.5671, 3.0114, 1.817 },
			taille = { 0.6198, 1.6984, 1.348 },
		},
		{
			art = "HancheArG",
			centre = { -0.5671, 3.0114, 1.817 },
			taille = { 0.6198, 1.6984, 1.348 },
		},
		{ art = "Machoire", centre = { 0, 4.3817, -2.3476 }, taille = { 0.3561, 0.8044, 0.8872 } },
		{
			art = "PatteArD",
			centre = { 0.6029, 0.8781, 2.1934 },
			taille = { 0.3615, 1.7563, 0.7092 },
		},
		{
			art = "PatteArG",
			centre = { -0.6029, 0.8781, 2.1934 },
			taille = { 0.3615, 1.7563, 0.7092 },
		},
		{
			art = "PatteAvD",
			centre = { 0.6029, 0.3274, -0.7556 },
			taille = { 0.3615, 0.6548, 0.5086 },
		},
		{
			art = "PatteAvG",
			centre = { -0.6029, 0.3274, -0.7556 },
			taille = { 0.3615, 0.6548, 0.5086 },
		},
		{ art = "Poitrine", centre = { 0, 3.1674, -0.7949 }, taille = { 1.4752, 1.8583, 1.5698 } },
		{ art = "Queue1", centre = { 0, 3.1669, 2.6981 }, taille = { 0.2176, 1.0345, 0.5418 } },
		{ art = "Queue2", centre = { 0, 2.0856, 2.9108 }, taille = { 0.4796, 1.378, 0.2863 } },
		{ art = "Tete", centre = { 0, 5.2599, -2.3072 }, taille = { 1.0784, 2.5803, 1.4935 } },
	},
}

return Rigs
