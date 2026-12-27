-- Relevé des hauteurs du jeu : la même lecture que le terrain de Roblox (src/shared/logic/CarteRelief.lua).
-- Lancé par relief.py : lune run relief_ech.luau x0 x1 z0 z1 pas sortie
local fs = require("@lune/fs")
local process = require("@lune/process")
local CarteRelief = require("./src/shared/logic/CarteRelief")
local carte = require("./src/shared/data/carte")

local lecteur = CarteRelief.new(carte :: any)
local a = process.args
local x0, x1 = tonumber(a[1]) :: number, tonumber(a[2]) :: number
local z0, z1 = tonumber(a[3]) :: number, tonumber(a[4]) :: number
local pas = tonumber(a[5]) :: number
local nx, nz = math.floor((x1 - x0) / pas) + 1, math.floor((z1 - z0) / pas) + 1
local noms = {}
for i, nom in carte.nomsBiomes do
	noms[nom] = i
end
local sortie, o = buffer.create(nx * nz * 10), 0
for j = 0, nz - 1 do
	for i = 0, nx - 1 do
		local x, z = x0 + i * pas, z0 + j * pas
		local h, eau, _, _, _, axe, demi, genre = lecteur.sample(x, z)
		buffer.writef32(sortie, o, h)
		buffer.writef32(sortie, o + 4, eau or -9999)
		buffer.writeu8(sortie, o + 8, if genre and axe < demi then 1 else 0)
		buffer.writeu8(sortie, o + 9, noms[lecteur.biome(x, z) or ""] or 0)
		o += 10
	end
end
fs.writeFile(a[6], sortie)
