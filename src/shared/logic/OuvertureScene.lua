--!strict
-- Conduite de l'ouverture chez le joueur, sans appel Roblox : demande le départ, déroule logic/Ouverture, parle au
-- serveur et rend toujours la main. L'affichage est fourni par l'appelant (`Hote`).
-- Un effet en panne n'arrête pas la scène. Ce dont on ne peut pas se passer (ouvrir, lire les gestes, montrer les
-- rubans, dessiner l'image) l'abandonne : « echec » au serveur, et elle reviendra à la prochaine connexion.

local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.OuvertureData else "../data/OuvertureData"
)
local Ouverture = (require :: any)(if game ~= nil then script.Parent.Ouverture else "./Ouverture")

export type Hote = {
	envoyer: (message: string, valeur: string?) -> (),
	avertir: (message: string) -> (),
	calme: () -> boolean,
	-- Essentiels.
	ouvrir: (depart: any, etat: any) -> (),
	entree: (etat: any) -> any,
	rubans: (ids: { string }, choisir: (id: string) -> ()) -> (),
	image: (dt: number, etat: any) -> (),
	-- Facultatifs : en panne, la scène continue.
	temps: (temps: any, etat: any) -> (),
	repere: (repere: any, temps: any, etat: any) -> (),
	reussi: (temps: any, etat: any) -> (),
	-- Rend caméra, commandes, lumière et interface. Appelée une seule fois par scène ouverte.
	restaurer: () -> (),
}

export type Scene = {
	-- repos, attente (le serveur n'a pas répondu), jeu, finie
	phase: string,
	-- fin, passe, vue (rien à jouer), ou la raison de l'abandon
	issue: string?,
	etat: any,
	demarrer: () -> (),
	recevoir: (depart: any) -> (),
	avancer: (dt: number) -> (),
	passer: () -> (),
	basculerCalme: () -> boolean?,
	abandonner: (raison: string) -> (),
}

local OuvertureScene = {}

function OuvertureScene.nouvelle(hote: Hote): Scene
	local scene = { phase = "repos", issue = nil, etat = nil } :: any
	local attendu, essais, duree, erreurs = 0, 0, 0, 0
	local ouvert, rejouee = false, false
	local choix: string? = nil

	local function avertir(message: string)
		pcall(hote.avertir, message)
	end

	local function envoyer(message: string, valeur: string?)
		local ok, raison = (pcall :: any)(hote.envoyer, message, valeur)
		if not ok then
			avertir(`envoi {message} : {raison}`)
		end
	end

	local function clore(issue: string)
		scene.phase, scene.issue = "finie", issue
		if ouvert then
			ouvert = false
			local ok, raison = (pcall :: any)(hote.restaurer)
			if not ok then
				avertir("restitution : " .. tostring(raison))
			end
		end
	end

	function scene.abandonner(raison: string)
		if scene.phase ~= "attente" and scene.phase ~= "jeu" then
			return
		end
		avertir("scène abandonnée : " .. raison)
		envoyer("echec", nil)
		clore(raison)
	end

	local function essentiel(nom: string, f: any, ...: any): (boolean, any)
		local ok, resultat = pcall(f, ...)
		if not ok then
			scene.abandonner(`{nom} : {resultat}`)
		end
		return ok, resultat
	end

	local function facultatif(nom: string, f: any, ...: any)
		local ok, raison = pcall(f, ...)
		if ok then
			return
		end
		erreurs += 1
		avertir(`{nom} : {raison}`)
		if erreurs > Data.client.erreursMax then
			scene.abandonner("trop d'effets en panne")
		end
	end

	local function traiter(faits: { any })
		for _, fait in faits do
			if scene.phase ~= "jeu" then
				return
			end
			local temps = fait.temps
			if fait.genre == "temps" then
				-- Au premier temps fort, le serveur a déjà placé le joueur.
				if temps.place ~= nil and scene.etat.index > 1 then
					envoyer("rejoindre", temps.place)
				end
				facultatif("temps " .. temps.id, hote.temps, temps, scene.etat)
				if scene.phase == "jeu" and temps.but ~= nil and temps.but.genre == "choisir" then
					choix = nil
					essentiel("rubans", hote.rubans, Data.rubans, function(id: string)
						choix = id
					end)
				end
			elseif fait.genre == "repere" then
				local nom = fait.repere.effet or fait.repere.texte or fait.repere.son
				facultatif(
					`{temps.id} {nom or fait.repere.indice or "heure"}`,
					hote.repere,
					fait.repere,
					temps,
					scene.etat
				)
			elseif fait.genre == "reussi" then
				if temps.but.genre == "choisir" then
					envoyer("ruban", scene.etat.choix)
				end
				facultatif("réussite " .. temps.id, hote.reussi, temps, scene.etat)
			elseif fait.genre == "aide" then
				if temps.secours ~= nil then
					envoyer("rejoindre", temps.secours)
				end
			elseif fait.genre == "fin" then
				envoyer(if fait.passe then "passer" else "fin", nil)
				clore(if fait.passe then "passe" else "fin")
			end
		end
	end

	function scene.demarrer()
		if scene.phase ~= "repos" then
			return
		end
		scene.phase = "attente"
		envoyer("pret", nil)
	end

	-- Réponse du serveur (remote OuvertureEtat). Arrive aussi sans demande quand la scène est rejouée.
	function scene.recevoir(depart: any)
		if type(depart) ~= "table" or scene.phase == "jeu" then
			return
		end
		if depart.vue then
			if scene.phase == "attente" then
				clore("vue")
			end
			return
		end
		-- Après une fin ou un abandon, seule une scène rejouée repart : pas une réponse en retard.
		if scene.phase == "finie" and depart.rejouee ~= true then
			return
		end
		scene.phase, scene.issue = "jeu", nil
		duree, erreurs, choix = 0, 0, nil
		rejouee = depart.rejouee == true
		scene.etat = Ouverture.nouveau(hote.calme())
		-- Marquée ouverte avant d'ouvrir : une ouverture à moitié faite est défaite aussi.
		ouvert = true
		essentiel("ouverture", hote.ouvrir, depart, scene.etat)
	end

	function scene.avancer(dt: number)
		if scene.phase == "attente" then
			attendu += dt
			if attendu >= Data.serveur.relance then
				attendu = 0
				essais += 1
				if essais > Data.serveur.relances then
					scene.abandonner("le serveur ne répond pas")
				else
					envoyer("pret", nil)
				end
			end
			return
		end
		if scene.phase ~= "jeu" then
			return
		end
		duree += dt
		if duree > Data.client.dureeMax then
			scene.abandonner("scène trop longue")
			return
		end
		local ok, entree = essentiel("gestes", hote.entree, scene.etat)
		if not ok then
			return
		end
		entree.choix = choix
		local avance, faits = essentiel("déroulé", Ouverture.avancer, scene.etat, dt, entree)
		if not avance then
			return
		end
		traiter(faits)
		if scene.phase == "jeu" then
			essentiel("image", hote.image, dt, scene.etat)
		end
	end

	function scene.passer()
		if scene.phase == "jeu" then
			traiter(Ouverture.passer(scene.etat, rejouee))
		end
	end

	-- Seulement pendant le noir du début. Renvoie le nouveau réglage, ou nil si c'est trop tard.
	function scene.basculerCalme(): boolean?
		if scene.phase ~= "jeu" or scene.etat.index > 1 then
			return nil
		end
		scene.etat.calme = not scene.etat.calme
		return scene.etat.calme
	end

	return scene :: any
end

return OuvertureScene
