--!strict
-- Fin du prologue : une belle avenue d'Auréval (PD §5.4). Rien n'y est inquiétant, et c'est voulu. Aucun texte
-- n'explique ce qu'on voit : le joueur doit reconnaître la passagère tout seul.

local scene = {
	id = "f1",
	skippable = false,
	protected = true,
	beats = {
		{
			id = "avenue",
			kind = "film",
			seconds = 10,
			shot = {
				from = "aur_avenue_cam",
				look = "aur_avenue_haut",
				fov = 66,
				ease = "easeInOut",
			},
			who = "recit",
			style = "dire",
			text = {
				fr = "Des vitres propres. Des arbres taillés. Personne ne court.",
				en = "Clean windows. Trimmed trees. Nobody running.",
			},
			cues = { "coucher_du_soleil", "passants_tranquilles" },
			sounds = { "ville_du_soir" },
		},
		{
			id = "portrait",
			kind = "film",
			seconds = 11,
			shot = {
				from = "aur_portrait_cam",
				look = "aur_portrait",
				fov = 58,
				ease = "easeOut",
			},
			who = "recit",
			style = "dire",
			text = {
				fr = "Sous le portrait, des fleurs du jour et une plaque : « Le Primat. Que nul ne passe la nuit seul. »",
				en = "Fresh flowers under the portrait, and a plaque: “The High Prelate. Let no one face the night alone.”",
			},
			cues = { "portrait_immense", "fleurs", "une_enfant_en_pose_une" },
			sounds = { "ville_du_soir", "cloches_justes" },
		},
		{
			id = "voiture",
			kind = "film",
			seconds = 13,
			shot = {
				from = "aur_avenue",
				look = "aur_chaussee",
				fov = 60,
				ease = "easeInOut",
			},
			who = "recit",
			style = "dire",
			text = {
				fr = "Une voiture blanche passe au pas. Derrière la vitre, un visage du village. Elle te voit. Elle te fait signe.",
				en = "A white carriage rolls slowly by. Behind the glass, a face from home. She sees you. She waves.",
			},
			cues = { "voiture_blanche", "mahaut_a_la_vitre", "elle_sourit" },
			sounds = { "sabots_feutres" },
		},
		{
			id = "libre",
			kind = "jeu",
			seconds = 6,
			cues = { "la_voiture_tourne_au_coin" },
			sounds = { "ville_du_soir" },
		},
	},
}

return scene
