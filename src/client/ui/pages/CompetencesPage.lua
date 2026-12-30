--!strict
-- Page Compétences (drapeau pageCompetences) : les compétences de la classe portée et des pièces d'armure, en liste
-- et fiche. La barre reste celle du serveur (les quatre de la classe, dans l'ordre) : la page ne fait que la montrer.
--
-- Branchement : PageManager.register(gui, CompetencesPage.id, CompetencesPage.titleKey, CompetencesPage.build).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local SkillData = require(Shared.data.SkillData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.CompetencesBoss)
local Skills = require(Shared.logic.Skills)
local CompetenceTexte = require(Shared.logic.CompetenceTexte)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local CompetencesPage = {}

CompetencesPage.id = "competences"
CompetencesPage.titleKey = "competences_titre"

local ARMOR_SLOTS = { "casque", "plastron", "bottes" }

local classSkills = Skills.new(SkillData)
local view = PageListeFiche.newView()

local function text(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: any = if Strings.getLanguage() == "en" then Textes.en else Textes.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

-- Pictogramme dessiné (aucun asset) : la forme dit comment la compétence touche.
local function icon(def: any, locked: boolean)
	return function(parent: Instance, size: number): GuiObject
		local c = def.animation.color
		local tile = Theme.frame(
			parent,
			if locked
				then Theme.colors.panelAlt
				elseif c then Color3.fromRGB(c[1], c[2], c[3])
				else Theme.colors.accent,
			UDim2.fromOffset(size, size)
		)
		tile.Name = "SkillIcon"
		Theme.corner(tile, 8)
		Theme.stroke(tile, Theme.colors.trim, 2)
		local function mark(x: number, y: number, w: number, h: number, turn: number?): Frame
			local bar = Theme.frame(tile, Color3.fromRGB(40, 30, 22), UDim2.fromScale(w, h))
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.fromScale(x, y)
			bar.Rotation = turn or 0
			Theme.corner(bar, 4)
			return bar
		end
		local shape = def.shape.kind
		if def.kind == "heal" then
			mark(0.5, 0.5, 0.6, 0.18)
			mark(0.5, 0.5, 0.18, 0.6)
		elseif def.kind == "support" then
			mark(0.5, 0.45, 0.5, 0.4)
			mark(0.5, 0.62, 0.32, 0.32, 45)
		elseif shape == "circle" then
			local ring = mark(0.5, 0.5, 0.56, 0.56)
			ring.BackgroundTransparency = 1
			Theme.corner(ring, size)
			Theme.stroke(ring, Color3.fromRGB(40, 30, 22), 4)
			mark(0.5, 0.5, 0.14, 0.14)
		elseif shape == "cone" then
			mark(0.5, 0.48, 0.12, 0.62)
			mark(0.33, 0.5, 0.12, 0.58, -32)
			mark(0.67, 0.5, 0.12, 0.58, 32)
		elseif shape == "line" then
			mark(0.5, 0.5, 0.74, 0.12, -45)
			mark(0.64, 0.24, 0.3, 0.12)
			mark(0.76, 0.36, 0.12, 0.3)
		else
			mark(0.52, 0.45, 0.16, 0.68, 45)
			mark(0.34, 0.66, 0.34, 0.12, 45)
		end
		return tile
	end
end

type Known = { def: any, origin: string, filter: string, note: string, locked: boolean }

local function known(): { Known }
	local list: { Known } = {}
	local classes = State.classes
	local classId = if classes then classes.classId else nil
	local level = if State.player then State.player.level else 0
	for index, def in classSkills.forClass(classId) do
		local locked = level < def.level
		table.insert(list, {
			def = def,
			origin = text("competences_origine_classe", Strings.get("class_" .. tostring(classId))),
			filter = "classe",
			note = if locked
				then text("competences_verrou", def.level)
				else text("competences_case", index),
			locked = locked,
		})
	end
	local forge = State.forge
	if forge and forge.items and forge.equipment then
		local items: { [string]: any } = {}
		for _, item in forge.items do
			items[item.id] = item
		end
		for _, slot in ARMOR_SLOTS do
			local item = items[forge.equipment[slot]]
			local piece = if item then ArmorData.piece(item.defId) else nil
			if piece then
				for _, def in (ArmorData.skillData.classes :: any).armure do
					if def.id == piece.skillId then
						table.insert(list, {
							def = def,
							origin = text("competences_origine_armure", piece.name),
							filter = "armure",
							note = text("competences_portee_armure"),
							locked = false,
						})
						break
					end
				end
			end
		end
	end
	return list
end

function CompetencesPage.build(content: ScrollingFrame)
	local list = known()
	if #list == 0 then
		content.ScrollingEnabled = true
		PageManager.stateCard(
			content,
			"empty",
			text("competences_vide"),
			text("competences_vide_aide")
		)
		return
	end
	local english = Strings.getLanguage() == "en"
	local rows: { PageListeFiche.Row } = {}
	local byId: { [string]: Known } = {}
	for _, entry in list do
		local def = entry.def
		byId[def.id] = entry
		table.insert(rows, {
			id = def.id,
			title = def.name,
			note = entry.note
				.. "\n"
				.. text("competences_resume", tostring(def.cost), tostring(def.cooldown)),
			tone = if entry.locked then "negatif" else nil,
			filter = entry.filter,
			icon = icon(def, entry.locked),
		})
	end
	PageListeFiche.build(content, {
		help = text("competences_aide"),
		money = text("competences_niveau", if State.player then State.player.level else 0),
		empty = text("competences_vide"),
		filters = {
			{ id = "classe", label = text("competences_classe") },
			{ id = "armure", label = text("competences_armure") },
		},
		rows = rows,
		fiche = function(id: string): PageListeFiche.Fiche?
			local entry = byId[id]
			if entry == nil then
				return nil
			end
			local def = entry.def
			local seconds = CompetenceTexte.duration(def)
			return {
				title = def.name,
				subtitle = entry.origin,
				icon = icon(def, entry.locked),
				verdict = {
					text = entry.note,
					tone = if entry.locked then "negatif" else "positif",
				},
				notes = {
					-- La description écrite n'existe qu'en français ; en anglais elle est composée d'après les données.
					if english then CompetenceTexte.english(def) else def.description,
					if def.cost > 0
						then text("competences_cout", def.cost)
						else text("competences_gratuit"),
					text("competences_recharge", tostring(def.cooldown)),
					if seconds > 0
						then text("competences_duree", tostring(seconds))
						else text("competences_instant"),
				},
			}
		end,
	}, view)
end

return CompetencesPage
