--!strict
-- Quêtes rares côté client : la fenêtre d'or de l'annonce et de la fin, et un rappel discret de l'objectif dans la
-- bande des bandeaux (quelques secondes, puis de temps en temps). Aucune règle ni aucun contenu ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared.logic.HudLayout)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.QueteRare)
local RemoteClient = require(script.Parent.RemoteClient)
local GoldWindow = require(script.Parent.Parent.ui.GoldWindow)
local HudCurtain = require(script.Parent.Parent.ui.HudCurtain)
local PageManager = require(script.Parent.Parent.ui.PageManager)
local Theme = require(script.Parent.Parent.ui.Theme)

local QueteRareController = {}

local SHOW_SECONDS, EVERY_SECONDS = 6, 45
local HEIGHT = 40
-- Même attribut que la bulle d'avis : le guide et les autres bandeaux cèdent la place.
local ATTRIBUTE = "AvisVisible"

local started = false
local vue: any = nil
local endsAt = 0
local showUntil, nextShow = 0, 0
local notice: string? = nil
local label: TextLabel? = nil
local holder: Frame? = nil
local visible = false

local function T(key: string, ...: any): string
	local template: string = if Strings.has(key)
		then Strings.get(key)
		else (if Strings.getLanguage() == "en" then Textes.en else Textes.fr)[key] or key
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local function pick(texte: any): string
	if type(texte) ~= "table" then
		return ""
	end
	return tostring(if Strings.getLanguage() == "en" then texte.en else texte.fr)
end

local function follow(next: any, seconds: number?)
	vue = next
	if vue == nil then
		return
	end
	endsAt = os.clock() + vue.reste
	showUntil = os.clock() + (seconds or SHOW_SECONDS)
	nextShow = os.clock() + EVERY_SECONDS
end

local function onEvent(payload: any)
	if type(payload) ~= "table" then
		return
	end
	if payload.kind == "annonce" then
		follow(payload.vue)
		local minutes = if vue then math.ceil(vue.reste / 60) else 0
		local title = `{T("qr_rarete")} : {pick(payload.titre)}`
		-- Deux fenêtres courtes plutôt qu'une longue : un téléphone n'a que 320 points de haut.
		GoldWindow.show({ title = title, text = pick(payload.appel) })
		GoldWindow.show({
			title = title,
			text = table.concat({
				T("qr_duree", minutes),
				T("qr_echec", pick(payload.echec)),
				T("qr_recompenses", payload.xp or 0, payload.ecus or 0),
			}, "\n"),
			choices = {
				{
					text = T("qr_accepter"),
					choose = function()
						showUntil = os.clock() + SHOW_SECONDS
					end,
				},
			},
		})
	elseif payload.kind == "suivi" then
		follow(payload.vue)
	elseif payload.kind == "reussie" then
		vue = nil
		GoldWindow.show({
			title = T("qr_reussie"),
			text = pick(payload.texte) .. "\n" .. T("qr_gains", payload.xp or 0, payload.ecus or 0),
		})
	elseif payload.kind == "ratee" or payload.kind == "expiree" then
		vue = nil
		GoldWindow.show({ title = T("qr_ratee"), text = pick(payload.texte) })
	elseif payload.kind == "rumeur" then
		notice = T("qr_rumeur")
		showUntil = os.clock() + SHOW_SECONDS
	end
end

local function othersBusy(): boolean
	local player = Players.LocalPlayer
	if PageManager.current() ~= nil then
		return true
	end
	for _, name in HudLayout.BANNER_ATTRIBUTES do
		if player:GetAttribute(name) == true and not (visible and name == ATTRIBUTE) then
			return true
		end
	end
	return false
end

local function update()
	local frame, text = holder, label
	if frame == nil or text == nil then
		return
	end
	local now = os.clock()
	if vue ~= nil and now >= nextShow then
		showUntil, nextShow = now + SHOW_SECONDS, now + EVERY_SECONDS
	end
	local show = now < showUntil and (vue ~= nil or notice ~= nil) and not othersBusy()
	if show and vue ~= nil then
		local left = math.max(0, math.floor(endsAt - now))
		text.Text = T("qr_suivi", pick(vue.objectif), vue.compte, vue.requis)
			.. "  "
			.. T("qr_reste", math.floor(left / 60), left % 60)
	elseif show then
		text.Text = notice :: string
	elseif now >= showUntil then
		notice = nil
	end
	if show ~= visible then
		visible = show
		frame.Visible = show
		Players.LocalPlayer:SetAttribute(ATTRIBUTE, show)
	end
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "QueteRare"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 9
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(screen)
	local frame =
		Theme.frame(screen, Theme.night.panel, UDim2.fromOffset(HudLayout.band.width, HEIGHT))
	frame.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
	frame.Visible = false
	Theme.corner(frame, 4)
	local text = Theme.label(frame, "", 15, Theme.gold.mask)
	text.AutomaticSize = Enum.AutomaticSize.None
	text.Position = UDim2.fromOffset(8, 2)
	text.Size = UDim2.new(1, -16, 1, -4)
	text.TextScaled = true
	text.TextXAlignment = Enum.TextXAlignment.Center
	local fit = Instance.new("UITextSizeConstraint")
	fit.MinTextSize = 11
	fit.MaxTextSize = 15
	fit.Parent = text
	holder, label = frame, text
end

function QueteRareController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		build()
		RemoteClient.listen("QueteRareEvent", onEvent)
		local ok, result = RemoteClient.invoke("QueteRareState")
		if ok and type(result) == "table" and result.ok then
			follow(result.vue)
		end
		while true do
			update()
			task.wait(0.5)
		end
	end)
end

return QueteRareController
