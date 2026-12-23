--!strict
-- Icône d'objet : miniature fixe (modèle 3D vu sous un angle automatique, jamais rotative) pour les
-- armes et armures, pictogramme coloré pour les matériaux et consommables, contour de rareté,
-- niveau et quantité. Utilisée par l'inventaire, les boutiques, le marché et la forge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ArmorBuilder = require(Shared.logic.ArmorBuilder)
local ItemStats = require(Shared.logic.ItemStats)
local MaterialData = require(Shared.data.MaterialData)
local MaterialIcons = require(Shared.data.MaterialIcons)
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RarityFrame = require(script.Parent.RarityFrame)
local Theme = require(script.Parent.Theme)
local WeaponPreview = require(script.Parent.WeaponPreview)

local ItemIcon = {}

export type Spec = {
	kind: string, -- "weapon" | "armor" | "material" | "consumable"
	id: string, -- identifiant du modèle (arme, armure), du matériau (avec rareté éventuelle) ou du consommable
	rarity: string?,
	itemLevel: number?,
	count: number?,
}

local FAMILY_STYLE: { [string]: { any } } = {
	bois = { "Bo", Color3.fromRGB(150, 108, 66) },
	planche = { "Pl", Color3.fromRGB(190, 150, 96) },
	bois_enchante = { "Be", Color3.fromRGB(110, 170, 150) },
	minerai = { "Mi", Color3.fromRGB(130, 128, 140) },
	metal = { "Lg", Color3.fromRGB(170, 176, 190) },
	poudre = { "Po", Color3.fromRGB(200, 190, 160) },
	pierre = { "Pi", Color3.fromRGB(140, 140, 130) },
	gemme = { "Ge", Color3.fromRGB(110, 190, 220) },
	herbe = { "He", Color3.fromRGB(110, 170, 80) },
	fleur = { "Fl", Color3.fromRGB(230, 130, 170) },
	champignon = { "Ch", Color3.fromRGB(190, 120, 90) },
	cereale = { "Ce", Color3.fromRGB(226, 196, 100) },
	fibre = { "Fi", Color3.fromRGB(196, 186, 140) },
	tissu = { "Ti", Color3.fromRGB(180, 160, 210) },
	legume = { "Lé", Color3.fromRGB(150, 190, 90) },
	fruit = { "Fr", Color3.fromRGB(220, 110, 90) },
	condiment = { "Co", Color3.fromRGB(210, 150, 70) },
	viande = { "Vi", Color3.fromRGB(200, 100, 100) },
	cuir = { "Cu", Color3.fromRGB(150, 100, 64) },
	fourrure = { "Fo", Color3.fromRGB(176, 150, 124) },
	os = { "Os", Color3.fromRGB(226, 220, 200) },
	griffe = { "Gr", Color3.fromRGB(210, 205, 190) },
	plume = { "Pm", Color3.fromRGB(120, 170, 210) },
	trophee = { "Tr", Color3.fromRGB(230, 190, 80) },
	poisson = { "Po", Color3.fromRGB(100, 170, 200) },
	monstre = { "Mo", Color3.fromRGB(150, 110, 170) },
	essence = { "Es", Color3.fromRGB(150, 220, 230) },
	reactif = { "Ré", Color3.fromRGB(120, 200, 150) },
}
local DEFAULT_STYLE: { any } = { "Ma", Color3.fromRGB(190, 190, 180) }
local CATEGORY_GLYPH: { [string]: string } = {
	epees = "Ép",
	dagues = "Da",
	lances = "La",
	haches = "Ha",
	masses = "Ma",
	fleaux = "Fl",
	arcs = "Ar",
	arbaletes = "Ab",
	batons_feu = "Bf",
	batons_givre = "Bg",
	batons_lumiere = "Bl",
	batons_damnes = "Bd",
}
local SLOT_GLYPH = { casque = "Cq", plastron = "Pl", bottes = "Bt" }
local MATERIAL_COLOR: { [string]: Color3 } = {
	tissu = Color3.fromRGB(190, 175, 140),
	cuir = Color3.fromRGB(130, 90, 58),
	plaque = Color3.fromRGB(150, 158, 172),
}

local familyById: { [string]: string } = {}
for _, material in MaterialData.materials do
	familyById[material.id] = material.family
end
local categoryByWeapon: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	categoryByWeapon[weapon.id] = weapon.category
end

-- Rareté affichée d'un matériau : la plus haute entre sa rareté propre et celle de l'exemplaire.
function ItemIcon.materialRarity(key: string): string
	local base, variant = ItemStats.parseMaterialKey(key)
	local material = MaterialData.byId[base]
	local own = if material then material.rarity or "commun" else "commun"
	local order = ItemStats.rarityOrder
	return if (table.find(order, own) or 1) > (table.find(order, variant) or 1)
		then own
		else variant
end

-- Image du matériau découpée dans une planche (data/MaterialIcons) ; false si elle n'existe pas.
local function materialImage(parent: Instance, id: string): boolean
	local entry = MaterialIcons.index[id]
	local sheet = if entry then MaterialIcons.planches[entry.planche or entry[1]] else nil
	if sheet == nil then
		return false
	end
	local image = Instance.new("ImageLabel")
	image.Name = "Image"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = sheet
	image.ImageRectSize = Vector2.new(MaterialIcons.taille, MaterialIcons.taille)
	image.ImageRectOffset = Vector2.new(entry.x or entry[2], entry.y or entry[3])
	image.Parent = parent
	return true
end

