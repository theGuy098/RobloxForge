--!nocheck
-- Le vrai NightLightsController avec un faux Roblox : la liste des vitres s'allume par tranches, jamais d'un coup.
-- Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local roblox = require("@lune/roblox")
	local Data = require("../src/shared/data/NightLightsData")
	local NightLights = require("../src/shared/logic/NightLights")

	local VITRES = 450

	local function signal()
		local callbacks = {}
		return {
			callbacks = callbacks,
			Connect = function(_, callback)
				table.insert(callbacks, callback)
				return { Disconnect = function() end }
			end,
		}
	end

	local function noeud(children)
		children.DescendantAdded = signal()
		children.WaitForChild = function(self, name)
			return rawget(self, name)
		end
		return children
	end

	local function vitre(parent)
		return {
			Name = "Glass",
			Parent = parent,
			Size = roblox.Vector3.new(2, 2, 1),
			Position = roblox.Vector3.zero,
			Color = roblox.Color3.fromRGB(120, 160, 200),
			Material = roblox.Enum.Material.Glass,
			Transparency = 0.4,
			Anchored = true,
			IsA = function(_, class)
				return class == "BasePart"
			end,
			GetAttribute = function() end,
			FindFirstChildOfClass = function() end,
		}
	end

	local function charger()
		local heartbeat = signal()
		local lighting = { ClockTime = 12 }
		local vitres = {}
		local carte = noeud({ Name = "Carte" })
		local maison = { Name = "Maison", Parent = carte }
		for index = 1, VITRES do
			vitres[index] = vitre(maison)
		end
		carte.GetDescendants = function()
			return vitres
		end
		local workspace = noeud({ Name = "Workspace" })
		for _, root in Data.ROOTS do
			local current = workspace
			for depth, name in root.path do
				if rawget(current, name) == nil then
					local last = depth == #root.path
					current[name] = if root.map and last
						then carte
						else noeud({
							Name = name,
							GetDescendants = function()
								return {}
							end,
						})
				end
				current = current[name]
			end
		end
		local services = {
			CollectionService = {
				HasTag = function()
					return false
				end,
			},
			Lighting = lighting,
			Players = {},
			ReplicatedStorage = {
				WaitForChild = function()
					return {
						logic = { NightLights = NightLights },
						data = { NightLightsData = Data },
					}
				end,
			},
			RunService = { Heartbeat = heartbeat },
			Workspace = workspace,
		}
		local modules = {
			QualitySafe = {},
			VfxPool = {
				reducedMotion = function()
					return false
				end,
			},
		}
		local chunk = luau.load(fs.readFile("src/client/controllers/NightLightsController.lua"), {
			debugName = "NightLightsController",
			environment = {
				game = {
					GetService = function(_, name)
						return services[name]
					end,
				},
				script = { Parent = { QualitySafe = "QualitySafe", VfxPool = "VfxPool" } },
				require = function(target)
					return if type(target) == "string" then modules[target] else target
				end,
				task = {
					spawn = function(f)
						f()
					end,
					wait = function() end,
				},
				Color3 = roblox.Color3,
				Enum = roblox.Enum,
				Vector3 = roblox.Vector3,
			},
		})
		local controller = chunk()
		local function image(dt)
			for _, callback in heartbeat.callbacks do
				callback(dt)
			end
		end
		return controller, lighting, vitres, image
	end

	local function changees(vitres, avant)
		local total = 0
		for index, part in vitres do
			if part.Color ~= avant[index] then
				total += 1
			end
		end
		return total
	end

	local function couleurs(vitres)
		local list = {}
		for index, part in vitres do
			list[index] = part.Color
		end
		return list
	end

	describe("lumières du soir : liste étalée", function()
		it("n'allume qu'une tranche par image, puis toute la liste", function()
			local controller, lighting, vitres, image = charger()
			controller.start()
			for _ = 1, 10 do
				image(1 / 60)
			end
			local jour = couleurs(vitres)
			lighting.ClockTime = 0
			image(Data.TICK_SECONDS)
			local premiere = changees(vitres, jour)
			expect(premiere > 0).to.equal(true)
			expect(premiere <= 100).to.equal(true)
			for _ = 1, 10 do
				image(1 / 60)
			end
			expect(changees(vitres, jour)).to.equal(VITRES)
			local _, suivies = controller.state()
			expect(suivies).to.equal(VITRES)
		end)

		it("retire les pièces disparues sans erreur pendant un passage", function()
			local controller, lighting, vitres, image = charger()
			controller.start()
			for _ = 1, 10 do
				image(1 / 60)
			end
			lighting.ClockTime = 0
			image(Data.TICK_SECONDS)
			for index = 1, VITRES, 2 do
				vitres[index].Parent = nil
			end
			for _ = 1, 40 do
				image(Data.TICK_SECONDS)
			end
			local _, suivies = controller.state()
			expect(suivies).to.equal(VITRES / 2)
		end)
	end)
end
