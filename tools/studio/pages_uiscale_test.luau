-- Mesure : la Position d'un cadre portant un UIScale est-elle mise à l'échelle ? (cas de la minimap tactile :
-- cadre 230 x 268 réduit à 0,5, posé en (64, 8) du coin haut gauche). Objets dans StarterGui._Test_pages, détruits ensuite.
local SG = game:GetService("StarterGui")
local old = SG:FindFirstChild("_Test_pages") if old then old:Destroy() end
local gui = Instance.new("ScreenGui") gui.Name = "_Test_pages" gui.ScreenInsets = Enum.ScreenInsets.None gui.Parent = SG
local holder = Instance.new("Frame") holder.AnchorPoint = Vector2.new(0, 0) holder.Position = UDim2.new(0, 64, 0, 8) holder.Size = UDim2.fromOffset(230, 268) holder.Parent = gui
local scale = Instance.new("UIScale") scale.Scale = 115 / 230 scale.Parent = holder
local child = Instance.new("Frame") child.Size = UDim2.fromOffset(100, 100) child.Position = UDim2.fromOffset(10, 10) child.Parent = holder
task.wait(0.2)
local out = {
	`holder AbsolutePosition={holder.AbsolutePosition} AbsoluteSize={holder.AbsoluteSize}`,
	`child AbsolutePosition={child.AbsolutePosition} AbsoluteSize={child.AbsoluteSize}`,
	`viewport={workspace.CurrentCamera.ViewportSize}`,
}
gui:Destroy()
return table.concat(out, "\n")
