--!strict
-- L'ouverture chez le joueur : relie logic/OuvertureScene (la conduite) au serveur, à l'écran (ui/OuvertureEcran),
-- au décor (OuvertureDecor), à la caméra, aux commandes et au ciel. Tout ce qui est pris est rendu par `restaurer`,
-- quelle que soit la sortie. Drapeau : ServerConfig.features.ouverture.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CameraPath = require(Shared.logic.CameraPath)
local Ouverture = require(Shared.logic.Ouverture)
local OuvertureScene = require(Shared.logic.OuvertureScene)
local Data = require(Shared.data.OuvertureData)
local Strings = require(Shared.data.Strings)
local OuvertureEcran = require(script.Parent.Parent.ui.OuvertureEcran)
local PageManager = require(script.Parent.Parent.ui.PageManager)
local CielFenduController = require(script.Parent.CielFenduController)
local OuvertureDecor = require(script.Parent.OuvertureDecor)
local QualityController = require(script.Parent.QualitySafe)
local RemoteClient = require(script.Parent.RemoteClient)
local VfxPool = require(script.Parent.VfxPool)

local OuvertureController = {}

local RENDER_NAME = "OrrevaneOuverture"
local PRIORITY = Enum.RenderPriority.Camera.Value + 2
local MENU = "MainMenu"
-- Gardés pendant la scène : les nôtres et le bâton de marche de Roblox.
local KEPT = { Ouverture = true, OuvertureTextes = true, TouchGui = true }

local started = false
local scene: any = nil

local function character(): (any, any)
	local model = Players.LocalPlayer.Character
	if model == nil then
		return nil, nil
	end
	return model:FindFirstChild("HumanoidRootPart"), model:FindFirstChildOfClass("Humanoid")
end

local function sol(x: number, z: number): number
	local hit = Workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -3000, 0))
	return if hit ~= nil then hit.Position.Y else -1e6
end

-- Commandes du moteur (bâton, clavier, saut). Remplaçable : les essais n'ont pas de PlayerModule.
function OuvertureController.commandes(actives: boolean)
	local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local module = if scripts ~= nil then scripts:FindFirstChild("PlayerModule") else nil
	if module ~= nil then
		local controls = (require :: any)(module):GetControls()
		if actives then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end

local function jouerSon(nom: string, position: Vector3?)
	-- Muet si le son de la balade n'est pas démarré ou si l'événement n'est pas déclaré.
	pcall(function()
		(require(script.Parent.AudioBaladeController) :: any).event(nom, position)
	end)
end

