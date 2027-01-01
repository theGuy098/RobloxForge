--!strict
-- Guildes de joueurs (PD §17.3), côté persistance. Les rangs, plafonds et tailles sont dans SocialConfig.
return {
	-- Magasin commun à tous les serveurs.
	storeName = "GuildesJoueurs_v1",
	-- Le coffre de guilde est à la Tour : ailleurs, il servirait de transport gratuit entre les villes.
	chestTowns = { aureval = true } :: { [string]: boolean },
	-- Cases différentes au plus dans un coffre (borne la taille du document).
	bankSlots = 120,
	-- Opérations de coffre en attente d'une réponse, par joueur.
	maxPending = 4,
	maxQuantity = 999,
	maxEcus = 1000000,
	-- Une réservation (nom, adhésion) sans guilde derrière elle est libérée après ce délai (s).
	claimGrace = 60,
	-- Durée de vie (s) de la copie d'une guilde lue par ce serveur.
	cacheSeconds = 8,
	-- Période (s) de renvoi des opérations restées sans réponse.
	replaySeconds = 45,
	-- Raisons de logic/Guild et de Transaction (fragment, code que la page sait traduire), dans l'ordre.
	codes = {
		{ "permission", "rang" },
		{ "rang égal", "rang" },
		{ "rang supérieur", "rang" },
		{ "rang maximal", "rang_borne" },
		{ "rang déjà", "rang_borne" },
		{ "déjà membre", "deja_membre" },
		{ "autre guilde", "deja" },
		{ "déjà en attente", "deja_invite" },
		{ "complète", "complete" },
		{ "aucune invitation", "invitation" },
		{ "chef doit", "chef" },
		{ "n'est pas membre", "pas_membre" },
		{ "plafond", "plafond" },
		{ "stock insuffisant", "stock" },
		{ "coffre plein", "coffre_plein" },
		{ "trop long", "trop_long" },
		{ "longueur", "nom_longueur" },
		{ "caractères", "nom_caracteres" },
		{ "interdit", "nom_interdit" },
	} :: { { string } },
}
