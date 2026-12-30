-- Joue l'enchaînement complet d'une arme comme le fait AnimPlayer (coup suivant pris à la fenêtre d'annulation, fondus,
-- retour en garde) à 120 images par seconde, hors de Roblox. Écrit la place de chaque pièce et mesure les défauts.
--   lune run tools/combat/poses_armes.luau <avant|apres> <sortie.json> epees,haches,…
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local Balance = require("../../src/shared/data/combat/Balance")
local Categories = require("../../src/shared/data/combat/Categories")
local Ik = require("../../src/shared/logic/combat/Ik")
local Moveset = require("../../src/shared/logic/combat/Moveset")
local Rig = require("../../src/shared/data/combat/Rig")
local Vec = require("../../src/shared/logic/combat/Vec")

local variante, sortie = process.args[1], process.args[2]
if variante == "apres" then
	Moveset.choisirGestes(true)
end
local DT = 1 / 120

-- Demi-tailles des volumes où ni l'arme ni l'avant-bras ne doivent entrer.
local CORPS = {
	Head = { 0.6, 0.6, 0.6 },
	UpperTorso = { 0.9, 0.8, 0.5 },
	LowerTorso = { 0.9, 0.3, 0.5 },
	LeftUpperLeg = { 0.4, 0.65, 0.4 },
	RightUpperLeg = { 0.4, 0.65, 0.4 },
	LeftLowerLeg = { 0.35, 0.6, 0.35 },
	RightLowerLeg = { 0.35, 0.6, 0.35 },
}

local function dedans(f, p, pieces)
	local pire, ou = 0, ""
	for nom, demi in pieces do
		local l = Vec.invApply(f[nom].rot, p - f[nom].pos)
		local d =
			math.min(demi[1] - math.abs(l.x), demi[2] - math.abs(l.y), demi[3] - math.abs(l.z))
		if d > pire then
			pire, ou = d, nom
		end
	end
	return pire, ou
end

-- Rotation intermédiaire (comme CFrame:Lerp) entre deux triplets d'angles.
local function versQuat(r)
	local function q(x, y, z, w)
		return { x, y, z, w }
	end
	local function mul(a, b)
		return q(
			a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2],
			a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1],
			a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4],
			a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3]
		)
	end
	local x, y, z = math.rad(r[1]) / 2, math.rad(r[2]) / 2, math.rad(r[3]) / 2
	return mul(
		mul(q(0, math.sin(y), 0, math.cos(y)), q(math.sin(x), 0, 0, math.cos(x))),
		q(0, 0, math.sin(z), math.cos(z))
	)
end
local function fondre(a, b, k)
	local qa, qb = versQuat(a), versQuat(b)
	local dot = qa[1] * qb[1] + qa[2] * qb[2] + qa[3] * qb[3] + qa[4] * qb[4]
	local s = if dot < 0 then -1 else 1
	local angle = math.acos(math.clamp(math.abs(dot), 0, 1))
	local wa, wb = 1 - k, k
	if angle > 1e-3 then
		wa, wb = math.sin((1 - k) * angle) / math.sin(angle), math.sin(k * angle) / math.sin(angle)
	end
	local x, y, z, w =
		qa[1] * wa + qb[1] * wb * s,
		qa[2] * wa + qb[2] * wb * s,
		qa[3] * wa + qb[3] * wb * s,
		qa[4] * wa + qb[4] * wb * s
	local m = {
		vector.create(1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)),
		vector.create(2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)),
		vector.create(2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)),
	}
	local ex, ey, ez = Vec.toEuler(m)
	local r = { ex, ey, ez }
	if a[4] and b[4] then
		for i = 4, 6 do
			r[i] = a[i] + (b[i] - a[i]) * k
		end
	end
	return r
end
local function ecart(a, joints)
	local pire = 0
	for nom, j in joints do
		if a[nom] then
			local d = Vec.angle(
				Vec.relative(
					Vec.euler(a[nom][1], a[nom][2], a[nom][3]),
					Vec.euler(j.rot[1], j.rot[2], j.rot[3])
				)
			)
			pire = math.max(pire, d)
		end
	end
	return pire
end
local function copie(pose)
	local c = {}
	for n, v in pose do
		c[n] = table.clone(v)
	end
	return c
end

