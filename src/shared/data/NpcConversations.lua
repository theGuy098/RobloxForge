--!strict
-- Conversations visibles des scènes à deux (données) : de courtes répliques en bulle au-dessus des têtes, l'une puis
-- l'autre. Les textes sont dans Strings et StringsEn, sous les clés conv_<préfixe>_<scène>_<échange>_<réplique> ;
-- ici ne figurent que le nombre de répliques de chaque échange et les réglages de rythme.
-- Les répliques alternent entre les deux membres de la scène, dans l'ordre de NpcHabitantsLocaux (le premier parle en
-- premier). Logique : shared/logic/npc/Conversations.lua.

local NpcConversations = {}

-- Rythme (secondes) et portée (studs). Un joueur doit être à moins de `range` de la scène pour l'entendre ; une
-- seule scène parle à la fois ; un même couple se tait au moins `exchangePause` entre deux échanges, et deux échanges
-- (de n'importe quelles scènes) sont séparés d'au moins `globalPause`, pour ne jamais enchaîner en boucle.
NpcConversations.timing = {
	range = 25,
	lineSeconds = 3.4,
	gapSeconds = 0.6,
	exchangePause = 50,
	globalPause = 10,
}

-- Préfixe des clés de texte de chaque ville.
NpcConversations.prefix = {
	anse_aux_mouettes = "anse",
	port_de_mareval = "port",
	brechemoulin_depart = "brech",
} :: { [string]: string }

-- Échanges de chaque scène : nombre de répliques de chaque échange.
NpcConversations.scenes = {
	anse_aux_mouettes = {
		fontaine = { 2, 2, 2 },
		puits = { 2, 2 },
		brasero = { 2, 2 },
	},
	port_de_mareval = {
		ponton = { 2, 2 },
		chargement = { 2, 2 },
		filets = { 2, 2 },
	},
	brechemoulin_depart = {
		forge = { 2, 2 },
		champ = { 2, 2 },
		moulin = { 2, 2 },
	},
} :: { [string]: { [string]: { number } } }

-- Clé de texte de la réplique `line` de l'échange `exchange` de la scène `scene` du lieu `placeId`.
function NpcConversations.key(
	placeId: string,
	scene: string,
	exchange: number,
	line: number
): string
	return `conv_{NpcConversations.prefix[placeId]}_{scene}_{exchange}_{line}`
end

return NpcConversations
