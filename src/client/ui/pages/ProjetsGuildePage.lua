--!strict
-- Page des projets de guilde (drapeau `projetsGuilde`), ouverte au tableau et à la porte de l'étage : le but de la
-- semaine et le boss de la semaine. Lecture seule. NON VÉRIFIÉ EN STUDIO.
--
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build), puis Page.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.ProjetsGuilde)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local Page = {}

Page.id = "projets"
Page.titleKey = "projets_titre"

local answer: any = nil
local waiting = false
local listView = PageListeFiche.newView()

local function T(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key]
	if template == nil then
		-- Nom d'un boss : son texte appartient aux donjons.
		return Strings.get(key, ...)
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local function ask()
	if waiting then
		return
	end
	waiting = true
	task.spawn(function()
		local ok, result = RemoteClient.invoke("ProjetsGuildeEtat")
		waiting = false
		answer = if ok and type(result) == "table"
			then result
			else { ok = false, reason = "indisponible" }
		if PageManager.current() == Page.id then
			PageManager.refresh()
		end
	end)
end

local function status(paid: boolean, done: boolean, reward: number): string
	if paid then
		return T("projets_paye")
	end
	return if done then T("projets_du") else T("projets_recompense", reward)
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local vue = if answer ~= nil then answer.vue else nil
	if vue ~= nil then
		local hours = math.ceil(vue.left / 3600)
		local function add(id: string, title: string, note: string, notes: { string })
			table.insert(rows, { id = id, filter = "semaine", title = title, note = note })
			fiches[id] = function(): PageListeFiche.Fiche
				return { title = title, subtitle = note, notes = notes }
			end
		end
		local name = T("projets_but_" .. vue.goal)
		add("but", T("projets_but"), T("projets_avance", vue.n, vue.target), {
			name,
			status(vue.paid, vue.n >= vue.target, vue.reward),
			T("projets_fin", hours),
		})
		add("porte", T("projets_porte"), T(vue.boss), {
			T("projets_porte_aide", vue.level),
			status(vue.bossPaid, vue.won, vue.bossReward),
			T("projets_fin", hours),
		})
	end
	local empty = if answer == nil
		then T("projets_chargement")
		else T(
			if answer.reason == "sans_guilde" then "projets_sans_guilde" else "projets_indisponible"
		)
	return {
		help = T("projets_aide"),
		money = "",
		filters = { { id = "semaine", label = T("projets_filtre") } },
		rows = rows,
		fiche = function(id: string): PageListeFiche.Fiche?
			local make = fiches[id]
			return if make ~= nil then make() else nil
		end,
		empty = empty,
	}
end

function Page.build(content: ScrollingFrame)
	if answer == nil then
		ask()
	end
	PageListeFiche.build(content, spec(), listView)
end

function Page.start()
	local prompts = game:GetService("ProximityPromptService")
	prompts.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "GuildeProjets" then
			answer = nil
			PageManager.open(Page.id)
			ask()
		end
	end)
	prompts.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "GuildeProjets" then
			prompt.ActionText = T("projets_prompt")
		end
	end)
end

return Page
