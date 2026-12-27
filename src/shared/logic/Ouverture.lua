--!strict
-- Déroulé de l'ouverture, en logique pure : quel temps fort, quels repères déclencher, quand passer au suivant.
-- L'appelant donne le temps écoulé et ce que fait le joueur ; il reçoit la liste ordonnée de ce qu'il faut faire.
-- Règles tenues ici : jamais de joueur bloqué (au-delà de `grace`, le jeu réussit le geste à sa place), jamais de repère
-- perdu ni joué deux fois, choix du ruban obligatoire, version calme de même durée.

local CameraPath = (require :: any)(
	if game ~= nil then script.Parent.CameraPath else "./CameraPath"
)
local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.OuvertureData else "../data/OuvertureData"
)

type Vec = { x: number, y: number, z: number }
type Cle = { t: number, pos: Vec, look: Vec, fov: number, ease: string?, cut: boolean? }
export type Chemin = { Cle }

export type Entree = {
	-- Décor chargé et personnage présent.
	pret: boolean?,
	-- Vrai si le joueur est à moins de `rayon` studs du lieu.
	proche: ((lieu: string, rayon: number) -> boolean)?,
	touche: boolean?, -- appui sur le geste depuis la dernière image
	tient: boolean?, -- appui maintenu
	frappe: boolean?,
	choix: string?,
}

export type Fait = {
	-- temps (un temps fort commence), repere, reussi, aide (le jeu termine le geste), fin
	genre: string,
	temps: any?,
	repere: any?,
	passe: boolean?,
}

export type Etat = {
	index: number,
	t: number, -- secondes depuis le début du temps fort
	attendu: number, -- secondes passées à attendre le décor
	reussi: number?, -- instant de la réussite
	tenu: number, -- secondes d'appui maintenu
	joues: { [number]: boolean },
	calme: boolean,
	choix: string?,
	fini: boolean,
	total: number,
}

local Ouverture = {}

-- Une image très longue (téléphone qui se fige) ne saute rien : le temps avance au plus de cela par image.
Ouverture.PAS_MAX = 0.25
-- L'appui maintenu retombe quand le joueur relâche, deux fois plus vite qu'il ne monte.
local RETOMBE = 2

function Ouverture.nouveau(calme: boolean?): Etat
	return {
		index = 0,
		t = 0,
		attendu = 0,
		reussi = nil,
		tenu = 0,
		joues = {},
		calme = calme == true,
		choix = nil,
		fini = false,
		total = 0,
	}
end

function Ouverture.temps(etat: Etat): any
	return Data.temps[etat.index]
end

-- Ce repère vaut-il pour cette version ?
function Ouverture.garde(repere: any, calme: boolean): boolean
	return if calme then repere.vif ~= true else repere.calme ~= true
end

-- Avancement (0 à 1) du geste maintenu en cours.
function Ouverture.avancement(etat: Etat): number
	local temps = Ouverture.temps(etat)
	local but = if temps then temps.but else nil
	if but == nil or but.genre ~= "tenir" then
		return 0
	end
	return if etat.reussi ~= nil then 1 else math.clamp(etat.tenu / but.secondes, 0, 1)
end

-- Vrai si le joueur peut marcher pendant ce temps fort.
function Ouverture.marche(temps: any): boolean
	return temps ~= nil and temps.genre == "jeu"
end

local function jouer(etat: Etat, faits: { Fait })
	local temps = Ouverture.temps(etat)
	for numero, repere in temps.reperes do
		if etat.joues[numero] or not Ouverture.garde(repere, etat.calme) then
			continue
		end
		local depuis = if repere.apres then etat.reussi else 0
		if depuis ~= nil and etat.t >= depuis + repere.at then
			etat.joues[numero] = true
			table.insert(faits, { genre = "repere", temps = temps, repere = repere })
		end
	end
end

local function entrer(etat: Etat, faits: { Fait })
	-- L'heure du ciel ne reste jamais en arrière si le joueur a été plus rapide que prévu.
	local avant = Ouverture.temps(etat)
	if avant ~= nil then
		for numero, repere in avant.reperes do
			if repere.heure ~= nil and not etat.joues[numero] then
				table.insert(faits, { genre = "repere", temps = avant, repere = repere })
			end
		end
	end
	etat.index += 1
	etat.t, etat.attendu, etat.tenu, etat.reussi = 0, 0, 0, nil
	etat.joues = {}
	local temps = Ouverture.temps(etat)
	if temps == nil then
		etat.fini = true
		table.insert(faits, { genre = "fin" })
		return
	end
	table.insert(faits, { genre = "temps", temps = temps })
	jouer(etat, faits)
