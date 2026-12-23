--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local VfxRules = Loader.load("logic", "VfxRules")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local Themes = Loader.load("data", "combat/Themes")

return function()
	describe("budget", function()
		it("réduit les particules sur mobile sans les supprimer", function()
			local mobile = VfxRules.quality(true)
			expect(VfxRules.scaleCount(20, mobile.particleScale)).to.equal(10)
			expect(VfxRules.scaleCount(1, mobile.particleScale)).to.equal(1)
			expect(VfxRules.scaleCount(0, mobile.particleScale)).to.equal(0)
			expect(VfxRules.scaleCount(nil, 1)).to.equal(0)
		end)

		it("refuse un effet trop loin ou quand le budget est plein", function()
			local q = VfxRules.quality(false)
			expect(VfxRules.canPlay(q, 10, 0, false)).to.equal(true)
			expect(VfxRules.canPlay(q, q.maxDistance + 1, 0, true)).to.equal(false)
			expect(VfxRules.canPlay(q, 10, q.maxActive, false)).to.equal(false)
			expect(VfxRules.canPlay(q, 10, q.maxActive, true)).to.equal(true)
		end)
	end)

	describe("durées", function()
		it("garde la préparation et l'impact courts", function()
			local windup, tempo = VfxRules.timing(0.8, 2, false)
			expect(windup).to.equal(VfxRules.windupLimit)
			expect(tempo).to.equal(VfxRules.impactLimit)
			windup, tempo = VfxRules.timing(0.4, 2, true)
			expect(windup + tempo <= VfxRules.ultimateLimit + 1e-9).to.equal(true)
		end)

		it("raccourcit une couche trop longue", function()
			local delay, duration = VfxRules.clampLayer(0.3, 6, 0.8)
			expect(delay + duration <= 0.8 + 1e-9).to.equal(true)
			delay = VfxRules.clampLayer(3, 1, 0.8)
			expect(delay < 0.8).to.equal(true)
		end)
	end)

	describe("clés", function()
		it("compose les clés d'arme, d'armure et de monstre", function()
			expect(VfxRules.weaponStrike("arcs", false)).to.equal("attack_arcs")
			expect(VfxRules.weaponStrike("arcs", true)).to.equal("critical_arcs")
			expect(VfxRules.weaponAura("arcs", "commun")).to.equal(nil)
			expect(VfxRules.weaponAura("arcs", "epique")).to.equal("aura_arcs_epique")
			expect(VfxRules.armorAura("lourd", "rare")).to.equal("aura_lourd_rare")
			expect(VfxRules.armorAura(nil, "rare")).to.equal(nil)
			expect(VfxRules.armorEvent("hit", nil)).to.equal("hit_moyen")
			expect(VfxRules.monster("death", "gelatin")).to.equal("death_gelatin")
		end)
	end)

	describe("équipement montré", function()
		it("prend une épée commune par défaut", function()
			local category, rarity = VfxRules.pickWeapon({}, WeaponCatalog.weapons, nil)
			expect(category).to.equal("epees")
			expect(rarity).to.equal("commun")
		end)

		it("préfère la meilleure arme de la catégorie de la classe", function()
			local items = {
				a = { defId = "arcs_001", rarity = "rare", power = 10 },
				b = { defId = "epees_001", rarity = "legendaire", power = 90 },
			}
			local category, rarity = VfxRules.pickWeapon(items, WeaponCatalog.weapons, "arcs")
			expect(category).to.equal("arcs")
			expect(rarity).to.equal("rare")
		end)

		it("montre l'arme de la classe même sans en posséder", function()
			local category = VfxRules.pickWeapon({}, WeaponCatalog.weapons, "masses")
			expect(category).to.equal("masses")
		end)

		it("montre l'arme possédée quand la classe n'a pas de catégorie", function()
			local items = { a = { defId = "dagues_001", rarity = "epique", power = 5 } }
			local category, rarity = VfxRules.pickWeapon(items, WeaponCatalog.weapons, nil)
			expect(category).to.equal("dagues")
			expect(rarity).to.equal("epique")
		end)

		it("ne trouve une armure que si le joueur en possède une", function()
			expect(VfxRules.pickArmor({})).to.equal(nil)
			local kind, rarity =
				VfxRules.pickArmor({ a = { defId = "armure_lourd_001", rarity = "rare" } })
			expect(kind).to.equal("lourd")
			expect(rarity).to.equal("rare")
		end)
	end)

	describe("effets permanents", function()
		it("exige que toutes les couches bouclent", function()
			expect(VfxRules.isLooping({ layers = { { loop = true } } })).to.equal(true)
			expect(VfxRules.isLooping({ layers = { { loop = true }, {} } })).to.equal(false)
			expect(VfxRules.isLooping(nil)).to.equal(false)
		end)
	end)
	describe("plafond de particules", function()
		it("suit les préréglages : 150 en bas, 400 en haut, jamais au-delà", function()
			expect(VfxRules.particleCap("tres_bas")).to.equal(100)
			expect(VfxRules.particleCap("bas")).to.equal(150)
			expect(VfxRules.particleCap("moyen")).to.equal(280)
			expect(VfxRules.particleCap("haut")).to.equal(400)
			expect(VfxRules.particleCap(nil)).to.equal(150)
			expect(VfxRules.particleCap("inconnu")).to.equal(150)
		end)

		it("réserve la fin du plafond aux coups du joueur local", function()
			expect(VfxRules.admitParticles(0, 20, 150, false)).to.equal(20)
			expect(VfxRules.admitParticles(110, 30, 150, false)).to.equal(10)
			expect(VfxRules.admitParticles(120, 30, 150, false)).to.equal(0)
			expect(VfxRules.admitParticles(120, 30, 150, true)).to.equal(30)
			expect(VfxRules.admitParticles(140, 30, 150, true)).to.equal(10)
			expect(VfxRules.admitParticles(400, 5, 150, true)).to.equal(0)
			expect(VfxRules.admitParticles(0, -3, 150, true)).to.equal(0)
		end)
	end)

	describe("signature de couleur par catégorie", function()
		-- Table ANIMATION lue dans tools/gen_weapon_skins.py (la source du skin « Animation »), pas recopiée :
		-- { coup normal M1, compétence } par catégorie. Lecture de fichier : Lune seulement (nil dans Studio).
		local function readSkinAnimation(): { [string]: { { number } } }?
			if game ~= nil then
				return nil
			end
			local fs = (require :: any)("@lune/fs")
			local source: string = fs.readFile("tools/gen_weapon_skins.py")
			local _, bodyStart = string.find(source, "\nANIMATION = {", 1, true)
			local bodyEnd = string.find(source, "\n}", bodyStart or 1, true)
			assert(
				bodyStart ~= nil and bodyEnd ~= nil,
				"table ANIMATION introuvable dans gen_weapon_skins.py"
			)
			local body = string.sub(source, bodyStart, bodyEnd)
			local found = {}
			local pattern = '"([%l_]+)": %(%((%d+), (%d+), (%d+)%), %((%d+), (%d+), (%d+)%)%)'
			for category, r1, g1, b1, r2, g2, b2 in string.gmatch(body, pattern) do
				found[category] = {
					{ tonumber(r1) :: number, tonumber(g1) :: number, tonumber(b1) :: number },
					{ tonumber(r2) :: number, tonumber(g2) :: number, tonumber(b2) :: number },
				}
			end
			return found
		end
		local SKIN_ANIMATION = readSkinAnimation()

		it("lit bien les douze catégories du générateur de skins", function()
			if SKIN_ANIMATION == nil then
				return
			end
			local count = 0
			for category in SKIN_ANIMATION do
				count += 1
				expect(Themes.signatures[category]).to.be.ok()
			end
			expect(count).to.equal(12)
			for category in Themes.signatures do
				expect(SKIN_ANIMATION[category]).to.be.ok()
			end
		end)

		it("reprend exactement les couleurs du skin Animation", function()
			if SKIN_ANIMATION == nil then
				return
			end
			for category, colors in SKIN_ANIMATION do
				local signature = Themes.signatures[category]
				expect(signature).to.be.ok()
				for i = 1, 3 do
					expect(signature.color[i]).to.equal(colors[1][i])
					expect(signature.accent[i]).to.equal(colors[2][i])
				end
				expect(#signature.shape > 0).to.equal(true)
				expect(#signature.rhythm > 0).to.equal(true)
			end
		end)

		it("applique la signature telle quelle à une arme au thème par défaut", function()
			local main, accent, glow = VfxRules.signedPalette(
				"dagues",
				Themes.byCategory.dagues,
				{ 226, 232, 240 },
				{ 148, 163, 184 },
				{ 255, 255, 255 }
			)
			expect(main[1]).to.equal(150)
			expect(main[2]).to.equal(235)
			expect(main[3]).to.equal(200)
			expect(accent[1]).to.equal(110)
			expect(accent[2]).to.equal(60)
			expect(accent[3]).to.equal(140)
			expect(VfxRules.luminance(glow) > VfxRules.luminance(main)).to.equal(true)
		end)

		it("garde une part de la teinte d'une arme au thème de son nom", function()
			local main = VfxRules.signedPalette(
				"epees",
				"braise",
				{ 255, 122, 38 },
				{ 214, 40, 40 },
				{ 255, 214, 110 }
			)
			-- Entre le bleu de l'épée (160, 205, 255) et le orange de la braise (255, 122, 38).
			expect(main[1] > 160 and main[1] < 255).to.equal(true)
			expect(main[3] > 38 and main[3] < 255).to.equal(true)
		end)

		it("distingue les douze catégories : deux couleurs ne se confondent pas", function()
			local list = {}
			for category in Themes.signatures do
				table.insert(list, category)
			end
			table.sort(list)
			for i = 1, #list do
				for j = i + 1, #list do
					local a, b = Themes.signatures[list[i]].color, Themes.signatures[list[j]].color
					local distance = math.abs(a[1] - b[1])
						+ math.abs(a[2] - b[2])
						+ math.abs(a[3] - b[3])
					-- Les bâtons de givre et les lances sont voisins mais se distinguent par la forme.
					expect(distance >= 10).to.equal(true)
				end
			end
		end)

		it("laisse la palette inchangée pour une catégorie inconnue", function()
			local main = VfxRules.signedPalette("zzz", nil, { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 })
			expect(main[1]).to.equal(1)
		end)
	end)

	describe("lisibilité des télégraphes", function()
		local GRASS = { 92, 116, 62 }
		local SAND = { 196, 176, 134 }
		local SNOW = { 240, 244, 250 }
		local ROCK = { 112, 108, 102 }
		local CAVE = { 40, 38, 36 }
		local DANGERS = {
			rouge = { 255, 40, 40 },
			orange = { 230, 159, 0 },
			jaune = { 240, 228, 66 },
			ally = { 70, 235, 150 },
		}

		it("calcule un contraste WCAG connu", function()
			expect(math.abs(VfxRules.contrast({ 0, 0, 0 }, { 255, 255, 255 }) - 21) < 0.01).to.equal(
				true
			)
			expect(math.abs(VfxRules.contrast({ 90, 90, 90 }, { 90, 90, 90 }) - 1) < 1e-9).to.equal(
				true
			)
		end)

		it("garde un trait lisible (3:1) sur herbe, sable, neige, roche et grotte", function()
			for name, danger in DANGERS do
				for groundName, ground in
					{ herbe = GRASS, sable = SAND, neige = SNOW, roche = ROCK, grotte = CAVE }
				do
					local tone = VfxRules.telegraphTone(danger, ground)
					if tone.contrast < VfxRules.TELEGRAPH_MIN_CONTRAST then
						error(`{name} sur {groundName} : contraste {tone.contrast}`, 0)
					end
				end
			end
		end)

		it("assombrit le remplissage sur sol clair seulement", function()
			local onSnow = VfxRules.telegraphTone(DANGERS.rouge, SNOW)
			local onGrass = VfxRules.telegraphTone(DANGERS.rouge, GRASS)
			expect(onSnow.fillTransparency < onGrass.fillTransparency).to.equal(true)
			expect(onSnow.fill[1] < onGrass.fill[1]).to.equal(true)
			expect(VfxRules.telegraphTone(DANGERS.rouge, nil).fill[1]).to.equal(onGrass.fill[1])
		end)
	end)
end
