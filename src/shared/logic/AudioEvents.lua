--!strict
-- Résolution d'un événement sonore nommé (logique pure) : fichier synthétisé si envoyé, sinon repli.

local Shared = if game ~= nil
	then game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	else nil
local Data = (require :: any)(
	if Shared then Shared.data.AudioEventsData else "../data/AudioEventsData"
)
local AudioAssets = (require :: any)(
	if Shared then Shared.data.AudioAssets else "../data/AudioAssets"
)

export type Resolved = {
	-- "file" : fichier envoyé ; "fallback" : son officiel SfxData ; "native" : joué par le moteur ; "none" : inconnu.
	kind: string,
	file: string?,
	sound: string?,
	pitch: number?,
	volume: number,
	cooldown: number,
	group: string,
}

local AudioEvents = {}

function AudioEvents.names(): { string }
	local out = {}
	for name in Data.events do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- `roll` : nombre entre 0 et 1 (choix de la variante). Un nom inconnu donne kind = "none", jamais d'erreur.
function AudioEvents.resolve(name: string, roll: number): Resolved
	local event = Data.events[name]
	if event == nil then
		return { kind = "none", volume = 0, cooldown = 0, group = "effects" }
	end
	local files = event.files
	if files and #files > 0 then
		local file = files[math.min(#files, math.floor(roll * #files) + 1)]
		if AudioAssets.asset(file) ~= nil then
			return {
				kind = "file",
				file = file,
				volume = event.volume,
				cooldown = event.cooldown,
				group = event.group,
			}
		end
	end
	if event.fallback then
		return {
			kind = "fallback",
			sound = event.fallback.sound,
			pitch = event.fallback.pitch,
			volume = event.fallback.volume,
			cooldown = event.cooldown,
			group = event.group,
		}
	end
	return { kind = "native", volume = event.volume, cooldown = event.cooldown, group = event.group }
end

return AudioEvents