end

local function reussi(etat: Etat, temps: any, entree: Entree, dt: number): boolean
	local but = temps.but
	local genre = but.genre
	if genre == "aller" then
		return entree.proche ~= nil and entree.proche(but.lieu, but.rayon)
	elseif genre == "toucher" then
		return entree.touche == true
	elseif genre == "frapper" then
		return entree.frappe == true
	elseif genre == "tenir" then
		if entree.tient == true then
			etat.tenu += dt
		else
			etat.tenu = math.max(0, etat.tenu - dt * RETOMBE)
		end
		return etat.tenu >= but.secondes
	elseif genre == "choisir" then
		if table.find(Data.rubans, entree.choix) ~= nil then
			etat.choix = entree.choix
			return true
		end
	end
	return false
end

-- Fait avancer la scène de `dt` secondes. Renvoie ce qu'il faut faire, dans l'ordre.
function Ouverture.avancer(etat: Etat, dt: number, entree: Entree): { Fait }
	local faits: { Fait } = {}
	if etat.fini then
		return faits
	end
	if etat.index == 0 then
		entrer(etat, faits)
		return faits
	end
	local pas = math.clamp(dt, 0, Ouverture.PAS_MAX)
	local temps = Ouverture.temps(etat)
	etat.total += pas
	-- L'écran reste couvert tant que le village n'est pas là, mais pas sans fin.
	if
		temps.attente ~= nil
		and entree.pret ~= true
		and etat.t + pas >= temps.duree
		and etat.attendu < temps.attente
	then
		etat.attendu += pas
		jouer(etat, faits)
		return faits
	end
	etat.t += pas
	local but = temps.but
	if but ~= nil and etat.reussi == nil then
		local fait = reussi(etat, temps, entree, pas)
		if not fait and temps.grace ~= nil and etat.t >= temps.duree + temps.grace then
			-- Le jeu finit le geste pour lui : personne ne reste coincé, quelle que soit la raison.
			table.insert(faits, { genre = "aide", temps = temps })
			fait = true
		end
		if fait then
			etat.reussi = etat.t
			table.insert(faits, { genre = "reussi", temps = temps })
		end
	end
	jouer(etat, faits)
	local suivant = false
	if but == nil then
		suivant = etat.t >= temps.duree
	elseif etat.reussi ~= nil then
		suivant = etat.t >= math.max(temps.min or 0, etat.reussi + (temps.suite or 0))
	end
	if suivant then
		entrer(etat, faits)
	end
	return faits
end

-- Passer la scène : seulement si elle a déjà été vue. Le ruban, lui, a forcément déjà été choisi.
function Ouverture.passer(etat: Etat, dejaVue: boolean): { Fait }
	if not dejaVue or etat.fini then
		return {}
	end
	etat.fini = true
	return { { genre = "fin", passe = true } }
end

-- Lieux ----------------------------------------------------------------------------------------------

export type Position = { x: number, y: number, z: number, lacet: number }

-- Résout les lieux nommés. `trouver(modele)` : { x, z, lacet } du bâtiment dans la place, ou nil ; `sol(x, z)` : hauteur.
function Ouverture.lieux(
	trouver: (modele: string) -> { x: number, z: number, lacet: number }?,
	sol: (x: number, z: number) -> number
): { [string]: Position }
	local resultat: { [string]: Position } = {}
	for id, lieu in Data.lieux do
		local base = if lieu.modele ~= nil then trouver(lieu.modele) else nil
		local x: number, z: number, lacet: number = lieu.x, lieu.z, lieu.lacet or 0
		if base ~= nil then
			x, z, lacet = base.x, base.z, base.lacet
		end
		local ici = lieu.ici
		if ici ~= nil then
			local a = math.rad(lacet)
			local c, s = math.cos(a), math.sin(a)
			x, z = x + ici[1] * c + ici[3] * s, z - ici[1] * s + ici[3] * c
		end
		resultat[id] = { x = x, y = sol(x, z), z = z, lacet = lacet }
	end
	return resultat
end

function Ouverture.point(lieux: { [string]: Position }, point: any): Vec
	local base = lieux[point.lieu]
	return { x = base.x + point.dx, y = base.y + point.up, z = base.z + point.dz }
end

