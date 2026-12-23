local function _generer()
--@file world/03_vegetation.luau
local World = workspace.World
for _, n in {"Vegetation","Ressources","Camps"} do local o = World:FindFirstChild(n); if o then o:Destroy() end end
local function folder(n) local f = Instance.new("Folder"); f.Name = n; f.Parent = World; return f end
local veg, res, camps = folder("Vegetation"), folder("Ressources"), folder("Camps")
local rng = Random.new(7)
local C, M = Color3.fromRGB, Enum.Material
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = {workspace.Terrain}
local function cast(x, z) return workspace:Raycast(Vector3.new(x,600,z), Vector3.new(0,-800,0), rp) end
local TOWNS = { {0,250,130}, {-620,650,150}, {430,-720,145}, {600,-640,30} }
local CAMPS = { {230,200,45,1,10,"monster_gelatin"}, {330,640,45,5,8,"monster_crab"}, {-420,-330,55,12,10,"monster_wolf"} }
local function free(x, z, margin)
	for _, t in TOWNS do if (x-t[1])^2+(z-t[2])^2 < (t[3]+margin)^2 then return false end end
	for _, c in CAMPS do if (x-c[1])^2+(z-c[2])^2 < (c[3]+margin)^2 then return false end end
	return true
end
local function P(parent, cf, size, color, mat, shape, solid)
	local p = Instance.new("Part")
	p.Anchored, p.Material, p.Color = true, mat, color
	if shape then p.Shape = shape end
	p.Size, p.CFrame = size, cf
	p.CanCollide = solid == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = size.Magnitude > 4
	p.Parent = parent
	return p
end
local UP = CFrame.Angles(0,0,math.pi/2)
local function leafy(pos, s, grey)
	local m = Instance.new("Model"); m.Name = "Feuillu"
	P(m, CFrame.new(pos+Vector3.new(0,4.5*s,0))*UP, Vector3.new(11*s,1.7*s,1.7*s), C(86,62,44), M.Wood, Enum.PartType.Cylinder, true)
	local base = grey and C(80,96,78) or C(70,104,48)
	for _, o in {{0,12.5,0,9},{3.2,10.5,1,6.5},{-3,10.8,-1.4,6.8},{0.6,10,-3.2,5.5},{-0.8,15.5,1,5.8}} do
		P(m, CFrame.new(pos+Vector3.new(o[1],o[2],o[3])*s)*CFrame.Angles(rng:NextNumber(0,6),rng:NextNumber(0,6),0), Vector3.one*o[4]*s, base:Lerp(C(118,128,56), rng:NextNumber(0,0.45)), M.Grass, Enum.PartType.Ball)
	end
	m.Parent = veg
end
local function pine(pos, s)
	local m = Instance.new("Model"); m.Name = "Sapin"
	P(m, CFrame.new(pos+Vector3.new(0,4*s,0))*UP, Vector3.new(10*s,1.4*s,1.4*s), C(70,50,36), M.Wood, Enum.PartType.Cylinder, true)
	local col = C(40,72,50):Lerp(C(62,88,56), rng:NextNumber())
	local yaw = rng:NextNumber(0,6)
	for i = 0, 3 do
		local w = (9.5 - i*2)*s
		-- quatre coins formant une pyramide
		for k = 0, 3 do
			local w2 = Instance.new("CornerWedgePart")
			w2.Anchored, w2.CanCollide, w2.Material, w2.Color = true, false, M.Grass, col
			w2.Size = Vector3.new(w/2, 5.2*s, w/2)
			local r = CFrame.new(pos+Vector3.new(0,(7+i*3.2)*s,0))*CFrame.Angles(0,yaw+i*0.5+k*math.pi/2,0)
			w2.CFrame = r*CFrame.new(-w/4,0,w/4)
			w2.Parent = m
		end
	end
	m.Parent = veg
end
local trees, tries = 0, 0
while trees < 750 and tries < 9000 do
	tries += 1
	local x, z
	if trees < 300 then x, z = rng:NextNumber(-750,-150), rng:NextNumber(-750,-60) -- foret grise
	else x, z = rng:NextNumber(-1150,1100), rng:NextNumber(-1150,720) end
	local h = cast(x,z)
	if h and (h.Material == M.Grass or h.Material == M.LeafyGrass) and h.Normal.Y > 0.82 and h.Position.Y < 100 and free(x,z,8) then
		trees += 1
		local s = rng:NextNumber(0.75,1.35)
		if h.Position.Y > 48 or (x < -150 and z < -60 and rng:NextNumber() < 0.65) then pine(h.Position, s) else leafy(h.Position, s, x < -150 and z < -60) end
		if trees % 60 == 0 then task.wait() end
	end
