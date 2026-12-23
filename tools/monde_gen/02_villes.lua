local function _generer()
--@file world/02_villes.luau
local CS = game:GetService("CollectionService")
local Players = game:GetService("Players")
local old = workspace:FindFirstChild("World"); if old then old:Destroy() end
local oldSpawn = workspace:FindFirstChild("SpawnLocation"); if oldSpawn then oldSpawn.Parent = game.ServerStorage end
local World = Instance.new("Folder"); World.Name = "World"; World.Parent = workspace
local rng = Random.new(42)
local C = Color3.fromRGB
local M = Enum.Material
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = {workspace.Terrain}; rp.IgnoreWater = true
local function ground(x, z) local h = workspace:Raycast(Vector3.new(x,600,z), Vector3.new(0,-800,0), rp); return h and h.Position.Y or 0 end

local function P(parent, cf, size, color, mat, class)
	local p = Instance.new(class or "Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, cf, color, mat
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function model(name, parent) local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m end
local WOOD, STONE, PLASTER = C(78,54,36), C(120,114,104), C(214,200,172)

local function windowAt(m, cf)
	P(m, cf, Vector3.new(2.6,3,0.35), WOOD, M.Wood)
	local g = P(m, cf*CFrame.new(0,0,-0.08), Vector3.new(2,2.4,0.3), C(255,206,128), M.Glass); g.Transparency = 0.25
	P(m, cf*CFrame.new(0,0,-0.26), Vector3.new(0.18,2.4,0.1), WOOD, M.Wood)
	P(m, cf*CFrame.new(0,0,-0.26), Vector3.new(2,0.18,0.1), WOOD, M.Wood)
	P(m, cf*CFrame.new(0,-1.7,-0.3), Vector3.new(3,0.3,0.8), WOOD, M.WoodPlanks)
end

-- Maison a colombages. cf : centre au sol, face avant = -Z.
local function house(parent, x, z, yaw, w, d, floors, roof, roofMat, name)
	local m = model(name or "Maison", parent)
	local y = -1e9
	local turn = CFrame.Angles(0, math.rad(yaw), 0)
	for _, s in {{-1,-1},{1,-1},{-1,1},{1,1},{0,0}} do
		local o = turn:VectorToWorldSpace(Vector3.new(s[1]*w/2, 0, s[2]*d/2))
		y = math.max(y, ground(x+o.X, z+o.Z))
	end
	local cf = CFrame.new(x, y, z) * turn
	local tint = rng:NextNumber(-0.06, 0.06)
	local wall = Color3.new(math.clamp(PLASTER.R+tint,0,1), math.clamp(PLASTER.G+tint*0.7,0,1), math.clamp(PLASTER.B+tint*0.3,0,1))
	local H = floors * 7.5
	P(m, cf*CFrame.new(0,-2.5,0), Vector3.new(w+1.2,7,d+1.2), STONE, M.Cobblestone)
	P(m, cf*CFrame.new(0,1+H/2,0), Vector3.new(w,H,d), wall, M.Plaster)
	for _, sx in {-1,1} do
		for _, sz in {-1,1} do P(m, cf*CFrame.new(sx*w/2,1+H/2,sz*d/2), Vector3.new(0.9,H,0.9), WOOD, M.Wood) end
	end
	for f = 0, floors do
		P(m, cf*CFrame.new(0,1+f*7.5,0), Vector3.new(w+0.7,0.6,d+0.7), WOOD, M.Wood)
	end
	local door = rng:NextInteger(-1,1) * (w/2 - 4)
	P(m, cf*CFrame.new(door,4.3,-d/2-0.15), Vector3.new(4,6.6,0.5), WOOD, M.Wood)
	P(m, cf*CFrame.new(door,4.1,-d/2-0.35), Vector3.new(3.2,6,0.3), C(104,70,44), M.WoodPlanks)
	P(m, cf*CFrame.new(door+1,4,-d/2-0.6), Vector3.new(0.3,0.3,0.3), C(60,60,64), M.Metal)
	P(m, cf*CFrame.new(door,0.4,-d/2-1.4), Vector3.new(5,0.8,2.2), STONE, M.Slate)
	for f = 0, floors-1 do
		for wx = -w/2+3.5, w/2-3.5, 6 do
			if not (f == 0 and math.abs(wx-door) < 4) then windowAt(m, cf*CFrame.new(wx,5+f*7.5,-d/2-0.15)) end
			windowAt(m, cf*CFrame.new(wx,5+f*7.5,d/2+0.15)*CFrame.Angles(0,math.pi,0))
		end
		for _, s in {-1,1} do
			windowAt(m, cf*CFrame.new(s*(w/2+0.15),5+f*7.5,0)*CFrame.Angles(0,-s*math.pi/2,0))
			P(m, cf*CFrame.new(s*(w/2+0.1),4.7+f*7.5,d/4)*CFrame.Angles(math.rad(38),0,0), Vector3.new(0.35,8.4,0.5), WOOD, M.Wood)
		end
	end
	local rh = d * rng:NextNumber(0.42, 0.56)
	local top = 1 + H + 0.3
	local th = math.atan(rh/(d/2))
	local len = math.sqrt(rh^2 + (d/2)^2)
	for _, s in {-1,1} do
		P(m, cf*CFrame.new(0,top+rh/2,s*d/4)*CFrame.Angles(s*th,0,0)*CFrame.new(0,0.45,s*0.7), Vector3.new(w+2.8,0.7,len+1.8), roof, roofMat)
		P(m, cf*CFrame.new(0,top+rh/2,s*d/4)*CFrame.Angles(0, s>0 and math.pi or 0, 0), Vector3.new(w-0.3,rh,d/2), wall, M.Plaster, "WedgePart")
	end
	P(m, cf*CFrame.new(0,top+rh+0.55,0), Vector3.new(w+3,0.7,1.2), WOOD, M.Wood)
	local cx = rng:NextNumber(-w/3, w/3)
	P(m, cf*CFrame.new(cx,top+rh*0.75,d/5), Vector3.new(2,rh,2), STONE, M.Brick)
	return m, cf
end

local function lamp(parent, x, z)
	local y = ground(x,z); local m = model("Lanterne", parent)
	P(m, CFrame.new(x,y+4,z), Vector3.new(0.6,9,0.6), WOOD, M.Wood)
	P(m, CFrame.new(x+0.9,y+8.2,z), Vector3.new(2,0.3,0.3), WOOD, M.Wood)
	local l = P(m, CFrame.new(x+1.7,y+7.4,z), Vector3.new(0.9,1.2,0.9), C(255,190,100), M.Neon)
	local pl = Instance.new("PointLight"); pl.Color, pl.Range, pl.Brightness = C(255,180,100), 18, 0.8; pl.Parent = l
end
local function barrel(parent, x, z)
	local y = ground(x,z)
	local b = P(parent, CFrame.new(x,y+1.6,z)*CFrame.Angles(0,0,math.pi/2), Vector3.new(3.2,2.4,2.4), C(112,76,46), M.WoodPlanks)
	b.Shape = Enum.PartType.Cylinder
	for _, o in {-1,1} do local r = P(parent, b.CFrame*CFrame.new(o,0,0), Vector3.new(0.25,2.55,2.55), C(60,60,64), M.Metal); r.Shape = Enum.PartType.Cylinder end
end
local function crate(parent, x, z, s) P(parent, CFrame.new(x,ground(x,z)+s/2,z)*CFrame.Angles(0,rng:NextNumber(0,1.5),0), Vector3.new(s,s,s), C(140,104,66), M.WoodPlanks) end

-- Point d'interaction : l'etiquette et l'invite sont creees au jeu a partir des attributs.
local function station(part, labelKey, tag, promptKey)
	part:SetAttribute("LabelKey", labelKey)
	if promptKey then part:SetAttribute("PromptKey", promptKey) end
	if tag then CS:AddTag(part, tag) end
	part.ModelStreamingMode = nil
end
station = function(part, labelKey, tag, promptKey)
	part:SetAttribute("LabelKey", labelKey)
	if promptKey then part:SetAttribute("PromptKey", promptKey) end
	if tag then CS:AddTag(part, tag) end
end

local function anvil(parent, x, z, yaw)
	local y = ground(x,z); local cf = CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(yaw),0)
	local m = model("PosteForge", parent)
	P(m, cf*CFrame.new(0,0.8,0), Vector3.new(2.4,1.6,2.4), C(94,66,42), M.Wood)
	local a = P(m, cf*CFrame.new(0,2.1,0), Vector3.new(3.4,1,1.6), C(66,66,74), M.Metal)
	P(m, cf*CFrame.new(2.3,2.35,0)*CFrame.Angles(0,math.pi/2,0), Vector3.new(1.1,0.55,1.3), C(66,66,74), M.Metal, "WedgePart")
	-- foyer
	P(m, cf*CFrame.new(-6,1.5,1), Vector3.new(4,3,4), STONE, M.Brick)
	local e = P(m, cf*CFrame.new(-6,3.1,1), Vector3.new(2.6,0.3,2.6), C(255,110,40), M.Neon)
	local f = Instance.new("Fire"); f.Size, f.Heat = 4, 7; f.Parent = e
	local pl = Instance.new("PointLight"); pl.Color, pl.Range, pl.Brightness = C(255,130,60), 20, 1.4; pl.Parent = e
	P(m, cf*CFrame.new(-6,9,2.6), Vector3.new(2,12,2), STONE, M.Brick)
	-- auvent
	for _, s in {{-9,-4},{4,-4},{-9,5},{4,5}} do P(m, cf*CFrame.new(s[1],4.5,s[2]), Vector3.new(0.7,9,0.7), WOOD, M.Wood) end
	P(m, cf*CFrame.new(-2.5,9.4,0.5)*CFrame.Angles(math.rad(8),0,0), Vector3.new(15.5,0.5,11.5), C(62,58,58), M.Slate)
	station(a, "forge_title", "Forge")
