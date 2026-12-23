--!nocheck
-- Pose des modèles de carte dans la place. À lancer en Edit (execute_luau), sous verrou, jamais en Play, sans enregistrer.
-- Ce fichier est un gabarit : `python tools/carte/importer_modeles.py poser <plan.json>` y écrit les fiches et les poses.
--
--   ACTION = "poser"    charge chaque modèle (InsertService), le pose, l'habille ; une pose déjà faite est remplacée.
--   ACTION = "annuler"  retire tout ce que ce plan a posé dans son dossier.
-- Les deux s'annulent aussi par Ctrl+Z (un seul point d'historique).
--
-- Résultat : Workspace.Carte.<DOSSIER>.<nom ou groupe> (Model)
--   Visuel_<nom>    pièces du GLB, sans collision, LevelOfDetail = SLIM : c'est lui la version lointaine
--                   (un intérieur n'en a pas : étiquette « InterieurCarte », à ne montrer que de près)
--   Collisions      boîtes et rampes invisibles du manifeste (rien d'autre n'arrête le joueur ni la caméra)
--   Points          attaches nommées par genre (feu, lumiere, pnj, porte...), étiquette « PointCarte »
local ACTION = "poser"
local DOSSIER = "Modeles"

-- id, sol (studs à enterrer), interieur (second fichier, même origine), pieces = { centre, taille, couleur, matière, variante, double }, boites, points. Axes Roblox.
local FICHES = {
	-- <FICHES>
}
-- nom, x, z ; facultatifs : y (sinon le sol du terrain), lacet (degrés), groupe, suffixe, monter (studs).
local POSES = {
	-- <POSES>
}

local PAR_PAUSE = 100 -- instances entre deux task.wait
local ECART_TAILLE = 0.02 -- part tolérée entre la taille reçue et celle du fichier
local HAUT_RAYON, LONG_RAYON = 3000, 6000 -- studs : recherche du sol
local VERRE, VERRE_FONDU = "Glass", 0.35
-- Pièces qui n'ont pas besoin d'ombre portée (lueurs, eau, tissus fins, herbe rase).
local SANS_OMBRE = { Glow = true, Glass = true, Moss = true, Accent = true }
-- Sans boîtes dans le manifeste, seules ces pièces arrêtent le joueur, avec une enveloppe simple.
local SOLIDES =
	{ Stone = true, Rock = true, RockB = true, Wall = true, Wood = true, Trunk = true, Roof = true }

local Workspace = game:GetService("Workspace")
local InsertService, MaterialService =
	game:GetService("InsertService"), game:GetService("MaterialService")
local CollectionService, Historique =
	game:GetService("CollectionService"), game:GetService("ChangeHistoryService")

local rapport, absentes, compte = {}, {}, 0
local function dire(f, ...)
	table.insert(rapport, string.format(f, ...))
end
local function souffler(nb)
	compte += nb
	if compte >= PAR_PAUSE then
		compte = 0
		task.wait()
	end
end
local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name = nom
		e.Parent = parent
	end
	return e
end
local function cle(p)
	return p.nom .. (p.suffixe or "")
end

local carte = enfant(Workspace, "Carte", "Folder")
local dossier = enfant(carte, DOSSIER, "Folder")
local enregistrement = Historique:TryBeginRecording("Pose " .. DOSSIER)
local function fin()
	if #dossier:GetChildren() == 0 then
		dossier:Destroy()
	end
	if #carte:GetChildren() == 0 then
		carte:Destroy()
	end
	if enregistrement then
		Historique:FinishRecording(enregistrement, Enum.FinishRecordingOperation.Commit)
	end
	return table.concat(rapport, "\n")
end

-- Retire une pose (et son groupe s'il devient vide).
local function retirer(p)
	for _, d in dossier:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Pose") == cle(p) then
			local groupe = d.Parent
			d:Destroy()
			if groupe ~= dossier and #groupe:GetChildren() == 0 then
				groupe:Destroy()
			end
			return
		end
	end
end
if ACTION == "annuler" then
	for _, p in POSES do
		retirer(p)
	end
	dire("%d poses retirées", #POSES)
	return fin()
end

local function invisible(classe, nom, cadre, taille)
	local b = Instance.new(classe)
	b.Name, b.CFrame, b.Size, b.Transparency = nom, cadre, taille, 1
	b.Anchored, b.CastShadow, b.CanTouch = true, false, false
	return b
end

-- « maison_longere__Wall » ou « Wall » -> « Wall »
local function roleDe(nom)
	return string.match(nom, "__(.+)$") or nom
end

-- Modèle prêt à cloner, construit autour de l'origine.
local function fabriquer(nom, f)
	local ok, source = pcall(InsertService.LoadAsset, InsertService, f.id)
	if not ok then
		dire("ÉCHEC %s (%d) : %s", nom, f.id, tostring(source))
		return nil
	end
	local m = Instance.new("Model")
	m.Name = nom
	local visuel = Instance.new("Model")
	visuel.Name = "Visuel_" .. nom
	local vues = {}
	-- L'import tourne les maillages d'un demi-tour : une pièce attendue en (x, z) arrive en (-x, -z), sans rotation
	-- visible dans son CFrame. On le mesure sur les centres des pièces, et on remet la façade vers +Z.
	local accord = 0
	for _, p in source:GetDescendants() do
		local d = p:IsA("MeshPart") and f.pieces[roleDe(p.Name)]
		if d and d[1] then
			accord += p.Position.X * d[1][1] + p.Position.Z * d[1][3]
		end
	end
	local tour = CFrame.Angles(0, if accord > 0 then 0 else math.pi, 0)
	for _, p in source:GetDescendants() do
		if not p:IsA("MeshPart") then
			continue
		end
		-- L'importeur peut ajouter un suffixe au nom : on garde la pièce la plus longue qui correspond.
		local role = nil
		for r in f.pieces do
			if string.find(roleDe(p.Name), r, 1, true) == 1 and (role == nil or #r > #role) then
				role = r
			end
		end
		if role == nil or vues[role] then
			dire("%s : pièce inattendue « %s »", nom, p.Name)
			continue
		end
		vues[role] = true
		local d = f.pieces[role]
		-- Fiche d'essai sans centre ni taille : on garde ceux de l'import, demi-tour compris.
		local centre = if d[1]
			then Vector3.new(table.unpack(d[1]))
			else Vector3.new(-p.Position.X, p.Position.Y, -p.Position.Z)
		local taille = if d[2] then Vector3.new(table.unpack(d[2])) else p.Size
		if (p.Size - taille).Magnitude > ECART_TAILLE * taille.Magnitude then
			dire(
				"%s.%s : taille %s au lieu de %s, corrigée",
				nom,
				role,
				tostring(p.Size),
				tostring(taille)
			)
		end
		local q = p:Clone()
		q:ClearAllChildren()
		q.Name, q.Size, q.CFrame = role, taille, CFrame.new(centre) * tour
		q.Color, q.Material = Color3.fromRGB(table.unpack(d[3])), Enum.Material[d[4]]
		if d[5] then
			local variante = MaterialService:FindFirstChild(d[5])
			if variante then
				q.Material = variante.BaseMaterial -- sinon Roblox ignore la variante
			else
				absentes[d[5]] = true
			end
			q.MaterialVariant = d[5]
		end
		q.Transparency = if role == VERRE then VERRE_FONDU else 0
		q.DoubleSided = d.double == true
		q.CastShadow = not SANS_OMBRE[role]
		local solide = f.boites == nil and SOLIDES[role] == true
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, solide, false, solide
		pcall(function()
			q.CollisionFidelity = if solide
				then Enum.CollisionFidelity.Hull
				else Enum.CollisionFidelity.Box
			q.RenderFidelity = Enum.RenderFidelity.Automatic
		end)
		q.Parent = visuel
	end
	source:Destroy()
	for r in f.pieces do
		if not vues[r] then
			dire("%s : pièce manquante « %s »", nom, r)
		end
	end
	visuel.WorldPivot = CFrame.identity
	if f.interieur then
		-- Meubles : aucune version lointaine, l'étiquette permet au client de ne les montrer que de près.
		CollectionService:AddTag(visuel, "InterieurCarte")
	else
		visuel.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
	end
	visuel.Parent = m
	if f.boites then
		local boites = Instance.new("Model")
		boites.Name = "Collisions"
		for _, b in f.boites do
			local axe = Vector3.new(b[7], b[8], b[9])
			local cadre = CFrame.new(b[1], b[2], b[3])
			if axe.Magnitude > 0 then
				cadre *= CFrame.fromAxisAngle(axe.Unit, axe.Magnitude)
			end
			local rampe = b[10] == 1
			local taille = Vector3.new(b[4], b[5], b[6])
			invisible(
				if rampe then "WedgePart" else "Part",
				if rampe then "Rampe" else "Bloc",
				cadre,
				taille
			).Parent =
				boites
		end
		boites.WorldPivot = CFrame.identity
		boites.Parent = m
	end
	if f.points then
		local socle = invisible("Part", "Points", CFrame.identity, Vector3.one)
		socle.CanCollide, socle.CanQuery = false, false
		for _, pt in f.points do
			local a = Instance.new("Attachment")
			a.Name = pt[1]
			a.CFrame = CFrame.new(pt[2], pt[3], pt[4]) * CFrame.Angles(0, pt[5], 0)
			if pt[6] > 0 then
				a:SetAttribute("Portee", pt[6])
			end
			if pt[7] then -- lampe : intensité et couleur voulues, allumée par le code de la nuit
				a:SetAttribute("Intensite", pt[7])
				a:SetAttribute("Couleur", Color3.fromRGB(table.unpack(pt[8])))
			end
			CollectionService:AddTag(a, "PointCarte")
			a.Parent = socle
		end
		socle.Parent = m
	end
	m.WorldPivot = CFrame.identity
	return m
end

local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { Workspace.Terrain }
rayons.IgnoreWater = true
local function sol(x, z)
	local r =
		Workspace:Raycast(Vector3.new(x, HAUT_RAYON, z), Vector3.new(0, -LONG_RAYON, 0), rayons)
	return r and r.Position.Y
end

local prets, poses, tris = {}, 0, 0
for _, p in POSES do
	local f = FICHES[p.nom]
	if prets[p.nom] == nil then
		prets[p.nom] = fabriquer(p.nom, f) or false
	end
	local y = p.y or sol(p.x, p.z)
	if not prets[p.nom] or not y then
		dire("NON POSÉ %s : %s", cle(p), if y then "modèle absent" else "aucun sol")
		continue
	end
	retirer(p)
	local m = prets[p.nom]:Clone()
	m:SetAttribute("Pose", cle(p))
	m:PivotTo(
		CFrame.new(p.x, y - f.sol + (p.monter or 0), p.z)
			* CFrame.Angles(0, math.rad(p.lacet or 0), 0)
	)
	m.Parent = if p.groupe then enfant(dossier, p.groupe, "Model") else dossier
	poses += 1
	tris += f.triangles
	dire("%s : y = %.2f", cle(p), m:GetPivot().Y)
	souffler(#m:GetDescendants())
end
for _, m in prets do
	if m then
		m:Destroy()
	end
end
local manque = {}
for v in absentes do
	table.insert(manque, v)
end
dire("%d poses, %d triangles au plus près", poses, tris)
if #manque > 0 then
	table.sort(manque)
	dire(
		"Variantes absentes de MaterialService (matière de base affichée) : %s",
		table.concat(manque, ", ")
	)
end
return fin()
