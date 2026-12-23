--!nocheck
-- corriger_echelle.luau : remet à la taille du bestiaire les gabarits dont la hauteur s'en écarte trop
-- (hauteur du modèle / size du bestiaire hors de [ECHELLE_MIN, ECHELLE_MAX]). Cas connu : gardien_des_falaises,
-- fiche « golem de pierre bleu » de 2,9 studs pour une espèce de 4,9. Mode Edit, execute_luau, rejouable :
-- après la mise à l'échelle l'écart est nul et le script ne fait plus rien. DRY = true : liste seulement.
local DRY = false
local RS = game:GetService("ReplicatedStorage")
local Bestiary = require(RS.Shared.data.Bestiary)
local mv = RS.MonsterVisuals
local ECHELLE_MIN, ECHELLE_MAX = 0.6, 1.6
local lignes = {}
for _, zone in Bestiary.zones do
	for _, liste in { zone.species, zone.bosses } do
		for _, e in liste do
			local m = mv:FindFirstChild(e.id)
			if m and m:IsA("Model") and e.size then
				local h = m:GetExtentsSize().Y
				local ratio = h / e.size
				if ratio < ECHELLE_MIN or ratio > ECHELLE_MAX then
					local facteur = e.size / h
					table.insert(lignes, string.format("%s : %.2f -> %.2f studs (x%.3f)", e.id, h, e.size, facteur))
					if not DRY then
						m:ScaleTo(m:GetScale() * facteur)
					end
				end
			end
		end
	end
end
return (DRY and "SIMULATION" or "APPLIQUÉ") .. " : " .. #lignes .. " gabarit(s)\n" .. table.concat(lignes, "\n")
