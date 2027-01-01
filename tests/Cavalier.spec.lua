--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Allures = Loader.load("logic/montures", "Allures")
local Securite = Loader.load("logic/montures", "Securite")
local MountFlow = Loader.load("logic", "MountFlow")
local Mounts = Loader.load("logic", "Mounts")
local MountData = Loader.load("data", "MountData")

local CALM = { inCombat = false, inCave = false, indoors = false }

local function monte(id: string)
	local flow = MountFlow.syncOwnership(MountFlow.new(), function(m)
		return m == id
	end)
	flow = MountFlow.requestSummon(flow, id, CALM, 0)
	flow = MountFlow.stepSummon(flow, 2, false, CALM)
	assert(flow.mounts.mounted == id, "monture non montée")
	return flow
end

local function calme(champs: { [string]: any }?)
	local s = {
		dansEau = false,
		plafondBas = false,
		enCombat = false,
		assis = false,
		vitesseY = 0,
	}
	for k, v in champs or {} do
		s[k] = v
	end
	return s
end

return function()
	describe("allures", function()
		it("choisit arrêt, pas, trot, galop et saut selon la vitesse", function()
			expect(Allures.choisir("arret", 0, false)).to.equal("arret")
			expect(Allures.choisir("arret", 6, false)).to.equal("pas")
			expect(Allures.choisir("pas", 16, false)).to.equal("trot")
			expect(Allures.choisir("trot", 28.8, false)).to.equal("galop")
			expect(Allures.choisir("galop", 28.8, true)).to.equal("saut")
		end)

		it("ne papillonne pas au seuil", function()
			expect(Allures.choisir("galop", Allures.SEUIL_GALOP - 0.5, false)).to.equal("galop")
			expect(Allures.choisir("trot", Allures.SEUIL_GALOP + 0.5, false)).to.equal("trot")
		end)

		it("cale les foulées sur la distance parcourue", function()
			local etat = Allures.nouveau()
			for _ = 1, 600 do
				Allures.avancer(etat, "jument_des_plaines", 1 / 60, 28.8, 0, false)
			end
			local attendu = 288 / Allures.foulee("galop", "jument_des_plaines")
			expect(math.abs(etat.cycles - attendu) < 0.01).to.equal(true)
		end)

		it("donne une pose finie pour chaque monture et chaque allure", function()
			for _, mount in MountData.list do
				local etat = Allures.nouveau()
				for _, cas in
					{ { 0, false }, { 6, false }, { 16, false }, { 30, false }, { 20, true } }
				do
					for _ = 1, 20 do
						local bete, cavalier =
							Allures.avancer(etat, mount.id, 1 / 30, cas[1], 10, cas[2])
						for _, pose in { bete, cavalier } do
							for _, t in pose do
								for _, v in t do
									expect(v == v and math.abs(v) < 10).to.equal(true)
								end
							end
						end
						expect(bete.HancheArG).to.be.ok()
						expect(cavalier.Root).to.be.ok()
					end
				end
			end
		end)
	end)

	describe("étriers et rênes", function()
		local function distance(a, b)
			return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
		end

		it("amène le pied sur une cible à portée, genou en avant, os non étirés", function()
			local depart, cible = { 0.5, 4.4, 0 }, { 0.95, 2.4, -0.4 }
			local cuisse, tibia, bout = Allures.membre(depart, cible, 1.2, 1.15, { 1, 0, -1 }, -1)
			expect(distance(bout, cible) < 1e-6).to.equal(true)
			local genou = {}
			for i = 1, 3 do
				genou[i] = depart[i] - cuisse.haut[i] * 1.2
			end
			expect(math.abs(distance(genou, cible) - 1.15) < 1e-6).to.equal(true)
			expect(genou[3] < cible[3]).to.equal(true)
			for _, b in { cuisse, tibia } do
				expect(math.abs(distance(b.droite, { 0, 0, 0 }) - 1) < 1e-6).to.equal(true)
				expect(b.droite[1] > 0).to.equal(true)
			end
		end)

		it("tend le membre sans le dépasser quand la cible est trop loin", function()
			local _, _, bout = Allures.membre({ 0, 0, 0 }, { 0, -9, 0 }, 1, 1, { 0, 0, -1 }, -1)
			expect(distance(bout, { 0, 0, 0 }) <= 2).to.equal(true)
		end)

		it("donne un harnais à chaque monture", function()
			for _, mount in MountData.list do
				local pied, main, mors = Allures.harnais(mount.id)
				expect(pied[2] > 0 and main[2] > pied[2]).to.equal(true)
				expect(mors[3] < main[3]).to.equal(true)
			end
		end)
	end)

	describe("descente et refus", function()
		it("fait descendre dans l'eau, au combat, sous un toit et en grande chute", function()
			expect(Securite.descente(calme())).to.equal(nil)
			expect(Securite.descente(calme({ dansEau = true }))).to.equal("swimming")
			expect(Securite.descente(calme({ enCombat = true }))).to.equal("in_combat")
			expect(Securite.descente(calme({ plafondBas = true }))).to.equal("indoors")
			expect(Securite.descente(calme({ vitesseY = -120 }))).to.equal("falling")
			expect(Securite.descente(calme({ vitesseY = -40 }))).to.equal(nil)
		end)

		it("refuse de monter en l'air", function()
			expect(Securite.refus(calme(), true)).to.equal("airborne")
			expect(Securite.refus(calme(), false)).to.equal(nil)
		end)

		it("distingue une téléportation d'un galop", function()
			expect(Securite.teleporte(38.4 / 60, 0, 0, 1 / 60)).to.equal(false)
			expect(Securite.teleporte(0, -8, 0, 0.05)).to.equal(false)
			expect(Securite.teleporte(500, 0, 200, 1 / 60)).to.equal(true)
		end)
	end)

	describe("corrections serveur", function()
		it("une monture épuisée ne regalope pas à chaque pas", function()
			local mount = Mounts.find("jument_des_plaines")
			local flow = monte(mount.id)
			for _ = 1, math.ceil(mount.enduranceSeconds * 10) + 1 do
				flow = MountFlow.stepMount(flow, 0.1, true)
			end
			local galop = 0
			-- Reprendre 30 % de son souffle demande 5,4 s : quatre secondes de trot au moins.
			for _ = 1, 40 do
				flow = MountFlow.stepMount(flow, 0.1, true)
				if MountFlow.mountSpeed(flow) > 16 then
					galop += 1
				end
			end
			expect(galop).to.equal(0)
			for _ = 1, 100 do
				flow = MountFlow.stepMount(flow, 0.1, false)
			end
			expect(MountFlow.mountSpeed(flow)).to.equal(mount.maxSpeedStudsPerSecond)
		end)

		it("un nouveau personnage est à pied", function()
			local flow = MountFlow.onRespawn(monte("mule_de_bat"))
			expect(flow.mounts.mounted).to.equal(nil)
		end)
	end)
end
