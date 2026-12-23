-- Appelé par verifier_assemblage.py : exécute l'assembleur hors de Studio sur un faux import des kits.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")

local CFrame, Vector3, Instance = roblox.CFrame, roblox.Vector3, roblox.Instance
local jeu = Instance.new("DataModel")
local espace = jeu:GetService("Workspace")
local stockage = jeu:GetService("ServerStorage")

-- Import volontairement déplacé, tourné et à la mauvaise échelle.
local faux, echelle = CFrame.new(123, 45, -67) * CFrame.Angles(0, math.rad(180), 0), 3.5714
for _, n in serde.decode("json", fs.readFile(process.args[2])) do
	local a, b = Vector3.new(n[2][1], n[2][2], n[2][3]), Vector3.new(n[3][1], n[3][2], n[3][3])
	local p = Instance.new("MeshPart")
	p.Name = n[1]
	p.Size = (b - a) * echelle
	p.CFrame = faux * CFrame.new((a + b) / 2 * echelle)
	p.Parent = stockage
end

local plan = roblox.deserializeModel(fs.readFile(process.args[1]))[1]
plan.Parent = stockage

local function charger(module)
	local env = setmetatable({
		script = module,
		game = jeu,
		workspace = espace,
		task = task,
		CFrame = CFrame,
		Vector3 = Vector3,
		Instance = Instance,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
	}, { __index = getfenv and getfenv() or _G })
	env.require = charger
	return luau.load(module.Source, { debugName = module.Name, environment = env })()
end

charger(plan:FindFirstChild("Assembleur")).construire({})

local sortie = {}
for _, p in espace:GetDescendants() do
	if p.ClassName == "MeshPart" then
		local x0, y0, z0, x1, y1, z1 = 1 / 0, 1 / 0, 1 / 0, -1 / 0, -1 / 0, -1 / 0
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				for k = -1, 1, 2 do
					local c = p.CFrame
						* Vector3.new(p.Size.X * i / 2, p.Size.Y * j / 2, p.Size.Z * k / 2)
					x0, y0, z0 = math.min(x0, c.X), math.min(y0, c.Y), math.min(z0, c.Z)
					x1, y1, z1 = math.max(x1, c.X), math.max(y1, c.Y), math.max(z1, c.Z)
				end
			end
		end
		table.insert(
			sortie,
			string.format("%s %.3f %.3f %.3f %.3f %.3f %.3f", p.Name, x0, y0, z0, x1, y1, z1)
		)
	end
end
fs.writeFile(process.args[3], table.concat(sortie, "\n"))
