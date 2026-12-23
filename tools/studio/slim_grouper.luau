-- REGROUPEMENT POUR SLIM (Model.LevelOfDetail = SLIM) du décor statique des villes. NE PAS ACTIVER avant décision du
-- pilote : APPLY = false par défaut, le script ne fait alors qu'un décompte (lecture seule, sans verrou Studio).
-- À lancer en Edit avec execute_luau. Retour arrière : tools/studio/slim_annuler.luau.
--
-- Pourquoi des grappes : le guide Roblox des SLIM déconseille des milliers de petits modèles ; un modèle SLIM vise
-- une emprise d'environ 64 studs de côté. On range donc les modèles statiques voisins dans un modèle de grappe
-- (SlimGroupe_<ville>_<ix>_<iz>), posé sous le MÊME parent (le modèle de la ville).
-- Conditions SLIM : StreamingEnabled actif, place enregistré sur Roblox, Team Create (transcodage nuage 1 à 2 min).
--
-- Candidat = modèle enfant direct d'un modèle de ville de Workspace.World, entièrement statique :
--   toutes les BasePart ancrées ; aucun Script, Humanoid, Animator, émetteur (particules, faisceau, traînée), invite,
--   ClickDetector, son, contrainte ; aucune étiquette CollectionService (MapAnim, lanternes de NightLights...) ;
--   nom absent de EXCLUDED_NAMES (lanternes et fontaines, recoloriées ou animées à l'exécution).
-- Les modèles du dossier Npcs, de Greybox et de VieAmbiante ne sont jamais touchés (hors des villes).
--
-- Chaque membre déplacé reçoit l'attribut SlimOrigine (nom complet de son parent d'origine) : le retour arrière
-- le remet à sa place. Aucune géométrie, couleur ou position ne change.

local APPLY = false

local CELL = 64 -- studs : côté d'une grappe (emprise visée par le guide SLIM)
local MIN_MEMBERS = 3 -- modèles : sous ce nombre, la grappe ne vaut pas un modèle SLIM
local MAX_MEMBERS = 40 -- modèles par grappe : au-delà, on scinde (limite de taille du modèle transcodé)
local BATCH = 20 -- modèles déplacés entre deux pauses
local GROUP_PREFIX = "SlimGroupe_"
local EXCLUDED_NAMES = { Lanterne = true, Fontaine = true, Puits = true }
local EXCLUDED_CLASSES = {
	"Script",
	"LocalScript",
	"ModuleScript",
	"Humanoid",
	"Animator",
	"AnimationController",
	"ParticleEmitter",
	"Beam",
	"Trail",
	"ProximityPrompt",
	"ClickDetector",
	"Sound",
	"Constraint",
}

local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end

local function excludedName(name: string): boolean
	return EXCLUDED_NAMES[(name:gsub("%d+$", ""))] == true
end

-- Raison pour laquelle le modèle n'est pas statique, ou nil s'il l'est.
local function whyNot(model: Model): string?
	if excludedName(model.Name) then
		return "nom"
	end
	if #model:GetTags() > 0 then
		return "etiquette"
	end
	for _, d in model:GetDescendants() do
		for _, className in EXCLUDED_CLASSES do
			if d:IsA(className) then
				return className
			end
		end
		if d:IsA("BasePart") then
			if not d.Anchored then
				return "non_ancre"
			end
		end
		if #d:GetTags() > 0 then
			return "etiquette"
		end
	end
	return nil
end

local groups: { [string]: { cityModel: Instance, members: { Model } } } = {}
local refused: { [string]: number } = {}
local candidates, total = 0, 0
for _, city in World:GetChildren() do
	if city:IsA("Model") and not city.Name:find("^" .. GROUP_PREFIX) then
		for _, child in city:GetChildren() do
			if child:IsA("Model") and not child.Name:find("^" .. GROUP_PREFIX) then
				total += 1
				local reason = whyNot(child)
				if reason ~= nil then
					refused[reason] = (refused[reason] or 0) + 1
				else
					candidates += 1
					local pivot = child:GetPivot().Position
					local ix, iz = math.floor(pivot.X / CELL), math.floor(pivot.Z / CELL)
					local key = string.format("%s%s_%d_%d", GROUP_PREFIX, city.Name, ix, iz)
					local group = groups[key]
					if group == nil then
						group = { cityModel = city, members = {} }
						groups[key] = group
					end
					table.insert(group.members, child)
				end
			end
		end
	end
end

local kept, keptMembers, tooSmall = 0, 0, 0
local sizes = {}
for key, group in groups do
	if #group.members < MIN_MEMBERS then
		tooSmall += #group.members
		groups[key] = nil
	else
		kept += 1
		keptMembers += #group.members
		table.insert(sizes, #group.members)
	end
end
table.sort(sizes)

local refusedText = {}
for reason, n in refused do
	table.insert(refusedText, reason .. "=" .. n)
end
table.sort(refusedText)
local report = string.format(
	"modeles de ville=%d  statiques=%d  refuses[%s]  grappes=%d (%d modeles)  isoles ignores=%d  taille mediane=%s max=%s",
	total,
	candidates,
	table.concat(refusedText, " "),
	kept,
	keptMembers,
	tooSmall,
	tostring(sizes[math.ceil(#sizes / 2)] or 0),
	tostring(sizes[#sizes] or 0)
)
if not APPLY then
	return "DÉCOMPTE SEUL (APPLY=false) : " .. report
end

local moved = 0
for key, group in groups do
	local members = group.members
	local chunk = 0
	for first = 1, #members, MAX_MEMBERS do
		chunk += 1
		local holder = Instance.new("Model")
		holder.Name = if chunk == 1 then key else key .. "_" .. chunk
		holder:SetAttribute("SlimTech", true)
		holder.Parent = group.cityModel
		for index = first, math.min(first + MAX_MEMBERS - 1, #members) do
			local member = members[index]
			member:SetAttribute("SlimOrigine", group.cityModel:GetFullName())
			member.Parent = holder
			moved += 1
			if moved % BATCH == 0 then
				task.wait()
			end
		end
		holder.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
	end
end
return "APPLIQUÉ : " .. report .. string.format("  deplaces=%d", moved)
