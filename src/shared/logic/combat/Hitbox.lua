--!strict
-- Test d'une cible contre la forme d'un coup, dans le plan horizontal (serveur et prédiction).

local Hitbox = {}

export type Query = {
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	aimX: number?,
	aimZ: number?,
}

-- `radius` : demi-largeur de la cible (un gros monstre est touché par son bord).
function Hitbox.test(shape: any, query: Query, tx: number, tz: number, radius: number): boolean
	local dx, dz = tx - query.x, tz - query.z
	local length = math.sqrt(query.dirX * query.dirX + query.dirZ * query.dirZ)
	local fx, fz = 0, -1
	if length > 1e-4 then
		fx, fz = query.dirX / length, query.dirZ / length
	end
	local forward = dx * fx + dz * fz
	local lateral = math.abs(dx * -fz + dz * fx)
	local distance = math.sqrt(dx * dx + dz * dz)
	if shape.kind == "Cone" then
		if distance > shape.range + radius then
			return false
		end
		if distance <= radius + 1 then
			return true
		end
		local half = math.rad(math.min(360, shape.angle or 90) / 2)
		-- Élargissement angulaire dû à la taille de la cible.
		half += math.asin(math.min(1, radius / distance))
		return forward / distance >= math.cos(math.min(math.pi, half)) - 1e-6
	elseif shape.kind == "Box" then
		return forward >= -radius - 0.5
			and forward <= shape.range + radius
			and lateral <= (shape.width or 2) / 2 + radius
	elseif shape.kind == "Sphere" then
		local cx, cz = query.x + fx * (shape.offset or 0), query.z + fz * (shape.offset or 0)
		local ex, ez = tx - cx, tz - cz
		return math.sqrt(ex * ex + ez * ez) <= shape.radius + radius
	elseif shape.kind == "Area" then
		local ax, az = query.aimX or query.x + fx * 8, query.aimZ or query.z + fz * 8
		local ex, ez = tx - ax, tz - az
		return math.sqrt(ex * ex + ez * ez) <= shape.radius + radius
	end
	return false
end

-- Point visé ramené à la portée maximale (validation serveur d'une intention).
function Hitbox.clampAim(
	x: number,
	z: number,
	aimX: number,
	aimZ: number,
	range: number
): (number, number)
	local dx, dz = aimX - x, aimZ - z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance <= range or distance < 1e-4 then
		return aimX, aimZ
	end
	return x + dx / distance * range, z + dz / distance * range
end

return Hitbox
