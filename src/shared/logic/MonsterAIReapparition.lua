--!strict
-- Réapparition d'un monstre : jamais sous les yeux d'un joueur, et avec le délai de son espèce (les boss du
-- monde ouvert ont le leur, shared/data/donjons/Reapparition). Logique pure.

export type Point = { x: number, z: number }
export type Regles = {
	-- Aucun joueur à moins de cette distance (studs) : on verrait le monstre surgir.
	rayonVue: number,
	-- Au-delà, un joueur ne voit pas le monstre s'il n'a pas de ligne de vue ; en deçà il le voit toujours.
	rayonLointain: number,
	-- Secondes entre deux essais.
	essai: number,
}

local Reapparition = {}

Reapparition.regles = {
	rayonVue = 90,
	rayonLointain = 260,
	essai = 2,
} :: Regles

-- Vrai si personne ne peut voir le point. `ligneDeVue(joueur, point)` est facultative : sans elle, tout
-- joueur à moins de `rayonLointain` est supposé voir.
function Reapparition.invisible(
	point: Point,
	joueurs: { Point },
	regles: Regles,
	ligneDeVue: ((joueur: Point, point: Point) -> boolean)?
): boolean
	for _, j in joueurs do
		local d2 = (j.x - point.x) ^ 2 + (j.z - point.z) ^ 2
		if d2 < regles.rayonVue ^ 2 then
			return false
		end
		if d2 < regles.rayonLointain ^ 2 then
			if ligneDeVue == nil or ligneDeVue(j, point) then
				return false
			end
		end
	end
	return true
end

-- Délai de base d'un monstre de camp et d'un boss : `table.bosses[id]` ou `table.default` pour un boss.
function Reapparition.delai(
	id: string,
	boss: boolean,
	baseNormal: number,
	table_: { default: number, bosses: { [string]: number } }
): number
	if boss then
		return table_.bosses[id] or table_.default
	end
	return baseNormal
end

return Reapparition
