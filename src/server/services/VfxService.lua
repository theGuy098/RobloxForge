--!strict
-- Diffuse aux clients proches un événement d'effet : la famille, la clé et les positions.
-- Les données de l'effet sont lues par le client ; le serveur ne dessine rien.

local Players = game:GetService("Players")

local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Event = {
	-- "weapon", "armor", "skill" ou "monster".
	source: string,
	key: string,
	caster: BasePart?,
	casterPosition: Vector3,
	target: BasePart?,
	targetPosition: Vector3?,
	area: Vector3?,
}

local BROADCAST_RADIUS = 180

local VfxService = {}

function VfxService.broadcast(event: Event)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if
			character
			and (character:GetPivot().Position - event.casterPosition).Magnitude
				<= BROADCAST_RADIUS
		then
			RemoteService.push(player, "PlayVfx", event)
		end
	end
end

return VfxService
