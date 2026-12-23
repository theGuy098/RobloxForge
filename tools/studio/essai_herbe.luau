--!nocheck
-- Banc d'essai de l'herbe (VEGETATION.md §3) : compare cinq techniques sur le même tapis de touffes. À lancer en Edit, sous
-- verrou. Tout est fabriqué par EditableMesh, rien n'est envoyé. L'appelant fixe MODE et place la caméra avant.
--   "vide" (terrain sans décoration), "terrain", "fixe", "raide" (BulkMoveTo), "os", "editable", "nettoyer"
local MODE = "nettoyer"
local CENTRE = Vector3.new(500, 0, 6950)
local COTE, NB = 16, 7 -- studs par carreau ; carreaux par côté
local TOUFFES, BRINS = 64, 6

local AssetService, RunService, Stats =
	game:GetService("AssetService"), game:GetService("RunService"), game:GetService("Stats")
local vieux = workspace:FindFirstChild("_Test_vegetation")
if vieux then
	vieux:Destroy()
end
workspace.Terrain.Decoration = true
if MODE == "nettoyer" then
	return "propre"
end
workspace.Terrain.Decoration = MODE ~= "vide"
local dossier = Instance.new("Folder")
dossier.Name = "_Test_vegetation"
dossier.Parent = workspace
local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { workspace.Terrain }
local function sol(x, z)
	local r = workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -2500, 0), rayons)
	return if r then r.Position else Vector3.new(x, 0, z)
end

local NOEUDS = COTE // 4
local function maillage(graine, touffes, etendue, avecOs)
	local em, r = AssetService:CreateEditableMesh(), Random.new(graine)
	local os_, vents = {}, {}
	if avecOs then
		for i = 0, NOEUDS - 1 do
			for j = 0, NOEUDS - 1 do
				local c = CFrame.new((i + 0.5) * 4 - COTE / 2, 0, (j + 0.5) * 4 - COTE / 2)
				local n = i * NOEUDS + j + 1
				os_[n] = em:AddBone({ Name = "S" .. n, CFrame = c })
				vents[n] = em:AddBone({ Name = "V" .. n, CFrame = c, ParentId = os_[n] })
			end
		end
	end
	local sommets = {}
	for _ = 1, touffes do
		local cx, cz = r:NextNumber(-0.5, 0.5) * etendue, r:NextNumber(-0.5, 0.5) * etendue
		local ht = r:NextNumber(0.8, 1.5)
		local n = math.clamp((cx + COTE / 2) // 4, 0, NOEUDS - 1) * NOEUDS
			+ math.clamp((cz + COTE / 2) // 4, 0, NOEUDS - 1)
			+ 1
		for _ = 1, BRINS do
			local a, h = r:NextNumber(0, 6.283), ht * r:NextNumber(1.1, 2.0)
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local l = Vector3.new(-d.Z, 0, d.X) * r:NextNumber(0.05, 0.09)
			local p = Vector3.new(cx, -0.25, cz) + d * r:NextNumber(0, 0.35)
			local penche = r:NextNumber(0.15, 0.5) * h
			local pts = {
				{ p - l, 0 },
				{ p + l, 0 },
				{ p + d * penche * 0.35 - l * 0.8 + Vector3.yAxis * h * 0.55, 0.35 },
				{ p + d * penche * 0.35 + l * 0.8 + Vector3.yAxis * h * 0.55, 0.35 },
				{ p + d * penche + Vector3.yAxis * h, 1 },
			}
			local ids, cols = {}, {}
			local nm = em:AddNormal((Vector3.yAxis + d * 0.4).Unit)
			for k, q in pts do
				ids[k] = em:AddVertex(q[1])
				local g = 0.45 + 0.55 * q[2] ^ 0.6
				cols[k] = em:AddColor(Color3.new(g, g, g * 0.9), 1)
				if avecOs then
					em:SetVertexBones(ids[k], { os_[n], vents[n] })
					em:SetVertexBoneWeights(ids[k], { 1 - q[2], q[2] })
				end
				table.insert(sommets, { id = ids[k], p = q[1], w = q[2] })
			end
			for _, t in { { 1, 2, 3 }, { 2, 4, 3 }, { 3, 4, 5 } } do
				local f = em:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]])
				em:SetFaceNormals(f, { nm, nm, nm })
				em:SetFaceColors(f, { cols[t[1]], cols[t[2]], cols[t[3]] })
			end
		end
	end
	return em, sommets
end
local function piece(contenu)
	local p = AssetService:CreateMeshPartAsync(
		contenu,
		{ CollisionFidelity = Enum.CollisionFidelity.Box }
	)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow =
		true, false, false, false, false
	p.Material, p.DoubleSided, p.Color =
		Enum.Material.SmoothPlastic, true, Color3.fromRGB(104, 138, 66)
	return p
