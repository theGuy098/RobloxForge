--!strict
-- Articulations en plus (chapeau, liane, cape, queue d'un bipède, ailes d'une bête à quatre pattes) : aucune pose ne les
-- connaît. Elles suivent leur parent avec 0,12 s de retard : elles traînent quand il part, dépassent quand il s'arrête.
-- Calcul pur ; l'état appartient au modèle (ModelAnimator).

local Squelettes = require("../../../data/monstres/squelettes")
local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Transform = Types.Transform

export type Suiveur = {
	nom: string,
	lignee: { string }, -- parents, du plus proche au plus lointain
	levier: { number }, -- direction du pivot vers le bout de la pièce
	pivot: { number },
	aile: number, -- -1 gauche, 1 droite, 0 : pas une aile
	queue: boolean,
	phase: number,
	lent: { number }?, -- mouvement du parent, retardé
}
export type Suiveurs = {
	hauteur: number,
	pivots: { [string]: { number } },
	liste: { Suiveur },
	horloge: number,
}

local Secondaires = {}

local RETARD = 0.12 -- s
local ANGLE = 0.25 -- part de la rotation du parent rendue en retard
local TRAINE = 2.2 -- rad par hauteur de monstre d'écart de position
local ANGLE_MAX = 0.55
local AILE_SOUFFLE = 0.07 -- rad : une aile au repos respire
local QUEUE_BALANCE = 0.13

local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }

-- Articulations déjà animées par une pose, quelle que soit la famille. Ailes et queues : « en plus » si la pose les ignore.
local CONNUES: { [string]: boolean } = { Racine = true }
for _, squelette in Squelettes :: any do
	for _, os in squelette do
		local nom = os[1]
		if not string.find(nom, "Aile") and not string.find(nom, "Queue") then
			CONNUES[nom] = true
		end
	end
end

-- `centres` : milieu des pièces de chaque articulation (repère du modèle, studs).
function Secondaires.preparer(
	hauteur: number,
	pivots: { [string]: { number } },
	parents: { [string]: string },
	centres: { [string]: { number } }
): Suiveurs?
	local liste: { Suiveur } = {}
	for nom, pivot in pivots do
		if CONNUES[nom] or parents[nom] == nil then
			continue
		end
		local lignee: { string } = {}
		local os: string? = parents[nom]
		while os do
			table.insert(lignee, os)
			os = parents[os]
		end
		local c = centres[nom] or { pivot[1], pivot[2] - 1, pivot[3] }
		local x, y, z = c[1] - pivot[1], c[2] - pivot[2], c[3] - pivot[3]
		local n = math.sqrt(x * x + y * y + z * z)
		if n < 1e-3 then
			x, y, z, n = 0, -1, 0, 1
		end
		local aile = 0
		if string.find(nom, "^Aile") then
			aile = if string.sub(nom, -1) == "G" then -1 else 1
		end
		table.insert(liste, {
			nom = nom,
			lignee = lignee,
			levier = { x / n, y / n, z / n },
			pivot = pivot,
			aile = aile,
			queue = string.find(nom, "^Queue") ~= nil,
			phase = #lignee * 0.9 + (if aile == 0 then pivot[1] else 0),
		})
	end
	if #liste == 0 then
		return nil
	end
	-- Parents d'abord : une cape à deux segments fouette en chaîne.
	table.sort(liste, function(a, b)
		if #a.lignee ~= #b.lignee then
			return #a.lignee < #b.lignee
		end
		return a.nom < b.nom
	end)
	return { hauteur = hauteur, pivots = pivots, liste = liste, horloge = 0 }
end

-- Ajoute les suiveurs à la pose (nouvelle table). `dt` : temps depuis le dernier appel pour ce monstre.
function Secondaires.avancer(etat: Suiveurs, pose: Pose, dt: number): Pose
	etat.horloge += dt
	local k = 1 - math.exp(-dt / RETARD)
	local H = etat.hauteur
	local vie = pose.Vie
	local souffle = 1 - (if vie then vie.x or 0 else 0)
	local sortie: Pose = table.clone(pose)
	local tourne = pose.Tourne ~= nil -- poses/Attaque
	for _, s in etat.liste do
		if pose[s.nom] ~= nil then
			continue -- la pose s'en occupe
		end
		-- Mouvement du pivot dans le repère du monstre, au premier ordre : suffisant pour une traînée.
		local v = { 0, 0, 0, 0, 0, 0 }
		for _, os in s.lignee do
			local t: Transform? = sortie[os]
			if t and tourne and (os == "Racine" or os == "Corps") then
				continue -- un tour complet n'est pas un petit écart : les pièces suivent le corps sans traîner
			end
			if t then
				local p = etat.pivots[os]
				local dy, dz = (s.pivot[2] - p[2]) / H, (s.pivot[3] - p[3]) / H
				local rx, ry, rz = t.rx or 0, t.ry or 0, t.rz or 0
				v[1] += (t.x or 0) - dy * rz + dz * ry
				v[2] += (t.y or 0) - dz * rx
				v[3] += (t.z or 0) + dy * rx
				v[4] += rx
				v[5] += ry
				v[6] += rz
			end
		end
		local lent = s.lent
		if lent == nil then
			lent = table.clone(v)
			s.lent = lent
		end
		local l = lent :: { number }
		local e = table.create(6, 0)
		for i = 1, #CHAMPS do
			l[i] += (v[i] - l[i]) * k
			e[i] = l[i] - v[i]
		end
		local u = s.levier
		local x = TRAINE * (u[2] * e[3] - u[3] * e[2]) + ANGLE * e[4]
		local y = TRAINE * (u[3] * e[1] - u[1] * e[3]) + ANGLE * e[5]
		local z = TRAINE * (u[1] * e[2] - u[2] * e[1]) + ANGLE * e[6]
		if s.aile ~= 0 then
			z += s.aile * AILE_SOUFFLE * souffle * math.sin(etat.horloge * 2.4)
		elseif s.queue then
			y += QUEUE_BALANCE * souffle * math.sin(etat.horloge * 1.9 - s.phase)
		end
		sortie[s.nom] = {
			rx = math.clamp(x, -ANGLE_MAX, ANGLE_MAX),
			ry = math.clamp(y, -ANGLE_MAX, ANGLE_MAX),
			rz = math.clamp(z, -ANGLE_MAX, ANGLE_MAX),
		}
	end
	return sortie
end

return Secondaires
