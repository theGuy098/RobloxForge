--!strict
-- Plan de chargement des modèles de monstres. À partir des zones et des espèces où se trouvent des joueurs,
-- décide quels modèles garder, charger ou décharger, sous un budget de nombre de modèles et de taille (Mo).
-- Fonctions pures : l'horloge est passée en paramètre, rien n'est lu dans le jeu. MonsterModelService applique le plan.
--
-- Règles, dans l'ordre :
-- 1. Un modèle dont la taille est invalide, ou supérieure à maxModeleMb, n'est jamais chargé (« rejetes »).
-- 2. Les modèles sont classés par nombre de joueurs décroissant. À égalité, un modèle déjà chargé passe avant,
--    puis le plus récemment utilisé (LRU) ; l'ordre alphabétique rend le résultat déterministe.
-- 3. On parcourt ce classement en gardant ce qui tient dans le budget (nombre et taille cumulée). Un modèle non
--    chargé qui ne tient pas est reporté (« differer ») ; un modèle chargé qui ne tient plus est déchargé. Le moins
--    récemment utilisé tombe donc en premier, puisqu'il est en fin de classement à égalité de joueurs.
-- 4. Anti-pompage : un modèle déchargé ne se recharge pas avant delaiReprise secondes. Tant qu'il est en délai, il
--    ne prend pas de place dans le budget.
-- Cas dégradés : un budget invalide (négatif, NaN, infini) vaut 0, donc rien ne se charge (repli sûr). Une horloge
-- invalide ne change rien à l'état : les modèles chargés restent, et rien ne se charge ni ne se décharge.

export type Demande = { cle: string, joueurs: number, tailleMb: number }
export type Budget =
	{ maxModeles: number, maxMb: number, maxModeleMb: number, delaiReprise: number }
export type Etat = {
	-- Modèles chargés (ou en cours de chargement) : clé -> instant de leur dernière utilisation, en secondes.
	charges: { [string]: number },
	-- Modèles déchargés : clé -> instant du déchargement, en secondes. Sert au délai de reprise.
	dechargeLe: { [string]: number },
}
export type Plan = {
	conserver: { string }, -- déjà chargés, restent chargés
	charger: { string }, -- à charger maintenant
	decharger: { string }, -- à décharger maintenant
	differer: { string }, -- demandés mais pas chargeables pour l'instant (budget plein ou délai de reprise)
	rejetes: { string }, -- jamais chargeables (taille invalide ou trop grande)
}

type Candidat = { demande: Demande, charge: boolean, usage: number }

local ModelLoadPlan = {}

-- Vrai pour un nombre réel fini (ni NaN, ni infini).
local function fini(valeur: any): boolean
	return type(valeur) == "number"
		and valeur == valeur
		and valeur ~= math.huge
		and valeur ~= -math.huge
end

-- Valeur de budget : un nombre fini strictement positif, sinon 0. Un budget illisible ne charge donc rien.
local function positif(valeur: any): number
	if fini(valeur) and valeur > 0 then
		return valeur
	end
	return 0
end

