--!strict
-- Analyse statique d'un script client : repère les lectures de Workspace qui supposent le monde complet.
-- Avec StreamingEnabled, le décor, les PNJ et les monstres peuvent être absents du client ; lire
-- `Workspace.World` ou attendre `World` sans délai plante ou bloque le contrôleur. Ce module est pur
-- (texte en entrée, liste de violations en sortie) ; tests/StreamingAudit.spec.lua l'applique à src/client.
--
-- Règles :
--   index_direct       `Workspace.<Nom>` pour un Nom qui n'est pas un membre du moteur : erreur si absent.
--   attente_sans_delai `Workspace:WaitForChild("Nom")` ou `:WaitForChild("World")` sans délai : peut bloquer.
--   usage_sans_garde   `local x = Workspace:FindFirstChild("Nom")` puis une première utilisation de `x`
--                      sans test de nil (`x == nil`, `x ~= nil`, `if x`, `x and`, `not x`).
-- Une exception volontaire se marque par `-- streaming-ok : raison` sur la ligne ou la précédente.

local StreamingAudit = {}

export type Violation = { line: number, rule: string, text: string }

-- Membres de Workspace présents dès le départ, sans streaming (propriétés, services, signaux, méthodes).
local ENGINE_MEMBERS: { [string]: boolean } = {
	CurrentCamera = true,
	Terrain = true,
	Gravity = true,
	DescendantAdded = true,
	DescendantRemoving = true,
	ChildAdded = true,
	ChildRemoved = true,
	StreamingEnabled = true,
	Raycast = true,
	GetPartBoundsInRadius = true,
	GetPartBoundsInBox = true,
	GetPartsInPart = true,
	Name = true,
	Parent = true,
	PersistentLoaded = true,
	FallenPartsDestroyHeight = true,
	AirDensity = true,
	GlobalWind = true,
	DistributedGameTime = true,
	CurrentTime = true,
}
local EXEMPTION = "streaming-ok"
local GUARD_WINDOW = 6 -- lignes examinées après l'affectation pour trouver la première utilisation

local function isExempt(lines: { string }, index: number): boolean
	local here = lines[index] or ""
	local before = lines[index - 1] or ""
	return here:find(EXEMPTION, 1, true) ~= nil or before:find(EXEMPTION, 1, true) ~= nil
end

-- Retire le commentaire de fin de ligne (hors chaînes simples : suffisant pour ce dépôt).
local function code(line: string): string
	local stripped = line:gsub("%-%-.*$", "")
	return stripped
end

local function usesVariable(text: string, name: string): boolean
	return text:find("%f[%w_]" .. name .. "%f[^%w_]") ~= nil
end

local function guards(text: string, name: string): boolean
	local pattern = "%f[%w_]" .. name .. "%f[^%w_]"
	return text:find(pattern .. "%s*[=~]=%s*nil") ~= nil
		or text:find("nil%s*[=~]=%s*" .. pattern) ~= nil
		or text:find("if%s+" .. pattern) ~= nil
		or text:find("not%s+" .. pattern) ~= nil
		or text:find("%f[%w_]if%s*%(?%s*" .. pattern) ~= nil
		or text:find(pattern .. "%s+and%s") ~= nil
		or text:find(pattern .. "%s+or%s") ~= nil
		or text:find("assert%(%s*" .. pattern) ~= nil
end

function StreamingAudit.scan(source: string): { Violation }
	local lines = string.split(source, "\n")
	local found: { Violation } = {}
	local function add(index: number, rule: string)
		if not isExempt(lines, index) then
			table.insert(
				found,
				{ line = index, rule = rule, text = (lines[index] :: string):gsub("^%s+", "") }
			)
		end
	end
	for index, raw in lines do
		local text = code(raw)
		for member in text:gmatch("[Ww]orkspace%.([%a_][%w_]*)") do
			if not ENGINE_MEMBERS[member] then
				add(index, "index_direct")
			end
		end
		if
			text:find('[Ww]orkspace:WaitForChild%(%s*"[^"]+"%s*%)') ~= nil
			or text:find(':WaitForChild%(%s*"World"%s*%)') ~= nil
		then
			add(index, "attente_sans_delai")
		end
		local variable = text:match("^%s*local%s+([%a_][%w_]*)%s*=%s*[Ww]orkspace:FindFirstChild%(")
		if variable ~= nil then
			for next = index + 1, math.min(index + GUARD_WINDOW, #lines) do
				local following = code(lines[next] :: string)
				if usesVariable(following, variable) then
					if not guards(following, variable) then
						add(index, "usage_sans_garde")
					end
					break
				end
			end
		end
	end
	return found
end

return StreamingAudit
