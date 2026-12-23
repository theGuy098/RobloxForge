--!nocheck
-- planche_debutant.luau : planche de 6 poses figées par créature, avec les VRAIES poses (Poses.compute) appliquées
-- par ModelAnimator, un repère humain de 5 studs, et le contact au sol mesuré pour chaque pose.
-- Mode Edit, execute_luau, sous verrou Studio. Crée workspace._Test_monstres (à détruire ensuite).
-- Poses : attente, marche gauche, marche droite, préparation du coup, coup reçu, mort.
-- Rangée i à x = (i - 1) * 200, créature de gauche à droite dans l'ordre des poses (x = 9 studs d'écart).
-- Caméra conseillée : (x + 22, Y0 + 2.5, -24) vers (x + 22, Y0 + 1.5, 0). X croît vers la gauche de l'image.
--
-- Les modules (Poses, ModelAnimator.colle, VieStatique) doivent être synchronisés dans Studio (Rojo) :
-- le contact au sol est celui du jeu (ModelAnimator.colle), joué 8 images de suite, comme en Play.
-- Règle d'abaissement identique à MonsterVisuals.collesAuSol : Volant et Flottant ne sont jamais abaissés.
local IDS =
	{ "rat_des_cales", "mouette_charognarde", "naufrage_errant", "mulot_meunier", "heron_de_sel" }
local SYNCHRO = true
local VIE_SOURCE = nil
local IMAGES = 8
local Y0 = 800
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Poses = require(Shared.logic.monstres.Poses)
local Styles = require(Shared.logic.monstres.Styles)
local Catalogue = require(Shared.data.monstres.catalogue)
local Performance = require(Shared.data.monstres.performance)
-- `require` garde en cache l'ancien code d'un module déjà chargé dans cette session de Studio : on charge une copie.
local sourceAnimator = game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator
local copieAnimator = sourceAnimator:Clone()
copieAnimator.Parent = sourceAnimator.Parent
local ModelAnimator = require(copieAnimator)
copieAnimator:Destroy()
local mv = RS.MonsterVisuals

local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace

local Vie = Shared.logic.monstres:FindFirstChild("VieStatique")
if Vie then
	Vie = require(Vie)
elseif VIE_SOURCE then
	local ms = Instance.new("ModuleScript")
	ms.Source = VIE_SOURCE
	ms.Parent = root
	Vie = require(ms)
end

local function ajuster(h, s, v)
	if v < 0.5 then
		return h, s, math.max(v, 0.2)
	end
	if s <= 0.2 then
		return h, s, v
	end
	return h, math.max(s, 0.45), math.max(v, 0.74)
end

local function resoudre(model)
	local racine = model.PrimaryPart
	if not racine then
		return
	end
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

local function demiY(part)
	local cf, s = part.CFrame, part.Size
	return (
		math.abs(cf.RightVector.Y) * s.X
		+ math.abs(cf.UpVector.Y) * s.Y
		+ math.abs(cf.LookVector.Y) * s.Z
	) / 2
end

local function mesure(model)
	local mini, maxi = math.huge, -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local d = demiY(part)
			mini = math.min(mini, part.Position.Y - d)
			maxi = math.max(maxi, part.Position.Y + d)
		end
	end
	return mini - Y0, maxi - Y0
end

local ROW_DX, SPACING = 200, 9
local function decor(i)
	local sol = Instance.new("Part")
	sol.Anchored = true
	sol.Size = Vector3.new(80, 1, 40)
	sol.Position = Vector3.new((i - 1) * ROW_DX + 22, Y0 - 0.5, 0)
	sol.Color = Color3.fromRGB(150, 160, 140)
	sol.Material = Enum.Material.Concrete
	sol.Parent = root
	local rep = Instance.new("Part")
	rep.Name = "repere5"
	rep.Anchored = true
	rep.Size = Vector3.new(1, 5, 1)
	rep.Position = Vector3.new((i - 1) * ROW_DX - 6, Y0 + 2.5, 0)
	rep.Color = Color3.fromRGB(230, 60, 60)
	rep.Parent = root
end

local NOMS = { "attente", "marcheG", "marcheD", "prepar", "coupRecu", "mort" }
local lignes = {}
for i, id in IDS do
	decor(i)
	local def = Catalogue[id]
	local style = Styles.pour(id, id)
	local animParams = table.clone(def.animParams)
	if style then
		animParams.style = Styles.geste(style, def.m1.membre)
		animParams.allure = style.allure
	else
		animParams.style = Styles.geste(nil, def.m1.membre)
	end
	local duree = Poses.decoupeM1(def.morphotype, 0.5, 1.0)
	local poses = {
		{ "repos", 1.2, "repos", 0 },
		{ "marche", 0.25, "marche", 0.25 },
		{ "marche", 0.75, "marche", 0.75 },
		{ "m1", duree * 0.35, "m1", 0 },
		{ "reaction", 0.12, "reaction", 0 },
		{ "mort", Performance.mort, "mort", 0 },
	}
	local rigge0 = mv[id]:FindFirstChildWhichIsA("Motor6D", true) ~= nil
	local pire = 0
	for k, p in poses do
		local model = mv[id]:Clone()
		model.Parent = root
		if not rigge0 then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					local h, s, v = ajuster(d.Color:ToHSV())
					d.Color = Color3.fromHSV(h, math.min(s, 1), math.min(v, 1))
					d.Material = Enum.Material.Plastic
				end
			end
		end
		local rig = ModelAnimator.new(model)
		local params = Poses.params(def.morphotype, animParams, 0)
		params.duree = if p[1] == "reaction" then Performance.reaction else duree
		local pose, ech = Poses.compute(def.morphotype, p[1], p[2], params)
		if not rigge0 and Vie then
			pose, ech = Vie.ajouter(pose, ech, {
				morphotype = def.morphotype,
				cle = p[3],
				horloge = 1.2,
				cycles = p[4],
				vitesse = if p[3] == "marche" then def.vitesseMarche else 0,
				depuisCoup = if p[1] == "reaction" then 0.12 else nil,
				phase = 0,
			})
		end
		local sol = CFrame.new((i - 1) * ROW_DX + (k - 1) * SPACING, Y0, 0)
		rig.correction = 0
		local descendre = def.morphotype ~= "Volant" and def.morphotype ~= "Flottant"
		for _ = 1, IMAGES do -- plusieurs images : la mesure suit la dernière image, comme en jeu
			ModelAnimator.apply(rig, sol, pose, ech)
			resoudre(model)
			ModelAnimator.colle(rig, Y0, descendre)
		end
		ModelAnimator.apply(rig, sol, pose, ech)
		resoudre(model)
		local bastest, haut = mesure(model)
		pire = math.max(pire, math.abs(bastest))
		table.insert(
			lignes,
			string.format(
				"%s|%-8s|sol %+.2f|haut %.2f|corr %+.2f",
				id,
				NOMS[k],
				bastest,
				haut,
				rig.correction
			)
		)
	end
	table.insert(
		lignes,
		string.format(
			"== %s %s rigge=%s H=%.2f ecart max au sol %.2f",
			id,
			def.morphotype,
			tostring(rigge0),
			mv[id]:GetExtentsSize().Y,
			pire
		)
	)
end
return table.concat(lignes, "\n")
