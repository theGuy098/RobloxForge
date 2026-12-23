-- Scènes de l'essai du HUD complet. Régler SCENE avant d'exécuter : normal | boss | quete | menu | page | mesure.
-- Chaque scène renvoie aussi les chevauchements mesurés entre boutons visibles (rectangles réels, en points).
local SCENE = "boss"
local SG, SS = game:GetService("StarterGui"), game:GetService("ServerStorage")
local FAKE = require(SS._Test_pages_hud.FakePlayer)
local client = SS._Test_pages_hud.Client
if SCENE == "boss" then
	local grey = workspace:FindFirstChild("Greybox") or Instance.new("Folder")
	grey.Name = "Greybox" grey:SetAttribute("EssaiPages", true) grey.Parent = workspace
	local boss = Instance.new("Part") boss.Name = "BossEssai" boss.Anchored = true boss.Transparency = 0 boss.Size = Vector3.new(6, 6, 6)
	boss.Position = Vector3.new(0, 20, 270) boss:SetAttribute("Boss", true) boss:SetAttribute("Health", 4200) boss:SetAttribute("MaxHealth", 10000)
	boss:SetAttribute("Level", 12) boss:SetAttribute("DisplayName", "Seigneur Gélatineux de Brèchemoulin") boss.Parent = grey
elseif SCENE == "quete" then
	require(client.controllers.QuestController)._set({ guide = { target = { x = 300, z = -200 }, label = "Rapporter trois gelées à la boulangère", level = 5, places = {} } })
elseif SCENE == "menu" then
	FAKE:SetAttribute("TestOpen", true)
elseif SCENE == "page" then
	FAKE:SetAttribute("TestOpen", false)
	require(client.ui.PageManager).open("inventory")
end
task.wait(1.2)
local rects, names = {}, {}
for _, gui in SG:GetChildren() do
	if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "_Test_pages_roblox" then
		for _, d in gui:GetDescendants() do
			if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.AbsoluteSize.X > 20 and d.AbsoluteSize.Y > 20 then
				local visible, p = true, d
				while p and p ~= gui do if p:IsA("GuiObject") and not p.Visible then visible = false break end p = p.Parent end
				if visible and d.AbsoluteSize.X < 700 then rects[#rects + 1] = d names[#names + 1] = gui.Name .. "." .. d.Name end
			end
		end
	end
end
local over = {}
for i = 1, #rects do for j = i + 1, #rects do
	local a, b = rects[i], rects[j]
	if not a:IsDescendantOf(b) and not b:IsDescendantOf(a) then
		local ax, ay, bx, by = a.AbsolutePosition.X, a.AbsolutePosition.Y, b.AbsolutePosition.X, b.AbsolutePosition.Y
		local w = math.min(ax + a.AbsoluteSize.X, bx + b.AbsoluteSize.X) - math.max(ax, bx)
		local h = math.min(ay + a.AbsoluteSize.Y, by + b.AbsoluteSize.Y) - math.max(ay, by)
		if w > 1 and h > 1 then over[#over + 1] = names[i] .. " x " .. names[j] .. " (" .. math.floor(w) .. "x" .. math.floor(h) .. ")" end
	end
end end
local small = 0
for _, gui in SG:GetChildren() do
	if gui:IsA("ScreenGui") and gui.Enabled then for _, d in gui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and d.Text ~= "" and d.AbsoluteSize.X > 0 and not d.TextScaled and d.TextSize < 12 then small += 1 end
	end end
end
return `{SCENE}: boutons visibles={#rects} chevauchements={#over} textes<12={small}\n{table.concat(over, "\n")}`
