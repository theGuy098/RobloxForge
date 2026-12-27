--!nocheck
-- La première arme, avec Haldren, de bout en bout : la quête « Le métal du colosse » (vraies données, vraies
-- conversations, vrai avancement), puis la forge en cinq gestes par le code du serveur (ForgeSeance). Seuls Roblox et le
-- filtre de texte sont remplacés. Puis tout ce qui peut mal tourner : départ en plein geste, double envoi, matières
-- vendues entre-temps, nom refusé, client pressé.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function shared(path)
	if game ~= nil then
		local node = game:GetService("ReplicatedStorage").Shared
		for _, name in string.split(path, "/") do
			node = node[name]
		end
		return (require :: any)(node)
	end
	return (require :: any)("../src/shared/" .. path)
end
local Recit = shared("data/histoire/Recit")
local Textes = shared("data/textes/Forge")
local Data = Loader.load("data", "ForgeGestesData")
local ForgeGestes = Loader.load("logic", "ForgeGestes")
local ForgeSeance = Loader.load("logic", "ForgeSeance")
local Forge = Loader.load("logic", "Forge")
local EquipmentData = Loader.load("data", "EquipmentData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local GameEventMap = Loader.load("logic", "GameEventMap")
local ItemHistory = Loader.load("logic", "ItemHistory")

local forge = Forge.new(EquipmentData)
local schema = DataSchema.new(PlayerDefaults)
local JOUEUR = "joueur"

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = deepCopy(item)
	end
	return result
end

local function compte(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- Un serveur : horloge, profil chargé, filtre de texte. `atelier.data` nil : joueur parti.
local function serveur(data)
	local atelier = {
		data = data,
		pres = true,
		t = 100,
		uids = 0,
		gestes = {},
		forgees = {},
		filtrages = 0,
	}
	atelier.filtre = function(texte)
		return texte
	end
	atelier.seance = ForgeSeance.new({
		regles = ForgeGestes.new(nil),
		forge = forge,
		weapons = WeaponCatalog.weapons,
		data = function()
			return atelier.data
		end,
		lieu = function()
			return if atelier.pres then "val_daube" else nil
		end,
		effective = function(profil)
			return profil.forgeLevel
		end,
		artisan = function()
			return "Kaïn"
		end,
		texte = function(cle)
			return Textes.fr[cle]
		end,
		filtrer = function(_, texte)
			atelier.filtrages += 1
			return atelier.filtre(texte)
		end,
		maintenant = function()
			return atelier.t
		end,
		jour = function()
			return 20448
		end,
		rng = function()
			return 0.42
		end,
		uid = function()
			atelier.uids += 1
			return "arme-" .. atelier.uids
		end,
		geste = function(_, etape)
			table.insert(atelier.gestes, etape)
		end,
		forgee = function(_, itemId, item)
			table.insert(atelier.forgees, { id = itemId, item = item })
			if atelier.apres then
				atelier.apres()
			end
		end,
	})
	return atelier
end

local CHOIX = {
	arme = "epees",
	coeur = "bois_cendre",
	manche = "bois_cendre",
	chauffe = "vif",
	frappe = "torsader",
	plongee = "lente",
	finition = "graver",
}

-- Joue les gestes jusqu'à `fin` (étape où l'on s'arrête, choix faits mais geste non validé).
local function jouer(atelier, vue, fin)
	for _ = 1, 10 do
		for _, rubrique in vue.rubriques do
			local veut = CHOIX[rubrique.id]
			if veut ~= nil and rubrique.choisi ~= veut then
				local reponse = atelier.seance.choisir(JOUEUR, rubrique.id, veut)
				assert(reponse.ok, rubrique.id .. " : " .. tostring(reponse.raison))
				vue = reponse.vue
			end
		end
		if vue.etape == fin then
			return vue
		end
		atelier.t += Data.DECISION
		local reponse = atelier.seance.valider(JOUEUR, vue.etape)
		assert(reponse.ok, vue.etape .. " : " .. tostring(reponse.raison))
		atelier.t += reponse.duree
		vue = reponse.vue
	end
	error("la forge ne finit pas")
end

local function profil()
	local data = schema.default(0)
	data.materials = { fer_brut = 8, bois_cendre = 4 }
	return data
end

return function()
	describe("Première forge : la quête de Haldren", function()
		it("ramasser, chasser, écouter, forger, nommer, montrer son arme", function()
			local data = schema.default(0)
			data.level = 2
			data.unspentPoints += PlayerDefaults.pointsPerLevel
			data.mainQuest = { current = "c0_02", index = 1, count = 0, done = { c0_01 = true } }
			local paroles = {}

			local function etat()
				local state = StoryFlow.load(Recit, data.mainQuest)
				local ctx = StoryFlow.contextOf(state, data, { secret = "1" })
				return StoryFlow.current(Recit, state, ctx), state, ctx
			end
			local finies = {}
			local function avance(event)
				for _, change in (StoryFlow.apply(Recit, data, event, { secret = "1" })) do
					if change.kind == "questDone" then
						finies[change.questId] = true
					end
				end
			end
			local function emet(fait, champs)
				local plan, raison = GameEventMap.plan(fait, champs)
				assert(plan, tostring(raison))
				for _, signal in plan.quests do
					local event = StoryFlow.eventFrom(signal.name, signal.payload)
					if event ~= nil then
						avance(event)
					end
				end
			end
			local function parle(objective)
				local _, state, ctx = etat()
				local scene = StoryFlow.sceneAt(Recit, state, ctx, objective.at or objective.target)
				assert(scene, "Haldren n'a rien à dire : " .. objective.scene)
				local sessions = DialogueFlow.newSessions()
				local function demande()
					return {
						now = 0,
						context = select(3, etat()),
						player = { x = 1, y = 0, z = 0 },
						npc = { x = 0, y = 0, z = 0 },
						commit = function(tree, effects)
							return (
								DialogueFlow.applyEffects(data, tree, effects, {
									now = 0,
									isMaterial = function()
										return true
									end,
									isConsumable = function()
										return true
									end,
								})
							) ~= nil
						end,
						refresh = function()
							return select(3, etat())
						end,
					}
				end
				local reponse = DialogueFlow.open(sessions, 1, scene, demande())
				for _ = 1, 20 do
					assert(reponse.ok, scene.id .. " : " .. tostring(reponse.reason))
					if reponse.ended then
						break
					end
					table.insert(paroles, sessions[1].state.nodeId)
					local requete = demande()
					requete.now = #paroles
					reponse =
						DialogueFlow.choose(sessions, 1, reponse.view.options[1].index, requete)
				end
				avance({ type = "scene", target = scene.id })
			end

			local atelier = serveur(data)
			atelier.apres = function()
				emet("weaponForged") -- ce qu'émet ForgeGestesService
			end
			local debut, forgees = nil, 0
			for _ = 1, 40 do
				if finies.c0_02 then
					break
				end
				local objective = etat().objective
				if objective.scene ~= nil then
					parle(objective)
				elseif objective.type == "interact" then
					emet("objectUsed", { target = objective.path[etat().count + 1] })
				elseif objective.type == "kill" then
					emet("monsterKilled", { species = "gelatin", zone = "rives" })
				elseif objective.type == "forge" then
					expect(data.materials.fer_brut).to.equal(8) -- don de Haldren
					expect(data.materials.bois_cendre).to.equal(4)
					debut = atelier.t
					local ouverture = atelier.seance.ouvrir(JOUEUR)
					assert(ouverture.ok, tostring(ouverture.raison))
					expect(ouverture.vue.premiere).to.equal(true)
					expect(ouverture.vue.mode).to.equal("apprenti")
					-- Une seule matière convient au métal : la place se remplit seule.
					expect(ouverture.vue.decisions.metal).to.equal("fer_brut")
					local vue = jouer(atelier, ouverture.vue, "finir")
					atelier.t += Data.DECISION + Data.NOMMER
					local fin = atelier.seance.finir(JOUEUR, vue.ticket, "propose", vue.noms[1])
					assert(fin.ok, tostring(fin.raison))
					atelier.t += Data.gestes.finir
					forgees += 1
				else
					error("objectif inattendu : " .. objective.type)
				end
			end
			assert(finies.c0_02, "la quête n'est pas finie")
			expect(forgees).to.equal(1)
			assert(#paroles >= 5, "Haldren a trop peu parlé")

			-- L'arme : une seule, signée, nommée, datée, avec son histoire, portable tout de suite.
			expect(compte(data.items)).to.equal(1)
			local item = data.items["arme-1"]
			expect(item.smithName).to.equal("Kaïn")
			assert(item.givenName and #item.givenName > 0, "arme sans nom")
			local ligne = ItemHistory.decode(item.history[1])
			expect(ligne.code).to.equal("forge")
			expect(ligne.day).to.equal(20448)
			expect(ligne.args[2]).to.equal("val_daube")
			local fiche = ForgeGestes.new(nil).fiche(item)
			expect(fiche.matiere).to.equal("fer_brut")
			expect(fiche.gestes.frappe).to.equal("torsader")
			expect(data.materials.fer_brut).to.equal(5)
			expect(data.materials.bois_cendre).to.equal(1)
			local valide, raison = schema.validate(data)
			assert(valide, tostring(raison))
			expect(table.concat(atelier.gestes, " ")).to.equal(
				"choisir chauffer frapper tremper finir"
			)
			-- Durée vécue, choix compris (la décision du métal et du bain n'existe pas).
			local duree = atelier.t - debut
			assert(duree >= 55 and duree <= 90, `première forge en {duree} s`)
		end)
	end)

	describe("Forge en cinq gestes : quand ça tourne mal", function()
		it(
			"une déconnexion à n'importe quel geste ne prend rien et se reprend ailleurs",
			function()
				for index, etape in Data.etapes do
					local atelier = serveur(profil())
					local vue = jouer(atelier, atelier.seance.ouvrir(JOUEUR).vue, etape)
					-- Le joueur part ; seul le profil sauvegardé survit, sur un autre serveur.
					atelier.seance.oublier(JOUEUR)
					local sauve = deepCopy(atelier.data)
					expect((schema.validate(sauve))).to.equal(true)
					expect(compte(sauve.items)).to.equal(0)
					expect(sauve.materials.fer_brut).to.equal(8)
					local _, reparations = DataHealth.repair(sauve)
					expect(#reparations).to.equal(0)

					local autre = serveur(sauve)
					local ouverture = autre.seance.ouvrir(JOUEUR)
					expect(ouverture.reprise).to.equal(true)
					expect(ouverture.vue.index).to.equal(index)
					for id, valeur in vue.decisions do
						expect(ouverture.vue.decisions[id]).to.equal(valeur)
					end
					local fin = jouer(autre, ouverture.vue, "finir")
					local resultat = autre.seance.finir(JOUEUR, fin.ticket, "sans", "")
					assert(resultat.ok, tostring(resultat.raison))
					expect(compte(sauve.items)).to.equal(1)
					expect(sauve.materials.fer_brut).to.equal(5)
					-- Le brouillon est parti avec les matières : rien à rejouer.
					expect(sauve.settings.options[ForgeSeance.BROUILLON]).to.equal(nil)
					expect(autre.seance.ouvrir(JOUEUR).reprise).to.equal(false)
				end
			end
		)

		it("cent envois du dernier geste donnent une seule arme", function()
			local atelier = serveur(profil())
			local vue = jouer(atelier, atelier.seance.ouvrir(JOUEUR).vue, "finir")
			local premier = atelier.seance.finir(JOUEUR, vue.ticket, "sans", "")
			for _ = 1, 100 do
				local encore = atelier.seance.finir(JOUEUR, vue.ticket, "sans", "")
				expect(encore.itemId).to.equal(premier.itemId)
			end
			expect(compte(atelier.data.items)).to.equal(1)
			expect(#atelier.forgees).to.equal(1)
			expect(atelier.data.materials.fer_brut).to.equal(5)
			-- Un vieux ticket ne vaut rien pour la forge suivante.
			local suite = atelier.seance.ouvrir(JOUEUR)
			expect(suite.vue.ticket ~= vue.ticket).to.equal(true)
			expect(atelier.seance.finir(JOUEUR, vue.ticket, "sans", "").raison).to.equal("fermee")
		end)

		it("pendant le filtre du nom : double envoi, départ, vente des matières", function()
			local function lance(pendant)
				local atelier = serveur(profil())
				local vue = jouer(atelier, atelier.seance.ouvrir(JOUEUR).vue, "finir")
				atelier.filtre = function(texte)
					coroutine.yield()
					return texte
				end
				local resultat
				local fil = coroutine.create(function()
					resultat = atelier.seance.finir(JOUEUR, vue.ticket, "libre", "Aube")
				end)
				coroutine.resume(fil)
				pendant(atelier, vue)
				local ok, erreur = coroutine.resume(fil)
				assert(ok, tostring(erreur))
				return atelier, resultat
			end
			local atelier, resultat = lance(function(a, vue)
				expect(a.seance.finir(JOUEUR, vue.ticket, "sans", "").raison).to.equal("patience")
				expect(a.seance.choisir(JOUEUR, "finition", "polir").ok).to.equal(false)
			end)
			expect(resultat.ok).to.equal(true)
			expect(resultat.nom).to.equal("Aube")
			expect(compte(atelier.data.items)).to.equal(1)

			local parti = nil
			atelier, resultat = lance(function(a)
				parti = a.data
				a.data = nil
				a.seance.oublier(JOUEUR)
			end)
			expect(resultat.ok).to.equal(false)
			expect(compte(parti.items)).to.equal(0)
			expect(parti.materials.fer_brut).to.equal(8)

			atelier, resultat = lance(function(a)
				a.data.materials.fer_brut = 1
			end)
			expect(resultat.raison).to.equal("matieres")
			expect(resultat.vue.etape).to.equal("choisir")
			expect(compte(atelier.data.items)).to.equal(0)
			expect(atelier.data.materials.bois_cendre).to.equal(4)
		end)

		it(
			"noms : refusé, trop long, trop fréquent, filtre en panne ; rien n'est perdu",
			function()
				local atelier = serveur(profil())
				local vue = jouer(atelier, atelier.seance.ouvrir(JOUEUR).vue, "finir")
				local function essaie(sorte, texte)
					return atelier.seance.finir(JOUEUR, vue.ticket, sorte, texte).raison
				end
				expect(essaie("libre", "   ")).to.equal("nom_invalide")
				expect(essaie("libre", string.rep("é", 25))).to.equal("nom_invalide")
				expect(essaie("libre", "\xff\xfe")).to.equal("nom_invalide")
				expect(essaie("propose", "atelier_reparer")).to.equal("nom_invalide")
				expect(atelier.filtrages).to.equal(0)
				atelier.filtre = function()
					return "#####"
				end
				expect(essaie("libre", "Vilain mot")).to.equal("nom_refuse")
				expect(essaie("libre", "Autre")).to.equal("nom_trop_tot")
				expect(atelier.filtrages).to.equal(1)
				atelier.t += Data.DELAI_NOM
				atelier.filtre = function()
					return nil
				end
				expect(essaie("libre", "Autre")).to.equal("filtre")
				atelier.t += Data.DELAI_NOM
				atelier.filtre = function()
					error("panne")
				end
				expect(essaie("libre", "Autre")).to.equal("filtre")
				expect(compte(atelier.data.items)).to.equal(0)
				expect(atelier.data.materials.fer_brut).to.equal(8)
				-- Un nom proposé marche toujours, sans attendre ni filtrer.
				expect(atelier.seance.finir(JOUEUR, vue.ticket, "propose", vue.noms[2]).ok).to.equal(
					true
				)
			end
		)

		it("un client pressé ou menteur n'obtient rien", function()
			local atelier = serveur(profil())
			local seance = atelier.seance
			expect(seance.valider(JOUEUR, "choisir").raison).to.equal("fermee")
			local vue = seance.ouvrir(JOUEUR).vue
			expect(seance.finir(JOUEUR, vue.ticket, "sans", "").raison).to.equal("etape")
			expect(seance.valider(JOUEUR, "finir").raison).to.equal("etape")
			expect(seance.valider(JOUEUR, "choisir").raison).to.equal("incomplet")
			expect(seance.choisir(JOUEUR, "frappe", "plier").raison).to.equal("choix_inconnu")
			expect(seance.choisir(JOUEUR, "metal", "lingot_lingot_de_or").raison).to.equal(
				"choix_inconnu"
			)
			expect(seance.choisir(JOUEUR, "arme", "arcs").raison).to.equal("choix_inconnu")
			vue = jouer(atelier, vue, "chauffer")
			expect(seance.valider(JOUEUR, "chauffer").ok).to.equal(true)
			seance.choisir(JOUEUR, "frappe", "plier")
			expect(seance.valider(JOUEUR, "frapper").raison).to.equal("trop_tot")
			atelier.pres = false
			atelier.t += 60
			expect(seance.valider(JOUEUR, "frapper").raison).to.equal("trop_loin")
			atelier.pres = true
			expect(seance.valider(JOUEUR, "frapper").ok).to.equal(true)
			expect(compte(atelier.data.items)).to.equal(0)
		end)

		it("reposer ses outils efface tout sans rien coûter", function()
			local atelier = serveur(profil())
			jouer(atelier, atelier.seance.ouvrir(JOUEUR).vue, "tremper")
			atelier.seance.abandonner(JOUEUR)
			expect(atelier.data.materials.fer_brut).to.equal(8)
			local ouverture = atelier.seance.ouvrir(JOUEUR)
			expect(ouverture.reprise).to.equal(false)
			expect(ouverture.vue.index).to.equal(1)
		end)

		it("un brouillon abîmé ou trafiqué repart de zéro sans erreur", function()
			for _, texte in
				{
					"",
					"n'importe quoi",
					"1;9;1;-;-;-;-;-;-;-;-",
					"1;5;1;aaaaa1;-;-;-;-;-;-;-",
					"1;3;1;-;-;-;lancer;plier;feu;coup;polir",
					12,
				}
			do
				local data = profil()
				data.settings.options[ForgeSeance.BROUILLON] = texte
				local ouverture = serveur(data).seance.ouvrir(JOUEUR)
				expect(ouverture.ok).to.equal(true)
				expect(ouverture.vue.index).to.equal(1)
			end
		end)

		it("le plus long brouillon possible tient dans le réglage du profil", function()
			local decisions = {
				arme = "fleaux",
				metal = "fer_brut",
				coeur = "bois_cendre@legendaire",
				manche = "bois_cendre@legendaire",
				chauffe = "sombre",
				frappe = "torsader",
				feu = "sable",
				plongee = "lente",
				finition = "graver",
			}
			local texte = ForgeSeance.ecrire(5, decisions)
			assert(#texte <= DataSchema.LIMITS.optionText, `{#texte} caractères`)
			local etape, relu = ForgeSeance.relire(texte)
			expect(etape).to.equal(5)
			for id, valeur in decisions do
				expect(relu[id]).to.equal(valeur)
			end
		end)
	end)
end