end
local function bench(parent, x, z, yaw)
	local y = ground(x,z); local cf = CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(yaw),0)
	local m = model("PosteAtelier", parent)
	local top = P(m, cf*CFrame.new(0,2.6,0), Vector3.new(6,0.5,3), C(140,104,66), M.WoodPlanks)
	for _, s in {{-2.6,-1.1},{2.6,-1.1},{-2.6,1.1},{2.6,1.1}} do P(m, cf*CFrame.new(s[1],1.2,s[2]), Vector3.new(0.5,2.4,0.5), WOOD, M.Wood) end
	for i = -2, 2, 2 do P(m, cf*CFrame.new(i,3.2,rng:NextNumber(-0.5,0.5)), Vector3.new(0.8,0.7,0.8), C(90+i*20,120,110), M.Glass) end
	P(m, cf*CFrame.new(0,0.9,0), Vector3.new(4.6,0.3,2), WOOD, M.WoodPlanks)
	station(top, "craft_station_name", "Workstation")
end
local function stall(parent, x, z, yaw, cloth)
	local y = ground(x,z); local cf = CFrame.new(x,y,z)*CFrame.Angles(0,math.rad(yaw),0)
	local m = model("Etal", parent)
	local counter = P(m, cf*CFrame.new(0,1.7,0), Vector3.new(8,3.4,2.4), C(120,86,54), M.WoodPlanks)
	for _, s in {-4,4} do
		P(m, cf*CFrame.new(s,4,-1.2), Vector3.new(0.4,8,0.4), WOOD, M.Wood)
		P(m, cf*CFrame.new(s,4.5,3.5), Vector3.new(0.4,9,0.4), WOOD, M.Wood)
	end
	for i = 0, 5 do P(m, cf*CFrame.new(-3.75+i*1.5,8.5,1.1)*CFrame.Angles(math.rad(-12),0,0), Vector3.new(1.5,0.25,6.2), i%2==0 and cloth or C(222,210,184), M.Fabric) end
	for i = -3, 3, 1.5 do local f = P(m, cf*CFrame.new(i,3.8,0), Vector3.new(0.7,0.8,0.7), Color3.fromHSV(rng:NextNumber(),0.55,0.75), M.Glass); f.Shape = Enum.PartType.Ball end
	station(counter, "potion_shop_name", "PotionShop")
