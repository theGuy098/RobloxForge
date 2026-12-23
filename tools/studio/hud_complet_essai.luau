-- Essai du HUD tactile COMPLET avec les vrais modules (agent « pages ») : copie le dossier Client dans
-- ServerStorage._Test_pages_hud, remplace dans la copie le joueur local par un faux joueur (module FakePlayer), met en
-- retrait les remotes, le combat, les quêtes et les évènements (modules factices), puis démarre les vrais modules
-- Hud, LootToast, StatusBar, ZoneTitle, BossBar, Minimap, CombatHud, SkillBar, ArmorSkillBar, WorldEventBanner,
-- TutorialHint, GuideHud avec des données factices. Les ScreenGui sont ensuite mis en retrait comme sur le vrai
-- téléphone (barre du haut 58, bords 27) car le simulateur d'appareil de Studio n'émule ni l'un ni l'autre,
-- et un faux menu Roblox et un faux bouton de saut sont dessinés. Fin : tools/studio/hud_complet_fin.luau.
-- Sous verrou Studio ; les modules d'origine ne sont pas modifiés. Les attributs du faux joueur pilotent les scènes.
local DEVICE = "iphone_16_pro_max" -- 830 x 439 : le téléphone réel (814 x 380) est dessiné dans le coin haut gauche
local ONLY_HUD_PAGES = false -- true : seul le module Hud (pages) est démarré
local TOP, SIDE = 58, 27
local SS, RS, SG = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage"), game:GetService("StarterGui")
game:GetService("StudioDeviceSimulatorService"):SetDeviceAsync(DEVICE)
task.wait(0.6)
for _, n in { "_Test_pages_hud" } do local o = SS:FindFirstChild(n) if o then o:Destroy() end end
local fp = RS:FindFirstChild("_Test_FakePlayer") if fp then fp:Destroy() end
local before = {}
for _, c in SG:GetChildren() do before[c] = true end

local root = Instance.new("Folder") root.Name = "_Test_pages_hud" root.Parent = SS
local fake = Instance.new("ModuleScript") fake.Name = "FakePlayer" fake.Parent = root
fake.Source = [[
local RS = game:GetService("ReplicatedStorage")
local folder = RS:FindFirstChild("_Test_FakePlayer") or Instance.new("Folder")
folder.Name = "_Test_FakePlayer" folder.Parent = RS
local P = { Name = "Essai", DisplayName = "Essai", UserId = 1, Character = nil }
local ce = Instance.new("BindableEvent")
P.CharacterAdded = ce.Event P.CharacterRemoving = ce.Event
function P:GetAttribute(n) return folder:GetAttribute(n) end
function P:SetAttribute(n, v) folder:SetAttribute(n, v) end
function P:GetAttributeChangedSignal(n) return folder:GetAttributeChangedSignal(n) end
function P:WaitForChild(n) if n == "PlayerGui" then return game:GetService("StarterGui") end return folder:WaitForChild(n, 1) end
function P:FindFirstChild(n) if n == "PlayerGui" then return game:GetService("StarterGui") end return folder:FindFirstChild(n) end
P.PlayerGui = game:GetService("StarterGui")
return P
]]
local client = game:GetService("StarterPlayer").StarterPlayerScripts.Client:Clone()
client.Parent = root
local PRE = 'local __FAKE = require(game:GetService("ServerStorage")._Test_pages_hud.FakePlayer)\n'
local function stub(path, src)
	local m = client for _, part in string.split(path, ".") do m = m[part] end
	m.Source = src
end
stub("controllers.RemoteClient", [[local M = {} function M.invoke(name, a) if name == "WeaponSkinSelect" then if a == 1 then return true, { ok = true, index = 1 } end return true, { ok = false, index = a, reason = "locked" } end return false, nil end function M.fire() return false end
function M.listen() return { Disconnect = function() end } end return M]])
local subs = [[local M = {} local state = nil local subs = {} function M.getState() return state end
function M.onChanged(cb) table.insert(subs, cb) return function() end end function M.skipTutorial() end
function M._set(s) state = s for _, cb in subs do task.spawn(cb, s) end end return M]]
stub("controllers.QuestController", subs)
stub("controllers.WorldEventController", subs)
-- Le cache de require de Studio garde d'anciennes versions des modules partagés : copie de WorldPlaces.
-- Le cache de require garde d'anciennes versions : copies fraîches de ces modules partagés.
local COPIES = { { "logic", "WorldPlaces" }, { "logic", "HudLayout" }, { "logic", "WeaponSkin" }, { "data", "Strings" }, { "data", "WeaponSkins" } }
for _, c in COPIES do
	local folder = RS.Shared[c[1]]
	local old = folder:FindFirstChild("_Test_" .. c[2]) if old then old:Destroy() end
	local copy = folder[c[2]]:Clone() copy.Name = "_Test_" .. c[2] copy.Parent = folder
