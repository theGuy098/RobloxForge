--!strict
-- Objets tenus pendant un geste d'ouverture : rouleau de parchemin, sac de cuir, carnet. Quelques pièces par
-- objet, sans collision ni ombre, posées entre les mains à chaque image : le parchemin s'étire vraiment entre
-- les deux baguettes. Local à chaque client ; détruit quand le personnage range l'objet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiPalette = require(ReplicatedStorage:WaitForChild("Shared").logic.UiPalette)

local GestureProps = {}

export type Prop = {
	-- Repose l'objet entre les mains. `open` : 0 fermé, 1 ouvert.
	update: (left: CFrame, right: CFrame, body: CFrame, open: number) -> (),
	center: () -> Vector3,
	destroy: () -> (),
}

local LEATHER = Color3.fromRGB(96, 64, 40)
local LEATHER_DARK = Color3.fromRGB(70, 46, 30)
local WOOD = Color3.fromRGB(92, 66, 44)
local BRASS = Color3.fromRGB(UiPalette.filet[1], UiPalette.filet[2], UiPalette.filet[3])
local PAPER = Color3.fromRGB(UiPalette.paper[1], UiPalette.paper[2], UiPalette.paper[3])

local FORWARD = 0.35 -- studs : l'objet passe devant les paumes

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local object = Instance.new("Part")
	object.Name = name
	object.Anchored = true
	object.CanCollide = false
	object.CanQuery = false
	object.CanTouch = false
	object.CastShadow = false
	object.Massless = true
	object.Shape = shape or Enum.PartType.Block
	object.Size = size
	object.Color = color
	object.Material = material
	object.Parent = parent
	return object
end

-- Repère de l'objet : au milieu des deux mains, tourné comme le buste et penché vers les yeux.
local function frameOf(left: CFrame, right: CFrame, body: CFrame, tilt: number): CFrame
	local middle = left.Position:Lerp(right.Position, 0.5)
	return CFrame.new(middle)
		* body.Rotation
		* CFrame.Angles(math.rad(tilt), 0, 0)
		* CFrame.new(0, 0, -FORWARD)
end

