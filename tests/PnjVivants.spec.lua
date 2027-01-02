--!nocheck
-- Habitants vivants (drapeau `pnjVivants`) : décisions de shared/logic/npc/Vivant, et NpcIdleController chargé tel
-- quel avec des services factices (les articulations sont de simples tables).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local AnimVie = require("../src/shared/logic/AnimVie")
local Vivant = require("../src/shared/logic/npc/Vivant")

local CFrame = roblox.CFrame
-- Appels aux modules de calcul par habitant et par image.
local BUDGET_CALCULS = 5
local JOINTS = {
	"Root",
	"Waist",
	"Neck",
	"LeftShoulder",
	"RightShoulder",
	"LeftElbow",
	"RightElbow",
	"LeftWrist",
	"RightWrist",
	"LeftHip",
	"RightHip",
	"LeftKnee",
	"RightKnee",
	"LeftAnkle",
	"RightAnkle",
}

-- Les fonctions d'un module, chaque appel compté.
local function compter(module, compte)
	if compte == nil then
		return module
	end
	local copie = table.clone(module)
	for nom, f in module do
		if type(f) == "function" then
			copie[nom] = function(...)
				compte.appels += 1
				return f(...)
			end
		end
	end
	return copie
end

-- Le contrôleur, ses services et les outils tenus comptés. `compte` : compte aussi les appels aux calculs.
local function charger(compte)
	local outils = { vivants = 0, crees = 0 }
	local attributs = {}
	local service = {
		ReducedMotionEnabled = false,
		LocalPlayer = {
			GetAttribute = function(_, nom)
				return attributs[nom]
			end,
		},
		WaitForChild = function()
			return {
				data = { AnimVieData = require("../src/shared/data/AnimVieData") },
				logic = {
					combat = {
						AnimDef = compter(require("../src/shared/logic/combat/AnimDef"), compte),
					},
					AnimVie = compter(AnimVie, compte),
					npc = { Vivant = compter(Vivant, compte) },
				},
			}
		end,
	}
	local held = {
		create = function()
			outils.vivants += 1
			outils.crees += 1
			return {}
		end,
		update = function() end,
		destroy = function()
			outils.vivants -= 1
		end,
	}
	local env = setmetatable({
		CFrame = CFrame,
		game = {
			GetService = function()
				return service
			end,
		},
		script = { Parent = { Parent = { ui = { HeldObjects = held } } } },
		require = function(module)
			return module
		end,
	}, { __index = getfenv() })
	local code = fs.readFile("src/client/controllers/NpcIdleController.lua")
	local controller = luau.load(code, { environment = env, injectGlobals = true })()
	return controller, outils, service, attributs
end

local function habitant(metier)
	local joints = {}
	for _, nom in JOINTS do
		joints[nom] = { Transform = CFrame.identity }
	end
	return {
		model = { GetAttribute = function() end },
		trade = metier,
		skirt = false,
		listening = false,
		weight = 0,
		greetStrength = 0,
		gaze = 0,
		joints = joints,
		variation = { offset = 0.3 },
	}
end

local function bouge(corps)
	for _, joint in corps.joints do
		if joint.Transform ~= CFrame.identity then
			return true
		end
	end
	return false
end

-- Comme la boucle du jeu : la pose de base est réécrite (ici le repos), puis le geste s'y mêle.
local function tourner(controller, corps, secondes, distance)
	for i = 1, math.ceil(secondes * 30) do
		for _, joint in corps.joints do
			joint.Transform = CFrame.identity
		end
		controller.animer(corps, 1 / 30, i / 30, distance or 10)
	end
end

