--!strict
-- Ponts qui se construisent seuls. Les hauteurs des extrémités viennent du terrain.

local BridgeData = {
	-- Distance (studs) à une extrémité qui lance la construction depuis ce côté.
	triggerDistance = 70,
	-- Le pont se démonte quand tous les joueurs sont plus loin que cela.
	releaseDistance = 140,
	bridges = {
		-- Sur la Lénie, à l'est du village de départ (au-delà du pré aux gélatins).
		{
			id = "pont_de_la_lenie",
			ax = 645,
			az = 57927,
			bx = 788,
			bz = 57973,
			width = 12,
			rise = 8,
		},
	},
}

return BridgeData
