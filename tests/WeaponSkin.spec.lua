--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WeaponSkin = Loader.load("logic", "WeaponSkin")
local WeaponAccess = Loader.load("logic", "WeaponAccess")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local WeaponSkins = Loader.load("data", "WeaponSkins")
local Validators = Loader.load("logic", "Validators")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")

-- Fausse pièce : assez de Roblox pour tagRoles, roleOf et le renommage fait par LoadoutService.
local function fakePart(name)
	local attributes = {}
	return {
		Name = name,
		SetAttribute = function(_, key, value)
			attributes[key] = value
		end,
		GetAttribute = function(_, key)
			return attributes[key]
		end,
	}
end

-- Rôles que possède le modèle de cette arme (d'après son skin Origine).
local function rolesOf(key)
	local roles = {}
	for _, role in WeaponSkin.ROLES do
		if WeaponSkin.look(key, 1, nil, role) then
			table.insert(roles, role)
		end
	end
	return roles
end

local function modelKey(weapon)
	return WeaponAccess.modelName(weapon.id)
end

local function distance(a, b)
	return math.sqrt((a.r - b.r) ^ 2 + (a.g - b.g) ^ 2 + (a.b - b.b) ^ 2)
end

return function()
	describe("Skins d'armes : rôle des pièces tenues", function()
		it("sans attribut, une pièce renommée Core ou Piece n'a plus de rôle", function()
			expect(WeaponSkin.roleOf("Piece", nil)).to.equal(nil)
			expect(WeaponSkin.roleOf("Core", nil)).to.equal(nil)
			expect(WeaponSkin.roleOf("EPE-04_cuir", nil)).to.equal("cuir")
		end)

		it("l'attribut WeaponRole prime sur le nom et un rôle inconnu est ignoré", function()
			expect(WeaponSkin.roleOf("Piece", "tranchant")).to.equal("tranchant")
			expect(WeaponSkin.roleOf("EPE-04_cuir", "bois")).to.equal("bois")
			expect(WeaponSkin.roleOf("Piece", "brillant")).to.equal(nil)
			expect(WeaponSkin.roleOf("EPE-04_brillant", nil)).to.equal(nil)
		end)

		it(
			"après la construction en main, chaque pièce garde un rôle connu (12 catégories, 324 armes)",
			function()
				local categories = {}
				local checked = 0
				for _, weapon in WeaponCatalog.weapons do
					local key = modelKey(weapon)
					local roles = rolesOf(key)
					expect(#roles > 0).to.equal(true)
					local parts = {}
					for _, role in roles do
						table.insert(parts, fakePart(key .. "_" .. role))
					end
					expect(WeaponSkin.tagRoles(parts)).to.equal(#parts)
					-- Ce que fait LoadoutService.buildFromModel : le plus grand morceau devient Core.
					for index, part in parts do
						local expected = roles[index]
						part.Name = if index == 1 then "Core" else "Piece"
						expect(WeaponSkin.roleOf(part.Name, part:GetAttribute("WeaponRole"))).to.equal(
							expected
						)
					end
					categories[weapon.category] = true
					checked += 1
				end
				local count = 0
				for _ in categories do
					count += 1
				end
				expect(count).to.equal(12)
				expect(checked).to.equal(#WeaponCatalog.weapons)
			end
		)

		it("LoadoutService note les rôles avant de renommer les pièces", function()
			if game ~= nil then
				return -- lecture de fichier : Lune seulement
			end
			local fs = (require :: any)("@lune/fs")
			local source = fs.readFile("src/server/services/LoadoutService.lua")
			local tagged = string.find(source, "WeaponSkin.tagRoles(parts)", 1, true)
			local renamed = string.find(source, 'part.Name = if part == core then "Core"', 1, true)
			expect(tagged ~= nil).to.equal(true)
			expect(renamed ~= nil).to.equal(true)
			expect(tagged < renamed).to.equal(true)
		end)
	end)

	describe("Skins d'armes : données", function()
		it("chaque arme du catalogue a 3 skins nommés, aux mêmes rôles connus", function()
			for _, weapon in WeaponCatalog.weapons do
				local key = modelKey(weapon)
				expect(WeaponSkin.count(key)).to.equal(WeaponSkin.COUNT)
				local roles = rolesOf(key)
				expect(#roles >= 4).to.equal(true)
				for index = 1, WeaponSkin.COUNT do
					expect(#(WeaponSkin.name(key, index) or "") > 0).to.equal(true)
					for _, role in roles do
						expect(WeaponSkin.look(key, index, nil, role) ~= nil).to.equal(true)
					end
				end
			end
		end)

		it("les matières des données existent dans la table de codes", function()
			local known = {}
			for _, name in WeaponSkins.materials do
				known[name] = true
			end
			for _, weapon in WeaponCatalog.weapons do
				local key = modelKey(weapon)
				for index = 1, WeaponSkin.COUNT do
					for _, role in WeaponSkin.ROLES do
						local look = WeaponSkin.look(key, index, nil, role)
						if look then
							expect(known[look.material]).to.equal(true)
						end
					end
				end
			end
		end)

		it("les trois skins d'une arme se distinguent nettement (écart moyen RVB)", function()
			for _, weapon in WeaponCatalog.weapons do
				local key = modelKey(weapon)
				local roles = rolesOf(key)
				for _, pair in { { 1, 2 }, { 1, 3 }, { 2, 3 } } do
					local sum = 0
					for _, role in roles do
						sum += distance(
							WeaponSkin.look(key, pair[1], nil, role),
							WeaponSkin.look(key, pair[2], nil, role)
						)
					end
					expect(sum / #roles > 30).to.equal(true)
				end
			end
		end)
	end)

	describe("Skins d'armes : rareté sur l'objet", function()
		it("le commun reste sobre : couleur et matière du skin, reflet d'origine", function()
			local raw = WeaponSkin.look("EPE-01", 1, nil, "gemme")
			local common = WeaponSkin.look("EPE-01", 1, "commun", "gemme")
			expect(distance(raw, common)).to.equal(0)
			expect(raw.material).to.equal(common.material)
		end)

		it("le légendaire éclaire gemme et lueur en Neon et fait briller l'ornement", function()
			local gem = WeaponSkin.look("EPE-23", 2, "legendaire", "gemme")
			local glow = WeaponSkin.look("EPE-23", 2, "legendaire", "lueur")
			local ornament = WeaponSkin.look("EPE-23", 2, "legendaire", "orne")
			if gem then
				expect(gem.material).to.equal("Neon")
			end
			if glow then
				expect(glow.material).to.equal("Neon")
			end
			expect(ornament.reflectance >= 0.4).to.equal(true)
		end)

		it("l'écart avec le skin brut grandit avec la rareté", function()
			-- Ornement gris neutre (HAC-20, Origine) : l'écart ne dépend que du palier. Sur une couleur déjà
			-- proche de la teinte d'un palier, l'écart peut légitimement ne pas suivre l'ordre des raretés.
			local role = "orne"
			local last = -1
			for _, rarity in { "commun", "rare", "epique", "legendaire" } do
				local base = WeaponSkin.look("HAC-20", 1, nil, role)
				local seen = WeaponSkin.look("HAC-20", 1, rarity, role)
				local gap = distance(base, seen)
				expect(gap >= last).to.equal(true)
				last = gap
			end
			expect(last > 0).to.equal(true)
		end)

		it("sans gemme ni lueur, l'ornement porte seul la rareté", function()
			-- ARC-02 : arc sans gemme ni lueur.
			expect(WeaponSkin.look("ARC-02", 1, nil, "gemme")).to.equal(nil)
			expect(WeaponSkin.look("ARC-02", 1, nil, "lueur")).to.equal(nil)
			local base = WeaponSkin.look("ARC-02", 1, nil, "orne")
			local epic = WeaponSkin.look("ARC-02", 1, "epique", "orne")
			expect(distance(base, epic) > 20).to.equal(true)
		end)
	end)

	describe("Skins d'armes : choix validé par le serveur", function()
		local function everyone()
			return true
		end
		local function nobody()
			return false
		end

		it("accepte un numéro de 1 à 3 que le joueur possède", function()
			for index = 1, 3 do
				local verdict = WeaponSkin.validate("EPE-01", index, everyone)
				expect(verdict.ok).to.equal(true)
				expect(verdict.index).to.equal(index)
			end
		end)

		it("refuse une arme inconnue, un numéro absurde et un skin non possédé", function()
			expect(WeaponSkin.validate(nil, 2, everyone).reason).to.equal("unknown_weapon")
			expect(WeaponSkin.validate("ZZZ-99", 2, everyone).reason).to.equal("unknown_weapon")
			for _, bad in { 0, 4, 1.5, -1, "2", false } do
				expect(WeaponSkin.validate("EPE-01", bad, everyone).reason).to.equal("bad_index")
			end
			local locked = WeaponSkin.validate("EPE-01", 3, nobody)
			expect(locked.ok).to.equal(false)
			expect(locked.reason).to.equal("locked")
			expect(locked.index).to.equal(1)
		end)

		it("l'Origine est offerte à tous, pas les deux autres", function()
			expect(WeaponSkin.isFree(1)).to.equal(true)
			expect(WeaponSkin.isFree(2)).to.equal(false)
			expect(WeaponSkin.isFree(3)).to.equal(false)
			expect(WeaponSkin.indexOf(nil)).to.equal(1)
			expect(WeaponSkin.indexOf(9)).to.equal(1)
			expect(WeaponSkin.indexOf(3)).to.equal(3)
		end)
	end)

	describe("Skins d'armes : remote de choix", function()
		local definition
		for _, item in
			RemoteDefinitions.build(Validators, PlayerDefaults.statNames, PlayerDefaults.classIds)
		do
			if item.name == "WeaponSkinSelect" then
				definition = item
			end
		end

		it("est déclaré, côté client vers serveur, avec une cadence limitée", function()
			expect(definition ~= nil).to.equal(true)
			expect(definition.kind).to.equal("function")
			expect(#definition.args).to.equal(1)
			expect(definition.rate.capacity <= 5).to.equal(true)
			expect(definition.rate.refill <= 1).to.equal(true)
		end)

		it("n'accepte que les numéros de skin existants", function()
			local validator = definition.args[1]
			for index = 1, WeaponSkin.COUNT do
				expect((validator(index))).to.equal(true)
			end
			for _, bad in { 0, WeaponSkin.COUNT + 1, 1.5, -1, "2", false, {} } do
				expect((validator(bad))).to.equal(false)
			end
		end)
	end)

	describe("Skins d'armes : couleur d'entrée du Neon", function()
		it("assombrit et sature sans changer de teinte", function()
			local r, g, b = WeaponSkin.neonInput(255, 140, 40)
			expect(math.max(r, g, b) < 255 * 0.7).to.equal(true)
			expect(r > g and g > b).to.equal(true) -- même ordre des canaux : même teinte
			local before = (255 - 40) / 255
			local after = (math.max(r, g, b) - math.min(r, g, b)) / math.max(r, g, b)
			expect(after >= before).to.equal(true)
		end)

		it("garde le gris gris et le noir noir", function()
			local r, g, b = WeaponSkin.neonInput(200, 200, 200)
			expect(r).to.equal(g)
			expect(g).to.equal(b)
			expect(r < 200).to.equal(true)
			local nr, ng, nb = WeaponSkin.neonInput(0, 0, 0)
			expect(nr + ng + nb).to.equal(0)
		end)

		it("est appliquée à toute pièce rendue en Neon, et à elle seule", function()
			local neon, other = 0, 0
			for _, weapon in WeaponCatalog.weapons do
				local key = modelKey(weapon)
				for index = 1, WeaponSkin.COUNT do
					for _, role in WeaponSkin.ROLES do
						local look = WeaponSkin.look(key, index, "legendaire", role)
						if look and look.material == "Neon" then
							neon += 1
							expect(math.max(look.r, look.g, look.b) <= 255 * 0.62 + 1).to.equal(
								true
							)
						elseif look then
							other += 1
						end
					end
				end
			end
			expect(neon > 0).to.equal(true)
			expect(other > 0).to.equal(true)
		end)
	end)
end
