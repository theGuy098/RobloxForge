--!strict
-- Ceux qui parlent, et leur façon de parler (PD §20.7). Une ligne chacun, tenue dans les deux langues ; les
-- règles qui se comptent sont vérifiées par tests/StoryContenu.spec.lua.

export type Voix = { fr: string, en: string, facon: string }

local voix: { [string]: Voix } = {
	haldren = {
		fr = "Maître Haldren",
		en = "Master Haldren",
		facon = "Phrases de cinq mots, huit au plus. Il répond à côté quand ça touche. Jamais de point d'exclamation.",
	},
	odile = {
		fr = "Doyenne Odile",
		en = "Elder Odile",
		facon = "Elle dit « on ». Elle parle de repas et de bras. Un proverbe de son cru quand elle évite un sujet.",
	},
	nils = {
		fr = "Nils",
		en = "Nils",
		facon = "Onze ans. Il compte tout, coupe ses propres phrases, pose deux questions de suite.",
	},
	mahaut = {
		fr = "Mahaut, boulangère",
		en = "Mahaut, the baker",
		facon = "Rapide, chaleureuse. Elle connaît le pain préféré de chacun et range les gens par croûte.",
	},
	firmin = {
		fr = "Vieux Firmin",
		en = "Old Firmin",
		facon = "Il dit « nous » pour lui et son chien. Il vouvoie. Il remercie trop.",
	},
	nell = {
		fr = "Charretière Nell",
		en = "Nell the Carter",
		facon = "Jamais de point. Elle s'exclame, laisse en suspens, parle à sa mule au milieu des phrases.",
	},
	brenn = {
		fr = "Colporteur Brenn",
		en = "Brenn the Peddler",
		facon = "Tout a un prix, même un bonjour. Honnête, au fond, et vexé qu'on en doute.",
	},
	jorna = {
		fr = "Meunière Jorna",
		en = "Jorna the Miller",
		facon = "Épuisée. Elle parle bas, ses phrases s'éteignent en points de suspension.",
	},
	greffier = {
		fr = "Greffier de la porte",
		en = "Gate Clerk",
		facon = "Parle comme un formulaire, avec une gentillesse d'habitude.",
	},
	recit = {
		fr = "…",
		en = "…",
		facon = "Ce que l'on voit, au présent, sans expliquer ni commenter.",
	},
}

return voix
