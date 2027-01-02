--!strict
-- Quelle pose de déplacement, et à quel instant (drapeau animDeplacement) : nage, escalade, air, arrivée, blessure.
-- Logique pure : aucun service Roblox. Les poses sont dans data/gestes/Deplacement, l'application aux articulations
-- dans controllers/combat/DeplacementCorps.

local AnimDef = require("./combat/AnimDef")
local Data = require("../data/gestes/Deplacement")
local GestureTimeline = require("./GestureTimeline")

local Deplacement = {}

export type Contexte = {
	etat: string, -- nom de HumanoidStateType
	vitesse: number, -- horizontale (studs/s)
	vy: number, -- verticale
	profondeur: number?, -- eau au-dessus des hanches ; nil : surface hors de portée
	echelle: boolean?, -- l'obstacle devant est un treillis, pas une paroi
	categorie: string?, -- arme portée
	action: boolean, -- un coup ou un geste joue
	vie: number, -- part de vie restante
}
export type Suivi = {
	mode: string?,
	phase: number, -- secondes dans le cycle
	blesse: boolean,
	chute: number, -- plus grande vitesse de chute depuis le départ du sol
	arrivee: number?, -- temps écoulé depuis l'arrivée
	arriveeStyle: string,
}
export type Choix = { id: string, t: number }

Deplacement.BLESSE = { entre = 0.25, sort = 0.3 } -- deux seuils : pas de clignotement
Deplacement.NAGE_LENTE = 2.5 -- studs/s : en dessous, sur place
Deplacement.SURFACE = 2.6 -- studs d'eau au-dessus des hanches
Deplacement.ARRIVEE = 38 -- vitesse de chute qui marque l'arrivée ; une marche d'escalier n'en fait pas
Deplacement.TOMBE = -12 -- en dessous, on tombe ; au-dessus, on monte encore

local AIR = { Freefall = true, Jumping = true }
local SOL = { Running = true, RunningNoPhysics = true, Landed = true, GettingUp = true }
Deplacement.SOL = SOL

function Deplacement.suivi(): Suivi
	return {
		mode = nil,
		phase = 0,
		blesse = false,
		chute = 0,
		arrivee = nil,
		arriveeStyle = "moyen",
	}
end

function Deplacement.arme(categorie: string?): typeof(Data.armes.aucune)
	if categorie == nil then
		return Data.armes.aucune
	end
	return Data.armes[categorie]
		or Data.armes[string.match(categorie, "^%a+") or ""]
		or Data.armes.aucune
end

