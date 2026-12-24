--!strict
-- Le contrôleur de vent, unique et partagé : il avance le souffle commun, règle Workspace.GlobalWind (herbe du terrain,
-- nuages, particules) et bouge les os des arbres et arbustes proches. Appelé par la boucle de MapAnimController ;
-- aucune connexion ici. Le coût suit ce qui est visible : ni au loin, ni derrière la caméra, et un nombre plafonné.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VegetationData = require(Shared.data.VegetationData)
local VentVegetation = require(Shared.logic.VentVegetation)
local Wind = require(Shared.logic.Wind)
local QualityController = require(script.Parent.QualitySafe)

local PERIODE_TRI = 0.5 -- secondes entre deux choix des plantes à animer
local PERIODE_GLOBAL = 0.1 -- secondes entre deux écritures de GlobalWind
local DERRIERE = -30 -- studs : une plante plus en arrière de la caméra est hors champ, même grande

type Plante = {
	modele: Model,
	x: number,
	y: number,
	z: number,
	phase: number, -- 0 à 1, propre à la plante
	reglage: VegetationData.Souplesse,
	repere: CFrame, -- rotation du modèle : les os sont dans son repère
	houppier: Bone?,
	branches: { Bone },
	feuilles: { Bone },
	pliee: boolean,
}

local VentController = {}

local souffle = VentVegetation.nouveau()
local plantes: { [Model]: Plante } = {}
local animees: { Plante } = {}
local triLe, globalLe, pasLe = -math.huge, -math.huge, -math.huge

VentController.souffle = souffle

function VentController.palier(): VegetationData.Palier
	local controller = QualityController :: any
	local id = if type(controller.current) == "function" then controller.current() else "haut"
	return VegetationData.paliers[id] or VegetationData.paliers.haut
end

-- Inscrit une plante à os déjà posée. Sans os (version lointaine), rien ne se passe.
function VentController.inscrire(modele: Model, nom: string)
	local pied = modele:FindFirstChild("RootPart")
	if pied == nil or not pied:IsA("BasePart") then
		return
	end
	local p = pied.Position
	local plante: Plante = {
		modele = modele,
		x = p.X,
		y = p.Y,
		z = p.Z,
		phase = (p.X * 0.137 + p.Z * 0.071) % 1,
		reglage = VegetationData.especes[VegetationData.espece(nom)] or VegetationData.parDefaut,
		repere = pied.CFrame.Rotation,
		houppier = nil,
		branches = {},
		feuilles = {},
		pliee = false,
	}
	for _, os_ in pied:GetDescendants() do
		if not os_:IsA("Bone") then
			continue
		end
		local rang = tonumber(string.sub(os_.Name, 2))
		if os_.Name == "Haut" then
			plante.houppier = os_
		elseif rang ~= nil and string.sub(os_.Name, 1, 1) == "B" then
			plante.branches[rang] = os_
		elseif rang ~= nil and string.sub(os_.Name, 1, 1) == "F" then
			plante.feuilles[rang] = os_
		end
	end
	plantes[modele] = plante
	triLe = -math.huge
end

local function redresser(plante: Plante)
	if not plante.pliee then
		return
	end
	plante.pliee = false
	if plante.houppier ~= nil then
		plante.houppier.Transform = CFrame.identity
	end
	for _, liste in { plante.branches, plante.feuilles } do
		for _, os_ in liste do
			os_.Transform = CFrame.identity
		end
	end
end

function VentController.retirer(modele: Model)
	local plante = plantes[modele]
	if plante ~= nil then
		redresser(plante)
		plantes[modele] = nil
		triLe = -math.huge
	end
end

