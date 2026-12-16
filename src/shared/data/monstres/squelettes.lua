--!strict
-- Squelette standard de chaque morphotype (§5.2) : { articulation, parent }, parents d'abord.
-- « Racine » est au sol, au centre du monstre ; elle n'a pas de maillage.

export type Os = { string } -- { nom, parent }

local function chaine(list: { Os }, parent: string, noms: { string })
	for _, nom in noms do
		table.insert(list, { nom, parent })
		parent = nom
	end
end

local function membres(list: { Os }, parent: string, prefixes: { string }, segments: { string })
	for _, prefixe in prefixes do
		for _, cote in { "G", "D" } do
			local noms = {}
			for _, segment in segments do
				table.insert(noms, prefixe .. segment .. cote)
			end
			chaine(list, parent, noms)
		end
	end
end

local function squelette(build: ({ Os }) -> ()): { Os }
	local list: { Os } = {}
	build(list)
	return list
end

local Squelettes: { [string]: { Os } } = {}

Squelettes.Quadrupede = squelette(function(s)
	chaine(s, "Racine", { "Bassin", "Colonne", "Poitrine", "Cou", "Tete", "Machoire" })
	chaine(s, "Bassin", { "Queue1", "Queue2" })
	for _, cote in { "G", "D" } do
		chaine(s, "Poitrine", { "EpauleAv" .. cote, "CoudeAv" .. cote, "PatteAv" .. cote })
		chaine(s, "Bassin", { "HancheAr" .. cote, "GenouAr" .. cote, "PatteAr" .. cote })
	end
end)

Squelettes.Bipede = squelette(function(s)
	chaine(s, "Racine", { "Bassin", "Poitrine", "Cou", "Tete" })
	membres(s, "Poitrine", { "" }, { "Epaule", "Coude", "Main" })
	membres(s, "Bassin", { "" }, { "Hanche", "Genou", "Pied" })
end)

Squelettes.BipedeBestial = squelette(function(s)
	chaine(s, "Racine", { "Bassin", "Poitrine", "Cou", "Tete", "Machoire" })
	membres(s, "Poitrine", { "" }, { "Epaule", "Coude", "Main" })
	membres(s, "Bassin", { "" }, { "Hanche", "Genou", "Pied" })
end)

Squelettes.Hexapode = squelette(function(s)
	chaine(s, "Racine", { "Corps", "Tete", "Mandibules" })
	membres(s, "Corps", { "Av", "Mi", "Ar" }, { "Cuisse", "Tarse" })
end)

Squelettes.Octopode = squelette(function(s)
	chaine(s, "Racine", { "Corps", "Tete" })
	chaine(s, "Corps", { "Queue1", "Queue2", "Dard" })
	membres(s, "Corps", { "P1", "P2", "P3", "P4" }, { "Cuisse", "Tarse" })
end)

Squelettes.Crustace = squelette(function(s)
	chaine(s, "Racine", { "Corps", "Tete" })
	membres(s, "Corps", { "Pince" }, { "Bras", "Main" })
	membres(s, "Corps", { "P1", "P2", "P3" }, { "Cuisse", "Tarse" })
end)

Squelettes.Serpentiforme = squelette(function(s)
	chaine(s, "Racine", { "Tete", "S1", "S2", "S3", "S4", "S5", "S6", "S7" })
end)

Squelettes.Amorphe = squelette(function(s)
	chaine(s, "Racine", { "Corps" })
end)

Squelettes.Volant = squelette(function(s)
	chaine(s, "Racine", { "Corps", "Tete" })
	membres(s, "Corps", { "" }, { "Aile", "BoutAile" })
	membres(s, "Corps", { "" }, { "Serre" })
end)

Squelettes.Flottant = squelette(function(s)
	chaine(s, "Racine", { "Corps", "Tete" })
	membres(s, "Corps", { "" }, { "Bras" })
end)

Squelettes.Massif = squelette(function(s)
	chaine(s, "Racine", { "Bassin", "Poitrine", "Tete" })
	membres(s, "Poitrine", { "" }, { "Epaule", "Coude", "Poing" })
	membres(s, "Bassin", { "" }, { "Hanche", "Genou", "Pied" })
end)

return Squelettes
