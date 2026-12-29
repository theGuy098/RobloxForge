--!strict
-- Page Serments : ton maître, tes apprentis, la transmission d'une technique, proposer et rompre. Le serveur décide
-- de tout ; la page n'envoie que des intentions et affiche le dernier état reçu.
--
-- Branchement : page optionnelle du menu (drapeau « mentor ») ; Hud appelle MentorPage.start() une fois.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MentorData = require(Shared.data.MentorData)
local Strings = require(Shared.data.Strings)
local MentorController = require(script.Parent.Parent.Parent.controllers.MentorController)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local MentorPage = {}

MentorPage.id = MentorController.pageId
MentorPage.titleKey = MentorController.titleKey

local T = MentorController.text

local hooked = false
-- Serment qu'on a demandé à rompre une première fois.
local breaking: number? = nil

local function refresh()
	if PageManager.current() == MentorPage.id then
		PageManager.refresh()
	end
end

-- Écrit les éléments les uns sous les autres.
local function writer(content: ScrollingFrame)
	local order = 0
	local out = {}
	function out.title(value: string)
		order += 1
		Theme.title(content, value).LayoutOrder = order
	end
	function out.text(value: string, color: Color3?)
		order += 1
		Theme.label(content, value, 15, color).LayoutOrder = order
	end
	function out.button(caption: string, color: Color3?, run: () -> ())
		order += 1
		local button = Theme.button(
			content,
			caption,
			color or Theme.colors.accent,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		button.TextWrapped = true
		button.LayoutOrder = order
		button.Activated:Connect(run)
	end
	return out
end

-- Rompre demande deux touchers.
local function breakButton(page: any, userId: number)
	local sure = breaking == userId
	page.button(
		T(if sure then "mentor_rompre_sur" else "mentor_rompre"),
		if sure then Theme.colors.bad else Theme.colors.accentDeep,
		function()
			if breaking == userId then
				breaking = nil
				MentorController.finish(userId)
			else
				breaking = userId
				refresh()
			end
		end
	)
end

function MentorPage.build(content: ScrollingFrame)
	local page = writer(content)
	local note = MentorController.message()
	if note ~= "" then
		page.text(note, Theme.colors.warn)
	end

	local offers = MentorController.offers()
	if #offers > 0 then
		page.title(T("mentor_offres"))
		for _, offer in offers do
			page.button(T("mentor_accepter", offer.name), nil, function()
				MentorController.accept(offer.userId)
			end)
		end
	end

	local state = MentorController.state()
	if state == nil then
		page.text(T("mentor_indisponible"), Theme.colors.muted)
		return
	end

	-- Sans clé « 0 » : aucun maître.
	local bound: { [number]: boolean } = { [Players.LocalPlayer.UserId] = true }
	page.title(T("mentor_maitre"))
	if state.master ~= 0 then
		bound[state.master] = true
		page.text(state.masterName or T("mentor_absent"))
		breakButton(page, state.master)
	else
		page.text(T("mentor_sans_maitre"), Theme.colors.muted)
	end

	page.title(T("mentor_apprentis", #state.apprentices, MentorData.maxApprentices))
	if #state.apprentices == 0 then
		page.text(T("mentor_sans_apprenti"), Theme.colors.muted)
	else
		page.text(T("mentor_unique"), Theme.colors.muted)
	end
	for _, apprentice in state.apprentices do
		bound[apprentice.userId] = true
		page.text(apprentice.name or T("mentor_absent"))
		if apprentice.name ~= nil then
			if #apprentice.teachable == 0 then
				page.text(T("mentor_rien"), Theme.colors.muted)
			end
			for _, technique in apprentice.teachable do
				local name = if Strings.getLanguage() == "en" then technique.en else technique.fr
				page.button(T("mentor_transmettre", name), nil, function()
					MentorController.teach(apprentice.userId, technique.id)
				end)
			end
		end
		breakButton(page, apprentice.userId)
	end

	page.title(T("mentor_nouveau"))
	if not state.canTeach then
		page.text(T("mentor_niveau", MentorData.masterForgeLevel), Theme.colors.muted)
		return
	end
	if #state.apprentices >= MentorData.maxApprentices then
		page.text(T("mentor_refus_no_place"), Theme.colors.muted)
		return
	end
	page.text(T("mentor_approche"), Theme.colors.muted)
	local shown = 0
	for _, player in Players:GetPlayers() do
		if not bound[player.UserId] then
			shown += 1
			page.button(T("mentor_proposer", player.DisplayName), nil, function()
				MentorController.offer(player.UserId, player.DisplayName)
			end)
		end
	end
	if shown == 0 then
		page.text(T("mentor_personne"), Theme.colors.muted)
	end
end

-- Écoute le serveur ; l'état est redemandé à chaque ouverture de la page.
function MentorPage.start()
	if hooked then
		return
	end
	hooked = true
	MentorController.onChange(refresh)
	local open = false
	PageManager.onChange(function(id: string?)
		local now = id == MentorPage.id
		if now and not open then
			breaking = nil
			MentorController.refresh()
		end
		open = now
	end)
	MentorController.start()
end

return MentorPage
