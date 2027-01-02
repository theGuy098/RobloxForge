--!nocheck
-- Petits travaux du Val d'Aube (drapeau `travauxVal`) : plus de chasse imposée au prologue, jamais deux chasses de
-- suite, personne n'est renvoyé en arrière, et le récit entier reste finissable avec eux.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Joueur = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)
local TravauxVal = Loader.load("data", "histoire/TravauxVal")
local Lieux = Loader.load("data", "histoire/Lieux")
local Progression = Loader.load("logic", "Progression")
local ProgressionData = Loader.load("data", "ProgressionData")

local StoryFlow = Joueur.StoryFlow
local TOUT = { peche = true, cuisine = true, recolte = true }
local progression = Progression.new(ProgressionData.xp)

local function prologue(recit)
	local list = {}
	for _, quest in recit.quests do
		if quest.chapter == "c0" then
			table.insert(list, quest)
		end
	end
	return list
end

-- Minutes de chasse imposées par les verrous de niveau, en ne comptant que l'expérience du récit.
local function chasse(recit)
	local level, xp, total = 1, 0, 0
	local detail = {}
	for _, quest in prologue(recit) do
		if level < quest.level then
			local manque = -xp
			for l = level, quest.level - 1 do
				manque += progression.xpRequired(l)
			end
			local minutes = manque / progression.xpPerMinute(level)
			total += minutes
			table.insert(detail, { quest.id, minutes })
			level, xp = quest.level, 0
		end
		local gain = progression.applyXp(level, xp, quest.reward.xp)
		level, xp = gain.level, gain.xp
	end
	return total, detail
end

return function()
	local avec = TravauxVal.inserer(Joueur.Recit, TOUT)

	describe("TravauxVal : les données", function()
		it("s'intercalent sans toucher au récit commun, et le récit reste valide", function()
			expect(Joueur.Recit.byId.t_farine).to.never.be.ok()
			expect(Joueur.Recit.scenes.t_farine_a).to.never.be.ok()
			expect(Joueur.Recit.points.sac_de_farine).to.never.be.ok()
			expect(#avec.quests).to.equal(#Joueur.Recit.quests + #TravauxVal.quests)
			expect(table.concat(StoryFlow.validate(avec), "\n")).to.equal(
				table.concat(StoryFlow.validate(Joueur.Recit), "\n")
			)
		end)

		it("chaque texte existe dans les deux langues et chaque point a une place", function()
			local textes = TravauxVal.textes()
			for _, quest in TravauxVal.quests do
				local copy = avec.byId[quest.id]
				expect(textes.fr[copy.title]).to.be.ok()
				expect(textes.en[copy.title]).to.be.ok()
				for _, objective in copy.objectives do
					expect(textes.fr[objective.label]).to.be.ok()
					expect(textes.en[objective.label]).to.be.ok()
				end
			end
			for id in TravauxVal.points do
				local x, z = Lieux.position(avec.points[id])
				expect(x).to.be.ok()
				expect(z).to.be.ok()
			end
		end)

		it("un métier éteint est remplacé par un geste simple", function()
			local sans = TravauxVal.inserer(Joueur.Recit, {})
			for _, quest in sans.quests do
				if quest.travail then
					for _, objective in quest.objectives do
						expect(objective.lien).to.never.be.ok()
						expect(objective.type ~= "gather").to.equal(true)
					end
				end
			end
		end)
	end)

	describe("TravauxVal : le rythme", function()
		it("plus aucune chasse imposée par le niveau au prologue", function()
			local avant, detailAvant = chasse(Joueur.Recit)
			local apres, detail = chasse(avec)
			for _, ligne in detailAvant do
				print("AVANT", ligne[1], string.format("%.1f", ligne[2]))
			end
			for _, ligne in detail do
				print("APRES", ligne[1], string.format("%.1f", ligne[2]))
			end
			expect(avant > 15).to.equal(true)
			expect(apres).to.equal(0)
		end)

		it("jamais deux chasses de suite", function()
			local avant = false
			for _, quest in prologue(avec) do
				for _, objective in quest.objectives do
					local kill = objective.type == "kill"
					expect(kill and avant).to.equal(false)
					avant = kill
				end
			end
		end)
	end)

	describe("TravauxVal : la sauvegarde", function()
		local function apres(saved)
			local state = StoryFlow.load(avec, saved)
			return state.current
		end

		it("un nouveau joueur fait le premier travail après La main bandée", function()
			expect(apres({ done = { c0_00 = true, c0_01 = true } })).to.equal("t_farine")
		end)

		it("qui a déjà dépassé un travail ne revient pas en arrière", function()
			local done = { c0_00 = true, c0_01 = true, c0_02 = true, c0_03 = true }
			expect(apres({ done = done })).to.equal("t_peche")
			done.c0_04, done.c0_05 = true, true
			expect(apres({ done = done })).to.equal("c0_06")
		end)

		it(
			"drapeau éteint en cours de travail : le récit reprend à la quête suivante",
			function()
				local state = StoryFlow.load(
					Joueur.Recit,
					{
						current = "t_peche",
						done = { c0_00 = true, c0_01 = true, c0_02 = true, c0_03 = true },
					}
				)
				expect(state.current).to.equal("c0_04")
			end
		)
	end)

	describe("TravauxVal : le récit entier avec les travaux", function()
		it("finissable dans les six mondes, avec départs et déconnexions", function()
			for index = 1, 12 do
				local plan = Joueur.planOf(index, {
					recit = avec,
					restless = index % 2 == 0,
					cut = index % 5 == 0,
					shuffle = index > 8,
				})
				local run = Joueur.play(plan, expect)
				expect(run.paid.t_farine).to.equal(1)
				expect(run.paid.t_bois).to.equal(1)
			end
		end)
	end)
end
