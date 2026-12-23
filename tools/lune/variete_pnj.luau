--!nocheck
-- Variété mesurée des PNJ composés par NpcComposer : combinaisons possibles et taux de sosies.
-- Usage : lune run tools/lune/variete_pnj
local Modules = require("../../src/shared/data/NpcModules")
local Composer = require("../../src/shared/logic/NpcComposer")

local function count(list)
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

local function fits(entry, sex)
	return entry.sex == nil or entry.sex == "tous" or entry.sex == sex
end
local function civil(entry)
	return entry.jobs == nil or #entry.jobs == 0
end
local function has(entry, job)
	return entry.jobs ~= nil and table.find(entry.jobs, job) ~= nil
end

-- Métiers connus de la collection de pièces, plus « villageois » (aucune pièce réservée).
local jobSet = { villageois = true }
for _, group in { Modules.outfits, Modules.hats, Modules.accessories } do
	for _, entry in group do
		for _, job in entry.jobs or {} do
			jobSet[job] = true
		end
	end
end
local jobs = {}
for job in jobSet do
	table.insert(jobs, job)
end
table.sort(jobs)

-- Combinaisons distinctes pour (métier, sexe), selon les règles de compose().
local function combos(job, sex)
	local faces = 0
	for _, f in Modules.faces do
		if fits(f, sex) then
			faces += 1
		end
	end
	local own, civ = 0, 0
	for _, o in Modules.outfits do
		if fits(o, sex) then
			if has(o, job) then
				own += 1
			elseif civil(o) then
				civ += 1
			end
		end
	end
	local outfits = if own > 0 then own else civ
	local hairs, hairsHidden = 0, 0
	for _, h in Modules.hairs do
		if fits(h, sex) then
			hairs += 1
		end
	end
	-- Chapeaux possibles : réservés au métier (ou civils s'il n'y en a pas) + aucun.
	local ownHats, civHats, hiding = {}, {}, 0
	for _, h in Modules.hats do
		if has(h, job) then
			table.insert(ownHats, h)
		elseif civil(h) then
			table.insert(civHats, h)
		end
	end
	local hatList = if #ownHats > 0 then ownHats else civHats
	local hatHair = hairs -- sans chapeau : tous les cheveux
	for _, h in hatList do
		hatHair += if h.hidesHair then 1 else hairs
	end
	local accOwn, accCiv = 0, 0
	for _, a in Modules.accessories do
		if has(a, job) then
			accOwn += 1
		elseif civil(a) then
			accCiv += 1
		end
	end
	local acc = 1 + (if accOwn > 0 then accOwn else accCiv)
	local beard = if sex == "homme" then 1 + #Modules.beards else 1
	return faces
		* outfits
		* hatHair
		* acc
		* beard
		* #Modules.skins
		* #Modules.hairColors
		* #Modules.fabrics
		* #Modules.builds
end

local total, perJob = 0, {}
for _, job in jobs do
	local c = combos(job, "femme") + combos(job, "homme")
	perJob[job] = c
	total += c
end
print(
	string.format(
		"Pièces : %d visages, %d coiffures, %d barbes, %d tenues, %d chapeaux, %d accessoires",
		#Modules.faces,
		#Modules.hairs,
		#Modules.beards,
		#Modules.outfits,
		#Modules.hats,
		#Modules.accessories
	)
)
print(
	string.format("Métiers : %d. Combinaisons (somme des métiers, majorant) : %.3e", #jobs, total)
)
local minJob, minValue = "", math.huge
for job, c in perJob do
	if c < minValue then
		minJob, minValue = job, c
	end
end
print(string.format("Métier le moins varié : %s, %.3e combinaisons", minJob, minValue))

-- Tirage de 1000 PNJ au hasard (identifiants et métiers variés).
local function trial(n, label, sameJob)
	local seen, near, dupes, dupNear = {}, {}, 0, 0
	for i = 1, n do
		local job = if sameJob then sameJob else jobs[(i * 7919) % #jobs + 1]
		local c = Composer.compose(Modules, label .. "_" .. tostring(i * 104729), job, nil)
		local sig = Composer.signature(c)
		if seen[sig] then
			dupes += 1
		end
		seen[sig] = true
		-- Quasi-sosie : mêmes visage, tenue, coiffure, barbe, chapeau, accessoire (couleurs différentes).
		local near_key = table.concat({
			c.sex,
			c.face.id,
			c.hair and c.hair.id or "-",
			c.beard and c.beard.id or "-",
			c.outfit.id,
			c.hat and c.hat.id or "-",
			c.accessory and c.accessory.id or "-",
		}, "|")
		if near[near_key] then
			dupNear += 1
		end
		near[near_key] = true
	end
	return dupes, dupNear
end
for _, n in { 1000 } do
	local d, dn = trial(n, "pnj")
	print(
		string.format(
			"1000 PNJ, métiers variés : sosies exacts %d (%.2f%%), même forme (couleurs à part) %d (%.1f%%)",
			d,
			d / n * 100,
			dn,
			dn / n * 100
		)
	)
end
for _, job in { "forgeron", "garde", "villageois", "marchand" } do
	if jobSet[job] then
		local d, dn = trial(1000, "m_" .. job, job)
		print(string.format("1000 « %s » : sosies exacts %d, même forme %d", job, d, dn))
	end
end
-- Un lieu de 40 PNJ sans doublon grâce à composePlace.
local people = {}
for i = 1, 40 do
	table.insert(people, { id = "lieu_" .. i, job = jobs[(i * 3) % #jobs + 1] })
end
local placed, signatures, repeats = Composer.composePlace(Modules, people), {}, 0
for _, c in placed do
	local s = Composer.signature(c)
	if signatures[s] then
		repeats += 1
	end
	signatures[s] = true
end
print(
	string.format(
		"Lieu de 40 PNJ : %d composés, %d signatures répétées",
		count(placed),
		repeats
	)
)