return function()
	describe("habitants vivants : décisions", function()
		it("geste complet seulement sans meuble, siège ni arme déjà portée", function()
			expect(Vivant.geste("jardinier")).to.equal("becher")
			expect(Vivant.geste("palefrenier")).to.equal("balayer")
			expect(Vivant.geste("aubergiste")).to.equal("servir")
			for _, metier in
				{ "porteur_eau", "lavandier", "charpentier", "tisserand", "garde", "pecheur" }
			do
				expect(Vivant.geste(metier)).to.equal(nil)
			end
			expect(Vivant.geste("habitant", "fermer_la_salle")).to.equal("balayer")
		end)

		it("un métier sans famille emprunte celle d'un voisin", function()
			expect(Vivant.famille("macon")).to.equal("forgeron")
			expect(Vivant.famille("scribe")).to.equal("scribe")
		end)

		it(
			"budget : 40 habitants, seuls les proches visibles, jamais plus que le plafond",
			function()
				local tries = {}
				for i = 1, 40 do
					tries[i] = i
				end
				local function distance(i)
					return i * 2
				end
				local pris = Vivant.choisir(tries, distance, function(i)
					return i % 2 == 0
				end, 12)
				local n = 0
				for i in pris do
					n += 1
					expect(distance(i) <= Vivant.reglages.portee).to.equal(true)
					expect(i % 2).to.equal(0)
				end
				expect(n).to.equal(10)
				local tous = Vivant.choisir(tries, distance, function()
					return true
				end, 12)
				expect(tous[12]).to.equal(true)
				expect(tous[13]).to.equal(nil)
			end
		)

		it("hors de l'écran ou derrière la caméra : rien", function()
			expect(Vivant.aLEcran(400, 200, 10, 800, 400)).to.equal(true)
			expect(Vivant.aLEcran(400, 200, -10, 800, 400)).to.equal(false)
			expect(Vivant.aLEcran(1200, 200, 10, 800, 400)).to.equal(false)
		end)
	end)

	describe("habitants vivants : contrôleur", function()
		it("le geste arrive, s'efface à la conversation, puis reprend", function()
			local controller, outils = charger()
			local corps = habitant("palefrenier")
			tourner(controller, corps, 1.5)
			expect(bouge(corps)).to.equal(true)
			expect(outils.vivants).to.equal(1)
			corps.listening = true
			tourner(controller, corps, 0.5)
			expect(bouge(corps)).to.equal(false)
			expect(outils.vivants).to.equal(0)
			corps.listening = false
			tourner(controller, corps, 1.5)
			expect(bouge(corps)).to.equal(true)
			expect(outils.vivants).to.equal(1)
		end)

		it("rien en marchant, au loin, ou pour un métier sans geste complet", function()
			local controller, outils = charger()
			local marcheur, loin, garde =
				habitant("jardinier"), habitant("jardinier"), habitant("garde")
			marcheur.weight = 1
			tourner(controller, marcheur, 1.5)
			tourner(controller, loin, 1.5, 35)
			tourner(controller, garde, 1.5)
			expect(bouge(marcheur) or bouge(loin) or bouge(garde)).to.equal(false)
			expect(outils.crees).to.equal(0)
		end)

		it("un habitant qui disparaît rend ses outils ; au plus 3 porteurs d'outils", function()
			local controller, outils = charger()
			local gens = {}
			for i = 1, 6 do
				gens[i] = habitant("jardinier")
				tourner(controller, gens[i], 1.5)
			end
			expect(outils.vivants).to.equal(Vivant.reglages.maxOutils)
			for _, corps in gens do
				controller.oublier(corps.model)
			end
			expect(outils.vivants).to.equal(0)
		end)

		it("la jupe longue garde les jambes", function()
			local controller = charger()
			local corps = habitant("jardinier")
			corps.skirt = true
			tourner(controller, corps, 1.5)
			for nom, joint in corps.joints do
				if AnimVie.estJambe(nom) then
					expect(joint.Transform == CFrame.identity).to.equal(true)
				end
			end
		end)

		it("réduire les mouvements : les trois réglages comptent", function()
			local controller, _, service, attributs = charger()
			expect(controller.reduit()).to.equal(false)
			service.ReducedMotionEnabled = true
			expect(controller.reduit()).to.equal(true)
			service.ReducedMotionEnabled = false
			attributs.Acces_reduceMotion = true
			expect(controller.reduit()).to.equal(true)
		end)

		it("une seule boucle écrit les articulations des habitants", function()
			local idle = fs.readFile("src/client/controllers/NpcIdleController.lua")
			expect(string.find(idle, "RunService", 1, true)).to.equal(nil)
			for _, nom in { "NpcDetailController", "NpcVoiceController", "NpcBubbles" } do
				local code = fs.readFile(`src/client/controllers/{nom}.lua`)
				expect(string.find(code, ".Transform =", 1, true)).to.equal(nil)
			end
		end)

		it("budget : 40 habitants au geste, une image", function()
			local compte = { appels = 0 }
			local controller, outils = charger(compte)
			local gens = {}
			for i = 1, 40 do
				gens[i] = habitant(({ "jardinier", "palefrenier", "aubergiste" })[i % 3 + 1])
				tourner(controller, gens[i], 1)
			end
			local ecritures, crees = 0, outils.crees
			for _, corps in gens do
				for nom, joint in corps.joints do
					local pose = joint.Transform
					corps.joints[nom] = setmetatable({}, {
						__index = function()
							return pose
						end,
						__newindex = function(_, _, valeur)
							ecritures += 1
							pose = valeur
						end,
					})
				end
			end
			compte.appels = 0
			local debut = os.clock()
			for image = 1, 30 do
				for _, corps in gens do
					controller.animer(corps, 1 / 30, image / 30, 10)
				end
			end
			-- Le temps dépend de la charge de la machine : affiché, pas jugé. Les budgets sont des nombres.
			local ms = (os.clock() - debut) / 30 * 1000
			local parImage = compte.appels / (30 * 40)
			print(
				string.format(
					"   40 habitants : %.2f ms par image ; %.1f calculs et %.1f écritures par habitant",
					ms,
					parImage,
					ecritures / (30 * 40)
				)
			)
			expect(parImage <= BUDGET_CALCULS).to.equal(true)
			-- Une écriture au plus par articulation et par image, et aucun outil refait.
			expect(ecritures <= 30 * 40 * #JOINTS).to.equal(true)
			expect(ecritures > 0).to.equal(true)
			expect(outils.crees).to.equal(crees)
		end)
	end)
end
