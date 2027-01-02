--!strict
-- Carnet des découvertes : les lieux trouvés, par genre ; un avis à chaque trouvaille. Les lieux pas encore
-- trouvés ne sont pas montrés. Modèle de page unique (PageListeFiche), lecture seule.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.DecouvertesData)
local RegionMap = require(Shared.data.RegionMap)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Decouvertes)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local LootToast = require(script.Parent.Parent.LootToast)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local CarnetPage = {}

CarnetPage.id = "carnet"
CarnetPage.titleKey = "carnet_titre"

local state: any = nil
local failed = false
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

local function regionName(id: string): string
	local key = "felure_region_" .. id
	if Strings.has(key) then
		return Strings.get(key)
	end
	for _, region in RegionMap.regions do
		if region.id == id then
			return region.name
		end
	end
	return id
end

function CarnetPage.content(
	shown: any
): ({ PageListeFiche.Row }, { [string]: PageListeFiche.Fiche })
	local found: { [string]: boolean } = {}
	for _, id in shown.trouvees do
		found[id] = true
	end
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	for _, lieu in Data.lieux do
		if found[lieu.id] then
			local title = T("dec_" .. lieu.id)
			local where = T("carnet_genre_" .. lieu.genre) .. " · " .. regionName(lieu.region)
			table.insert(rows, { id = lieu.id, title = title, note = where, filter = lieu.genre })
			fiches[lieu.id] =
				{ title = title, subtitle = where, notes = { T("dec_" .. lieu.id .. "_texte") } }
		end
	end
	return rows, fiches
end

local function fetch()
	if waiting then
		return
	end
	waiting = true
	local ok, reply = RemoteClient.invoke("DecouvertesEtat")
	waiting = false
	failed = not ok or type(reply) ~= "table"
	if not failed then
		state = reply
	end
	if PageManager.current() == CarnetPage.id then
		PageManager.refresh()
	end
end

function CarnetPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		content.ScrollingEnabled = true
		PageManager.stateCard(
			content,
			if failed then "error" else "loading",
			T(if failed then "carnet_erreur" else "carnet_chargement"),
			nil,
			1
		)
		return
	end
	local rows, fiches = CarnetPage.content(state)
	local filters = {}
	for _, genre in { "vue", "ruine", "tombe", "campement", "secret" } do
		table.insert(filters, { id = genre, label = T("carnet_genre_" .. genre) })
	end
	PageListeFiche.build(content, {
		help = T("carnet_aide") .. " : " .. T("carnet_compte", #rows, #Data.lieux),
		money = T("carnet_bourse", state.ecus),
		empty = T("carnet_rien"),
		filters = filters,
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

function CarnetPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == CarnetPage.id then
			state, failed = nil, false
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("DecouverteAvis", function(payload: any)
			LootToast.announce(T("carnet_trouve", T("dec_" .. payload.id), payload.ecus))
		end)
	end)
end

return CarnetPage
