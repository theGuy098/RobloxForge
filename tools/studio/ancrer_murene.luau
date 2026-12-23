--!nocheck
-- Marque les articulations S6 (le bassin de pierre) et S7 de la murène comme « Ancre » : ModelAnimator les garde à leur
-- place de repos quoi que fassent leurs ancêtres (Tete, S1 à S5) ; seul le haut du corps bouge. À rejouer après une réinstallation
-- du gabarit (tools/studio/installer_monstres_v2.luau). Usage (Studio, Edit, avec le verrou) : require(module)({}) ;
-- { RETIRER = true } enlève la marque.
return function(opt)
	local m = game:GetService("ReplicatedStorage")
		:WaitForChild("MonsterVisuals")
		:FindFirstChild("murene_des_bassins")
	if not m then
		return "gabarit absent"
	end
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 and (d.Part1.Name == "S6" or d.Part1.Name == "S7") then
			d:SetAttribute("Ancre", if opt and opt.RETIRER then nil else true)
			n += 1
		end
	end
	return n .. " articulation(s) modifiée(s)"
end
