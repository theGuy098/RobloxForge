--!nocheck
-- Le VRAI FauneAmbianceController dans un faux Roblox : jamais de boîte à la place d'un animal, les modèles installés
-- paraissent, bougent et fuient sans erreur. Lune seulement.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")
local Regions = (require :: any)("../src/shared/data/FauneRegionData")

-- Un modèle comme ceux d'installer_faune : une pièce par articulation, Racine ancrée, Motor6D.
local function gabarit(w, id, parent)
	local new = w.env.Instance.new
	local model = new("Model")
	model.Name = id
	local parts = {}
	local function piece(nom)
		if parts[nom] == nil then
			local part = new("Part")
			part.Name = nom
			part.Size = w.env.Vector3.new(1, 1, 1)
			part.CFrame = w.env.CFrame.new(0, 1, 0)
			part.Position = part.CFrame.Position
			part.Transparency = 0
			part.Parent = model
			parts[nom] = part
		end
		return parts[nom]
	end
	model.PrimaryPart = piece("Racine")
	local oiseau = id == "faune_perdrix" or id == "faune_heron"
	for _, os_ in
		if oiseau
			then { { "Corps", "Racine" }, { "Tete", "Corps" }, { "AileG", "Corps" } }
			else { { "Bassin", "Racine" }, { "Cou", "Bassin" }, { "Tete", "Cou" } }
	do
		local moteur = new("Motor6D")
		moteur.Name = os_[1]
		moteur.Part0 = piece(os_[2])
		moteur.Part1 = piece(os_[1])
		moteur.C0 = w.env.CFrame.new()
		moteur.C1 = w.env.CFrame.new()
		moteur.Parent = piece(os_[1])
	end
	model.Parent = parent
end

local function monter(modeles)
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	if modeles then
		local dossier = w.env.Instance.new("Folder")
		dossier.Name = "MonsterVisuals"
		dossier.Parent = w.env.game:GetService("ReplicatedStorage")
		for _, espece in Regions.get("val_d_aube").species do
			if espece.kind ~= "poisson" then
				gabarit(w, espece.id, dossier)
			end
		end
	end
	w.env.workspace.GetServerTimeNow = function()
		return 120 + w.horloge -- en plein jour
	end
	w.env.game:GetService("Lighting").ClockTime = 12
	local faune = w.module("src/client/controllers/FauneAmbianceController.lua")
	w.fait(faune.start)
	return w, faune
end

return function()
	describe("Faune d'ambiance : chez le joueur", function()
		it("sans modèle, aucune boîte ; avec, des animaux qui fuient sans erreur", function()
			local vus = { [false] = 0, [true] = 0 }
			for modeles in vus do
				local w, faune = monter(modeles)
				local root = w.character:FindFirstChild("HumanoidRootPart")
				local dossier = w.env.workspace:FindFirstChild("FauneAmbiance")
				-- Une promenade dans les prairies autour du village.
				for pas = 0, 15 do
					root.Position = w.env.Vector3.new(
						-1200 + (pas % 4) * 800,
						5,
						6000 + math.floor(pas / 4) * 700
					)
					root.AssemblyLinearVelocity = w.env.Vector3.new(16, 0, 0)
					w.avance(2)
					assert(#w.errors == 0, w.errors[1])
					local terrestres = 0
					for _, item in dossier:GetChildren() do
						if item:IsA("Model") then
							terrestres += 1
							vus[modeles] += 1
							expect(item.Name).to.never.equal("faune_heron")
						else
							-- Un simple volume : seulement un poisson.
							expect(item.Size.Z).to.be.near(1.6, 1e-3)
						end
					end
					assert(terrestres <= Regions.config.maxAlive, "trop d'animaux")
				end
				faune.stop()
				expect(w.env.workspace:FindFirstChild("FauneAmbiance")).to.equal(nil)
			end
			expect(vus[false]).to.equal(0)
			assert(vus[true] > 0, "aucun animal rencontré")
		end)
	end)
end
