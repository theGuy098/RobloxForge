--!nocheck
-- diagnostic_camps.luau : que voit un joueur près des camps ? (lecture seule, mode Edit, à coller dans execute_luau)
-- 1) camps présents dans Workspace.World.Camps (position, espèce, niveau, nombre) ;
-- 2) pour chaque espèce de camp : gabarit présent dans ReplicatedStorage.MonsterVisuals ? articulé ? maillages réels ?
--    Le chemin d'affichage est client : MonsterVisuals clone ce gabarit ; le drapeau serveur `monsterModels`
--    (MonsterModelService, chargement d'assets en ligne) n'y intervient pas.
local out = {}
local World = workspace:FindFirstChild("World")
local camps = World and World:FindFirstChild("Camps")
table.insert(
	out,
	"World="
		.. tostring(World ~= nil)
		.. " Camps="
		.. tostring(camps ~= nil)
		.. " Greybox="
		.. tostring(workspace:FindFirstChild("Greybox") ~= nil)
)
local CAMP_VFX =
	{ monster_gelatin = "gelatin", monster_crab = "crabe_de_roche", monster_wolf = "loup_gris" }
if camps then
	for _, c in camps:GetChildren() do
		local p = c.Position
		table.insert(
			out,
			string.format(
				"camp %s pos=(%.0f,%.0f,%.0f) niv=%s n=%s r=%s espece=%s",
				c.Name,
				p.X,
				p.Y,
				p.Z,
				tostring(c:GetAttribute("Level")),
				tostring(c:GetAttribute("Count")),
				tostring(c:GetAttribute("Radius")),
				tostring(CAMP_VFX[c.Name])
			)
		)
	end
end
local mv = game:GetService("ReplicatedStorage"):FindFirstChild("MonsterVisuals")
for _, id in { "gelatin", "crabe_de_roche", "loup_gris" } do
	local m = mv and mv:FindFirstChild(id)
	if not m then
		table.insert(out, id .. " : GABARIT ABSENT")
	else
		local mesh, parts, motors, tris = 0, 0, 0, 0
		local ids = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
			if d:IsA("MeshPart") then
				mesh += 1
				ids[d.MeshId] = true
			end
			if d:IsA("Motor6D") then
				motors += 1
			end
		end
		local n = 0
		for _ in ids do
			n += 1
		end
		local s = m:GetExtentsSize()
		table.insert(
			out,
			string.format(
				"%s : %s pieces=%d meshparts=%d moteurs=%d meshIdsDistincts=%d taille=%.1fx%.1fx%.1f",
				id,
				m.ClassName,
				parts,
				mesh,
				motors,
				n,
				s.X,
				s.Y,
				s.Z
			)
		)
	end
end
return table.concat(out, "\n")
