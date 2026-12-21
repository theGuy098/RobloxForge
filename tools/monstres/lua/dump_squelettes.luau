-- Écrit sur la sortie standard les squelettes (morphotype -> liste { os, parent }) en JSON.
local Sq = require("../../../src/shared/data/monstres/squelettes")
local HttpJson = {}
local noms = {}
for k in Sq do table.insert(noms, k) end
table.sort(noms)
local out = {}
for _, n in noms do
	local parts = {}
	for _, o in Sq[n] do table.insert(parts, string.format('["%s","%s"]', o[1], o[2])) end
	table.insert(out, string.format('"%s":[%s]', n, table.concat(parts, ",")))
end
print("{" .. table.concat(out, ",") .. "}")
