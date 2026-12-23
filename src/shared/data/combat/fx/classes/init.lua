--!strict
-- Mises en scène des compétences de classe : une entrée par famille de motif (VfxMotifs), et
-- « famille_big » pour les compétences lourdes et les ultimes. Cinq fichiers de trois familles
-- (fx/classes/groupeN.lua), fusionnés ici.
local groups = {
	require("./classes/groupe1") :: any,
	require("./classes/groupe2") :: any,
	require("./classes/groupe3") :: any,
	require("./classes/groupe4") :: any,
	require("./classes/groupe5") :: any,
}

local all: { [string]: any } = {}
for _, group in groups do
	for key, move in group :: { [string]: any } do
		all[key] = move
	end
end
return all