-- Décide le plan à partir des demandes, de l'état courant et du budget. Ne modifie aucune de ses entrées.
function ModelLoadPlan.decide(
	demandes: { Demande },
	etat: Etat,
	budget: Budget,
	maintenant: number
): Plan
	local plan: Plan = { conserver = {}, charger = {}, decharger = {}, differer = {}, rejetes = {} }
	local maxModeles = math.floor(positif(budget.maxModeles))
	local maxMb = positif(budget.maxMb)
	local maxModeleMb = positif(budget.maxModeleMb)
	local delaiReprise = positif(budget.delaiReprise)
	local horlogeValide = fini(maintenant)

	-- Une même clé ne compte qu'une fois, avec le plus grand nombre de joueurs signalé. Les demandes sans
	-- clé ou sans joueur positif sont ignorées : aucun joueur, aucune raison de charger.
	local parCle: { [string]: Demande } = {}
	for _, demande in demandes do
		if
			type(demande.cle) == "string"
			and demande.cle ~= ""
			and fini(demande.joueurs)
			and demande.joueurs > 0
		then
			local deja = parCle[demande.cle]
			if deja == nil then
				parCle[demande.cle] = {
					cle = demande.cle,
					joueurs = demande.joueurs,
					tailleMb = demande.tailleMb,
				}
			elseif demande.joueurs > deja.joueurs then
				deja.joueurs = demande.joueurs
			end
		end
	end

	local candidats: { Candidat } = {}
	for cle, demande in parCle do
		local tailleValide = fini(demande.tailleMb)
			and demande.tailleMb > 0
			and demande.tailleMb <= maxModeleMb
		if not tailleValide then
			table.insert(plan.rejetes, cle)
		else
			local usage = etat.charges[cle]
			table.insert(
				candidats,
				{ demande = demande, charge = usage ~= nil, usage = usage or 0 }
			)
		end
	end
	table.sort(plan.rejetes)

	-- Horloge invalide : on ne change rien. Les modèles demandés déjà chargés sont conservés, les autres reportés.
	if not horlogeValide then
		for _, candidat in candidats do
			if candidat.charge then
				table.insert(plan.conserver, candidat.demande.cle)
			else
				table.insert(plan.differer, candidat.demande.cle)
			end
		end
		table.sort(plan.conserver)
		table.sort(plan.differer)
		return plan
	end

	-- Classement : joueurs décroissants, puis déjà chargé, puis utilisation la plus récente, puis clé.
	table.sort(candidats, function(a: Candidat, b: Candidat): boolean
		if a.demande.joueurs ~= b.demande.joueurs then
			return a.demande.joueurs > b.demande.joueurs
		end
		if a.charge ~= b.charge then
			return a.charge
		end
		if a.usage ~= b.usage then
			return a.usage > b.usage
		end
		return a.demande.cle < b.demande.cle
	end)

	local retenus: { [string]: boolean } = {}
	local nombre = 0
	local tailleTotale = 0
	for _, candidat in candidats do
		local cle = candidat.demande.cle
		local taille = candidat.demande.tailleMb

		-- Anti-pompage : un modèle non chargé, déchargé trop récemment, attend sans prendre de place.
		local enDelai = false
		if not candidat.charge then
			local dechargeA = etat.dechargeLe[cle]
			enDelai = dechargeA ~= nil and maintenant - dechargeA < delaiReprise
		end

		if enDelai then
			table.insert(plan.differer, cle)
		elseif nombre + 1 > maxModeles or tailleTotale + taille > maxMb then
			-- Budget plein : un modèle chargé est simplement déchargé plus bas, un autre est reporté.
			if not candidat.charge then
				table.insert(plan.differer, cle)
			end
		else
			nombre += 1
			tailleTotale += taille
			retenus[cle] = true
			if candidat.charge then
				table.insert(plan.conserver, cle)
			else
				table.insert(plan.charger, cle)
			end
		end
	end

	-- Tout ce qui est chargé et n'est pas retenu part, qu'il ne soit plus demandé ou qu'il ait perdu sa place.
	for cle in etat.charges do
		if not retenus[cle] then
			table.insert(plan.decharger, cle)
		end
	end
	table.sort(plan.decharger)
	return plan
end

-- Nouvel état après application du plan, à un instant donné. Ne modifie pas l'état reçu.
-- Les modèles chargés et conservés voient leur date d'utilisation remise à jour (base du LRU).
function ModelLoadPlan.appliquer(etat: Etat, plan: Plan, maintenant: number): Etat
	local suite: Etat = { charges = {}, dechargeLe = {} }
	for cle, usage in etat.charges do
		suite.charges[cle] = usage
	end
	for cle, depuis in etat.dechargeLe do
		suite.dechargeLe[cle] = depuis
	end
	-- Horloge invalide : aucun horodatage n'est écrit, l'état reste tel quel.
	if not fini(maintenant) then
		return suite
	end

	for _, cle in plan.decharger do
		suite.charges[cle] = nil
		suite.dechargeLe[cle] = maintenant
	end
	for _, cle in plan.conserver do
		suite.charges[cle] = maintenant
	end
	for _, cle in plan.charger do
		suite.charges[cle] = maintenant
		suite.dechargeLe[cle] = nil
	end
	return suite
end

return ModelLoadPlan
