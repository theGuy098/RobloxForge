--!strict
-- Textes des petits travaux du Val d'Aube (drapeau `travauxVal`), tirés de data/histoire/TravauxVal.

local Travaux = (require :: any)(
	if game ~= nil then script.Parent.Parent.histoire.TravauxVal else "../histoire/TravauxVal"
)

return Travaux.textes()
