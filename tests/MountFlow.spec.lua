--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MountFlow = Loader.load("logic", "MountFlow")
local MountData = Loader.load("data", "MountData")
local Glider = Loader.load("logic", "Glider")

local FIRST = MountData.list[1].id
local CALM = { inCombat = false, inCave = false, indoors = false }

-- Flux où seule la monture donnée est possédée.
local function owning(mountId: string)
	return MountFlow.syncOwnership(MountFlow.new(), function(id)
		return id == mountId
	end)
end

-- Invocation démarrée à `now` ; renvoie le flux de la demande, sans avancer le temps.
local function requested(mountId: string, now: number)
	local flow, reason = MountFlow.requestSummon(owning(mountId), mountId, CALM, now)
	assert(reason == nil, "invocation refusée à la préparation : " .. tostring(reason))
	return flow
end

-- Monture montée : invocation complète (2 secondes sans coup).
local function mountedAt(mountId: string, now: number)
	local flow = requested(mountId, now)
	flow = MountFlow.stepSummon(flow, 1, false, CALM)
	flow = MountFlow.stepSummon(flow, 1, false, CALM)
	assert(flow.mounts.mounted == mountId, "monture non montée après 2 secondes")
	return flow
end

-- Position d'un joueur au-dessus d'un sol à y = 0, regard vers -Z.
local function pose(y: number, airborne: number?)
	return { x = 0, y = y, z = 0, groundY = 0, hx = 0, hz = -1, airborne = airborne }
end

-- Planeur ouvert à 50 studs, en l'air depuis assez longtemps.
local function gliderOpen()
	local flow, reason = MountFlow.toggleGlide(MountFlow.new(), pose(50, 1))
	assert(reason == nil, "planeur refusé à la préparation : " .. tostring(reason))
	return flow
end

