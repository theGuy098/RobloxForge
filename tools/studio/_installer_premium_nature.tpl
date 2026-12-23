--!nocheck
-- Installe la « nature premium » (arbres, buissons, rochers, 6 repères) dans Workspace.World.Vegetation et DecorNature.
-- Fichier GÉNÉRÉ par tools/studio/_gen_installer_premium_nature.py : ne pas éditer à la main, relancer le générateur.
-- À lancer en Edit (execute_luau), JAMAIS en Play, sans enregistrer ni publier la place.
--
--   ACTION = "etat"       mesure seulement (aucune écriture) : modèles concernés, triangles avant/après, gabarits prêts.
--   ACTION = "installer"  1) construit les gabarits ReplicatedStorage.NaturePremium depuis les GLB envoyés (LOT_IDS) ou
--                            depuis ServerStorage.NaturePremium_<lot> (import manuel du GLB) ;
--                         2) remplace chaque modèle par son gabarit (même nom, même pivot, même échelle, mêmes attributs) ;
--                         3) range l'ancien modèle dans ServerStorage.AnciensModeles.nature_premium.<dossier>.
--   ACTION = "annuler"    remet les anciens modèles à leur place et détruit les nouveaux (les gabarits restent).
--
-- Idempotent : un modèle déjà remplacé porte l'attribut NaturePremium et n'est pas retouché. Découpé en passes de
-- 35 s : si le résultat dit « pause », relancer la même action jusqu'à « terminé ».
local ACTION = "etat"

local LOT_IDS: { [string]: number } = {
--[[LOT_IDS]]
}

-- lot = GLB d'origine, fam = tree | bush | rock | repere, tris = triangles du nouveau modèle,
-- avant = triangles de l'ancien modèle mesurés dans Studio, pal = couleurs par pièce.
local DATA: { [string]: { lot: string, fam: string, tris: number, avant: number, pal: string } } = {
--[[DATA]]
}

local IS = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local FOLDERS = { "Vegetation", "DecorNature" }
local TIME_BUDGET_S = 35 -- au-delà, on rend la main (Studio gelé sinon)
local SHADOW_MIN_SIZE = 14 -- studs : CastShadow seulement sur les grands volumes
local HEIGHT_ALERT = 0.25 -- écart de hauteur nouveau/ancien signalé au-delà de 25 %
local T0 = os.clock()
local M = Enum.Material

local ROLES = { "Foliage_A", "Foliage_B", "RockB", "Rock", "Moss", "Snow", "Sand", "Trunk", "Accent", "Stone", "Wall", "Trim", "Wood", "Roof", "Glow" }
local MAT = {
	Trunk = M.Wood, Wood = M.Wood, Trim = M.SmoothPlastic, Foliage_A = M.Grass, Foliage_B = M.Grass, Moss = M.Grass,
	Rock = M.Slate, RockB = M.Slate, Stone = M.Slate, Wall = M.Concrete, Roof = M.Brick, Sand = M.Sand, Snow = M.Snow, Glow = M.Neon,
}

local world = workspace:FindFirstChild("World")
if not world then return "Workspace.World absent" end

