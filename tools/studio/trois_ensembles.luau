--!nocheck
-- Outil Studio de l'agent « equipement » (mode Edit), cycle 4 : trois ensembles d'armure (tissu nature, cuir
-- braise, plaque acier) à côté d'un PNJ garde, les quatre tissus gris (givre, vent, pierre, acier) et l'arc
-- en main à trois décalages. Copies neuves de Shared et de LoadoutService (cache `require`).
-- Détruit Workspace._Test_equipement avant de recréer la scène ; à coller dans execute_luau sous verrou.
local Workspace, Players, RS = game:GetService("Workspace"), game:GetService("Players"), game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
out0 = nil
local TEST = "_Test_equipement"
local old = Workspace:FindFirstChild(TEST)
if old then old:Destroy() end
local folder = Instance.new("Folder"); folder.Name = TEST; folder.Parent = Workspace
local shared = RS.Shared:Clone(); shared.Name = "SharedCopy"; shared.Parent = folder
-- Correctif de sources : seulement si Rojo n'a pas encore synchronisé ArmorBuilder / ArmorMeshPlan.
local function rep(module, old, new)
	local s = module.Source
	local i, j = string.find(s, old, 1, true)
	assert(i, old)
	module.Source = string.sub(s, 1, i - 1) .. new .. string.sub(s, j + 1)
end
local function patch()
	local ab, mp = shared.logic.ArmorBuilder, shared.logic.ArmorMeshPlan
	if string.find(ab.Source, "SHADOW", 1, true) then return "deja a jour" end
	local s = ab.Source
	local i = string.find(s, "-- Palette de chaque thème", 1, true)
	local j = string.find(s, "local materialItems", 1, true)
	local P = function(r, g, b) return string.format("Color3.fromRGB(%d, %d, %d)", r, g, b) end
	local function line(n, a, b2, c) return "\t" .. n .. " = { " .. P(a[1], a[2], a[3]) .. ", " .. P(b2[1], b2[2], b2[3]) .. ", " .. P(c[1], c[2], c[3]) .. " },\n" end
	local pal = "local PALETTE: { [string]: { Color3 } } = {\n"
	for _, e in {
		{ "braise", { 206, 98, 58 }, { 244, 226, 190 }, { 255, 170, 70 } },
		{ "givre", { 116, 198, 228 }, { 236, 246, 252 }, { 170, 230, 255 } },
		{ "foudre", { 228, 196, 70 }, { 250, 240, 200 }, { 255, 245, 140 } },
		{ "ombre", { 122, 98, 170 }, { 226, 214, 240 }, { 190, 120, 255 } },
		{ "lumiere", { 244, 232, 184 }, { 236, 196, 96 }, { 255, 244, 190 } },
		{ "sang", { 190, 62, 72 }, { 244, 220, 200 }, { 255, 100, 100 } },
		{ "vent", { 132, 208, 184 }, { 240, 252, 246 }, { 170, 255, 220 } },
		{ "nature", { 98, 160, 84 }, { 236, 226, 180 }, { 170, 235, 110 } },
		{ "pierre", { 178, 160, 118 }, { 232, 222, 196 }, { 235, 200, 120 } },
		{ "acier", { 120, 140, 170 }, { 226, 232, 242 }, { 190, 215, 255 } },
		{ "arcane", { 104, 100, 200 }, { 222, 218, 246 }, { 160, 190, 255 } },
		{ "venin", { 132, 172, 62 }, { 238, 240, 196 }, { 170, 255, 90 } },
	} do pal ..= line(e[1], e[2], e[3], e[4]) end
	pal ..= "}\nlocal THEME_WEIGHT: { [string]: number } = { plaque = 0.5, cuir = 0.6, tissu = 0.8 }\nlocal SHADOW = 0.62\n\n"
	ab.Source = string.sub(s, 1, i - 1) .. pal .. string.sub(s, j)
	rep(ab, "Color3.fromRGB(125, 132, 148)", "Color3.fromRGB(196, 204, 218)")
	rep(ab, "Color3.fromRGB(110, 76, 50)", "Color3.fromRGB(178, 128, 88)")
	rep(ab, "Color3.fromRGB(200, 192, 170)", "Color3.fromRGB(234, 228, 210)")
	rep(ab, "dark = DARK:Lerp(palette[1], 0.25)", "dark = palette[1]:Lerp(Color3.new(0, 0, 0), 1 - SHADOW)")
	rep(ab, "cloth = palette[1]:Lerp(Color3.new(0, 0, 0), 0.15)", "cloth = palette[1]")
	rep(ab, "Color3.fromRGB(214, 176, 80)", "Color3.fromRGB(236, 206, 120)")
	rep(ab, "Color3.fromRGB(150, 156, 168)", "Color3.fromRGB(178, 186, 200)")
	rep(ab, 'if bone and bone:IsA("BasePart") then\n\t\t\t\tpartFor(', 'local vol = bone and bone:IsA("BasePart") and (spec.size[1] * spec.size[2] * spec.size[3] * bone.Size.X * bone.Size.Y * bone.Size.Z) or 0\n\t\t\tif bone and bone:IsA("BasePart") and not ArmorMeshPlan.isDetail(spec.col, vol) then\n\t\t\t\tpartFor(')
	rep(mp, "FABRIC_LIGHT = 1.8", "FABRIC_LIGHT = 1.3")
	rep(mp, "local TONES = { 1, 0.92, 1.07, 0.96, 1.04 }", "local TONES = { 1, 0.92, 1.07, 0.96, 1.04 }\nlocal STRUCT = { main = true, dark = true, cloth = true }\nfunction ArmorMeshPlan.isDetail(role: string, volume: number): boolean\n\treturn not STRUCT[role] and volume < 0.35\nend")
	return "patche"
