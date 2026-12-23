--!nocheck
-- Outil Studio de l'agent « equipement » (mode Edit). À coller dans execute_luau après avoir réglé MODE.
-- Relançable sans doublon : chaque mode détruit ses propres restes avant de reconstruire.
--
--   "balises"   : ReplicatedStorage.WeaponVisuals -> attribut WeaponRole sur chaque pièce, collisions coupées,
--                 CollisionFidelity Box, CastShadow coupé sur les petites pièces (budget mobile). Seul mode qui
--                 modifie le lieu ; idempotent.
--   "mains"     : Workspace._Test_equipement : pour chaque catégorie, un mannequin R15 arme en main (vu de
--                 trois quarts) et un mannequin arme au dos portant une armure de plaque (vu de dos). Mesure
--                 la taille de l'arme, son avance devant la main et son enfoncement dans le corps ou l'armure.
--   "nettoyer"  : détruit Workspace._Test_equipement.
-- Les modules sont ceux du lieu (LoadoutService, WeaponAccess, ArmorBuilder...), donc Studio doit être
-- synchronisé avec le dépôt. Rien n'est publié ni enregistré.

local MODE = "mains"

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TEST_NAME = "_Test_equipement"
local KNOWN_ROLES = {
	tranchant = true,
	metal = true,
	orne = true,
	gemme = true,
	lueur = true,
	cuir = true,
	bois = true,
}
local SMALL_PIECE = 0.8 -- studs : sous cette taille, une pièce n'a pas besoin de projeter d'ombre
local CHUNK = 200 -- instances modifiées par lot, puis task.wait()
local COLUMN = 9 -- studs entre deux catégories
local HEIGHT = 60 -- studs : les essais flottent au-dessus du monde, loin du décor
local BACK_ROW = -9 -- studs : décalage de la rangée « au dos » par rapport à la rangée « en main »
local HELD_YAW = 125 -- degrés : le mannequin qui tient l'arme se présente de trois quarts
local SAMPLES = { -1, 0, 1 } -- 27 points par pièce : coins, milieux de faces et centre (mesure par excès)
local ARMOR_SET =
	{ "armure_plaque_casque_01", "armure_plaque_plastron_01", "armure_plaque_bottes_01" }

local function balises()
	local folder = ReplicatedStorage:WaitForChild("WeaponVisuals")
	local changed, count = 0, 0
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			local role = string.match(part.Name, "_([^_]+)$")
			if role and KNOWN_ROLES[role] and part:GetAttribute("WeaponRole") ~= role then
				part:SetAttribute("WeaponRole", role)
				changed += 1
			end
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			if part:IsA("MeshPart") then
				part.CollisionFidelity = Enum.CollisionFidelity.Box
				part.RenderFidelity = Enum.RenderFidelity.Automatic
			end
			part.CastShadow = math.max(part.Size.X, part.Size.Y, part.Size.Z) >= SMALL_PIECE
			count += 1
			if count % CHUNK == 0 then
				task.wait()
			end
		end
	end
	return `balises : {count} pièces vues, {changed} rôles ajoutés`
end

local function nettoyer()
	local old = Workspace:FindFirstChild(TEST_NAME)
	if old then
		old:Destroy()
	end
	return "nettoyé"
end

local function newRig(scene, name, at, yawDegrees)
	local rig = Players:CreateHumanoidModelFromDescription(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	rig.Name = name
	rig.Parent = scene
	rig:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.rad(yawDegrees), 0))
	rig.HumanoidRootPart.Anchored = true
	return rig
end

-- Plus gros enfoncement (studs) des points de l'arme dans les autres pièces du mannequin, et la pièce touchée.
local function penetration(rig, weapon, ignore)
	local worst, who = 0, "aucune"
	local bodies = {}
	for _, body in rig:GetDescendants() do
		if
			body:IsA("BasePart")
			and not body:IsDescendantOf(weapon)
			and body.Name ~= "HumanoidRootPart"
			and not ignore[body.Name]
		then
			table.insert(bodies, body)
		end
	end
	for _, wp in weapon:GetChildren() do
		if wp:IsA("BasePart") then
			local half = wp.Size / 2
			for _, fx in SAMPLES do
				for _, fy in SAMPLES do
					for _, fz in SAMPLES do
						local point = wp.CFrame * Vector3.new(fx * half.X, fy * half.Y, fz * half.Z)
						for _, body in bodies do
							local l = body.CFrame:PointToObjectSpace(point)
							local s = body.Size / 2
							local depth = math.min(
								s.X - math.abs(l.X),
								s.Y - math.abs(l.Y),
								s.Z - math.abs(l.Z)
							)
							if depth > worst then
								worst, who = depth, body.Parent.Name .. "/" .. body.Name
							end
						end
					end
				end
			end
		end
	end
	return worst, who
end

