--!nocheck
-- Relève le sol du jeu (mêmes modules que le terrain : CarteRelief, CarteSols) pour tools/carte/vue_de_haut.py.
--   lune run tools/carte/vue_de_haut_sol <x0> <z0> <côté en studs> <points par côté> <fichier.bin>
-- Par point : hauteur (f32), profondeur d'eau (f32, négative au sec), matière (u8, rang dans MATIERES), route (u8 :
-- 0 aucune, 1 sentier, 2 secondaire, 3 principale). Les noms des matières sont écrits à la fin, séparés par des virgules.
local fs = require("@lune/fs")
local process = require("@lune/process")

local CarteRelief = require("../../src/shared/logic/CarteRelief")
local CarteSols = require("../../src/shared/logic/CarteSols")

local x0, z0, cote, n =
	tonumber(process.args[1]),
	tonumber(process.args[2]),
	tonumber(process.args[3]),
	tonumber(process.args[4])
local carte = CarteRelief.new(require("../../src/shared/data/carte"))
local ROUTES = { sentier = 1, secondaire = 2, principale = 3 }
local pas = cote / n

local rangs, noms = {}, {}
local sortie = buffer.create(n * n * 10)
local avant = table.create(n, 0) -- hauteurs de la rangée du dessus
for j = 0, n - 1 do
	local z = z0 + (j + 0.5) * pas
	local gauche = nil
	for i = 0, n - 1 do
		local x = x0 + (i + 0.5) * pas
		local h, niveau, _, pente, rive, axe, demi, genre = carte.sample(x, z)
		local dx = if gauche then (h - gauche) / pas else pente
		local dz = if j > 0 then (h - avant[i + 1]) / pas else 0
		gauche, avant[i + 1] = h, h
		-- De loin, la pente d'un pas de 64 studs n'est plus celle du sol : celle de la grille la remplace.
		if pas > 12 then
			dx, dz = pente, 0
		end
		local matiere =
			CarteSols.pick(carte.biome(x, z), x, z, dx, dz, rive, niveau ~= nil, axe, demi, genre)
		local rang = rangs[matiere]
		if rang == nil then
			table.insert(noms, matiere)
			rang = #noms - 1
			rangs[matiere] = rang
		end
		local k = (j * n + i) * 10
		buffer.writef32(sortie, k, h)
		buffer.writef32(sortie, k + 4, if niveau then niveau - h else -1)
		buffer.writeu8(sortie, k + 8, rang)
		buffer.writeu8(sortie, k + 9, if genre and axe <= demi then ROUTES[genre] or 1 else 0)
	end
end
fs.writeFile(process.args[5], buffer.tostring(sortie) .. table.concat(noms, ","))
