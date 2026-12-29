--!strict
-- Icône d'objet : miniature fixe (modèle 3D vu sous un angle automatique, jamais rotative) pour les
-- armes et armures, image de planche (sinon pictogramme coloré) pour les matériaux et consommables, contour,
-- niveau et quantité. Utilisée par l'inventaire, les boutiques, le marché et la forge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ArmorBuilder = require(Shared.logic.ArmorBuilder)
local ConsumableIcons = require(Shared.data.ConsumableIcons)
local IconSheets = require(Shared.logic.IconSheets)
local ItemStats = require(Shared.logic.ItemStats)
local MaterialData = require(Shared.data.MaterialData)
local MaterialIcons = require(Shared.data.MaterialIcons)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RarityFrame = require(script.Parent.RarityFrame)
local WeaponPreview = require(script.Parent.WeaponPreview)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)

local ItemIcon = {}

export type Spec = {
	kind: string, -- "weapon" | "armor" | "material" | "consumable"
	id: string, -- identifiant du modèle (arme, armure), du matériau (avec rareté éventuelle) ou du consommable
	rarity: string?,
	itemLevel: number?,
	count: number?,
}

-- Deux lettres par famille ; la couleur vient de Palette.family.
local FAMILY_GLYPH: { [string]: string } = {
	bois = "Bo",
	planche = "Pl",
	bois_enchante = "Be",
	minerai = "Mi",
	metal = "Lg",
	poudre = "Po",
	pierre = "Pi",
	gemme = "Ge",
	herbe = "He",
	fleur = "Fl",
	champignon = "Ch",
	cereale = "Ce",
	fibre = "Fi",
	tissu = "Ti",
	legume = "Lé",
	fruit = "Fr",
	condiment = "Co",
	viande = "Vi",
	cuir = "Cu",
	fourrure = "Fo",
	os = "Os",
	griffe = "Gr",
	plume = "Pm",
	trophee = "Tr",
	poisson = "Po",
	monstre = "Mo",
	essence = "Es",
	reactif = "Ré",
}
local DEFAULT_GLYPH = "Ma"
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

-- Image découpée dans une planche (matériaux ou consommables) ; false tant qu'elle n'est pas en ligne.
local function sheetImage(parent: Instance, sheets: IconSheets.Sheets, id: string): boolean
	local cut = IconSheets.find(sheets, id)
	if cut == nil then
		return false
	end
	local image = Instance.new("ImageLabel")
	image.Name = "Image"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = cut.image
	image.ImageRectSize = Vector2.new(cut.size, cut.size)
	image.ImageRectOffset = Vector2.new(cut.x, cut.y)
	image.Parent = parent
	return true
end

-- Nom lisible d'un matériau, avec sa rareté si elle n'est pas commune.
function ItemIcon.materialName(key: string): string
	local base, rarity = ItemStats.parseMaterialKey(key)
	local name = Noms.dire(Strings.get("material_" .. base))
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
	label.TextColor3 = Theme.family.lettre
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
	viewport.Ambient = Theme.showcase.ambient
	viewport.LightColor = Theme.showcase.light
	viewport.LightDirection = Vector3.new(-0.5, -1, -0.8)
	viewport.Parent = parent
	local model = ArmorBuilder.mannequin()
	local folder = ArmorBuilder.attach(model, pieceId)
	-- Les os ont servi à poser la pièce : invisibles, ils sont retirés (quinze Parts de moins par icône). Dans un
	-- ViewportFrame rien n'est simulé, la pièce reste en place.
	for _, bone in model:GetChildren() do
		if bone:IsA("BasePart") then
			bone:Destroy()
		end
	end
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
			glyphTile(content, CATEGORY_GLYPH[category] or "Ar", Theme.family.arme)
		end
	elseif spec.kind == "armor" then
		local piece = ArmorData.byId[spec.id]
		glyphTile(
			content,
			if piece then SLOT_GLYPH[piece.slot] else "Ar",
			if piece then Theme.family["armure_" .. piece.material] else Theme.family.arme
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
		if not sheetImage(content, MaterialIcons, base) then
			local family = familyById[base] or ""
			glyphTile(
				content,
				FAMILY_GLYPH[family] or DEFAULT_GLYPH,
				Theme.family[family] or Theme.family.defaut
			)
		end
	elseif not sheetImage(content, ConsumableIcons, spec.id) then
		glyphTile(content, "Po", Theme.family.consommable)
	end

	RarityFrame.apply(root, rarity, 8)

	if spec.itemLevel then
		local badge = Instance.new("TextLabel")
		badge.Name = "Level"
		badge.BackgroundTransparency = 1
		badge.Position = UDim2.fromOffset(4, 2)
		badge.Size = UDim2.fromOffset(size - 8, 16)
		badge.Text = Texte.get("interfaces_niveau", spec.itemLevel)
		badge.Font = Enum.Font.Fondamento
		badge.TextSize = math.max(12, math.floor(size / 6))
		badge.TextXAlignment = Enum.TextXAlignment.Left
		badge.TextColor3 = Theme.night.text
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
		count.TextColor3 = Theme.night.text
		count.TextStrokeTransparency = 0.1
		count.ZIndex = 20
		count.Parent = root
	end
	return root
end

return ItemIcon
