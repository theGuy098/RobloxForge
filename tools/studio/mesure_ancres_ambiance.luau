--!nocheck
-- Lecture seule (Edit) : mesure les ancres de AmbientParticlesData.places (sol de la forge d'Anse, fontaine,
-- cheminées de Workspace.World.DecorCarte, bord de l'eau des deux ports). Ne crée ni ne modifie rien.
local W = game:GetService("Workspace")
local out = {}
local function log(s) table.insert(out, s) end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function ground(x, z)
	local hit = W:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), params)
	if hit then return hit.Position.Y, hit.Material.Name, hit.Instance.Name end
	return nil
end

for _, p in { { "forge", -22, 268 }, { "fontaine", 2, 286 } } do
	local y, m, n = ground(p[2], p[3])
	log(string.format("%s (%d,%d) sol y=%s mat=%s inst=%s", p[1], p[2], p[3], tostring(y), tostring(m), tostring(n)))
end

local deco = W:FindFirstChild("World") and W.World:FindFirstChild("DecorCarte")
log("DecorCarte " .. tostring(deco ~= nil))
if deco then
	local n = 0
	for _, inst in deco:GetDescendants() do
		local name = inst.Name:lower()
		if (inst:IsA("Model") or inst:IsA("BasePart")) and (name:find("chem") or name:find("forge") or name:find("enclume") or name:find("fontaine")) then
			n += 1
			if n <= 40 then
				local cf, size
				if inst:IsA("Model") then cf, size = inst:GetBoundingBox() else cf, size = inst.CFrame, inst.Size end
				log(string.format("  %s [%s] centre=(%.1f,%.1f,%.1f) taille=(%.1f,%.1f,%.1f)", inst:GetFullName():gsub("^Workspace%.World%.DecorCarte%.", ""), inst.ClassName, cf.X, cf.Y, cf.Z, size.X, size.Y, size.Z))
			end
		end
	end
	log("  total trouvés " .. n)
	-- Cheminées sur les toits : pièces dont le nom contient « chem » compté ci-dessus ; liste des noms de modèles de bâtiments.
	local names = {}
	for _, c in deco:GetChildren() do names[c.Name] = (names[c.Name] or 0) + 1 end
	local list = {}
	for k, v in names do table.insert(list, k .. "x" .. v) end
	table.sort(list)
	log("  enfants: " .. table.concat(list, ", "))
end

-- Bord de l'eau : points d'eau voisins d'un point sec, relevés sur une grille de 10 studs.
local function shore(label, cx, cz, r)
	local found = {}
	local wet = {}
	local step = 10
	for x = cx - r, cx + r, step do
		for z = cz - r, cz + r, step do
			local y, m = ground(x, z)
			wet[x .. "," .. z] = { y = y, water = (m == "Water") }
		end
	end
	for x = cx - r, cx + r, step do
		for z = cz - r, cz + r, step do
			local c = wet[x .. "," .. z]
			if c and c.water then
				for _, d in { { step, 0 }, { -step, 0 }, { 0, step }, { 0, -step } } do
					local n = wet[(x + d[1]) .. "," .. (z + d[2])]
					if n and not n.water then
						table.insert(found, { x = x, z = z, y = c.y, dry = n.y, d = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) })
						break
					end
				end
			end
		end
	end
	table.sort(found, function(a, b) return a.d < b.d end)
	log(label .. ": " .. #found .. " points de rive ; les plus proches du centre :")
	for i = 1, math.min(8, #found) do
		local f = found[i]
		log(string.format("  (%d, y=%.1f, %d) rive sèche y=%.1f à %.0f du centre", f.x, f.y, f.z, f.dry, f.d))
	end
end
shore("anse_aux_mouettes", 0, 250, 130)
shore("port_de_mareval", -620, 650, 150)
return table.concat(out, "\n")
