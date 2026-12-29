--!strict
-- Forge en cinq gestes, côté joueur : relie l'écran (ui/ForgeAtelier), le corps (ForgeScene) et le serveur
-- (Forge5Ouvrir, Forge5Choisir, Forge5Valider, Forge5Finir). Le client n'envoie que des intentions ; matières, chances
-- et arme sont l'affaire du serveur. Montre aussi le travail des joueurs voisins.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ForgeAnimData = require(Shared.data.ForgeAnimData)
local ForgeGestesData = require(Shared.data.ForgeGestesData)
local ui = script.Parent.Parent.ui
local CombatPulse = require(ui.CombatPulse)
local ForgeAtelier = require(ui.ForgeAtelier)
local PageManager = require(ui.PageManager)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local ForgeScene = require(script.Parent.ForgeScene)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local VfxPool = require(script.Parent.VfxPool)

local ForgeController = {}

local CAPTURE = "forge"
local PREFIXE = "forge_"
-- Place du forgeron : devant l'enclume, assez près pour que la lame repose dessus (studs).
local DISTANCE = 1.85
local MARCHE_MAX = 1.6 -- temps laissé pour y aller (s)
local PORTEE = 20
-- S'éloigner d'autant referme l'écran ; le travail attend.
local ECART_MAX = 9
-- Caméra : de face, légèrement à droite, à hauteur de poitrine (repère du personnage).
local CAMERA_AT = Vector3.new(4.2, 1.9, -7.2)
local CAMERA_VERS = Vector3.new(0.5, -0.6, -0.9)
local CAMERA_FOV = 46
local CAMERA_TEMPS = 0.7
-- Coups de marteau d'un geste complet ; le joueur en donne le rythme, sans note ni échec.
local COUPS = 5
-- La touche Entrée qui valide un nom ne doit pas aussi lancer le geste (s).
local SAISIE_FINIE = 0.2
-- Gestes des voisins : assez proches, et pas plus que l'on ne peut en animer.
local VOISINS_MAX = 4
local VOISINS_PORTEE = 60

local ouvert = false
local occupe = false
local scene: ForgeScene.Scene? = nil
local depart: Vector3 = Vector3.zero
local arme: string? = nil -- objet reçu, à prendre en main
local ticket = 0
local coup = false -- le joueur vient d'appuyer sur « Frapper »
local jeton = 0
local vueCourante: any = nil
local contexte: InputContext? = nil
local connexions: { RBXScriptConnection } = {}
local camera: { cframe: CFrame, fov: number, sorte: Enum.CameraType }? = nil
local demarre = false

local function calme(): boolean
	return VfxPool.reducedMotion()
		or not PageManager.animationsEnabled
		or Players.LocalPlayer:GetAttribute("Acces_reduceMotion") == true
end

local function racine(): (Model?, BasePart?, Humanoid?)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or humanoid == nil or humanoid.Health <= 0 or humanoid.Sit then
		return nil, nil, nil
	end
	return if root and root:IsA("BasePart") then character else nil, root :: BasePart?, humanoid
end

-- Enclume la plus proche : mêmes étiquettes que ForgeService.
local function enclume(position: Vector3): Vector3?
	local best: Vector3?, gap = nil, PORTEE
	local function voir(at: Vector3)
		local d = (at - position).Magnitude
		if d < gap then
			best, gap = at, d
		end
	end
	for _, station in CollectionService:GetTagged("Forge") do
		if station:IsA("BasePart") then
			voir(station.Position)
		end
	end
	for _, point in CollectionService:GetTagged("PointCarte") do
		if point.Name == "enclume" and point:IsA("Attachment") then
			voir(point.WorldPosition)
		end
	end
	return best
end

