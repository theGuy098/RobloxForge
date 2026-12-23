-- Audit des poses des 38 modèles des fiches (Edit, sans capture) : pour chacun, les 6 poses de la planche (repos,
-- marche G, marche D, préparation du coup, coup reçu, mort), après 8 images de ModelAnimator.colle comme en jeu.
-- Mesure par pose : écart au sol (plus bas - sol), hauteur de la boîte, déplacement maximal d'une pièce (en fraction de la
-- hauteur au repos : un membre arraché ou une pose trop ample dépasse 0,6) et déformation de la boîte (volume / repos).
-- Les clones sont parentés à Workspace._Test_monstres (une pose mesurée sur un modèle hors du DataModel est fausse) :
-- il faut donc le verrou Studio ; le dossier est détruit à la fin.
-- Renvoie un tableau texte trié par gravité.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Poses = require(Shared.logic.monstres.Poses)
local Rigs = require(Shared.data.monstres.rigs_fiches)
-- `require` garde en cache l'ancien code d'un module déjà chargé dans cette session de Studio : on charge des copies.
local function charger(source)
	local copie = source:Clone()
	copie.Parent = source.Parent
	local m = require(copie)
	copie:Destroy()
	return m
end
-- Le module des réglages est partagé (mis en cache) : on y recopie les champs de sa version à jour.
local Performance = require(Shared.data.monstres.performance)
for k, v in charger(Shared.data.monstres.performance) do
	Performance[k] = v
end
local Cadence = charger(Shared.logic.monstres.Cadence)
local ModelAnimator =
	charger(game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator)
local mv = RS.MonsterVisuals
local Y0 = 800
local IMAGES = 12 -- images de colle ; le mode (complète ou légère) suit Cadence.modeColle comme en jeu
local TOLERANCE_SOL = 0.1 -- studs
local TOLERANCE_DEPLACEMENT = 0.6 -- fraction de la hauteur
local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace

local function resoudre(model)
	local racine = model.PrimaryPart
	local moteurs = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			moteurs[d.Part0] = moteurs[d.Part0] or {}
			table.insert(moteurs[d.Part0], d)
		end
	end
	local file = { racine }
	while #file > 0 do
		local p = table.remove(file)
		for _, mo in moteurs[p] or {} do
			mo.Part1.CFrame = p.CFrame * mo.C0 * mo.Transform * mo.C1:Inverse()
			table.insert(file, mo.Part1)
		end
	end
end

local function visibles(model)
	local l = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") and d.Transparency < 1 then
			table.insert(l, d)
		end
	end
	return l
end

local function boite(parts)
	local mn, mx = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in parts do
		local cf, s = p.CFrame, p.Size
		local demi = (
			cf.RightVector:Abs() * s.X
			+ cf.UpVector:Abs() * s.Y
			+ cf.LookVector:Abs() * s.Z
		) / 2
		mn, mx = mn:Min(cf.Position - demi), mx:Max(cf.Position + demi)
	end
	return mn, mx
end

