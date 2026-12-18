--!strict
-- Notes de patch affichables en jeu (logique pure) : versions, nouveautés non vues, mise en forme.
-- Les données (PatchNotesData) sont injectées : ce module ne lit rien dans Roblox.
--
-- Une version : { version = "M.m.p", date = "AAAA-MM-JJ", title = "...",
--                 sections = { { kind = "ajouts" | "corrections" | "equilibrage", items = { ... } } } }
--
-- Les versions se comparent nombre par nombre (0.10.0 est après 0.9.2), jamais comme du texte.

local PatchNotes = {}

export type Section = {
	kind: string,
	items: { string },
}

export type Entry = {
	version: string,
	date: string,
	title: string,
	sections: { Section },
}

-- Libellés affichés pour chaque type de section.
PatchNotes.KINDS = {
	ajouts = "Ajouts",
	corrections = "Corrections",
	equilibrage = "Équilibrage",
}

-- Nombre de lignes affichées par section quand l'appelant n'en donne pas.
PatchNotes.DEFAULT_MAX_LINES = 8
PatchNotes.MAX_ITEM_CHARS = 160

-- Découpe « M.m.p » en trois nombres. Renvoie nil si le texte n'est pas une version valide.
function PatchNotes.parseVersion(version: any): { number }?
	if type(version) ~= "string" then
		return nil
	end
	local major, minor, patch = string.match(version, "^(%d+)%.(%d+)%.(%d+)$")
	if major == nil or minor == nil or patch == nil then
		return nil
	end
	return { tonumber(major) :: number, tonumber(minor) :: number, tonumber(patch) :: number }
end

-- Compare deux versions : -1, 0 ou 1. Renvoie nil si l'une des deux n'est pas une version valide.
function PatchNotes.compare(a: any, b: any): number?
	local left = PatchNotes.parseVersion(a)
	local right = PatchNotes.parseVersion(b)
	if left == nil or right == nil then
		return nil
	end
	for i = 1, 3 do
		if left[i] < right[i] then
			return -1
		end
		if left[i] > right[i] then
			return 1
		end
	end
	return 0
end

-- Version la plus récente des données. Les entrées dont la version est invalide sont ignorées.
function PatchNotes.latest(data: { Entry }): Entry?
	local best: Entry? = nil
	for _, entry in data do
		if PatchNotes.parseVersion(entry.version) ~= nil then
			if best == nil or PatchNotes.compare(entry.version, best.version) == 1 then
				best = entry
			end
		end
	end
	return best
end

-- Entrées plus récentes que `lastSeenVersion`, de la plus récente à la plus ancienne.
-- Sans version vue (nil, vide ou invalide), toutes les entrées valides sont renvoyées : le joueur
-- n'a encore rien lu. Les données ne sont pas modifiées.
function PatchNotes.unseen(data: { Entry }, lastSeenVersion: any): { Entry }
	local seenBefore = PatchNotes.parseVersion(lastSeenVersion) ~= nil
	local result: { Entry } = {}
	for _, entry in data do
		if PatchNotes.parseVersion(entry.version) ~= nil then
			if not seenBefore or PatchNotes.compare(entry.version, lastSeenVersion) == 1 then
				table.insert(result, entry)
			end
		end
	end
	table.sort(result, function(a: Entry, b: Entry)
		return PatchNotes.compare(a.version, b.version) == 1
	end)
	return result
end

-- Vérifie les données. Renvoie la liste des erreurs (vide si tout va bien).
function PatchNotes.validate(data: { Entry }): { string }
	local errors: { string } = {}
	local seenVersions: { [string]: boolean } = {}
	for i, entry in data do
		local label = "entrée " .. i .. " (" .. tostring(entry.version) .. ")"
		if PatchNotes.parseVersion(entry.version) == nil then
			table.insert(errors, label .. " : version invalide (attendu M.m.p)")
		elseif seenVersions[entry.version] then
			table.insert(errors, label .. " : version en double")
		end
		seenVersions[entry.version] = true
		if
			type(entry.date) ~= "string"
			or string.match(entry.date, "^%d%d%d%d%-%d%d%-%d%d$") == nil
		then
			table.insert(errors, label .. " : date invalide (attendu AAAA-MM-JJ)")
		end
		if type(entry.title) ~= "string" or entry.title == "" then
			table.insert(errors, label .. " : titre vide")
		end
		if type(entry.sections) ~= "table" or #entry.sections == 0 then
			table.insert(errors, label .. " : aucune section")
		else
			for _, section in entry.sections do
				if PatchNotes.KINDS[section.kind] == nil then
					table.insert(
						errors,
						label .. " : type de section inconnu « " .. tostring(section.kind) .. " »"
					)
				end
				if type(section.items) ~= "table" or #section.items == 0 then
					table.insert(
						errors,
						label .. " : section « " .. tostring(section.kind) .. " » vide"
					)
				else
					for _, item in section.items do
						if type(item) ~= "string" or item == "" then
							table.insert(errors, label .. " : ligne vide")
						elseif (utf8.len(item) or 0) > PatchNotes.MAX_ITEM_CHARS then
							table.insert(
								errors,
								label
									.. " : ligne de plus de "
									.. PatchNotes.MAX_ITEM_CHARS
									.. " caractères"
							)
						end
					end
				end
			end
		end
	end
	return errors
end

-- Mise en forme texte d'une entrée. Au plus `maxLinesPerSection` lignes par section ; le reste
-- est résumé en « … et N autre(s) » pour que l'interface reste lisible.
function PatchNotes.format(entry: Entry, maxLinesPerSection: number?): { string }
	if PatchNotes.parseVersion(entry.version) == nil then
		return { "Note de patch invalide." }
	end
	local limit = PatchNotes.DEFAULT_MAX_LINES
	if
		type(maxLinesPerSection) == "number"
		and maxLinesPerSection >= 1
		and math.floor(maxLinesPerSection) == maxLinesPerSection
	then
		limit = maxLinesPerSection
	end

	local lines = { string.format("Version %s (%s) : %s", entry.version, entry.date, entry.title) }
	for _, section in entry.sections do
		local heading = PatchNotes.KINDS[section.kind]
		if heading ~= nil then
			table.insert(lines, heading .. " :")
			local shown = math.min(limit, #section.items)
			for i = 1, shown do
				table.insert(lines, "  - " .. section.items[i])
			end
			local hidden = #section.items - shown
			if hidden > 0 then
				local word = if hidden == 1 then "autre" else "autres"
				table.insert(lines, string.format("  … et %d %s", hidden, word))
			end
		end
	end
	return lines
end

return PatchNotes
