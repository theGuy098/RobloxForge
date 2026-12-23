--!strict
-- Choix du skin d'arme dans l'Arsenal : état affiché de chaque skin (1 à 3). Le serveur décide seul du droit
-- (WeaponSkinSelect renvoie { ok, index, reason }) : le client ne fait que retenir les refus « locked » pour
-- afficher le skin verrouillé, sans prix ni achat. Le skin 1 (Origine) est toujours libre.

export type State = "active" | "locked" | "available"
export type Locked = { [number]: boolean }

local SkinChoice = {}

SkinChoice.COUNT = 3
SkinChoice.FREE_INDEX = 1
SkinChoice.REASON_LOCKED = "locked"

-- État d'un skin : actif (c'est celui de l'arme), verrouillé (le serveur l'a refusé), sinon disponible.
function SkinChoice.state(index: number, current: number, locked: Locked): State
	if index == current then
		return "active"
	end
	if index ~= SkinChoice.FREE_INDEX and locked[index] == true then
		return "locked"
	end
	return "available"
end

-- Note la réponse du serveur : un refus « locked » verrouille le skin demandé, un accord le libère.
-- Renvoie true si la liste a changé (il faut redessiner).
function SkinChoice.remember(locked: Locked, index: number, ok: boolean, reason: string?): boolean
	if index == SkinChoice.FREE_INDEX or index < 1 or index > SkinChoice.COUNT then
		return false
	end
	if ok then
		if locked[index] == true then
			locked[index] = nil
			return true
		end
		return false
	end
	if reason == SkinChoice.REASON_LOCKED and locked[index] ~= true then
		locked[index] = true
		return true
	end
	return false
end

return SkinChoice