local defs: { [string]: AnimDef.AnimDef } = {}
function Deplacement.def(id: string): AnimDef.AnimDef
	local connu = defs[id]
	if connu == nil then
		local cycle = Data.cycles[id]
		-- Une boucle est résolue deux fois de suite et on garde la seconde : les coudes y sont déjà à leur place.
		local keys = cycle.keys
		if cycle.boucle then
			keys = table.clone(keys)
			for i = 2, #cycle.keys do
				local suite: any = table.clone(cycle.keys[i])
				suite.t += cycle.duree
				table.insert(keys, suite)
			end
		end
		local cree, rapport = GestureTimeline.compile({
			id = "deplacement." .. id,
			duration = if cycle.boucle then cycle.duree * 2 else cycle.duree,
			looped = cycle.boucle,
			priority = "Movement",
			keys = keys,
		})
		Deplacement.rapports[id] = rapport
		if cycle.boucle then
			-- La dernière pose reprend la première : pas d'à-coup quand le cycle recommence. Sauf un bras qui a fait
			-- un tour complet (crawl) : ses angles disent déjà la même pose, et les remplacer le ferait revenir à l'envers.
			local _, boucle = GestureTimeline.split(cree, cycle.duree)
			local fin, voulu =
				cree.keyposes[#cree.keyposes].joints, boucle.keyposes[#boucle.keyposes].joints
			for nom, joint in fin do
				for axe = 1, 3 do
					if math.abs(joint.rot[axe] - voulu[nom].rot[axe]) > 90 then
						voulu[nom] = joint
						break
					end
				end
			end
			cree = boucle
		end
		defs[id] = cree
		connu = cree
	end
	return connu
end
Deplacement.rapports = {} :: { [string]: any }

-- Inclinaison vers l'avant du nageur (degrés) : 0 debout, 90 à plat ventre, 180 la tête en bas.
function Deplacement.inclinaison(c: Contexte): number
	local total = math.sqrt(c.vitesse * c.vitesse + c.vy * c.vy)
	if total < Deplacement.NAGE_LENTE then
		return 0
	end
	-- Qui frappe dans l'eau se redresse : son arme reste devant lui.
	if c.action then
		return 12
	end
	local monte = math.deg(math.atan2(c.vy, c.vitesse))
	local part = math.clamp((total - Deplacement.NAGE_LENTE) / 4, 0, 1)
	return math.clamp(82 - monte, 0, 155) * part
end

local function nage(c: Contexte): string
	local total = math.sqrt(c.vitesse * c.vitesse + c.vy * c.vy)
	if total < Deplacement.NAGE_LENTE then
		return "nage_place"
	end
	local surface = c.profondeur ~= nil and c.profondeur < Deplacement.SURFACE
	-- En surface, plonger franchement passe à la brasse.
	return if surface and c.vy > -c.vitesse * 0.8 then "nage_surface" else "nage_plongee"
end

-- Pose du moment, ou nil : rien à changer. `suivi` est gardé par l'appelant, un par personnage.
function Deplacement.avancer(suivi: Suivi, c: Contexte, dt: number): Choix?
	suivi.blesse = c.vie > 0
		and c.vie < (if suivi.blesse then Deplacement.BLESSE.sort else Deplacement.BLESSE.entre)
	local mode: string? = nil
	local pas = dt -- avance dans le cycle (s)
	if c.etat == "Swimming" then
		mode = nage(c)
		if mode ~= "nage_place" then
			local total = math.sqrt(c.vitesse * c.vitesse + c.vy * c.vy)
			pas = dt * math.clamp(total / 13, 0.7, 1.5)
		end
	elseif c.etat == "Climbing" then
		mode = if c.echelle then "escalade_echelle" else "escalade_paroi"
		-- La prise reste où elle est : un cycle par `course` studs, à reculons en descendant.
		pas = dt * c.vy / Data.course[mode]
	elseif AIR[c.etat] then
		suivi.chute = math.max(suivi.chute, -c.vy)
		if not c.action then
			local style = Deplacement.arme(c.categorie).style
			mode = (if c.vy < Deplacement.TOMBE then "chute_" else "saut_") .. style
		end
	elseif SOL[c.etat] then
		if suivi.chute >= Deplacement.ARRIVEE then
			suivi.arrivee = 0
			suivi.arriveeStyle = Deplacement.arme(c.categorie).style
		end
		suivi.chute = 0
	end
	if c.etat == "Swimming" or c.etat == "Climbing" or c.action or c.vitesse > 3 then
		suivi.arrivee = nil -- l'élan et les coups passent avant
	end
	if mode == nil and suivi.arrivee ~= nil and not AIR[c.etat] then
		local id = "arrivee_" .. suivi.arriveeStyle
		if suivi.arrivee + dt < Data.cycles[id].duree then
			mode = id
		else
			suivi.arrivee = nil
		end
	end
	if mode == nil and suivi.blesse and not c.action and SOL[c.etat] then
		mode = "blesse"
	end
	if mode == nil then
		suivi.mode = nil
		return nil
	end
	if mode ~= suivi.mode then
		suivi.mode = mode
		suivi.phase = 0
	else
		suivi.phase += pas
	end
	local cycle = Data.cycles[mode]
	if suivi.arrivee ~= nil then
		suivi.arrivee += dt
		suivi.phase = math.min(suivi.phase, cycle.duree)
	elseif cycle.boucle then
		suivi.phase %= cycle.duree
	end
	return { id = mode, t = suivi.phase }
end

-- Ce qui s'ajoute au buste et à la tête, en degrés { x, y, z } : allure de l'arme en course, dos voûté du blessé.
-- `jambe` : angle de la cuisse droite (degrés) ; les épaules suivent ainsi les vrais pas. `course`, `mal` : 0 à 1.
function Deplacement.ajout(
	categorie: string?,
	jambe: number,
	course: number,
	mal: number
): ({ number }, { number })
	local arme = Deplacement.arme(categorie)
	local s = math.clamp(jambe / 40, -1, 1)
	local libre = course * (1 - mal)
	-- Le blessé tombe sur la jambe gauche : un côté du pas pèse plus que l'autre.
	local boite = math.max(0, -s)
	local penche = arme.penche * libre + (13 + 5 * boite) * mal
	local taille = {
		-penche,
		arme.lacet * s * libre,
		-arme.roulis * s * libre + (4 + 3 * boite) * mal,
	}
	-- La tête garde l'horizon en course ; blessé, elle ne remonte qu'à moitié.
	local cou = {
		arme.penche * 0.8 * libre + 5 * mal,
		-arme.lacet * s * 0.8 * libre,
		arme.roulis * s * 0.7 * libre,
	}
	return taille, cou
end

return Deplacement
