--!nocheck
-- Banc d'essai de la lisibilité des télégraphes (agent « particules »), à lancer en Edit via execute_luau.
-- Trois sols (herbe, sable, neige) ; sur chacun, à gauche l'ancien indicateur (trait rouge uni, fond léger),
-- à droite le nouveau (contour sombre + trait clair sur sol sombre ou rouge saturé sur sol clair, remplissage adapté). Cercles de 9 studs de rayon.
-- Relançable sans doublon. CLEANUP = true pour tout retirer.
local Workspace = game:GetService("Workspace")
local TOP = 2100
local NAME = "_Test_telegraphes"
local old = Workspace:FindFirstChild(NAME)
if old then
	old:Destroy()
end
if CLEANUP then
	return "nettoyé"
end
local folder = Instance.new("Folder")
folder.Name = NAME
folder.Parent = Workspace

local GROUNDS = {
	{ "herbe", Color3.fromRGB(92, 116, 62), Enum.Material.Grass },
	{ "sable", Color3.fromRGB(196, 176, 134), Enum.Material.Sand },
	{ "neige", Color3.fromRGB(240, 244, 250), Enum.Material.Snow },
}
local DANGER = Color3.fromRGB(255, 40, 40)

local function block(color, transparency, size, cf)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material, p.Color, p.Transparency, p.Size, p.CFrame = Enum.Material.Neon, color, transparency, size, cf
	p.Parent = folder
	return p
end
local function disc(color, transparency, radius, center, lift)
	local p = block(color, transparency, Vector3.new(0.05, radius * 2, radius * 2), CFrame.new(center + Vector3.new(0, lift, 0)) * CFrame.Angles(0, 0, math.pi / 2))
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function outline(center, radius, edge, rim)
	local n, width = 36, 0.35
	for i = 1, n do
		local a, b = (i - 1) / n * math.pi * 2, i / n * math.pi * 2
		local pa = center + Vector3.new(math.cos(a), 0, math.sin(a)) * radius
		local pb = center + Vector3.new(math.cos(b), 0, math.sin(b)) * radius
		local mid, len = (pa + pb) / 2, (pb - pa).Magnitude
		if rim then
			block(rim, 0.2, Vector3.new(width * 2.3, 0.08, len + width * 0.5), CFrame.lookAt(mid + Vector3.new(0, 0.17, 0), pb + Vector3.new(0, 0.17, 0)))
		end
		block(edge, 0.05, Vector3.new(width, 0.12, len + width * 0.5), CFrame.lookAt(mid + Vector3.new(0, 0.2, 0), pb + Vector3.new(0, 0.2, 0)))
	end
end

local function lum(c)
	local function ch(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * ch(c.R) + 0.7152 * ch(c.G) + 0.0722 * ch(c.B)
end

for i, g in GROUNDS do
	local z = (i - 2) * 40
	local plate = Instance.new("Part")
	plate.Anchored, plate.Size, plate.Position, plate.Color, plate.Material = true, Vector3.new(60, 1, 38), Vector3.new(0, TOP - 0.5, z), g[2], g[3]
	plate.Parent = folder
	local bright = lum(g[2]) > 0.35
	-- Ancien : trait rouge uni, fond 0.88, remplissage 0.62 (progression à 70 %).
	local cOld = Vector3.new(-14, TOP, z)
	disc(DANGER, 0.88, 9, cOld, 0.08)
	disc(DANGER, 0.62, 9 * 0.7, cOld, 0.14)
	outline(cOld, 9, DANGER, nil)
	-- Nouveau : même progression, remplissage et traits adaptés (VfxRules.telegraphTone).
	local cNew = Vector3.new(14, TOP, z)
	local fill = bright and DANGER:Lerp(Color3.new(0, 0, 0), 0.25) or DANGER
	disc(fill, bright and 0.8 or 0.88, 9, cNew, 0.08)
	disc(fill, bright and 0.5 or 0.62, 9 * 0.7, cNew, 0.14)
	outline(cNew, 9, bright and DANGER:Lerp(Color3.new(0, 0, 0), 0.2) or DANGER:Lerp(Color3.new(1, 1, 1), 0.6), Color3.fromRGB(8, 4, 4))
end
return "ok"