local function choisir(camera: CFrame, palier: VegetationData.Palier)
	local oeil, regard = camera.Position, camera.LookVector
	local proches: { { plante: Plante, d: number } } = {}
	for _, plante in plantes do
		local dx, dy, dz = plante.x - oeil.X, plante.y - oeil.Y, plante.z - oeil.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < palier.portee and dx * regard.X + dy * regard.Y + dz * regard.Z > DERRIERE then
			table.insert(proches, { plante = plante, d = d })
		end
	end
	table.sort(proches, function(a, b)
		return a.d < b.d
	end)
	local gardees: { [Plante]: boolean } = {}
	local avant = animees
	animees = {}
	for i = 1, math.min(#proches, palier.plantes) do
		animees[i] = proches[i].plante
		gardees[proches[i].plante] = true
	end
	for _, plante in avant do
		-- Une plante sortie du champ garde sa pose ; une plante lointaine se redresse, comme sa version fixe.
		if not gardees[plante] and plantes[plante.modele] ~= nil then
			local d = math.sqrt((plante.x - oeil.X) ^ 2 + (plante.z - oeil.Z) ^ 2)
			if d >= palier.portee then
				redresser(plante)
			end
		end
	end
end

local function bouger(plante: Plante)
	local r = plante.reglage
	local incline, tremble = VentVegetation.pousse(souffle, plante.x, plante.z, plante.phase)
	-- Axe horizontal perpendiculaire au vent, dans le repère du modèle : tourner autour penche sous le vent.
	local axe = plante.repere:VectorToObjectSpace(Vector3.new(souffle.dz, 0, -souffle.dx))
	local sens = plante.repere:VectorToObjectSpace(Vector3.new(souffle.dx, 0, souffle.dz))
	if plante.houppier ~= nil and r.houppier > 0 then
		local a =
			VentVegetation.branche(souffle, incline, plante.phase, r.periode * 1.6, r.houppier)
		plante.houppier.Transform = CFrame.fromAxisAngle(axe, a)
	end
	for i, os_ in plante.branches do
		local phase = (plante.phase + i * 0.381) % 1
		local a = VentVegetation.branche(
			souffle,
			incline,
			phase,
			r.periode * (0.85 + 0.12 * i),
			r.branche
		)
		-- Un peu de torsion : une branche ne va jamais droit d'avant en arrière.
		os_.Transform = CFrame.fromAxisAngle(axe, a)
			* CFrame.Angles(0, a * 0.5 * math.sin(phase * 40), 0)
	end
	for i, os_ in plante.feuilles do
		local phase = souffle.t * (4.3 + i * 0.7) + (plante.phase + i) * 21
		local ampleur = r.feuilles * (0.25 + 0.75 * incline)
		os_.Transform = CFrame.new(
			sens * (ampleur * (0.5 + 0.5 * math.sin(phase * 0.31)) + tremble * r.feuilles * 0.35)
				+ Vector3.yAxis * (math.sin(phase) * ampleur * 0.3)
		) * CFrame.fromAxisAngle(axe, math.sin(phase * 0.77) * 0.02 * (0.3 + incline))
	end
	plante.pliee = true
end

-- À appeler une fois par image. `now` : heure partagée par tous (Workspace:GetServerTimeNow()).
function VentController.step(now: number, camera: CFrame)
	local palier = VentController.palier()
	VentVegetation.avancer(souffle, now, camera.Position.X, camera.Position.Z)
	if now - globalLe >= PERIODE_GLOBAL then
		globalLe = now
		local gx, gz = Wind.global(souffle.angle, souffle.force, souffle.rafale)
		Workspace.GlobalWind = Vector3.new(gx, 0, gz)
	end
	if now - triLe >= PERIODE_TRI then
		triLe = now
		choisir(camera, palier)
	end
	if now - pasLe < 0.9 / palier.cadence then
		return
	end
	pasLe = now
	for _, plante in animees do
		bouger(plante)
	end
end

-- Os et plantes animés en ce moment : pour les mesures.
function VentController.compter(): (number, number)
	local os_ = 0
	for _, plante in animees do
		os_ += #plante.branches + #plante.feuilles + (if plante.houppier ~= nil then 1 else 0)
	end
	return #animees, os_
end

return VentController