end
out0 = patch()
local ArmorBuilder = require(shared.logic.ArmorBuilder)
local Catalog = require(shared.data.WeaponCatalog)
local SKIN = Color3.fromRGB(226, 170, 130)
local function newRig(name, at, yaw)
	local d = Instance.new("HumanoidDescription")
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = SKIN, SKIN, SKIN, SKIN, SKIN, SKIN
	local rig = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	rig.Name = name; rig.Parent = folder; rig:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.rad(yaw or 0), 0)); rig.HumanoidRootPart.Anchored = true
	return rig
end
local function dress(rig, material, nn)
	local count = 0
	for _, slot in { "casque", "plastron", "bottes" } do
		local f = ArmorBuilder.attach(rig, string.format("armure_%s_%s_%02d", material, slot, nn))
		if f then count += #f:GetChildren() end
	end
	return count
end
local out = { patch = out0 }
-- 1. trois ensembles (y = 200)
for i, set in { { "tissu", 8 }, { "cuir", 1 }, { "plaque", 10 } } do
	local rig = newRig(set[1] .. set[2], Vector3.new((i - 1) * 6, 200, 0))
	out[set[1] .. set[2]] = dress(rig, set[1], set[2])
end
-- 2. quatre tissus gris (y = 188)
for i, theme in { { "givre", 2 }, { "vent", 7 }, { "pierre", 9 }, { "acier", 10 } } do
	local rig = newRig("tissu_" .. theme[1], Vector3.new((i - 1) * 6, 188, 0))
	dress(rig, "tissu", theme[2])
end
-- 3. arc en main, trois décalages (y = 176)
local arc
for _, w in Catalog.weapons do if w.id == "arc_10" then arc = w end end
if arc == nil then for _, w in Catalog.weapons do if w.category == "arcs" then arc = w end end end
for i, outward in { "0.6", "0.3", "0" } do
	local lc = SSS.Server.services.LoadoutService:Clone(); lc.Name = "LoadoutCopy" .. i
	lc.Source = string.gsub(lc.Source, 'ReplicatedStorage:WaitForChild%("Shared"%)', "workspace." .. TEST .. ".SharedCopy")
	lc.Source = string.gsub(lc.Source, "arcs = 0%.6", "arcs = " .. outward)
	lc.Parent = folder
	local rig = newRig("arc_" .. outward, Vector3.new((i - 1) * 6, 176, 0))
	rig:SetAttribute("Sheathed", false)
	require(lc).build(rig, arc.id, "commun")
end
out.arc = arc.id
return out
