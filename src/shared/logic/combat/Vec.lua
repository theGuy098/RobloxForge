--!strict
--!native
--!optimize 2
-- Mathématiques 3D pures, identiques sous Lune et sous Roblox (type natif `vector`).
-- Angles en degrés, ordre YXZ (roulis Z, puis élévation X, puis azimut Y), comme
-- CFrame.fromEulerAnglesYXZ. Repère du personnage : x à droite, y en haut, avant = -z.

export type Mat = { vector } -- colonnes { x, y, z }

local Vec = {}

local create = vector.create

Vec.zero = create(0, 0, 0)

function Vec.new(t: { number }): vector
	return create(t[1], t[2], t[3])
end

function Vec.unit(v: vector): vector
	local m = vector.magnitude(v)
	if m < 1e-6 then
		return create(0, 0, -1)
	end
	return v * (1 / m)
end

function Vec.euler(x: number, y: number, z: number): Mat
	local rx, ry, rz = math.rad(x), math.rad(y), math.rad(z)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	return {
		create(cy * cz + sy * sx * sz, cx * sz, -sy * cz + cy * sx * sz),
		create(-cy * sz + sy * sx * cz, cx * cz, sy * sz + cy * sx * cz),
		create(sy * cx, -sx, cy * cx),
	}
end

function Vec.apply(m: Mat, v: vector): vector
	return m[1] * v.x + m[2] * v.y + m[3] * v.z
end

-- Application de la transposée (inverse d'une rotation).
function Vec.invApply(m: Mat, v: vector): vector
	return create(vector.dot(m[1], v), vector.dot(m[2], v), vector.dot(m[3], v))
end

function Vec.mul(a: Mat, b: Mat): Mat
	return { Vec.apply(a, b[1]), Vec.apply(a, b[2]), Vec.apply(a, b[3]) }
end

-- a^T * b : rotation de b exprimée dans le repère de a.
function Vec.relative(a: Mat, b: Mat): Mat
	return { Vec.invApply(a, b[1]), Vec.invApply(a, b[2]), Vec.invApply(a, b[3]) }
end

-- Repère dont -Z suit `forward` et dont +Y est au plus près de `up`.
function Vec.basis(forward: vector, up: vector): Mat
	local back = Vec.unit(forward) * -1
	local u = up - back * vector.dot(up, back)
	if vector.magnitude(u) < 1e-3 then
		u = create(0, 0, 1) - back * back.z
		if vector.magnitude(u) < 1e-3 then
			u = create(1, 0, 0) - back * back.x
		end
	end
	u = Vec.unit(u)
	return { vector.cross(u, back), u, back }
end

-- Décomposition YXZ en degrés.
function Vec.toEuler(m: Mat): (number, number, number)
	local c0, c1, c2 = m[1], m[2], m[3]
	local sx = math.clamp(-c2.y, -1, 1)
	local x = math.asin(sx)
	local y, z
	if math.abs(sx) > 0.9999 then
		y = math.atan2(-c0.z, c0.x)
		z = 0
	else
		y = math.atan2(c2.x, c2.z)
		z = math.atan2(c0.y, c1.y)
	end
	return math.deg(x), math.deg(y), math.deg(z)
end

-- Angle de rotation (degrés) d'une matrice.
function Vec.angle(m: Mat): number
	local trace = m[1].x + m[2].y + m[3].z
	return math.deg(math.acos(math.clamp((trace - 1) / 2, -1, 1)))
end

local function near(value: number, reference: number): number
	return value + 360 * math.floor((reference - value) / 360 + 0.5)
end

Vec.near = near

-- Parmi les deux solutions YXZ d'une même rotation, celle qui est la plus proche de `previous`.
function Vec.continuous(
	x: number,
	y: number,
	z: number,
	px: number,
	py: number,
	pz: number
): (number, number, number)
	local ax, ay, az = near(x, px), near(y, py), near(z, pz)
	local bx, by, bz = near(180 - x, px), near(y + 180, py), near(z + 180, pz)
	local a = (ax - px) ^ 2 + (ay - py) ^ 2 + (az - pz) ^ 2
	local b = (bx - px) ^ 2 + (by - py) ^ 2 + (bz - pz) ^ 2
	if a <= b then
		return ax, ay, az
	end
	return bx, by, bz
end

return Vec
