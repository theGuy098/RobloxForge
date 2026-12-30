--!nocheck
-- Présence des personnages par joueur : chapitres 0 à 8, choix, et Haldren avant et après.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function part(folder, name)
	if game ~= nil then
		local data =
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("data")
		return require(data[folder][name])
	end
	return Loader.load("data", folder .. "/" .. name)
end
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end

local PresenceRecit = Loader.load("logic", "PresenceRecit")
local Presences = serverPart("Presences")

local modules = { part("histoire", "Prologue"), part("histoire", "Chapitre1") }
for i = 2, 8 do
	table.insert(modules, serverPart("Chapitre" .. i))
end
local Recit = part("histoire", "Recit").build(modules)

local people = {}
for _, person in Recit.people do
	people[person.id] = true
end
for id in Recit.postes do
	people[id] = true
end

local function etat(npcId, quete, objectif, drapeaux)
	return PresenceRecit.etat(
		Presences,
		npcId,
		{ quete = quete, objectif = objectif, drapeaux = drapeaux }
	)
end
local function vu(npcId, quete, objectif, drapeaux)
	return PresenceRecit.affichage(etat(npcId, quete, objectif, drapeaux))
end

-- Choix qui satisfont les conditions d'un objectif, ou nil si elles contredisent la base.
local function choix(when, base)
	local flags = table.clone(base)
	for _, condition in when or {} do
		local name, value = string.match(condition, "^flag:([%w_]+)=([%w_]+)$")
		if name then
			if flags[name] ~= nil and flags[name] ~= value then
				return nil
			end
			flags[name] = value
		end
	end
	for _, condition in when or {} do
		local name, value = string.match(condition, "^!flag:([%w_]+)=([%w_]+)$")
		if name and flags[name] == value then
			return nil
		end
	end
	return flags
end

return function()
	describe("PresenceRecit", function()
		it("chaque scène auprès d'un personnage le trouve présent, à chaque choix", function()
			local checked, chapters = 0, {}
			for _, quest in Recit.quests do
				for index, objective in quest.objectives do
					local scene = objective.scene and Recit.scenes[objective.scene]
					local id = if scene then scene.npcId else objective.target
					if people[id] and objective.at == nil then
						for _, cachette in { "dite", "tue" } do
							for _, pelerinage in { "arrete", "infiltre" } do
								local flags = choix(
									objective.when,
									{ cachette = cachette, pelerinage = pelerinage }
								) or choix(objective.when, {})
								local shown = vu(id, quest.id, index, flags)
								if shown ~= "ici" then
									error(quest.id .. "/" .. index .. " : " .. id .. " " .. shown)
								end
								checked += 1
							end
						end
						chapters[string.sub(quest.id, 1, 2)] = true
					end
				end
			end
			if checked < 100 then
				error("trop peu de scènes : " .. checked)
			end
			for i = 0, 8 do
				expect(chapters["c" .. i]).to.equal(true)
			end
		end)

		it("ne nomme que des personnages et des quêtes qui existent", function()
			for id, regles in Presences do
				expect(people[id]).to.equal(true)
				for _, regle in regles do
					for _, place in { regle.de, regle.avant } do
						local id_, numero = PresenceRecit.lire(place)
						local quest = Recit.byId[id_]
						expect(quest).to.be.ok()
						expect(numero <= #quest.objectives).to.equal(true)
					end
					if regle.lieu then
						expect(Recit.points[regle.lieu]).to.be.ok()
					end
				end
			end
		end)

		it("Haldren : à sa forge avant de partir, la forge seule après", function()
			expect(vu("val_daube_forgeron", "c0_00", 1)).to.equal("ici")
			expect(vu("val_daube_forgeron", "c5_08", 5)).to.equal("ici")
			for _, quete in { "c6_01", "c6_05", "c6_08", "c7_01", "c7_10", "c8_12" } do
				expect(vu("val_daube_forgeron", quete, 1)).to.equal("forge")
			end
			expect(vu("val_daube_forgeron", nil)).to.equal("forge")
			expect(etat("val_daube_forgeron", "c6_05", 4).lieu).to.equal("feu_de_haldren")
		end)

		it("Haldren sous la montagne : avant, pendant, après sa mort", function()
			expect(vu("atelier_haldren", "c0_00", 1)).to.equal("cache")
			expect(vu("atelier_haldren", "c7_06", 3)).to.equal("cache")
			expect(vu("atelier_haldren", "c7_07", 1)).to.equal("ici")
			expect(vu("atelier_haldren", "c7_09", 2)).to.equal("ici")
			expect(vu("atelier_haldren", "c7_09", 3)).to.equal("forge")
			expect(vu("atelier_haldren", "c8_01", 1)).to.equal("forge")
			expect(vu("atelier_haldren", nil)).to.equal("forge")
		end)

		it("suit les choix et les moments", function()
			local dite, tue = { cachette = "dite" }, { cachette = "tue" }
			expect(vu("hautepine_revenu", "c1_07", 1, dite)).to.equal("cache")
			expect(vu("hautepine_revenu", "c3_08", 1, dite)).to.equal("ici")
			expect(vu("hautepine_revenu", "c3_08", 2, tue)).to.equal("cache")
			local arrete, infiltre = { pelerinage = "arrete" }, { pelerinage = "infiltre" }
			expect(vu("val_daube_nils", "c6_03", 1)).to.equal("ici")
			expect(vu("val_daube_nils", "c6_04", 1)).to.equal("cache")
			expect(vu("val_daube_nils", "c6_08", 1, arrete)).to.equal("cache")
			expect(vu("val_daube_nils", "c6_08", 2, infiltre)).to.equal("ici")
			expect(vu("val_daube_nils", "c7_01", 1, arrete)).to.equal("ici")
			expect(vu("visiteur", "c7_08", 1)).to.equal("cache")
			expect(vu("visiteur", "c7_08", 2)).to.equal("ici")
			expect(vu("visiteur", "c7_09", 1)).to.equal("cache")
			expect(vu("port_de_mareval_gardien", "c2_08", 3)).to.equal("cache")
			expect(vu("port_de_mareval_gardien", "c2_08", 4)).to.equal("ici")
			expect(vu("selvent_envoye", "c4_04", 1)).to.equal("cache")
			expect(vu("selvent_envoye", "c4_07", 2)).to.equal("ici")
			expect(vu("selvent_envoye", "c5_01", 1)).to.equal("cache")
			expect(vu("val_daube_doyenne", "c7_10", 3)).to.equal("ici")
		end)
	end)
end
