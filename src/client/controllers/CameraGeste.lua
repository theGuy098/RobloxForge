--!strict
-- La caméra des gestes d'ouverture : elle glisse vers les yeux du personnage, puis revient exactement où elle était.
-- Un seul propriétaire à la fois ; la règle (prendre, rendre, céder) est dans logic/PossessionCamera, testée hors jeu.
-- Ce module ne fait qu'obéir : il note CameraType et CFrame avant de les toucher et les rend à la fin, sur un coup, à la
-- mort, à la réapparition et après une erreur. Drapeau : `marqueAvantBras`.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PossessionCamera = require(Shared.logic.PossessionCamera)
local ui = script.Parent.Parent.ui
local HeldObjects = require(ui.HeldObjects)
local PageManager = require(ui.PageManager)

local CameraGeste = {}

local ETAPE = "CameraGeste"
-- Après la caméra de Roblox (elle efface le corps vu de près) et après les secousses, inutiles en vue rapprochée.
local PRIORITE = Enum.RenderPriority.Camera.Value + 2
-- Au-delà, ce n'est plus notre caméra : une autre scène l'a déplacée (studs, et cosinus de l'angle).
local ECART_MAX, ANGLE_MIN = 1.5, 0.97
-- Le monde s'assombrit d'un quart pendant que la marque s'allume, puis la page ou la roue prend le relais.
local SOMBRE = 0.25
local ECLAIRCIR = 0.18

type Notes = {
	camera: Camera,
	sorte: Enum.CameraType,
	cframe: CFrame,
	racine: Vector3, -- où était le personnage : s'il a bougé, la caméra rendue le suit
	membres: { [BasePart]: { genre: string, avant: number } },
}

local possession = PossessionCamera.creer()
local vue: PossessionCamera.Vue? = nil
local personnage: Model? = nil
local notes: Notes? = nil
local derniere: CFrame? = nil
local arrivee = 0 -- instant où la caméra atteint les yeux
local marge = 0.1 -- durée de l'avancée finale (s)
local voile: ColorCorrectionEffect? = nil
local clairDepuis: number? = nil
local lie = false

local function membre(corps: Model, nom: string): BasePart?
	local part = corps:FindFirstChild(nom)
	return if part ~= nil and part:IsA("BasePart") then part else nil
end

-- Une autre scène a-t-elle besoin de la caméra ?
local function sceneEnCours(): boolean
	local joueur = Players.LocalPlayer
	if joueur:GetAttribute("CinematicPlaying") == true or PageManager.current() == "dialogue" then
		return true
	end
	local playerGui = joueur:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return true
	end
	if playerGui:FindFirstChild("Cinematic") ~= nil then
		return true
	end
	local titre = playerGui:FindFirstChild("MainMenu")
	return titre ~= nil and titre:IsA("ScreenGui") and titre.Enabled
end

local function vivant(): boolean
	local corps = personnage
	if corps == nil or corps.Parent == nil or Players.LocalPlayer.Character ~= corps then
		return false
	end
	local humanoid = corps:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil
		and humanoid.Health > 0
		and membre(corps, "HumanoidRootPart") ~= nil
		and membre(corps, "Head") ~= nil
end

---------------------------------------------------------------------------------------------------
-- Corps vu de l'intérieur : bras visibles ; tête, cheveux et chapeau effacés, pour ce joueur seulement.

local BRAS = { "UpperArm", "LowerArm", "Hand", "Leg", "Foot" }

local function genre(part: BasePart, corps: Model, tete: BasePart, echelle: number): string
	if part == tete then
		return "tete"
	end
	if part.Parent == corps then
		for _, nom in BRAS do
			if string.find(part.Name, nom, 1, true) then
				return "bras"
			end
		end
		return "buste"
	end
	local accessoire = part:FindFirstAncestorWhichIsA("Accessory")
	if accessoire ~= nil then
		-- Une manche (vêtement à calques) reste avec le bras ; tout le reste est chapeau, cheveux, épaules, dos.
		return if part:FindFirstChildWhichIsA("WrapLayer") ~= nil
				and accessoire.AccessoryType ~= Enum.AccessoryType.Hair
			then "bras"
			else "tete"
	end
	-- Pièce d'armure ou objet soudé : un casque est près de la tête.
	return if (part.Position - tete.Position).Magnitude < 1.3 * echelle then "tete" else "bras"
end

local function noterMembres(corps: Model): { [BasePart]: { genre: string, avant: number } }
	local liste: { [BasePart]: { genre: string, avant: number } } = {}
	local tete = membre(corps, "Head") :: BasePart
	local echelle = HeldObjects.scale(corps)
	for _, piece in corps:GetDescendants() do
		if piece:IsA("BasePart") and piece.Name ~= "HumanoidRootPart" then
			liste[piece] = {
				genre = genre(piece, corps, tete, echelle),
				avant = piece.LocalTransparencyModifier,
			}
		end
	end
	return liste
end

local function montrerCorps(n: Notes, distance: number, echelle: number)
	local d = distance / echelle
	local tete = PossessionCamera.efface(d, PossessionCamera.TETE_CACHEE)
	local buste = if vue ~= nil and vue.cible == "marque"
		then PossessionCamera.efface(d, PossessionCamera.BUSTE_CACHE)
		else 0
	for part, note in n.membres do
		local voulu = if note.genre == "tete"
			then tete
			elseif note.genre == "buste" then buste
			else 0
		if part.LocalTransparencyModifier ~= voulu then
			part.LocalTransparencyModifier = voulu
		end
	end
end

local function rendreCorps(n: Notes)
	for part, note in n.membres do
		part.LocalTransparencyModifier = note.avant
	end
end

---------------------------------------------------------------------------------------------------
-- Voile

local function assombrir(k: number)
	if k <= 0 then
		if voile ~= nil then
			voile:Destroy()
			voile = nil
		end
		return
	end
	if voile == nil then
		local effet = Instance.new("ColorCorrectionEffect")
		effet.Name = "VoileMarque"
		effet.Parent = Lighting
		voile = effet
	end
	local clarte = 1 - SOMBRE * k;
	(voile :: ColorCorrectionEffect).TintColor = Color3.new(clarte, clarte, clarte)
end

---------------------------------------------------------------------------------------------------
-- Une image

local function cibleDe(corps: Model, v: PossessionCamera.Vue): Vector3?
	if v.cible == "marque" then
		local bras = membre(corps, "LeftLowerArm")
		return if bras then bras.Position else nil
	end
	local droite, gauche = membre(corps, "RightHand"), membre(corps, "LeftHand")
	return if droite and gauche then (droite.Position + gauche.Position) / 2 else nil
end

local function but(corps: Model, v: PossessionCamera.Vue, cible: Vector3, a: number): CFrame
	local racine = membre(corps, "HumanoidRootPart") :: BasePart
	local tete = membre(corps, "Head") :: BasePart
	-- `vector` et Vector3 sont le même type dans Roblox.
	local oeil, regard = PossessionCamera.cadrer(
		tete.Position :: any,
		racine.CFrame.LookVector :: any,
		racine.CFrame.UpVector :: any,
		cible :: any,
		HeldObjects.scale(corps),
		v,
		a
	)
	return CFrame.lookAlong(oeil :: any, regard :: any)
end

-- Caméra du joueur, là où elle serait s'il n'avait rien ouvert.
local function origine(n: Notes): CFrame
	local racine = personnage and membre(personnage, "HumanoidRootPart")
	return if racine then n.cframe + (racine.Position - n.racine) else n.cframe
end

local function delier()
	if lie then
		lie = false
		RunService:UnbindFromRenderStep(ETAPE)
	end
end

-- Rend tout. Chaque étape est protégée : une erreur sur l'une ne prive pas des autres.
local function rendre()
	local n = notes
	notes, derniere = nil, nil
	clairDepuis = nil
	pcall(assombrir, 0)
	if n == nil then
		return
	end
	pcall(rendreCorps, n)
	pcall(function()
		n.camera.CFrame = origine(n)
	end)
	pcall(function()
		-- Scriptable noté : une autre scène aurait laissé la caméra figée ; on ne la rend jamais ainsi.
		n.camera.CameraType = if n.sorte == Enum.CameraType.Scriptable
			then Enum.CameraType.Custom
			else n.sorte
	end)
end

local function chezNous(camera: Camera): boolean
	local n, posee = notes, derniere
	if n == nil or posee == nil then
		return true
	end
	local ici = camera.CFrame
	return camera == n.camera
		and (ici.Position - posee.Position).Magnitude < ECART_MAX
		and ici.LookVector:Dot(posee.LookVector) > ANGLE_MIN
end

local function image()
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local action = PossessionCamera.pas(possession, now, {
		cinematique = sceneEnCours(),
		scriptable = camera.CameraType == Enum.CameraType.Scriptable,
		chezNous = chezNous(camera),
		vivant = vivant(),
	})
	if action == "rendre" then
		rendre()
	elseif action == "ceder" then
		-- La caméra est à quelqu'un d'autre : on lui laisse, mais le corps et la lumière redeviennent normaux.
		if notes ~= nil then
			rendreCorps(notes)
		end
		assombrir(0)
	elseif action == "prendre" then
		local corps = personnage :: Model
		notes = {
			camera = camera,
			sorte = camera.CameraType,
			cframe = camera.CFrame,
			racine = (membre(corps, "HumanoidRootPart") :: BasePart).Position,
			membres = noterMembres(corps),
		}
		derniere = camera.CFrame
		arrivee = now + possession.duree
		camera.CameraType = Enum.CameraType.Scriptable
	elseif action == "ecrire" then
		local corps, v, n = personnage :: Model, vue :: PossessionCamera.Vue, notes :: Notes
		local cible = cibleDe(corps, v)
		if cible ~= nil then
			local vers = but(corps, v, cible, math.clamp((now - arrivee) / marge, 0, 1))
			local pose = origine(n):Lerp(vers, possession.k)
			camera.CFrame = pose
			camera.Focus = CFrame.new(cible)
			derniere = pose
			local tete = membre(corps, "Head") :: BasePart
			montrerCorps(n, (pose.Position - tete.Position).Magnitude, HeldObjects.scale(corps))
		end
		local clair = if clairDepuis then (now - clairDepuis) / ECLAIRCIR else 0
		assombrir(possession.k * (1 - math.clamp(clair, 0, 1)))
	end
	if possession.phase == "libre" then
		delier()
	end
end

---------------------------------------------------------------------------------------------------
-- Commandes

-- Coup reçu, mort, erreur : la caméra est rendue dans cette image.
function CameraGeste.couper()
	if PossessionCamera.couper(possession) == "rendre" then
		rendre()
	end
	if possession.phase == "libre" then
		delier()
	end
end

-- Fermeture normale : retour doux.
function CameraGeste.relacher()
	PossessionCamera.relacher(possession, os.clock())
end

-- La page ou la roue s'affiche : son propre voile remplace le nôtre.
function CameraGeste.eclaircir()
	if clairDepuis == nil then
		clairDepuis = os.clock()
	end
end

-- Envoie la caméra vers les yeux de `corps`. Renvoie false si elle ne partira pas (scène en cours, vue de face) : le
-- geste se joue alors sans elle.
function CameraGeste.demander(corps: Model, v: PossessionCamera.Vue, duree: number): boolean
	local camera = Workspace.CurrentCamera
	local racine = membre(corps, "HumanoidRootPart")
	if camera == nil or racine == nil or GuiService.ReducedMotionEnabled or sceneEnCours() then
		return false
	end
	local tenue = PossessionCamera.tenue(possession)
	if not tenue then
		if
			camera.CameraType == Enum.CameraType.Scriptable
			or not PossessionCamera.accessible(
				camera.CFrame.LookVector :: any,
				racine.CFrame.LookVector :: any
			)
		then
			return false
		end
	elseif corps ~= personnage then
		CameraGeste.couper()
	end
	personnage, vue = corps, v
	clairDepuis = nil
	marge = math.max(0.05, duree - v.fin)
	PossessionCamera.demander(possession, os.clock(), v.debut, v.fin - v.debut)
	arrivee = os.clock() + v.fin
	if not lie then
		lie = true
		RunService:BindToRenderStep(ETAPE, PRIORITE, function(_: number)
			local ok, message = pcall(image :: () -> any)
			if not ok then
				warn(`[RobloxForge] CameraGeste : {message}`)
				CameraGeste.couper()
			end
			return
		end)
	end
	return true
end

-- Où tombera `point` (monde) sur l'écran quand la caméra sera arrivée ; nil si elle ne bouge pas.
function CameraGeste.projeter(point: Vector3, corps: Model, tete: Vector3): Vector2?
	local camera, v = Workspace.CurrentCamera, vue
	local racine = membre(corps, "HumanoidRootPart")
	if possession.phase ~= "tenue" and possession.phase ~= "attente" then
		return nil
	end
	if camera == nil or v == nil or racine == nil then
		return nil
	end
	local oeil, regard = PossessionCamera.cadrer(
		tete :: any,
		racine.CFrame.LookVector :: any,
		racine.CFrame.UpVector :: any,
		point :: any,
		HeldObjects.scale(corps),
		v,
		1
	)
	local x, y = PossessionCamera.projeter(
		point :: any,
		oeil,
		regard,
		camera.FieldOfView,
		camera.ViewportSize.X,
		camera.ViewportSize.Y
	)
	return if x ~= nil and y ~= nil then Vector2.new(x, y) else nil
end

local demarre = false
function CameraGeste.start()
	if demarre then
		return
	end
	demarre = true
	-- Réapparition : l'ancien corps s'en va, la caméra n'attend pas l'image suivante.
	Players.LocalPlayer.CharacterRemoving:Connect(CameraGeste.couper)
end

return CameraGeste
