--!strict
-- Politique de sauvegarde immédiate (DataService.flush) : décide si un profil doit réellement être écrit.
-- Logique pure : l'horloge est injectée, aucun service Roblox n'est appelé.
--
-- Deux garde-fous :
-- - un profil identique à sa dernière sauvegarde confirmée n'est pas réécrit : il n'y a rien à rendre durable ;
-- - deux écritures forcées du même joueur sont espacées d'au moins MIN_INTERVAL_SECONDS, pour rester sous la
--   limite de débit des DataStores. Un achat ne peut donc pas déclencher une écriture à chaque reçu.

export type Decision = "skip" | "write" | "wait" | "refuse"

export type Input = {
	-- Vrai si le profil diffère de sa dernière sauvegarde confirmée.
	dirty: boolean,
	-- Horloge de la dernière écriture forcée de ce joueur, nil s'il n'y en a jamais eu.
	lastWriteAt: number?,
	-- Horloge courante, dans la même unité que lastWriteAt.
	now: number,
}

export type Plan = {
	decision: Decision,
	-- Secondes à attendre avant de redemander une décision ; 0 sauf si decision vaut "wait".
	waitSeconds: number,
}

local FlushPolicy = {}

-- Espacement minimal entre deux écritures forcées d'un même joueur. Valeur prudente, bien en dessous du débit
-- que les DataStores acceptent pour une même clé, et compatible avec un délai d'attente d'achat raisonnable.
FlushPolicy.MIN_INTERVAL_SECONDS = 6

-- Profondeur au-delà de laquelle deux tables ne sont plus comparées : un profil ne devrait jamais dépasser
-- quelques niveaux. Au-delà, on répond « différent », ce qui force l'écriture (jamais une fausse confirmation).
FlushPolicy.MAX_DEPTH = 32

local MIN_INTERVAL = FlushPolicy.MIN_INTERVAL_SECONDS

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Décide quoi faire. Un profil propre ne dépend pas de l'horloge : il est toujours « skip ».
function FlushPolicy.decide(input: Input): Plan
	if not input.dirty then
		return { decision = "skip", waitSeconds = 0 }
	end

	-- Une horloge invalide (NaN, infini) rendrait l'intervalle absurde : on refuse plutôt que d'écrire à l'aveugle.
	if
		not isFinite(input.now) or (input.lastWriteAt ~= nil and not isFinite(input.lastWriteAt))
	then
		return { decision = "refuse", waitSeconds = 0 }
	end

	local lastWriteAt = input.lastWriteAt
	if lastWriteAt == nil then
		return { decision = "write", waitSeconds = 0 }
	end

	local elapsed = input.now - lastWriteAt
	if elapsed >= MIN_INTERVAL then
		return { decision = "write", waitSeconds = 0 }
	end

	-- Horloge reculée (elapsed < 0) : on attend l'intervalle complet. Dans tous les cas l'attente ne dépasse
	-- jamais MIN_INTERVAL, donc le joueur n'attend jamais plus que l'intervalle de protection.
	return { decision = "wait", waitSeconds = MIN_INTERVAL - math.max(elapsed, 0) }
end

local sameTable: (any, any, number) -> boolean

-- Compare deux valeurs JSON-compatibles (nombres, chaînes, booléens, tables). Les nombres sont comparés par
-- égalité : 1 et 1.0 sont égaux après un aller-retour JSON, NaN ne l'est jamais. Tout autre type est « différent ».
local function sameValue(a: any, b: any, depth: number): boolean
	local kind = type(a)
	if kind ~= type(b) then
		return false
	end
	if kind == "number" or kind == "string" or kind == "boolean" then
		return a == b
	end
	if kind == "table" then
		if depth >= FlushPolicy.MAX_DEPTH then
			return false
		end
		return sameTable(a, b, depth + 1)
	end
	return false
end

sameTable = function(a: { [any]: any }, b: { [any]: any }, depth: number): boolean
	local countA = 0
	for key, value in a do
		countA += 1
		local other = b[key]
		if other == nil or not sameValue(value, other, depth) then
			return false
		end
	end
	-- Mêmes clés de part et d'autre : toute clé de b absente de a fait échouer la comparaison.
	local countB = 0
	for _ in b do
		countB += 1
	end
	return countA == countB
end

-- Vrai si les deux contenus sont identiques en valeur (et non en référence).
function FlushPolicy.sameContent(a: any, b: any): boolean
	return sameValue(a, b, 0)
end

return FlushPolicy