end
local patched = 0
for _, d in client:GetDescendants() do
	if d:IsA("ModuleScript") then
		local src = d.Source
		local changed = false
		if string.find(src, "Players.LocalPlayer", 1, true) then
			src = PRE .. string.gsub(src, "Players%.LocalPlayer", "__FAKE") changed = true
		end
		for _, c in COPIES do
			local pat = c[1] .. "%." .. c[2] .. "%f[%A]"
			if string.find(src, pat) then
				src = string.gsub(src, pat, c[1] .. "._Test_" .. c[2]) changed = true
			end
		end
		if d.Name == "GuideHud" then
			src = string.gsub(src, 'host:IsA%("ScreenGui"%)', '(host:IsA("ScreenGui") or host:IsA("Frame"))') changed = true
		end
		if d.Name == "ArsenalPage" then
			-- Essai de l'état « verrouillé » : skins 2 et 3 déjà refusés par le serveur pour toute arme.
			src = string.gsub(src, "local lockedSkins: { %[string%]: SkinChoice%.Locked } = {}", "local lockedSkins: any = setmetatable({}, { __index = function() return { [2] = true, [3] = true } end })", 1)
			changed = true
		end
		if d.Name == "Hud" then
			-- Commande de l'essai : l'attribut TestOpen ouvre ou ferme le tiroir comme un appui sur la flèche.
			src = string.gsub(src, "\thandle%.Activated:Connect%(function%(%)", "\t__FAKE:GetAttributeChangedSignal('TestOpen'):Connect(function() setOpen(__FAKE:GetAttribute('TestOpen') == true) end)\n\thandle.Activated:Connect(function()", 1)
			changed = true
		end
		if changed then d.Source = src patched += 1 end
	end