local NOMS = { "repos", "marcheG", "marcheD", "prepar", "recu", "mort" }
local lignes = {}
for id in Rigs do
	-- Les fiches ne sont pas dans le catalogue : morphotype, geste et allure viennent du rig (rigs_fiches.lua).
	local rig0 = Rigs[id]
	local def = { morphotype = rig0.morphotype }
	local base = mv:FindFirstChild(id)
	if not base then
		table.insert(lignes, { g = 500, t = id .. " : sans modele" })
		continue
	end
	local animParams =
		{ vitesse = 1, amplitude = 1, posture = 0, style = rig0.style, allure = rig0.allure }
	local duree = Poses.decoupeM1(def.morphotype, 0.5, 1.0)
	local poses = {
		{ "repos", 1.2 },
		{ "marche", 0.25 },
		{ "marche", 0.75 },
		{ "m1", duree * 0.35 },
		{ "reaction", 0.12 },
		{ "mort", Performance.mort },
	}
	local descendre = def.morphotype ~= "Volant" and def.morphotype ~= "Flottant"
	local repos0, volume0, hauteur0, dims0 = nil, nil, nil, nil
	local pires =
		{ sol = 0, solNom = "", dep = 0, depNom = "", def = 0, defNom = "", ratio = Vector3.one }
	for k, p in poses do
		local model = base:Clone()
		model.Parent = root
		local rig = ModelAnimator.new(model)
		local params = Poses.params(def.morphotype, animParams, 0)
		params.duree = if p[1] == "reaction" then Performance.reaction else duree
		local pose, ech = Poses.compute(def.morphotype, p[1], p[2], params)
		local sol = CFrame.new(0, Y0, 0)
		rig.correction = 0
		for i = 1, IMAGES do
			ModelAnimator.apply(rig, sol, pose, ech)
			resoudre(model)
			local mode = Cadence.modeColle(p[1], i - 1, i)
			if mode ~= "aucune" then
				ModelAnimator.colle(rig, Y0, descendre, mode == "complete")
			end
		end
		ModelAnimator.apply(rig, sol, pose, ech)
		resoudre(model)
		local parts = visibles(model)
		local mn, mx = boite(parts)
		local volume = (mx.X - mn.X) * (mx.Y - mn.Y) * (mx.Z - mn.Z)
		local dims = Vector3.new(mx.X - mn.X, mx.Y - mn.Y, mx.Z - mn.Z)
		if k == 1 then
			repos0 = {}
			for _, part in parts do
				repos0[part.Name] = part.Position
			end
			volume0, hauteur0, dims0 = volume, math.max(0.2, mx.Y - mn.Y), dims
		end
		local ecartSol = mn.Y - Y0
		local dep = 0
		for _, part in parts do
			local r = repos0 and repos0[part.Name]
			if r then
				dep = math.max(dep, (part.Position - r).Magnitude / hauteur0)
			end
		end
		local deform = volume / volume0
		if k ~= 6 and math.abs(ecartSol) > math.abs(pires.sol) then -- la mort est mesurée à part
			pires.sol, pires.solNom = ecartSol, NOMS[k]
		end
		if k ~= 6 and dep > pires.dep then
			pires.dep, pires.depNom = dep, NOMS[k]
		end
		if k ~= 6 and math.abs(deform - 1) > math.abs(pires.def) then
			pires.def, pires.defNom = deform - 1, NOMS[k]
			pires.ratio = dims / dims0
		end
		if k == 6 then
			pires.mort = ecartSol
		end
		if k == 5 then
			pires.recu = ecartSol
		end
		model:Destroy()
	end
	local g = math.max(0, math.abs(pires.sol) - TOLERANCE_SOL) * 10
		+ math.max(0, math.abs(pires.mort or 0) - TOLERANCE_SOL) * 5
		+ math.max(0, pires.dep - TOLERANCE_DEPLACEMENT) * 20
		+ math.abs(pires.def) * 5
	table.insert(lignes, {
		g = g,
		mort = pires.mort or 0,
		recu = pires.recu or 0,
		marche = pires.sol,
		t = string.format(
			"%-26s %-13s g=%5.2f sol %+.2f (%s) mort %+.2f recu %+.2f depl %.2f (%s) deform %+.0f%% (%s) H/L/l %.2f/%.2f/%.2f",
			id,
			def.morphotype,
			g,
			pires.sol,
			pires.solNom,
			pires.mort or 0,
			pires.recu or 0,
			pires.dep,
			pires.depNom,
			pires.def * 100,
			pires.defNom,
			pires.ratio.Y,
			pires.ratio.Z,
			pires.ratio.X
		),
	})
	task.wait()
end
root:Destroy()
table.sort(lignes, function(a, b)
	return a.g > b.g
end)
local out = {}
local pireMort, pireRecu, pireAutre, depasse = 0, 0, 0, 0
for _, l in lignes do
	pireMort = math.max(pireMort, math.abs(l.mort or 0))
	pireRecu = math.max(pireRecu, math.abs(l.recu or 0))
	pireAutre = math.max(pireAutre, math.abs(l.marche or 0))
	if math.abs(l.mort or 0) > TOLERANCE_SOL or math.abs(l.recu or 0) > TOLERANCE_SOL then
		depasse += 1
	end
end
table.insert(
	out,
	string.format(
		"RESUME : pire |mort| %.3f, pire |recu| %.3f, pire autre pose %.3f, modeles hors %.1f stud en mort ou recul : %d",
		pireMort,
		pireRecu,
		pireAutre,
		TOLERANCE_SOL,
		depasse
	)
)
for _, l in lignes do
	table.insert(out, l.t)
end
return table.concat(out, "\n")