return function()
	describe("invocation d'une monture", function()
		it("refuse une monture non débloquée", function()
			local _, reason = MountFlow.requestSummon(MountFlow.new(), FIRST, CALM, 0)
			expect(reason).to.equal("not_owned")
		end)

		it("refuse un identifiant de monture inconnu", function()
			local _, reason = MountFlow.requestSummon(owning(FIRST), "licorne", CALM, 0)
			expect(reason).to.equal("unknown_mount")
		end)

		it("démarre l'invocation d'une monture débloquée", function()
			local flow, reason = MountFlow.requestSummon(owning(FIRST), FIRST, CALM, 0)
			expect(reason).to.equal(nil)
			expect(flow.summon).to.be.ok()
			expect(flow.summon.mountId).to.equal(FIRST)
		end)

		it("monte la monture après 2 secondes sans coup", function()
			local flow = requested(FIRST, 0)
			local status
			flow, status = MountFlow.stepSummon(flow, 1, false, CALM)
			expect(status).to.equal("casting")
			flow, status = MountFlow.stepSummon(flow, 1, false, CALM)
			expect(status).to.equal("mounted")
			expect(flow.mounts.mounted).to.equal(FIRST)
			expect(flow.summon).to.equal(nil)
		end)

		it("annule l'invocation si un coup est reçu", function()
			local flow = requested(FIRST, 0)
			local status, reason
			flow, status, reason = MountFlow.stepSummon(flow, 0.5, true, CALM)
			expect(status).to.equal("cancelled")
			expect(reason).to.equal("damaged")
			expect(flow.summon).to.equal(nil)
			expect(flow.mounts.mounted).to.equal(nil)
		end)

		it("n'installe pas la monture si un combat commence pendant l'invocation", function()
			local flow = requested(FIRST, 0)
			local fighting = { inCombat = true, inCave = false, indoors = false }
			local status, reason
			flow, status, reason = MountFlow.stepSummon(flow, 2, false, fighting)
			expect(status).to.equal("cancelled")
			expect(reason).to.equal("in_combat")
			expect(flow.mounts.mounted).to.equal(nil)
		end)

		it("refuse l'invocation en combat, en grotte et à l'intérieur", function()
			local flow = owning(FIRST)
			local _, combat = MountFlow.requestSummon(
				flow,
				FIRST,
				{ inCombat = true, inCave = false, indoors = false },
				0
			)
			local _, cave = MountFlow.requestSummon(
				flow,
				FIRST,
				{ inCombat = false, inCave = true, indoors = false },
				0
			)
			local _, inside = MountFlow.requestSummon(
				flow,
				FIRST,
				{ inCombat = false, inCave = false, indoors = true },
				0
			)
			expect(combat).to.equal("in_combat")
			expect(cave).to.equal("in_cave")
			expect(inside).to.equal("indoors")
		end)

		it("refuse de réinvoquer une monture déjà montée", function()
			local flow = mountedAt(FIRST, 0)
			local _, reason = MountFlow.requestSummon(flow, FIRST, CALM, 10)
			expect(reason).to.equal("already_mounted")
		end)

		it("ne laisse pas un mort invoquer", function()
			local flow = MountFlow.onDeath(owning(FIRST))
			local _, reason = MountFlow.requestSummon(flow, FIRST, CALM, 0)
			expect(reason).to.equal("dead")
		end)

		it("applique la cadence après une demande", function()
			local flow = requested(FIRST, 0)
			local _, reason = MountFlow.requestSummon(flow, FIRST, CALM, 1)
			expect(reason).to.equal("cooldown")
		end)

		it("libère la cadence après COOLDOWN_SECONDS", function()
			local flow = owning(FIRST)
			local _, reason = MountFlow.requestSummon(flow, FIRST, CALM, MountFlow.COOLDOWN_SECONDS)
			expect(reason).to.equal(nil)
		end)

		it("ne modifie jamais le flux d'origine", function()
			local flow = owning(FIRST)
			MountFlow.requestSummon(flow, FIRST, CALM, 0)
			expect(flow.summon).to.equal(nil)
			expect(flow.cooldownUntil).to.equal(0)
		end)
	end)

	describe("descente, mort et téléportation", function()
		it("refuse de descendre une monture non montée", function()
			local _, reason = MountFlow.dismount(owning(FIRST), 0)
			expect(reason).to.equal("not_mounted")
		end)

		it("descend la monture et démarre la cadence", function()
			local flow, reason = MountFlow.dismount(mountedAt(FIRST, 0), 10)
			expect(reason).to.equal(nil)
			expect(flow.mounts.mounted).to.equal(nil)
			local _, again = MountFlow.requestSummon(flow, FIRST, CALM, 11)
			expect(again).to.equal("cooldown")
		end)

		it("une descente pendant une invocation l'annule", function()
			local flow, reason = MountFlow.dismount(requested(FIRST, 0), 0.5)
			expect(reason).to.equal(nil)
			expect(flow.summon).to.equal(nil)
		end)

		it("la mort démonte et annule l'invocation", function()
			local flow = MountFlow.onDeath(requested(FIRST, 0))
			expect(flow.alive).to.equal(false)
			expect(flow.summon).to.equal(nil)
			expect(flow.mounts.mounted).to.equal(nil)
		end)

		it("la réapparition rend la possibilité d'invoquer", function()
			local flow = MountFlow.onRespawn(MountFlow.onDeath(owning(FIRST)))
			local _, reason = MountFlow.requestSummon(flow, FIRST, CALM, 0)
			expect(reason).to.equal(nil)
		end)

		it("une téléportation démonte la monture", function()
			local flow = MountFlow.onTeleport(mountedAt(FIRST, 0))
			expect(flow.mounts.mounted).to.equal(nil)
			expect(flow.mounts.owned[FIRST]).to.equal(true)
		end)
	end)

	describe("possession et endurance", function()
		it("ne retient que les montures connues et débloquées", function()
			local flow = MountFlow.syncOwnership(MountFlow.new(), function()
				return true
			end)
			local count = 0
			for _ in flow.mounts.owned do
				count += 1
			end
			expect(count).to.equal(#MountData.list)
		end)

		it("donne la vitesse de galop puis le trot quand l'endurance est épuisée", function()
			local flow = mountedAt(FIRST, 0)
			expect(MountFlow.mountSpeed(flow)).to.equal(MountData.list[1].maxSpeedStudsPerSecond)
			flow = MountFlow.stepMount(flow, 1000, true)
			expect(MountFlow.mountSpeed(flow)).to.equal(MountData.WALK_SPEED)
		end)

		it("use l'endurance en galopant et la recharge au repos", function()
			local flow = mountedAt(FIRST, 0)
			local full = flow.mounts.endurance[FIRST] or MountData.list[1].enduranceSeconds
			local galloped = MountFlow.stepMount(flow, 10, true)
			expect(galloped.mounts.endurance[FIRST] < full).to.equal(true)
			local rested = MountFlow.stepMount(galloped, 5, false)
			expect(rested.mounts.endurance[FIRST] > galloped.mounts.endurance[FIRST]).to.equal(true)
		end)

		it("ne touche à rien sans monture montée", function()
			local flow = owning(FIRST)
			expect(MountFlow.stepMount(flow, 5, true)).to.equal(flow)
			expect(MountFlow.mountSpeed(flow)).to.equal(0)
		end)
	end)

	describe("planeur", function()
		it("refuse d'ouvrir le planeur au sol", function()
			local _, reason = MountFlow.toggleGlide(MountFlow.new(), pose(0, 1))
			expect(reason).to.equal("too_low")
		end)

		it("refuse d'ouvrir le planeur avant 0,4 s dans les airs", function()
			local _, reason = MountFlow.toggleGlide(MountFlow.new(), pose(50, 0))
			expect(reason).to.equal("too_soon")
		end)

		it("ouvre le planeur en l'air", function()
			local flow = gliderOpen()
			expect(flow.glider).to.be.ok()
			expect(flow.glider.gliding).to.equal(true)
		end)

		it("refuse d'ouvrir le planeur sans énergie", function()
			local flow = MountFlow.new()
			flow.gliderEndurance = 0
			local _, reason = MountFlow.toggleGlide(flow, pose(50, 1))
			expect(reason).to.equal("no_endurance")
		end)

		it("refuse le planeur à un personnage monté", function()
			local _, reason = MountFlow.toggleGlide(mountedAt(FIRST, 0), pose(50, 1))
			expect(reason).to.equal("mounted")
		end)

		it("ferme le planeur sans le supprimer : la chute reste suivie", function()
			local flow, reason = MountFlow.toggleGlide(gliderOpen(), pose(50, 1))
			expect(reason).to.equal(nil)
			expect(flow.glider).to.be.ok()
			expect(flow.glider.gliding).to.equal(false)
		end)

		it("use l'énergie du planeur en vol", function()
			local flow = gliderOpen()
			flow = MountFlow.stepGlide(flow, 1, pose(50), 0)
			expect(flow.gliderEndurance < Glider.CONFIG.enduranceMax).to.equal(true)
		end)

		it("se recharge hors vol et pas pendant un vol", function()
			local low = MountFlow.new()
			low.gliderEndurance = 50
			expect(MountFlow.restGlider(low, 1).gliderEndurance).to.equal(
				50 + MountFlow.GLIDER_RECHARGE_PER_SECOND
			)
			local flying = gliderOpen()
			expect(MountFlow.restGlider(flying, 1).gliderEndurance).to.equal(flying.gliderEndurance)
		end)

		it("classe un atterrissage à faible vitesse comme sans dégât", function()
			local flow, landing = MountFlow.stepGlide(gliderOpen(), 0.1, pose(0.01), 0)
			expect(flow.glider).to.equal(nil)
			expect(landing.kind).to.equal("soft")
			expect(landing.fraction).to.equal(0)
		end)

		it("classe une chute libre rapide comme un atterrissage dur", function()
			local flow = gliderOpen()
			local falling = table.clone(flow.glider)
			falling.gliding = false
			falling.vy = -100
			flow.glider = falling
			local _, landing = MountFlow.stepGlide(flow, 0.1, pose(0.01), 0)
			expect(landing.kind).to.equal("hard")
			expect(landing.fraction > 0).to.equal(true)
			expect(landing.fraction <= 1).to.equal(true)
		end)

		it("ne fait rien sans planeur suivi ou avec un dt nul", function()
			local flow, landing = MountFlow.stepGlide(MountFlow.new(), 1, pose(50), 0)
			expect(landing).to.equal(nil)
			expect(flow.glider).to.equal(nil)
			local opened = gliderOpen()
			local same, none = MountFlow.stepGlide(opened, 0, pose(50), 0)
			expect(none).to.equal(nil)
			expect(same.glider.y).to.equal(opened.glider.y)
		end)

		it("refuse le planeur à un mort", function()
			local _, reason = MountFlow.toggleGlide(MountFlow.onDeath(MountFlow.new()), pose(50, 1))
			expect(reason).to.equal("dead")
		end)
	end)
end