end

local function npc(parent, x, z, yaw, shirt, pants, hair, labelKey, tag, promptKey)
	local d = Instance.new("HumanoidDescription")
	local skin = C(214,170,134)
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	d.TorsoColor, d.LeftLegColor, d.RightLegColor = shirt, pants, pants
	local ok, m = pcall(Players.CreateHumanoidModelFromDescription, Players, d, Enum.HumanoidRigType.R15)
	if not ok then warn(m) return end
	m.Name = labelKey
	local y = ground(x,z)
	m:PivotTo(CFrame.new(x,y+3.1,z)*CFrame.Angles(0,math.rad(yaw),0))
	local root = m.PrimaryPart
	root.Anchored = true
	local h = m:FindFirstChildOfClass("Humanoid"); h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, s in m:GetDescendants() do if s:IsA("LuaSourceContainer") then s:Destroy() end end
	m.Parent = parent
	local head = m:FindFirstChild("Head")
	if head then P(m, head.CFrame*CFrame.new(0,0.45,0.1), Vector3.new(1.35,0.6,1.35), hair, M.Fabric) end
	station(root, labelKey, tag, promptKey)
end

local ROOF1, ROOF2, ROOF3 = C(128,60,44), C(56,82,98), C(62,58,58)
local S = M.RoofShingles

