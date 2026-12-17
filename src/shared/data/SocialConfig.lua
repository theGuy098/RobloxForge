--!strict
-- Réglages du système social : groupes (parties), guildes et chat.
-- Données uniquement, aucune logique. Les chiffres marqués (proposition) sont à valider en équilibrage
-- et en modération ; voir docs/systeme_social.md.

export type GuildRank = {
	-- Ordre hiérarchique : un rang n'agit que sur les rangs strictement inférieurs.
	level: number,
	canInvite: boolean,
	canKick: boolean,
	canPromote: boolean,
	canUseBank: boolean,
	canEditMotd: boolean,
	-- Plafonds de retrait du coffre par joueur et par jour (écus et nombre d'objets).
	dailyEcuWithdraw: number,
	dailyItemWithdraw: number,
}

export type SocialConfig = {
	invite: { ttlSeconds: number },
	party: {
		maxSize: number,
		-- Distance (studs) maximale pour qu'un membre reçoive une part d'XP.
		shareRadius: number,
		-- Bonus d'XP par membre supplémentaire dans la zone, plafonné.
		groupBonusPerMember: number,
		groupBonusCap: number,
		-- Un membre ordinaire peut-il inviter ? (le chef peut toujours inviter)
		membersCanInvite: boolean,
	},
	guild: {
		nameMinLength: number,
		nameMaxLength: number,
		baseMaxMembers: number,
		extraMembersPerLevel: number,
		maxMembersCap: number,
		-- Sans connexion pendant ce nombre de jours, le chef passe la main automatiquement.
		inactivityDaysBeforeSuccession: number,
		journalMaxEntries: number,
		motdMaxLength: number,
		-- XP de guilde cumulée nécessaire à chaque niveau (indice = niveau, départ au niveau 1).
		xpThresholds: { number },
		ranks: { [string]: GuildRank },
		-- Liste d'exemple, à enrichir avec la liste de modération. Comparée après normalisation.
		bannedWords: { string },
	},
	chat: {
		-- Portée du canal « local » (studs).
		localRadius: number,
		minLength: number,
		maxLength: number,
		-- Seau à jetons : rafale de `burst` messages, puis un message toutes les `intervalSeconds`.
		burst: number,
		intervalSeconds: number,
		-- Ce nombre de messages identiques consécutifs déclenche un mute.
		repeatLimit: number,
		muteSeconds: number,
		-- Préfixes de commande : « /g message » envoie au canal guilde, etc.
		commands: { [string]: string },
	},
}

local SocialConfig: SocialConfig = {
	invite = {
		-- Une invitation expire 60 s après son envoi, groupe comme guilde.
		ttlSeconds = 60,
	},
	party = {
		-- Taille de groupe (5 au départ).
		maxSize = 5,
		-- 150 studs : au-delà, le membre ne reçoit pas de part d'XP (proposition).
		shareRadius = 150,
		-- +10 % par membre supplémentaire, plafonné à +40 % (proposition).
		groupBonusPerMember = 0.10,
		groupBonusCap = 0.40,
		membersCanInvite = true,
	},
	guild = {
		-- Noms de 3 à 20 caractères, une fois les accents retirés.
		nameMinLength = 3,
		nameMaxLength = 20,
		-- 50 membres au départ, +5 par niveau de guilde, plafonné à 100 (proposition).
		baseMaxMembers = 50,
		extraMembersPerLevel = 5,
		maxMembersCap = 100,
		-- 14 jours sans connexion du chef : succession automatique (proposition).
		inactivityDaysBeforeSuccession = 14,
		-- Journal d'actions borné : les entrées les plus anciennes sont retirées.
		journalMaxEntries = 100,
		motdMaxLength = 140,
		-- Seuils cumulés : niveau 1 dès 0 XP, niveau 2 dès 1000 XP, etc. (proposition).
		xpThresholds = { 0, 1000, 3000, 6000, 10000, 15000, 21000, 28000, 36000, 45000 },
		ranks = {
			chef = {
				level = 4,
				canInvite = true,
				canKick = true,
				canPromote = true,
				canUseBank = true,
				canEditMotd = true,
				dailyEcuWithdraw = 100000,
				dailyItemWithdraw = 50,
			},
			officier = {
				level = 3,
				canInvite = true,
				canKick = true,
				canPromote = false,
				canUseBank = true,
				canEditMotd = true,
				dailyEcuWithdraw = 20000,
				dailyItemWithdraw = 20,
			},
			membre = {
				level = 2,
				canInvite = false,
				canKick = false,
				canPromote = false,
				-- Le membre peut retirer du coffre, dans la limite de ses plafonds journaliers.
				canUseBank = true,
				canEditMotd = false,
				dailyEcuWithdraw = 2000,
				dailyItemWithdraw = 5,
			},
			recrue = {
				level = 1,
				canInvite = false,
				canKick = false,
				canPromote = false,
				-- Une recrue peut déposer mais jamais retirer : ses plafonds de retrait sont donc nuls.
				canUseBank = false,
				canEditMotd = false,
				dailyEcuWithdraw = 0,
				dailyItemWithdraw = 0,
			},
		},
		bannedWords = { "admin", "modo", "moderateur", "officiel", "staff", "support" },
	},
	chat = {
		localRadius = 120,
		minLength = 1,
		maxLength = 200,
		-- Une rafale de 4 messages, puis un message toutes les 1,5 s.
		burst = 4,
		intervalSeconds = 1.5,
		repeatLimit = 3,
		muteSeconds = 30,
		commands = {
			l = "local",
			p = "group",
			g = "guild",
			t = "trade",
		},
	},
}

return SocialConfig