end
-- Personnage factice : racine, humanoïde, boss proche.
local world = Instance.new("Folder") world.Name = "_Test_pages_hud_monde" world.Parent = workspace
local char = Instance.new("Model") char.Name = "Essai" char.Parent = world
local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Anchored = true hrp.Size = Vector3.new(2, 2, 1) hrp.Position = Vector3.new(0, 20, 250) hrp.Transparency = 1 hrp.Parent = char
local hum = Instance.new("Humanoid") hum.MaxHealth = 100 hum.Health = 100 hum.Parent = char
char.PrimaryPart = hrp
local FAKE = require(root.FakePlayer)
FAKE.Character = char
FAKE:SetAttribute("EnergyRatio", 0.6)
char:SetAttribute("WeaponCategory", "epees")
char:SetAttribute("WeaponId", require(RS.Shared.data.WeaponCatalog).weapons[1].id)
-- Arme tenue pour l'écran de skin (Arsenal) : modèle « HeldWeapon » avec la clé du premier modèle de skins.
local held = Instance.new("Model") held.Name = "HeldWeapon" held.Parent = char
-- Le cache de require de Studio peut garder une ancienne forme du module de skins : clé en dur si `skins` manque.
local skinData = require(RS.Shared.data.WeaponSkins)
held:SetAttribute("WeaponSkinKey", if skinData.skins ~= nil then (next(skinData.skins)) else "EPE-04")
FAKE:SetAttribute("ArsenalAccess", true)
FAKE:SetAttribute("WeaponSkin", 1)
local ui, ctl = client.ui, client.controllers
local State = require(ctl.State)
State.player = { level = 5, xp = 62, xpRequired = 100, ecus = 406, unspentPoints = 2, maxPointsPerStat = 25 }
State.classes = { classId = "epeiste", books = {} }
State.crafting = { materials = { { id = "fer_brut", count = 12 }, { id = "bois_cendre", count = 7 } }, consumables = { { id = "potion_soin", count = 3 } } }
-- Inventaire complet : une arme tenue et jusqu'à quatre pièces d'armure d'emplacements différents, équipées.
local ArmorData = require(RS.Shared.data.ArmorData)
local WeaponCatalog = require(RS.Shared.data.WeaponCatalog)
local items, equipment, usedSlots = {}, {}, {}
local w = WeaponCatalog.weapons[1]
items[1] = { id = "w1", defId = w.id, itemLevel = 5, rarity = "rare", power = 40 }
for id, piece in ArmorData.byId do
	if piece.slot ~= nil and not usedSlots[piece.slot] and #items < 5 then
		usedSlots[piece.slot] = true
		local uid = "a" .. #items
		items[#items + 1] = { id = uid, defId = id, itemLevel = 4, rarity = "commun", power = 12 }
		equipment[piece.slot] = uid
	end
end
State.shop = { npcId = "essai", name = "Maître Forgeron", profile = "Forge", ecus = 406, restockSeconds = 600, offers = {
	{ id = "o1", kind = "consumable", ref = "potion_soin", price = 40, rarity = "commun", itemLevel = 1, bought = 0, limit = 5, rotating = false },
	{ id = "o2", kind = "material", ref = "fer_brut", price = 12, rarity = "commun", itemLevel = 1, bought = 0, limit = 20, rotating = false },
	{ id = "o3", kind = "weapon", ref = WeaponCatalog.weapons[1].id, price = 520, rarity = "rare", itemLevel = 5, bought = 0, limit = 1, rotating = true },
	{ id = "o4", kind = "consumable", ref = "pain_cuit", price = 15, rarity = "commun", itemLevel = 1, bought = 1, limit = 5, rotating = false },
} }
State.forge = { items = items, equipment = equipment, equippedWeaponId = "w1", playerLevel = 5 }
local errors, started = {}, {}
for _, name in (if ONLY_HUD_PAGES then { "Hud" } else { "Hud", "LootToast", "StatusBar", "ZoneTitle", "BossBar", "Minimap", "CombatHud", "SkillBar", "ArmorSkillBar", "WorldEventBanner", "TutorialHint", "GuideHud" }) do
	local ok, err = pcall(function() require(ui[name]).start() end)
	if ok then started[#started + 1] = name else errors[#errors + 1] = name .. ": " .. tostring(err) end
end
task.wait(1.5)
-- Retrait comme sur le téléphone réel : les ScreenGui à marges (CoreUI ou appareil) deviennent des cadres décalés.
-- Chaque ScreenGui garde son ordre d'affichage : son contenu va dans un cadre de 814 x 380 (coin haut gauche) puis
-- dans un cadre retiré de la barre du haut et des bords.
local wrapped = {}
for _, gui in SG:GetChildren() do
	if gui:IsA("ScreenGui") and not before[gui] then
		local kind = gui.ScreenInsets
		local top = if kind == Enum.ScreenInsets.DeviceSafeInsets then 0 else TOP
		local area = Instance.new("Frame") area.Name = "_Ecran" area.BackgroundTransparency = 1 area.BorderSizePixel = 0
		area.Size = UDim2.fromOffset(814, 380) area.ClipsDescendants = true
		local frame = Instance.new("Frame") frame.Name = "_Retrait" frame.BackgroundTransparency = 1 frame.BorderSizePixel = 0
		frame.Position = UDim2.fromOffset(SIDE, top) frame.Size = UDim2.fromOffset(814 - SIDE * 2, 380 - top)
		frame.Parent = area
		for _, child in gui:GetChildren() do if not child:IsA("UIBase") then child.Parent = frame end end
		gui.ScreenInsets = Enum.ScreenInsets.None
		area.Parent = gui
		wrapped[#wrapped + 1] = gui.Name
	end
end
-- Faux éléments Roblox : menu du haut à gauche (x 43 à 189, y 11 à 55) et bouton de saut (69, à 52 du bord, 20 du bas).
local fakeGui0 = Instance.new("ScreenGui") fakeGui0.Name = "_Test_pages_roblox" fakeGui0.ScreenInsets = Enum.ScreenInsets.None fakeGui0.DisplayOrder = 900 fakeGui0.Parent = SG
local fakeGui = Instance.new("Frame") fakeGui.Size = UDim2.fromOffset(814, 380) fakeGui.BackgroundTransparency = 1 fakeGui.Parent = fakeGui0
local pill = Instance.new("Frame") pill.Position = UDim2.fromOffset(43, 11) pill.Size = UDim2.fromOffset(146, 44) pill.BackgroundColor3 = Color3.new(1, 1, 1) pill.BackgroundTransparency = 0.3 pill.Parent = fakeGui
local pc = Instance.new("UICorner") pc.CornerRadius = UDim.new(0.5, 0) pc.Parent = pill
local jump = Instance.new("Frame") jump.AnchorPoint = Vector2.new(1, 1) jump.Position = UDim2.new(1, -52, 1, -20) jump.Size = UDim2.fromOffset(69, 69) jump.BackgroundColor3 = Color3.new(1, 1, 1) jump.BackgroundTransparency = 0.6 jump.Parent = fakeGui
local jc = Instance.new("UICorner") jc.CornerRadius = UDim.new(0.5, 0) jc.Parent = jump
return `viewport={workspace.CurrentCamera.ViewportSize} patches={patched}\ndemarres={table.concat(started, ",")}\nerreurs={#errors}\n{table.concat(errors, "\n")}\nretrait={table.concat(wrapped, ",")}`
