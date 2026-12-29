--!nocheck
-- Forge en cinq gestes : la qualité (guide §7.2), l'échange en cours, et la première arme d'un profil neuf avec ce
-- que le Val d'Aube donne à la récolte (mêmes tables que le serveur).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function shared(path)
	if game ~= nil then
		local node = game:GetService("ReplicatedStorage").Shared
		for _, name in string.split(path, "/") do
			node = node[name]
		end
		return (require :: any)(node)
	end
	return (require :: any)("../src/shared/" .. path)
end
local Textes = shared("data/textes/Forge")
local GatherRegions = shared("data/GatherRegions")
local Data = Loader.load("data", "ForgeGestesData")
local ForgeGestes = Loader.load("logic", "ForgeGestes")
local ForgeSeance = Loader.load("logic", "ForgeSeance")
local GatherSpots = Loader.load("logic", "GatherSpots")
local Forge = Loader.load("logic", "Forge")
local EquipmentData = Loader.load("data", "EquipmentData")
local MaterialData = Loader.load("data", "MaterialData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ItemStats = Loader.load("logic", "ItemStats")

local forge = Forge.new(EquipmentData)
local schema = DataSchema.new(PlayerDefaults)

-- Tous les gestes justes pour du métal « franc » (fer), un cœur de bois et un manche de bois.
local JUSTE = {
	arme = "epees",
	metal = "fer_brut",
	coeur = "bois_cendre",
	manche = "bois_cendre",
	chauffe = "sombre",
	frappe = "torsader",
	feu = "eau",
	plongee = "coup",
	finition = "graver",
}

local function demande()
	return {
		forge = forge,
		effective = 1,
		weapons = WeaponCatalog.weapons,
		rng = function()
			return 0.5
		end,
		uid = function()
			return "lame-1"
		end,
		artisan = "Kaïn",
		jour = 20448,
		lieu = "val_daube",
	}
end

local function profil()
	local data = schema.default(0)
	data.materials = { fer_brut = 8, bois_cendre = 4 }
	return data
end

return function()
	local regles = ForgeGestes.new(nil)

	describe("Forge en cinq gestes : la qualité", function()
		it("40 sans un geste juste, 88 avec les quatre, 100 avec une main sûre", function()
			local faux = table.clone(JUSTE)
			faux.chauffe, faux.frappe, faux.plongee, faux.finition =
				"vif", "plier", "lente", "polir"
			expect(regles.qualite(faux, 1)).to.equal(40)
			expect(regles.qualite(JUSTE, 1)).to.equal(88)
			expect(regles.qualite(JUSTE, 48)).to.equal(100)
			expect(regles.qualite(JUSTE, 500)).to.equal(100)
		end)

		it("la fourchette se resserre et ne révèle rien avant le geste", function()
			local avant = regles.bornesQualite({}, 1, 0)
			expect(avant.min).to.equal(40)
			expect(avant.max).to.equal(88)
			-- Carte essayée mais geste pas fait : rien ne bouge.
			expect(regles.bornesQualite(JUSTE, 1, 1).min).to.equal(40)
			for faites = 1, 5 do
				local apres = regles.bornesQualite(JUSTE, 1, faites)
				assert(
					apres.min >= avant.min and apres.max <= avant.max,
					"la fourchette s'élargit"
				)
				avant = apres
			end
			expect(avant.min).to.equal(avant.max)
		end)

		it("chaque choix jugé est juste pour une matière au moins", function()
			for id, accord in Data.qualite.accords do
				local justes = {}
				for _, valeur in accord.juste do
					justes[valeur] = true
				end
				for _, rubrique in Data.rubriques do
					if rubrique.id == id then
						for _, choix in rubrique.choix do
							assert(justes[choix.id], `{id} {choix.id} n'est jamais juste`)
						end
					end
				end
			end
		end)

		it("de 0,90 à 1,10 sur la puissance, une seule fois ; absente, aucun effet", function()
			expect(ItemStats.qualityFactor(nil)).to.equal(1)
			expect(ItemStats.qualityFactor(0)).to.be.near(0.9, 1e-9)
			expect(ItemStats.qualityFactor(50)).to.be.near(1, 1e-9)
			expect(ItemStats.qualityFactor(100)).to.be.near(1.1, 1e-9)
			expect(ItemStats.itemBonus({})).to.equal(1)
			expect(ItemStats.itemBonus({ quality = 100 })).to.be.near(1.1, 1e-9)
		end)

		it(
			"à niveau, rareté et modèle égaux, la pire arme forgée bat la meilleure trouvée",
			function()
				local forgee =
					ItemStats.itemBonus({ smithName = "Kaïn", quality = Data.qualite.base })
				local trouvee = ItemStats.itemBonus({ quality = 60 })
				assert(forgee > trouvee, `{forgee} contre {trouvee}`)
			end
		)

		it("l'arme forgée la porte, et la puissance rangée reste celle de la formule", function()
			local data = profil()
			local resultat = regles.forger(data, JUSTE, demande())
			assert(resultat.ok, tostring(resultat.raison))
			expect(resultat.item.quality).to.equal(88)
			local variante = 1
			for _, arme in WeaponCatalog.weapons do
				if arme.id == resultat.item.defId then
					variante = arme.itemLevel
				end
			end
			expect(resultat.item.power).to.equal(
				ItemStats.power(resultat.item.itemLevel, resultat.item.rarity, variante)
			)
			assert(schema.validate(data))
		end)

		it("deux qualités différentes ne s'empilent pas", function()
			local function objet(id, quality)
				return {
					id = id,
					defId = "epees_001",
					itemLevel = 10,
					rarity = "commun",
					quality = quality,
				}
			end
			local piles = ItemStats.groupItems({ objet("a", 30), objet("b", 55), objet("c", 30) })
			expect(#piles).to.equal(2)
		end)

		it("chaque mot de qualité a son texte dans les deux langues", function()
			for q = 0, 100 do
				local cle = "forge_qualite_" .. ItemStats.qualityWord(q)
				assert(Textes.fr[cle] and Textes.en[cle], cle)
			end
			for _, etape in { "chauffer", "frapper", "tremper" } do
				assert(
					Textes.fr["forge5_non_" .. etape] and Textes.en["forge5_non_" .. etape],
					etape
				)
			end
		end)
	end)

	describe("Forge en cinq gestes : matières promises dans un échange", function()
		it(
			"le dernier geste refuse sans rien prendre, puis passe quand l'offre est retirée",
			function()
				local data = profil()
				local promis = { fer_brut = 6 }
				local t = 0
				local seance = ForgeSeance.new({
					regles = regles,
					forge = forge,
					weapons = WeaponCatalog.weapons,
					data = function()
						return data
					end,
					lieu = function()
						return "val_daube"
					end,
					effective = function()
						return 1
					end,
					artisan = function()
						return "Kaïn"
					end,
					maintenant = function()
						return t
					end,
					jour = function()
						return 20448
					end,
					rng = function()
						return 0.5
					end,
					uid = function()
						return "arme-1"
					end,
					gele = function(_, cle)
						return promis[cle] or 0
					end,
				})
				local vue = seance.ouvrir("j").vue
				for _ = 1, 4 do
					for _, rubrique in vue.rubriques do
						if not rubrique.choisi then
							vue = seance.choisir("j", rubrique.id, JUSTE[rubrique.id]).vue
						end
					end
					t += 60
					local reponse = seance.valider("j", vue.etape)
					assert(reponse.ok, tostring(reponse.raison))
					expect(reponse.juste ~= false).to.equal(true)
					vue = reponse.vue
				end
				seance.choisir("j", "finition", "graver")
				t += 60
				expect(seance.finir("j", vue.ticket, "sans", "").raison).to.equal("in_trade")
				expect(data.materials.fer_brut).to.equal(8)
				expect(next(data.items)).to.equal(nil)
				promis = {}
				local fin = seance.finir("j", vue.ticket, "sans", "")
				assert(fin.ok, tostring(fin.raison))
				expect(fin.qualite).to.equal(88)
			end
		)
	end)

	describe("Forge en cinq gestes : la première arme au Val d'Aube", function()
		-- Ce qu'un débutant peut récolter : gisements de niveau 1, à toute heure, partout où la sorte pousse.
		local function recolte(sorte)
			local cfg = GatherRegions.regions.val_d_aube.kinds[sorte]
			local trouves = {}
			for biome in cfg.biomes do
				for hour = 0, 23 do
					for _, entry in
						GatherSpots.pool(cfg, GatherRegions.rules, hour, 1, biome, false)
					do
						trouves[entry.id] = true
					end
				end
			end
			return trouves
		end

		it("profil neuf : trois du même minerai et trois du même bois suffisent", function()
			local minerais, bois = {}, {}
			for id in recolte("minerai") do
				if ForgeGestes.nature("metal", id) then
					table.insert(minerais, id)
				end
			end
			for id in recolte("arbre") do
				if ForgeGestes.nature("coeur", id) and ForgeGestes.nature("manche", id) then
					table.insert(bois, id)
				end
			end
			assert(#minerais >= 3, "trop peu de minerais au niveau 1")
			assert(#bois >= 5, "trop peu de bois au niveau 1")
			for _, minerai in minerais do
				assert(MaterialData.byId[minerai], minerai)
				for _, essence in bois do
					local data = schema.default(0)
					data.materials = { [minerai] = 3, [essence] = 3 }
					local decisions = table.clone(JUSTE)
					decisions.metal, decisions.coeur, decisions.manche = minerai, essence, essence
					local resultat = regles.forger(data, decisions, demande())
					assert(resultat.ok, `{minerai} + {essence} : {resultat.raison}`)
					expect(ItemStats.canEquip(data.level, resultat.item.itemLevel)).to.equal(true)
					expect(next(data.materials)).to.equal(nil)
				end
			end
		end)

		it("des filons de métal sont posés près du village", function()
			local n = 0
			for _, spot in GatherRegions.regions.val_d_aube.spots do
				if spot.kind == "minerai" then
					n += 1
				end
			end
			assert(n >= 1, "aucun filon posé")
		end)
	end)
end
