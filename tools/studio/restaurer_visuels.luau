--!nocheck
-- À coller dans la barre de commande de Studio (mode Edit) ou à lancer via execute_luau.
-- Reconstruit ce qui n'a pas de source Rojo : ReplicatedStorage.WeaponVisuals et les modèles de ReplicatedStorage.MonsterVisuals.
-- Les identifiants viennent de art/export/armes_model_ids.json et de src/shared/data/MonsterModelIds.lua
-- (assets déjà envoyés sur le compte, rien à renvoyer). Historique : voir docs/PLAN_AUTONOME.md (2026-12-21).

local IS = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")

-- 1) Armes : un asset Model par catégorie, chaque modèle d'arme est un enfant (EPE-26, epees_001...).
local ARMES = {
	epees = 124881248320256, arbaletes = 85596453797468, arcs = 125402919982181,
	batons_damnes = 87662685090294, batons_feu = 75406179083155, batons_givre = 98157223763493,
	batons_lumiere = 123114132178643, dagues = 83291130216360, fleaux = 117153517376606,
	haches = 123999725702345, lances = 104999334500843, masses = 95893874609628,
}
local vieux = RS:FindFirstChild("WeaponVisuals")
if vieux then vieux:Destroy() end
local racine = Instance.new("Folder")
racine.Name = "WeaponVisuals"
for categorie, id in ARMES do
	local conteneur = IS:LoadAsset(id)
	local dossier = Instance.new("Folder")
	dossier.Name = categorie
	dossier.Parent = racine
	for _, enveloppe in conteneur:GetChildren() do -- un Model « Orrevane_armes_<cat> » qui contient les armes
		for _, arme in enveloppe:GetChildren() do
			arme.Parent = dossier
		end
	end
	conteneur:Destroy()
end
racine.Parent = RS

-- 2) Monstres : les nœuds « Monstre_<id> » des 9 GLB de zone sont rangés sous <id> ; les modèles déjà présents sont conservés.
local MV = RS:FindFirstChild("MonsterVisuals") or Instance.new("Folder")
MV.Name = "MonsterVisuals"
MV.Parent = RS
local ids = require(RS.Shared.data.MonsterModelIds)
for _, zone in ids.zones do
	local conteneur = IS:LoadAsset(zone.assetId)
	local support = conteneur
	if conteneur:FindFirstChildWhichIsA("Model") and not conteneur:FindFirstChild("Monstre_" .. (zone.monsters[1] or ""):gsub("^Monstre_", "")) then
		support = conteneur:FindFirstChildWhichIsA("Model") or conteneur
	end
	for _, noeud in support:GetChildren() do
		local id = noeud.Name:match("^Monstre_(.+)$")
		if id and not MV:FindFirstChild(id) then
			noeud.Name = id
			noeud.Parent = MV
		end
	end
	conteneur:Destroy()
end

-- 3) Couleurs : les GLB de zone sont gris ; on applique les couleurs du bestiaire (corps, second, détail).
local Bestiary = require(RS.Shared.data.Bestiary)
local couleurs = {}
for _, zone in Bestiary.zones do
	for _, liste in { zone.species or {}, zone.bosses or {} } do
		for _, e in liste do
			if e.colors then couleurs[e.id] = e.colors end
		end
	end
end
local ROLE = { corps = 1, second = 2, detail = 3 }
for _, modele in MV:GetChildren() do
	local c = couleurs[modele.Name]
	if c then
		for _, p in modele:GetDescendants() do
			local role = p:IsA("MeshPart") and p.Name:match("_([a-z]+)$")
			local gris = p:IsA("MeshPart") and math.abs(p.Color.R - 0.639) < 0.01
			if role and gris then
				if ROLE[role] then
					p.Color = Color3.fromRGB(c[ROLE[role]][1], c[ROLE[role]][2], c[ROLE[role]][3])
				elseif role == "ivoire" then
					p.Color = Color3.fromRGB(232, 224, 200)
				elseif role == "sombre" then
					p.Color = Color3.fromRGB(46, 40, 42)
				end
			end
		end
	end
end
print("WeaponVisuals et MonsterVisuals reconstruits")
