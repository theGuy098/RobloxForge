--!strict
-- Mémoire de l'histoire (PD §5.13) : chaque drapeau, ses valeurs, la quête qui l'écrit et celles qui le relisent.
-- Écrits une seule fois dans `storyFlags`, puis définitifs. Les tests vérifient que ce tableau dit vrai.

export type Flag = { values: { string }, writtenIn: string, readIn: { string } }

local Drapeaux: { [string]: Flag } = {
	lanterne = {
		values = { "famille", "ami", "animal", "personne" },
		writtenIn = "c0_00",
		readIn = { "c6_05", "c8_11" },
	},
	dormeur = { values = { "tue", "libre" }, writtenIn = "c0_07", readIn = { "c0_07", "c8_05" } },
	cachette = {
		values = { "dite", "tue" },
		writtenIn = "c1_07",
		readIn = { "c1_07", "c3_08", "c6_07", "c8_07" },
	},
	phare = { values = { "rallume", "noir" }, writtenIn = "c2_07", readIn = { "c2_08", "c8_07" } },
	oreille = {
		values = { "pretee", "refusee" },
		writtenIn = "c3_07",
		readIn = { "c5_04", "c6_03" },
	},
	serment = { values = { "pacte", "clan" }, writtenIn = "c4_07", readIn = { "c8_07", "c8_09" } },
	eau = { values = { "oasis", "steppe", "canal" }, writtenIn = "c5_08", readIn = { "c6_01" } },
	pelerinage = {
		values = { "arrete", "infiltre" },
		writtenIn = "c6_06",
		readIn = { "c6_07", "c8_05" },
	},
	lame = { values = { "eclats", "enfant" }, writtenIn = "c7_07", readIn = { "c8_09" } },
	severin = { values = { "acheve", "livre", "adieu" }, writtenIn = "c8_10", readIn = { "c8_12" } },
	marques = {
		values = { "rendues", "gardees", "sceau" },
		writtenIn = "c8_11",
		readIn = { "c8_12" },
	},
}

return Drapeaux
