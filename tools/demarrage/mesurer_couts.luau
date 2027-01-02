--!nocheck
local process = require("@lune/process")
local Couts = require("./couts")

-- Affiche les mesures de couts.luau : `lune run tools/demarrage/mesurer_couts.luau joueurs [secondes] [attente]`.
-- Tout est affiché, du plus fréquent au moins fréquent, ramené à la minute.
do
	local joueurs, secondes = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 60
	local m = Couts.mesure(joueurs, secondes, tonumber(process.args[3]))
	for _, cote in { "client", "serveur" } do
		print(`== {cote}, {joueurs} joueur(s), {secondes} s`)
		print(`abonnés à chaque image : {#m[cote].abonnes}`)
		for _, ou in m[cote].abonnes do
			print("   " .. ou)
		end
		local lents = {}
		for cle, t in m[cote].duree do
			table.insert(lents, { cle = cle, t = t / m.images * 1000 })
		end
		table.sort(lents, function(a, b)
			return a.t > b.t
		end)
		print("-- ms par image sur cette machine (indication)")
		for i = 1, math.min(#lents, 15) do
			print(`   {string.format("%.3f", lents[i].t)}  {lents[i].cle}`)
		end
		for _, sorte in { "reveils", "parcours", "deplacements", "objets", "reseau", "magasins" } do
			local lignes = {}
			for cle, n in m[cote][sorte] do
				table.insert(lignes, { cle = cle, n = n })
			end
			table.sort(lignes, function(a, b)
				return a.n > b.n or (a.n == b.n and a.cle < b.cle)
			end)
			print(`-- {sorte} : {Couts.total(m[cote][sorte])}`)
			for i = 1, math.min(#lignes, 40) do
				print(`   {math.floor(lignes[i].n * 60 / secondes + 0.5)}/min  {lignes[i].cle}`)
			end
		end
	end
end