-- Nom lisible d'un matériau, avec sa rareté si elle n'est pas commune.
function ItemIcon.materialName(key: string): string
	local base, rarity = ItemStats.parseMaterialKey(key)
	local name = Strings.get("material_" .. base)
	if rarity ~= "commun" then
		name ..= " (" .. Strings.get("item_rarity_" .. rarity) .. ")"
	end
	return name
end

local function glyphTile(parent: Instance, text: string, color: Color3)
	local tile = Instance.new("Frame")
	tile.Name = "Glyph"
	tile.AnchorPoint = Vector2.new(0.5, 0.5)
	tile.Position = UDim2.fromScale(0.5, 0.5)
	tile.Size = UDim2.fromScale(0.74, 0.74)
	tile.BackgroundColor3 = color
	tile.BorderSizePixel = 0
	tile.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = tile
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = text
	label.Font = Enum.Font.Fondamento
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(50, 34, 20)
	label.Parent = tile
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.22, 0)
	pad.PaddingBottom = UDim.new(0.22, 0)
	pad.Parent = label
end

-- Armure : mannequin invisible, seule la pièce est visible, vue de trois quarts, caméra cadrée dessus.
local function armorView(parent: Instance, pieceId: string)
	local piece = ArmorData.byId[pieceId]
	if piece == nil then
		return
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Armor3D"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(170, 165, 160)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.5, -1, -0.8)
	viewport.Parent = parent
	local model = ArmorBuilder.mannequin()
	for _, bone in model:GetChildren() do
		if bone:IsA("BasePart") then
			bone.Transparency = 1
		end
	end
	local folder = ArmorBuilder.attach(model, pieceId)
	model.Parent = viewport
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	if folder then
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") then
				local half = (part :: BasePart).Size / 2
				low = low:Min((part :: BasePart).Position - half)
				high = high:Max((part :: BasePart).Position + half)
			end
		end
	end
	if low.X == math.huge then
		return
	end
	local center, extent = (low + high) / 2, math.max((high - low).Magnitude, 1.5)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = extent / (2 * math.tan(math.rad(15))) * 1.05
	camera.CFrame = CFrame.lookAt(center + Vector3.new(0.45, 0.25, -1).Unit * distance, center)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end

-- Construit l'icône dans `parent` (carré de `size` pixels) et renvoie son cadre.
function ItemIcon.create(parent: Instance, spec: Spec, size: number): Frame
	local root = Instance.new("Frame")
	root.Name = "ItemIcon"
	root.Size = UDim2.fromOffset(size, size)
	root.BackgroundColor3 = Theme.colors.panelAlt
	root.BorderSizePixel = 0
	root.ClipsDescendants = false
	root.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = root

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.ClipsDescendants = true
	content.Parent = root
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 8)
	cc.Parent = content

	local rarity = spec.rarity or "commun"
	if spec.kind == "weapon" then
		local category = categoryByWeapon[spec.id] or "epees"
		if WeaponPreview.has(spec.id) then
			local view = WeaponPreview.create(content, spec.id, category)
			view.Size = UDim2.fromScale(1, 1)
		else
			glyphTile(content, CATEGORY_GLYPH[category] or "Ar", Color3.fromRGB(190, 200, 215))
		end
	elseif spec.kind == "armor" then
		local piece = ArmorData.byId[spec.id]
		glyphTile(
			content,
			if piece then SLOT_GLYPH[piece.slot] else "Ar",
			if piece then MATERIAL_COLOR[piece.material] else Color3.fromRGB(190, 200, 215)
		)
		if piece then
			local ok = pcall(armorView, content, spec.id)
			if ok then
				local fallback = content:FindFirstChild("Glyph")
				if fallback then
					fallback:Destroy()
				end
			end
		end
	elseif spec.kind == "material" then
		local base = ItemStats.parseMaterialKey(spec.id)
		rarity = ItemIcon.materialRarity(spec.id)
		if not materialImage(content, base) then
			local style: { any } = FAMILY_STYLE[familyById[base] or ""] or DEFAULT_STYLE
			glyphTile(content, style[1] :: string, style[2] :: Color3)
		end
	else
		glyphTile(content, "Po", Color3.fromRGB(150, 210, 170))
	end

	RarityFrame.apply(root, rarity, 8)

	if spec.itemLevel then
		local badge = Instance.new("TextLabel")
		badge.Name = "Level"
		badge.BackgroundTransparency = 1
		badge.Position = UDim2.fromOffset(4, 2)
		badge.Size = UDim2.fromOffset(size - 8, 16)
		badge.Text = "Niv. " .. spec.itemLevel
		badge.Font = Enum.Font.Fondamento
		badge.TextSize = math.max(12, math.floor(size / 6))
		badge.TextXAlignment = Enum.TextXAlignment.Left
		badge.TextColor3 = Color3.new(1, 1, 1)
		badge.TextStrokeTransparency = 0.2
		badge.ZIndex = 20
		badge.Parent = root
	end
	if spec.count and spec.count > 1 then
		local count = Instance.new("TextLabel")
		count.Name = "Count"
		count.BackgroundTransparency = 1
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(1, -4, 1, -2)
		count.Size = UDim2.fromOffset(size - 8, 18)
		count.Text = "×" .. spec.count
		count.Font = Enum.Font.Fondamento
		count.TextSize = math.max(13, math.floor(size / 5))
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.TextColor3 = Color3.new(1, 1, 1)
		count.TextStrokeTransparency = 0.1
		count.ZIndex = 20
		count.Parent = root
	end
	return root
end

return ItemIcon
