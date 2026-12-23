--!strict
-- Aperçu 3D d'une arme : son vrai modèle (ReplicatedStorage.WeaponVisuals) dans un ViewportFrame, penché
-- et vu de trois quarts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local WeaponAccess = require(Shared.logic.WeaponAccess)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local WeaponSkin = require(Shared.logic.WeaponSkin)
local Theme = require(script.Parent.Theme)

local WeaponPreview = {}

local FIELD_OF_VIEW = 30
local MARGIN = 1.08
local BACKGROUND = Theme.darken(Theme.colors.panelAlt, 0.12)

local importBasis: WeaponAccess.Basis? = nil

-- Rareté du catalogue, quand l'appelant n'en donne pas (l'objet possédé peut en avoir une autre).
local catalogRarity: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	catalogRarity[weapon.id] = weapon.rarity
end

local function toVector(v: WeaponAccess.Vec): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- Demi-dimensions de l'ensemble des pièces, et son centre.
local function extents(parts: { BasePart }): (Vector3, Vector3)
	local low = Vector3.one * math.huge
	local high = Vector3.one * -math.huge
	for _, piece in WeaponAccess.pieces(parts) do
		local center, half = toVector(piece.center), toVector(piece.half)
		low = low:Min(center - half)
		high = high:Max(center + half)
	end
	return (high - low) / 2, (high + low) / 2
end

local function show(
	viewport: ViewportFrame,
	folder: Instance,
	source: Instance,
	category: string,
	rarity: string?,
	skin: number
): Instance?
	local model = source:Clone()
	local parts: { BasePart } = WeaponAccess.parts(model)
	if #parts == 0 then
		model:Destroy()
		return nil
	end
	-- Même peinture que l'arme tenue : skin du joueur, puis rareté (les noms « EPE-04_cuir » donnent le rôle).
	WeaponSkin.apply(model, source.Name, skin, rarity)
	importBasis = importBasis or WeaponAccess.importBasis(folder)
	local hold = WeaponAccess.hold(category, WeaponAccess.pieces(parts), importBasis)
	local forward, up = toVector(hold.forward), toVector(hold.up)
	-- Ce qui monte et ce qui part à droite à l'écran : arc de profil, arbalète vue de dessus.
	local vertical, horizontal = forward, up
	if category == "arcs" then
		vertical, horizontal = up, forward
	elseif category == "arbaletes" then
		horizontal = forward:Cross(up)
	end
	local screen = CFrame.fromMatrix(Vector3.zero, horizontal, vertical, horizontal:Cross(vertical))
	local display = CFrame.Angles(0, 0, math.rad(-40))
		* CFrame.Angles(0, math.rad(25), 0)
		* screen:Inverse()

	local _, center = extents(parts)
	for _, part in parts do
		part.Anchored = true
		part.CFrame = display * CFrame.new(-center) * part.CFrame
	end
	local half, offset = extents(parts)
	model.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local function frame()
		local size = viewport.AbsoluteSize
		local aspect = if size.Y > 0 then math.max(0.2, size.X / size.Y) else 1
		local tangent = math.tan(math.rad(FIELD_OF_VIEW / 2))
		local distance = math.max(half.Y / tangent, half.X / (tangent * aspect)) * MARGIN + half.Z
		camera.CFrame = CFrame.lookAt(offset + Vector3.new(0, 0, distance), offset)
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(frame)
	frame()
	return model
end

-- Vrai si le modèle 3D de l'arme est importé (sinon les icônes retombent sur un pictogramme).
function WeaponPreview.has(weaponId: string): boolean
	local folder = ReplicatedStorage:FindFirstChild("WeaponVisuals")
	return folder ~= nil and WeaponAccess.findModel(folder, weaponId) ~= nil
end

-- `rarity` (catalogue par défaut) et `skin` (celui du joueur par défaut, comme l'arme tenue) sont facultatifs.
function WeaponPreview.create(
	parent: Instance,
	weaponId: string,
	category: string,
	rarity: string?,
	skin: number?
): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.BackgroundColor3 = BACKGROUND
	viewport.BorderSizePixel = 0
	viewport.Ambient = Theme.scene.ambient
	viewport.LightColor = Theme.scene.light
	viewport.LightDirection = Vector3.new(-0.5, -1, -0.8)
	viewport.Parent = parent
	Theme.corner(viewport, 10)

	local folder = ReplicatedStorage:FindFirstChild("WeaponVisuals")
	local source = if folder then WeaponAccess.findModel(folder, weaponId) else nil
	if folder and source then
		local player = Players.LocalPlayer
		local chosen = skin
			or WeaponSkin.indexOf(player and player:GetAttribute(WeaponSkin.INDEX_ATTRIBUTE))
		local shown =
			show(viewport, folder, source, category, rarity or catalogRarity[weaponId], chosen)
		-- Un autre skin choisi pendant que l'aperçu est ouvert le repeint (coupé avec l'aperçu).
		if shown and player and skin == nil then
			local watcher = player
				:GetAttributeChangedSignal(WeaponSkin.INDEX_ATTRIBUTE)
				:Connect(function()
					WeaponSkin.repaint(
						shown,
						WeaponSkin.indexOf(player:GetAttribute(WeaponSkin.INDEX_ATTRIBUTE))
					)
				end)
			viewport.Destroying:Once(function()
				watcher:Disconnect()
			end)
		end
	else
		local label = Theme.label(viewport, Strings.get("arsenal_no_model"), 15, Theme.colors.text)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromScale(0, 0.4)
	end
	return viewport
end

return WeaponPreview
