--!nocheck
-- Gestes de combat refaits (drapeau gestesArmes) : éteint, rien ne bouge ; allumé, seules les poses changent.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AnimDef = Loader.load("logic", "combat/AnimDef")
local Categories = Loader.load("data", "combat/Categories")
local Ik = Loader.load("logic", "combat/Ik")
local Moveset = Loader.load("logic", "combat/Moveset")
local Vec = Loader.load("logic", "combat/Vec")

local ARMES = { "epees", "haches", "lances", "dagues", "masses", "batons_feu" }

local function problems(list)
	if #list > 0 then
		error(#list .. " problèmes :\n  " .. table.concat(list, "\n  ", 1, math.min(#list, 12)), 0)
	end
end

-- Texte complet d'une animation : égalité stricte, à la décimale près.
local function empreinte(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local fields = {}
	for key in value do
		table.insert(fields, key)
	end
	table.sort(fields, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for i, key in fields do
		fields[i] = tostring(key) .. "=" .. empreinte(value[key])
	end
	return "{" .. table.concat(fields, ",") .. "}"
end

local function avec(actif, id)
	Moveset.choisirGestes(actif)
	local set = Moveset.get(id)
	Moveset.choisirGestes(false)
	return set
end

local TETE_ET_BUSTE = { Head = { 0.6, 0.6, 0.6 }, UpperTorso = { 0.9, 0.8, 0.5 } }
local function profondeur(f, p)
	local pire = 0
	for part, half in TETE_ET_BUSTE do
		local l = Vec.invApply(f[part].rot, p - f[part].pos)
		pire = math.max(
			pire,
			math.min(half[1] - math.abs(l.x), half[2] - math.abs(l.y), half[3] - math.abs(l.z))
		)
	end
	return pire
end

return function()
	describe("gestes d'armes refaits", function()
		it("rend les poses d'origine, à l'identique, une fois éteint", function()
			local bad = {}
			for _, id in ARMES do
				local avant = empreinte(avec(false, id))
				if empreinte(avec(true, id)) == avant then
					table.insert(bad, id .. " : le drapeau ne change rien")
				end
				if empreinte(avec(false, id)) ~= avant then
					table.insert(bad, id .. " : poses d'origine perdues")
				end
			end
			problems(bad)
		end)

		it("ne touche ni aux autres armes ni aux compétences", function()
			local brique = Moveset.brick("epees", "wave")
			for _, id in { "fleaux", "arcs", "arbaletes" } do
				expect(empreinte(avec(true, id))).to.equal(empreinte(avec(false, id)))
			end
			Moveset.choisirGestes(true)
			local allumee = Moveset.brick("epees", "wave")
			Moveset.choisirGestes(false)
			expect(allumee).to.equal(brique)
		end)

		it("garde durée, impacts, avance, annulation et marqueurs de chaque coup", function()
			local bad = {}
			for _, id in ARMES do
				local a, b = avec(false, id), avec(true, id)
				expect(#a.combo).to.equal(#b.combo)
				for index, old in a.combo do
					local new = b.combo[index]
					for _, field in
						{ "duration", "hits", "effects", "move", "cancelAt", "finisher" }
					do
						if empreinte(old[field]) ~= empreinte(new[field]) then
							table.insert(bad, id .. " coup " .. index .. " : " .. field)
						end
					end
					if empreinte(old.anim.markers) ~= empreinte(new.anim.markers) then
						table.insert(bad, id .. " coup " .. index .. " : marqueurs")
					end
				end
			end
			problems(bad)
		end)

		it("produit des animations valides, mains et pieds à leur place", function()
			local bad = {}
			for _, id in ARMES do
				for _, step in avec(true, id).combo do
					for _, message in AnimDef.validate(step.anim) do
						table.insert(bad, message)
					end
					local r = Moveset.reports[step.anim.id]
					if r.handError > 0.45 or r.offError > 0.55 or r.footError > 0.1 then
						table.insert(
							bad,
							string.format(
								"%s : main %.2f autre %.2f pieds %.2f",
								step.anim.id,
								r.handError,
								r.offError,
								r.footError
							)
						)
					end
				end
			end
			problems(bad)
		end)

		it("ne fait passer ni l'arme ni les avant-bras dans la tête ou le buste", function()
			local bad = {}
			for _, id in ARMES do
				local set = avec(true, id)
				for index, step in set.combo do
					local arme, bras = 0, 0
					for i = 0, math.ceil(step.duration * 60) do
						local f =
							Ik.solve(AnimDef.sample(step.anim, math.min(i / 60, step.duration)))
						local hand = f[set.weaponSide .. "Hand"]
						local ahead = Vec.apply(hand.rot, vector.create(0, 0, -1))
						for k = 0, 10 do
							local reach = 0.6 + (set.weaponLength - 0.6) * k / 10
							arme = math.max(arme, profondeur(f, hand.pos + ahead * reach))
						end
						for _, part in { "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand" } do
							bras = math.max(bras, profondeur(f, f[part].pos))
						end
					end
					if arme > 0.15 or bras > 0.25 then
						table.insert(
							bad,
							string.format("%s coup %d : arme %.2f bras %.2f", id, index, arme, bras)
						)
					end
				end
			end
			problems(bad)
		end)

		it("présente l'arme devant, vers la cible, à chaque impact", function()
			local bad = {}
			for _, id in ARMES do
				local set = avec(true, id)
				for index, step in set.combo do
					for _, hit in step.hits do
						-- Le bâton du dernier coup frappe le sol de son talon.
						if not (set.family == "staff" and step.finisher) then
							local f = Ik.solve(AnimDef.sample(step.anim, hit.t))
							local hand = f[set.weaponSide .. "Hand"]
							local tip = hand.pos
								+ Vec.apply(hand.rot, vector.create(0, 0, -set.weaponLength))
							local chest = Vec.apply(f.UpperTorso.rot, vector.create(0, 0, -1))
							if tip.z > -1.5 or math.abs(tip.x) > -tip.z or chest.z > -0.5 then
								table.insert(
									bad,
									string.format(
										"%s coup %d : pointe %.1f %.1f",
										id,
										index,
										tip.x,
										tip.z
									)
								)
							end
						end
					end
				end
			end
			problems(bad)
		end)

		it("enchaîne les coups sans saut et finit dans la garde", function()
			local bad = {}
			for _, id in ARMES do
				local set = avec(true, id)
				for index, step in set.combo do
					local last = step.anim.keyposes[#step.anim.keyposes].joints
					local suivant = set.combo[index + 1]
					local next = if suivant
						then suivant.anim.keyposes[1].joints
						else set.common.idle.keyposes[1].joints
					for name, joint in last do
						local a = Vec.euler(joint.rot[1], joint.rot[2], joint.rot[3])
						local r = next[name].rot
						if Vec.angle(Vec.relative(a, Vec.euler(r[1], r[2], r[3]))) > 2 then
							table.insert(bad, id .. " coup " .. index .. " : " .. name)
						end
					end
				end
			end
			problems(bad)
		end)

		it("frappe le sol avec le talon du bâton", function()
			local zone = avec(true, "batons_feu").combo[4]
			local hand = Ik.solve(AnimDef.sample(zone.anim, zone.hits[1].t)).RightHand
			local ahead = Vec.apply(hand.rot, vector.create(0, 0, -1))
			expect(math.abs(hand.pos.y - ahead.y * 1.2 + 3.733) <= 0.35).to.equal(true)
			expect(Categories.get("batons_feu").moveset.id).to.equal("batons")
		end)
	end)
end