local function roleOf(name: string): string?
	for _, r in ROLES do
		if string.sub(name, 1, #r) == r then return r end
	end
	return nil
end

local function palette(s: string): { [string]: Color3 }
	local p = {}
	for role, r, g, b in string.gmatch(s, "([%w_]+)=(%d+),(%d+),(%d+)") do
		p[role] = Color3.fromRGB(tonumber(r) :: number, tonumber(g) :: number, tonumber(b) :: number)
	end
	return p
end

local function collides(fam: string, role: string): boolean
	if fam == "repere" then return role ~= "Glow" end
	if fam == "tree" or fam == "bush" then return role == "Trunk" end
	return role == "Rock" or role == "RockB"
end

-- boîte englobante alignée sur le monde (ne dépend pas de l'orientation du pivot)
local function aabb(model: Model): (Vector3, Vector3)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
						hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
					end
				end
			end
		end
	end
	return lo, hi
end

local function ensureFolder(parent: Instance, name: string): Folder
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f :: Folder
end

local templates = RS:FindFirstChild("NaturePremium") :: Folder? -- créé seulement par ACTION = "installer"
local report: { string } = {}

-- ---------------------------------------------------------------------------------------------- gabarits
local function buildTemplate(src: Instance, nom: string, info)
	local m = Instance.new("Model")
	m.Name = nom
	local pal = palette(info.pal)
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then d.Parent = m end
	end
	for _, c in m:GetChildren() do
		if not c:IsA("BasePart") then c:Destroy() end
	end
	for _, p in m:GetChildren() do
		local part = p :: MeshPart
		local role = roleOf(part.Name) or "Rock"
		local col = pal[role]
		if not col then
			report[#report + 1] = "sans couleur : " .. nom .. "/" .. part.Name
			col = Color3.fromRGB(200, 0, 200)
		end
		part.Color = col
		part.Material = MAT[role] or M.SmoothPlastic
		if role == "Accent" and info.fam ~= "tree" and info.fam ~= "repere" then part.Material = M.SmoothPlastic end
		if role == "Accent" and info.fam == "tree" then part.Material = M.Grass end
		part.Anchored = true
		part.CanTouch = false
		local c = collides(info.fam, role)
		part.CanCollide = c
		part.CanQuery = c
		if c then part.CollisionFidelity = Enum.CollisionFidelity.Box end
		part.RenderFidelity = Enum.RenderFidelity.Automatic
		part.CastShadow = part.Size.Magnitude >= SHADOW_MIN_SIZE
		part.TextureID = ""
		part:SetAttribute("Role", role)
		part.Name = role
	end
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z) -- pivot au sol, au centre
	m:SetAttribute("Taille", size)
	m:SetAttribute("TrisPremium", info.tris)
	m:SetAttribute("Domaine", "nature_premium")
	local old = (templates :: Folder):FindFirstChild(nom)
	if old then old:Destroy() end
	m.Parent = templates
end

local function ensureTemplates(): (number, { string })
	local made, missingLots = 0, {}
	local byLot: { [string]: { string } } = {}
	for nom, info in DATA do
		if not (templates :: Folder):FindFirstChild(nom) then
			byLot[info.lot] = byLot[info.lot] or {}
			table.insert(byLot[info.lot], nom)
		end
	end
	for lot, noms in byLot do
		local container: Instance? = SS:FindFirstChild("NaturePremium_" .. lot)
		local loaded = false
		if not container and LOT_IDS[lot] then
			local ok, res = pcall(IS.LoadAsset, IS, LOT_IDS[lot])
			if ok then container = res; loaded = true else report[#report + 1] = "LoadAsset échoué : " .. lot end
		end
		if not container then
			table.insert(missingLots, lot)
			continue
		end
		local nodes: { [string]: Instance } = {}
		for _, d in container:GetDescendants() do
			if string.sub(d.Name, 1, 6) == "Carte_" and (d:IsA("Model") or d:IsA("Folder")) then nodes[string.sub(d.Name, 7)] = d end
		end
		for _, nom in noms do
			if os.clock() - T0 > TIME_BUDGET_S then break end
			local node = nodes[nom]
			if node then
				buildTemplate(node, nom, DATA[nom])
				made += 1
			else
				report[#report + 1] = "absent du lot " .. lot .. " : " .. nom
			end
		end
		if loaded then container:Destroy() end
	end
	return made, missingLots
end

-- ---------------------------------------------------------------------------------------------- modèles du monde
local function targets(): { Model }
	local list = {}
	for _, fname in FOLDERS do
		local f = world:FindFirstChild(fname)
		if f then
			for _, o in f:GetChildren() do
				if o:IsA("Model") and DATA[o.Name] then table.insert(list, o) end
			end
		end
	end
	return list
end

local function etat(): string
	local n, done, pending, avant, apres, noTpl = 0, 0, 0, 0, 0, 0
	for _, o in targets() do
		n += 1
		local info = DATA[o.Name]
		if o:GetAttribute("NaturePremium") then
			done += 1
			apres += info.tris
		else
			pending += 1
			avant += info.avant
			apres += info.tris
			if not (templates and templates:FindFirstChild(o.Name)) then noTpl += 1 end
		end
	end
	local tpl = templates and #templates:GetChildren() or 0
	return string.format(
		"ÉTAT : %d modèles concernés, %d déjà premium, %d à remplacer (%d sans gabarit prêt) ; gabarits prêts %d/%d ; triangles des modèles à remplacer : avant %d, après %d",
		n, done, pending, noTpl, tpl, (function() local c = 0 for _ in DATA do c += 1 end return c end)(), avant, apres
	)
end

local function installer(): string
	templates = ensureFolder(RS, "NaturePremium")
	local made, missing = ensureTemplates()
	local archiveRoot = ensureFolder(SS, "AnciensModeles")
	local arch = ensureFolder(archiveRoot, "nature_premium")
	local slot = (arch:GetAttribute("NextSlot") :: number?) or 1
	local replaced, skipped, alerts, maxDy, triOld, triNew = 0, 0, 0, 0, 0, 0
	local paused = false
	for _, old in targets() do
		if old:GetAttribute("NaturePremium") then continue end
		local tpl = (templates :: Folder):FindFirstChild(old.Name)
		if not tpl then skipped += 1; continue end
		if os.clock() - T0 > TIME_BUDGET_S then paused = true; break end
		local info = DATA[old.Name]
		local parent = old.Parent :: Instance
		local oLo, oHi = aabb(old)
		local new = (tpl :: Model):Clone()
		new:ScaleTo(old:GetScale())
		new:PivotTo(old:GetPivot())
		-- recalage sur l'ancien emprise (sol et centre), au cas où les pivots diffèrent
		local nLo, nHi = aabb(new)
		local shift = Vector3.new((oLo.X + oHi.X - nLo.X - nHi.X) / 2, oLo.Y - nLo.Y, (oLo.Z + oHi.Z - nLo.Z - nHi.Z) / 2)
		if shift.Magnitude > 0.05 then new:PivotTo(new:GetPivot() + shift) end
		-- l'ancien pivot n'est pas au centre de la géométrie (il vient de la grille des lots GLB) : on le reprend tel quel,
		-- pour que OrigCF et les scripts de placement (09_nature_carte) se comportent comme avant ; la géométrie ne bouge pas.
		new.WorldPivot = old:GetPivot()
		maxDy = math.max(maxDy, math.abs(shift.Y))
		local oldNames: { [string]: string } = {}
		for _, p in old:GetDescendants() do
			if p:IsA("BasePart") then
				local r = (p:GetAttribute("Role") :: string?) or roleOf(p.Name)
				if r and not oldNames[r] then oldNames[r] = p.Name end
			end
		end
		for _, p in new:GetDescendants() do
			if p:IsA("BasePart") then
				local r = p:GetAttribute("Role") :: string?
				if r and oldNames[r] then p.Name = oldNames[r] end
			end
		end
		for k, v in old:GetAttributes() do new:SetAttribute(k, v) end
		local ho, hn = old:GetExtentsSize().Y, new:GetExtentsSize().Y
		if ho > 0 and math.abs(hn - ho) / ho > HEIGHT_ALERT then
			alerts += 1
			report[#report + 1] = string.format("hauteur %s : %.1f -> %.1f", old.Name, ho, hn)
		end
		new:SetAttribute("NaturePremium", true)
		new:SetAttribute("SlotId", slot)
		new:SetAttribute("TrisAvant", info.avant)
		new:SetAttribute("TrisApres", info.tris)
		old:SetAttribute("SlotId", slot)
		old:SetAttribute("ParentPath", parent:GetFullName())
		slot += 1
		local sub = ensureFolder(arch, parent.Name)
		new.Parent = parent
		old.Parent = sub
		replaced += 1
		triOld += info.avant
		triNew += info.tris
		if replaced % 25 == 0 then task.wait() end
	end
	arch:SetAttribute("NextSlot", slot)
	local msg = string.format(
		"%s : gabarits construits %d, modèles remplacés %d (triangles %d -> %d), sans gabarit %d, alertes hauteur %d, recalage sol max %.2f stud",
		paused and "pause (relancer)" or "terminé", made, replaced, triOld, triNew, skipped, alerts, maxDy
	)
	if #missing > 0 then msg ..= " ; lots absents (envoyer ou importer le GLB) : " .. table.concat(missing, ", ") end
	return msg
end

local function annuler(): string
	local arch = SS:FindFirstChild("AnciensModeles") and SS.AnciensModeles:FindFirstChild("nature_premium")
	if not arch then return "rien à annuler (archive absente)" end
	local bySlot: { [number]: Model } = {}
	for _, sub in arch:GetChildren() do
		for _, o in sub:GetChildren() do
			local id = o:GetAttribute("SlotId") :: number?
			if id and o:IsA("Model") then bySlot[id] = o end
		end
	end
	local back, n = 0, 0
	for _, fname in FOLDERS do
		local f = world:FindFirstChild(fname)
		if not f then continue end
		for _, m in f:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("NaturePremium") then
				local id = m:GetAttribute("SlotId") :: number?
				local o = id and bySlot[id]
				if o then
					o:SetAttribute("SlotId", nil)
					o:SetAttribute("ParentPath", nil)
					o.Parent = m.Parent
					m:Destroy()
					back += 1
					n += 1
					if n % 25 == 0 then task.wait() end
				end
			end
		end
	end
	return string.format("annulé : %d anciens modèles remis en place (reste dans l'archive : %d)", back, (function() local c = 0 for _, s in arch:GetChildren() do c += #s:GetChildren() end return c end)())
end

local result
if ACTION == "installer" then result = installer()
elseif ACTION == "annuler" then result = annuler()
else result = etat() end
if #report > 0 then result ..= "\n" .. table.concat(report, "\n", 1, math.min(#report, 30)) end
return result