-- Cylindre dressé : l'axe d'une pièce Cylinder est X.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function scroll(folder: Folder): Prop
	local HEIGHT, RADIUS = 1.5, 0.17
	local rods: { Part } = {}
	local knobs: { Part } = {}
	for _ = 1, 2 do
		table.insert(
			rods,
			part(
				folder,
				"Baguette",
				Vector3.new(HEIGHT + 0.3, RADIUS, RADIUS),
				WOOD,
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
		)
		for _ = 1, 2 do
			table.insert(
				knobs,
				part(
					folder,
					"Pommeau",
					Vector3.one * 0.24,
					BRASS,
					Enum.Material.Metal,
					Enum.PartType.Ball
				)
			)
		end
	end
	-- Le papier encore enroulé autour de chaque baguette, puis la feuille tendue.
	local rolls: { Part } = {}
	for _ = 1, 2 do
		table.insert(
			rolls,
			part(
				folder,
				"Enroule",
				Vector3.new(HEIGHT, 0.32, 0.32),
				PAPER,
				Enum.Material.Fabric,
				Enum.PartType.Cylinder
			)
		)
	end
	local sheet =
		part(folder, "Parchemin", Vector3.new(0.1, HEIGHT, 0.03), PAPER, Enum.Material.Fabric)
	return {
		update = function(left: CFrame, right: CFrame, body: CFrame, open: number)
			local at = frameOf(left, right, body, -24)
			local width = math.max(0.3, (left.Position - right.Position).Magnitude)
			local roll = 0.4 - 0.16 * open
			for index = 1, 2 do
				local side = if index == 1 then -1 else 1
				local place = at * CFrame.new(side * width / 2, 0, 0)
				rods[index].CFrame = place * UPRIGHT
				rolls[index].Size = Vector3.new(HEIGHT, roll, roll)
				rolls[index].CFrame = place * UPRIGHT
				for tip = 0, 1 do
					knobs[index * 2 - 1 + tip].CFrame = place
						* CFrame.new(0, (if tip == 0 then 1 else -1) * (HEIGHT / 2 + 0.2), 0)
				end
			end
			sheet.Size = Vector3.new(width, HEIGHT, 0.03)
			sheet.CFrame = at
		end,
		center = function(): Vector3
			return sheet.Position
		end,
		destroy = function()
			folder:Destroy()
		end,
	}
end

local function bag(folder: Folder): Prop
	local leather = Enum.Material.Leather
	-- Corps pansu : deux blocs de tailles différentes et un fond arrondi ; le bord est roulé.
	local belly = part(folder, "Ventre", Vector3.new(1.3, 0.85, 0.62), LEATHER, leather)
	local base =
		part(folder, "Fond", Vector3.new(1.2, 0.62, 0.62), LEATHER, leather, Enum.PartType.Cylinder)
	local rim = part(
		folder,
		"Bord",
		Vector3.new(1.36, 0.2, 0.2),
		LEATHER_DARK,
		leather,
		Enum.PartType.Cylinder
	)
	local pocket = part(folder, "Poche", Vector3.new(0.7, 0.42, 0.14), LEATHER_DARK, leather)
	local flap = part(folder, "Rabat", Vector3.new(1.34, 0.6, 0.07), LEATHER_DARK, leather)
	local strap = part(folder, "Sangle", Vector3.new(0.2, 0.64, 0.09), LEATHER, leather)
	local buckle = part(folder, "Boucle", Vector3.new(0.26, 0.18, 0.06), BRASS, Enum.Material.Metal)
	return {
		update = function(left: CFrame, right: CFrame, body: CFrame, open: number)
			local at = frameOf(left, right, body, -12) * CFrame.new(0, -0.25, 0)
			belly.CFrame = at
			base.CFrame = at * CFrame.new(0, -0.4, 0)
			rim.CFrame = at * CFrame.new(0, 0.42, 0.22)
			pocket.CFrame = at * CFrame.new(0, -0.18, 0.34)
			-- Le rabat tourne autour du bord arrière : fermé devant, ouvert dressé derrière.
			local hinge = at
				* CFrame.new(0, 0.46, -0.28)
				* CFrame.Angles(math.rad(80 - 150 * open), 0, 0)
			flap.CFrame = hinge * CFrame.new(0, 0.3, 0)
			strap.CFrame = hinge * CFrame.new(0, 0.42, 0.04)
			buckle.CFrame = hinge * CFrame.new(0, 0.62, 0.06)
		end,
		center = function(): Vector3
			return rim.Position
		end,
		destroy = function()
			folder:Destroy()
		end,
	}
end

local function notebook(folder: Folder): Prop
	local paper, leather = Enum.Material.Fabric, Enum.Material.Leather
	local covers = {
		part(folder, "Couverture", Vector3.new(0.72, 1, 0.05), LEATHER_DARK, leather),
		part(folder, "Couverture", Vector3.new(0.72, 1, 0.05), LEATHER_DARK, leather),
	}
	local pages = {
		part(folder, "Pages", Vector3.new(0.66, 0.92, 0.07), PAPER, paper),
		part(folder, "Pages", Vector3.new(0.66, 0.92, 0.07), PAPER, paper),
	}
	local spine =
		part(folder, "Dos", Vector3.new(1, 0.12, 0.12), LEATHER, leather, Enum.PartType.Cylinder)
	local ribbon = part(folder, "Signet", Vector3.new(0.07, 1.25, 0.02), BRASS, paper)
	return {
		update = function(left: CFrame, _right: CFrame, body: CFrame, open: number)
			-- Tenu dans la main gauche : la droite cherche la page.
			local at = CFrame.new(left.Position)
				* body.Rotation
				* CFrame.new(0.35, 0.25, -FORWARD)
				* CFrame.Angles(math.rad(-38), 0, 0)
			spine.CFrame = at * UPRIGHT
			ribbon.CFrame = at * CFrame.new(0.05, -0.1, 0.09)
			for index = 1, 2 do
				local side = if index == 1 then -1 else 1
				-- Fermé : les deux plats se touchent ; ouvert : à plat, légèrement en V.
				local angle = math.rad(88 - 76 * open) * side
				local hinge = at * CFrame.Angles(0, -angle, 0)
				covers[index].CFrame = hinge * CFrame.new(side * 0.37, 0, 0)
				pages[index].CFrame = hinge * CFrame.new(side * 0.35, 0, 0.055)
			end
		end,
		center = function(): Vector3
			return spine.Position
		end,
		destroy = function()
			folder:Destroy()
		end,
	}
end

local BUILDERS: { [string]: (folder: Folder) -> Prop } = {
	scroll = scroll,
	bag = bag,
	notebook = notebook,
}

function GestureProps.create(name: string, parent: Instance): Prop?
	local build = BUILDERS[name]
	if build == nil then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "ObjetGeste"
	folder.Parent = parent
	return build(folder)
end

return GestureProps
