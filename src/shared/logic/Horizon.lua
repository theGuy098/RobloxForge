--!strict
--!native
--!optimize 2
-- Horizon lointain : à quelle hauteur montent, dans chaque direction, les reliefs trop éloignés pour être chargés.
-- Logique pure : la grille réduite du continent (data/carte/Horizon) est injectée. Le rendu est dans HorizonController.
-- Trois plans, du proche au lointain : chacun garde la crête la plus haute de sa tranche de distance.

export type Data = { taille: number, etendue: number, pas: number, base: number, texte: string }
export type Plan = { de: number, a: number } -- tranche de distances vraies (studs)
export type Crete = {
	pente: { number }, -- hauteur vue, en studs par stud de distance (tangente de l'angle), par secteur
	sommet: { number }, -- altitude de la crête (studs)
	loin: { number }, -- distance vraie de la crête (studs)
}
export type Lecteur = { hauteur: (x: number, z: number) -> number }

local SYMBOLS, REPEAT = 93, 46 -- codage de tools/carte/exporter_grille.py (biomes) : valeur, ou valeur + 46 et longueur
local PAS_RELATIF = 0.06 -- pas du regard, en part de la distance : fin près, large au loin
local MER = 0

local VALUE = table.create(256, 0)
do
	local index = 0
	for byte = 32, 126 do
		if byte ~= 34 and byte ~= 92 then
			VALUE[byte + 1] = index
			index += 1
		end
	end
	assert(index == SYMBOLS, "alphabet de la carte")
end

local Horizon = {}

function Horizon.new(data: Data): Lecteur
	local n = data.taille
	local cases = buffer.create(n * n)
	local cursor, cell = 1, 0
	while cell < n * n do
		local code = VALUE[string.byte(data.texte, cursor) + 1]
		cursor += 1
		local count = 1
		if code >= REPEAT then
			code -= REPEAT
			count = VALUE[string.byte(data.texte, cursor) + 1]
			cursor += 1
		end
		buffer.fill(cases, cell, code, count)
		cell += count
	end
	local cote = 2 * data.etendue / n
	return {
		-- Hauteur du bloc de carte qui contient le point, adoucie d'un bloc à l'autre.
		hauteur = function(x: number, z: number): number
			local gx = math.clamp((x + data.etendue) / cote - 0.5, 0, n - 1.001)
			local gz = math.clamp((z + data.etendue) / cote - 0.5, 0, n - 1.001)
			local j, i = math.floor(gx), math.floor(gz)
			local tx, tz = gx - j, gz - i
			local at = i * n + j
			local a = buffer.readu8(cases, at)
			local b = buffer.readu8(cases, at + 1)
			local c = buffer.readu8(cases, at + n)
			local d = buffer.readu8(cases, at + n + 1)
			local haut = (a + (b - a) * tx) * (1 - tz) + (c + (d - c) * tx) * tz
			return haut * data.pas + data.base
		end,
	}
end

function Horizon.cretes(secteurs: number, plans: { Plan }): { Crete }
	local cretes: { Crete } = {}
	for index in plans do
		cretes[index] = {
			pente = table.create(secteurs, 0),
			sommet = table.create(secteurs, 0),
			loin = table.create(secteurs, 0),
		}
	end
	return cretes
end

-- Regarde depuis (x, y, z) dans le secteur `s` (le premier plein nord, puis vers l'est) et range ce qui se voit dans
-- `cretes`. Un secteur à la fois : le code d'un téléphone n'est pas compilé, le tour complet prendrait une image entière.
function Horizon.secteur(
	lecteur: Lecteur,
	x: number,
	y: number,
	z: number,
	s: number,
	secteurs: number,
	plans: { Plan },
	cretes: { Crete }
)
	local angle = (s - 1) / secteurs * 2 * math.pi
	local dx, dz = math.sin(angle), -math.cos(angle)
	for index, plan in plans do
		local d, mieux, sommet, loin = plan.de, -math.huge, 0, plan.de
		while d < plan.a do
			local h = math.max(lecteur.hauteur(x + dx * d, z + dz * d), MER)
			local pente = (h - y) / d
			if pente > mieux then
				mieux, sommet, loin = pente, h, d
			end
			d *= 1 + PAS_RELATIF
		end
		local crete = cretes[index]
		crete.pente[s], crete.sommet[s], crete.loin[s] = mieux, sommet, loin
	end
end

-- Tour complet, pour les tests et la première image.
function Horizon.regarder(
	lecteur: Lecteur,
	x: number,
	y: number,
	z: number,
	secteurs: number,
	plans: { Plan }
): { Crete }
	local cretes = Horizon.cretes(secteurs, plans)
	for s = 1, secteurs do
		Horizon.secteur(lecteur, x, y, z, s, secteurs, plans, cretes)
	end
	return cretes
end

return Horizon
