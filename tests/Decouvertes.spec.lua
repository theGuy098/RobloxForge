--!nocheck
-- Les trouvailles de route : les lieux sur le relief, les textes, et la récompense unique. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Data = (require :: any)("../src/shared/data/DecouvertesData")
	local Textes = (require :: any)("../src/shared/data/textes/Decouvertes")
	local Decouvertes = (require :: any)("../src/shared/logic/Decouvertes")
	local RegionMap = (require :: any)("../src/shared/data/RegionMap")
	local Region = (require :: any)("../src/shared/logic/Region")
	local CarteRelief = (require :: any)("../src/shared/logic/CarteRelief")
	local relief = CarteRelief.new((require :: any)("../src/shared/data/carte"))

	describe("Decouvertes", function()
		it(
			"a 60 à 80 lieux nommés en français et en anglais, dans toutes les régions",
			function()
				expect(#Data.lieux >= 60 and #Data.lieux <= 80).to.equal(true)
				local seen, perRegion = {}, {}
				for _, lieu in Data.lieux do
					assert(not seen[lieu.id], lieu.id)
					seen[lieu.id] = true
					assert(Data.recompense[lieu.genre], lieu.genre)
					perRegion[lieu.region] = (perRegion[lieu.region] or 0) + 1
					for _, pack in { Textes.fr, Textes.en } do
						assert(
							pack["dec_" .. lieu.id] and pack["dec_" .. lieu.id .. "_texte"],
							lieu.id
						)
					end
				end
				for _, region in RegionMap.regions do
					assert((perRegion[region.id] or 0) >= 5, region.id)
				end
				for key in Textes.fr do
					assert(Textes.en[key], key)
				end
			end
		)

		it(
			"pose chaque lieu au sec, peu pentu, hors des routes, des villes et des voisins",
			function()
				for index, lieu in Data.lieux do
					assert(Region.regionAt(lieu.x, lieu.z) == lieu.region, lieu.id .. " : région")
					local h, level, _, _, shore, axis = relief.sample(lieu.x, lieu.z)
					assert(level == nil and shore > 20, lieu.id .. " : eau")
					assert(axis > 50, lieu.id .. " : route")
					for dx = -10, 10, 10 do
						for dz = -10, 10, 10 do
							local near, water = relief.sample(lieu.x + dx, lieu.z + dz)
							assert(water == nil and math.abs(near - h) < 8, lieu.id .. " : pente")
						end
					end
					for _, town in RegionMap.towns do
						local far = (lieu.x - town.x) ^ 2 + (lieu.z - town.z) ^ 2
						assert(far > town.radius ^ 2, lieu.id .. " : ville")
					end
					for other = index + 1, #Data.lieux do
						local next = Data.lieux[other]
						local far = (lieu.x - next.x) ^ 2 + (lieu.z - next.z) ^ 2
						assert(far > 500 ^ 2, lieu.id .. " : voisin " .. next.id)
					end
				end
			end
		)

		it("ne paie qu'une fois, et jamais sur un champ abîmé", function()
			local lieu = Data.lieux[1]
			local profile = {}
			expect(Decouvertes.lieuEn(lieu.x + 5, lieu.z).id).to.equal(lieu.id)
			expect(Decouvertes.lieuEn(lieu.x + 100, lieu.z)).to.equal(nil)
			expect(Decouvertes.noter(profile, lieu)).to.equal(Data.recompense[lieu.genre])
			expect(Decouvertes.noter(profile, lieu)).to.equal(nil)
			expect(#Decouvertes.liste(profile)).to.equal(1)
			local bad = { decouvertes = "x" }
			expect(Decouvertes.noter(bad, lieu)).to.equal(nil)
			expect(bad.decouvertes).to.equal("x")
		end)
	end)

	describe("Decouvertes et Fetes : les services", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")

		local function avec(flag, value, run)
			local before = ServerConfig.features[flag]
			ServerConfig.features[flag] = value
			local ok, err = pcall(run)
			ServerConfig.features[flag] = before
			if not ok then
				error(err, 0)
			end
		end

		local function monter()
			local paid = {}
			local monde = Faux.monde({
				doubles = {
					ProgressionService = {
						grant = function(player, _, ecus)
							paid[player.UserId] = (paid[player.UserId] or 0) + ecus
							return 0
						end,
					},
				},
			})
			return monde, paid
		end

		it("trouve, paie une fois ; éteint, ne fait rien", function()
			local lieu = Data.lieux[1]
			for _, on in { true, false } do
				avec("decouvertes", on, function()
					local monde, paid = monter()
					local service = monde.service("DecouvertesService")
					service.start({ [lieu.id] = 100 })
					local player = monde.joueur(1, Faux.profil(5), 0, 0, 0)
					monde.personnage(player, lieu.x, 103, lieu.z)
					monde.avance(8, 0.5)
					expect(paid[1]).to.equal(if on then Data.recompense[lieu.genre] else nil)
					expect(monde.profils[player].decouvertes ~= nil).to.equal(on)
					expect(monde.workspace:FindFirstChild("Decouvertes") ~= nil).to.equal(on)
				end)
			end
		end)

		it("compte les faits d'une fête ; éteint, le profil ne change pas", function()
			for _, on in { true, false } do
				avec("fetesSaison", on, function()
					local monde, paid = monter()
					monde.unix = 1798000000 -- 22 décembre 2026
					local service = monde.service("FetesService")
					service.start()
					local player = monde.joueur(1, Faux.profil(5), 0, 0, 0)
					for _ = 1, 15 do
						service.receive(player, "kill", {})
					end
					expect(paid[1]).to.equal(if on then 60 else nil)
					expect(monde.profils[player].fetes ~= nil).to.equal(on)
				end)
			end
		end)
	end)
end
