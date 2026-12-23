--!strict
-- Textes des interfaces du chantier « interfaces ». Passe par Strings ; si le module Interfaces n'est pas encore
-- inscrit dans StringsExtra, lit directement ses tables : une clé ne s'affiche jamais à l'écran.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Interfaces = require(Shared.data.textes.Interfaces)
local Strings = require(Shared.data.Strings)

local Texte = {}

function Texte.get(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Interfaces.en
		else Interfaces.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

return Texte
