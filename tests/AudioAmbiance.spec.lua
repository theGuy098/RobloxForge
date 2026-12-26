--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Ambiance = Loader.load("logic", "AudioAmbiance")
local Data = Loader.load("data", "AudioAmbianceData")
local Assets = Loader.load("data", "AudioAssets")

local function ctx(o)
	local c = { night = false, x = -900, z = 7600, water = nil, calm = 1, gust = 0 }
	for k, v in o or {} do
		c[k] = v
	end
	return c
end

return function()
	describe("couches", function()
		it("chaque couche pointe vers un fichier connu, sans doublon de fichier", function()
			local seen = {}
			for name, layer in Data.layers do
				expect(Assets.files[layer.file]).to.be.ok()
				expect(Assets.files[layer.file].loop).to.equal(true)
				expect(seen[layer.file]).to.equal(nil)
				seen[layer.file] = name
			end
		end)
		it("aucun nom de fichier ne dévoile l'histoire", function()
			for name in Assets.files do
				expect(string.match(name, "^[a-z_0-9]+$")).to.be.ok()
				for _, mot in { "ysaline", "haldren", "severin", "sceau", "voix", "tilda" } do
					expect(string.find(name, mot, 1, true)).to.equal(nil)
				end
			end
		end)
	end)

	describe("niveaux", function()
		it("la rivière se rapproche : lointaine puis proche", function()
			local loin = Ambiance.levels(ctx({ water = 100 }), false)
			local pres = Ambiance.levels(ctx({ water = 5 }), false)
			expect(loin.riviere_loin).to.be.ok()
			expect(pres.riviere_pres).to.be.ok()
			expect(pres.riviere_pres > (loin.riviere_pres or 0)).to.equal(true)
			expect(Ambiance.levels(ctx(), false).riviere_loin).to.equal(nil)
		end)
		it("grillons la nuit seulement ; forge près de la forge", function()
			expect(Ambiance.levels(ctx(), false).grillons).to.equal(nil)
			expect(Ambiance.levels(ctx({ night = true }), false).grillons).to.be.ok()
			local forge = Ambiance.levels(ctx({ x = -30, z = 7008 }), false)
			expect(forge.forge).to.be.ok()
		end)
		it("le vent suit Wind : plus fort en rafale qu'en accalmie", function()
			local calme = Ambiance.windLevel(0.3, 0)
			local rafale = Ambiance.windLevel(1, 1)
			expect(rafale > calme).to.equal(true)
			expect(rafale <= 1 and calme >= 0).to.equal(true)
		end)
		it("jamais deux couches d'une même famille au-delà du poids 1", function()
			local n = Ambiance.normalize({ vent_herbe = 0.9, vent_feuilles = 0.9 })
			expect(n.vent_herbe + n.vent_feuilles <= 1.0001).to.equal(true)
		end)
		it("le budget de voix tient sur téléphone, partout", function()
			for _, x in { -900, -250, -30, -100 } do
				for _, z in { 6702, 7008, 7150, 7450 } do
					for _, night in { true, false } do
						for _, water in { 3, 30, 100 } do
							local l = Ambiance.levels(
								ctx({ x = x, z = z, night = night, water = water }),
								true
							)
							local count = 0
							for _ in l do
								count += 1
							end
							expect(count <= Data.maxLoops.mobile).to.equal(true)
						end
					end
				end
			end
		end)
		it("chaque heure a une ambiance audible", function()
			for _, night in { true, false } do
				local l = Ambiance.levels(ctx({ night = night, x = -250, z = 7150 }), true)
				expect(next(l)).to.be.ok()
			end
		end)
	end)

	describe("cloche et fondu", function()
		it("version lointaine au-delà de farFrom, silence au-delà de la portée", function()
			expect(Ambiance.bellFile(50)).to.equal("amb_cloche_a")
			expect(Ambiance.bellFile(Data.bell.farFrom + 1)).to.equal("amb_cloche_b")
			expect(Ambiance.bellFile(Data.bell.maxDistance + 1)).to.equal(nil)
		end)
		it(
			"sonne aux heures prévues, y compris au passage de minuit sans fausse alerte",
			function()
				expect(Ambiance.bellHour(5.99, 6.01)).to.equal(6)
				expect(Ambiance.bellHour(7, 7.2)).to.equal(nil)
				expect(Ambiance.bellHour(23.9, 0.1)).to.equal(nil)
			end
		)
		it("le fondu rejoint la cible sans la dépasser", function()
			local v = 0
			for _ = 1, 100 do
				v = Ambiance.fade(v, 0.5, 0.1)
			end
			expect(v).to.equal(0.5)
		end)
	end)
end