-- Étendue de l'arme dans le repère du mannequin : avance devant, recul derrière, hauteur, longueur totale.
local function extent(rig, weapon, origin)
	local frame = rig.HumanoidRootPart.CFrame
	local fwdMax, fwdMin, upMax, upMin = -math.huge, math.huge, -math.huge, math.huge
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, wp in weapon:GetChildren() do
		if wp:IsA("BasePart") then
			local half = wp.Size / 2
			for _, fx in { -1, 1 } do
				for _, fy in { -1, 1 } do
					for _, fz in { -1, 1 } do
						local p = wp.CFrame * Vector3.new(fx * half.X, fy * half.Y, fz * half.Z)
						local l = frame:PointToObjectSpace(p) - frame:PointToObjectSpace(origin)
						fwdMax, fwdMin = math.max(fwdMax, -l.Z), math.min(fwdMin, -l.Z)
						upMax, upMin = math.max(upMax, l.Y), math.min(upMin, l.Y)
						low, high = low:Min(p), high:Max(p)
					end
				end
			end
		end
	end
	return fwdMax, fwdMin, upMax, upMin
end

local function mains()
	nettoyer()
	local scene = Instance.new("Folder")
	scene.Name = TEST_NAME
	scene.Parent = Workspace
	-- Copies neuves des modules : `require` garde en cache le code lu plus tôt dans la session Edit, donc un
	-- Studio fraîchement synchronisé exécuterait quand même l'ancienne version. Un clone est une instance
	-- neuve, donc une source relue.
	local sharedCopy = ReplicatedStorage.Shared:Clone()
	sharedCopy.Name = "SharedCopy"
	sharedCopy.Parent = scene
	local loadoutCopy = ServerScriptService.Server.services.LoadoutService:Clone()
	loadoutCopy.Name = "LoadoutCopy"
	loadoutCopy.Source = string.gsub(
		loadoutCopy.Source,
		'ReplicatedStorage:WaitForChild%("Shared"%)',
		"workspace." .. TEST_NAME .. ".SharedCopy"
	)
	loadoutCopy.Parent = scene
	local LoadoutService = require(loadoutCopy)
	local ArmorBuilder = require(sharedCopy.logic.ArmorBuilder)
	local WeaponCatalog = require(sharedCopy.data.WeaponCatalog)
	local lines = {}
	for index, category in WeaponCatalog.categories do
		local pick
		for _, weapon in WeaponCatalog.weapons do
			if weapon.category == category and string.sub(weapon.id, -3) ~= "001" and not pick then
				pick = weapon
			end
		end
		pick = pick or WeaponCatalog.weapons[1]
		local x = (index - 1) * COLUMN
		-- Rangée « en main » : mannequin de trois quarts, arme dégainée.
		local held = newRig(scene, category .. "_main", Vector3.new(x, HEIGHT, 0), HELD_YAW)
		held:SetAttribute("Sheathed", false)
		local weaponHeld = LoadoutService.build(held, pick.id, pick.rarity)
		-- Rangée « au dos » : mannequin de dos, armure de plaque, arme rengainée.
		local back = newRig(scene, category .. "_dos", Vector3.new(x, HEIGHT + BACK_ROW, 0), 0)
		for _, id in ARMOR_SET do
			ArmorBuilder.attach(back, id)
		end
		back:SetAttribute("Sheathed", true)
		local weaponBack = LoadoutService.build(back, pick.id, pick.rarity)
		local handName = if category == "arcs" or category == "arbaletes"
			then "LeftHand"
			else "RightHand"
		local hand = held[handName]
		local line = `{category} {pick.id}`
		if weaponHeld then
			local fMax, fMin, uMax, uMin = extent(held, weaponHeld, hand.Position)
			local depth, who = penetration(
				held,
				weaponHeld,
				{ [handName] = true, [string.gsub(handName, "Hand", "LowerArm")] = true }
			)
			line ..= string.format(
				" | main : devant %.1f derriere %.1f haut %.1f bas %.1f ; enfoncement %.2f (%s)",
				fMax,
				fMin,
				uMax,
				uMin,
				depth,
				who
			)
		else
			line ..= " | main : aucune arme"
		end
		if weaponBack then
			local depth, who = penetration(back, weaponBack, {})
			local torso = back.UpperTorso
			local fMax, fMin, uMax, uMin = extent(back, weaponBack, torso.Position)
			line ..= string.format(
				" | dos : haut %.1f bas %.1f ; enfoncement %.2f (%s)",
				uMax,
				uMin,
				depth,
				who
			)
		else
			line ..= " | dos : aucune arme"
		end
		table.insert(lines, line)
		task.wait()
	end
	return lines
end

local actions = { balises = balises, mains = mains, nettoyer = nettoyer }
local run = actions[MODE]
assert(run, "MODE inconnu : " .. MODE)
return run()
