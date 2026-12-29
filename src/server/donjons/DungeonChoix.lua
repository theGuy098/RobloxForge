--!strict
-- Choix d'histoire faits au bout d'un donjon. Côté serveur seulement : le client ne lit jamais les issues à l'avance.
-- `after` : quête d'histoire à avoir finie pour que le choix soit proposé (un ami de passage n'y touche pas).
-- `gives` : ce que la scène de la quête aurait donné, versé ici quand le choix se fait dans le donjon.
-- `labels` : clés de textes du repère à toucher et de la phrase dite ensuite.

return {
	cave_qui_respire = {
		flag = "dormeur",
		quest = "c0_07",
		after = "c0_05",
		values = { "tue", "libre" },
		-- Où l'on choisit, dans la salle du boss : au museau de la bête, ou à la vieille grille du fond.
		spots = { tue = "boss", libre = "gate" },
		gives = {
			tue = { { id = "lingot_fer", count = 4 } },
			libre = {},
		} :: { [string]: { { id: string, count: number } } },
		labels = {
			tue = {
				action = "donjon_cave_choix_tue",
				object = "donjon_cave_dormeur",
				after = "donjon_cave_apres_tue",
			},
			libre = {
				action = "donjon_cave_choix_libre",
				object = "donjon_cave_grille",
				after = "donjon_cave_apres_libre",
			},
		},
	},
	-- Choix du lieu seul : aucune scène d'histoire ne le relit (la suite du chapitre se décide ailleurs).
	souterrains_de_la_sylve = {
		flag = "cerf_sylve",
		quest = "c1_06",
		after = "c1_05",
		values = { "veille", "bois" },
		spots = { veille = "boss", bois = "gate" },
		gives = {
			veille = {},
			bois = { { id = "bois_cendre", count = 4 } },
		} :: { [string]: { { id: string, count: number } } },
		labels = {
			veille = {
				action = "donjon_sylve_choix_veille",
				object = "donjon_sylve_cerf",
				after = "donjon_sylve_apres_veille",
			},
			bois = {
				action = "donjon_sylve_choix_bois",
				object = "donjon_sylve_arbre",
				after = "donjon_sylve_apres_bois",
			},
		},
	},
	-- Choix du lieu seul. Il fait écho à la lumière sans écrire aucun drapeau de l'histoire : les textes du donjon
	-- sont lisibles par le client, la grande décision reste à sa quête.
	galeries_du_phare = {
		flag = "lueur_galeries",
		quest = "c2_06",
		after = "c2_05",
		values = { "allumee", "noire" },
		spots = { allumee = "gate", noire = "boss" },
		gives = {
			allumee = {},
			noire = { { id = "fer_brut", count = 4 } },
		} :: { [string]: { { id: string, count: number } } },
		labels = {
			allumee = {
				action = "donjon_phare_choix_allumee",
				object = "donjon_phare_lanterne",
				after = "donjon_phare_apres_allumee",
			},
			noire = {
				action = "donjon_phare_choix_noire",
				object = "donjon_phare_crabe",
				after = "donjon_phare_apres_noire",
			},
		},
	},
}
