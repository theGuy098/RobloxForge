--!strict
-- Direction musicale : pistes logiques par état et par région (données seules, aucune logique).
--
-- Une piste n'a pas encore de fichier audio : `assetId = nil` tant que le créateur n'a pas fourni la
-- musique (voir docs/direction_audio.md). Le contrôleur ignore une piste sans assetId et reste muet,
-- ce qui est voulu : aucun identifiant n'est inventé ici.
--
-- Les volumes de base suivent SfxData : la musique d'exploration reste à 0,28, sous les effets.

export type Track = {
	key: string,
	-- Identifiant Roblox « rbxassetid://… » ; nil tant que la piste n'est pas fournie.
	assetId: string?,
	-- Nom du fichier composé (art/export/audio/<file>.ogg) ; son identifiant se range dans AudioAssets.ids[<file>].
	-- Plusieurs pistes peuvent partager un fichier : le contrôleur ne le relance alors pas.
	file: string?,
	-- Volume de base entre 0 et 1, avant le réglage « Mix_music » du joueur.
	volume: number,
	-- Durées de fondu, en secondes. Aucun fondu n'est inférieur à 0,8 s : pas de coupure brutale.
	fadeIn: number,
	fadeOut: number,
	loop: boolean,
}

local MusicData = {}

-- Pistes par identifiant logique. Une même clé ne change jamais de sens.
MusicData.tracks = {
	musique_menu = {
		key = "musique_menu",
		assetId = nil,
		volume = 0.45,
		fadeIn = 2.5,
		fadeOut = 1.5,
		loop = true,
	},
	musique_exploration_generique = {
		key = "musique_exploration_generique",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_rives = {
		key = "musique_exploration_rives",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_champs_de_sel = {
		key = "musique_exploration_champs_de_sel",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_sylve_grise = {
		key = "musique_exploration_sylve_grise",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_brume_noire = {
		key = "musique_exploration_brume_noire",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_col_noir = {
		key = "musique_exploration_col_noir",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_sablerune = {
		key = "musique_exploration_sablerune",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_cendres_vives = {
		key = "musique_exploration_cendres_vives",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_couronne_blanche = {
		key = "musique_exploration_couronne_blanche",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_exploration_antique_couronne = {
		key = "musique_exploration_antique_couronne",
		assetId = nil,
		volume = 0.28,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_ville = {
		key = "musique_ville",
		assetId = nil,
		volume = 0.25,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	},
	musique_nuit = {
		key = "musique_nuit",
		assetId = nil,
		file = "musique_nuit",
		volume = 0.35,
		fadeIn = 3.5,
		fadeOut = 3,
		loop = true,
	},
	musique_grotte = {
		key = "musique_grotte",
		assetId = nil,
		file = "musique_cave",
		volume = 0.45,
		fadeIn = 2.5,
		fadeOut = 2,
		loop = true,
	},
	musique_combat = {
		key = "musique_combat",
		assetId = nil,
		file = "musique_combat",
		volume = 0.45,
		fadeIn = 1.2,
		fadeOut = 1.5,
		loop = true,
	},
	musique_boss = {
		key = "musique_boss",
		assetId = nil,
		file = "musique_combat",
		volume = 0.5,
		fadeIn = 1,
		fadeOut = 1.2,
		loop = true,
	},
	musique_victoire = {
		key = "musique_victoire",
		assetId = nil,
		volume = 0.5,
		fadeIn = 0.8,
		fadeOut = 2,
		loop = false,
	},
}

-- Lieux du premier continent de la nouvelle carte (Workspace.Carte). Une clé par lieu, pour pouvoir lui donner un jour
-- son propre morceau ; aujourd'hui tous partagent celui du jour, qui continue sans coupure de l'un à l'autre.
MusicData.lieux = {} :: { [string]: string }
for _, lieu in { "val_daube", "brechemoulin", "route", "aureval", "hautepine" } do
	local key = "musique_lieu_" .. lieu
	MusicData.tracks[key] = {
		key = key,
		assetId = nil,
		file = "musique_jour",
		volume = 0.4,
		fadeIn = 3,
		fadeOut = 2.5,
		loop = true,
	}
	MusicData.lieux[lieu] = key
end

-- La Cave qui respire est bâtie loin de la carte (DungeonLocalHost, BASE) : tout point en deçà de ces deux bords y est.
MusicData.cave = { maxX = -60000, maxZ = -60000 }

-- Fichiers composés pour la nouvelle carte : dès que l'un d'eux a un identifiant, la musique est « dirigée » par
-- MusicController (attribut « MusiqueDirigee » du joueur), et SfxController doit taire sa boucle d'exploration.
MusicData.files = { "musique_jour", "musique_nuit", "musique_combat", "musique_cave" }

-- Piste de chaque état qui ne dépend pas de la région.
MusicData.states = {
	menu = "musique_menu",
	ville = "musique_ville",
	nuit = "musique_nuit",
	grotte = "musique_grotte",
	combat = "musique_combat",
	boss = "musique_boss",
	victoire = "musique_victoire",
}

-- Piste d'exploration de chaque région de ContinentData.regions (identifiants identiques).
MusicData.exploration = {
	rives = "musique_exploration_rives",
	champs_de_sel = "musique_exploration_champs_de_sel",
	sylve_grise = "musique_exploration_sylve_grise",
	brume_noire = "musique_exploration_brume_noire",
	col_noir = "musique_exploration_col_noir",
	sablerune = "musique_exploration_sablerune",
	cendres_vives = "musique_exploration_cendres_vives",
	couronne_blanche = "musique_exploration_couronne_blanche",
	antique_couronne = "musique_exploration_antique_couronne",
}

-- Piste d'exploration quand la position n'appartient à aucune région (haute mer, bord du monde).
MusicData.fallbackExploration = "musique_exploration_generique"

-- Durées de la logique de transition. Chaque valeur est expliquée dans docs/direction_audio.md.
MusicData.timing = {
	-- Le combat ne retombe en exploration qu'après ce délai sans aucune action ni monstre hostile proche.
	combatHoldSeconds = 8,
	-- Délai minimal entre deux changements de piste ; le boss est la seule exception.
	switchCooldownSeconds = 12,
	-- Silence entre deux pistes d'exploration, tiré de façon déterministe dans cette plage.
	silenceMinSeconds = 5,
	silenceMaxSeconds = 25,
	-- Durée pendant laquelle la musique de victoire reste prioritaire.
	victorySeconds = 10,
	-- Distance (en studs) sous laquelle un monstre hostile déclenche la musique de combat.
	combatRangeStuds = 40,
}

return MusicData
