--!strict
-- Trouvailles de route : qui a trouvé quoi. Logique pure, sur le champ facultatif `profile.decouvertes`
-- ({ [id du lieu] = true }). Un champ abîmé n'est ni réécrit ni payé : le profil reste tel quel.

local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.DecouvertesData else "../data/DecouvertesData"
)

export type Lieu = { id: string, genre: string, region: string, x: number, z: number }

local Decouvertes = {}

-- Le lieu à portée de (x, z), ou nil.
function Decouvertes.lieuEn(x: number, z: number): Lieu?
	for _, lieu in Data.lieux do
		if (lieu.x - x) ^ 2 + (lieu.z - z) ^ 2 <= Data.rayon ^ 2 then
			return lieu
		end
	end
	return nil
end

function Decouvertes.trouve(profile: any, id: string): boolean
	local found = profile.decouvertes
	return type(found) == "table" and found[id] ~= nil
end

-- Note le lieu et rend les écus à donner ; nil s'il était déjà noté (ou si le champ est illisible).
function Decouvertes.noter(profile: any, lieu: Lieu): number?
	if profile.decouvertes == nil then
		profile.decouvertes = {}
	end
	local found = profile.decouvertes
	if type(found) ~= "table" or found[lieu.id] ~= nil then
		return nil
	end
	found[lieu.id] = true
	return Data.recompense[lieu.genre] or 0
end

-- Identifiants trouvés, dans l'ordre des données.
function Decouvertes.liste(profile: any): { string }
	local out = {}
	for _, lieu in Data.lieux do
		if Decouvertes.trouve(profile, lieu.id) then
			table.insert(out, lieu.id)
		end
	end
	return out
end

return Decouvertes
