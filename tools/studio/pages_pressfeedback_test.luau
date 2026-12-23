-- Mesure du retour au toucher (agent « pages ») avec le VRAI module PressFeedback : aucun voisin ne bouge dans une
-- liste ou une grille, un bouton inactif ne réagit pas, un glissement annule l'appui. Objets dans StarterGui._Test_press,
-- détruits en fin de script. À lancer en Edit, sous verrou Studio.
local SG = game:GetService("StarterGui")
local PressFeedback = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui.PressFeedback)
local old = SG:FindFirstChild("_Test_press") if old then old:Destroy() end
local gui = Instance.new("ScreenGui") gui.Name = "_Test_press" gui.Parent = SG
local out = {}
local function button(parent, order, h)
	local b = Instance.new("TextButton") b.Text = "b" .. order b.LayoutOrder = order b.Size = UDim2.new(1, 0, 0, h)
	b.BackgroundColor3 = Color3.fromRGB(120, 90, 60) b.Parent = parent return b
end
local function positions(list) local t = {} for _, b in list do t[#t + 1] = b.AbsolutePosition end return t end
local function maxShift(a, b) local m = 0 for i = 1, #a do m = math.max(m, (a[i] - b[i]).Magnitude, 0) end return m end

-- 1. Liste verticale (cas mesuré à 2,80 px par le pilote)
local list = Instance.new("Frame") list.Size = UDim2.fromOffset(300, 400) list.Parent = gui
local layout = Instance.new("UIListLayout") layout.Padding = UDim.new(0, 8) layout.SortOrder = Enum.SortOrder.LayoutOrder layout.Parent = list
local items = {} for i = 1, 4 do items[i] = button(list, i, 56) end
task.wait(0.3)
local before = positions(items)
local sizeBefore = items[2].AbsoluteSize
PressFeedback.press(items[2], Vector2.new(10, 10))
task.wait(0.25)
local during = positions(items)
table.insert(out, `liste: decalage max des boutons pendant l'appui = {maxShift(before, during)} px ; taille bouton appuye {sizeBefore} -> {items[2].AbsoluteSize} ; UIScale present = {items[2]:FindFirstChildOfClass("UIScale") ~= nil} ; couleur assombrie = {items[2].BackgroundColor3 ~= Color3.fromRGB(120, 90, 60)}`)
PressFeedback.release(items[2])
task.wait(0.25)
table.insert(out, `liste: apres relache, decalage = {maxShift(before, positions(items))} px ; couleur restauree = {items[2].BackgroundColor3 == Color3.fromRGB(120, 90, 60)}`)

-- 2. Grille
local grid = Instance.new("Frame") grid.Position = UDim2.fromOffset(320, 0) grid.Size = UDim2.fromOffset(300, 300) grid.Parent = gui
local gl = Instance.new("UIGridLayout") gl.CellSize = UDim2.fromOffset(68, 68) gl.CellPadding = UDim2.fromOffset(6, 6) gl.SortOrder = Enum.SortOrder.LayoutOrder gl.Parent = grid
local cells = {} for i = 1, 6 do local c = button(grid, i, 68) c.Size = UDim2.fromOffset(68, 68) cells[i] = c end
task.wait(0.3)
local gb = positions(cells)
PressFeedback.press(cells[3], Vector2.new(0, 0)) task.wait(0.25)
table.insert(out, `grille: decalage max pendant l'appui = {maxShift(gb, positions(cells))} px ; UIScale = {cells[3]:FindFirstChildOfClass("UIScale") ~= nil}`)
PressFeedback.release(cells[3])

-- 3. Bouton libre (hors liste) : le recul reste permis
local free = Instance.new("Frame") free.Position = UDim2.fromOffset(0, 420) free.Size = UDim2.fromOffset(300, 80) free.Parent = gui
local fb = Instance.new("TextButton") fb.Size = UDim2.fromOffset(120, 44) fb.BackgroundColor3 = Color3.fromRGB(80, 120, 70) fb.Parent = free
task.wait(0.1)
PressFeedback.press(fb, Vector2.new(0, 0)) task.wait(0.25)
table.insert(out, `libre: UIScale = {fb:FindFirstChildOfClass("UIScale") ~= nil} ; echelle {fb:FindFirstChildOfClass("UIScale") and fb:FindFirstChildOfClass("UIScale").Scale}`)
PressFeedback.release(fb) task.wait(0.25)
table.insert(out, `libre: echelle apres relache {fb:FindFirstChildOfClass("UIScale").Scale}`)

-- 4. Inactif : ni assombrissement ni recul
local inactive = button(free, 9, 40) inactive.Size = UDim2.fromOffset(120, 30) inactive.Position = UDim2.fromOffset(150, 0)
inactive:SetAttribute("Inactive", true)
local c0 = inactive.BackgroundColor3
PressFeedback.press(inactive, Vector2.new(0, 0)) task.wait(0.2)
table.insert(out, `inactif (attribut): couleur inchangee = {inactive.BackgroundColor3 == c0} ; UIScale = {inactive:FindFirstChildOfClass("UIScale") ~= nil}`)
local locked = button(free, 10, 40) locked.Active = false locked.Size = UDim2.fromOffset(100, 30) locked.Position = UDim2.fromOffset(0, 50)
local c1 = locked.BackgroundColor3
PressFeedback.press(locked, Vector2.new(0, 0)) task.wait(0.2)
table.insert(out, `inactif (Active=false): couleur inchangee = {locked.BackgroundColor3 == c1}`)

-- 5. Glissement : annulation par le doigt, puis par le défilement du parent
local sf = Instance.new("ScrollingFrame") sf.Position = UDim2.fromOffset(320, 320) sf.Size = UDim2.fromOffset(300, 150) sf.CanvasSize = UDim2.fromOffset(0, 600) sf.Parent = gui
local sl = Instance.new("UIListLayout") sl.Padding = UDim.new(0, 8) sl.SortOrder = Enum.SortOrder.LayoutOrder sl.Parent = sf
local row = button(sf, 1, 56) button(sf, 2, 56) button(sf, 3, 56) task.wait(0.2)
local rc = row.BackgroundColor3
PressFeedback.press(row, Vector2.new(0, 0)) task.wait(0.15)
local dark = row.BackgroundColor3 ~= rc
PressFeedback.drag(row, 3) -- petit tremblement : l'appui reste
local still = row.BackgroundColor3 ~= rc
PressFeedback.drag(row, 20) task.wait(0.05)
table.insert(out, `glissement doigt: assombri a l'appui = {dark} ; reste assombri apres 3 px = {still} ; apres 20 px, couleur restauree = {row.BackgroundColor3 == rc}`)
PressFeedback.press(row, Vector2.new(0, 0)) task.wait(0.15)
sf.CanvasPosition = Vector2.new(0, 40) task.wait(0.1)
table.insert(out, `glissement defilement: couleur restauree apres 40 px de defilement = {row.BackgroundColor3 == rc}`)

gui:Destroy()
return table.concat(out, "\n")
