--!nocheck
-- Forge en cinq gestes : règles des points, durées, signature gravée, transaction, et équilibre des choix.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "ForgeGestesData")
local ForgeGestes = Loader.load("logic", "ForgeGestes")
local Forge = Loader.load("logic", "Forge")
local EquipmentData = Loader.load("data", "EquipmentData")
local MaterialData = Loader.load("data", "MaterialData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ItemHistory = Loader.load("logic", "ItemHistory")
local ItemStats = Loader.load("logic", "ItemStats")
local Validators = Loader.load("logic", "Validators")

local forge = Forge.new(EquipmentData)
local schema = DataSchema.new(PlayerDefaults)
local SAC = { fer_brut = 8, bois_cendre = 4 }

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
local Textes = shared("data/textes/Forge")

local LAME = {
	arme = "epees",
	metal = "fer_brut",
	coeur = "bois_cendre",
	manche = "bois_cendre",
	chauffe = "vif",
	frappe = "etirer",
	feu = "eau",
	plongee = "fil",
	finition = "polir",
}

local function demande(changes)
	local base = {
		forge = forge,
		effective = 1,
		weapons = WeaponCatalog.weapons,
		rng = function()
			return 0.5
		end,
		uid = function()
			return "lame-1"
		end,
		artisan = "Kaïn",
		jour = 20448,
		lieu = "val_daube",
		nom = "Dernière Lueur",
	}
	for key, value in changes or {} do
		base[key] = value
	end
	return base
end

local function profil()
	local data = schema.default(0)
	data.materials = table.clone(SAC)
	return data
end

return function()
	local regles = ForgeGestes.new(nil)

	describe("Forge en cinq gestes : les points", function()
		it("chaque choix déplace des points sans en donner", function()
			local function neutre(liste, nom)
				local codes = {}
				for _, choix in liste do
					local somme, mouvement = 0, 0
					for qualite, ecart in choix.points do
						assert(table.find(Data.qualites, qualite), nom .. " : " .. qualite)
						somme += ecart
						mouvement += math.abs(ecart)
					end
					assert(somme == 0, `{nom} {choix.id} : somme {somme}`)
					assert(mouvement > 0, `{nom} {choix.id} : ne change rien`)
					assert(#choix.code == 1 and not codes[choix.code], nom .. " : code en double")
					codes[choix.code] = true
				end
			end
			for place, liste in Data.natures do
				neutre(liste, place)
			end
			for _, rubrique in Data.rubriques do
				neutre(rubrique.choix or {}, rubrique.id)
			end
			neutre({ Data.premierFeu }, "feu")
		end)

		it(
			"la fourchette contient toujours le résultat et se resserre à chaque décision",
			function()
				local ctx = { materials = SAC }
				local decisions = {}
				local avant = regles.fourchette(decisions, ctx)
				for _, rubrique in Data.rubriques do
					local suite = regles.choisir(decisions, rubrique.id, LAME[rubrique.id], ctx)
					assert(suite, rubrique.id)
					decisions = suite
					local apres = regles.fourchette(decisions, ctx)
					for _, qualite in Data.qualites do
						assert(apres[qualite].min >= avant[qualite].min, qualite)
						assert(apres[qualite].max <= avant[qualite].max, qualite)
					end
					avant = apres
				end
				local points = regles.points(decisions)
				local somme = 0
				for _, qualite in Data.qualites do
					expect(avant[qualite].min).to.equal(points[qualite])
					expect(avant[qualite].max).to.equal(points[qualite])
					somme += points[qualite]
				end
				expect(somme).to.equal(Data.TOTAL)
			end
		)

		it(
			"au moins deux vraies décisions sur trois offrent plusieurs choix dès la première forge",
			function()
				local ctx = { materials = SAC }
				local vraies = 0
				for _, rubrique in Data.rubriques do
					if #regles.options(rubrique.id, {}, ctx) > 1 then
						vraies += 1
					end
				end
				expect(vraies).to.equal(7)
			end
		)

		it("une matière promise à une place ne sert pas deux fois", function()
			local ctx = { materials = { fer_brut = 4 } }
			local decisions = regles.choisir({}, "metal", "fer_brut", ctx)
			assert(decisions, "le fer est refusé")
			-- Reste un fer : trop peu pour le cœur (2), assez pour le manche (1).
			expect(#regles.options("coeur", decisions, ctx)).to.equal(0)
			expect(#regles.options("manche", decisions, ctx)).to.equal(1)
		end)
	end)

	describe("Forge en cinq gestes : durées", function()
		it("60 à 90 secondes pour un apprenti, bien moins pour un maître", function()
			local apprenti = ForgeGestes.mode(0)
			for decisions = 7, 9 do -- de la première forge au sac bien rempli
				local duree = ForgeGestes.duree(apprenti, decisions)
				assert(duree >= 60 and duree <= 90, `{decisions} décisions : {duree} s`)
			end
			local maitre = ForgeGestes.mode(30)
			expect(maitre.id).to.equal("maitre")
			local gestes = 0
			for _, etape in Data.etapes do
				gestes += ForgeGestes.dureeGeste(etape, maitre)
			end
			assert(gestes < 12, `gestes du maître : {gestes} s`)
		end)
	end)

	describe("Forge en cinq gestes : mémoire de l'objet", function()
		it("deux matières n'ont jamais la même empreinte", function()
			local vues = {}
			for id in MaterialData.byId do
				local empreinte = ForgeGestes.empreinte(id)
				assert(#empreinte == 5, id)
				assert(vues[empreinte] == nil, `{id} et {vues[empreinte]}`)
				vues[empreinte] = id
				assert(ForgeGestes.matiereDe(empreinte) == id, id)
			end
		end)

		it("relit exactement ce qui a été forgé", function()
			local signature = regles.signature(LAME)
			local fiche = regles.lire(signature)
			expect(fiche.matiere).to.equal("fer_brut")
			expect(fiche.gestes.frappe).to.equal("etirer")
			for qualite, valeur in regles.points(LAME) do
				expect(fiche.points[qualite]).to.equal(valeur)
			end
			for _, mauvais in { "", "1", signature .. "x", "2" .. string.sub(signature, 2), 12 } do
				expect(regles.lire(mauvais)).to.equal(nil)
			end
		end)

		it("un feu inconnu du client ne casse rien : pas de fiche, aucun effet inventé", function()
			local savant = ForgeGestes.new({
				{ id = "autre", code = "z", points = { durete = 2, eclat = -2 } },
			})
			local decisions = table.clone(LAME)
			decisions.feu = "autre"
			local signature = savant.signature(decisions)
			expect(savant.lire(signature).gestes.feu).to.equal("autre")
			expect(regles.lire(signature)).to.equal(nil)
		end)

		it(
			"l'histoire tient dans 64 octets, même avec un nom de vingt lettres accentuées",
			function()
				for _, nom in
					{
						"K",
						"ÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉÉ",
						"日本語日本語日本語日本語日本語",
					}
				do
					local data = profil()
					local resultat = regles.forger(data, LAME, demande({ artisan = nom }))
					assert(resultat.ok, tostring(resultat.raison))
					local item = resultat.item
					assert(DataSchema.isItem(item))
					local ligne = ItemHistory.decode(item.history[1])
					expect(ligne.args[2]).to.equal("val_daube")
					assert(utf8.len(ligne.args[1]), "nom coupé au milieu d'une lettre")
					local fiche = regles.fiche(item)
					assert(fiche ~= nil, nom .. " : fiche perdue")
					expect(fiche.matiere).to.equal("fer_brut")
				end
			end
		)
	end)

	describe("Forge en cinq gestes : la transaction", function()
		it("retire exactement les matières et donne une arme signée, datée, nommée", function()
			local data = profil()
			local resultat = regles.forger(data, LAME, demande())
			expect(resultat.ok).to.equal(true)
			expect(data.materials.fer_brut).to.equal(5)
			expect(data.materials.bois_cendre).to.equal(1)
			local item = data.items["lame-1"]
			expect(item.smithName).to.equal("Kaïn")
			expect(item.givenName).to.equal("Dernière Lueur")
			expect(#item.history).to.equal(2)
			local lue = ItemHistory.decode(item.history[1])
			expect(lue.day).to.equal(20448)
			assert(
				ItemStats.canEquip(1, item.itemLevel),
				"le joueur ne peut pas porter sa première arme"
			)
			expect(data.forgeXp > 0).to.equal(true)
			expect((schema.validate(data))).to.equal(true)
		end)

		it("un refus ne change rien au profil", function()
			local cas = {
				{ "matieres", LAME, demande(), { fer_brut = 2, bois_cendre = 4 } },
				{ "incomplet", { arme = "epees" }, demande(), SAC },
				{ "nom_refuse", LAME, demande({ nom = "####" }), SAC },
				{ "nom_invalide", LAME, demande({ nom = "a|b" }), SAC },
				{ "artisan", LAME, demande({ artisan = "" }), SAC },
			}
			local faux = table.clone(LAME)
			faux.frappe = "lancer"
			table.insert(cas, { "choix_inconnu", faux, demande(), SAC })
			local arc = table.clone(LAME)
			arc.arme = "arcs"
			table.insert(cas, { "choix_inconnu", arc, demande(), SAC })
			for _, ligne in cas do
				local data = profil()
				data.materials = table.clone(ligne[4])
				local resultat = regles.forger(data, ligne[2], ligne[3])
				expect(resultat.ok).to.equal(false)
				expect(resultat.raison).to.equal(ligne[1])
				expect(next(data.items)).to.equal(nil)
				expect(data.forgeXp).to.equal(0)
				for id, quantite in ligne[4] do
					expect(data.materials[id]).to.equal(quantite)
				end
			end
		end)

		it("les chances affichées sont exactement celles du tirage", function()
			local chances = regles.chances(LAME, forge, 40)
			local somme = 0
			for _, part in chances do
				somme += part
			end
			assert(math.abs(somme - 1) < 1e-9, "les chances ne font pas 100 %")
			-- Juste avant et juste après la frontière commun / rare.
			for _, cas in { { chances.commun - 1e-9, "commun" }, { chances.commun + 1e-9, "rare" } } do
				local resultat = regles.forger(
					profil(),
					LAME,
					demande({
						effective = 40,
						rng = function()
							return cas[1]
						end,
					})
				)
				expect(resultat.item.rarity).to.equal(cas[2])
			end
		end)
	end)

	describe("Forge en cinq gestes : textes et remotes", function()
		it("chaque choix, étape, qualité et nom a son texte dans les deux langues", function()
			for _, langue in { Textes.fr, Textes.en } do
				for _, rubrique in Data.rubriques do
					assert(langue["forge5_rub_" .. rubrique.id], rubrique.id)
					for _, choix in rubrique.choix or {} do
						local cle = `forge5_{rubrique.id}_{choix.id}`
						assert(langue[cle], cle)
					end
				end
				for _, arme in Data.armes do
					assert(langue["forge5_arme_" .. arme], arme)
				end
				for _, qualite in Data.qualites do
					assert(
						langue["forge5_q_" .. qualite] and langue["forge5_e_" .. qualite],
						qualite
					)
				end
				for _, etape in Data.etapes do
					for _, prefixe in { "etape", "mot", "faire" } do
						assert(langue[`forge5_{prefixe}_{etape}`], etape)
					end
				end
				for _, noms in Data.noms do
					for _, cle in noms do
						assert(langue[cle] and utf8.len(langue[cle]) <= Data.NOM_MAX, cle)
					end
				end
			end
			for cle in Textes.fr do
				assert(Textes.en[cle], cle)
			end
			for cle in Textes.en do
				assert(Textes.fr[cle], cle)
			end
		end)

		it("rien dans les données partagées ne nomme un feu à venir", function()
			expect(#regles.options("feu", {}, { materials = {} })).to.equal(1)
			for cle in Textes.fr do
				if string.find(cle, "^forge5_feu_") then
					expect(cle).to.equal("forge5_feu_eau")
				end
			end
		end)

		it("les remotes refusent les arguments démesurés", function()
			local definitions = shared("data/remotes/Forge")(Validators)
			expect(#definitions).to.equal(4)
			for _, definition in definitions do
				expect(definition.kind).to.equal("function")
				for _, valide in definition.args do
					expect((valide(string.rep("x", 500)))).to.equal(false)
				end
			end
		end)
	end)

	if game ~= nil then
		return
	end

	describe("Forge en cinq gestes : équilibre d'une épée au niveau 5", function()
		local Equilibrage = (require :: any)("../tools/forge/equilibrage")

		local function verifie(liste)
			local meilleures = {}
			for _, situation in Equilibrage.situations do
				local best
				for _, lame in liste do
					local note = lame.notes[situation]
					assert(note > 88 and note < 112, `{situation} : {note} pour {lame.cle}`)
					if best == nil or note > best.notes[situation] then
						best = lame
					end
				end
				meilleures[situation] = best
			end
			local bas, haut = math.huge, -math.huge
			for _, lame in liste do
				local moyenne = Equilibrage.moyenne(lame.notes)
				bas, haut = math.min(bas, moyenne), math.max(haut, moyenne)
			end
			assert(haut - bas < 4, `moyennes de {bas} à {haut}`)
			return meilleures
		end

		it("aucune suite de choix n'en bat une autre sur les cinq qualités à la fois", function()
			local vus, distinctes = {}, {}
			for _, lame in Equilibrage.toutes(SAC) do
				if not vus[lame.cle] then
					vus[lame.cle] = true
					table.insert(distinctes, lame)
				end
			end
			assert(#distinctes > 60, `{#distinctes} lames différentes seulement`)
			for _, a in distinctes do
				for _, b in distinctes do
					if a ~= b then
						local mieux, moins = 0, 0
						for _, qualite in Data.qualites do
							local ecart = a.points[qualite] - b.points[qualite]
							mieux += if ecart > 0 then 1 else 0
							moins += if ecart < 0 then 1 else 0
						end
						assert(mieux > 0 and moins > 0, `{a.cle} domine {b.cle}`)
					end
				end
			end
		end)

		it(
			"première forge : aucune lame n'est la meilleure partout, les écarts restent petits",
			function()
				local meilleures = verifie(Equilibrage.toutes(SAC))
				local noms = {}
				for _, lame in meilleures do
					noms[lame.cle] = true
				end
				local count = 0
				for _ in noms do
					count += 1
				end
				assert(count >= 4, `{count} lames se partagent les quatre situations`)
			end
		)

		it(
			"la meilleure lame d'une situation est sous la moyenne dans au moins une autre",
			function()
				for situation, lame in verifie(Equilibrage.toutes(SAC)) do
					local pire = math.huge
					for _, note in lame.notes do
						pire = math.min(pire, note)
					end
					assert(pire < 100, `{situation} : {lame.cle} n'a aucun défaut`)
				end
			end
		)
	end)
end
