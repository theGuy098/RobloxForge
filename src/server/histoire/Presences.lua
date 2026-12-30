--!strict
-- Qui est là, et quand, des chapitres 0 à 8. SECRET D'AUTEUR : ces règles disent qui part et qui meurt. Elles
-- restent côté serveur ; rien dans shared/ ou client/ ne doit les charger.
-- Un personnage sans ligne est toujours à son poste. La première règle qui convient gagne (logic/PresenceRecit).
-- Toute scène qui se joue auprès d'un personnage le trouve présent : tests/PresenceRecit.spec.lua le vérifie.

local Presences: { [string]: { any } } = {
	-- Haldren au Val : il part après la c5 ; sa forge reste allumable pour qui en a besoin.
	val_daube_forgeron = {
		{
			de = "c6_05",
			avant = "c7_01",
			etat = "ailleurs",
			lieu = "feu_de_haldren",
			service = "forge",
		},
		{ de = "c6_01", etat = "absent", service = "forge" },
	},
	-- Haldren sous la montagne : on l'y retrouve en c7_07, il franchit la porte à la fin de c7_09 (objectif 2).
	atelier_haldren = {
		{ avant = "c7_07", etat = "absent" },
		{ de = "c7_09/3", etat = "absent", service = "forge" },
	},
	-- Le visiteur : un soir, après le repos de c7_08.
	visiteur = {
		{ de = "c7_08/2", avant = "c7_09", etat = "present" },
		{ etat = "absent" },
	},
	-- Nils : parti en pèlerinage ; au refuge si le convoi a été arrêté.
	val_daube_nils = {
		{ de = "c6_04", avant = "c6_08", etat = "ailleurs", lieu = "halte_blanche" },
		{
			de = "c6_08",
			avant = "c7_01",
			si = { pelerinage = "arrete" },
			etat = "ailleurs",
			lieu = "nils_au_refuge",
		},
	},
	-- Aubin n'est revenu à Hautépine que si la cachette a été dite.
	hautepine_revenu = {
		{ de = "c1_08", si = { cachette = "dite" }, etat = "present" },
		{ etat = "absent" },
	},
	-- Ronan descend de la voiture en c2_08.
	port_de_mareval_gardien = {
		{ avant = "c2_08/4", etat = "absent" },
	},
	-- L'envoyé n'est à Selvent que le temps du pacte.
	selvent_envoye = {
		{ avant = "c4_05", etat = "absent" },
		{ de = "c5_01", etat = "absent" },
	},
}

return Presences
