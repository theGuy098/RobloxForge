--!strict
-- Assemble un bâtiment géant dans Studio à partir des kits importés (3D Importer) et des plans par secteur.
-- Utilisation, dans la barre de commande : voir docs/batiments/RECONSTRUCTION.md
--   require(game.ServerStorage.Plan_bibliotheque.Assembleur).construire({ position = Vector3.new(0, 0, 0) })
-- Options : position (centre du bâtiment, au niveau du sol), rotation (degrés), secteurs ({"A1", "B2"} ; tous par
-- défaut), kits (où chercher les imports ; workspace et ServerStorage par défaut), creuser (vide le terrain sous le
-- bâtiment ; false par défaut), lumieres (true par défaut).

local Assembleur = {}

export type Options = {
	position: Vector3?,
	rotation: number?,
	secteurs: { string }?,
	kits: { Instance }?,
	creuser: boolean?,
	lumieres: boolean?,
}

local PAUSE = 400 -- objets créés entre deux pauses, pour ne pas figer Studio

local function nombres(texte: string): { number }
	local r = {}
	for _, v in string.split(texte, ",") do
		table.insert(r, tonumber(v) :: number)
	end
	return r
end

local function lignes(texte: string): { { number } }
	local r = {}
	if texte ~= "" then
		for _, l in string.split(texte, ";") do
			table.insert(r, nombres(l))
		end
	end
	return r
end

local function indexer(racines: { Instance }): { [string]: BasePart }
	local index = {}
	for _, racine in racines do
		for _, d in racine:GetDescendants() do
			if
				d:IsA("BasePart")
				and (string.find(d.Name, "__", 1, true) or string.sub(d.Name, 1, 7) == "REPERE_")
			then
				index[d.Name] = d
			end
		end
	end
	return index
end

-- Les trois cubes repères donnent l'échelle et l'orientation choisies à l'import : le résultat n'en dépend pas.
local function calibrer(
	index: { [string]: BasePart },
	fichier: string,
	ecart: number
): (CFrame, number)
	local o = index["REPERE_" .. fichier .. "_O"]
	local x = index["REPERE_" .. fichier .. "_X"]
	local y = index["REPERE_" .. fichier .. "_Y"]
	assert(o and x and y, "Kit non importé ou cubes REPERE supprimés : kit_" .. fichier .. ".glb")
	local vx = x.CFrame.Position - o.CFrame.Position
	local vz = -(y.CFrame.Position - o.CFrame.Position) -- Y de Blender = -Z de Roblox
	return CFrame.fromMatrix(o.CFrame.Position, vx.Unit, vz.Unit:Cross(vx.Unit), vz.Unit),
		vx.Magnitude / ecart
end

