--!strict
-- La marque qui s'allume dans la paume droite : le cœur fêlé dessiné sur la main, et une lueur d'or brève.
-- Une lumière sans ombre et deux traits : négligeable sur téléphone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LinePaths = require(ReplicatedStorage:WaitForChild("Shared").logic.LinePaths)
local LineArt = require(script.Parent.LineArt)
local Theme = require(script.Parent.Theme)

local MarkGlow = {}

export type Glow = { destroy: () -> () }

local LIGHT_RANGE = 9 -- studs
local LIGHT_BRIGHTNESS = 1.6
local SIZE = 0.9 -- studs : le dessin tient dans la paume
local PIXELS = 96
local RISE = 0.35 -- s

function MarkGlow.attach(hand: BasePart): Glow
	local folder = Instance.new("Folder")
	folder.Name = "Marque"
	local light = Instance.new("PointLight")
	light.Color = Theme.colors.goldAlive
	light.Range = LIGHT_RANGE
	light.Brightness = 0
	light.Shadows = false
	light.Parent = hand
	local gui = Instance.new("BillboardGui")
	gui.Adornee = hand
	gui.Size = UDim2.fromScale(SIZE, SIZE)
	gui.SizeOffset = Vector2.zero
	-- Un peu vers la caméra : le dessin se pose sur la paume au lieu d'y disparaître.
	gui.StudsOffset = Vector3.new(0, 0, 0.45)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = folder
	local host = Instance.new("Frame")
	host.BackgroundTransparency = 1
	host.Size = UDim2.fromScale(1, 1)
	host.Parent = gui
	local scaled: { LinePaths.Stroke } = LinePaths.icons.mark
	LineArt.draw(host, scaled, LinePaths.ICON_GRID, Theme.colors.goldAlive, PIXELS / 40)
	folder.Parent = hand
	TweenService:Create(light, TweenInfo.new(RISE), { Brightness = LIGHT_BRIGHTNESS }):Play()
	return {
		destroy = function()
			light:Destroy()
			folder:Destroy()
		end,
	}
end

return MarkGlow
