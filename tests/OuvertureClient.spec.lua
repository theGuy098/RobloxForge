--!nocheck
-- Le VRAI contrôleur, son écran et son décor, lancés dans un faux Roblox (tools/interface/faux_roblox), face au vrai
-- suivi serveur : toute la séquence passe sans erreur ni effet en panne, et tout est rendu à chaque sortie.
-- Lune seulement : le faux monde lit les sources sur le disque.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")
local Session = (require :: any)("../src/shared/logic/OuvertureSession")
local Ouverture = (require :: any)("../src/shared/logic/Ouverture")
local Data = (require :: any)("../src/shared/data/OuvertureData")

local function monter(options)
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local m = { monde = w }
	local lieux = Ouverture.lieux(function()
		return nil
	end, function()
		return 0
	end)
	local envoyes = {}
	for id, at in lieux do
		envoyes[id] = { at.x, at.y, at.z, at.lacet }
	end
	local points = {}
	for index = 1, Data.pointsOr.total do
		points[index] = w.env.Vector3.new(index * 40, 4, 0)
	end
	local session = Session.nouvelle(0, 1, options.rejouee)

	local workspace = w.env.game:GetService("Workspace")
	local lighting = w.env.game:GetService("Lighting")
	local prompts = w.env.game:GetService("ProximityPromptService")
	prompts.Enabled = true
	local hud = w.env.Instance.new("ScreenGui")
	hud.Name = "Hud"
	hud.Parent = w.playerGui
	local controller
	local lus = 0
	local function serveur()
		while lus < #w.envois do
			lus += 1
			local envoi = w.envois[lus]
			if envoi[1] ~= "OuvertureGeste" then
				continue
			end
			local effets, refus = Session.recevoir(session, envoi[2], envoi[3], w.horloge - 100)
			assert(refus == nil, `{envoi[2]} refusé : {refus}`)
			for _, effet in effets do
				if effet.genre == "partir" then
					w.envoie("OuvertureEtat", {
						lieux = envoyes,
						points = points,
						compte = 12408,
						rejouee = session.rejouee,
					})
				elseif effet.genre == "liberer" then
					m.libre = true
				end
			end
		end
	end

	w.fait(function()
		controller = w.module("src/client/controllers/OuvertureController.lua")
		controller.commandes = function(actives)
			m.commandes = actives
		end
		controller.start()
	end)
	m.controller = controller
	m.hud, m.prompts, m.workspace, m.lighting = hud, prompts, workspace, lighting
	m.commandes = true

	local function bouton(nom)
		for _, gui in w.playerGui:GetChildren() do
			local found = gui:FindFirstChild(nom, true)
			if found and found:IsA("TextButton") then
				return found
			end
		end
		return nil
	end
	m.bouton = bouton

	-- Joue comme un joueur au doigt : appuie sur le bouton montré, marche jusqu'au lieu demandé.
	local scene = { camera = false, gris = false, decor = 0 }
	m.vu = scene
	local appuye = nil
	local touche = { UserInputType = w.env.Enum.UserInputType.Touch }
	function m.jouer(jusqua, arret)
		local limite = w.horloge + (jusqua or 900)
		while w.horloge < limite and controller.etat() ~= "finie" do
			w.avance(0.2, 0.2)
			serveur()
			assert(#w.errors == 0, w.errors[1])
			local camera = workspace.CurrentCamera
			scene.camera = scene.camera or camera.CameraType.Name == "Scriptable"
			scene.gris = scene.gris or lighting:FindFirstChild("OuvertureGris") ~= nil
			local decor = workspace:FindFirstChild("OuvertureDecor")
			scene.decor = math.max(scene.decor, if decor then #decor:GetChildren() else 0)
			local root = w.character:FindFirstChild("HumanoidRootPart")
			for _, id in { "maitre", "etal" } do
				if options.marche then
					root.Position = w.env.Vector3.new(lieux[id].x, 3, lieux[id].z)
					w.avance(0.2, 0.2)
				end
			end
			if not options.inerte then
				for _, ruban in Data.rubans do
					local b = bouton("Ruban_" .. ruban)
					if b then
						w.fire(b, "Activated")
						break
					end
				end
				local geste = bouton("Mot")
				if geste and geste ~= appuye then
					appuye = geste
					w.fire(geste, "InputBegan", touche)
				end
			end
			if arret and arret() then
				break
			end
		end
		-- Le dernier mot du client est parti pendant la dernière image.
		serveur()
		return m
	end

	return m
end

local function pannes(m)
	local liste = {}
	for _, message in m.monde.avertissements do
		if string.find(message, "ouverture", 1, true) then
			table.insert(liste, message)
		end
	end
	return table.concat(liste, "\n")
end

return function()
	-- Rien ne doit rester de la scène.
	local function rendu(m)
		local camera = m.workspace.CurrentCamera
		expect(camera.CameraType.Name).to.equal("Custom")
		expect(camera.CameraSubject).to.equal(m.monde.humanoid)
		expect(m.hud.Enabled).to.equal(true)
		expect(m.prompts.Enabled).to.equal(true)
		expect(m.monde.playerGui:FindFirstChild("Ouverture")).to.equal(nil)
		expect(m.monde.playerGui:FindFirstChild("OuvertureTextes")).to.equal(nil)
		expect(m.workspace:FindFirstChild("OuvertureDecor")).to.equal(nil)
		expect(m.lighting:FindFirstChild("OuvertureGris")).to.equal(nil)
		expect(m.lighting:GetAttribute("EssaiHeure")).to.equal(nil)
		expect(m.lighting.ClockTime).to.equal(14)
		expect(m.monde.player:GetAttribute("CinematicPlaying")).to.equal(nil)
		expect(m.commandes).to.equal(true)
	end

	describe("OuvertureController dans un faux client", function()
		it("joue toute la scène au doigt, puis rend tout", function()
			local m = monter({ marche = true }).jouer()
			local phase, issue = m.controller.etat()
			assert(issue == "fin", `{phase} {issue}\n{pannes(m)}`)
			assert(pannes(m) == "", pannes(m))
			expect(m.libre).to.equal(true)
			expect(m.vu.camera).to.equal(true)
			expect(m.vu.gris).to.equal(true)
			expect(m.vu.decor > 20).to.equal(true)
			rendu(m)
		end)

		it("rend tout quand on passe une scène rejouée", function()
			local m = monter({ rejouee = true }).jouer(30)
			expect(m.commandes).to.equal(true)
			local passer = m.bouton("Coin")
			expect(passer).to.be.ok()
			m.monde.fire(passer, "Activated")
			m.jouer(2)
			expect(select(2, m.controller.etat())).to.equal("passe")
			expect(m.libre).to.equal(true)
			rendu(m)
		end)

		it("rend tout quand le contrôleur est arrêté en plein film", function()
			local m = monter({ marche = true })
			local camera = m.monde.env.game:GetService("Workspace").CurrentCamera
			m.jouer(nil, function()
				return camera.CameraType.Name == "Scriptable"
			end)
			expect(camera.CameraType.Name).to.equal("Scriptable")
			expect(m.commandes).to.equal(false)
			m.monde.fait(m.controller.stop)
			m.jouer(0)
			expect(select(2, m.controller.etat())).to.equal("arrêt")
			expect(m.libre).to.equal(true)
			rendu(m)
		end)
	end)
end