-- Trajectoire de caméra d'un temps fort filmé. Version calme : chaque plan est une image fixe, son dernier cadrage.
-- `sol` (facultatif) : la caméra ne passe jamais sous le terrain.
function Ouverture.trajectoire(
	temps: any,
	lieux: { [string]: Position },
	calme: boolean,
	sol: ((x: number, z: number) -> number)?
): Chemin
	local cles: Chemin = {}
	for _, plan in temps.camera do
		local pos = Ouverture.point(lieux, plan.pos)
		if sol ~= nil then
			pos.y = math.max(pos.y, sol(pos.x, pos.z) + 3.5)
		end
		table.insert(cles, {
			t = plan.t,
			pos = pos,
			look = Ouverture.point(lieux, plan.look),
			fov = plan.fov,
			ease = plan.ease,
			cut = plan.cut,
		})
	end
	if not calme then
		return cles
	end
	for i = #cles, 1, -1 do
		local suivante = cles[i + 1]
		if suivante ~= nil and not suivante.cut then
			cles[i].pos, cles[i].look, cles[i].fov = suivante.pos, suivante.look, suivante.fov
		end
	end
	return cles
end

-- Compte des marqués ----------------------------------------------------------------------------------

local function groupe(n: number, separateur: string): string
	local texte = string.format("%d", n)
	local longueur = #texte
	local morceaux = {}
	for i = 1, longueur do
		table.insert(morceaux, string.sub(texte, i, i))
		if i < longueur and (longueur - i) % 3 == 0 then
			table.insert(morceaux, separateur)
		end
	end
	return table.concat(morceaux)
end

-- « 12 408 » et « 12 409e » (ou « 12,408 » et « 12,409th »). Nil si le compte n'est pas connu : la phrase sans nombre.
function Ouverture.compte(total: any, langue: string): (string?, string?)
	if type(total) ~= "number" or total ~= total or total < 2 or total > 1e12 then
		return nil, nil
	end
	local rang = math.floor(total) + 1
	if langue == "en" then
		local dizaine, unite = rang % 100, rang % 10
		local fin = if dizaine >= 11 and dizaine <= 13
			then "th"
			elseif unite == 1 then "st"
			elseif unite == 2 then "nd"
			elseif unite == 3 then "rd"
			else "th"
		return groupe(rang - 1, ","), groupe(rang, ",") .. fin
	end
	-- Espace insécable : le nombre ne se coupe pas en fin de ligne.
	return groupe(rang - 1, "\u{00A0}"), groupe(rang, "\u{00A0}") .. "e"
end

-- Contrôle des données --------------------------------------------------------------------------------

-- Problèmes d'écriture, en français ; liste vide = tout est jouable.
function Ouverture.problemes(lieux: { [string]: Position }): { string }
	local liste: { string } = {}
	local films, vus = 0, {}
	for _, temps in Data.temps do
		local function dire(message: string)
			table.insert(liste, temps.id .. " : " .. message)
		end
		if vus[temps.id] then
			dire("identifiant en double")
		end
		vus[temps.id] = true
		if temps.genre == "film" then
			films += 1
			if temps.duree > Data.filmMax then
				dire("moment filmé trop long")
			end
			if temps.camera == nil then
				dire("moment filmé sans caméra")
			end
		end
		if temps.camera ~= nil then
			for _, calme in { false, true } do
				local ok, raison =
					CameraPath.validate(Ouverture.trajectoire(temps, lieux, calme, nil))
				if not ok then
					dire("caméra : " .. tostring(raison))
				end
			end
			if temps.camera[#temps.camera].t ~= temps.duree then
				dire("la caméra ne dure pas tout le temps fort")
			end
		end
		local but = temps.but
		if but ~= nil and but.genre ~= "choisir" and temps.grace == nil then
			dire("un geste sans délai de secours peut bloquer le joueur")
		end
		for _, id in { but and but.lieu or false, temps.secours or false, temps.place or false } do
			if id and lieux[id] == nil then
				dire("lieu inconnu " .. tostring(id))
			end
		end
		for _, repere in temps.reperes do
			local limite = if repere.apres then temps.suite or 0 else temps.duree
			if repere.at < 0 or repere.at > limite then
				dire(`repère à {repere.at} s jamais atteint`)
			end
			if repere.apres and but == nil then
				dire("repère « après » sans geste")
			end
			if repere.lieu ~= nil and lieux[repere.lieu] == nil then
				dire("lieu inconnu " .. repere.lieu)
			end
			if repere.indice ~= nil and Data.gestes[repere.indice] == nil then
				dire("geste inconnu " .. repere.indice)
			end
		end
	end
	if films > Data.filmsMax then
		table.insert(liste, `{films} moments filmés pour {Data.filmsMax} permis`)
	end
	return liste
end

return Ouverture
