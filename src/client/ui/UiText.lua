--!strict
-- Textes de data/textes/Interface dans la langue choisie. Passe par Strings quand la clé y est (pack listé
-- dans StringsExtra) ; sinon lit le module directement, pour qu'un écran n'affiche jamais une clé brute.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Interface = require(Shared.data.textes.Interface)
local Strings = require(Shared.data.Strings)

local UiText = {}

function UiText.get(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local packs: { [string]: { [string]: string } } = Interface :: any
	local template = (packs[Strings.getLanguage()] or packs.fr)[key] or packs.fr[key]
	if template == nil then
		return key
	end
	return if select("#", ...) > 0 then string.format(template, ...) else template
end

-- Texte de `key`, ou `fallback` si personne ne le connaît.
function UiText.orElse(key: string, fallback: string): string
	local text = UiText.get(key)
	return if text == key then fallback else text
end

return UiText
