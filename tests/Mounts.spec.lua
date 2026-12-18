--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Mounts = Loader.load("logic", "Mounts")
local MountData = Loader.load("data", "MountData")

local function calm(mountId: string?)
	return { mountId = mountId, inCombat = false, inCave = false, indoors = false }
end

-- État avec la monture donnée possédée (et montée si `mounted`).
local function owning(mountId: string, mounted: boolean?)
	local state = Mounts.grant(Mounts.new(), mountId)
	if mounted then
		state = Mounts.mountUp(state, calm(mountId))
	end
	return state
end

local function firstMount()
	return MountData.list[1]
end

return function()
	describe("données des montures", function()
		it("compte au moins 8 montures aux identifiants uniques", function()
			expect(#MountData.list >= 8).to.equal(true)
			local seen = {}
			for _, mount in MountData.list do
				expect(seen[mount.id]).to.equal(nil)
				seen[mount.id] = true
			end
		end)

		it("garde chaque multiplicateur entre 1,5 et 2,4", function()
			for _, mount in MountData.list do
				expect(mount.speedMultiplier >= 1.5).to.equal(true)
				expect(mount.speedMultiplier <= 2.4).to.equal(true)
			end
		end)

		it("expose un plafond de vitesse cohérent avec la marche et le multiplicateur", function()
			for _, mount in MountData.list do
				expect(mount.maxSpeedStudsPerSecond).to.be.near(
					MountData.WALK_SPEED * mount.speedMultiplier,
					1e-9
				)
			end
		end)

		it("donne une source textuelle à chaque monture", function()
			for _, mount in MountData.list do
				expect(type(mount.source)).to.equal("string")
				expect(#mount.source > 0).to.equal(true)
			end
		end)

		it("borne la résistance au terrain entre 0 et 1", function()
			for _, mount in MountData.list do
				expect(mount.terrainResistance >= 0).to.equal(true)
				expect(mount.terrainResistance <= 1).to.equal(true)
			end
		end)

		it("donne un temps d'invocation de 2 secondes", function()
			expect(MountData.summonSeconds).to.equal(2)
		end)
	end)

	describe("possession et conditions d'invocation", function()
		it("refuse une monture inconnue ou absente", function()
			local ok, reason = Mounts.canMount(Mounts.new(), calm("licorne"))
			expect(ok).to.equal(false)
			expect(reason).to.equal("unknown_mount")
			local nilOk, nilReason = Mounts.canMount(Mounts.new(), calm(nil))
			expect(nilOk).to.equal(false)
			expect(nilReason).to.equal("unknown_mount")
		end)

		it("refuse une monture non possédée", function()
			local ok, reason = Mounts.canMount(Mounts.new(), calm(firstMount().id))
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_owned")
		end)

		it("accepte une monture possédée et calme", function()
			local ok, reason = Mounts.canMount(owning(firstMount().id), calm(firstMount().id))
			expect(ok).to.equal(true)
			expect(reason).to.equal(nil)
		end)

		it("interdit l'invocation en combat", function()
			local context =
				{ mountId = firstMount().id, inCombat = true, inCave = false, indoors = false }
			local ok, reason = Mounts.canMount(owning(firstMount().id), context)
			expect(ok).to.equal(false)
			expect(reason).to.equal("in_combat")
		end)

		it("interdit l'invocation dans une grotte", function()
			local context =
				{ mountId = firstMount().id, inCombat = false, inCave = true, indoors = false }
			local ok, reason = Mounts.canMount(owning(firstMount().id), context)
			expect(ok).to.equal(false)
			expect(reason).to.equal("in_cave")
		end)

		it("interdit l'invocation à l'intérieur", function()
			local context =
				{ mountId = firstMount().id, inCombat = false, inCave = false, indoors = true }
			local ok, reason = Mounts.canMount(owning(firstMount().id), context)
			expect(ok).to.equal(false)
			expect(reason).to.equal("indoors")
		end)

		it("refuse de monter deux fois", function()
			local id = firstMount().id
			local ok, reason = Mounts.canMount(owning(id, true), calm(id))
			expect(ok).to.equal(false)
			expect(reason).to.equal("already_mounted")
		end)

		it("refuse un contexte invalide sans erreur", function()
			local ok, reason = Mounts.canMount(Mounts.new(), nil :: any)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_context")
		end)

		it("ne modifie jamais l'état reçu lors d'un ajout de possession", function()
			local before = Mounts.new()
			local after = Mounts.grant(before, firstMount().id)
			expect(before.owned[firstMount().id]).to.equal(nil)
			expect(after.owned[firstMount().id]).to.equal(true)
		end)

		it("ignore l'ajout d'une monture inconnue", function()
			local state = Mounts.new()
			expect(Mounts.grant(state, "inconnue")).to.equal(state)
		end)

		it("monte puis démonte la monture", function()
			local id = firstMount().id
			local mounted, reason = Mounts.mountUp(owning(id), calm(id))
			expect(reason).to.equal(nil)
			expect(mounted.mounted).to.equal(id)
			expect(Mounts.dismount(mounted).mounted).to.equal(nil)
		end)

		it("ne monte pas une monture non possédée et renvoie la raison", function()
			local state, reason = Mounts.mountUp(Mounts.new(), calm(firstMount().id))
			expect(reason).to.equal("not_owned")
			expect(state.mounted).to.equal(nil)
		end)
	end)

	describe("vitesse selon le terrain", function()
		it("galope à la vitesse de la monture sur route", function()
			local mount = firstMount()
			expect(Mounts.speed(mount, "road")).to.be.near(mount.maxSpeedStudsPerSecond, 1e-9)
		end)

		it(
			"ralentit au marais et sur la neige, mais plus pour une monture peu résistante",
			function()
				local fragile, robust
				for _, mount in MountData.list do
					if mount.id == "jument_des_plaines" then
						fragile = mount
					elseif mount.id == "buffle_des_tourbieres" then
						robust = mount
					end
				end
				expect(Mounts.speed(fragile, "marsh") < fragile.maxSpeedStudsPerSecond).to.equal(
					true
				)
				expect(Mounts.speed(fragile, "snow") < fragile.maxSpeedStudsPerSecond).to.equal(
					true
				)
				-- Le buffle, adapté aux tourbières, perd moins de sa vitesse (en proportion).
				local fragileRatio = Mounts.speed(fragile, "marsh") / fragile.maxSpeedStudsPerSecond
				local robustRatio = Mounts.speed(robust, "marsh") / robust.maxSpeedStudsPerSecond
				expect(robustRatio > fragileRatio).to.equal(true)
			end
		)

		it("ne ralentit jamais au-delà de la pénalité maximale du terrain", function()
			for _, mount in MountData.list do
				local speed = Mounts.speed(mount, "marsh")
				expect(speed >= mount.maxSpeedStudsPerSecond * 0.6).to.equal(true)
			end
		end)

		it("traite un terrain inconnu comme un terrain plat", function()
			local mount = firstMount()
			expect(Mounts.speed(mount, "lave")).to.equal(Mounts.speed(mount, "road"))
			expect(Mounts.speed(mount, nil)).to.equal(Mounts.speed(mount, "road"))
		end)

		it("renvoie zéro sans monture", function()
			expect(Mounts.speed(nil, "road")).to.equal(0)
			expect(Mounts.trotSpeed(nil, "road")).to.equal(0)
		end)

		it("trotte à la vitesse de marche quand le galop n'est pas demandé", function()
			local mount = firstMount()
			local state = owning(mount.id, true)
			expect(Mounts.currentSpeed(state, mount, "road", false)).to.be.near(
				MountData.WALK_SPEED,
				1e-9
			)
		end)
	end)

	describe("endurance du galop", function()
		it("démarre à pleine endurance", function()
			local mount = firstMount()
			expect(Mounts.enduranceOf(Mounts.new(), mount)).to.equal(mount.enduranceSeconds)
		end)

		it("se vide au galop", function()
			local mount = firstMount()
			local state = owning(mount.id, true)
			local after = Mounts.stepEndurance(state, mount, true, 10)
			expect(Mounts.enduranceOf(after, mount)).to.be.near(mount.enduranceSeconds - 10, 1e-9)
		end)

		it("ne descend jamais sous zéro", function()
			local mount = firstMount()
			local state = owning(mount.id, true)
			local after = Mounts.stepEndurance(state, mount, true, mount.enduranceSeconds * 10)
			expect(Mounts.enduranceOf(after, mount)).to.equal(0)
		end)

		it("se recharge au repos sans dépasser le maximum", function()
			local mount = firstMount()
			local state = Mounts.stepEndurance(owning(mount.id, true), mount, true, 20)
			local resting = Mounts.stepEndurance(state, mount, false, 1)
			expect(Mounts.enduranceOf(resting, mount)).to.be.near(
				Mounts.enduranceOf(state, mount) + mount.rechargePerSecond,
				1e-9
			)
			local full = Mounts.stepEndurance(resting, mount, false, 10000)
			expect(Mounts.enduranceOf(full, mount)).to.equal(mount.enduranceSeconds)
		end)

		it("trotte quand l'endurance est épuisée", function()
			local mount = firstMount()
			local empty = Mounts.stepEndurance(owning(mount.id, true), mount, true, 1000)
			expect(Mounts.currentSpeed(empty, mount, "road", true)).to.be.near(
				MountData.WALK_SPEED,
				1e-9
			)
		end)

		it("ne consomme rien quand la monture n'est pas montée", function()
			local mount = firstMount()
			local state = owning(mount.id)
			local after = Mounts.stepEndurance(state, mount, true, 5)
			expect(after).to.equal(state)
		end)

		it("ignore un pas de temps négatif ou invalide", function()
			local mount = firstMount()
			local state = owning(mount.id, true)
			expect(Mounts.stepEndurance(state, mount, true, -1)).to.equal(state)
			expect(Mounts.stepEndurance(state, mount, true, 0 / 0)).to.equal(state)
		end)

		it("ne modifie pas l'état d'origine", function()
			local mount = firstMount()
			local state = owning(mount.id, true)
			Mounts.stepEndurance(state, mount, true, 5)
			expect(state.endurance[mount.id]).to.equal(nil)
		end)
	end)

	describe("invocation", function()
		it("démarre une invocation pour une monture possédée", function()
			local id = firstMount().id
			local summon, reason = Mounts.startSummon(owning(id), calm(id))
			expect(reason).to.equal(nil)
			expect(summon.elapsed).to.equal(0)
			expect(summon.mountId).to.equal(id)
		end)

		it("refuse une invocation en combat", function()
			local id = firstMount().id
			local context = { mountId = id, inCombat = true, inCave = false, indoors = false }
			local summon, reason = Mounts.startSummon(owning(id), context)
			expect(summon).to.equal(nil)
			expect(reason).to.equal("in_combat")
		end)

		it("aboutit après 2 secondes sans coup", function()
			local id = firstMount().id
			local summon = Mounts.startSummon(owning(id), calm(id))
			local midway, statusMid = Mounts.stepSummon(summon, 1.5, false)
			expect(statusMid).to.equal("casting")
			local finished, status = Mounts.stepSummon(midway, 0.5, false)
			expect(status).to.equal("done")
			expect(finished).to.equal(nil)
		end)

		it("est annulée par un coup reçu pendant l'invocation", function()
			local id = firstMount().id
			local summon = Mounts.startSummon(owning(id), calm(id))
			local after, status = Mounts.stepSummon(summon, 0.3, true)
			expect(status).to.equal("cancelled")
			expect(after).to.equal(nil)
		end)

		it("ne fait pas avancer le temps avec un pas invalide", function()
			local id = firstMount().id
			local summon = Mounts.startSummon(owning(id), calm(id))
			local same, status = Mounts.stepSummon(summon, -4, false)
			expect(status).to.equal("casting")
			expect(same.elapsed).to.equal(0)
		end)
	end)

	describe("plafond pour l'anti-triche", function()
		it("ne fixe aucun plafond à un joueur à pied", function()
			expect(Mounts.speedCap(Mounts.new())).to.equal(nil)
		end)

		it("donne le plafond de la monture montée", function()
			local mount = firstMount()
			expect(Mounts.speedCap(owning(mount.id, true))).to.be.near(
				mount.maxSpeedStudsPerSecond,
				1e-9
			)
		end)

		it("donne le plafond global le plus haut de toutes les montures", function()
			local highest = 0
			for _, mount in MountData.list do
				highest = math.max(highest, mount.maxSpeedStudsPerSecond)
			end
			expect(Mounts.maxSpeedCeiling()).to.be.near(highest, 1e-9)
		end)
	end)
end