-- 1. Anse-aux-Mouettes (depart)
local anse = model("AnseAuxMouettes", World)
for _, h in {
	{-52,262,-75,15,12,1},{-48,296,-110,13,11,2},{-14,318,175,16,12,1},{26,310,160,12,11,1},
	{58,286,105,14,12,2},{62,214,80,13,11,1},{-8,176,12,14,11,1},{-78,232,-95,12,10,1},
	{40,170,-25,12,10,1},{-58,330,-140,12,10,1},
} do house(anse, h[1],h[2],h[3],h[4],h[5],h[6], ROOF1:Lerp(C(150,98,56), rng:NextNumber()), S) end
local _, guild = house(anse, -52,196,-50, 24,15,2, C(104,48,40), S, "MaisonDeGuilde")
for _, o in {-8,8} do
	local b = P(anse, guild*CFrame.new(o,11,-8.1), Vector3.new(3,7,0.2), C(46,78,70), M.Fabric)
	P(anse, b.CFrame*CFrame.new(0,3.7,0), Vector3.new(3.6,0.35,0.5), C(180,148,76), M.Metal)
end
npc(anse, -34,213, -135, C(52,72,66), C(50,40,34), C(150,150,150), "npc_guild_master")
stall(anse, 26,244, 90, C(150,54,46)); npc(anse, 29.5,244, 90, C(118,84,52), C(60,54,46), C(70,44,28), "npc_merchant")
anvil(anse, -22,268, -90); npc(anse, -22,273, 0, C(86,56,40), C(48,46,46), C(40,30,24), "npc_smith")
bench(anse, 22,272, 90)
-- puits
local wy = ground(14,222)
local ring = P(anse, CFrame.new(14,wy+1.2,222)*CFrame.Angles(0,0,math.pi/2), Vector3.new(2.6,7,7), STONE, M.Cobblestone); ring.Shape = Enum.PartType.Cylinder
local wat = P(anse, CFrame.new(14,wy+2.55,222)*CFrame.Angles(0,0,math.pi/2), Vector3.new(0.1,5.4,5.4), C(46,92,104), M.Glass); wat.Shape = Enum.PartType.Cylinder
for _, o in {-3,3} do P(anse, CFrame.new(14+o,wy+5,222), Vector3.new(0.5,6,0.5), WOOD, M.Wood) end
for _, s in {-1,1} do P(anse, CFrame.new(14,wy+8.6,222+s*1.3)*CFrame.Angles(s*math.rad(32),0,0), Vector3.new(8,0.4,3.4), ROOF1, S) end
for _, p in {{-16,244},{14,262},{-4,206},{30,224},{-34,290},{-44,356},{20,150}} do lamp(anse,p[1],p[2]) end
for i = 1, 8 do barrel(anse, 34+rng:NextNumber(-3,3), 252+i*1.7) crate(anse, -30+rng:NextNumber(-3,3), 252+rng:NextNumber(-3,3), rng:NextNumber(1.6,2.8)) end

