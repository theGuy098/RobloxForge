--!strict
-- Catalogue de monétisation (données seules, aucune logique).
--
-- Principe imposé : JAMAIS de pay-to-win. Rien de ce qui est vendu ici ne touche aux statistiques de
-- combat, aux dégâts, à la défense ni aux points de vie : on vend du confort (place, onglets,
-- emplacements) et du cosmétique. tests/Entitlements.spec.lua vérifie cette neutralité produit par produit.
--
-- Les prix en Robux sont des VALEURS D'EXEMPLE, à décider par le créateur. Les `productId` (identifiants
-- Roblox réels) restent à nil : ils seront renseignés après création sur le Creator Hub, jamais inventés ici.
--
-- Kinds :
--  * gamePass         : achat permanent via un passe Roblox ; vérifié par UserOwnsGamePassAsync.
--  * developerProduct : produit consommable côté Roblox, reçu par ProcessReceipt, accorde un drapeau permanent.
--  * seasonPass       : produit valable pour UNE saison (le reçu porte l'identifiant de saison en cours).

export type Grants = {
	inventorySlots: number?,
	saveSlots: number?,
	shopTab: boolean?,
	guildBanner: boolean?,
	cosmetics: { string }?,
	seasonPremium: boolean?,
}

export type Product = {
	kind: string,
	title: string,
	description: string,
	category: string,
	robuxPrice: number,
	productId: number?,
	grants: Grants,
	isPowerNeutral: boolean,
}

export type Cosmetic = {
	title: string,
	slot: string,
}

-- Récompense de passe : des écus (confort économique) ou un cosmétique. Jamais de puissance.
export type Reward = {
	kind: string,
	amount: number?,
	id: string?,
}

export type Track = {
	everyTier: Reward,
	milestones: { [number]: Reward },
}

local MonetisationData = {}

MonetisationData.products = {
	inventaire_plus = {
		kind = "gamePass",
		title = "Inventaire +20 emplacements",
		description = "Vingt emplacements de sac en plus pour porter davantage de matériaux sans retourner en ville.",
		category = "confort",
		robuxPrice = 250,
		productId = nil,
		grants = { inventorySlots = 20 },
		isPowerNeutral = true,
	},
	onglet_boutique = {
		kind = "gamePass",
		title = "Onglet de boutique premium",
		description = "Un onglet supplémentaire dans les boutiques des marchands pour retrouver vos achats d'un coup d'œil.",
		category = "confort",
		robuxPrice = 150,
		productId = nil,
		grants = { shopTab = true },
		isPowerNeutral = true,
	},
	banniere_guilde = {
		kind = "gamePass",
		title = "Bannière de guilde",
		description = "Une bannière personnalisable affichée au-dessus de votre guilde, visible de tous ses membres.",
		category = "cosmetique",
		robuxPrice = 100,
		productId = nil,
		grants = { guildBanner = true },
		isPowerNeutral = true,
	},
	tenues_supplementaires = {
		kind = "gamePass",
		title = "Emplacement de tenues en plus",
		description = "Une sauvegarde de tenues supplémentaire pour changer d'apparence entre la ville et les routes.",
		category = "confort",
		robuxPrice = 120,
		productId = nil,
		grants = { saveSlots = 1 },
		isPowerNeutral = true,
	},
	teinture_braise = {
		kind = "developerProduct",
		title = "Teinture braise",
		description = "Une teinture rouge sombre pour vos armures, qui garde les reflets de la forge.",
		category = "cosmetique",
		robuxPrice = 60,
		productId = nil,
		grants = { cosmetics = { "teinture_braise" } },
		isPowerNeutral = true,
	},
	teinture_glace = {
		kind = "developerProduct",
		title = "Teinture glace",
		description = "Une teinture bleu pâle inspirée des cols enneigés, pour les armures de voyage.",
		category = "cosmetique",
		robuxPrice = 60,
		productId = nil,
		grants = { cosmetics = { "teinture_glace" } },
		isPowerNeutral = true,
	},
	aura_cendre = {
		kind = "developerProduct",
		title = "Aura de cendre",
		description = "Une légère traînée de cendres autour du personnage. Purement visuelle, sans effet en combat.",
		category = "cosmetique",
		robuxPrice = 120,
		productId = nil,
		grants = { cosmetics = { "aura_cendre" } },
		isPowerNeutral = true,
	},
	pas_brume = {
		kind = "developerProduct",
		title = "Effets de pas brumeux",
		description = "De la brume légère se forme sous chaque pas. Un effet de déplacement, sans bonus de vitesse.",
		category = "cosmetique",
		robuxPrice = 80,
		productId = nil,
		grants = { cosmetics = { "pas_brume" } },
		isPowerNeutral = true,
	},
	tenue_voyageur = {
		kind = "developerProduct",
		title = "Tenue de voyageur",
		description = "Une tenue complète de voyageur, avec cape et bottes usées. Seule l'apparence change.",
		category = "cosmetique",
		robuxPrice = 200,
		productId = nil,
		grants = { cosmetics = { "tenue_voyageur" } },
		isPowerNeutral = true,
	},
	passe_saison = {
		kind = "seasonPass",
		title = "Passe de saison premium",
		description = "Débloque la piste premium de la saison en cours. La piste gratuite reste accessible à tous.",
		category = "passe",
		robuxPrice = 400,
		productId = nil,
		grants = { seasonPremium = true },
		isPowerNeutral = true,
	},
} :: { [string]: Product }

-- Cosmétiques existants. Chacun est accordé par un produit ou une récompense de passe (testé).
MonetisationData.cosmetics = {
	teinture_braise = { title = "Teinture braise", slot = "teinture" },
	teinture_glace = { title = "Teinture glace", slot = "teinture" },
	teinture_mousse = { title = "Teinture mousse", slot = "teinture" },
	aura_cendre = { title = "Aura de cendre", slot = "aura" },
	aura_aube = { title = "Aura d'aube", slot = "aura" },
	pas_brume = { title = "Pas brumeux", slot = "pas" },
	pas_sentier = { title = "Pas de sentier", slot = "pas" },
	tenue_voyageur = { title = "Tenue de voyageur", slot = "tenue" },
	tenue_eclaireur = { title = "Tenue d'éclaireur", slot = "tenue" },
	tenue_cendre = { title = "Tenue de cendre", slot = "tenue" },
} :: { [string]: Cosmetic }

-- Passe de saison. Durées et seuils sont des valeurs de départ à calibrer par simulation.
MonetisationData.season = {
	-- Premier jour de la saison 1 : 1er janvier 2027, 00:00 UTC (timestamp Unix). À décider.
	startUnix = 1798761600,
	lengthDays = 90,
	tierCount = 50,
	-- XP de saison nécessaire pour chaque palier : palier n atteint à n × xpPerTier.
	xpPerTier = 600,
	-- Les derniers jours de la saison majorent l'XP gagnée (rattrapage doux, jamais de perte).
	catchUpDays = 14,
	catchUpPercent = 150,
	-- Plafond d'XP de saison gagnée par joueur et par jour UTC, pour chaque source.
	xpDailyCap = {
		quest = 1200,
		kill = 800,
		craft = 400,
		explore = 300,
	},
	tracks = {
		free = {
			everyTier = { kind = "ecus", amount = 10 },
			milestones = {
				[5] = { kind = "cosmetic", id = "teinture_mousse" },
				[25] = { kind = "cosmetic", id = "pas_sentier" },
				[50] = { kind = "cosmetic", id = "tenue_eclaireur" },
			},
		} :: Track,
		premium = {
			everyTier = { kind = "ecus", amount = 25 },
			milestones = {
				[10] = { kind = "cosmetic", id = "aura_aube" },
				[30] = { kind = "cosmetic", id = "pas_brume" },
				[50] = { kind = "cosmetic", id = "tenue_cendre" },
			},
		} :: Track,
	},
}

return MonetisationData
