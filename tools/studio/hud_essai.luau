-- Essai du HUD tactile (agent « hud ») : reconstruit, dans StarterGui, un décor clair (ciel, herbe) et un cadre par
-- élément de HudLayout, puis mesure les positions réelles (AbsolutePosition) pour les comparer à HudLayout.rect.
-- Les éléments sont collés depuis `lune run tools/lune/hud_dump` (Studio n'a pas toujours la dernière copie du module).
-- Changer DEVICE (iphone_7 = 667x375, iphone_14 = 852x393, iphone_16_pro_max = 932x430). Fin : hud_essai_fin.luau.
local DEVICE = "iphone_7"
local DATA = {{"menu","permanent","core",0,0,12,8,44,44},{"minimap","permanent","core",0,0,64,8,115,115},{"zone_label","permanent","core",0,0,64,125,115,16},{"guide","permanent","core",0,0,187,8,220,120},{"skillbar","permanent","core",0.5,1,0,-66,248,56},{"armorbar","permanent","core",0.5,1,0,-128,160,48},{"status","permanent","device",0.5,1,0,-8,340,52},{"jump","roblox","device",1,1,-25,-20,70,70},{"joystick","roblox","device",0,1,30,-20,120,120},{"attack","permanent","device",1,1,-12,-130,64,64},{"dodge","permanent","device",1,1,-86,-130,56,56},{"guard","permanent","device",1,1,-150,-130,56,56},{"skill1","permanent","device",1,1,-134,-194,56,56},{"skill2","permanent","device",1,1,-198,-194,56,56},{"ultimate","permanent","device",1,1,-134,-258,62,62}}
local SG = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local svc = game:GetService("StudioDeviceSimulatorService")
svc:SetDeviceAsync(DEVICE)
task.wait(0.6)
for _, name in { "_Test_hud_fond", "_Test_hud", "_Test_hud_device" } do
	local old = SG:FindFirstChild(name)
	if old then old:Destroy() end
end
local function newGui(name, insets, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ScreenInsets = insets
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.Parent = SG
	return gui
end
local fond = newGui("_Test_hud_fond", Enum.ScreenInsets.None, -5)
local sky = Instance.new("Frame")
sky.Size = UDim2.fromScale(1, 0.62)
sky.BorderSizePixel = 0
sky.BackgroundColor3 = Color3.fromRGB(190, 220, 250)
sky.Parent = fond
local grass = Instance.new("Frame")
grass.Position = UDim2.fromScale(0, 0.62)
grass.Size = UDim2.fromScale(1, 0.38)
grass.BorderSizePixel = 0
grass.BackgroundColor3 = Color3.fromRGB(130, 180, 90)
grass.Parent = fond
local core = newGui("_Test_hud", Enum.ScreenInsets.CoreUISafeInsets, 1)
local device = newGui("_Test_hud_device", Enum.ScreenInsets.DeviceSafeInsets, 1)
local frames = {}
for _, e in DATA do
	local id, group, inset, ax, ay, ox, oy, w, h = table.unpack(e)
	local f = Instance.new("Frame")
	f.Name = id
	f.AnchorPoint = Vector2.new(ax, ay)
	f.Position = UDim2.new(ax, ox, ay, oy)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	local roblox = group == "roblox"
	f.BackgroundColor3 = roblox and Color3.fromRGB(70, 110, 200) or Color3.fromRGB(18, 18, 22)
	f.BackgroundTransparency = roblox and 0.4 or 0.25
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.fromRGB(245, 240, 225)
	label.Text = id
	label.Parent = f
	f.Parent = inset == "core" and core or device
	frames[id] = f
end
task.wait(0.3)
local out = { "viewport=" .. tostring(workspace.CurrentCamera.ViewportSize) .. " guiInset=" .. tostring(GuiService:GetGuiInset()) .. " coreSize=" .. tostring(core.AbsoluteSize) .. " devSize=" .. tostring(device.AbsoluteSize) }
for _, e in DATA do
	local p, sz = frames[e[1]].AbsolutePosition, frames[e[1]].AbsoluteSize
	table.insert(out, string.format("%s (%d,%d) %dx%d", e[1], p.X, p.Y, sz.X, sz.Y))
end
return table.concat(out, "\n")
