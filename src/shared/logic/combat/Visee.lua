--!strict
-- Visée verrouillée au doigt : un appui verrouille la meilleure cible, un autre passe à la suivante,
-- un appui long libère. Les règles de choix et de relâchement sont celles de LockOn (logique pure).

local LockOn = (require :: any)(if game ~= nil then script.Parent.Parent.LockOn else "../LockOn")

export type Etat = { cible: string?, masque: number }

local Visee = {}

-- Au doigt, la caméra est moins précise qu'une souris : cône large.
Visee.CONFIG = { coneDegrees = 140 }

function Visee.new(): Etat
	return { cible = nil, masque = 0 }
end

local function retenir(etat: Etat, id: string?): string?
	if id ~= etat.cible then
		etat.masque = 0
	end
	etat.cible = id
	return id
end

function Visee.toucher(
	etat: Etat,
	origin: any,
	facing: any,
	candidats: { any },
	long: boolean
): string?
	if long then
		return retenir(etat, nil)
	end
	if etat.cible == nil then
		return retenir(etat, LockOn.pick(origin, facing, candidats, Visee.CONFIG))
	end
	return retenir(etat, LockOn.cycle(origin, facing, etat.cible, candidats, "right", Visee.CONFIG))
end

-- À chaque image : lâche la cible perdue ; si elle vient de mourir, prend la suivante.
function Visee.maj(etat: Etat, origin: any, facing: any, candidats: { any }, dt: number): string?
	if etat.cible == nil then
		return nil
	end
	local target: any = nil
	for _, candidate in candidats do
		if candidate.id == etat.cible then
			target = candidate
			break
		end
	end
	if target then
		etat.masque = if target.visible then 0 else etat.masque + dt
		target.occludedSeconds = etat.masque
	end
	local release, reason = LockOn.shouldRelease(origin, target, Visee.CONFIG)
	if not release then
		return etat.cible
	end
	if reason == "dead" or reason == "no_target" then
		return retenir(etat, LockOn.pick(origin, facing, candidats, Visee.CONFIG))
	end
	return retenir(etat, nil)
end

return Visee
