--!nocheck
-- Essai Studio (Edit) du cycle 3, à lancer sous verrou (tools/verrou_studio.sh prendre particules), puis
-- tools/studio/essai_textures_moments_fin.luau pour tout détruire.
-- 1. Identifiants VIDES : chaque sorte de FxParticles garde exactement sa texture du moteur, sans planche
--    animée, et les quatre sortes « dessinées seulement » n'émettent rien (aucun émetteur créé).
-- 2. Identifiants REMPLIS (valeur fictive, remise à vide ensuite) : les textures changent, feu et poussière
--    passent en Grid4x4, les quatre sortes émettent.
-- 3. Scène (plateforme à y = 400) : le plan de chacun des six moments (PlayerMoments.plan) est rejoué avec
--    les mêmes appels que PlayerMomentsController, puis les émetteurs sont figés (TimeScale = 0).
-- Les modules clients sont clonés (copie du dossier controllers) : le cache de require garde l'ancien code.
-- Les identifiants fictifs sont posés sur ReplicatedStorage.Shared (pas sur une copie d'un autre agent).
-- Limite d'Edit : les particules ne se déplacent pas et naissent transparentes : captures presque vides.
local RS, W, SS = game:GetService("ReplicatedStorage"), game:GetService("Workspace"), game:GetService("ServerStorage")
local out = {}
local function log(s) table.insert(out, s) end
local old = W:FindFirstChild("_Test_particules_c3")
if old then old:Destroy() end
local oldSS = SS:FindFirstChild("_Test_particules_c3_code")
if oldSS then oldSS:Destroy() end
local scene = Instance.new("Folder"); scene.Name = "_Test_particules_c3"; scene.Parent = W
local codeHolder = Instance.new("Folder"); codeHolder.Name = "_Test_particules_c3_code"; codeHolder.Parent = SS
local controllersSrc = nil
for _, d in game:GetDescendants() do
	if d:IsA("ModuleScript") and d.Name == "FxParticles" and not d:IsDescendantOf(codeHolder) then controllersSrc = d.Parent.Parent break end
end
local n = 0
local function fresh()
	n += 1
	local c = controllersSrc:Clone(); c.Name = "c" .. n; c.Parent = codeHolder
	local pool = require(c.VfxPool); pool.folder().Parent = scene
	return c, pool, require(c.combat.FxParticles)
end
local function hostsOf(pool)
	local list = {}
	for _, d in pool.folder():GetDescendants() do if d:IsA("ParticleEmitter") then table.insert(list, d) end end
	return list
end
local VT = require(RS.Shared.data.VfxTextures)
local KINDS = { "flash", "ring", "groundRing", "axisRing", "sigil", "spark", "glint", "mote", "dust", "fire", "chip", "gather" }
local CUSTOM = { "crack", "shards", "speed", "vortex" }
local OLD = { flash = "explosion01_implosion_main.dds", ring = "explosion01_shockwave_main.dds", groundRing = "explosion01_shockwave_main.dds", axisRing = "explosion01_shockwave_main.dds", sigil = "forcefield_vortex_main.dds", spark = "sparkles_main.dds", glint = "sparkles_main.dds", mote = "explosion01_implosion_main.dds", dust = "smoke_main.dds", fire = "explosion01_core_main.dds", chip = "SquareParticle.png", gather = "sparkles_main.dds" }
local function burstAll(fx, pool, kinds)
	local res = {}
	for _, k in kinds do
		local before = #hostsOf(pool)
		local ok, err = pcall(fx.burst, k, 1, { position = Vector3.new(0, 5000, 0), color = Color3.new(1, 1, 1), size = 2, life = 0.3, own = true })
		local created = #hostsOf(pool) - before
		local e = if created > 0 then hostsOf(pool)[#hostsOf(pool)] else nil
		res[k] = { ok = ok, err = err, created = created, texture = e and e.Texture, layout = e and e.FlipbookLayout.Name }
	end
	return res
end
local _, p0, f0 = fresh()
local r0 = burstAll(f0, p0, KINDS)
local same = 0
for _, k in KINDS do if r0[k].ok and r0[k].texture == "rbxasset://textures/particles/" .. OLD[k] and r0[k].layout == "None" then same += 1 end end
log(`ids vides : {same}/12 sortes gardent exactement leur texture du moteur et aucune planche`)
local _, p0c, f0c = fresh()
local r0c = burstAll(f0c, p0c, CUSTOM)
local silent = 0
for _, k in CUSTOM do if r0c[k].ok and r0c[k].created == 0 then silent += 1 end end
log(`ids vides : {silent}/4 sortes dessinées-seulement n'émettent rien`)
local snap = {}
for key, e in VT.entries do snap[key] = e.id; e.id = "rbxassetid://123456789" end
local ok3, err3 = pcall(function()
	local _, p1, f1 = fresh()
	local r1 = burstAll(f1, p1, KINDS)
	local changed, flip = 0, {}
	for _, k in KINDS do
		if r1[k].ok and r1[k].texture == "rbxassetid://123456789" then changed += 1 end
		if r1[k].ok and r1[k].layout == "Grid4x4" then table.insert(flip, k) end
	end
	log(`ids remplis (simulés) : {changed}/12 sortes prennent la texture dessinée ; Grid4x4 pour : {table.concat(flip, ",")}`)
	local _, p1c, f1c = fresh()
	local r1c = burstAll(f1c, p1c, CUSTOM)
	local live = 0
	for _, k in CUSTOM do if r1c[k].ok and r1c[k].created > 0 then live += 1 end end
	log(`ids remplis (simulés) : {live}/4 sortes dessinées-seulement émettent`)
end)
for key, id in snap do VT.entries[key].id = id end
if not ok3 then log("ERREUR : " .. tostring(err3)) end
local still = 0
for _, e in VT.entries do if e.id ~= "" then still += 1 end end
log("ids remis à vide : " .. (still == 0 and "oui" or "NON"))
for _, ch in scene:GetChildren() do ch:Destroy() end
for _, ch in codeHolder:GetChildren() do ch:Destroy() end

local c, pool, fx = fresh()
local Plan = require(RS.Shared.logic.PlayerMoments)
local function put(size, pos, color, shape)
	local p = Instance.new("Part"); p.Anchored = true; p.Size = size; p.Position = pos; p.Color = color
	if shape then p.Shape = shape end
	p.Parent = scene
end
put(Vector3.new(60, 1, 14), Vector3.new(0, 399.5, 0), Color3.fromRGB(30, 34, 44))
put(Vector3.new(60, 18, 1), Vector3.new(0, 409, 6), Color3.fromRGB(18, 20, 28))
local moments = { { "levelUp", -20, nil }, { "heal", -12, nil }, { "teleport", -4, nil }, { "questDone", 4, nil }, { "rareLoot", 12, "epique" }, { "critical", 20, nil } }
local function rgb(v) return Color3.fromRGB(v[1], v[2], v[3]) end
for _, m in moments do
	put(Vector3.new(2, 4, 1), Vector3.new(m[2], 402, 0), Color3.fromRGB(120, 125, 135))
	put(Vector3.one * 1.4, Vector3.new(m[2], 404.7, 0), Color3.fromRGB(150, 152, 160), Enum.PartType.Ball)
	local plan = Plan.plan(m[1], false, m[3])
	local main, accent = rgb(plan.color), rgb(plan.accent)
	local root = Vector3.new(m[2], if m[1] == "critical" then 404 else 403, 0)
	local base = if m[1] == "critical" then root else root - Vector3.new(0, 3, 0)
	for _, step in plan.steps do
		local o = { position = base + Vector3.new(0, step.height, 0), color = if step.accent then accent else main, color2 = if step.accent then main else accent, size = step.size, life = step.life, opacity = step.opacity, direction = if step.rise then Vector3.yAxis else nil, speed = step.rise, spread = if step.rise then 8 else nil, gravity = if step.rise then -step.rise * 0.4 else nil, box = if step.box then Vector3.new(step.box[1], step.box[2], step.box[3]) else nil, own = true }
		if step.stream then fx.stream(step.kind, step.count, step.stream, o, nil) else fx.burst(step.kind, step.count, o) end
	end
end
task.wait(0.4)
local frozen = 0
for _, e in hostsOf(pool) do e.TimeScale = 0; frozen += 1 end
log("moments posés : " .. #moments .. ", émetteurs figés : " .. frozen .. ", ledger " .. pool.liveParticles() .. " / " .. pool.particleCap())
return table.concat(out, "\n")