end

local etape = function() end
if MODE == "fixe" or MODE == "editable" or MODE == "os" then
	local bases, sommets, ems = {}, {}, {}
	for f = 1, 4 do
		local em, s = maillage(f, TOUFFES, COTE, MODE == "os")
		ems[f], sommets[f] = em, s
		local contenu = Content.fromObject(em)
		if MODE ~= "editable" then
			local _, opaque = AssetService:CreateDataModelContentAsync(contenu)
			contenu = opaque or contenu
		end
		bases[f] = piece(contenu)
		if MODE == "os" then
			for _, b in em:GetBones() do
				local o = Instance.new("Bone")
				o.Name = em:GetBoneName(b)
				local pid = em:GetBoneParent(b)
				if pid == 0 then
					o.CFrame = em:GetBoneCFrame(b)
					o.Parent = bases[f]
				else
					o.Parent = bases[f][em:GetBoneName(pid)]
				end
			end
		end
	end
	local vents = {}
	for i = 0, NB - 1 do
		for j = 0, NB - 1 do
			local x, z = CENTRE.X + (i - NB / 2 + 0.5) * COTE, CENTRE.Z + (j - NB / 2 + 0.5) * COTE
			local p = bases[(i * 3 + j * 5) % 4 + 1]:Clone()
			local g = sol(x, z)
			p.CFrame = CFrame.new(g) * (p.CFrame - p.CFrame.Position)
			p.Parent = dossier
			if MODE == "os" then
				for n = 1, NOEUDS * NOEUDS do
					local s = p:FindFirstChild("S" .. n)
					local w = p.CFrame:PointToWorldSpace(s.CFrame.Position)
					s.Transform = CFrame.new(0, sol(w.X, w.Z).Y - g.Y, 0)
					table.insert(vents, { s["V" .. n], w.X, w.Z })
				end
			end
		end
	end
	if MODE == "os" then
		etape = function(t)
			for _, v in vents do
				local a = 0.45 + 0.35 * math.sin(t * 2.2 - v[2] * 0.12 - v[3] * 0.05)
				v[1].Transform = CFrame.new(a, -a * a * 0.3, a * 0.3)
			end
		end
	elseif MODE == "editable" then
		etape = function(t)
			for f, em in ems do
				local ids, vals = {}, {}
				for k, s in sommets[f] do
					local a = s.w * (0.45 + 0.35 * math.sin(t * 2.2 - s.p.X * 0.12 + f))
					ids[k], vals[k] = s.id, s.p + Vector3.new(a, -a * a * 0.3, a * 0.3)
				end
				em:BatchSetValues(ids, vals)
			end
		end
	end
elseif MODE == "raide" then
	local bases = {}
	for f = 1, 4 do
		local _, opaque =
			AssetService:CreateDataModelContentAsync(Content.fromObject((maillage(f, 4, 3, false))))
		bases[f] = piece(opaque)
	end
	local r, parts, cfs = Random.new(5), {}, {}
	local cote = COTE * NB
	for k = 1, NB * NB * TOUFFES / 4 do
		local g = sol(
			CENTRE.X + r:NextNumber(-0.5, 0.5) * cote,
			CENTRE.Z + r:NextNumber(-0.5, 0.5) * cote
		)
		local p = bases[k % 4 + 1]:Clone()
		p.CFrame = CFrame.new(g)
		p.Parent = dossier
		parts[k], cfs[k] = p, p.CFrame
	end
	etape = function(t)
		local out = {}
		for k, c in cfs do
			out[k] = c
				* CFrame.Angles(0, 0, -0.1 - 0.08 * math.sin(t * 2.2 - c.X * 0.12 - c.Z * 0.05))
		end
		workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

task.wait(1.5)
local cpu, gpu, img, script_, n = 0, 0, 0, 0, 90
for _ = 1, n do
	local dt = RunService.Heartbeat:Wait()
	local t0 = os.clock()
	etape(t0)
	script_ += os.clock() - t0
	img += dt
	cpu += Stats.RenderCPUFrameTime
	gpu += Stats.RenderGPUFrameTime
end
return string.format(
	"%s : %d pièces, image %.1f ms, rendu CPU %.1f, GPU %.1f, script %.2f ms, %d appels, %d k triangles",
	MODE,
	#dossier:GetChildren(),
	img / n * 1000,
	cpu / n * 1000,
	gpu / n * 1000,
	script_ / n * 1000,
	Stats.SceneDrawcallCount,
	Stats.SceneTriangleCount // 1000
)
