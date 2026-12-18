--!strict
-- Règles pures du mannequin d'entraînement et du mode spectateur côté serveur : qui peut regarder qui,
-- quand un spectateur doit arrêter, quel relevé envoyer au client et à quelle cadence, où poser le
-- mannequin. Aucun service Roblox ici : le service lit les joueurs, leur vie et leur groupe, puis demande
-- la décision à ce module. Les horloges sont injectées en secondes.

local TrainingFlow = {}

-- Nom affiché au-dessus du mannequin (texte français, identique côté serveur et dans la documentation).
TrainingFlow.LABEL = "Mannequin d'entraînement"

-- Intervalle minimal entre deux relevés envoyés à un même joueur. Un coup par image ne doit pas
-- produire un envoi par image : le relevé reste exact, seul son rafraîchissement est borné.
TrainingFlow.PUSH_INTERVAL = 0.5

-- Écart en studs entre le centre de la ville de départ et le mannequin : il se pose à côté du chemin,
-- pas sur la place, pour ne pas gêner les PNJ ni les joueurs qui arrivent.
TrainingFlow.OFFSET = 14

-- Au-delà, un identifiant utilisateur n'est pas un identifiant Roblox crédible : on refuse avant toute
-- recherche de joueur. La borne est large (les identifiants actuels sont bien inférieurs).
local MAX_USER_ID = 1e15

-- Codes de refus renvoyés au client (interface) : des codes, pas des phrases, pour rester traduisibles.
TrainingFlow.REASONS = {
	invalidTarget = "cible_invalide",
	notFound = "cible_introuvable",
	self = "soi_meme",
	notDead = "pas_mort",
	targetDead = "cible_morte",
	notInGroup = "hors_groupe",
	privateDungeon = "donjon_prive",
	revived = "relance",
	targetGone = "cible_deconnectee",
	stopped = "arret",
}

-- Situation d'une demande de spectateur, telle que le service la lit sur le serveur.
export type SpectateCheck = {
	requesterId: number,
	targetId: any, -- valeur brute reçue du client : peut être n'importe quoi, elle est validée ici
	requesterDead: boolean,
	targetFound: boolean,
	targetAlive: boolean,
	sameGroup: boolean,
	targetInPrivateDungeon: boolean,
}

-- Situation d'un spectateur en cours, relue à intervalle régulier pour arrêter le mode au bon moment.
export type SpectateState = {
	requesterDead: boolean,
	targetFound: boolean,
	targetAlive: boolean,
	sameGroup: boolean,
	targetInPrivateDungeon: boolean,
}

-- Relevé de combat tel qu'il part vers le client : nombres arrondis, texte optionnel du combat précédent.
export type Stats = {
	total: number,
	hits: number,
	maxHit: number,
	dps5: number,
	dps15: number,
	combatSeconds: number,
	barPercent: number,
	report: string?,
}

