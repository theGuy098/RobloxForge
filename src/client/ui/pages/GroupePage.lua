--!strict
-- Page Groupe : répondre à une invitation, voir les membres et leur vie, passer la direction, exclure,
-- quitter, inviter les joueurs présents. Le serveur décide de tout ; la page n'envoie que des intentions.
--
-- Branchement : PageManager.register(gui, GroupePage.id, GroupePage.titleKey, GroupePage.build), puis
-- GroupePage.start() une fois (drapeau « social »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SocialConfig = require(Shared.data.SocialConfig)
local Strings = require(Shared.data.Strings)
local SocialController = require(script.Parent.Parent.Parent.controllers.SocialController)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local GroupePage = {}

GroupePage.id = "groupe"
GroupePage.titleKey = "groupe_titre"

local ROW_HEIGHT = Theme.touchSize + 12
local BUTTON_WIDTH = 104
local BAR_HEIGHT = 10

local hooked = false
local message = ""

local function refresh()
	if PageManager.current() == GroupePage.id then
		PageManager.refresh()
	end
end

local function nameOf(userId: number?): string
	local player = if userId ~= nil then Players:GetPlayerByUserId(userId) else nil
	return if player ~= nil then player.DisplayName else Strings.get("groupe_joueur")
end

local function note(parent: Instance, order: number, text: string): TextLabel
	local label = Theme.label(parent, text, 16, Theme.colors.text)
	label.LayoutOrder = order
	return label
end

local function row(parent: Instance, order: number, height: number): Frame
	local frame = Theme.frame(parent, Theme.colors.panelAlt, UDim2.new(1, 0, 0, height))
	frame.LayoutOrder = order
	Theme.corner(frame, 8)
	return frame
end

-- Texte à gauche d'une ligne, en laissant `reserved` pixels aux boutons de droite.
local function rowText(frame: Frame, text: string, reserved: number, height: number)
	local label = Theme.label(frame, text, 16, Theme.colors.text)
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(1, -reserved - 20, 0, height)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
end

-- Bouton rangé à droite d'une ligne ; `slot` 1 est le plus à droite.
local function rowButton(frame: Frame, slot: number, caption: string, color: Color3, run: () -> ())
	local button =
		Theme.button(frame, caption, color, UDim2.fromOffset(BUTTON_WIDTH, Theme.touchSize))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -6 - (slot - 1) * (BUTTON_WIDTH + Theme.gap), 0.5, 0)
	button.TextSize = 16
	button.Activated:Connect(run)
end

function GroupePage.build(content: ScrollingFrame)
	local me = Players.LocalPlayer.UserId
	local party = SocialController.getParty()
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	if message ~= "" then
		note(content, nextOrder(), message)
	elseif party.reason ~= nil then
		note(content, nextOrder(), Strings.get("groupe_refus"))
	end

	if party.invitedBy ~= nil then
		local invite = row(content, nextOrder(), ROW_HEIGHT)
		local text = Strings.get("groupe_invitation", nameOf(party.invitedBy))
		rowText(invite, text, 2 * (BUTTON_WIDTH + Theme.gap), ROW_HEIGHT)
		rowButton(invite, 2, Strings.get("commun_accepter"), Theme.colors.accent, function()
			message = ""
			SocialController.respond(true)
		end)
		rowButton(invite, 1, Strings.get("commun_refuser"), Theme.colors.bad, function()
			message = ""
			SocialController.respond(false)
		end)
	end

	local inParty: { [number]: boolean } = {}
	if party.inParty then
		local title = Theme.title(
			content,
			Strings.get("groupe_membres", #party.members, SocialConfig.party.maxSize)
		)
		title.LayoutOrder = nextOrder()
		local leading = party.leaderId == me
		for _, member in party.members do
			inParty[member.userId] = true
			local line = row(content, nextOrder(), ROW_HEIGHT)
			local tags = {}
			if member.userId == party.leaderId then
				table.insert(tags, Strings.get("groupe_chef"))
			end
			if member.userId == me then
				table.insert(tags, Strings.get("groupe_toi"))
			end
			local name = if member.name ~= "" then member.name else Strings.get("groupe_joueur")
			if #tags > 0 then
				name ..= " (" .. table.concat(tags, ", ") .. ")"
			end
			local others = leading and member.userId ~= me
			local reserved = if others then 2 * (BUTTON_WIDTH + Theme.gap) else 0
			rowText(line, name, reserved, 28)

			local health = member.health
			local lifeText = Theme.label(
				line,
				if health ~= nil
					then Strings.get("groupe_vie", math.floor(health * 100 + 0.5))
					else Strings.get("groupe_sans_vie"),
				13,
				Theme.colors.text
			)
			lifeText.Position = UDim2.fromOffset(10, 26)
			lifeText.Size = UDim2.new(1, -reserved - 20, 0, 16)
			lifeText.AutomaticSize = Enum.AutomaticSize.None
			local bar, setBar = Theme.bar(line, Theme.gauge.health, BAR_HEIGHT)
			bar.Position = UDim2.fromOffset(10, 43)
			bar.Size = UDim2.new(1, -reserved - 20, 0, BAR_HEIGHT)
			setBar(health or 0)

			if others then
				rowButton(
					line,
					2,
					Strings.get("groupe_nommer_chef"),
					Theme.colors.accent,
					function()
						message = ""
						SocialController.promote(member.userId)
					end
				)
				rowButton(line, 1, Strings.get("groupe_exclure"), Theme.colors.bad, function()
					message = ""
					SocialController.kick(member.userId)
				end)
			end
		end
		local leave = Theme.button(
			content,
			Strings.get("groupe_quitter"),
			Theme.colors.bad,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		leave.LayoutOrder = nextOrder()
		leave.Activated:Connect(function()
			message = ""
			SocialController.leave()
		end)
	else
		note(content, nextOrder(), Strings.get("groupe_seul"))
	end

	local heading = Theme.title(content, Strings.get("groupe_joueurs"))
	heading.LayoutOrder = nextOrder()
	local shown = 0
	for _, player in Players:GetPlayers() do
		if player.UserId ~= me and not inParty[player.UserId] then
			shown += 1
			local line = row(content, nextOrder(), ROW_HEIGHT)
			rowText(line, player.DisplayName, BUTTON_WIDTH, ROW_HEIGHT)
			rowButton(line, 1, Strings.get("groupe_inviter"), Theme.colors.accent, function()
				if SocialController.invite(player.UserId) then
					message = Strings.get("groupe_envoye", player.DisplayName)
				else
					message = Strings.get("groupe_refus")
				end
				refresh()
			end)
		end
	end
	if shown == 0 then
		note(content, nextOrder(), Strings.get("groupe_personne"))
	end
end

function GroupePage.start()
	if hooked then
		return
	end
	hooked = true
	SocialController.onPartyChanged(function(party)
		-- Un refus du serveur remplace le « invitation envoyée » affiché juste avant.
		if party.reason ~= nil then
			message = ""
		end
		refresh()
	end)
	Players.PlayerAdded:Connect(refresh)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh)
	end)
end

return GroupePage
