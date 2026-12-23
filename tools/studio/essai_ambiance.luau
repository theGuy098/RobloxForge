--!nocheck
-- Essai Studio (Edit) des particules d'ambiance. Pose, comme le contrôleur, des ParticleEmitter (Enabled = true)
-- construits depuis AmbientParticlesData, dans `_Test_particules_ambiance` (détruit et recréé à chaque appel).
-- Scènes : forge/brasero/fontaine/cheminées d'Anse (ancres recalculées sur les vrais objets de DecorCarte),
-- embruns du port de Mareval, brume + pollen + poussière + lucioles sur un pré. Limite d'Edit : les particules
-- ne se déplacent pas (seules naissances et disparitions sont simulées). Chargement des modules par copie
-- (le cache de require garde l'ancien code).
local RS, W = game:GetService("ReplicatedStorage"), game:GetService("Workspace")
local out = {}
local function log(s) table.insert(out, s) end
local dataSrc, logicSrc = RS.Shared.data.AmbientParticlesData, RS.Shared.logic.AmbientParticles
local dClone = dataSrc:Clone()
dClone.Name = "_Test_AmbientParticlesData"
dClone.Parent = dataSrc.Parent
local lClone = logicSrc:Clone()
lClone.Name = "_Test_AmbientParticles"
lClone.Source = logicSrc.Source:gsub('require%("%.%./data/AmbientParticlesData"%)', "require(script.Parent.Parent.data._Test_AmbientParticlesData)")
lClone.Parent = logicSrc.Parent
local Data, Logic = require(dClone), require(lClone)
dClone:Destroy()
lClone:Destroy()
log("Source Data " .. #dataSrc.Source .. " / Logic " .. #logicSrc.Source)

local old = W:FindFirstChild("_Test_particules_ambiance")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "_Test_particules_ambiance"
folder.Parent = W
local holder = Instance.new("Part")
holder.Anchored, holder.CanCollide, holder.Transparency, holder.Size = true, false, 1, Vector3.one
holder.Position = Vector3.new(0, 5000, 0)
holder.Parent = folder
local function seq(c) local k = {} for _, p in c do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2])) end return NumberSequence.new(k) end
local function col(c) local k = {} for _, p in c do table.insert(k, ColorSequenceKeypoint.new(p[1], Color3.fromRGB(p[2], p[3], p[4]))) end return ColorSequence.new(k) end
local count = 0
local function put(kindId, pos, scale)
	local kind = Logic.kind(kindId)
	for _, d in kind.emitters do
		local at = Instance.new("Attachment")
		at.Parent = holder
		at.WorldPosition = pos + Vector3.new(d.offset[1], d.offset[2], d.offset[3])
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture, e.Rate = d.name, d.texture, d.rate * (scale or 1)
		e.Lifetime, e.Speed = NumberRange.new(d.lifetime[1], d.lifetime[2]), NumberRange.new(d.speed[1], d.speed[2])
		e.SpreadAngle = Vector2.new(d.spread, d.spread)
		e.Size, e.Transparency, e.Color = seq(d.size), seq(d.transparency), col(d.color)
		e.Acceleration = Vector3.new(d.acceleration[1], d.acceleration[2], d.acceleration[3])
		e.LightEmission, e.RotSpeed, e.Rotation = d.lightEmission, NumberRange.new(d.rotSpeed[1], d.rotSpeed[2]), NumberRange.new(0, 360)
		e.LockedToPart, e.Enabled = false, true
		e.Parent = at
		count += 1
	end
end

-- 1. Anse et port : les ancres de la donnée (relevées au rayon depuis des captures).
for _, a in Data.places.anse_aux_mouettes.anchors do put(a.kind, Vector3.new(a.x, a.y, a.z)) end
for _, a in Data.places.port_de_mareval.anchors do put(a.kind, Vector3.new(a.x, a.y, a.z)) end
log("ancres Anse " .. #Data.places.anse_aux_mouettes.anchors .. ", port " .. #Data.places.port_de_mareval.anchors)

-- 2. Pré : brume, pollen, poussière (heure 7), lucioles (heure 23, forcées).
local hit = W:Raycast(Vector3.new(150, 400, 200), Vector3.new(0, -800, 0))
local ground = hit and hit.Position or Vector3.new(150, 20, 200)
log(string.format("pré (150,%.1f,200) matériau %s", ground.Y, hit and hit.Material.Name or "?"))
local ctx = { x = ground.X, z = ground.Z, groundY = ground.Y, hour = 7, material = "Grass", speed = 0, reducedMotion = false, tagged = {}, rateScale = 1 }
for _, hour in { 7, 23 } do
	ctx.hour = hour
	local kf = Logic.kind("fireflies")
	local saved = kf.enabled
	kf.enabled = hour == 23
	local chosen = Logic.select(Logic.candidates(ctx), { slots = 8, allowance = Logic.allowance(400) })
	kf.enabled = saved
	local kinds = {}
	for _, c in chosen do
		local k = c.candidate
		put(c.kind, Vector3.new(k.x, k.y or ground.Y, k.z), Logic.slotRate(c, 1))
		kinds[c.kind] = (kinds[c.kind] or 0) + 1
	end
	local names = {}
	for k, v in kinds do table.insert(names, k .. "x" .. v) end
	log("heure " .. hour .. " : " .. table.concat(names, ", "))
end
put("dust", Vector3.new(ground.X + 6, ground.Y, ground.Z + 4), 1)
log(count .. " émetteurs")

-- 3. Arrêt propre du contrôleur : copie du module, start() puis stop(), connexions vivantes avant/après.
local function find(root, name)
	for _, d in root:GetDescendants() do
		if d.Name == name and d:IsA("ModuleScript") then return d end
	end
end
local src = find(game:GetService("StarterPlayer"), "AmbientParticlesController")
if src then
	local clone = src:Clone()
	clone.Name = "_Test_AmbientParticlesController"
	clone.Parent = src.Parent
	local ok, C = pcall(require, clone)
	clone:Destroy()
	if ok then
		C.start()
		local running = C.status()
		C.stop()
		local stopped = C.status()
		log(string.format("controleur : start -> running=%s connexions=%d ; stop -> running=%s connexions=%d", tostring(running.running), running.connections, tostring(stopped.running), stopped.connections))
	else
		log("controleur non charge en Edit : " .. tostring(C))
	end
else
	log("controleur introuvable dans StarterPlayer")
end
return table.concat(out, "\n")
