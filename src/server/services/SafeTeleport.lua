--!strict
-- Garde-fou commun de tout déplacement de joueur décidé par le serveur (carte, passeur, trajet guidé,
-- administration, réapparition) : le personnage n'est déplacé que vers un point dont le sol est vérifié
-- par lancer de rayon (SafeGround : sol, hors de l'eau, hors d'un mur, 5 studs de hauteur libre).
-- Sans point sûr, le joueur n'est pas déplacé.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SafeGround = require(Shared.logic.SafeGround)
local AntiCheatService = require(script.Parent.AntiCheatService)

-- Hauteur du centre du personnage au-dessus de ses pieds (studs) : 3 pour la hanche + 1 de marge.
local ROOT_LIFT = 4
-- Continent seulement : attente de la génération du terrain à l'arrivée (secondes) et pas d'attente.
local STREAM_WAIT = 15
local STREAM_STEP = 0.25
-- Grâce anti-triche accordée avant le déplacement (secondes ; plafonnée par le détecteur).
local TELEPORT_GRACE = 3
-- Rayon de chargement demandé autour de l'arrivée (studs).
local STREAM_RADIUS = 256

export type MoveOptions = {
	-- Vrai si le monde chargé est le grand continent (terrain généré autour du joueur).
	continent: boolean?,
	-- Altitude connue du lieu, pour l'arrivée provisoire sur le continent.
	hintY: number?,
	-- Appelé une fois le déplacement terminé (vrai) ou annulé (faux).
	onDone: ((arrived: boolean) -> ())?,
}

local SafeTeleport = {}

-- Paramètres de rayon : les personnages, les PNJ et les points de réapparition ne comptent ni comme sol ni
-- comme mur ; seules les surfaces solides (CanCollide) sont prises en compte.
local function makeParams(): RaycastParams
	local ignored: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character ~= nil then
			table.insert(ignored, player.Character)
		end
	end
	for _, name in { "Npcs", "RespawnPoints", "Monsters" } do
		local folder = Workspace:FindFirstChild(name)
		if folder ~= nil then
			table.insert(ignored, folder)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.IgnoreWater = false
	params.RespectCanCollide = true
	return params
end

-- Rayon du serveur, sous la forme attendue par SafeGround.
local function castWith(params: RaycastParams): SafeGround.Cast
	return function(ox: number, oy: number, oz: number, dx: number, dy: number, dz: number)
		local hit = Workspace:Raycast(Vector3.new(ox, oy, oz), Vector3.new(dx, dy, dz), params)
		if hit == nil then
			return nil
		end
		return { y = hit.Position.Y, material = hit.Material.Name, normalY = hit.Normal.Y }
	end
end

-- Point sûr au plus près de (x, z) : position des pieds, ou (nil, raison du refus).
function SafeTeleport.find(x: number, z: number): (Vector3?, string?)
	local point, reason = SafeGround.find(castWith(makeParams()), x, z)
	if point == nil then
		return nil, reason
	end
	return Vector3.new(point.x, point.y, point.z), nil
end

-- Position du centre du personnage pour des pieds posés en `feet`.
function SafeTeleport.rootPosition(feet: Vector3): Vector3
	return feet + Vector3.new(0, ROOT_LIFT, 0)
end

local function place(character: Model, root: BasePart, feet: Vector3)
	character:PivotTo(CFrame.new(SafeTeleport.rootPosition(feet)))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function finish(options: MoveOptions?, arrived: boolean)
	if options ~= nil and options.onDone ~= nil then
		options.onDone(arrived)
	end
end

-- Déplace le joueur vers (x, z) si le sol y est vérifié. Renvoie (vrai, nil) quand le déplacement est fait ou
-- engagé (continent : arrivée provisoire, puis vérification quand le terrain existe, retour au départ sinon),
-- ou (faux, raison) sans avoir bougé le joueur.
function SafeTeleport.move(
	player: Player,
	x: number,
	z: number,
	options: MoveOptions?
): (boolean, string?)
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or root == nil or not root:IsA("BasePart") then
		return false, "no_character"
	end
	local body = root :: BasePart
	local feet, reason = SafeTeleport.find(x, z)
	if feet ~= nil then
		-- La marge est accordée avant le déplacement : sinon le détecteur ramènerait le joueur en arrière.
		AntiCheatService.grantGrace(player, TELEPORT_GRACE)
		place(character, body, feet)
		finish(options, true)
		return true, nil
	end
	local continent = options ~= nil and options.continent == true
	local hintY = if options ~= nil then options.hintY else nil
	if not continent or hintY == nil then
		return false, reason
	end

	-- Continent : le terrain est généré autour du joueur. Arrivée provisoire figée, puis vérification.
	AntiCheatService.grantGrace(player, TELEPORT_GRACE)
	local origin = body.CFrame
	local wasAnchored = body.Anchored
	body.Anchored = true
	local provisional = Vector3.new(x, hintY, z)
	pcall(function()
		player:RequestStreamAroundAsync(provisional, STREAM_RADIUS)
	end)
	place(character, body, provisional)
	task.spawn(function()
		local waited = 0
		local verified: Vector3? = nil
		while waited < STREAM_WAIT and body.Parent ~= nil do
			verified = SafeTeleport.find(x, z)
			if verified ~= nil then
				break
			end
			task.wait(STREAM_STEP)
			waited += STREAM_STEP
		end
		if body.Parent ~= nil then
			if verified ~= nil then
				place(character, body, verified)
			else
				-- Le sol n'est jamais apparu : retour au départ plutôt qu'une chute dans le vide.
				character:PivotTo(origin)
				body.AssemblyLinearVelocity = Vector3.zero
			end
			body.Anchored = wasAnchored
		end
		finish(options, verified ~= nil)
	end)
	return true, nil
end

return SafeTeleport
