-- ANNULE tools/studio/audit_corriger.luau : rend à chaque pièce marquée (attribut TechAvant) les valeurs d'origine
-- de CastShadow, CanTouch, CanCollide, CanQuery, CollisionFidelity et RenderFidelity, puis retire les attributs.
-- À lancer en Edit avec execute_luau. Rejouable : sans attribut, il ne fait rien.

local BIT_SHADOW, BIT_TOUCH, BIT_COLLIDE, BIT_QUERY = 1, 2, 4, 8
local BATCH = 200 -- pièces par pause

local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end

local restored, seen = 0, 0
for _, d in World:GetDescendants() do
	if d:IsA("BasePart") then
		local part = d :: BasePart
		local mask = part:GetAttribute("TechAvant")
		if type(mask) == "number" then
			if bit32.band(mask, BIT_SHADOW) ~= 0 then
				part.CastShadow = true
			end
			if bit32.band(mask, BIT_TOUCH) ~= 0 then
				part.CanTouch = true
			end
			if bit32.band(mask, BIT_COLLIDE) ~= 0 then
				part.CanCollide = true
			end
			if bit32.band(mask, BIT_QUERY) ~= 0 then
				part.CanQuery = true
			end
			part:SetAttribute("TechAvant", nil)
			restored += 1
		end
		local coll = part:GetAttribute("TechAvantColl")
		if type(coll) == "number" and part:IsA("MeshPart") then
			(part :: MeshPart).CollisionFidelity = (Enum.CollisionFidelity :: any):FromValue(coll)
			part:SetAttribute("TechAvantColl", nil)
		end
		local rend = part:GetAttribute("TechAvantRend")
		if type(rend) == "number" and part:IsA("MeshPart") then
			(part :: MeshPart).RenderFidelity = (Enum.RenderFidelity :: any):FromValue(rend)
			part:SetAttribute("TechAvantRend", nil)
		end
		seen += 1
		if seen % BATCH == 0 then
			task.wait()
		end
	end
end
return string.format("Restauré : %d pièces", restored)
