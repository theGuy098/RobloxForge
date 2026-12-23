-- Écrit en JSON les positions calculées par les vrais modules du jeu (menu, gestes, émotes), pour dessiner.py.
-- Usage : lune run tools/apercus/exporter <fichier.json>
-- Ce sont des simulations hors de Roblox : silhouettes en blocs, ni textures ni éclairage du jeu.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local AnimDef = require("../../src/shared/logic/combat/AnimDef")
local GestureTimeline = require("../../src/shared/logic/GestureTimeline")
local EmoteData = require("../../src/shared/data/EmoteData")
local GestureData = require("../../src/shared/data/GestureData")
local Ik = require("../../src/shared/logic/combat/Ik")
local RadialMenu = require("../../src/shared/logic/RadialMenu")
local MenuEntries = require("../../src/shared/logic/MenuEntries")
local Palette = require("../../src/client/ui/Palette")
local Glyphs = require("../../src/client/ui/Glyphs")
local Fissure = require("../../src/client/ui/Fissure")
local Interfaces = require("../../src/shared/data/textes/Interfaces")
local Strings = require("../../src/shared/data/Strings")

local FRAMES = 8 -- images par geste

local function v(p)
	return { p.x, p.y, p.z }
end
local function frame(f)
	return { p = v(f.pos), x = v(f.rot[1]), y = v(f.rot[2]), z = v(f.rot[3]) }
end

local function shoot(def, object, t)
	local bones = Ik.solve(AnimDef.sample(def, t) :: any)
	local shot = { t = t, bones = {}, parts = {}, corners = {} }
	for name, f in bones do
		shot.bones[name] = frame(f)
	end
	if object ~= nil then
		local placed = GestureTimeline.place(object, bones, t)
		for index, p in placed do
			local f = frame({ pos = p.pos, rot = p.rot })
			local piece = object.parts[index] :: any
			local a = Palette.object[p.color]
			local b = Palette.object[p.toColor or p.color]
			local mixed = {}
			for i = 1, 3 do
				mixed[i] = a[i] + (b[i] - a[i]) * p.mix
			end
			(f :: any).size = v(p.size);
			(f :: any).color = mixed;
			(f :: any).clear = p.clear;
			(f :: any).glow = piece.glow == true
			(f :: any).shape = piece.shape or "block"
			table.insert(shot.parts, f)
		end
		for _, corner in GestureTimeline.screenCorners(object, placed) do
			table.insert(shot.corners, v(corner))
		end
	end
	return shot
end

local out = {
	gestes = {},
	emotes = {},
	menus = {},
	palette = Palette.night,
	jour = Palette.day,
	or_ = Palette.gold,
}

for id, gesture in GestureData.gestures do
	local def, report =
		GestureTimeline.compile({ id = id, duration = gesture.duration, keys = gesture.keys })
	local object = if gesture.object then GestureData.objects[gesture.object] else nil
	local shots = {}
	for i = 0, FRAMES - 1 do
		table.insert(shots, shoot(def, object, gesture.duration * i / (FRAMES - 1)))
	end
	out.gestes[id] =
		{ shots = shots, reveal = gesture.reveal, duration = gesture.duration, report = report }
end

do
	for id, emote in EmoteData.emotes do
		local def =
			GestureTimeline.compile({ id = id, duration = emote.duration, keys = emote.keys })
		local object = if emote.object then EmoteData.objects[emote.object] else nil
		local shots = {}
		for i = 0, FRAMES - 1 do
			table.insert(shots, shoot(def, object, emote.duration * i / (FRAMES - 1)))
		end
		out.emotes[id] = { shots = shots, reveal = emote.duration, duration = emote.duration }
	end
end

