-- Essai de la VRAIE minimap et de la grande carte dans Studio (mode Edit, sans lancer le jeu) : copie les modules
-- Minimap et LocalTerrainSampler du dossier ui sous un nom _Test_*, remplace dans la copie le joueur local (absent en
-- Edit) par un dossier factice, parente l'interface dans StarterGui, accélère le relevé, puis expose deux attributs
-- de commande (TestOpen : ouvre la grande carte ; TestTap : "x,y" = appui à l'écran sur la carte ouverte).
-- Usage : exécuter ce script (DEVICE en tête), capturer, puis lancer tools/studio/carte_essai_fin.luau.
-- Sous verrou Studio ; tout est détruit par le script de fin. Aucune modification des modules d'origine.
local DEVICE = "iphone_7"
local ui = game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui
local SG = game:GetService("StarterGui")
local svc = game:GetService("StudioDeviceSimulatorService")
svc:SetDeviceAsync(DEVICE)
task.wait(0.6)
for _, n in { "_Test_Minimap", "_Test_LocalTerrainSampler" } do local o = ui:FindFirstChild(n) if o then o:Destroy() end end
local old = SG:FindFirstChild("Minimap") if old then old:Destroy() end
local function patched(name, edits)
	local copy = ui[name]:Clone()
	copy.Name = "_Test_" .. name
	local src = copy.Source
	for _, e in edits do
		local a, b = string.find(src, e[1], 1, true)
		assert(a, "motif introuvable dans " .. name .. " : " .. e[1])
		src = string.sub(src, 1, a - 1) .. e[2] .. string.sub(src, b + 1)
	end
	copy.Source = src
	copy.Parent = ui
	return copy
end
patched("LocalTerrainSampler", { { "local FRAME_BUDGET = 0.0025", "local FRAME_BUDGET = 0.06" } })
local mod = patched("Minimap", {
	{ "local player = Players.LocalPlayer", 'local player: any = Instance.new("Folder") player.Name = "FakePlayer"' },
	{ "gui.Parent = player:WaitForChild(\"PlayerGui\")", "gui.Parent = game:GetService(\"StarterGui\")" },
	{ "local character = player.Character", "local character: any = nil" },
	{ "require(script.Parent.LocalTerrainSampler)", "require(script.Parent._Test_LocalTerrainSampler)" },
	{ "-- Début de glisser", [[gui:GetAttributeChangedSignal("TestOpen"):Connect(openMap)
	gui:GetAttributeChangedSignal("TestTap"):Connect(function()
		local v = string.split(gui:GetAttribute("TestTap") :: string, ",")
		tryTeleportAt(Vector3.new(tonumber(v[1]) :: number, tonumber(v[2]) :: number, 0))
	end)
	-- Début de glisser]] },
})
local ok, err = pcall(function() require(mod).start() end)
return "start: " .. tostring(ok) .. " " .. tostring(err) .. " viewport=" .. tostring(workspace.CurrentCamera.ViewportSize)
