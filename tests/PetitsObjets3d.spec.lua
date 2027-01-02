--!nocheck
-- Drapeau `petitsObjets3d` : les petits objets modelés (gisements, outils, sac au dos, héron debout) remplacent les
-- formes simples quand leur modèle est là. Vrais modules dans un faux Roblox. Lune seulement.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")
local Regions = (require :: any)("../src/shared/data/FauneRegionData")

local fs = (require :: any)("@lune/fs")
local luau = (require :: any)("@lune/luau")

-- Le faux monde d'interface ne monte pas src/server : le service est chargé ici dans le même environnement.
local function charger(w, chemin)
	local env = setmetatable({
		require = function()
			return w.module("src/shared/data/ServerConfig.lua")
		end,
	}, { __index = w.env })
	return luau.load(luau.compile(fs.readFile(chemin)), {
		debugName = chemin,
		environment = env,
		injectGlobals = false,
	})()
end

local function monde(allume, reglages)
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local features = w.module("src/shared/data/ServerConfig.lua").features
	features.petitsObjets3d = allume
	for nom, valeur in reglages or {} do
		features[nom] = valeur
	end
	w.service = function(nom)
		return w.env.game:GetService(nom)
	end
	function w.dossier(service, nom)
		local dossier = w.env.Instance.new("Folder")
		dossier.Name = nom
		dossier.Parent = w.service(service)
		return dossier
	end
	function w.piece(nom, parent, classe)
		local part = w.env.Instance.new(classe or "MeshPart")
		part.Name = nom
		part.Size = w.env.Vector3.new(1, 1, 1)
		part.CFrame = w.env.CFrame.new(0, 1, 0)
		part.Position = part.CFrame.Position
		part.Transparency = 0
		part.CanCollide = true
		part.CastShadow = true
		part.Parent = parent
		return part
	end
	function w.modele(nom, parent, pieces)
		local model = w.env.Instance.new("Model")
		model.Name = nom
		for _, piece in pieces do
			local part = w.piece(piece, model)
			model.PrimaryPart = model.PrimaryPart or part
		end
		model.Parent = parent
		return model
	end
	return w
end

-- Nombre de maillages importés et de pièces dans un modèle construit.
local function compte(model)
	local mailles, pieces = 0, 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			pieces += 1
			if item.ClassName == "MeshPart" then
				mailles += 1
			end
		end
	end
	return mailles, pieces
end

local function gisements(w)
	local dossier = w.dossier("ServerStorage", "_MobilierPremium")
	for _, famille in { "gisement_minerai", "gisement_bois", "gisement_herbe" } do
		for _, v in { "a", "b", "c" } do
			local model = w.modele(`{famille}_{v}`, dossier, { "Stone", "Ore", "Wood", "Blade" })
			model:SetAttribute("OriginOffset", w.env.Vector3.new(0, 1, 0))
			model:SetAttribute("Flip", 0)
		end
	end
	local outils = w.dossier("ReplicatedStorage", "ObjetsTenus")
	for _, nom in { "hache", "pioche", "faucille", "canne_a_peche" } do
		w.modele(nom, outils, { "Manche", "Fer" })
	end
	return outils
end

local function batisseur(w)
	return w.module("src/shared/logic/GatherBuilder.lua")
end

-- Un héron comme ceux des installateurs : Racine ancrée, Motor6D.
local function heron(w, nom, dossier, os_)
	local model = w.modele(nom, dossier, { "Racine" })
	local parts = { Racine = model.PrimaryPart }
	for _, o in os_ do
		local part = w.piece(o[1], model, "Part")
		parts[o[1]] = part
		local moteur = w.env.Instance.new("Motor6D")
		moteur.Name = o[1]
		moteur.Part0 = parts[o[2]]
		moteur.Part1 = part
		moteur.C0 = w.env.CFrame.new()
		moteur.C1 = w.env.CFrame.new()
		moteur.Parent = part
	end
end

-- Lapins et hérons installés ; `debout` : avec le héron debout.
local function animaux(w, debout)
	local dossier = w.dossier("ReplicatedStorage", "MonsterVisuals")
	for _, espece in Regions.get("val_d_aube").species do
		if espece.kind ~= "poisson" and espece.id ~= "faune_heron" then
			heron(w, espece.id, dossier, { { "Bassin", "Racine" }, { "Cou", "Bassin" } })
		end
	end
	heron(w, "faune_heron", dossier, { { "Corps", "Racine" }, { "AileG", "Corps" } })
	if debout then
		heron(w, "faune_heron_debout", dossier, {
			{ "Bassin", "Racine" },
			{ "Poitrine", "Bassin" },
			{ "Cou", "Poitrine" },
			{ "Tete", "Cou" },
		})
	end