-- Menu en rond : mêmes entrées, même placement et même fêlure que le jeu.
local names = {
	inventory = "menu_inventory",
	character = "menu_stats",
	classes = "menu_classes",
	destiny = "menu_destiny",
	quests = "menu_quests",
	achievements = "menu_achievements",
	characterSheet = "menu_fiche",
	settings = "ui_reglages_titre",
}
local screens = {
	{ "ordinateur", 1280, 720, 0, 0, 58, 0, 0.42, 0.5 },
	{ "telephone", 844, 390, 47, 47, 36, 21, 0.44, 0.52 },
	{ "petit_telephone", 568, 320, 0, 0, 36, 0, 0.5, 0.5 },
}
local ids = MenuEntries.wheel({
	"inventory",
	"character",
	"classes",
	"destiny",
	"quests",
	"achievements",
	"characterSheet",
	"map",
	"emotes",
	"settings",
})
for _, row in screens do
	for _, selected in { 0, 3 } do
		local screen = {
			width = row[2],
			height = row[3],
			insets = { left = row[4], right = row[5], top = row[6], bottom = row[7] },
		}
		local layout = RadialMenu.layout(#ids, screen, row[8] * row[2], row[9] * row[3])
		local items = {}
		for index, item in layout.items do
			local id = ids[index]
			local caption = if id == "map"
				then Interfaces.fr.interfaces_menu_carte
				elseif id == "emotes" then Interfaces.fr.interfaces_menu_gestes
				else Strings.get(names[id])
			local crack = {}
			if index == selected then
				local dx, dy = item.x - layout.x, item.y - layout.y
				local length = math.sqrt(dx * dx + dy * dy)
				local from, to = layout.core * 0.7 + 2, length - item.size / 2 * 1.12 + 2
				if to - from > 4 then
					crack = Fissure.build(
						layout.x + dx / length * from,
						layout.y + dy / length * from,
						layout.x + dx / length * to,
						layout.y + dy / length * to,
						{ seed = index * 7 + 3, steps = 5, branches = 2, width = 3 }
					)
				end
			end
			table.insert(items, {
				x = item.x,
				y = item.y,
				size = item.size,
				caption = item.caption,
				align = item.align,
				text = caption,
				shapes = Glyphs.get(id),
				selected = index == selected,
				crack = crack,
			})
		end
		table.insert(out.menus, {
			name = row[1] .. (if selected > 0 then "_vise" else ""),
			width = row[2],
			height = row[3],
			x = layout.x,
			y = layout.y,
			core = layout.core,
			items = items,
			centre = Interfaces.fr.interfaces_menu_centre,
			stroke = Glyphs.STROKE,
			unit = Glyphs.SIZE,
		})
	end
end

-- Roue des émotes et fenêtre d'or.
do
	local screen =
		{ width = 844, height = 390, insets = { left = 47, right = 47, top = 36, bottom = 21 } }
	local desktop =
		{ width = 1280, height = 720, insets = { left = 0, right = 0, top = 58, bottom = 0 } }
	for name, target in { emotes_telephone = screen, emotes_ordinateur = desktop } do
		local layout =
			RadialMenu.layout(#EmoteData.order + 1, target, target.width * 0.44, target.height / 2)
		local items = {}
		for index, item in layout.items do
			local id = EmoteData.order[index - 1]
			local emote = if id then EmoteData.emotes[id] else nil
			table.insert(items, {
				x = item.x,
				y = item.y,
				size = item.size,
				caption = item.caption,
				align = item.align,
				text = if emote
					then (Interfaces.fr :: any)[emote.textKey]
					else Interfaces.fr.interfaces_menu_phrases,
				shapes = if emote
					then GestureTimeline.figure(
						(
							GestureTimeline.compile({
								id = id,
								duration = emote.duration,
								keys = emote.keys,
							})
						),
						emote.peak,
						Glyphs.SIZE
					)
					else Glyphs.get("phrase"),
				selected = index == 6,
				crack = {},
			})
		end
		table.insert(out.menus, {
			name = name,
			width = target.width,
			height = target.height,
			x = layout.x,
			y = layout.y,
			core = layout.core,
			items = items,
			centre = Interfaces.fr.interfaces_menu_centre,
			stroke = Glyphs.STROKE,
			unit = Glyphs.SIZE,
		})
	end
	(out :: any).or_fenetre = { width = 460, height = 168, crack = Fissure.border(460, 168, 40) }
end

fs.writeFile(process.args[1], serde.encode("json", out))
