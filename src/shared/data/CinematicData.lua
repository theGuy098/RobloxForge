--!strict
-- Cinématiques légères à caméra scriptée : survol de 4 villes réelles et présentation des 12 boss
-- réels. Données pures ; la lecture est dans shared/logic/CinematicPlan.lua (règles) et
-- shared/logic/CameraPath.lua (trajectoires), la mise en scène côté client dans
-- client/controllers/CinematicPlayer.lua.
--
-- Trajectoires écrites en coordonnées relatives : le sujet (ville ou boss) est à l'origine, face à -Z.
-- Le client les place autour de l'ancre réelle (CameraPath.relativeTo). 1 stud = 1 m.
--
-- Déclencheurs à brancher (non branchés pour l'instant) : `enterTown:<id>` à l'entrée d'une ville,
-- `bossAggro:<id>` au moment où le boss repère le joueur, AVANT que le combat ne commence.
--
-- Réglages de caméra : à régler à l'œil en Studio, rien n'a été vérifié dans le moteur.

export type Vec = { x: number, y: number, z: number }

export type Point = {
	t: number,
	pos: Vec,
	look: Vec,
	fov: number,
	ease: string?,
	cut: boolean?,
}

export type Text = {
	at: number, -- secondes depuis le début de la cinématique
	hold: number, -- durée d'affichage (fondu compris)
	text: string,
}

export type Def = {
	id: string,
	kind: string, -- "town" ou "boss"
	targetId: string, -- identifiant de la ville (WorldData / ContinentData) ou du boss (BossPhaseData)
	trigger: string,
	duration: number,
	path: { Point },
	texts: { Text },
	ducking: boolean, -- demande de baisser la musique pendant la lecture
	skippable: boolean,
	playerInvulnerable: boolean,
}

-- Réglages communs, lus par CinematicPlan. Limites de sécurité en secondes.
local rules = {
	maxSeconds = 12, -- durée maximale d'une cinématique
	safetySeconds = 1, -- marge du minuteur de sécurité : arrêt forcé à maxSeconds + safetySeconds
	maxPending = 4, -- file d'attente bornée
	bossShortSeconds = 2, -- version courte d'un boss déjà présenté
	bossShortTitleAt = 0.3,
	bossShortTitleHold = 1.5,
	reducedSeconds = 3, -- version à mouvement réduit : plan fixe d'au plus 3 s
}

local function v(x: number, y: number, z: number): Vec
	return { x = x, y = y, z = z }
end

local function point(t: number, pos: Vec, look: Vec, fov: number, ease: string?): Point
	return { t = t, pos = pos, look = look, fov = fov, ease = ease }
end

-- Survol d'une ville : arc à environ 300 studs du centre, à 90 à 150 studs au-dessus du sol.
-- Le titre apparaît pendant le survol, sans texte inventé.
local function town(id: string, name: string, duration: number): Def
	return {
		id = "ville_" .. id,
		kind = "town",
		targetId = id,
		trigger = "enterTown:" .. id,
		duration = duration,
		path = {
			point(0, v(-240, 150, 240), v(0, 10, 0), 72, "easeInOut"),
			point(duration * 0.4, v(60, 125, 300), v(0, 10, 0), 66, "easeInOut"),
			point(duration * 0.75, v(300, 105, 120), v(0, 12, 0), 60, "easeInOut"),
			point(duration, v(250, 90, -180), v(0, 14, 0), 56, "easeOut"),
		},
		texts = { { at = 0.8, hold = duration - 1.6, text = name } },
		ducking = false,
		skippable = true,
		playerInvulnerable = true,
	}
end

-- Présentation d'un boss : plan large depuis l'avant, puis plan serré sur le visage.
-- Le titre « Nom — épithète » s'affiche une fois le plan serré amorcé.
local function boss(id: string, title: string, duration: number): Def
	return {
		id = "boss_" .. id,
		kind = "boss",
		targetId = id,
		trigger = "bossAggro:" .. id,
		duration = duration,
		path = {
			point(0, v(7, 6, -26), v(0, 2, 0), 70, "easeOut"),
			point(duration * 0.45, v(3, 4, -14), v(0, 2.5, 0), 58, "easeInOut"),
			point(duration, v(-1.5, 2.6, -7), v(0, 3, 0), 44, "easeInOut"),
		},
		texts = { { at = 1.4, hold = duration - 2, text = title } },
		ducking = true,
		skippable = true,
		playerInvulnerable = true,
	}
end

-- Quatre villes réelles (ids de ContinentData.cities) puis les douze boss réels (ids de
-- BossPhaseData, dans l'ordre du bestiaire). Épithètes courtes, à valider en relecture.
local list: { Def } = {
	town("aureval", "Aureval", 8), -- capitale : plan un peu plus long
	town("cruxmont", "Cruxmont", 6.5),
	town("vigile_sur_neige", "Vigile-sur-Neige", 6.5),
	town("cantelame", "Cantelame", 6),
	boss("vieux_crabe_roi", "Vieux Crabe-Roi — Roi des grèves", 5),
	boss("meunier_fendu", "Meunier Fendu — Maître des moulins", 5),
	boss("cerf_blanc_des_brumes", "Cerf Blanc des Brumes — Esprit des futaies", 4.5),
	boss("mere_des_noyes", "Mère des Noyés — Dame des tourbières", 4.5),
	boss("contremaitre_de_fer", "Contremaître de Fer — Maître des fosses", 5),
	boss("matriarche_des_galeries", "Matriarche des galeries — Reine des profondeurs", 5.5),
	boss("archiviste_desseche", "Archiviste Desséché — Gardien des archives", 5),
	boss("cendrier_premier", "Cendrier Premier — Premier des braises", 5.5),
	boss("wyrm_de_la_faille", "Wyrm de la Faille — Voix de la faille", 6),
	boss("gardien_du_col_glace", "Gardien du Col Glacé — Sentinelle des cimes", 5),
	boss("statue_veilleuse", "Statue Veilleuse — Veilleuse immobile", 4.5),
	boss(
		"souvenir_du_premier_forgeron",
		"Souvenir du Premier Forgeron — Écho du premier feu",
		5
	),
}

local CinematicData = {
	rules = rules,
	list = list,
}

return CinematicData
