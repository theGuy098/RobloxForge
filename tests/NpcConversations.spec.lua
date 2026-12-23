--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Conversations visibles des scènes à deux : données (clés traduites, six échanges par ville) et ordonnanceur.
local NpcConversations = Loader.load("data", "NpcConversations")
local NpcHabitantsLocaux = Loader.load("data", "NpcHabitantsLocaux")
local NpcData = Loader.load("data", "NpcData")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local Conversations = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Conversations)
	else require("../src/shared/logic/npc/Conversations")

local timing = NpcConversations.timing
-- Échanges minimaux par ville (consigne : six).
local MIN_EXCHANGES = 6
-- Longueur maximale d'une réplique (caractères) : une bulle de téléphone tient sur deux lignes.
local MAX_LENGTH = 90

local function scene(id, distance, exchanges, ready)
	return {
		id = id,
		distance = distance,
		exchanges = exchanges or { 2, 2 },
		ready = ready ~= false,
	}
end

-- Rejoue l'ordonnanceur seconde par seconde et note les répliques affichées.
local function run(state, scenes, from, to, step)
	local shown = {}
	local t = from
	while t <= to do
		local line = Conversations.step(state, t, scenes, timing)
		if line ~= nil then
			table.insert(shown, {
				t = t,
				scene = line.scene,
				exchange = line.exchange,
				line = line.line,
				speaker = line.speaker,
			})
		end
		t += step
	end
	return shown
end

return function()
	describe("conversations des scènes", function()
		it(
			"chaque ville a au moins six échanges, tous traduits et à la bonne longueur",
			function()
				for placeId, scenes in NpcConversations.scenes do
					local count = 0
					for sceneId, exchanges in scenes do
						for n, lines in exchanges do
							count += 1
							for i = 1, lines do
								local key = NpcConversations.key(placeId, sceneId, n, i)
								expect(Strings.has(key)).to.equal(true)
								local fr = Strings.get(key)
								expect(#fr > 0 and utf8.len(fr) <= MAX_LENGTH).to.equal(true)
								expect(type(StringsEn[key])).to.equal("string")
								expect(StringsEn[key] ~= fr).to.equal(true)
								expect(utf8.len(StringsEn[key]) <= MAX_LENGTH).to.equal(true)
							end
						end
					end
					expect(count >= MIN_EXCHANGES).to.equal(true)
				end
				expect(next(NpcConversations.scenes) ~= nil).to.equal(true)
			end
		)

		it("chaque scène conversante a exactement deux membres dans la ville", function()
			for placeId, scenes in NpcConversations.scenes do
				for sceneId in scenes do
					local members = 0
					for _, h in NpcHabitantsLocaux.places[placeId] do
						if h.scene == sceneId then
							members += 1
						end
					end
					expect(members).to.equal(2)
				end
			end
			expect(NpcData.byId.anse_boulanger ~= nil).to.equal(true)
		end)

		it("rien ne se dit loin du joueur, ni si le couple est absent", function()
			local state = Conversations.new()
			expect(Conversations.step(state, 0, { scene("a", timing.range + 1) }, timing)).to.equal(
				nil
			)
			expect(Conversations.step(state, 1, { scene("a", 5, nil, false) }, timing)).to.equal(
				nil
			)
			expect(Conversations.step(state, 2, {}, timing)).to.equal(nil)
		end)

		it("les deux membres parlent à tour de rôle, l'un puis l'autre", function()
			local state = Conversations.new()
			local shown = run(state, { scene("a", 5, { 3 }) }, 0, 20, 0.2)
			local order = {}
			for _, line in shown do
				if order[#order] ~= line.line then
					table.insert(order, line.line)
					expect(line.speaker).to.equal((line.line - 1) % 2 + 1)
				end
			end
			expect(#order).to.equal(3)
			expect(order[1]).to.equal(1)
			expect(order[2]).to.equal(2)
			expect(order[3]).to.equal(3)
		end)

		it("une seule scène à la fois", function()
			local state = Conversations.new()
			local scenes = { scene("a", 5), scene("b", 8), scene("c", 12) }
			local shown = run(state, scenes, 0, 300, 0.25)
			-- À chaque instant au plus une réplique : et jamais deux scènes dans la même fenêtre d'échange.
			local last
			for _, line in shown do
				if last ~= nil and line.scene ~= last.scene then
					-- Un autre couple ne prend la parole qu'après le silence général.
					expect(line.t - last.t >= timing.globalPause - 0.01).to.equal(true)
				end
				last = line
			end
			local seen = {}
			for _, line in shown do
				seen[line.scene] = true
			end
			-- Les trois couples finissent par parler (le plus proche d'abord).
			expect(seen.a and seen.b and seen.c).to.equal(true)
			expect(shown[1].scene).to.equal("a")
		end)

		it("jamais en boucle rapprochée : un couple se tait entre deux échanges", function()
			local state = Conversations.new()
			local shown = run(state, { scene("a", 5, { 2, 2, 2 }) }, 0, 600, 0.25)
			local starts = {}
			local previous
			for _, line in shown do
				if
					line.line == 1
					and (previous == nil or previous.line ~= 1 or line.t - previous.t > 1)
				then
					table.insert(starts, line)
				end
				previous = line
			end
			expect(#starts >= 2).to.equal(true)
			for i = 2, #starts do
				expect(starts[i].t - starts[i - 1].t >= timing.exchangePause).to.equal(true)
				-- Pas deux fois le même échange de suite.
				expect(starts[i].exchange ~= starts[i - 1].exchange).to.equal(true)
			end
		end)

		it("l'échange s'interrompt quand le joueur s'éloigne", function()
			local state = Conversations.new()
			expect(Conversations.step(state, 0, { scene("a", 5) }, timing) ~= nil).to.equal(true)
			expect(Conversations.step(state, 1, { scene("a", timing.range + 5) }, timing)).to.equal(
				nil
			)
			-- Et il ne reprend pas avant le silence qui suit.
			expect(Conversations.step(state, 2, { scene("a", 5) }, timing)).to.equal(nil)
		end)

		it("le premier échange diffère d'un couple à l'autre", function()
			local first = {}
			for _, id in
				{
					"anse_aux_mouettes:fontaine",
					"port_de_mareval:filets",
					"brechemoulin_depart:champ",
					"x",
					"y",
				}
			do
				local state = Conversations.new()
				local line = Conversations.step(state, 0, { scene(id, 3, { 2, 2, 2 }) }, timing)
				first[line.exchange] = true
			end
			local kinds = 0
			for _ in first do
				kinds += 1
			end
			expect(kinds >= 2).to.equal(true)
		end)
	end)
end
