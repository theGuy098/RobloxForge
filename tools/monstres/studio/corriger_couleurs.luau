--!nocheck
-- corriger_couleurs.luau : corrige les couleurs fautives des gabarits statiques de ReplicatedStorage.MonsterVisuals.
-- Mode Edit, à coller dans execute_luau. Rejouable : les couleurs sont recalculées depuis les données, pas
-- depuis l'état courant (relancer ne change plus rien). DRY = true : liste seulement.
--  1) créatures de pierre et loup_gris : palette de data/monstres/correctifs_couleurs.lua ;
--  2) teintes néon du bestiaire (saturation > 0,8 et valeur > 0,9) : le rôle « corps » est ramené à une
--     saturation de 0,6 au plus, même teinte. Les tons de braise (teinte < 45 degrés) en zone de cendres restent.
-- Les gabarits articulés ne sont recolorés que s'ils sont nommés dans correctifs_couleurs (loup_gris) ; jamais les fiches
-- d'origine, jamais par la règle néon.
local DRY = false
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Bestiary = require(Shared.data.Bestiary)
local okCorrectifs, Donnees = pcall(function()
	return require(Shared.data.monstres.correctifs_couleurs)
end)
if not okCorrectifs then
	error("correctifs_couleurs absent de Studio : faire synchroniser src/shared/data/monstres (Rojo) d'abord")
end
local Correctifs, Matieres = Donnees.couleurs, Donnees.matieres
local mv = RS.MonsterVisuals

local SAT_NEON, VAL_NEON, SAT_MAX = 0.8, 0.9, 0.6
local FEU_TEINTE_MAX = 45 -- degrés
local ROLES = { "corps", "second", "detail" }

local function estRigge(m)
	return m:FindFirstChildWhichIsA("Motor6D", true) ~= nil
end

-- Rôle d'une pièce : dernier mot de son nom (Monstre_<id>_<rôle> ou Monstre_<fiche>__<Articulation>__<rôle>).
local function appliquer(m, role, rgb)
	local n = 0
	local matiere = Matieres[m.Name]
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") and string.match(d.Name, "([^_]+)$") == role then
			local cible = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
			local mat = if matiere then Enum.Material[matiere] else d.Material
			if d.Color ~= cible or d.Material ~= mat then
				n += 1
				if not DRY then
					d.Color = cible
					d.Material = mat
				end
			end
		end
	end
	return n
end

local lignes, change = {}, 0
for id, palette in Correctifs do
	local m = mv:FindFirstChild(id)
	if m then
		for role, rgb in palette do
			change += appliquer(m, role, rgb)
		end
		table.insert(lignes, "pierre " .. id)
	else
		table.insert(lignes, "IGNORE " .. id .. " (absent)")
	end
end

for _, zone in Bestiary.zones do
	for _, liste in { zone.species, zone.bosses } do
		for _, e in liste do
			local m = mv:FindFirstChild(e.id)
			if m and not estRigge(m) and Correctifs[e.id] == nil then
				local c = e.colors[1]
				local h, s, v = Color3.fromRGB(c[1], c[2], c[3]):ToHSV()
				local feu = zone.region == "cendres_vives" and h * 360 < FEU_TEINTE_MAX
				if s > SAT_NEON and v > VAL_NEON and not feu then
					local r = Color3.fromHSV(h, SAT_MAX, v):ToHex()
					local col = Color3.fromHex(r)
					local rgb = { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) }
					change += appliquer(m, "corps", rgb)
					table.insert(lignes, string.format("neon %s (%d,%d,%d) -> (%d,%d,%d)", e.id, c[1], c[2], c[3], rgb[1], rgb[2], rgb[3]))
				end
			end
		end
	end
end
return string.format("%s : %d pièces recolorées\n%s", DRY and "SIMULATION" or "APPLIQUÉ", change, table.concat(lignes, "\n"))
