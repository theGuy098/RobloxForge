-- CORRECTION DES PROPRIÉTÉS DE RENDU ET DE COLLISION de Workspace.World. Rejouable : une pièce déjà corrigée n'est
-- plus comptée. Chaque pièce modifiée porte l'attribut TechAvant (masque des booléens qui étaient vrais) et, si
-- besoin, TechAvantColl / TechAvantRend (valeurs d'énumération d'origine) : tools/studio/audit_annuler.luau
-- restaure tout. À lancer en Edit avec execute_luau. APPLY = false : simple décompte, rien n'est écrit.
-- Ne change ni la géométrie, ni les couleurs, ni les matériaux, ni la position d'une pièce.
--
-- Règles (une pièce de PNJ ou de Humanoid n'est jamais touchée) :
--  OMBRE   CastShadow -> faux : pièce dont le plus grand côté < SMALL (ombre illisible), lame fine (plus petit
--          côté < THIN, plus grand < THIN_MAX : meneaux, liteaux, poteaux), verre ou Transparency >= 0,3 (la vitre ne
--          doit pas faire d'ombre pleine), MeshPart d'un buisson (Buisson_*, BuissonC_*).
--  TOUCHE  CanTouch -> faux sur toute pièce ancrée (aucun Touched dans src ; SpawnLocation exclu).
--  COLLIS  CanCollide -> faux : pièce dont le plus grand côté < SMALL, foliage/accent d'arbre.
--  REQUET  CanQuery -> faux : mêmes pièces que COLLIS, déjà sans collision.
--  FIDEL   CollisionFidelity PreciseConvexDecomposition -> Hull ; RenderFidelity Precise -> Automatic
--          (le moteur choisit alors le niveau de détail selon la distance ; plein détail de près).

local APPLY = false

local SMALL = 1.2 -- studs
-- Cycle 3 : 0,35/4 -> 1,0/10. Poteaux, liteaux et chevrons de moins d'1 stud de section (ombre en simple trait de loin)
-- ramènent les trois villes sous 200 ombres (Anse 130, Mareval 157, Brèchemoulin 192, pire des 8 directions, simulé).
local THIN = 1.0 -- studs
local THIN_MAX = 10 -- studs
local GLASS_TRANSPARENCY = 0.3
local BATCH = 200 -- pièces par pause
local FOLIAGE = { Foliage_A = true, Foliage_B = true, Accent = true, Moss = true }

local BIT_SHADOW, BIT_TOUCH, BIT_COLLIDE, BIT_QUERY = 1, 2, 4, 8

local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end

local function inCharacter(part: BasePart): boolean
	local model = part:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function isBush(part: BasePart): boolean
	if not part:IsA("MeshPart") then
		return false
	end
	local model = part:FindFirstAncestorOfClass("Model")
	return model ~= nil and (model.Name:find("^Buisson") ~= nil)
end

local count = { shadow = 0, touch = 0, collide = 0, query = 0, collFid = 0, rendFid = 0, parts = 0 }
local seen = 0
for _, d in World:GetDescendants() do
	if d:IsA("BasePart") and not inCharacter(d) then
		local part = d :: BasePart
		local size = part.Size
		local maxDim = math.max(size.X, size.Y, size.Z)
		local minDim = math.min(size.X, size.Y, size.Z)
		local foliage = FOLIAGE[(part.Name:gsub("%d+$", ""))] == true
		local mask = 0
		local changed = false

		local noShadow = maxDim < SMALL
			or (minDim < THIN and maxDim < THIN_MAX)
			or part.Material == Enum.Material.Glass
			or (part.Transparency >= GLASS_TRANSPARENCY and part.Transparency < 1)
			or isBush(part)
		if part.CastShadow and noShadow then
			mask = bit32.bor(mask, BIT_SHADOW)
			count.shadow += 1
			changed = true
		end
		if part.CanTouch and part.Anchored and not part:IsA("SpawnLocation") then
			mask = bit32.bor(mask, BIT_TOUCH)
			count.touch += 1
			changed = true
		end
		local noCollide = maxDim < SMALL or foliage
		if part.CanCollide and noCollide then
			mask = bit32.bor(mask, BIT_COLLIDE)
			count.collide += 1
			changed = true
		end
		if part.CanQuery and noCollide then
			mask = bit32.bor(mask, BIT_QUERY)
			count.query += 1
			changed = true
		end
		local collFid, rendFid = nil, nil
		if part:IsA("MeshPart") then
			local mesh = part :: MeshPart
			if mesh.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition then
				collFid = mesh.CollisionFidelity.Value
				count.collFid += 1
				changed = true
			end
			if mesh.RenderFidelity == Enum.RenderFidelity.Precise then
				rendFid = mesh.RenderFidelity.Value
				count.rendFid += 1
				changed = true
			end
		end

		if changed then
			count.parts += 1
			if APPLY then
				-- On ne réécrit pas TechAvant si la pièce a déjà été corrigée : l'état d'origine reste celui du premier passage.
				if part:GetAttribute("TechAvant") == nil then
					part:SetAttribute("TechAvant", mask)
				else
					part:SetAttribute(
						"TechAvant",
						bit32.bor(part:GetAttribute("TechAvant") :: number, mask)
					)
				end
				if bit32.band(mask, BIT_SHADOW) ~= 0 then
					part.CastShadow = false
				end
				if bit32.band(mask, BIT_TOUCH) ~= 0 then
					part.CanTouch = false
				end
				if bit32.band(mask, BIT_COLLIDE) ~= 0 then
					part.CanCollide = false
				end
				if bit32.band(mask, BIT_QUERY) ~= 0 then
					part.CanQuery = false
				end
				if collFid ~= nil then
					if part:GetAttribute("TechAvantColl") == nil then
						part:SetAttribute("TechAvantColl", collFid)
					end
					(part :: MeshPart).CollisionFidelity = Enum.CollisionFidelity.Hull
				end
				if rendFid ~= nil then
					if part:GetAttribute("TechAvantRend") == nil then
						part:SetAttribute("TechAvantRend", rendFid)
					end
					(part :: MeshPart).RenderFidelity = Enum.RenderFidelity.Automatic
				end
			end
		end
		seen += 1
		if APPLY and seen % BATCH == 0 then
			task.wait()
		end
	end
end

return string.format(
	"%s : %d pièces concernées | CastShadow %d | CanTouch %d | CanCollide %d | CanQuery %d | CollisionFidelity %d | RenderFidelity %d",
	if APPLY then "APPLIQUÉ" else "SIMULATION",
	count.parts,
	count.shadow,
	count.touch,
	count.collide,
	count.query,
	count.collFid,
	count.rendFid
)