local tout = {}
for _, id in string.split(process.args[3], ",") do
	local set = Moveset.get(id)
	local longueur = set.weaponLength
	local images = {}
	local montre = copie(AnimDef.sample(set.common.idle, 0))
	local depuis, fondu, dureeFondu = nil, 0, 0
	local avance = 0
	local coups = {}
	local function image(pose, coup, t, action)
		if depuis then
			fondu += DT
			local k = math.clamp(fondu / dureeFondu, 0, 1)
			k = k * k * (3 - 2 * k)
			if k < 1 then
				for n, v in pose do
					pose[n] = fondre(depuis[n], v, k)
				end
			else
				depuis = nil
			end
		end
		montre = pose
		if action and action.move then
			local m = action.move
			if t > m.t and t <= m.t + m.duration + DT then
				avance += m.distance / m.duration * math.min(DT, t - m.t)
			end
		end
		local f = Ik.solve(pose)
		local pieces = {}
		for nom, p in f do
			local r = p.rot
			pieces[nom] = {
				p = { p.pos.x, p.pos.y, p.pos.z },
				r = {
					{ r[1].x, r[2].x, r[3].x },
					{ r[1].y, r[2].y, r[3].y },
					{ r[1].z, r[2].z, r[3].z },
				},
			}
		end
		table.insert(images, { coup = coup, t = t, avance = avance, pieces = pieces, f = f })
	end
	local function lancer(def, court)
		dureeFondu =
			AnimDef.blendTime(ecart(montre, def.keyposes[1].joints), court, Balance.blend.enter)
		depuis, fondu = copie(montre), 0
	end
	for index, action in set.combo do
		lancer(action.anim, 0.05)
		local fin = if index == #set.combo then action.duration else action.cancelAt
		coups[index] = {
			impacts = {},
			duree = action.duration,
			suivant = fin,
			premiere = #images + 1,
		}
		for _, h in action.hits do
			table.insert(coups[index].impacts, h.t)
		end
		for i = 0, math.floor(fin / DT) - 1 do
			image(copie(AnimDef.sample(action.anim, i * DT)), index, i * DT, action)
		end
		coups[index].derniere = #images
	end
	-- Mesures, coup par coup.
	local main = set.weaponSide .. "Hand"
	local function pointe(im)
		return im.f[main].pos + Vec.apply(im.f[main].rot, vector.create(0, 0, -longueur))
	end
	local lignes = {}
	for index, c in coups do
		local arme, ouArme, bras, ouBras = 0, "", 0, ""
		local vmax, tmax, glisse = 0, 0, { Left = 0, Right = 0 }
		local yawMin, yawMax = 999, -999
		local recul, debut = 0, pointe(images[c.premiere])
		local hanches = {}
		local lache = 0
		local h = c.impacts[1]
		for i = c.premiere, c.derniere do
			local im, avant = images[i], images[math.max(1, i - 1)]
			local f = im.f
			local manche = f[main]
			for k = 0, 10 do
				local p = manche.pos
					+ Vec.apply(manche.rot, vector.create(0, 0, -(0.6 + (longueur - 0.6) * k / 10)))
				local d, ou = dedans(f, p, CORPS)
				if d > arme then
					arme, ouArme = d, string.format("%s a %.2f", ou, im.t)
				end
			end
			for _, cote in { "Left", "Right" } do
				for _, nom in { "Hand", "LowerArm" } do
					local d, ou = dedans(f, f[cote .. nom].pos, {
						Head = CORPS.Head,
						UpperTorso = CORPS.UpperTorso,
						LowerTorso = CORPS.LowerTorso,
					})
					if d > bras then
						bras, ouBras = d, string.format("%s%s/%s a %.2f", cote, nom, ou, im.t)
					end
				end
				-- Pied au sol : tout déplacement dans le monde est un glissement.
				local pied, pred = f[cote .. "Foot"], avant.f[cote .. "Foot"]
				if
					pied.pos.y < Rig.floorY + 0.5 + 0.08
					and pred.pos.y < Rig.floorY + 0.5 + 0.08
				then
					local d = pied.pos - pred.pos
					glisse[cote] += math.sqrt(d.x ^ 2 + (d.z - (im.avance - avant.avance)) ^ 2)
				end
			end
			local v = vector.magnitude(pointe(im) - pointe(avant)) / DT
			if i > c.premiere and v > vmax then
				vmax, tmax = v, im.t
			end
			if im.t <= h then
				recul = math.max(recul, vector.magnitude(pointe(im) - debut))
			end
			local devant = Vec.apply(f.UpperTorso.rot, vector.create(0, 0, -1))
			local yaw = math.deg(math.atan2(-devant.x, -devant.z))
			if math.abs(yaw) < 120 then
				yawMin, yawMax = math.min(yawMin, yaw), math.max(yawMax, yaw)
			end
			table.insert(hanches, f.LowerTorso.pos.y)
			-- Distance de la seconde main à la hampe (armes tenues à deux mains).
			local autre = f[(if set.weaponSide == "Right" then "Left" else "Right") .. "Hand"].pos
				- manche.pos
			local axe = Vec.apply(manche.rot, vector.create(0, 0, -1))
			lache = math.max(lache, vector.magnitude(autre - axe * vector.dot(autre, axe)))
		end
		table.insert(
			lignes,
			string.format(
				"%-7s %-6s coup %d impact %.2f | arme dans corps %.2f (%s) | bras dans buste %.2f (%s) | pied G %.2f D %.2f | pointe max %3.0f st/s a %+.3f | buste %3.0f deg | bassin %.2f | 2e main a %.2f",
				id,
				variante,
				index,
				h,
				arme,
				ouArme,
				bras,
				ouBras,
				glisse.Left,
				glisse.Right,
				vmax,
				tmax - h,
				yawMax - yawMin,
				math.max(table.unpack(hanches)) - math.min(table.unpack(hanches)),
				lache
			)
		)
	end
	for _, l in lignes do
		print(l)
	end
	for _, im in images do
		im.f = nil
	end
	tout[id] = { images = images, coups = coups, longueur = longueur, main = main }
end
if sortie ~= "-" then
	fs.writeFile(sortie, serde.encode("json", tout))
end
local _ = Categories
