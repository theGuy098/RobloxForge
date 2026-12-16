--!strict
-- Allège l'éclairage quand « QualiteEffets » est « basse » (mobile) :
-- rayons de soleil coupés et bloom réduit. Les changements restent locaux au client.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local BLOOM_HAUTE = 0.35
local BLOOM_BASSE = 0.15

local LightQualityController = {}

-- Les effets du menu portent un nom commençant par « Menu » : on ne touche qu'aux effets du monde.
local function findGameEffect(class: string): PostEffect?
	for _, child in Lighting:GetChildren() do
		if child:IsA(class) and not string.match(child.Name, "^Menu") then
			return child
		end
	end
	return nil
end

local function apply(low: boolean)
	local rays = findGameEffect("SunRaysEffect")
	if rays then
		rays.Enabled = not low
	end
	local bloom = findGameEffect("BloomEffect")
	if bloom then
		(bloom :: any).Intensity = if low then BLOOM_BASSE else BLOOM_HAUTE
	end
end

function LightQualityController.start()
	local player = Players.LocalPlayer
	apply(player:GetAttribute("QualiteEffets") == "basse")
	player:GetAttributeChangedSignal("QualiteEffets"):Connect(function()
		apply(player:GetAttribute("QualiteEffets") == "basse")
	end)
	-- SceneryStyle crée les effets côté serveur au démarrage : les retrouver dès qu'ils arrivent.
	Lighting.ChildAdded:Connect(function(child)
		if child:IsA("SunRaysEffect") or child:IsA("BloomEffect") then
			task.defer(apply, player:GetAttribute("QualiteEffets") == "basse")
		end
	end)
end

return LightQualityController