local function creerHote(): any
	local hote = {} :: any
	local depart: any, lieux: any, decor: any = nil, {}, nil
	local annulations: { () -> () } = {}
	local touche, frappe, tient = false, false, false
	local action: string? = nil
	local chemin: any = nil
	local filme = false
	local secousse = 0
	local secousseDuree = 0
	local heure: { de: number, vers: number, age: number, sur: number }? = nil
	local ciel: { age: number, sur: number }? = nil
	local esquive, repos = 0, 0
	local direction = Vector3.zero
	local heureAvant = 0

	local function defaire(f: () -> ())
		table.insert(annulations, f)
	end

	local function presser(quoi: string?)
		if quoi == "frapper" then
			frappe = true
		elseif quoi == "esquiver" then
			local root, humanoid = character()
			if root ~= nil and repos <= 0 then
				local vers = if humanoid ~= nil then humanoid.MoveDirection else Vector3.zero
				direction = if vers.Magnitude > 0.1 then vers.Unit else root.CFrame.LookVector
				esquive, repos = Data.esquive.duree, Data.esquive.repos
			end
		else
			touche, tient = true, true
		end
	end

	local function actionDe(input: InputObject): string?
		for nom, codes in Data.touches do
			if table.find(codes, input.KeyCode.Name) ~= nil then
				return nom
			end
		end
		return nil
	end

	local function heureA(valeur: number)
		local h = valeur % 24
		-- AtmosphereController réécrit l'heure : cet attribut la lui impose.
		Lighting:SetAttribute("EssaiHeure", h)
		Lighting.ClockTime = h
	end

	local function rendreCamera()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local _, humanoid = character()
		if humanoid ~= nil then
			camera.CameraSubject = humanoid
		end
		camera.CameraType = Enum.CameraType.Custom
		filme = false
	end

	local ecran: { [string]: (repere: any) -> () } = {
		ciel_entier = function()
			ciel = nil
			CielFenduController.setGrowth(0)
		end,
		ciel_se_fend = function(repere)
			ciel = { age = 0, sur = repere.sur or 1 }
		end,
		secousse = function(repere)
			secousse, secousseDuree = repere.sur or 1, repere.sur or 1
		end,
		eclair_or = function(repere)
			OuvertureEcran.lueurDoree(Data.eclair, repere.sur or 1)
		end,
		lever_noir = function(repere)
			OuvertureEcran.voiler(0, repere.sur or 1)
		end,
		tomber_noir = function(repere)
			OuvertureEcran.voiler(1, repere.sur or 1)
		end,
	}

	function hote.envoyer(message: string, valeur: string?)
		RemoteClient.fire("OuvertureGeste", message, valeur)
	end

	function hote.avertir(message: string)
		warn("[RobloxForge] ouverture : " .. message)
	end

	function hote.calme(): boolean
		return VfxPool.reducedMotion()
	end

	function hote.ouvrir(recu: any, etat: any)
		depart, lieux = recu, {}
		for id, at in recu.lieux do
			lieux[id] = { x = at[1], y = at[2], z = at[3], lacet = at[4] }
		end
		for id in Data.lieux do
			assert(lieux[id] ~= nil, "lieu manquant : " .. id)
		end
		touche, frappe, tient, action, chemin = false, false, false, nil, nil
		secousse, esquive, repos, heure, ciel = 0, 0, 0, nil, nil

		local player = Players.LocalPlayer
		local gui = player:WaitForChild("PlayerGui", 5) :: Instance
		OuvertureEcran.ouvrir()
		defaire(OuvertureEcran.fermer)
		player:SetAttribute("CinematicPlaying", true)
		defaire(function()
			player:SetAttribute("CinematicPlaying", nil)
		end)

		-- Combat, pages, roues, raccourcis et boutons du doigt : rien ne répond pendant la scène.
		PageManager.lock("ouverture")
		defaire(function()
			PageManager.unlock("ouverture")
		end)

		local masques: { ScreenGui } = {}
		local veilles: { RBXScriptConnection } = {}
		local function masquer(child: Instance)
			if child:IsA("ScreenGui") and not KEPT[child.Name] and child.Enabled then
				child.Enabled = false
				table.insert(masques, child)
				-- Certains panneaux se rallument seuls à chaque image ou à chaque avis : ils restent éteints.
				table.insert(
					veilles,
					child:GetPropertyChangedSignal("Enabled"):Connect(function()
						if child.Enabled then
							child.Enabled = false
						end
					end)
				)
			end
		end
		for _, child in gui:GetChildren() do
			masquer(child)
		end
		local ajout = gui.ChildAdded:Connect(masquer)
		defaire(function()
			ajout:Disconnect()
			for _, veille in veilles do
				veille:Disconnect()
			end
			for _, masque in masques do
				masque.Enabled = true
			end
		end)

		local invites = ProximityPromptService.Enabled
		ProximityPromptService.Enabled = false
		defaire(function()
			ProximityPromptService.Enabled = invites
		end)
		defaire(function()
			OuvertureController.commandes(true)
		end)

		local camera = Workspace.CurrentCamera :: Camera
		local champ = camera.FieldOfView
		defaire(function()
			rendreCamera()
			camera.FieldOfView = champ
			local _, humanoid = character()
			if humanoid ~= nil then
				humanoid.CameraOffset = Vector3.zero
			end
		end)

		heureAvant = Lighting.ClockTime
		local forcee = Lighting:GetAttribute("EssaiHeure")
		defaire(function()
			Lighting:SetAttribute("EssaiHeure", forcee)
			Lighting.ClockTime = heureAvant
		end)
		defaire(function()
			CielFenduController.setGrowth(nil)
		end)

		local debut = UserInputService.InputBegan:Connect(
			function(input: InputObject, processed: boolean)
				if processed then
					return
				end
				local quoi = actionDe(input)
				if quoi == nil and input.UserInputType == Enum.UserInputType.MouseButton1 then
					quoi = "frapper"
				end
				if quoi ~= nil then
					presser(quoi)
				end
			end
		)
		local fin = UserInputService.InputEnded:Connect(function(input: InputObject)
			if actionDe(input) == "agir" then
				tient = false
			end
		end)
		defaire(function()
			debut:Disconnect()
			fin:Disconnect()
		end)

		local ok, palier = pcall(function(): any
			return QualityController.current()
		end)
		decor = OuvertureDecor.nouveau({
			lieux = recu.lieux,
			points = recu.points or {},
			palier = if ok and type(palier) == "string" then palier else "bas",
			vueOr = OuvertureEcran.vueOr(),
		})
		defaire(decor.detruire)

		if recu.rejouee then
			OuvertureEcran.coin("ouv_passer", function()
				scene.passer()
			end)
		else
			local function bouton(calme: boolean)
				OuvertureEcran.coin(if calme then "ouv_calme_oui" else "ouv_calme", function()
					local nouveau = scene.basculerCalme()
					if nouveau ~= nil then
						bouton(nouveau)
					end
				end)
			end
			bouton(etat.calme)
		end
	end

	function hote.entree(_etat: any): any
		local root = character()
		local entree = {
			pret = root ~= nil and game:IsLoaded(),
			proche = function(id: string, rayon: number): boolean
				local at = lieux[id]
				if root == nil or at == nil then
					return false
				end
				local ici = root.Position
				return math.sqrt((ici.X - at.x) ^ 2 + (ici.Z - at.z) ^ 2) <= rayon
			end,
			touche = touche,
			tient = tient,
			frappe = frappe,
		}
		touche, frappe = false, false
		return entree
	end

	function hote.rubans(ids: { string }, choisir: (id: string) -> ())
		OuvertureEcran.rubans(ids, choisir)
	end

	function hote.temps(temps: any, etat: any)
		OuvertureEcran.cacherGeste()
		action, tient, touche, frappe = nil, false, false, false
		chemin = if temps.camera ~= nil
			then Ouverture.trajectoire(temps, lieux, etat.calme, sol)
			else nil
		if chemin == nil and filme then
			rendreCamera()
		end
		if etat.index == 2 and not depart.rejouee then
			OuvertureEcran.coin(nil)
		end
		OuvertureController.commandes(Ouverture.marche(temps))
	end

	function hote.repere(repere: any, _temps: any, etat: any)
		if repere.heure ~= nil then
			if repere.sur ~= nil then
				local de = Lighting.ClockTime
				heure = { de = de, vers = repere.heure, age = 0, sur = repere.sur }
			else
				heure = nil
				heureA(repere.heure)
			end
		elseif repere.son ~= nil then
			local at = if repere.lieu ~= nil then lieux[repere.lieu] else nil
			jouerSon(repere.son, if at ~= nil then Vector3.new(at.x, at.y + 6, at.z) else nil)
		elseif repere.texte ~= nil then
			local texte: string
			if repere.style == "compte" then
				local total, rang = Ouverture.compte(depart.compte, Strings.getLanguage())
				texte = if total ~= nil
					then OuvertureEcran.lire(repere.texte, total, rang)
					else OuvertureEcran.lire("ouv_compte_seul")
			else
				texte = OuvertureEcran.lire(repere.texte)
			end
			local qui = if repere.qui ~= nil then OuvertureEcran.lire(repere.qui) else nil
			OuvertureEcran.texte(repere.style or "phrase", texte, repere.hold or 4, qui)
		elseif repere.indice ~= nil then
			local geste = Data.gestes[repere.indice]
			action = geste.action
			local codes = if geste.action ~= nil then Data.touches[geste.action] else nil
			OuvertureEcran.geste({
				texte = OuvertureEcran.lire(geste.texte),
				touche = geste.touche or (if codes ~= nil then codes[1] else nil),
				bouton = geste.bouton,
				tenir = geste.tenir,
				presse = function()
					presser(action)
				end,
				relache = function()
					tient = false
				end,
			}, if geste.bouton then nil else Data.gesteSecondes)
			OuvertureEcran.avancement(Ouverture.avancement(etat))
		elseif repere.effet ~= nil then
			local sienne = ecran[repere.effet]
			if sienne ~= nil then
				sienne(repere)
			else
				decor.effet(repere)
			end
		end
	end

	function hote.reussi(_temps: any, _etat: any)
		OuvertureEcran.cacherGeste()
		tient = false
	end

	function hote.image(dt: number, etat: any)
		local camera = Workspace.CurrentCamera :: Camera
		local _, humanoid = character()
		local tremble = Vector3.zero
		if secousse > 0 then
			secousse -= dt
			local force = Data.secousse * math.clamp(secousse / secousseDuree, 0, 1)
			local t = os.clock() * 37
			tremble = Vector3.new(math.sin(t), math.cos(t * 1.3), 0) * force
		end
		if chemin ~= nil then
			local image = CameraPath.sample(chemin, etat.t)
			camera.CameraType = Enum.CameraType.Scriptable
			filme = true
			camera.CFrame = CFrame.lookAt(
				Vector3.new(image.pos.x, image.pos.y, image.pos.z),
				Vector3.new(image.look.x, image.look.y, image.look.z)
			) + tremble
			camera.FieldOfView = image.fov
		elseif humanoid ~= nil then
			humanoid.CameraOffset = tremble
		end
		local h = heure
		if h ~= nil then
			h.age += dt
			local part = math.min(h.age / h.sur, 1)
			heureA(h.de + (h.vers - h.de) * part)
			if part >= 1 then
				heure = nil
			end
		end
		local c = ciel
		if c ~= nil then
			c.age += dt
			CielFenduController.setGrowth(math.min(c.age / c.sur, 1))
		end
		repos -= dt
		if esquive > 0 then
			esquive -= dt
			local root = character()
			if root ~= nil then
				local chute = root.AssemblyLinearVelocity.Y
				root.AssemblyLinearVelocity = direction * Data.esquive.vitesse
					+ Vector3.new(0, chute, 0)
			end
		end
		OuvertureEcran.avancement(Ouverture.avancement(etat))
		decor.image(dt)
	end

	function hote.restaurer()
		chemin, heure, ciel, secousse, esquive = nil, nil, nil, 0, 0
		-- Dans l'ordre inverse de la prise ; une panne n'empêche pas de rendre le reste.
		for index = #annulations, 1, -1 do
			local ok, message = (pcall :: any)(annulations[index])
			if not ok then
				hote.avertir("restitution : " .. tostring(message))
			end
		end
		table.clear(annulations)
		decor = nil
	end

	-- Personnage remplacé en cours de scène : les commandes restent celles du temps fort.
	Players.LocalPlayer.CharacterAdded:Connect(function()
		local current = scene
		if current ~= nil and current.phase == "jeu" then
			pcall(OuvertureController.commandes, Ouverture.marche(Ouverture.temps(current.etat)))
		end
	end)

	return hote
