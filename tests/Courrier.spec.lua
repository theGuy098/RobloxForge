--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Courrier = Loader.load("logic", "Courrier")
local Guildes = Loader.load("logic", "GuildeJoueurs")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local Textes = Loader.load("data", "textes/Courrier")

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1800000000

local function line(n)
	return {
		genre = "vente",
		lieu = "halles",
		ville = "val_daube",
		objet = "material:fer_brut",
		q = n,
		ecus = n,
	}
end

return function()
	describe("courrier : le journal", function()
		it(
			"rien à dire : aucune ligne, rien à lire, rien à récupérer, profil intact",
			function()
				local data = schema.default(0)
				expect(Courrier.nonLus(data)).to.equal(0)
				expect(#Courrier.attente(data)).to.equal(0)
				expect(Courrier.relever(data, "etal:val_daube", nil)).to.equal(0)
				expect(data.courrier).to.equal(nil)
				expect(data.ecus).to.equal(schema.default(0).ecus)
			end
		)

		it("journal plein : 30 lignes, les plus anciennes partent", function()
			local data, doc = schema.default(0), {}
			for i = 1, 45 do
				Courrier.noter(doc, "1", line(i), NOW + i)
			end
			expect(#doc.courrier["1"].lignes).to.equal(30)
			expect(Courrier.relever(data, "etal:val_daube", doc.courrier["1"])).to.equal(30)
			for i = 46, 50 do
				Courrier.ajouter(data, line(i))
			end
			expect(#data.courrier.lignes).to.equal(30)
			expect(data.courrier.lignes[30].q).to.equal(50)
			expect(Courrier.nonLus(data)).to.equal(30)
			expect(schema.validate(data)).to.equal(true)
			local repaired = DataHealth.repair(data, PlayerDefaults)
			expect(#repaired.courrier.lignes).to.equal(30)
		end)

		it("double lecture : rien de relevé ni de marqué deux fois", function()
			local data, doc = schema.default(0), {}
			Courrier.noter(doc, "1", line(1), NOW)
			expect(Courrier.relever(data, "s", doc.courrier["1"])).to.equal(1)
			expect(Courrier.relever(data, "s", doc.courrier["1"])).to.equal(0)
			expect(#data.courrier.lignes).to.equal(1)
			Courrier.marquerLu(data, 1)
			Courrier.marquerLu(data, 1)
			expect(Courrier.nonLus(data)).to.equal(0)
			Courrier.marquerLu(data, 0)
			expect(data.courrier.lu).to.equal(1)
			Courrier.marquerLu(data, 999)
			expect(data.courrier.lu).to.equal(1)
		end)

		it("un journal partagé effacé puis recréé est quand même lu", function()
			local data, doc = schema.default(0), {}
			Courrier.noter(doc, "1", line(1), NOW)
			Courrier.relever(data, "s", doc.courrier["1"])
			Courrier.noter(doc, "2", line(2), NOW + Courrier.AGE + 1)
			expect(doc.courrier["1"]).to.equal(nil)
			Courrier.noter(doc, "1", line(3), NOW + Courrier.AGE + 2)
			expect(Courrier.relever(data, "s", doc.courrier["1"])).to.equal(1)
		end)

		it("une erreur du journal ne touche pas à l'écriture", function()
			local transform = Courrier.envelopper(function()
				return { solde = 5 }
			end, function()
				error("cassé")
			end, function()
				return NOW
			end)
			expect(transform(nil).solde).to.equal(5)
		end)

		it(
			"commande remplie : notée pour l'auteur, pas pour un contrat annulé ou échu",
			function()
				local want = { kind = "material", id = "lingot_fer" }
				local before = {
					contracts = {
						a = { owner = "1", want = want, remaining = 20, expiresAt = NOW + 10 },
						b = { owner = "1", want = want, remaining = 5, expiresAt = NOW - 10 },
						c = { owner = "2", want = want, remaining = 5, expiresAt = NOW + 10 },
					},
				}
				local notes =
					Courrier.commandesRemplies(before, { contracts = {} }, "2", "val_daube", NOW)
				expect(#notes).to.equal(1)
				expect(notes[1].pour).to.equal("1")
				expect(notes[1].ligne.q).to.equal(20)
			end
		)

		it("Halles : la vente ou la commande de l'autre, jamais son propre geste", function()
			local fill = {
				sellerId = "1",
				buyerId = "2",
				itemKey = "material:fer_brut",
				quantity = 3,
				unitPrice = 10,
				tax = 3,
			}
			local notes = Courrier.ventesHalles({ fill }, "2", "val_daube", nil, NOW)
			expect(#notes).to.equal(1)
			expect(notes[1].pour).to.equal("1")
			expect(notes[1].ligne.ecus).to.equal(27)
			notes = Courrier.ventesHalles({ fill }, "1", "val_daube", nil, NOW)
			expect(notes[1].pour).to.equal("2")
			expect(notes[1].ligne.genre).to.equal("commande")
		end)

		it("guilde : un dépôt est noté, le document le garde", function()
			local doc = { members = {}, courrier = nil }
			local op = { itemKey = "material:fer_brut", quantity = 4 }
			Courrier.noter(doc, Courrier.GUILDE, Courrier.depotGuilde(op, "2", "Ana"), NOW)
			local written = Guildes.encode(Guildes.decode({ members = {}, name = "x" }), doc)
			expect(written.courrier.guilde.lignes[1].qui).to.equal("Ana")
		end)

		it("ce qui attend est lu dans les dépôts, sans rien déplacer", function()
			local data = schema.default(0)
			data.market = { val_daube = { ecus = 40, goods = {}, details = {} } }
			data.boutiques =
				{ depot = { aureval = { ecus = 0, goods = { ["material:fer_brut"] = 3 } } } }
			data.contratsJoueurs = { depot = { aureval = { ecus = 0, goods = {} } } }
			local before = data.ecus
			local waiting = Courrier.attente(data)
			expect(#waiting).to.equal(2)
			expect(waiting[1].lieu).to.equal("etal")
			expect(waiting[1].objets).to.equal(3)
			expect(waiting[2].ecus).to.equal(40)
			expect(data.ecus).to.equal(before)
			expect(data.market.val_daube.ecus).to.equal(40)
		end)

		it("textes : mêmes clés dans les deux langues", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for key in Textes.en do
				expect(Textes.fr[key]).to.be.ok()
			end
		end)
	end)

	if game ~= nil then
		return
	end

	describe("courrier : avec les vrais services", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local CoffresData = Loader.load("data", "CoffresData")
		local BoutiquesData = Loader.load("data", "BoutiquesData")
		local ServicesVilleData = Loader.load("data", "ServicesVilleData")
		local ServerConfig = Loader.load("data", "ServerConfig")

		local function copy(value)
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for k, v in value do
				result[k] = copy(v)
			end
			return result
		end

		local function magasin()
			local values = {}
			local store = {
				UpdateAsync = function(_, key, transform)
					values[key] = copy(transform(copy(values[key])))
					return copy(values[key])
				end,
				GetAsync = function(_, key)
					return copy(values[key])
				end,
			}
			return {
				values = values,
				service = {
					GetDataStore = function()
						return store
					end,
				},
			}
		end

		local function serveur(shared, courrier, name)
			local monde = Faux.monde({
				services = {
					DataStoreService = shared.service,
					TextService = {
						FilterStringAsync = function(_, text)
							return {
								GetNonChatStringForBroadcastAsync = function()
									return text
								end,
							}
						end,
					},
					RunService = {
						Heartbeat = { Connect = function() end, Fire = function() end },
						IsStudio = function()
							return false
						end,
					},
				},
				doubles = {
					ClassService = { pushInitial = function() end },
					ServicesVilleService = { poser = function() end },
				},
			})
			local features = ServerConfig.features
			local before = { features.courrier, features.contratsJoueurs, features.boutiquesLouees }
			features.courrier, features.contratsJoueurs, features.boutiquesLouees =
				courrier, true, true
			local profile = ServerConfig.profile
			ServerConfig.profile = "complet"
			if courrier then
				monde.service("CourrierService").start()
			end
			monde.service(name).start()
			features.courrier, features.contratsJoueurs, features.boutiquesLouees =
				table.unpack(before, 1, 3)
			ServerConfig.profile = profile
			return monde
		end

		local function profil(ecus, iron)
			local data = schema.default(0)
			data.ecus = ecus
			data.materials.lingot_fer = iron
			return data
		end

		-- Auteur parti, commande livrée sur un autre serveur, puis l'auteur revient.
		local function commande(courrier)
			local shared = magasin()
			local town = CoffresData.towns[1]
			local function at(monde, id, data)
				local player = monde.joueur(id, data, town.x, 0, town.z)
				monde.avance(1)
				return player
			end
			local a = serveur(shared, courrier, "ContratJoueurService")
			local author = profil(1000, 0)
			local p1 = at(a, 1, author)
			a.appelle(p1, "ContratPoster", town.id, "material", "lingot_fer", 20, 5, 1, "", 0)
			a.quitte(p1)
			local b = serveur(shared, courrier, "ContratJoueurService")
			local worker = profil(0, 30)
			local p2 = at(b, 2, worker)
			local id = b.appelle(p2, "ContratsJoueursEtat").contracts[1].id
			expect(b.appelle(p2, "ContratRemplir", town.id, id, 20, "").ok).to.equal(true)
			local c = serveur(shared, courrier, "ContratJoueurService")
			local p3 = c.joueur(1, author, town.x, 0, town.z)
			c.avance(15)
			return shared, c, p3, author, worker
		end

		it(
			"commande remplie pendant l'absence : un avis, une ligne, le dépôt à retirer",
			function()
				local _, c, p3, author, worker = commande(true)
				local notice = c.dernier(p3, "CourrierAvis")
				expect(notice.nonLus).to.equal(1)
				expect(notice.attente).to.equal(1)
				local ecus, owed = author.ecus, copy(author.contratsJoueurs.depot)
				local first = c.appelle(p3, "CourrierEtat")
				expect(#first.lignes).to.equal(1)
				expect(first.lignes[1].genre).to.equal("commande")
				expect(first.lignes[1].q).to.equal(20)
				expect(first.attente[1].lieu).to.equal("contrat")
				expect(first.attente[1].objets).to.equal(20)
				c.appelle(p3, "CourrierLu", first.lignes[1].n)
				c.avance(30)
				local second = c.appelle(p3, "CourrierEtat")
				expect(#second.lignes).to.equal(1)
				expect(second.lu).to.equal(second.lignes[1].n)
				-- Lire ne verse rien.
				expect(author.ecus).to.equal(ecus)
				expect(
					author.contratsJoueurs.depot[CoffresData.towns[1].id].goods["material:lingot_fer"]
				).to.equal(owed[CoffresData.towns[1].id].goods["material:lingot_fer"])
				expect(schema.validate(author)).to.equal(true)
				expect(worker.courrier).to.equal(nil)
			end
		)

		it(
			"drapeau éteint : aucun journal, aucun champ, aucun message, mêmes montants",
			function()
				local shared, c, p3, author, worker = commande(false)
				for _, doc in shared.values do
					expect(doc.courrier).to.equal(nil)
				end
				expect(author.courrier).to.equal(nil)
				expect(c.dernier(p3, "CourrierAvis")).to.equal(nil)
				expect(worker.ecus).to.equal(88)
				local off = serveur(magasin(), false, "CourrierService")
				local player = off.joueur(1, profil(0, 0), 0, 0, 0)
				off.avance(15)
				expect(off.dernier(player, "CourrierAvis")).to.equal(nil)
				expect(pcall(off.appelle, player, "CourrierEtat")).to.equal(false)
			end
		)

		it(
			"vente à l'étal hors ligne : notée avec le gain net, payée par le service d'étal seul",
			function()
				local shared = magasin()
				local town = "val_daube"
				local at = ServicesVilleData.villes[town].coffre
				local function enter(monde, id, data)
					local player =
						monde.joueur(id, data, at[1] + BoutiquesData.offsetX, at[2], at[3])
					monde.avance(1)
					return player
				end
				local a = serveur(shared, true, "BoutiqueLoueeService")
				local seller = profil(10000, 10)
				local p1 = enter(a, 1, seller)
				expect(a.appelle(p1, "BoutiqueLouer", "e4", "Chez Nils").ok).to.equal(true)
				expect(a.appelle(p1, "BoutiqueDeposer", "e4", "material:lingot_fer", 10, 100).ok).to.equal(
					true
				)
				a.quitte(p1)
				local away = seller.ecus

				local b = serveur(shared, true, "BoutiqueLoueeService")
				local buyer = profil(10000, 0)
				local p2 = enter(b, 2, buyer)
				local listing = b.appelle(p2, "BoutiqueEtat").vue.stalls[4].listings[1]
				expect(b.appelle(p2, "BoutiqueAcheter", "e4", listing.id, 4, 100).ok).to.equal(true)
				expect(seller.ecus).to.equal(away)
				expect(buyer.courrier).to.equal(nil)

				local c = serveur(shared, true, "BoutiqueLoueeService")
				local p3 = c.joueur(1, seller, 0, 0, 0)
				c.avance(15)
				local state = c.appelle(p3, "CourrierEtat")
				expect(#state.lignes).to.equal(1)
				local sale = state.lignes[1]
				expect(sale.genre).to.equal("vente")
				expect(sale.q).to.equal(4)
				-- Le service d'étal a versé exactement ce que la ligne annonce, une fois.
				expect(seller.ecus - away).to.equal(sale.ecus)
				expect(c.dernier(p3, "CourrierAvis").nonLus).to.equal(1)
			end
		)
	end)
end