-- Entrée d'un relevé : le même que TrainingDummy.Snapshot, sans dépendre de ce module.
export type SnapshotLike = {
	total: number,
	hits: number,
	maxHit: number,
	dps5: number,
	dps15: number,
	combatSeconds: number,
	barPercent: number,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Vrai pour un identifiant utilisateur valide : entier strictement positif, dans une borne raisonnable.
function TrainingFlow.isUserId(value: any): boolean
	return isFinite(value) and value >= 1 and value <= MAX_USER_ID and math.floor(value) == value
end

-- Nombre fini et positif, sinon zéro : un relevé ne doit jamais transporter NaN ni infini.
local function nonNegative(value: any): number
	if isFinite(value) and value > 0 then
		return value
	end
	return 0
end

-- Arrondi à `decimals` décimales (0 ou 1 ici), au plus proche, pour un affichage stable.
local function round(value: number, decimals: number): number
	local factor = 10 ^ decimals
	return math.floor(value * factor + 0.5) / factor
end

-- Décide si une demande de spectateur est acceptée. Renvoie (true) ou (false, code de refus).
-- Ordre des contrôles : d'abord la forme de la demande, puis les règles de jeu. Le mode spectateur n'est
-- ouvert qu'à un joueur mort, pour un membre de son groupe encore vivant, hors donjon privé. Aucune
-- autre relation n'est acceptée : la « cible consentante » hors groupe n'a pas de remote de consentement.
function TrainingFlow.canSpectate(check: SpectateCheck): (boolean, string?)
	if not TrainingFlow.isUserId(check.targetId) then
		return false, TrainingFlow.REASONS.invalidTarget
	end
	if check.targetId == check.requesterId then
		return false, TrainingFlow.REASONS.self
	end
	if not check.targetFound then
		return false, TrainingFlow.REASONS.notFound
	end
	if not check.requesterDead then
		return false, TrainingFlow.REASONS.notDead
	end
	if not check.targetAlive then
		return false, TrainingFlow.REASONS.targetDead
	end
	if not check.sameGroup then
		return false, TrainingFlow.REASONS.notInGroup
	end
	if check.targetInPrivateDungeon then
		return false, TrainingFlow.REASONS.privateDungeon
	end
	return true, nil
end

-- Raison d'arrêt d'un spectateur en cours, ou nil s'il peut continuer. Les contrôles sont dans l'ordre
-- où un changement de situation se produit : relance du spectateur, départ de la cible, sa mort, sa sortie
-- du groupe, son entrée dans un donjon privé.
function TrainingFlow.endReason(state: SpectateState): string?
	if not state.requesterDead then
		return TrainingFlow.REASONS.revived
	end
	if not state.targetFound then
		return TrainingFlow.REASONS.targetGone
	end
	if not state.targetAlive then
		return TrainingFlow.REASONS.targetDead
	end
	if not state.sameGroup then
		return TrainingFlow.REASONS.notInGroup
	end
	if state.targetInPrivateDungeon then
		return TrainingFlow.REASONS.privateDungeon
	end
	return nil
end

-- Relevé prêt à envoyer : valeurs arrondies, bornées et finies. `report` n'est présent qu'à la fin d'un
-- combat (réinitialisation du mannequin), pour que le client affiche le bilan du coup précédent.
function TrainingFlow.statsPayload(snapshot: SnapshotLike, report: string?): Stats
	return {
		total = round(nonNegative(snapshot.total), 0),
		hits = round(nonNegative(snapshot.hits), 0),
		maxHit = round(nonNegative(snapshot.maxHit), 0),
		dps5 = round(nonNegative(snapshot.dps5), 1),
		dps15 = round(nonNegative(snapshot.dps15), 1),
		combatSeconds = round(nonNegative(snapshot.combatSeconds), 1),
		barPercent = math.clamp(nonNegative(snapshot.barPercent), 0, 100),
		report = report,
	}
end

-- Lit un relevé reçu du serveur (côté client) et le filtre. Renvoie (relevé, nil) ou (nil, raison) si la forme
-- ne correspond pas : le client ignore alors le message au lieu d'afficher des valeurs fausses.
function TrainingFlow.readPayload(payload: any): (Stats?, string?)
	if type(payload) ~= "table" then
		return nil, "forme"
	end
	local fields = { "total", "hits", "maxHit", "dps5", "dps15", "combatSeconds", "barPercent" }
	for _, field in fields do
		local value = payload[field]
		if not isFinite(value) or value < 0 then
			return nil, "valeur_" .. field
		end
	end
	if payload.barPercent > 100 then
		return nil, "valeur_barPercent"
	end
	if payload.hits ~= math.floor(payload.hits) then
		return nil, "valeur_hits"
	end
	local report: string? = nil
	if type(payload.report) == "string" then
		report = payload.report
	end
	local stats: Stats = {
		total = payload.total,
		hits = payload.hits,
		maxHit = payload.maxHit,
		dps5 = payload.dps5,
		dps15 = payload.dps15,
		combatSeconds = payload.combatSeconds,
		barPercent = payload.barPercent,
		report = report,
	}
	return stats, nil
end

-- Faut-il envoyer un relevé maintenant ? Oui au premier coup, puis seulement après PUSH_INTERVAL secondes.
-- Un horodatage invalide n'envoie rien : mieux vaut un relevé en retard qu'un envoi en boucle.
function TrainingFlow.shouldPush(lastPushAt: number?, now: number): boolean
	if not isFinite(now) then
		return false
	end
	if lastPushAt == nil then
		return true
	end
	return now - lastPushAt >= TrainingFlow.PUSH_INTERVAL
end

-- Position du mannequin à partir du point de la ville de départ (coordonnées du monde, en studs).
-- Renvoie nil si le point est invalide, pour que le service n'installe rien à une position absurde.
function TrainingFlow.dummyPosition(townX: any, townZ: any): (number?, number?)
	if not isFinite(townX) or not isFinite(townZ) then
		return nil, nil
	end
	return townX + TrainingFlow.OFFSET, townZ
end

return TrainingFlow
