--!strict
-- Lot 13 : garde-fou du budget de triangles visibles depuis une ville (cycle 2).
-- Mesure, pour chaque ville et 8 caps, les triangles des modèles dans un cône horizontal de 100 degrés
-- jusqu'à 400 studs. Tant que le pire cône dépasse BUDGET : retire du dossier DecorNature, ou renvoie à sa place
-- d'origine (attribut OrigCF) un arbre relocalisé par 09, en commençant par le plus lointain du cône. Déterministe. Ne touche ni aux villes, ni aux repères.
-- À lancer APRÈS 09, 10 et 11 ; puis 12_controle_cycle2.luau pour la preuve.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local BUDGET = 250000 -- triangles visibles au plus depuis une ville (consigne du coordinateur)
local MAX_DIST = 400 -- studs : au-delà, brume et LOD automatique
local HALF_ANGLE = 50 -- demi-angle horizontal du cône de vue (degrés)
local HEADINGS = { 0, 45, 90, 135, 180, 225, 270, 315 }
local REMOVE_PER_PASS = 4
local MAX_PASSES = 600
local TOWNS: { { any } } = {
	{ "Anse-aux-Mouettes", Vector3.new(0, 0, 250) },
	{ "Port de Mareval", Vector3.new(-620, 0, 650) },
	{ "Brèchemoulin", Vector3.new(434, 0, -720) },
}

local world = Workspace:WaitForChild("World")
local nature = world:FindFirstChild("DecorNature")
local roots: { Instance } = {}
for _, n in
	{ "Vegetation", "DecorCarte", "DecorNature", "DecorReperes", "DecorPort", "RetouchesCarte" }
do
	local f = world:FindFirstChild(n)
	if f then
		table.insert(roots, f)
	end
end

local function worstCone(): (number, any?, number)
	local worst, wt, wh = 0, nil, 0
	for _, t in TOWNS do
		for _, h in HEADINGS do
			local tris = Lib.visibleTris(t[2], h, HALF_ANGLE, MAX_DIST, roots)
			if tris > worst then
				worst, wt, wh = tris, t, h
			end
		end
	end
	return worst, wt, wh
end

local function perTown(): string
	local out: { string } = {}
	for _, t in TOWNS do
		local w400, w600 = 0, 0
		for _, h in HEADINGS do
			w400 = math.max(w400, Lib.visibleTris(t[2], h, HALF_ANGLE, MAX_DIST, roots))
			w600 = math.max(w600, Lib.visibleTris(t[2], h, HALF_ANGLE, 600, roots))
		end
		table.insert(out, string.format("%s d400=%d d600=%d", t[1] :: string, w400, w600))
	end
	return table.concat(out, " | ")
end

local vegetation = world:FindFirstChild("Vegetation")
local MOVED_MIN = 1 -- studs : un arbre déplacé de plus que cela par 09 est « relocalisé »

type Cand = { m: Model, d: number, moved: boolean }
local function pivotXZ(m: Model): (number, number)
	local pos = (m:GetAttribute("DecorCenter") :: Vector3?) or m:GetPivot().Position
	return pos.X, pos.Z
end

-- Habitants (NpcHabitantsLocaux.lua) et rondes : on libère ces disques de toute nature ajoutée par 09.
local NPC_SPOTS: { { number } } = {
	{ 584, -652, 9 },
	{ -10, 234.5, 4 },
	{ -12, 247, 4 },
	{ -640, 859, 8 },
	{ -620, 848, 5 },
}
local freed = 0
local function inNpc(p: Vector3, extra: number): boolean
	for _, n in NPC_SPOTS do
		if (Vector3.new(p.X, 0, p.Z) - Vector3.new(n[1], 0, n[2])).Magnitude < n[3] + extra then
			return true
		end
	end
	return false
end
if nature then
	for _, m in nature:GetChildren() do
		if
			m:IsA("Model")
			and inNpc((m:GetAttribute("DecorCenter") :: Vector3?) or m:GetPivot().Position, 2)
		then
			m:Destroy()
			freed += 1
		end
	end
end
local veg0 = world:FindFirstChild("Vegetation")
if veg0 then
	for _, m in veg0:GetChildren() do
		local orig = m:GetAttribute("OrigCF") :: CFrame?
		if m:IsA("Model") and orig and inNpc(m:GetPivot().Position, 4) then
			m:PivotTo(orig)
			freed += 1
		end
	end
end

local before = worstCone()
local beforeTowns = perTown()
local removed, returned, passes = 0, 0, 0
local removedTris = 0
while passes < MAX_PASSES do
	local worst, town, heading = worstCone()
	if worst <= BUDGET or not town then
		break
	end
	local origin = town[2] :: Vector3
	local hx, hz = math.sin(math.rad(heading)), -math.cos(math.rad(heading))
	local cosLimit = math.cos(math.rad(HALF_ANGLE))
	local cands: { Cand } = {}
	local function consider(m: Model, moved: boolean)
		local x, z = pivotXZ(m)
		local dx, dz = x - origin.X, z - origin.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d <= MAX_DIST and d > 1 and (dx * hx + dz * hz) / d >= cosLimit then
			table.insert(cands, { m = m, d = d, moved = moved })
		end
	end
	if nature then
		for _, m in nature:GetChildren() do
			if m:IsA("Model") then
				consider(m, false)
			end
		end
	end
	if vegetation then
		for _, m in vegetation:GetChildren() do
			local orig = m:GetAttribute("OrigCF") :: CFrame?
			if m:IsA("Model") and orig then
				local p = m:GetPivot().Position
				if
					(Vector3.new(p.X, 0, p.Z) - Vector3.new(orig.X, 0, orig.Z)).Magnitude
					> MOVED_MIN
				then
					consider(m, true)
				end
			end
		end
	end
	if #cands == 0 then
		break
	end
	table.sort(cands, function(a, b)
		return a.d > b.d
	end)
	for i = 1, math.min(REMOVE_PER_PASS, #cands) do
		local c = cands[i]
		if c.moved then
			c.m:PivotTo(c.m:GetAttribute("OrigCF") :: CFrame) -- retour à la place d'origine : coût inchangé par rapport à avant le cycle
			returned += 1
		else
			removedTris += (c.m:GetAttribute("Tris") :: number?) or 0
			c.m:Destroy()
			removed += 1
		end
	end
	passes += 1
end
local after, atTown, atHeading = worstCone()
return string.format(
	"%d éléments retirés près des habitants ; budget %d : pire cône avant %d, après %d (%s, cap %d) ; %d modèles DecorNature retirés (%d triangles), %d arbres relocalisés renvoyés à leur place d'origine, %d passes\navant : %s\naprès : %s",
	freed,
	BUDGET,
	before,
	after,
	if atTown then atTown[1] :: string else "-",
	atHeading,
	removed,
	removedTris,
	returned,
	passes,
	beforeTowns,
	perTown()
)
