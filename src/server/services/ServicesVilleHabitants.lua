--!strict
-- Ajoute au monde les quatre grands rôles de data/NpcRolesData. À démarrer après StoryService (qui peut déjà avoir
-- posé la commandante : un identifiant connu n'est pas remplacé) et avant NpcService.spawnWorld.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcData = require(Shared.data.NpcData)
local NpcLines = require(Shared.data.NpcLines)
local NpcRolesData = require(Shared.data.NpcRolesData)
local Textes = require(Shared.data.textes.NpcRoles)
local NpcRoster = require(Shared.logic.NpcRoster)
local NpcService = require(script.Parent.NpcService)

local ServicesVilleHabitants = {}

function ServicesVilleHabitants.start()
	local lieux, gens = {}, {}
	for _, role in NpcRolesData.roles do
		local cle = "role_salut_" .. role.id
		-- Un lieu par personne : sa position est absolue et sa hauteur celle de son sol.
		table.insert(lieux, { id = role.lieu, name = role.nomLieu, x = 0, y = role.y, z = 0 })
		table.insert(gens, {
			id = role.id,
			place = role.lieu,
			role = "habitant",
			name = role.name,
			title = role.title,
			authored = true,
			female = role.female,
			x = role.x,
			z = role.z,
			faceX = role.vers[1],
			faceZ = role.vers[2],
			look = NpcRoster.look(NpcLines, role.id, NpcData.outfits.habitant),
			dialogue = {
				start = { text = (Textes.fr :: any)[cle], choices = {}, textKey = cle },
			},
		})
	end
	NpcService.addPeople(lieux, gens :: any)
end

return ServicesVilleHabitants