-- 2. Port de Mareval
local port = model("PortDeMareval", World)
for _, h in {
	{-690,600,-60,16,12,2},{-676,646,-90,14,11,1},{-648,572,-15,18,12,2},{-606,578,10,13,11,1},
	{-560,594,45,15,12,2},{-548,642,92,12,11,1},{-702,556,-45,12,10,1},{-590,538,20,16,12,1},{-722,622,-80,13,10,2},
} do house(port, h[1],h[2],h[3],h[4],h[5],h[6], ROOF2:Lerp(C(70,104,104), rng:NextNumber()), S) end
house(port, -592,628,60, 18,14,2, C(74,58,88), S, "Librairie")
npc(port, -606,636, 60, C(84,62,128), C(44,40,60), C(200,200,205), "shop_npc_name", "ClassShop", "shop_prompt_action")
stall(port, -644,628, -60, C(46,86,110)); npc(port, -647,630, -60, C(60,90,110), C(52,48,44), C(110,60,30), "npc_merchant")
local shore = 640
while shore < 960 and ground(-640,shore) > 0.5 do shore += 4 end
local function plank(x, z, sx, sz) P(port, CFrame.new(x,2.6,z), Vector3.new(sx,0.8,sz), C(122,92,62), M.WoodPlanks) end
plank(-640, shore+30, 14, 90)
plank(-612, shore+64, 44, 12)
for z = shore-10, shore+72, 14 do for _, o in {-6.5,6.5} do P(port, CFrame.new(-640+o,-6,z), Vector3.new(1.4,20,1.4), WOOD, M.Wood) end end
for i = 1, 7 do P(port, CFrame.new(-634.5,3.9,shore+i*9), Vector3.new(1.6,1.8,1.6), C(112,76,46), M.WoodPlanks) end
-- navire des Passeurs
local ship = model("NavireDesPasseurs", port)
local sc = CFrame.new(-570, 3, shore+66)
local HULL = C(86,58,38)
P(ship, sc, Vector3.new(36,8,18), HULL, M.WoodPlanks)
P(ship, sc*CFrame.new(0,4.3,0), Vector3.new(35,0.6,17), C(140,108,74), M.WoodPlanks)
P(ship, sc*CFrame.new(25,0,4.5)*CFrame.Angles(0,math.rad(-90),0), Vector3.new(9,8,14), HULL, M.WoodPlanks, "WedgePart").CFrame = sc*CFrame.new(25,0,4.5)*CFrame.Angles(0,math.rad(-90),0)
P(ship, sc*CFrame.new(-23,3,0), Vector3.new(10,14,18), HULL, M.WoodPlanks)
for _, s in {-1,1} do P(ship, sc*CFrame.new(0,5.8,s*8.7), Vector3.new(36,2.4,0.7), HULL, M.Wood) end
for _, mx in {-6,11} do
	P(ship, sc*CFrame.new(mx,26,0), Vector3.new(1.3,44,1.3), WOOD, M.Wood)
	for _, yy in {{38,18},{24,24}} do
		P(ship, sc*CFrame.new(mx,yy[1]+5,0), Vector3.new(0.7,0.7,yy[2]+3), WOOD, M.Wood)
		P(ship, sc*CFrame.new(mx+0.9,yy[1]-0.5,0), Vector3.new(0.3,10,yy[2]), C(224,214,190), M.Fabric)
	end
end
-- phare
local ly = ground(-728,690)
for i = 0, 5 do local c = P(port, CFrame.new(-728,math.max(ly,2)+4+i*8,690)*CFrame.Angles(0,0,math.pi/2), Vector3.new(8,14-i*1.3,14-i*1.3), i%2==0 and PLASTER or C(142,62,50), M.Brick); c.Shape = Enum.PartType.Cylinder end
local beacon = P(port, CFrame.new(-728,math.max(ly,2)+52,690), Vector3.new(5,5,5), C(255,214,130), M.Neon)
local bl = Instance.new("PointLight"); bl.Range, bl.Brightness, bl.Color = 60, 2, C(255,214,130); bl.Parent = beacon
for _, p in {{-632,610},{-650,660},{-610,600},{-640,shore-6}} do lamp(port,p[1],p[2]) end
for i = 1, 10 do barrel(port, -660+rng:NextNumber(-6,6), 668+rng:NextNumber(-8,8)) crate(port, -618+rng:NextNumber(-7,7), 664+rng:NextNumber(-6,6), rng:NextNumber(1.8,3.2)) end

