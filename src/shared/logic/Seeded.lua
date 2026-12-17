--!strict
-- Générateur pseudo-aléatoire déterministe : même texte, mêmes tirages, sur tous les serveurs et en test.

local Seeded = {}

function Seeded.new(text: string): () -> number
	-- FNV-1a exact sur 32 bits (le produit par 16777619 est découpé pour rester entier).
	local hash = 2166136261
	for i = 1, #text do
		hash = bit32.bxor(hash, string.byte(text, i))
		hash = ((hash % 256) * 16777216 + hash * 403) % 4294967296
	end
	local state = hash % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	for _ = 1, 8 do
		step()
	end
	return step
end

return Seeded
