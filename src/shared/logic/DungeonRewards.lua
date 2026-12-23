--!strict
-- Récompenses d'un donjon (logique pure, déterministe) : la même partie donne toujours la même chose au même joueur,
-- donc un second calcul ne peut pas « retirer aux dés ». Chacun reçoit sa part, sans rien prendre aux autres.

local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Reward = {
	-- Identifiant unique : l'appelant ne paie jamais deux fois le même.
	id: string,
	source: string,
	kills: number, -- XP et écus, en équivalent de monstres du niveau de la partie
	level: number,
	materials: { { id: string, count: number } },
	bossLoot: boolean,
}

local DungeonRewards = {}

local function roll(rows: { any }?, rng: () -> number): { { id: string, count: number } }
	local list: { { id: string, count: number } } = {}
	for _, row in (rows or {}) :: { any } do
		-- Deux tirages par ligne, toujours : une ligne manquée ne décale pas les suivantes.
		local hit, amount = rng() < row.chance, rng()
		if hit then
			table.insert(list, {
				id = row.id,
				count = math.min(row.max, row.min + math.floor(amount * (row.max - row.min + 1))),
			})
		end
	end
	return list
end

function DungeonRewards.final(
	def: any,
	runId: string,
	userId: number,
	difficulty: string,
	level: number,
	rewardMul: number,
	bossReady: boolean
): Reward
	local id = `{runId}:{userId}:fin`
	return {
		id = id,
		source = "donjon",
		kills = def.rewards.kills * rewardMul,
		level = level,
		materials = if bossReady then roll(def.rewards.boss[difficulty], Seeded.new(id)) else {},
		bossLoot = bossReady,
	}
end

-- Coffre d'une salle (`kind` : « chest » ou « way »), une fois par joueur.
function DungeonRewards.chest(
	def: any,
	runId: string,
	userId: number,
	roomId: string,
	kind: string,
	level: number
): Reward
	local id = `{runId}:{userId}:{roomId}`
	return {
		id = id,
		source = "donjon_coffre",
		kills = 0,
		level = level,
		materials = roll(def.rewards[kind], Seeded.new(id)),
		bossLoot = false,
	}
end

return DungeonRewards
