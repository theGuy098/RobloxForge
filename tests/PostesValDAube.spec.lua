--!nocheck
-- Repères des postes du Val d'Aube : la logique (partout) et le service sur le faux serveur (Lune).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Logic = Loader.load("logic", "PostesValDAube")
local Data = Loader.load("data", "PostesValDAubeData")

local function plat()
	return 70
end

return function()
	describe("PostesValDAube", function()
		it("tourne un point avec le bâtiment (+z vers +x à 90 degrés)", function()
			local p = Logic.monde({ x = 10, y = 5, z = 20, lacet = 90 }, { x = 0, y = 2, z = 3 })
			expect(math.abs(p.x - 13) < 1e-9).to.equal(true)
			expect(p.y).to.equal(7)
			expect(math.abs(p.z - 20) < 1e-9).to.equal(true)
		end)

		it("sert la forge, l'atelier, la boutique, les livres et le feu", function()
			local vues = {}
			for _, r in Logic.plan(Data, plat) do
				for _, e in r.etiquettes do
					vues[e] = r
				end
			end
			for _, e in { "Forge", "Workstation", "PotionShop", "ClassShop", "FeuDeRepos" } do
				expect(vues[e]).to.be.ok()
			end
			expect(math.abs(vues.Forge.position.y - 73.1) < 1e-9).to.equal(true)
		end)

		it("garde chaque repère dans l'emprise de son bâtiment", function()
			for _, poste in Data.postes do
				local e = Data.lots[poste.lot].emprise
				expect(poste.point.x > e.x0 and poste.point.x < e.x1).to.equal(true)
				expect(poste.point.z > e.z0 and poste.point.z < e.z1).to.equal(true)
			end
		end)

		it("préfère le bâtiment posé au plan", function()
			local reperes = Logic.plan(Data, plat, { forge = { x = 0, y = 10, z = 0, lacet = 0 } })
			expect(reperes[1].position.x).to.equal(Data.postes[1].point.x)
			expect(reperes[1].position.y).to.equal(10 + Data.postes[1].point.y)
		end)

		it("ne double pas un vrai poste proche, mais ignore un poste lointain", function()
			local enclume = Logic.plan(Data, plat)[1].position
			local function compte(existants)
				return #Logic.plan(Data, plat, nil, existants)
			end
			local tous = #Data.postes
			expect(compte({ Forge = { enclume } })).to.equal(tous - 1)
			expect(compte({ Forge = { { x = enclume.x + 500, y = 0, z = enclume.z } } })).to.equal(
				tous
			)
		end)
	end)

	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")

	local function monde()
		local tagged, added = {}, {}
		local function signal(tag)
			added[tag] = added[tag] or {}
			return added[tag]
		end
		local collection = {
			AddTag = function(_, item, tag)
				tagged[tag] = tagged[tag] or {}
				table.insert(tagged[tag], item)
				for _, callback in table.clone(signal(tag)) do
					callback(item)
				end
			end,
			GetTagged = function(_, tag)
				local list = {}
				for _, item in tagged[tag] or {} do
					if item.Parent ~= nil and item.Parent.Parent ~= nil then
						table.insert(list, item)
					end
				end
				return list
			end,
			HasTag = function(_, item, tag)
				return table.find(tagged[tag] or {}, item) ~= nil
			end,
			GetInstanceAddedSignal = function(_, tag)
				local list = signal(tag)
				return {
					Connect = function(_, callback)
						table.insert(list, callback)
						return {
							Disconnect = function()
								table.remove(list, table.find(list, callback))
							end,
						}
					end,
				}
			end,
		}
		local m = Faux.monde({ services = { CollectionService = collection } })
		return m, m.service("PostesValDAubeService")
	end
	local function dossier(m)
		return m.workspace:FindFirstChild("PostesValDAube")
	end
	local function reel(m, tag, position)
		local dossierReel = m.create("Folder")
		dossierReel.Parent = m.workspace
		local part = m.create("Part")
		part.Position = position
		part.Parent = dossierReel
		m.collection:AddTag(part, tag)
		return part
	end

	describe("PostesValDAubeService", function()
		it("pose des repères invisibles et traversables, une fois, puis les retire", function()
			local m, Service = monde()
			Service.start()
			Service.start()
			local parts = dossier(m):GetChildren()
			expect(#parts).to.equal(#Data.postes)
			for _, part in parts do
				expect(part.Transparency).to.equal(1)
				expect(part.CanCollide).to.equal(false)
				expect(part.CanQuery).to.equal(false)
				expect(part.Anchored).to.equal(true)
			end
			local livres = dossier(m):FindFirstChild("Poste_livres")
			expect(livres:GetAttribute("ClassShop")).to.equal(true)
			expect(dossier(m):FindFirstChild("Poste_etabli"):FindFirstChild("AtelierOuvrir")).to.be.ok()
			Service.stop()
			expect(dossier(m)).to.equal(nil)
			expect(#m.collection:GetTagged("Forge")).to.equal(0)
		end)

		it("pose au sol du relief réel du village", function()
			local m, Service = monde()
			Service.start()
			for _, part in dossier(m):GetChildren() do
				expect(part.Position.Y > 60 and part.Position.Y < 90).to.equal(true)
			end
		end)

		it("s'efface devant un vrai poste, présent avant ou arrivé après", function()
			local m, Service = monde()
			Service.start()
			local enclume = dossier(m):FindFirstChild("Poste_enclume").Position
			reel(m, "Forge", enclume)
			expect(dossier(m):FindFirstChild("Poste_enclume")).to.equal(nil)
			Service.stop()
			Service.start()
			expect(dossier(m):FindFirstChild("Poste_enclume")).to.equal(nil)
			expect(dossier(m):FindFirstChild("Poste_etabli")).to.be.ok()
		end)
	end)
end