function Assembleur.construire(options: Options?): Model
	local opt: Options = options or {}
	local plans = (script.Parent :: Instance):FindFirstChild("Plans") :: Instance
	local base = require(plans:FindFirstChild("Base") :: ModuleScript) :: any
	local index = indexer(opt.kits or { workspace, game:GetService("ServerStorage") })
	local origine = CFrame.new(opt.position or Vector3.zero)
		* CFrame.Angles(0, math.rad(opt.rotation or 0), 0)

	-- 1. Gabarits : une pièce réglée par mesh, avec son décalage par rapport à l'origine du kit.
	local gabarits: { [string]: { { part: BasePart, cf: CFrame, taille: Vector3 } } } = {}
	local reperes: { [string]: { cf: CFrame, echelle: number } } = {}
	local manquants = {}
	for nom, kit in base.kits do
		if not reperes[kit.fichier] then
			local cf, echelle = calibrer(index, kit.fichier, base.repere)
			reperes[kit.fichier] = { cf = cf, echelle = echelle }
		end
		local r = reperes[kit.fichier]
		local decal = Vector3.new(kit.decal[1], kit.decal[2], kit.decal[3])
		gabarits[nom] = {}
		for i, cle in kit.cles do
			local source = index[nom .. "__" .. cle]
			if not source then
				table.insert(manquants, nom .. "__" .. cle)
				continue
			end
			local m = base.materiaux[cle]
			local part = source:Clone()
			for _, enfant in part:GetChildren() do
				enfant:Destroy()
			end
			part.Name = nom
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Color = Color3.fromRGB(m[1], m[2], m[3])
			part.Material = (Enum.Material :: any)[m[4]]
			if m[7] then
				part.MaterialVariant = m[7] -- sans la variante dans MaterialService, la matière simple reste
			end
			part.Transparency = m[5]
			part.Reflectance = m[6]
			part.CastShadow = m[5] == 0 and m[4] ~= "Neon"
			local rel = r.cf:ToObjectSpace(source.CFrame)
			local cf = CFrame.new(rel.Position / r.echelle - decal) * rel.Rotation
			if i == 1 and opt.lumieres ~= false then
				for _, l in lignes(kit.lumieres) do
					local attache = Instance.new("Attachment")
					attache.Position = cf:PointToObjectSpace(Vector3.new(l[1], l[2], l[3]))
					local lampe = Instance.new("PointLight")
					lampe.Color = Color3.fromRGB(l[4], l[5], l[6])
					lampe.Range = math.min(l[7], 60)
					lampe.Brightness = l[8]
					lampe.Shadows = false
					lampe.Parent = attache
					attache.Parent = part
				end
			end
			table.insert(gabarits[nom], { part = part, cf = cf, taille = source.Size / r.echelle })
		end
	end
	assert(
		#manquants == 0,
		"Pièces absentes des kits importés : " .. table.concat(manquants, ", ")
	)

	-- 2. Terrain (sous-sols), seulement sur demande : cette opération vide le terrain existant.
	if opt.creuser then
		for _, c in lignes(base.creux) do
			workspace.Terrain:FillBlock(
				origine * CFrame.new(c[1], c[2], c[3]),
				Vector3.new(c[4], c[5], c[6]),
				Enum.Material.Air
			)
		end
	end

	-- 3. Pose, secteur par secteur.
	local voulus: { [string]: boolean }? = nil
	if opt.secteurs then
		local v: { [string]: boolean } = {}
		for _, s in opt.secteurs do
			v[s] = true
		end
		voulus = v
	end
	local modele = workspace:FindFirstChild(base.nom) :: Model?
	if not modele then
		local nouveau = Instance.new("Model")
		nouveau.Name = base.nom
		nouveau.Parent = workspace
		modele = nouveau
	end
	local compte = 0
	local function pause()
		compte += 1
		if compte % PAUSE == 0 then
			task.wait()
		end
	end
	local nettoyes: { [string]: Model } = {}
	local modules = plans:GetChildren()
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	for _, module in modules do
		if module.Name == "Base" then
			continue
		end
		local nomSecteur = string.split(module.Name, "_")[2]
		if voulus and not voulus[nomSecteur] then
			continue
		end
		local plan = require(module :: ModuleScript) :: any
		local secteur = nettoyes[nomSecteur]
		if not secteur then
			local ancien = (modele :: Model):FindFirstChild("Secteur_" .. nomSecteur)
			if ancien then
				ancien:Destroy() -- relancer reconstruit le secteur au lieu de le doubler
			end
			secteur = Instance.new("Model")
			secteur.Name = "Secteur_" .. nomSecteur
			secteur.Parent = modele
			nettoyes[nomSecteur] = secteur
		end
		for nom, texte in plan.poses do
			for _, p in lignes(texte) do
				local cf = origine
					* CFrame.new(p[1], p[2], p[3])
					* CFrame.Angles(0, math.rad(p[4]), 0)
				for _, g in gabarits[nom] do
					local copie = g.part:Clone()
					copie.Size = g.taille * p[5]
					copie.CFrame = cf * (CFrame.new(g.cf.Position * p[5]) * g.cf.Rotation)
					copie.Parent = secteur
					pause()
				end
			end
		end
		for _, c in lignes(plan.collisions) do
			local bloc = Instance.new("Part")
			bloc.Name = "Collision"
			bloc.Anchored = true
			bloc.Transparency = 1
			bloc.CastShadow = false
			bloc.Size = Vector3.new(c[4], c[5], c[6])
			bloc.CFrame = origine
				* CFrame.new(c[1], c[2], c[3])
				* CFrame.Angles(0, math.rad(c[7]), 0)
				* CFrame.Angles(math.rad(c[8]), 0, 0)
			bloc.Parent = secteur
			pause()
		end
		print("Secteur " .. nomSecteur .. " posé (" .. module.Name .. ")")
	end
	print(base.nom .. " : " .. compte .. " objets créés.")
	return modele :: Model
end

return Assembleur