end
local bushes = 0
for i = 1, 2500 do
	if bushes >= 320 then break end
	local x, z = rng:NextNumber(-800,750), rng:NextNumber(-850,700)
	local h = cast(x,z)
	if h and (h.Material == M.Grass or h.Material == M.LeafyGrass) and free(x,z,-30) then
		bushes += 1
		if i % 4 == 0 then
			local s = rng:NextNumber(2,7)
			P(veg, CFrame.new(h.Position+Vector3.new(0,s*0.15,0))*CFrame.Angles(rng:NextNumber(0,6),rng:NextNumber(0,6),rng:NextNumber(0,6)), Vector3.new(s,s*0.7,s*0.85), C(108,106,100), M.Slate, nil, true)
		else
			for k = 1, 2 do
				local s = rng:NextNumber(1.6,3.2)
				P(veg, CFrame.new(h.Position+Vector3.new(rng:NextNumber(-1.5,1.5),s*0.25,rng:NextNumber(-1.5,1.5))), Vector3.one*s, C(66,98,46):Lerp(C(104,122,52),rng:NextNumber()), M.Grass, Enum.PartType.Ball)
			end
		end
	end
end
-- points de recolte : {materiau, x, z, nombre, couleur, type}
local nodes = 0
local function node(matId, kind, x, z, color)
	local h = cast(x,z); if not h or h.Material == M.Water then return end
	local m = Instance.new("Model"); m.Name = "Recolte_"..matId
	local core
	if kind == "ore" then
		core = P(m, CFrame.new(h.Position+Vector3.new(0,1,0))*CFrame.Angles(0.3,rng:NextNumber(0,6),0.2), Vector3.new(4,3,3.5), C(96,92,88), M.Slate, nil, true)
		for k = 1, 4 do P(m, core.CFrame*CFrame.new(rng:NextNumber(-1.8,1.8),rng:NextNumber(0.6,1.7),rng:NextNumber(-1.5,1.5))*CFrame.Angles(rng:NextNumber(),rng:NextNumber(),rng:NextNumber()), Vector3.new(0.8,1.1,0.8), color, M.Metal) end
	elseif kind == "wood" then
		core = P(m, CFrame.new(h.Position+Vector3.new(0,1,0))*CFrame.Angles(0,rng:NextNumber(0,6),0), Vector3.new(7,2,2), color, M.Wood, Enum.PartType.Cylinder, true)
		P(m, core.CFrame*CFrame.new(0.5,1.7,0), Vector3.new(6,1.6,1.6), color, M.Wood, Enum.PartType.Cylinder, true)
	else
		core = P(m, CFrame.new(h.Position+Vector3.new(0,0.7,0)), Vector3.one*1.8, C(76,112,52), M.Grass, Enum.PartType.Ball)
		for k = 1, 6 do P(m, CFrame.new(h.Position+Vector3.new(rng:NextNumber(-1,1),rng:NextNumber(1.2,2),rng:NextNumber(-1,1))), Vector3.one*0.5, color, M.SmoothPlastic, Enum.PartType.Ball) end
	end
	core:SetAttribute("Harvest", kind)
	m.PrimaryPart = core
	m.Parent = res
	nodes += 1
end
for i = 1, 9 do node("minerai", "ore", 300+rng:NextNumber(-50,50), -520+rng:NextNumber(-40,40), C(150,110,80)) end
for i = 1, 9 do node("bois", "wood", -250+rng:NextNumber(-60,60), -140+rng:NextNumber(-50,50), C(112,78,48)) end
for i = 1, 9 do node("herbe", "herb", 110+rng:NextNumber(-50,50), 370+rng:NextNumber(-35,35), C(196,120,190)) end
for _, c in CAMPS do
	local h = cast(c[1],c[2])
	local p = P(camps, CFrame.new(h.Position), Vector3.one, Color3.new(), M.Air)
	p.Transparency, p.CanQuery, p.CanTouch = 1, false, false
	p.Name = c[6]
	p:SetAttribute("Level", c[4]); p:SetAttribute("Count", c[5]); p:SetAttribute("Radius", c[3]); p:SetAttribute("NameKey", c[6])
end
return string.format("arbres=%d buissons/rochers=%d recoltes=%d total=%d", trees, bushes, nodes, #World:GetDescendants())

end
local _r = _generer()
return _r
