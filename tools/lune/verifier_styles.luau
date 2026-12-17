--!nocheck
-- Vérifie les styles de monstres : lune run tools/lune/verifier_styles [zone]
-- Contrôle ids (tous présents, aucun inconnu), valeurs autorisées et bornes. Code de sortie 1 si erreur.
local process = require("@lune/process")

local Bestiary = require("../../src/shared/data/Bestiary")
local Styles = require("../../src/shared/logic/monstres/Styles")
local Donnees = require("../../src/shared/data/monstres/styles")

local function ensemble(liste)
	local s = {}
	for _, v in liste do
		s[v] = true
	end
	return s
end
local GESTES, ALLURES = ensemble(Styles.GESTES), ensemble(Styles.ALLURES)
local CONES, CHARGES = ensemble(Styles.VARIANTES_CONE), ensemble(Styles.VARIANTES_CHARGE)
local EFFETS = ensemble(Styles.EFFETS)

local filtre = process.args[1]
local erreurs, total = {}, 0
local function err(msg)
	table.insert(erreurs, msg)
end

local function borne(id, nom, v, a, b)
	if v ~= nil and (type(v) ~= "number" or v < a or v > b) then
		err(`{id}: {nom}={tostring(v)} hors de [{a}, {b}]`)
	end
end

for _, zone in Bestiary.zones do
	local cle = zone.region
	if filtre == nil or filtre == cle then
		local table_ = Donnees[cle] or {}
		local attendus = {}
		for _, e in zone.species do
			attendus[e.id] = false
		end
		for _, e in zone.bosses or {} do
			attendus[e.id] = true
		end
		for id, boss in attendus do
			total += 1
			local s = table_[id]
			if s == nil then
				err(`{cle}: style manquant pour {id}`)
			else
				if s.m1 == nil or not GESTES[s.m1] then
					err(`{id}: m1 invalide ({tostring(s.m1)})`)
				end
				if s.allure == nil or not ALLURES[s.allure] then
					err(`{id}: allure invalide ({tostring(s.allure)})`)
				end
				if
					boss
					and (
						s.cone == nil
						or s.charge == nil
						or s.cone.nom == nil
						or s.charge.nom == nil
					)
				then
					err(`{id}: un boss doit avoir cone et charge avec un nom`)
				end
				if s.cone then
					local c = s.cone
					if c.variante and not CONES[c.variante] then
						err(`{id}: variante de cône inconnue {c.variante}`)
					end
					if c.effet and not EFFETS[c.effet] then
						err(`{id}: effet inconnu {c.effet}`)
					end
					borne(id, "cone.angle", c.angle, 15, 360)
					if
						c.angle
						and c.angle > 120
						and c.variante ~= "onde"
						and c.variante ~= "tourbillon"
					then
						err(`{id}: cone.angle > 120 réservé à onde/tourbillon`)
					end
					borne(id, "cone.portee", c.portee, 4, 32)
					borne(id, "cone.degats", c.degats, 0.5, 2.5)
					borne(id, "cone.preparation", c.preparation, 0.4, 1.6)
				end
				if s.charge then
					local c = s.charge
					if c.variante and not CHARGES[c.variante] then
						err(`{id}: variante de charge inconnue {c.variante}`)
					end
					if c.effet and not EFFETS[c.effet] then
						err(`{id}: effet inconnu {c.effet}`)
					end
					borne(id, "charge.longueur", c.longueur, 8, 20)
					borne(id, "charge.degats", c.degats, 0.5, 2.5)
					borne(id, "charge.preparation", c.preparation, 0.4, 1.6)
				end
			end
		end
		for id in table_ do
			if attendus[id] == nil then
				err(`{cle}: id inconnu {id}`)
			end
		end
	end
end

if #erreurs > 0 then
	print(table.concat(erreurs, "\n"))
	print(`{#erreurs} erreur(s) sur {total} monstres`)
	process.exit(1)
end
print(`OK : {total} monstres contrôlés`)
