--!strict
-- Met en forme l'avancement pour la console. Logique pure, sans dépendance à Roblox.

local ProjectStatus = require(script.Parent.Parent.data.ProjectStatus)

local ICONS: { [string]: string } = {
	termine = "[x]",
	en_cours = "[~]",
	a_faire = "[ ]",
}

local StatusReport = {}

function StatusReport.lines(): { string }
	local lines: { string } = { "=== RobloxForge : avancement ===" }
	for _, phase in ProjectStatus.phases do
		local suffix = if phase.note then " - " .. phase.note else ""
		table.insert(
			lines,
			string.format("%s Phase %s : %s%s", ICONS[phase.state], phase.id, phase.name, suffix)
		)
	end
	return lines
end

return StatusReport
