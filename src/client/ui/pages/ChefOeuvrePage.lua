--!strict
-- Page des chefs-d'œuvre (drapeau `chefsOeuvre`) : les pièces dignes, leur coût, et ceux déjà faits.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Data = require(Shared.data.ChefOeuvreData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.ChefsOeuvre)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local ChefOeuvrePage = {}

ChefOeuvrePage.id = "chefsOeuvre"
ChefOeuvrePage.titleKey = "chef_titre"

local state: any = nil
local message = ""
local waiting = false
local hooked = false
local view = PageListeFiche.newView()

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function pieceName(piece: any): string
	local armor = ArmorData.byId[piece.defId]
	return piece.name or (if armor then armor.name else Strings.get("weapon_" .. piece.defId))
end

local function send(remote: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, answer = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok or type(answer) ~= "table" then
			message = T("chef_err_generique")
		else
			state = answer.vue or state
			local key = "chef_err_" .. tostring(answer.reason)
			message = if answer.ok
				then (if remote == "ChefOeuvreFaire" then T("chef_fait") else "")
				else T(if Textes.fr[key] ~= nil then key else "chef_err_generique")
		end
		if PageManager.current() == ChefOeuvrePage.id then
			PageManager.refresh()
		end
	end)
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	for _, piece in state.pieces do
		table.insert(rows, {
			id = piece.uid,
			title = pieceName(piece),
			note = if piece.chef
				then T("chef_rang", piece.chef)
				else T("chef_note", piece.quality, piece.level),
			tone = if piece.chef then "positif" else nil,
			filter = if piece.chef then "faits" else "a_faire",
		})
		fiches[piece.uid] = function()
			if piece.chef then
				local notes = { T("chef_note", piece.quality, piece.level), T("chef_effet") }
				if (piece.serie or 0) > 0 then
					table.insert(notes, 1, T("chef_serie", piece.serie))
				end
				return {
					title = pieceName(piece),
					subtitle = T("chef_rang", piece.chef),
					notes = notes,
				}
			end
			local why = if state.ecus < Data.ecus
				then "chef_err_ecus"
				elseif state.materials < Data.materials then "chef_err_materiaux"
				else nil
			return {
				title = pieceName(piece),
				subtitle = T("chef_note", piece.quality, piece.level),
				notes = {
					T("chef_cout", Data.ecus, Data.materials, state.materials),
					T("chef_effet"),
				},
				action = {
					caption = T("chef_faire"),
					hold = true,
					blocked = why ~= nil,
					how = if why then T(why) else nil,
					run = function()
						send("ChefOeuvreFaire", piece.uid)
					end,
				},
			}
		end
	end
	return {
		help = if message ~= "" then message else T("chef_aide", Data.quality),
		money = T("chef_argent", state.ecus),
		empty = T("chef_vide", Data.quality),
		filters = {
			{ id = "a_faire", label = T("chef_filtre_a_faire") },
			{ id = "faits", label = T("chef_filtre_faits") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

function ChefOeuvrePage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("chef_titre"),
			if message ~= "" then message else T("chef_chargement"),
			1
		)
		if message == "" then
			send("ChefOeuvreEtat")
		end
		return
	end
	PageListeFiche.build(content, spec(), view)
end

function ChefOeuvrePage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == ChefOeuvrePage.id then
			message = ""
			send("ChefOeuvreEtat")
		end
	end)
end

return ChefOeuvrePage
