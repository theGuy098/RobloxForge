--!strict
-- Applique une pose de monstre (shared/logic/monstres) à un modèle, local à chaque client.
--  * Modèle rigué (Motor6D, PrimaryPart « Racine », contrat à la fin de types.lua) : les
--    articulations reçoivent Motor6D.Transform ; à appeler depuis RunService.PreSimulation.
--  * Sinon (maillages groupés par couleur, sans articulation) : repli global, tout le modèle
--    bouge d'un bloc avec le décalage « Racine », puis « Corps » (à défaut « Bassin »).
-- Dans les deux cas, l'Echelle de la pose écrase ou étire le corps à partir du sol.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage:WaitForChild("Shared").data.monstres.types)

-- axes : les trois axes de la pièce dans le repère du modèle (pour l'échelle).
type Piece = { part: BasePart, rel: CFrame, taille: Vector3, axes: { Vector3 } }
type Articulation = { moteur: Motor6D, repere: CFrame, inverse: CFrame }
type Liaison = {
	joint: JointInstance,
	c0: CFrame,
	c1: CFrame,
	axes0: { Vector3 },
	axes1: { Vector3 },
}

export type Rig = {
	hauteur: number,
	racine: BasePart?, -- nil : modèle d'un bloc
	racineRel: CFrame,
	articulations: { [string]: Articulation },
	liaisons: { Liaison },
	soudees: { Piece }, -- tenues par les joints : seule leur taille change
	libres: { Piece }, -- déplacées une à une
	parts: { BasePart }, -- celles de « libres », pour BulkMoveTo
	echelle: Vector3,
}

local ModelAnimator = {}

local function axesDe(repere: CFrame, part: BasePart): { Vector3 }
	local r = repere:ToObjectSpace(part.CFrame)
	return { r.RightVector, r.UpVector, r.LookVector }
end

-- Échelle le long des axes d'une pièce, pour une échelle donnée dans le repère du modèle.
local function echelleLocale(axes: { Vector3 }, s: Vector3): Vector3
	local x, y, z = axes[1], axes[2], axes[3]
	return Vector3.new((x * x):Dot(s), (y * y):Dot(s), (z * z):Dot(s))
end

-- Boîte des pièces visibles, alignée sur les axes du monde.
local function boite(parts: { BasePart }): (Vector3, Vector3)
	local min = Vector3.one * math.huge
	local max = -min
	for _, part in parts do
		if part.Transparency < 1 then
			local cf, s = part.CFrame, part.Size
			local demi = (
				cf.RightVector:Abs() * s.X
				+ cf.UpVector:Abs() * s.Y
				+ cf.LookVector:Abs() * s.Z
			) / 2
			min = min:Min(cf.Position - demi)
			max = max:Max(cf.Position + demi)
		end
	end
	if min.X > max.X then
		return Vector3.zero, Vector3.one
	end
	return min, max
end

local function piece(repere: CFrame, part: BasePart): Piece
	return {
		part = part,
		rel = repere:ToObjectSpace(part.CFrame),
		taille = part.Size,
		axes = axesDe(repere, part),
	}
end

-- Prépare les joints d'un modèle rigué et renvoie les pièces reliées à « Racine ».
local function relier(
	rig: Rig,
	model: Model,
	repere: CFrame,
	racine: BasePart
): { [BasePart]: true }
	local voisins: { [BasePart]: { { joint: JointInstance, autre: BasePart } } } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			-- Remplacée par un Weld, dont les décalages peuvent suivre l'échelle.
			local a, b = item.Part0, item.Part1
			if a and b then
				local weld = Instance.new("Weld")
				weld.Part0 = a
				weld.Part1 = b
				weld.C0 = a.CFrame:ToObjectSpace(b.CFrame)
				weld.Parent = a
			end
			item:Destroy()
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") then
			local a, b = item.Part0, item.Part1
			if a and b then
				voisins[a] = voisins[a] or {}
				voisins[b] = voisins[b] or {}
				table.insert(voisins[a], { joint = item, autre = b })
				table.insert(voisins[b], { joint = item, autre = a })
			end
		end
	end
	local reliees: { [BasePart]: true } = { [racine] = true }
	local vus: { [JointInstance]: true } = {}
	local file = { racine }
	while #file > 0 do
		local part = table.remove(file) :: BasePart
		local liens: { { joint: JointInstance, autre: BasePart } } = voisins[part] or {}
		for _, lien in liens do
			local joint = lien.joint
			if not vus[joint] then
				vus[joint] = true
				local a, b = joint.Part0 :: BasePart, joint.Part1 :: BasePart
				table.insert(rig.liaisons, {
					joint = joint,
					c0 = joint.C0,
					c1 = joint.C1,
					axes0 = axesDe(repere, a),
					axes1 = axesDe(repere, b),
				})
				if joint:IsA("Motor6D") then
					local repereJoint = repere:ToObjectSpace(a.CFrame * joint.C0).Rotation
					rig.articulations[joint.Name] = {
						moteur = joint,
						repere = repereJoint,
						inverse = repereJoint:Inverse(),
					}
				end
			end
			if not reliees[lien.autre] then
				reliees[lien.autre] = true
				table.insert(file, lien.autre)
			end
		end
	end
	return reliees
end

-- Prend le modèle dans sa pose de repos, debout, l'avant vers -Z.
function ModelAnimator.new(model: Model): Rig
	local parts: { BasePart } = {}
	local moteurs = false
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.Massless = true
		elseif item:IsA("Motor6D") then
			moteurs = true
		elseif item:IsA("AnimationController") or item:IsA("Humanoid") then
			item:Destroy() -- son Animator remettrait les Transform à zéro
		end
	end

	local min, max = boite(parts)
	local racine = if moteurs then model.PrimaryPart else nil
	local repere = if racine
		then CFrame.new(racine.Position.X, min.Y, racine.Position.Z) * racine.CFrame.Rotation
		else CFrame.new((min.X + max.X) / 2, min.Y, (min.Z + max.Z) / 2)

	local rig: Rig = {
		hauteur = math.max(0.2, max.Y - min.Y),
		racine = racine,
		racineRel = if racine then repere:ToObjectSpace(racine.CFrame) else CFrame.identity,
		articulations = {},
		liaisons = {},
		soudees = {},
		libres = {},
		parts = {},
		echelle = Vector3.one,
	}

	local reliees: { [BasePart]: true } = {}
	if racine then
		reliees = relier(rig, model, repere, racine)
	else
		for _, item in model:GetDescendants() do
			if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
				item:Destroy()
			end
		end
	end

	for _, part in parts do
		if reliees[part] then
			part.Anchored = part == racine
			table.insert(rig.soudees, piece(repere, part))
		else
			part.Anchored = true
			table.insert(rig.libres, piece(repere, part))
			table.insert(rig.parts, part)
		end
	end
	return rig
end

local function redimensionner(rig: Rig, s: Vector3)
	rig.echelle = s
	for _, liste in { rig.soudees, rig.libres } do
		for _, item in liste do
			item.part.Size = item.taille * echelleLocale(item.axes, s)
		end
	end
	for _, lien in rig.liaisons do
		local c0, c1 = lien.c0, lien.c1
		lien.joint.C0 = CFrame.new(c0.Position * echelleLocale(lien.axes0, s)) * c0.Rotation
		lien.joint.C1 = CFrame.new(c1.Position * echelleLocale(lien.axes1, s)) * c1.Rotation
	end
end

local function versCFrame(t: Types.Transform, hauteur: number): CFrame
	return CFrame.new((t.x or 0) * hauteur, (t.y or 0) * hauteur, (t.z or 0) * hauteur)
		* CFrame.fromOrientation(t.rx or 0, t.ry or 0, t.rz or 0)
end

local function identiques(a: Types.Transform, b: Types.Transform): boolean
	return a.x == b.x
		and a.y == b.y
		and a.z == b.z
		and a.rx == b.rx
		and a.ry == b.ry
		and a.rz == b.rz
end

-- sol : point au sol sous le monstre, orienté comme lui.
function ModelAnimator.apply(rig: Rig, sol: CFrame, pose: Types.Pose, echelle: Types.Echelle?)
	local s = if echelle then Vector3.new(echelle.x, echelle.y, echelle.z) else Vector3.one
	if (s - rig.echelle).Magnitude > 0.002 then
		redimensionner(rig, s)
	end
	local racine = rig.racine
	local base = sol
	if racine == nil then
		-- Modèle d'un bloc : tout le corps suit le décalage de la racine, puis celui du corps
		-- (ou, à défaut, du bassin : c'est lui qui rebondit à la marche d'un quadrupède).
		local general = pose.Racine
		local suite = pose.Corps or pose.Bassin
		if general then
			base = base * versCFrame(general, rig.hauteur)
		end
		if suite then
			base = base * versCFrame(suite, rig.hauteur)
		end
	else
		local corps: Types.Transform? = pose.Racine
		if corps and pose.Corps and rig.articulations.Corps and identiques(corps, pose.Corps) then
			corps = nil -- même décalage écrit deux fois : « Corps » suffit
		end
		base = if corps then sol * versCFrame(corps, rig.hauteur) else sol
	end

	if racine then
		racine.CFrame = base * rig.racineRel
		for nom, art in rig.articulations do
			local t = pose[nom]
			art.moteur.Transform = if t
				then art.inverse * versCFrame(t, rig.hauteur) * art.repere
				else CFrame.identity
		end
	end
	if #rig.libres > 0 then
		local cibles = table.create(#rig.libres, CFrame.identity)
		for i, item in rig.libres do
			cibles[i] = base * CFrame.new(item.rel.Position * s) * item.rel.Rotation
		end
		Workspace:BulkMoveTo(rig.parts, cibles, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return ModelAnimator