-- Va se placer devant l'enclume, puis lui fait face.
local function sePlacer(root: BasePart, humanoid: Humanoid)
	local but = enclume(root.Position)
	if but == nil then
		return
	end
	local plat = Vector3.new(but.X, root.Position.Y, but.Z)
	local ecart = root.Position - plat
	if ecart.Magnitude < 0.2 then
		return
	end
	local place = plat + ecart.Unit * DISTANCE
	if (place - root.Position).Magnitude > 0.5 then
		humanoid:MoveTo(place)
		local limite = os.clock() + MARCHE_MAX
		while os.clock() < limite and (root.Position - place).Magnitude > 0.6 do
			task.wait()
		end
		humanoid:MoveTo(root.Position)
	end
	root.CFrame = CFrame.lookAt(root.Position, Vector3.new(but.X, root.Position.Y, but.Z))
end

-- Caméra de l'atelier, si la vue est dégagée ; sinon celle du joueur reste.
local function cadrer(root: BasePart, character: Model)
	local vue = Workspace.CurrentCamera
	if vue == nil or vue.CameraType == Enum.CameraType.Scriptable then
		return -- une cinématique tient déjà la caméra
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local vers = root.CFrame:PointToWorldSpace(CAMERA_VERS)
	for _, cote in { 1, -1 } do
		local at =
			root.CFrame:PointToWorldSpace(Vector3.new(CAMERA_AT.X * cote, CAMERA_AT.Y, CAMERA_AT.Z))
		if Workspace:Raycast(vers, (at - vers) * 1.05, params) == nil then
			camera = { cframe = vue.CFrame, fov = vue.FieldOfView, sorte = vue.CameraType }
			vue.CameraType = Enum.CameraType.Scriptable
			local but = { CFrame = CFrame.lookAt(at, vers), FieldOfView = CAMERA_FOV }
			if calme() then
				vue.CFrame, vue.FieldOfView = but.CFrame, but.FieldOfView
			else
				TweenService:Create(
					vue,
					TweenInfo.new(CAMERA_TEMPS, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					but
				):Play()
			end
			return
		end
	end
end

local function rendreCamera()
	local vue, avant = Workspace.CurrentCamera, camera
	camera = nil
	if vue ~= nil and avant ~= nil and vue.CameraType == Enum.CameraType.Scriptable then
		vue.CameraType = avant.sorte
		vue.FieldOfView = avant.fov
	end
end

function ForgeController.fermer()
	if not ouvert then
		return
	end
	ouvert, occupe, vueCourante = false, false, nil
	jeton += 1
	for _, connexion in connexions do
		connexion:Disconnect()
	end
	table.clear(connexions)
	if contexte ~= nil then
		contexte:Destroy()
		contexte = nil
	end
	if scene ~= nil then
		ForgeScene.arreter(scene.character)
		scene = nil
	end
	ForgeAtelier.fermer()
	rendreCamera()
	PageManager.release(CAPTURE)
end

local ERREURS: { [string]: boolean } = {
	matieres = true,
	trop_loin = true,
	trop_tot = true,
	sac_plein = true,
	in_trade = true,
	nom_invalide = true,
	nom_refuse = true,
	nom_trop_tot = true,
	filtre = true,
}
local function erreur(raison: any): string
	return ForgeAtelier.texte(
		if type(raison) == "string" and ERREURS[raison]
			then "forge5_err_" .. raison
			else "forge5_err_autre"
	)
end

-- Chaleur du métal pendant qu'on réfléchit à cette étape.
local function chaleurDe(vue: any): number
	local chauffe = vue.decisions.chauffe
	if
		vue.etape == "choisir"
		or vue.etape == "chauffer"
		or vue.etape == "finir"
		or chauffe == nil
	then
		return 0
	end
	local pleine = ForgeGestesData.chaleurs[chauffe] or 0.6
	return if vue.etape == "frapper" then pleine else math.max(0.45, pleine * 0.75)
end

local function installer(vue: any, suivant: boolean?)
	vueCourante = vue
	ticket = vue.ticket
	ForgeAtelier.montrer(vue, suivant)
	if scene ~= nil then
		ForgeScene.chauffer(scene, chaleurDe(vue), 3)
		if scene.geste ~= vue.etape then
			ForgeScene.attendre(scene, vue.etape)
		end
	end
end

-- Joue le geste d'une étape pendant `duree` secondes, puis rend la main.
local function jouer(etape: string, duree: number, decisions: any): boolean
	local active, mien = scene, jeton
	if active == nil then
		return false
	end
	local simple = calme()
	local coups = etape == "frapper" and not simple
	ForgeAtelier.regarder(etape, coups)
	if etape == "chauffer" then
		ForgeScene.chauffer(active, ForgeGestesData.chaleurs[decisions.chauffe] or 0.6, duree * 0.8)
	elseif etape == "frapper" then
		ForgeScene.chauffer(active, math.max(0.45, active.chaleur * 0.75), duree)
	end
	if simple then
		ForgeScene.tour(active, etape, 1)
		task.wait(duree * ForgeGestesData.PART_MINIMALE + 0.2)
		return jeton == mien
	end
	local geste = ForgeAnimData.gestes[etape]
	local tour = geste.duree - (geste.boucle or 0)
	local fin = os.clock() + duree
	if coups then
		-- Entre deux coups, le marteau attend le joueur un court instant, puis tombe tout seul.
		local vitesse = math.max(1, COUPS * tour / duree)
		local attente = math.max(0, duree - COUPS * tour / vitesse) / COUPS
		for _ = 1, COUPS do
			coup = false
			if not ForgeScene.tour(active, etape, vitesse) or jeton ~= mien then
				return false
			end
			local limite = os.clock() + attente
			while not coup and os.clock() < limite do
				task.wait()
			end
		end
		return jeton == mien
	end
	local tours = math.max(1, math.floor(duree / tour + 0.5))
	local vitesse = math.clamp(tours * tour / duree, 0.7, 3)
	for _ = 1, tours do
		if not ForgeScene.tour(active, etape, vitesse) or jeton ~= mien then
			return false
		end
	end
	if fin > os.clock() then
		task.wait(fin - os.clock())
	end
	return jeton == mien
end

local function demander(remote: string, ...: any): any
	occupe = true
	local mien = jeton
	local ok, reponse = RemoteClient.invoke(remote, ...)
	if jeton ~= mien then
		return nil -- l'écran a été fermé pendant l'attente
	end
	occupe = false
	if not ok then
		ForgeAtelier.dire(erreur(nil), true)
		return nil
	end
	return reponse
end

local function choisir(rubrique: string, choix: string)
	if occupe then
		return
	end
	local reponse = demander("Forge5Choisir", rubrique, choix)
	if reponse == nil then
		return
	end
	if reponse.vue ~= nil then
		installer(reponse.vue, reponse.ok)
	end
	if not reponse.ok then
		ForgeAtelier.dire(erreur(reponse.raison), true)
	end
end

local function valider()
	if occupe or vueCourante == nil then
		return
	end
	local reponse = demander("Forge5Valider", vueCourante.etape)
	if reponse == nil then
		return
	end
	if reponse.ok then
		occupe = true
		if reponse.juste ~= nil then
			ForgeAtelier.dire(
				ForgeAtelier.texte(
					if reponse.juste then "forge5_juste" else "forge5_non_" .. reponse.geste
				),
				not reponse.juste
			)
		end
		if jouer(reponse.geste, reponse.duree, reponse.vue.decisions) then
			occupe = false
			installer(reponse.vue)
		end
		return
	end
	if reponse.vue ~= nil then
		installer(reponse.vue)
	end
	ForgeAtelier.dire(erreur(reponse.raison), true)
end

local function nommer(sorte: string, texte: string)
	if occupe or vueCourante == nil then
		return
	end
	local vue = vueCourante
	local reponse = demander("Forge5Finir", ticket, sorte, texte)
	if reponse == nil then
		return
	end
	if not reponse.ok then
		if reponse.vue ~= nil and reponse.vue.etape ~= vue.etape then
			installer(reponse.vue)
		else
			ForgeAtelier.renommer()
		end
		ForgeAtelier.dire(erreur(reponse.raison), true)
		return
	end
	-- L'arme est déjà dans le sac : fermer maintenant ne la ferait pas perdre.
	arme = reponse.itemId
	occupe = true
	local duree = ForgeGestesData.gestes.finir / vue.vitesse
	if not jouer("finir", duree * 0.7, vue.decisions) then
		return
	end
	occupe = false
	if scene ~= nil then
		ForgeScene.attendre(scene, "montrer")
		pcall(SfxController.custom, ForgeGestesData.sons.terminee, nil, true)
	end
	ForgeAtelier.resultat(reponse)
end

-- Tout reposer et rechoisir : rien n'a été pris.
local function recommencer()
	if occupe or vueCourante == nil then
		return
	end
	if demander("Forge5Ouvrir", "abandonner") == nil then
		return
	end
	local reponse = demander("Forge5Ouvrir", "ouvrir")
	if reponse == nil then
		return
	end
	if not reponse.ok then
		ForgeAtelier.dire(erreur(reponse.raison), true)
		return
	end
	installer(reponse.vue)
end

local function equiper()
	local id = arme
	if id ~= nil then
		arme = nil
		task.spawn(RemoteClient.invoke, "EquipWeapon", id)
	end
	ForgeController.fermer()
end

-- Clavier et manette : mêmes gestes qu'au doigt. Ce contexte garde ses touches pour lui tant que l'écran est ouvert.
local function brancherTouches()
	local context = Instance.new("InputContext")
	context.Name = "Forge"
	context.Priority = 3000
	context.Sink = true
	local function action(name: string, keys: { Enum.KeyCode }, faire: () -> ())
		local input = Instance.new("InputAction")
		input.Name = name
		input.Type = Enum.InputActionType.Bool
		input.Parent = context
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.Name = key.Name
			binding.KeyCode = key
			binding.Parent = input
		end
		input.Pressed:Connect(faire)
	end
	local chiffres = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
	}
	for rang = 1, ForgeAtelier.TOUCHES do
		action("carte" .. rang, { chiffres[rang] }, function()
			if not occupe then
				ForgeAtelier.carte(rang)
			end
		end)
	end
	action(
		"geste",
		{ Enum.KeyCode.Return, Enum.KeyCode.Space, Enum.KeyCode.ButtonX },
		ForgeAtelier.geste
	)
	action("avant", { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, function()
		ForgeAtelier.onglet(-1)
	end)
	action("apres", { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 }, function()
		ForgeAtelier.onglet(1)
	end)
	action("quitter", { Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB }, ForgeController.fermer)
	context.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")
	contexte = context
end

-- Ouvre la forge en cinq gestes. Le joueur doit être devant une enclume ; le serveur le vérifie.
function ForgeController.ouvrir()
	if ouvert then
		return
	end
	local character, root, humanoid = racine()
	if character == nil or root == nil or humanoid == nil or CombatPulse.active() then
		return
	end
	ouvert, occupe = true, true
	jeton += 1
	local mien = jeton
	PageManager.capture(CAPTURE, ForgeController.fermer)
	ForgeAtelier.ouvrir({
		choisir = choisir,
		valider = valider,
		nommer = nommer,
		frapper = function()
			coup = true
		end,
		quitter = ForgeController.fermer,
		recommencer = recommencer,
		equiper = equiper,
	})
	brancherTouches()
	table.insert(connexions, humanoid.Died:Connect(ForgeController.fermer))
	-- Pendant qu'on écrit un nom, les touches sont des lettres.
	table.insert(
		connexions,
		UserInputService.TextBoxFocused:Connect(function()
			if contexte ~= nil then
				contexte.Enabled = false
			end
		end)
	)
	table.insert(
		connexions,
		UserInputService.TextBoxFocusReleased:Connect(function()
			task.delay(SAISIE_FINIE, function()
				if
					contexte ~= nil
					and jeton == mien
					and UserInputService:GetFocusedTextBox() == nil
				then
					contexte.Enabled = true
				end
			end)
		end)
	)
	local reponse = demander("Forge5Ouvrir", "ouvrir")
	if jeton ~= mien then
		return
	end
	if reponse == nil or not reponse.ok then
		ForgeAtelier.dire(erreur(if reponse then reponse.raison else nil), true)
		task.delay(2.5, function()
			if jeton == mien then
				ForgeController.fermer()
			end
		end)
		return
	end
	occupe = true
	sePlacer(root, humanoid)
	if jeton ~= mien then
		return
	end
	occupe = false
	depart = root.Position
	cadrer(root, character)
	scene = ForgeScene.ouvrir(character, true, chaleurDe(reponse.vue), calme())
	installer(reponse.vue)
	if reponse.raison ~= nil then
		ForgeAtelier.dire(erreur(reponse.raison), true)
	elseif reponse.reprise then
		ForgeAtelier.dire(ForgeAtelier.texte("forge5_reprise"))
	end
	-- S'éloigner referme l'écran ; le brouillon attend dans le profil.
	task.spawn(function()
		while jeton == mien do
			if (root.Position - depart).Magnitude > ECART_MAX then
				ForgeController.fermer()
			end
			task.wait(0.5)
		end
	end)
end

function ForgeController.estOuvert(): boolean
	return ouvert
end

---------------------------------------------------------------------------------------------------
-- Les autres joueurs : on les voit travailler (GesturePlayed, envoyé par le serveur).

local travaux: { [Model]: number } = {}

local function cesser(character: Model)
	travaux[character] = nil
	ForgeScene.arreter(character)
end

local function voisin(payload: any)
	if
		type(payload) ~= "table"
		or type(payload.userId) ~= "number"
		or type(payload.id) ~= "string"
	then
		return
	end
	local player = Players:GetPlayerByUserId(payload.userId)
	local character = player and player.Character
	if character == nil or player == Players.LocalPlayer then
		return
	end
	if payload.id == "stop" then
		if travaux[character] ~= nil then
			cesser(character)
		end
		return
	end
	if string.sub(payload.id, 1, #PREFIXE) ~= PREFIXE then
		return
	end
	local etape = string.sub(payload.id, #PREFIXE + 1)
	local geste = ForgeAnimData.gestes[etape]
	local vue = Workspace.CurrentCamera
	local root = character:FindFirstChild("HumanoidRootPart")
	if geste == nil or vue == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local count = 0
	for _ in travaux do
		count += 1
	end
	local loin = (root.Position - vue.CFrame.Position).Magnitude > VOISINS_PORTEE
	if loin or (travaux[character] == nil and count >= VOISINS_MAX) then
		return
	end
	local numero = (travaux[character] or 0) + 1
	travaux[character] = numero
	local chaud = etape == "chauffer" or etape == "frapper" or etape == "tremper"
	local autre = ForgeScene.active(character) or ForgeScene.ouvrir(character, false, 0, calme())
	ForgeScene.chauffer(autre, if chaud then 0.66 else 0, 2)
	task.spawn(function()
		local tour = geste.duree - (geste.boucle or 0)
		for _ = 1, math.max(1, math.floor(ForgeGestesData.gestes[etape] / tour)) do
			if travaux[character] ~= numero or not ForgeScene.tour(autre, etape, 1) then
				break
			end
		end
		if travaux[character] == numero then
			cesser(character)
		end
	end)
end

function ForgeController.start()
	if demarre then
		return
	end
	demarre = true
	AnimPlayer.start()
	CombatPulse.start()
	-- Un coup reçu : on lâche tout, le travail attend.
	CombatPulse.onHit(ForgeController.fermer)
	CombatPulse.onDeath(ForgeController.fermer)
	task.spawn(function()
		RemoteClient.listen("GesturePlayed", voisin)
	end)
end

return ForgeController
