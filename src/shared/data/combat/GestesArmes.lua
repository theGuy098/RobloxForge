--!strict
-- Gestes de combat refaits, par jeu de chorégraphies (drapeau gestesArmes). Chaque fichier remplace des poses
-- et les images clés des coups ; durées, impacts, avance et portée restent ceux de data/combat/moves.

export type Gestes = { poses: { [string]: any }, combo: { { any } } }

return {
	epees = require("./gestes/epees"),
	haches = require("./gestes/haches"),
	lances = require("./gestes/lances"),
	dagues = require("./gestes/dagues"),
	masses = require("./gestes/masses"),
	batons = require("./gestes/batons"),
} :: { [string]: Gestes }
