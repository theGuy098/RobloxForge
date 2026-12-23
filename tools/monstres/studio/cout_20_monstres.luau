-- Coût côté script de 20 monstres animés à la fois (cas défavorable : 20 modèles des fiches, riggés, le plus de pièces).
-- Mesure, en millisecondes par image pour les 20 monstres : Poses.compute, Gestes.ajouter, ModelAnimator.colle,
-- ModelAnimator.apply, et le total. Compte aussi instances et pièces. Verrou Studio requis (clones dans Workspace).
local N = 20
local IMAGES = 120
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Poses = require(Shared.logic.monstres.Poses)
local Rigs = require(Shared.data.monstres.rigs_fiches)
local sourceGestes = Shared.logic.monstres:FindFirstChild("Gestes")
local copieG = sourceGestes:Clone()
copieG.Parent = sourceGestes.Parent
local Gestes = require(copieG)
copieG:Destroy()
local source = game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator
local copie = source:Clone()
copie.Parent = source.Parent
local ModelAnimator = require(copie)
copie:Destroy()
local mv = RS.MonsterVisuals

local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace

-- Les 20 modèles qui ont le plus de pièces visibles.
local candidats = {}
for id, rig in Rigs do
	local n = 0
	for _, roles in rig.parties do
		for _ in roles do
			n += 1
		end
	end
	table.insert(candidats, { id = id, n = n })
end
table.sort(candidats, function(a, b)
	return a.n > b.n
end)
local monstres = {}
local instances, pieces = 0, 0
for i = 1, N do
	local c = candidats[i]
	local def = Rigs[c.id]
	local model = mv[c.id]:Clone()
	model.Parent = root
	model:PivotTo(CFrame.new(i * 12, 800, 0))
	for _, d in model:GetDescendants() do
		instances += 1
		if d:IsA("BasePart") then
			pieces += 1
		end
	end
	local params = Poses.params(
		def.morphotype,
		{ vitesse = 1, amplitude = 1, posture = 0, style = def.style, allure = def.allure },
		i / N
	)
	table.insert(
		monstres,
		{ model = model, rig = ModelAnimator.new(model), def = def, params = params, x = i * 12 }
	)
end

local temps = { poses = 0, gestes = 0, colle = 0, apply = 0 }
local t0 = os.clock()
for f = 1, IMAGES do
	local t = f / 60
	for _, m in monstres do
		local a = os.clock()
		local anim = if f % 2 == 0 then "marche" else "repos"
		local pose, ech = Poses.compute(m.def.morphotype, anim, t, m.params)
		local b = os.clock()
		pose, ech = Gestes.ajouter(pose, ech, {
			famille = "brouter",
			morphotype = m.def.morphotype,
			cle = anim,
			horloge = t,
			depuisEtat = t,
			cycles = t,
			phase = 0.3,
			statique = false,
			dansEau = false,
		})
		local c = os.clock()
		ModelAnimator.colle(
			m.rig,
			800,
			m.def.morphotype ~= "Volant" and m.def.morphotype ~= "Flottant"
		)
		local d = os.clock()
		ModelAnimator.apply(m.rig, CFrame.new(m.x, 800, 0), pose, ech)
		local e = os.clock()
		temps.poses += b - a
		temps.gestes += c - b
		temps.colle += d - c
		temps.apply += e - d
	end
end
local total = os.clock() - t0
root:Destroy()
return string.format(
	"%d monstres, %d instances, %d pieces ; par image (20 monstres) : poses %.3f ms, gestes %.3f ms, colle %.3f ms, apply %.3f ms, total %.3f ms (%d images)",
	N,
	instances,
	pieces,
	temps.poses / IMAGES * 1000,
	temps.gestes / IMAGES * 1000,
	temps.colle / IMAGES * 1000,
	temps.apply / IMAGES * 1000,
	total / IMAGES * 1000,
	IMAGES
)
