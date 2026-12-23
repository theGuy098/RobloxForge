-- Coût côté script de N monstres animés, AVANT (chaque monstre à chaque image, colle sur 64 pièces, seuil d'échelle
-- 0,002) et APRÈS (cadence par distance, colle légère, seuil 0,012, BulkMoveTo unique : Cadence et ModelAnimator du
-- dépôt), avec les mêmes modèles. Mesure en ms par image de jeu simulée (60 images par seconde, pas d'attente).
-- Scénarios : proche (tous à moins de 45 studs : pire cas), mixte (répartis jusqu'à 170 studs). Verrou Studio requis.
local N_LISTE = { 8, 20 }
local IMAGES = 240
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local function charger(source)
	local copie = source:Clone()
	copie.Parent = source.Parent
	local m = require(copie)
	copie:Destroy()
	return m
end
local Performance = require(Shared.data.monstres.performance)
for k, v in charger(Shared.data.monstres.performance) do
	Performance[k] = v
end
local Poses = require(Shared.logic.monstres.Poses)
local Rigs = require(Shared.data.monstres.rigs_fiches)
local Gestes = charger(Shared.logic.monstres.Gestes)
local Cadence = charger(Shared.logic.monstres.Cadence)
local ModelAnimator =
	charger(game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator)
local mv = RS.MonsterVisuals
local SEUIL_AVANT, SEUIL_APRES = 0.002, Performance.seuilEchelle

local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace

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
	if a.n ~= b.n then
		return a.n > b.n
	end
	return a.id < b.id
end)

local DISTANCES = {
	proche = function(i, n)
		return 8 + (i - 1) * 36 / math.max(1, n - 1)
	end,
	mixte = function(i, n)
		return 10 + (i - 1) * 160 / math.max(1, n - 1)
	end,
}

local function construire(n)
	local monstres, pieces = {}, 0
	for i = 1, n do
		local def = Rigs[candidats[i].id]
		local model = mv[candidats[i].id]:Clone()
		model.Parent = root
		model:PivotTo(CFrame.new(i * 12, 800, 0))
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				pieces += 1
			end
		end
		table.insert(monstres, {
			model = model,
			rig = ModelAnimator.new(model),
			def = def,
			params = Poses.params(
				def.morphotype,
				{ vitesse = 1, amplitude = 1, posture = 0, style = def.style, allure = def.allure },
				i / n
			),
			x = i * 12,
			prochaine = 0,
			mises = 0,
		})
	end
	return monstres, pieces
end

local function image(politique, monstres, f, scenario)
	local t = f / 60
	local lot = if politique == "apres" then ModelAnimator.nouveauLot() else nil
	for i, m in monstres do
		local distance = DISTANCES[scenario](i, #monstres)
		if politique == "apres" then
			if t < m.prochaine then
				continue
			end
			m.prochaine = t + Cadence.intervalle(distance, "haut")
		end
		local anim = "marche"
		local pose, ech
		if politique == "apres" and distance > Performance.distanceCoupee then
			pose, ech = {}, nil
		else
			pose, ech = Poses.compute(m.def.morphotype, anim, t * 1.4, m.params)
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
		end
		local descendre = m.def.morphotype ~= "Volant" and m.def.morphotype ~= "Flottant"
		if politique == "avant" then
			ModelAnimator.colle(m.rig, 800, descendre, true)
			ModelAnimator.apply(m.rig, CFrame.new(m.x, 800, 0), pose, ech)
		else
			m.mises += 1
			local mode = Cadence.modeColle(anim, 10, m.mises)
			if mode ~= "aucune" then
				ModelAnimator.colle(m.rig, 800, descendre, mode == "complete")
			end
			ModelAnimator.apply(m.rig, CFrame.new(m.x, 800, 0), pose, ech, lot)
		end
	end
	if lot then
		ModelAnimator.envoyer(lot)
	end
end

local lignes = {}
for _, n in N_LISTE do
	local monstres, pieces = construire(n)
	for _, cas in { { "avant", "proche" }, { "apres", "proche" }, { "apres", "mixte" } } do
		Performance.seuilEchelle = if cas[1] == "avant" then SEUIL_AVANT else SEUIL_APRES
		for _, m in monstres do
			m.prochaine, m.mises, m.rig.correction, m.rig.suivies = 0, 0, 0, nil
		end
		for f = 1, 20 do -- échauffement
			image(cas[1], monstres, f, cas[2])
		end
		local t0 = os.clock()
		for f = 21, 20 + IMAGES do
			image(cas[1], monstres, f, cas[2])
		end
		local ms = (os.clock() - t0) / IMAGES * 1000
		table.insert(
			lignes,
			string.format(
				"%2d monstres (%d pieces) %-5s %-6s : %.3f ms par image, %.3f ms par monstre",
				n,
				pieces,
				cas[1],
				cas[2],
				ms,
				ms / n
			)
		)
	end
	for _, m in monstres do
		m.model:Destroy()
	end
end
Performance.seuilEchelle = SEUIL_APRES
root:Destroy()
return table.concat(lignes, "\n")
