--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorMeshPlan = Loader.load("logic", "ArmorMeshPlan")
local ArmorData = Loader.load("data", "ArmorData")

local ROLES = ArmorMeshPlan.roles

-- Matières Roblox que le jeu emploie pour les armures (noms d'Enum.Material).
local ALLOWED = {
	Neon = true,
	Metal = true,
	Fabric = true,
	Leather = true,
	CorrodedMetal = true,
	Ice = true,
	DiamondPlate = true,
	Slate = true,
	Marble = true,
	Granite = true,
	Basalt = true,
	Rock = true,
	Glacier = true,
	Pebble = true,
}

return function()
	describe("Matières d'armure : une règle pour les Parts et les maillages", function()
		it("les 12 thèmes ont chacun une matière de plaque", function()
			expect(#ArmorData.themes).to.equal(12)
			for _, theme in ArmorData.themes do
				expect(ALLOWED[ArmorMeshPlan.plaque[theme.id] or ""]).to.equal(true)
			end
		end)

		it("12 thèmes x 3 matières x 7 rôles donnent une matière connue", function()
			for _, theme in ArmorData.themes do
				for _, material in ArmorData.materials do
					for _, role in ROLES do
						local name = ArmorMeshPlan.materialName(role, material, theme.id)
						expect(ALLOWED[name]).to.equal(true)
						local reflect = ArmorMeshPlan.reflectance(role, material)
						expect(reflect >= 0 and reflect <= 1).to.equal(true)
					end
				end
			end
		end)

		it("trim et dark ne divergent plus entre Parts et maillages", function()
			-- Plaque : dark suit la plaque du thème, trim reste du métal ; tissu et cuir : la matière du corps.
			expect(ArmorMeshPlan.materialName("dark", "plaque", "givre")).to.equal("Ice")
			expect(ArmorMeshPlan.materialName("main", "plaque", "givre")).to.equal("Ice")
			expect(ArmorMeshPlan.materialName("trim", "plaque", "givre")).to.equal("Metal")
			expect(ArmorMeshPlan.materialName("trim", "tissu", "givre")).to.equal("Fabric")
			expect(ArmorMeshPlan.materialName("dark", "cuir", "givre")).to.equal("Leather")
			expect(ArmorMeshPlan.materialName("glow", "tissu", "braise")).to.equal("Neon")
			expect(ArmorMeshPlan.materialName("main", "tissu", "braise", true)).to.equal("Neon")
			expect(ArmorMeshPlan.materialName("gold", "cuir", "braise")).to.equal("Metal")
			expect(ArmorMeshPlan.materialName("cloth", "plaque", "braise")).to.equal("Fabric")
		end)

		it("les primitives lumineuses n'ont aucun reflet, l'or brille plus que le tissu", function()
			expect(ArmorMeshPlan.reflectance("glow", "plaque")).to.equal(0)
			expect(ArmorMeshPlan.reflectance("main", "tissu", true)).to.equal(0)
			expect(
				ArmorMeshPlan.reflectance("gold", "tissu")
					> ArmorMeshPlan.reflectance("main", "tissu")
			).to.equal(true)
		end)

		it(
			"ArmorBuilder n'a plus de règle de matière à lui, et a une palette par thème",
			function()
				if game ~= nil then
					return -- lecture de fichier : Lune seulement
				end
				local fs = (require :: any)("@lune/fs")
				local source = fs.readFile("src/shared/logic/ArmorBuilder.lua")
				local _, calls = string.gsub(source, "ArmorMeshPlan.materialName%(", "")
				expect(calls >= 2).to.equal(true) -- partFor et recolor
				expect(string.find(source, "THEME_PLATE", 1, true)).to.equal(nil)
				for _, theme in ArmorData.themes do
					expect(string.find(source, "\t" .. theme.id .. " = ", 1, true) ~= nil).to.equal(
						true
					)
				end
			end
		)
	end)

	describe("Armures : deux tons par rôle", function()
		it("fait varier les rôles de surface, pas les autres", function()
			for _, role in { "main", "dark", "cloth" } do
				local seen = {}
				for index = 1, 10 do
					local tone = ArmorMeshPlan.tone(role, index)
					expect(tone >= 0.9 and tone <= 1.1).to.equal(true)
					seen[tone] = true
				end
				local count = 0
				for _ in seen do
					count += 1
				end
				expect(count >= 3).to.equal(true)
			end
			for _, role in { "glow", "trim", "gold", "metal" } do
				for index = 1, 10 do
					expect(ArmorMeshPlan.tone(role, index)).to.equal(1)
				end
			end
		end)

		it("est déterministe : la même primitive garde le même ton", function()
			for index = 1, 20 do
				expect(ArmorMeshPlan.tone("main", index)).to.equal(
					ArmorMeshPlan.tone("main", index)
				)
			end
			expect(ArmorMeshPlan.tone("main", 1)).to.equal(1)
		end)
	end)

	describe("Armures : compensation du tissu sombre", function()
		it("éclaircit le Fabric seulement", function()
			expect(ArmorMeshPlan.light("Fabric") > 1).to.equal(true)
			for _, name in { "Leather", "Metal", "Neon", "SmoothPlastic", "Rock", "inconnue" } do
				expect(ArmorMeshPlan.light(name)).to.equal(1)
			end
		end)

		it("s'applique à tous les rôles du tissu rendus en Fabric", function()
			for _, role in { "main", "trim", "dark", "cloth" } do
				local name = ArmorMeshPlan.materialName(role, "tissu", "givre")
				expect(name).to.equal("Fabric")
				expect(ArmorMeshPlan.light(name) > 1).to.equal(true)
			end
		end)
	end)

	describe("Armures : moins de petits détails", function()
		it("ne retire jamais une surface, même minuscule", function()
			for _, role in { "main", "dark", "cloth" } do
				expect(ArmorMeshPlan.isDetail(role, 0.001)).to.equal(false)
			end
		end)

		it("retire les petits accents et garde les grands", function()
			for _, role in { "trim", "gold", "metal", "glow" } do
				expect(ArmorMeshPlan.isDetail(role, 0.01)).to.equal(true)
				expect(ArmorMeshPlan.isDetail(role, 5)).to.equal(false)
			end
		end)
	end)
end
