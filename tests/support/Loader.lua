--!nocheck
-- Charge un module partagé de logique ou de données, dans Studio (TestEZ) comme dans Lune.

local Loader = {}

function Loader.load(group: string, name: string): any
	if game ~= nil then
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		return require(shared:WaitForChild(group):WaitForChild(name))
	end
	return require("../../src/shared/" .. group .. "/" .. name)
end

return Loader
