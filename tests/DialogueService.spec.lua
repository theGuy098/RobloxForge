--!nocheck
-- Le vrai DialogueService, joué sous Lune : effets appliqués, conditions lues dans le profil (PD §24.1 n° 3).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Harness = (require :: any)(
	if game ~= nil
		then (script :: any).Parent.support.ServiceHarness
		else "./support/ServiceHarness"
)
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local HALVARD = "anse_aux_mouettes_maitre_guilde"

local function profile()
	return DataSchema.new(PlayerDefaults).default(1800000000)
end

local function world(data)
	local grants = {}
	local w = Harness.new({
		["src/server/persistence/DataService"] = {
			get = function()
				return data
			end,
		},
		["src/server/services/ProgressionService"] = {
			levelOf = function()
				return data.level
			end,
			grant = function(_, xp, ecus)
				table.insert(grants, { xp = xp, ecus = ecus })
				data.xp += xp
				data.ecus += ecus
				return 0
			end,
			pushInitial = function() end,
		},
		["src/server/services/ForgeService"] = { pushInitial = function() end },
		["src/server/services/CraftingService"] = { pushInitial = function() end },
		["src/server/services/ClassService"] = { pushInitial = function() end },
		["src/server/services/GameEvents"] = { emit = function() end },
	})
	w.grants = grants
	local service = w.load("src/server/services/DialogueService")
	service.start({
		positionOf = function()
			return Harness.vector(2, 0, 0)
		end,
	})
	return w, service
end

local function pick(w, player, text)
	local view = w.last(player, "DialogueNode")
	for _, option in view.options do
		if option.text == text then
			w.fire(player, "DialogueChoose", option.index)
			return w.last(player, "DialogueNode")
		end
	end
	error("réponse absente : " .. text)
end

return function()
	if not Harness.available then
		return
	end

	describe("DialogueService : effets", function()
		it("un objet promis arrive vraiment dans le sac, une seule fois", function()
			local data = profile()
			local w = world(data)
			local player = Harness.player(1)
			for _ = 1, 2 do
				w.fire(player, "DialogueOpen", HALVARD)
				pick(w, player, "Parle-moi de la guilde.")
				local view = pick(w, player, "Et les ressources ?")
				for _, option in view.options do
					if not option.exit or option.index > 0 then
						w.fire(player, "DialogueChoose", option.index)
						break
					end
				end
			end
			expect(data.materials.fil_lin).to.equal(1)
		end)

		it("la réputation promise est inscrite dans le profil", function()
			local data = profile()
			data.mainQuest.current = "autre"
			local w = world(data)
			local player = Harness.player(1)
			w.fire(player, "DialogueOpen", HALVARD)
			pick(w, player, "Je cherche une occupation.")
			pick(w, player, "Je prends la mission.")
			pick(w, player, "Merci, Maître.")
			expect(data.reputation.anse_aux_mouettes.points).to.equal(5)
		end)
	end)

	describe("DialogueService : conditions", function()
		it("une réponse liée à une quête faite apparaît quand la quête est faite", function()
			local data = profile()
			local w = world(data)
			local player = Harness.player(1)
			local function has(text)
				w.fire(player, "DialogueOpen", HALVARD)
				for _, option in w.last(player, "DialogueNode").options do
					if option.text == text then
						return true
					end
				end
				return false
			end
			expect(has("Je suis allé jusqu'à la cité de forge.")).to.equal(false)
			data.mainQuest.done.prologue_route = true
			expect(has("Je suis allé jusqu'à la cité de forge.")).to.equal(true)
		end)
	end)
end