end

-- Points de naissance réels des hérons de la région, à l'heure de midi.
local function nidsDeHerons(w)
	local Carte = w.module("src/shared/data/carte/init.lua")
	local FauneAmbiance = w.module("src/shared/logic/FauneAmbiance.lua")
	local cfg = Regions.config
	local ctx = {
		reader = w.module("src/shared/logic/CarteRelief.lua").new(Carte),
		region = Regions.get("val_d_aube"),
		regionAt = w.module("src/shared/logic/Region.lua").regionAt,
		keepOut = w.module("src/shared/data/GatherRegions.lua").get("val_d_aube").keepOut,
		config = cfg,
		seed = "orrevane",
	}
	local nids = {}
	for cx = -30, 20 do
		for cz = 40, 75 do
			for _, spawn in FauneAmbiance.cell(ctx, cx, cz, 12) do
				if spawn.species.kind == "echassier" then
					table.insert(nids, spawn)
				end
			end
		end
		if #nids >= 4 then
			break
		end
	end
	return nids
end

-- Promène le joueur à 60 studs des nids et rend le premier héron vu.
local function promener(w, nids, regard)
	local root = w.character:FindFirstChild("HumanoidRootPart")
	w.env.workspace.GetServerTimeNow = function()
		return 120 + w.horloge
	end
	w.service("Lighting").ClockTime = 12
	local faune = w.module("src/client/controllers/FauneAmbianceController.lua")
	w.fait(faune.start)
	local dossier = w.env.workspace:FindFirstChild("FauneAmbiance")
	local noms, vu, nid = {}, nil, nil
	for _, spawn in nids do
		local ou = w.env.Vector3.new(spawn.x + 60, spawn.y + 3, spawn.z)
		root.Position = ou
		root.AssemblyLinearVelocity = w.env.Vector3.new(0, 0, 0)
		local cible = w.env.Vector3.new(spawn.x, spawn.y, spawn.z)
		w.env.workspace.CurrentCamera.CFrame = w.env.CFrame.lookAt(ou, ou + (cible - ou) * regard)
		w.avance(2)
		assert(#w.errors == 0, w.errors[1])
		local terrestres = 0
		for _, item in dossier:GetChildren() do
			if item:IsA("Model") then
				terrestres += 1
				noms[item.Name] = true
				if item.Name == "faune_heron_debout" and vu == nil then
					vu, nid = item, spawn
				end
			end
		end
		assert(terrestres <= Regions.config.maxAlive, "trop d'animaux")
		if vu then
			break
		end
	end
	return noms, vu, nid, faune
end

return function()
	describe("Petits objets 3D : gisements et outils", function()
		it("drapeau éteint ou modèle absent : les mêmes formes qu'aujourd'hui", function()
			local reference = monde(false)
			local attendu = {}
			for _, kind in { "minerai", "arbre", "herbe" } do
				attendu[kind] = select(
					2,
					compte(batisseur(reference).build(kind, 7, reference.env.Color3.new()))
				)
			end
			for _, cas in { { false, true }, { true, false } } do
				local w = monde(cas[1])
				if cas[2] then
					gisements(w)
				end
				local B = batisseur(w)
				for kind, n in attendu do
					local mailles, pieces = compte(B.build(kind, 7, w.env.Color3.new()))
					expect(mailles).to.equal(0)
					expect(pieces).to.equal(n)
				end
				expect(compte(B.buildTool("hache"))).to.equal(0)
				expect(#w.avertissements).to.equal(0)
			end
		end)

		it(
			"modèle présent : maillages sans collision, ombre des seules grosses pièces",
			function()
				local w = monde(true)
				gisements(w)
				local B = batisseur(w)
				for _, kind in { "minerai", "arbre", "herbe" } do
					local model = B.build(kind, 7, w.env.Color3.new())
					local mailles, pieces = compte(model)
					expect(mailles).to.equal(4)
					expect(pieces).to.equal(5) -- et la racine invisible, qui porte l'invite
					expect(model.PrimaryPart.Transparency).to.equal(1)
					for _, item in model:GetDescendants() do
						if item.ClassName == "MeshPart" then
							expect(item.CanCollide).to.equal(false)
							expect(item.Anchored).to.equal(true)
							expect(item.CastShadow).to.equal(
								item.Name == "Stone" or item.Name == "Wood"
							)
						end
					end
				end
				-- Les genres sans modèle gardent leurs formes.
				expect(compte(B.build("champignon", 7, w.env.Color3.new()))).to.equal(0)
			end
		)

		it("outil présent : vrai modèle soudé à une prise invisible", function()
			local w = monde(true)
			gisements(w)
			local B = batisseur(w)
			for _, tool in { "hache", "pioche", "faucille", "canne" } do
				local model = B.buildTool(tool)
				expect(compte(model)).to.equal(2)
				expect(model.PrimaryPart.Transparency).to.equal(1)
				expect(model.Name).to.equal("OutilRecolte")
			end
			expect(compte(B.buildTool("panier"))).to.equal(0)
		end)
	end)

	describe("Petits objets 3D : sac au dos", function()
		local function habille(w)
			local torse = w.piece("UpperTorso", w.character, "Part")
			torse.Size = w.env.Vector3.new(2, 1.6, 1)
			local service = charger(w, "src/server/services/SacDosService.lua")
			w.fait(service.start)
			w.avance(1)
			assert(#w.errors == 0, w.errors[1])
			return w.character:FindFirstChild("SacDos")
		end

		it("rien sans le drapeau ni sans le modèle", function()
			local w = monde(false)
			w.modele("sac_dos", w.dossier("ReplicatedStorage", "ObjetsTenus"), { "Racine", "Cuir" })
			expect(habille(w)).to.equal(nil)
			local vide = monde(true)
			expect(habille(vide)).to.equal(nil)
			expect(#vide.avertissements).to.equal(0)
		end)

		it(
			"porté une seule fois, sans collision, effacé puis rendu pendant le geste du sac",
			function()
				local w = monde(true)
				w.modele(
					"sac_dos",
					w.dossier("ReplicatedStorage", "ObjetsTenus"),
					{ "Racine", "Cuir" }
				)
				local sac = habille(w)
				assert(sac, "pas de sac")
				for _, part in sac:GetDescendants() do
					if part:IsA("BasePart") then
						expect(part.CanCollide).to.equal(false)
					end
				end
				local Held = w.module("src/client/ui/HeldObjects.lua")
				local objet = w.module("src/shared/data/GestureData.lua").objects.satchel
				local tenu = Held.create(objet, "essai")
				Held.update(tenu, w.character, 0.5, 0)
				expect(sac:FindFirstChild("Cuir").Transparency).to.equal(1)
				Held.destroy(tenu)
				expect(sac:FindFirstChild("Cuir").Transparency).to.equal(0)
			end
		)
	end)

	describe("Petits objets 3D : héron debout", function()
		it("drapeau éteint ou modèle absent : aucun héron", function()
			for _, cas in { { false, true }, { true, false } } do
				local w = monde(cas[1], { fauneAmbiance = true })
				animaux(w, cas[2])
				local noms = promener(w, nidsDeHerons(w), 1)
				expect(noms.faune_heron).to.equal(nil)
				expect(noms.faune_heron_debout).to.equal(nil)
			end
		end)

		it("présent : il se tient au sol, sous le plafond, et ne bouge qu'à l'écran", function()
			for _, regard in { 1, -1 } do
				local w = monde(true, { fauneAmbiance = true })
				animaux(w, true)
				local nids = nidsDeHerons(w)
				assert(#nids > 0, "aucun nid de héron")
				local noms, vu = promener(w, nids, regard)
				assert(vu, "aucun héron debout")
				expect(noms.faune_heron).to.equal(nil)
				local function poses()
					local liste = {}
					for _, nom in { "Bassin", "Poitrine", "Cou", "Tete" } do
						table.insert(
							liste,
							tostring(
								vu:FindFirstChild(nom):FindFirstChildOfClass("Motor6D").Transform
							)
						)
					end
					return table.concat(liste)
				end
				local avant, bouge = poses(), false
				for _ = 1, 20 do
					w.avance(0.35)
					bouge = bouge or poses() ~= avant
				end
				assert(#w.errors == 0, w.errors[1])
				expect(bouge).to.equal(regard == 1)
			end
		end)
	end)
end
