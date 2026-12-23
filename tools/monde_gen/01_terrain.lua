local function _generer()
--@file world/01_terrain.luau
-- Relief de la region de depart (3072x3072). Reproductible : bruit a graine fixe.
local T = workspace.Terrain
local HALF, CH, V = 1536, 128, 4
local TOWNS = { {0,250,110,12}, {-620,640,120,5}, {430,-720,150,34} } -- x,z,rayon plat,altitude
local CAMPS = { {230,200,60,13}, {330,640,60,3}, {-420,-330,70,20} }
local ROADS = { {-620,640}, {-420,520}, {-180,380}, {0,250}, {60,20}, {40,-220}, {180,-460}, {430,-720} }
local RIVER = { {820,-1536}, {760,-900}, {860,-300}, {700,200}, {760,560}, {720,900} }

local function segDist(px, pz, line)
	local best, bt, bi = 1e9, 0, 1
	for i = 1, #line - 1 do
		local ax, az, bx, bz = line[i][1], line[i][2], line[i+1][1], line[i+1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px-ax)*dx + (pz-az)*dz) / (dx*dx + dz*dz), 0, 1)
		local d = math.sqrt((px-ax-dx*t)^2 + (pz-az-dz*t)^2)
		if d < best then best, bt, bi = d, t, i end
	end
	return best, bt, bi
end
local function smooth(a, b, x) local t = math.clamp((x-a)/(b-a), 0, 1); return t*t*(3-2*t) end
local function n(x, z, s, o) return math.noise(x/s + o, z/s - o, 0.37) end

local function sample(x, z)
	local h = 18 + n(x,z,420,3.1)*26 + n(x,z,140,7.7)*9 + n(x,z,45,1.3)*2
	-- montagnes au nord, a l'ouest et a l'est
	local edge = math.max(smooth(-950,-1450,z), smooth(-1050,-1500,x), smooth(1100,1500,x))
	h += edge * (95 + math.abs(n(x,z,190,9.2))*190 + n(x,z,60,2.2)*22)
	local road = segDist(x, z, ROADS)
	if road < 40 then
		local calm = 18 + n(x,z,420,3.1)*18
		h = h + (calm - h) * (1 - smooth(10, 40, road))
	end
	for _, c in CAMPS do
		local d = math.sqrt((x-c[1])^2 + (z-c[2])^2)
		h = h + (c[4] - h) * (1 - smooth(c[3], c[3]+60, d))
	end
	for _, t in TOWNS do
		local d = math.sqrt((x-t[1])^2 + (z-t[2])^2)
		h = h + (t[4] - h) * (1 - smooth(t[3], t[3]+110, d))
	end
	local river = segDist(x, z, RIVER)
	h = h + (-8 - h) * (1 - smooth(18, 75, river))
	-- cote sud
	local coast = 730 + n(x,0,260,5.5)*120
	local beach = smooth(coast-130, coast-30, z)
	h = h + (3 - h) * beach * (1 - edge)
	h = h + (-34 - h) * smooth(coast-20, coast+110, z)
	return h, road, river, beach, edge
end

for _, p in {{Enum.Material.Grass,Color3.fromRGB(92,116,62)}, {Enum.Material.Sand,Color3.fromRGB(196,176,134)},
	{Enum.Material.Rock,Color3.fromRGB(112,108,102)}, {Enum.Material.Cobblestone,Color3.fromRGB(128,118,104)},
	{Enum.Material.Ground,Color3.fromRGB(108,86,60)}, {Enum.Material.LeafyGrass,Color3.fromRGB(72,92,56)}} do
	T:SetMaterialColor(p[1], p[2])
end
T:Clear()
local started = os.clock()
local count = 0
for cx = -HALF, HALF-CH, CH do
	for cz = -HALF, HALF-CH, CH do
		local N = CH//V
		local cols, hi, lo = {}, -1e9, 1e9
		for i = 1, N do
			cols[i] = {}
			for k = 1, N do
				local x, z = cx + (i-0.5)*V, cz + (k-0.5)*V
				local h, road, river, beach, edge = sample(x, z)
				local h2 = sample(x + 4, z); local h3 = sample(x, z + 4)
				local slope = math.max(math.abs(h2-h), math.abs(h3-h)) / 4
				local m = Enum.Material.Grass
				if h < 4 or beach > 0.45 then m = Enum.Material.Sand
				elseif road < 6.5 and edge < 0.3 then m = Enum.Material.Cobblestone
				elseif river < 40 then m = Enum.Material.Ground
				elseif slope > 0.85 then m = Enum.Material.Rock
				elseif h > 175 then m = Enum.Material.Snow
				elseif h > 110 then m = Enum.Material.Rock
				elseif road < 10 and edge < 0.3 then m = Enum.Material.Ground
				elseif n(x,z,90,4.4) > 0.22 then m = Enum.Material.LeafyGrass end
				cols[i][k] = {h, m}
				hi, lo = math.max(hi, h), math.min(lo, h)
			end
		end
		local y0 = math.floor((math.min(lo, 0) - 12)/V)*V
		local y1 = math.ceil((math.max(hi, 0) + 8)/V)*V
		local ny = (y1-y0)//V
		local mats, occ = {}, {}
		for i = 1, N do
			mats[i], occ[i] = {}, {}
			for j = 1, ny do
				mats[i][j], occ[i][j] = {}, {}
				local y = y0 + (j-1)*V
				for k = 1, N do
					local h, m = cols[i][k][1], cols[i][k][2]
					local f = math.clamp((h - y)/V, 0, 1)
					if f > 0 then mats[i][j][k], occ[i][j][k] = m, f
					elseif y + V <= 0 then mats[i][j][k], occ[i][j][k] = Enum.Material.Water, 1
					else mats[i][j][k], occ[i][j][k] = Enum.Material.Air, 0 end
				end
			end
		end
		T:WriteVoxels(Region3.new(Vector3.new(cx,y0,cz), Vector3.new(cx+CH,y1,cz+CH)), V, mats, occ)
		count += 1
		if count % 4 == 0 then task.wait() end
	end
end
T.WaterColor = Color3.fromRGB(46, 92, 104)
T.WaterTransparency = 0.5
T.WaterWaveSize = 0.18
T.WaterWaveSpeed = 8
local deco = pcall(function() T.Decoration = true end)
local base = workspace:FindFirstChild("Baseplate")
if base then base.Parent = game.ServerStorage end
return string.format("chunks=%d en %.1fs voxels=%d decoration=%s", count, os.clock()-started, T:CountCells(), tostring(deco))

end
local _r = _generer()
return _r
