--!nocheck
-- Relevé du sol tel que le jeu le lit : lune run tools/lune/dump_relief x0 x1 z0 z1 n SORTIE (f32 hauteur, f32 eau, n x n)
local a, fs = require("@lune/process").args, require("@lune/fs")
local R = require("../../src/shared/logic/CarteRelief").new(require("../../src/shared/data/carte"))
local x0, x1, z0, z1, n = tonumber(a[1]), tonumber(a[2]), tonumber(a[3]), tonumber(a[4]), tonumber(a[5])
local b = buffer.create(n * n * 8)
for i = 0, n - 1 do
	for j = 0, n - 1 do
		local h, w = R.sample(x0 + (x1 - x0) * j / (n - 1), z0 + (z1 - z0) * i / (n - 1))
		buffer.writef32(b, (i * n + j) * 8, h)
		buffer.writef32(b, (i * n + j) * 8 + 4, w or -9999)
	end
end
fs.writeFile(a[6], b)