end

-- Phase et issue de la scène (essais, diagnostic).
function OuvertureController.etat(): (string, string?)
	if scene == nil then
		return "repos", nil
	end
	return scene.phase, scene.issue
end

function OuvertureController.stop()
	if not started then
		return
	end
	started = false
	pcall(RunService.UnbindFromRenderStep, RunService, RENDER_NAME)
	if scene ~= nil then
		scene.abandonner("arrêt")
	end
end

function OuvertureController.start()
	if started then
		return
	end
	started = true
	local ok, message = (pcall :: any)(CielFenduController.start)
	if not ok then
		warn("[RobloxForge] ouverture : ciel indisponible : " .. tostring(message))
	end
	scene = OuvertureScene.nouvelle(creerHote())
	local connection = RemoteClient.listen("OuvertureEtat", function(recu: any)
		scene.recevoir(recu)
	end)
	if connection == nil then
		warn("[RobloxForge] ouverture : remote OuvertureEtat absent, aucune scène")
		return
	end
	RunService:BindToRenderStep(RENDER_NAME, PRIORITY, function(dt: number)
		local fine, raison = pcall(scene.avancer, dt)
		if not fine then
			scene.abandonner(tostring(raison))
		end
	end)
	-- La scène ne se joue pas derrière le menu d'arrivée.
	task.spawn(function()
		local gui = Players.LocalPlayer:WaitForChild("PlayerGui", 30)
		while started and gui ~= nil and gui:FindFirstChild(MENU) ~= nil do
			task.wait(0.2)
		end
		if started then
			scene.demarrer()
		end
	end)
end

return OuvertureController