-- 3. Brechemoulin (cite de forge)
local city = model("Brechemoulin", World)
for _, h in {
	{372,-690,-70,14,11,2},{366,-734,-95,13,11,1},{382,-778,-125,15,12,2},{428,-800,180,14,11,1},
	{478,-790,150,16,12,2},{506,-742,100,13,11,2},{498,-692,70,15,12,1},{462,-658,20,12,10,2},
	{352,-648,-50,12,10,1},{420,-756,175,12,10,2},{470,-736,115,12,10,1},
} do house(city, h[1],h[2],h[3],h[4],h[5],h[6], ROOF3:Lerp(C(96,70,58), rng:NextNumber()), M.Slate) end
house(city, 392,-712,90, 26,16,2, ROOF3, M.Slate, "GuildeDesEnclumes")
anvil(city, 424,-708, 180); anvil(city, 424,-730, 0); bench(city, 452,-720, 90)
npc(city, 424,-702, 0, C(110,52,36), C(46,44,44), C(160,80,40), "npc_smith")
stall(city, 448,-694, 45, C(110,80,40))
-- rempart avec portes sur la route
local center = Vector2.new(430,-720)
for i = 0, 47 do
	local a = i/48*math.pi*2
	local x, z = center.X + math.cos(a)*122, center.Y + math.sin(a)*122
	local gate = (Vector2.new(x,z)-Vector2.new(354,-626)).Magnitude < 22
	if not gate then
		local gy = ground(x,z)
		local cf = CFrame.lookAt(Vector3.new(x,gy+5,z), Vector3.new(center.X,gy+5,center.Y))
		P(city, cf, Vector3.new(16.4,16,4), STONE, M.Cobblestone)
		for _, o in {-5,0,5} do P(city, cf*CFrame.new(o,9,0), Vector3.new(2.6,2.4,4.2), STONE, M.Cobblestone) end
		if i % 6 == 0 then
			P(city, cf*CFrame.new(0,5,0), Vector3.new(9,26,9), C(106,100,92), M.Brick)
			P(city, cf*CFrame.new(0,20,0), Vector3.new(11,4,11), ROOF3, M.Slate)
		end
	end
end
-- moulin
local mx, mz = 600,-640
local my = ground(mx,mz)
for i = 0, 4 do local c = P(city, CFrame.new(mx,my+4+i*7,mz)*CFrame.Angles(0,0,math.pi/2), Vector3.new(7.2,18-i*2,18-i*2), PLASTER, M.Plaster); c.Shape = Enum.PartType.Cylinder end
local cap = P(city, CFrame.new(mx,my+39,mz), Vector3.new(11,11,11), ROOF1, S); cap.Shape = Enum.PartType.Ball
local sails = model("AilesDuMoulin", city)
local hub = CFrame.new(mx,my+33,mz+8.5)
for i = 0, 3 do
	local r = hub*CFrame.Angles(0,0,i*math.pi/2+0.5)
	P(sails, r*CFrame.new(0,10,0), Vector3.new(0.8,20,0.5), WOOD, M.Wood)
	P(sails, r*CFrame.new(2.3,12,0.1), Vector3.new(4,15,0.2), C(222,210,184), M.Fabric)
end
for _, p in {{412,-688},{446,-742},{404,-740},{366,-640},{344,-630}} do lamp(city,p[1],p[2]) end
for i = 1, 8 do barrel(city, 408+rng:NextNumber(-4,4), -694+rng:NextNumber(-4,4)) crate(city, 446+rng:NextNumber(-5,5), -756+rng:NextNumber(-5,5), rng:NextNumber(1.8,3)) end

-- apparition
local sy = ground(0,232)
local spawn = Instance.new("SpawnLocation")
spawn.Name, spawn.Size, spawn.Anchored, spawn.Neutral, spawn.Duration = "Spawn", Vector3.new(10,1,10), true, true, 0
spawn.CFrame = CFrame.new(-2,sy+0.3,232) * CFrame.Angles(0,math.pi,0)
spawn.Material, spawn.Color, spawn.Transparency = M.Slate, STONE, 0
for _, d in spawn:GetChildren() do d:Destroy() end
spawn.Parent = World
World:SetAttribute("IntroPosition", Vector3.new(-2, sy+2.6, 250))
return string.format("parts=%d shore=%d", #World:GetDescendants(), shore)

end
local _r = _generer()
return _r
