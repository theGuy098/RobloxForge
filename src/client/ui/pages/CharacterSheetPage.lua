--!strict
-- Page Fiche du personnage : niveau et classe, stats dérivées (CharacterSheet) et équipement porté.
-- Lecture seule : aucune action, donc aucune demande au serveur. Les données viennent de State ; Hud
-- redessine la page à chaque changement d'état. Sur tactile il n'y a pas de survol : un toucher sur une
-- ligne ouvre son explication, un second la referme.
-- Désactivée tant que le drapeau `characterSheet` vaut false (voir docs/fiche_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ClassData = require(Shared.data.ClassData)
local CombatConfig = require(Shared.data.CombatConfig)
local ProgressionData = require(Shared.data.ProgressionData)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local CharacterSheet = require(Shared.logic.CharacterSheet)
local Classes = require(Shared.logic.Classes)
local ItemCompare = require(Shared.logic.ItemCompare)
local SheetViewModel = require(Shared.logic.SheetViewModel)
local Stats = require(Shared.logic.Stats)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

-- Équipement porté : arme (descripteur ou nil) et armure par emplacement (descripteur ou nil).
type Equipment = { weapon: any?, armor: { [string]: any } }

local CharacterSheetPage = {}
CharacterSheetPage.id = "characterSheet"

-- Instances pures, créées une seule fois : mêmes données que le serveur (voir BalanceSim).
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local classes = Classes.new(ClassData, ProgressionData.stats.affinity)

-- Ligne dont l'explication est ouverte (« titre de section|numéro de ligne »), ou nil.
local openedLine: string? = nil

local function classLabel(classId: string?): string
	if classId == nil then
		return Strings.get("ui_fiche_no_class")
	end
	local key = "class_" .. classId
	return if Strings.has(key) then Strings.get(key) else classId
end

-- Objets du stock indexés par identifiant d'exemplaire (uid), tels que les envoie ForgeService.
local function itemsByUid(forge: any): { [string]: any }
	local byUid: { [string]: any } = {}
	for _, item in forge.items or {} do
		byUid[item.id] = item
	end
	return byUid
end

-- Descripteur d'un exemplaire porté, au format attendu par ItemCompare.resolve. nil si absent du stock.
local function descriptorOf(byUid: { [string]: any }, uid: string?, kind: string): any?
	if uid == nil then
		return nil
	end
	local item = byUid[uid]
	if item == nil then
		return nil
	end
	return {
		kind = kind,
		id = item.defId,
		itemLevel = item.itemLevel,
		rarity = item.rarity,
		damaged = item.damaged,
		upgrade = item.upgrade,
		quality = item.quality,
		smithName = item.smithName,
		durability = item.durability,
		lame = item.lame,
	}
end

local function equipmentOf(forge: any): Equipment
	local byUid = itemsByUid(forge)
	local equipped: { [string]: string } = forge.equipment or {}
	local armor: { [string]: any } = {}
	for _, slot in ArmorData.slots do
		armor[slot] = descriptorOf(byUid, equipped[slot], "armor")
	end
	return {
		weapon = descriptorOf(byUid, forge.equippedWeaponId, "weapon"),
		armor = armor,
	}
end

-- Cadence de l'arme, comme BalanceSim : celle de sa catégorie, à défaut la cadence générale.
-- nil sans arme : CharacterSheet omet alors le DPS et le signale.
local function cooldownOf(weapon: any?): number?
	if weapon == nil then
		return nil
	end
	local item = ItemCompare.resolve(weapon)
	if item == nil or item.kind ~= "weapon" then
		return nil
	end
	local attack = CombatConfig.autoAttack[item.category or ""]
	if attack ~= nil then
		return attack.cooldown
	end
	return CombatConfig.attackCooldown
end

-- Nom de l'objet porté, ou le libellé « emplacement libre » s'il n'y en a pas.
local function nameOf(descriptor: any?, fallback: string): string
	if descriptor == nil then
		return fallback
	end
	local item = ItemCompare.resolve(descriptor)
	return if item ~= nil then Noms.dire(item.name) else fallback
end

-- Construit la fiche à partir de l'état client. Renvoie l'équipement (pour la carte d'équipement) et la vue.
local function sheetOf(
	player: any,
	forge: any,
	classState: any,
	destiny: any?
): (Equipment, SheetViewModel.SheetView)
	local equipment = equipmentOf(forge)
	local derived = {
		stats = stats,
		classes = classes,
		destin = if destiny ~= nil then destiny.bonuses else nil,
		cooldown = cooldownOf(equipment.weapon),
		criticalChance = CombatConfig.criticalChance,
		criticalMultiplier = CombatConfig.criticalMultiplier,
		branches = if destiny ~= nil then destiny.branches else nil,
		referenceHp = CharacterSheet.healthPool(stats, player.level),
		attributs = Players.LocalPlayer:GetAttributes(),
	}
	local profile = {
		level = player.level,
		classId = classState.classId,
		stats = player.stats,
		unspentPoints = player.unspentPoints,
		ecus = player.ecus,
	}
	local sections, omitted = CharacterSheet.build(profile, equipment, derived)
	return equipment, SheetViewModel.build(sections, omitted)
end

local function note(parent: Instance, text: string, order: number)
	local label = Theme.label(parent, text, 15, Theme.colors.text)
	label.LayoutOrder = order
end

local function card(parent: Instance, order: number): Frame
	local box = Theme.frame(parent, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	Theme.corner(box, 10)
	Theme.stroke(box, Theme.colors.stroke, 2)
	Theme.padding(box, 12)
	Theme.listLayout(box, Theme.gap)
	return box
end

-- Titre de carte : police des titres, taille de libellé principal (bible UI, section 3).
local function heading(parent: Instance, text: string)
	local label = Theme.label(parent, text, 18, Theme.colors.text)
	label.Font = Theme.fonts.title
	label.LayoutOrder = 0
end

-- Une ligne « libellé … valeur » d'au moins 44 px (Theme.touchSize). Avec une explication, la ligne est un
-- bouton : le toucher ouvre ou referme l'explication sous la ligne.
local function lineRow(
	parent: Instance,
	key: string,
	label: string,
	value: string,
	tooltip: string,
	tone: string,
	order: number
)
	local interactive = tooltip ~= ""
	local row: GuiObject
	if interactive then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = false
		row = button
	else
		row = Instance.new("Frame")
	end
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = order
	row.Parent = parent
	Theme.listLayout(row, 2)

	local head = Theme.frame(row, nil, UDim2.new(1, 0, 0, Theme.touchSize))
	head.BackgroundTransparency = 1
	head.LayoutOrder = 0

	local name = Theme.label(head, label, 15, Theme.colors.text)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.Size = UDim2.fromScale(0.6, 1)
	name.TextYAlignment = Enum.TextYAlignment.Center

	-- Une baisse s'écrit en rouge de l'échec, lisible sur papier (4,79 : 1) ; le signe est déjà dans le texte.
	local amount = Theme.label(
		head,
		value,
		15,
		if tone == "negatif" then Theme.colors.bad else Theme.colors.text
	)
	amount.AutomaticSize = Enum.AutomaticSize.None
	amount.Position = UDim2.fromScale(0.6, 0)
	amount.Size = UDim2.fromScale(0.4, 1)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.TextYAlignment = Enum.TextYAlignment.Center

	if interactive then
		if openedLine == key then
			local explain = Theme.label(row, tooltip, 15, Theme.colors.text)
			explain.LayoutOrder = 1
		end
		(row :: TextButton).Activated:Connect(function()
			openedLine = if openedLine == key then nil else key
			PageManager.refresh()
		end)
	end
end

-- Rien à démarrer : la page lit State à chaque redessin. Présent pour que Hud (startPanel) l'appelle sans
-- avertissement, comme les autres pages optionnelles.
function CharacterSheetPage.start() end

function CharacterSheetPage.build(content: ScrollingFrame)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 10)
	end
	local player = State.player
	local forge = State.forge
	local classState = State.classes
	if player == nil or forge == nil or classState == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_fiche_loading"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end

	local equipment, view = sheetOf(player, forge, classState, State.destiny)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local header = Theme.label(
		content,
		Strings.get("ui_fiche_header", player.level, classLabel(classState.classId)),
		18,
		Theme.colors.text
	)
	header.Font = Theme.fonts.title
	header.LayoutOrder = nextOrder()

	-- Équipement porté : arme puis emplacements d'armure. Sans rien d'équipé, une explication s'affiche.
	local equipBox = card(content, nextOrder())
	heading(equipBox, Strings.get("ui_fiche_section_equipment"))
	local equipped = SheetViewModel.equipmentState(equipment, ArmorData.slots)
	if equipped.empty then
		note(equipBox, Strings.get("ui_fiche_empty_equipment"), 1)
	end
	local free = Strings.get("ui_fiche_slot_free")
	lineRow(
		equipBox,
		"equipement|arme",
		Strings.get("ui_fiche_slot_weapon"),
		nameOf(equipment.weapon, free),
		"",
		"neutre",
		2
	)
	for index, slot in ArmorData.slots do
		lineRow(
			equipBox,
			"equipement|" .. slot,
			Strings.get("ui_fiche_slot_" .. slot),
			nameOf(equipment.armor[slot], free),
			"",
			"neutre",
			index + 2
		)
	end

	if not view.valid then
		note(content, Strings.get("ui_fiche_invalid"), nextOrder())
		return
	end

	-- Sections de la fiche, dans l'ordre fixé par CharacterSheet.
	for _, section in view.sections do
		local box = card(content, nextOrder())
		heading(
			box,
			if section.titleKey ~= nil then Strings.get(section.titleKey) else section.title
		)
		if section.empty then
			note(box, Strings.get("ui_fiche_empty_section"), 1)
		end
		for lineIndex, line in section.lines do
			lineRow(
				box,
				section.title .. "|" .. lineIndex,
				line.label,
				line.value,
				line.tooltip,
				line.tone,
				lineIndex + 1
			)
		end
	end

	-- Valeurs que la fiche ne peut pas calculer : listées, jamais affichées à zéro.
	if #view.notes > 0 then
		local notesBox = card(content, nextOrder())
		heading(notesBox, Strings.get("ui_fiche_notes_title"))
		for index, text in view.notes do
			note(notesBox, Strings.get("ui_fiche_not_computed", text), index)
		end
	end
end

return CharacterSheetPage
