--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. Cinq fichiers de trois familles
-- (fx/classes/groupeN.lua), fusionnés ici.
local groups = {
	require("./classes/groupe1"),
	require("./classes/groupe2"),
	require("./classes/groupe3"),
	require("./classes/groupe4"),
	require("./classes/groupe5"),
}

local all: { [string]: any } = {}
for _, group in groups do
	for key, move in group do
		all[key] = move
	end
end
return all
