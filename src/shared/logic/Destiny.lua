--!strict
-- Règles pures du panneau du destin : niveau d'une branche selon son XP, bonus cumulés, et bonus de la
-- spécialisation du joueur. C'est le point d'entrée unique du panneau : le calcul borné de la spécialisation
-- est délégué à DestinyBalance, injecté à la création (aucun appel Roblox ici).

local Destiny = {}

type Data = {
	maxLevel: number,
	xpBase: number,
	xpExponent: number,
	bonusCap: number,
	tracks: {
		{
			id: string,
			group: string,
			angle: number,
			ring: number,
			bonus: string,
			perLevel: number,
			category: string?,
		}
	},
}

-- Ce que Destiny attend de DestinyBalance : le calcul borné d'une spécialisation (voir DestinyBalance.compute).
export type Balance = {
	compute: (
		specId: string,
		activity: { [string]: number }?,
		equipment: { [string]: string }?
	) -> ({ [string]: number }?, string?),
}

-- Le sous-ensemble du profil joueur que lit `specializationBonuses` (voir DataSchema.PlayerData).
export type Profile = {
	specialization: string?,
	destiny: { [string]: number }?,
	equippedWeaponId: string?,
	equipment: { [string]: string }?,
	items: { [string]: { rarity: string } }?,
}

-- L'arme n'a pas d'entrée dans `equipment` : elle est portée par `equippedWeaponId`.
local WEAPON_SLOT = "arme"
-- Seules les branches de ce groupe sont des points d'activité (les maîtrises et l'équipement sont ailleurs).
local ACTIVITY_GROUP = "activite"

-- `balance` est facultatif : sans lui, les fonctions de spécialisation renvoient une raison de refus au lieu
-- de deviner des bonus. Les appels existants (`Destiny.new(data)`) restent donc valables.
function Destiny.new(data: Data, balance: Balance?)
	local self = {}
	local byId = {}
	for _, track in data.tracks do
		byId[track.id] = track
	end

	function self.has(trackId: string): boolean
		return byId[trackId] ~= nil
	end

	-- XP nécessaire pour passer du niveau `level` au suivant.
	function self.xpForNext(level: number): number
		return math.floor(data.xpBase * level ^ data.xpExponent)
	end

	-- Niveau, XP dans le niveau et XP requise, à partir de l'XP totale de la branche.
	function self.levelOf(totalXp: number): (number, number, number)
		local level, left = 0, math.max(0, totalXp)
		while level < data.maxLevel do
			local need = self.xpForNext(level + 1)
			if left < need then
				return level, left, need
			end
			left -= need
			level += 1
		end
		return level, 0, 0
	end

	-- Ajoute de l'XP à une branche ; renvoie le nombre de niveaux gagnés.
	function self.add(store: { [string]: number }, trackId: string, amount: number): number
		if byId[trackId] == nil or amount <= 0 then
			return 0
		end
		local before = self.levelOf(store[trackId] or 0)
		store[trackId] = (store[trackId] or 0) + math.floor(amount)
		return (self.levelOf(store[trackId])) - before
	end

	-- Bonus total d'un type (degats, defense, xp, ecus), plafonné.
	-- Sans `category` : branches générales ; avec : seulement les branches de cette catégorie d'arme.
	function self.bonus(store: { [string]: number }?, kind: string, category: string?): number
		if store == nil then
			return 0
		end
		local total = 0
		for _, track in data.tracks do
			if track.bonus == kind and track.category == category then
				total += (self.levelOf(store[track.id] or 0)) * track.perLevel
			end
		end
		return math.min(total, data.bonusCap)
	end

	-- Rareté de chaque emplacement porté, à partir du profil. Un objet introuvable est ignoré : il ne compte
	-- pour aucun emplacement, ce qui ne crée aucun bonus.
	function self.wornRarities(profile: Profile): { [string]: string }
		local worn: { [string]: string } = {}
		local items = profile.items or {}
		local function addWorn(slot: string, uid: string?)
			if uid == nil then
				return
			end
			local item = items[uid]
			if item ~= nil then
				worn[slot] = item.rarity
			end
		end
		addWorn(WEAPON_SLOT, profile.equippedWeaponId)
		local equipment: { [string]: string } = profile.equipment or {}
		for slot, uid in equipment do
			if slot ~= WEAPON_SLOT then
				addWorn(slot, uid)
			end
		end
		return worn
	end

	-- Bonus de la spécialisation du profil, calculés et bornés par DestinyBalance. Renvoie nil et une raison
	-- quand rien ne s'applique : « no_specialization » (joueur sans choix, cas normal), « no_balance » (pas de
	-- calcul injecté), ou la raison de refus de DestinyBalance (identifiant inconnu, points invalides...).
	-- L'activité vient des seules branches d'activité de `destiny` : une seule source de points.
	function self.specializationBonuses(profile: Profile): ({ [string]: number }?, string?)
		local specId = profile.specialization
		if specId == nil or specId == "" then
			return nil, "no_specialization"
		end
		if balance == nil then
			return nil, "no_balance"
		end
		local store: { [string]: number } = profile.destiny or {}
		local activity: { [string]: number } = {}
		for _, track in data.tracks do
			if track.group == ACTIVITY_GROUP then
				activity[track.id] = store[track.id] or 0
			end
		end
		return balance.compute(specId, activity, self.wornRarities(profile))
	end

	return self
end

return Destiny
