--!nocheck
-- Vrais modèles des gestes et de l'histoire (drapeau objets3D) : chaque objet cité a son GLB, à la même place que
-- l'objet en pièces qu'il remplace ; noms uniques et neutres ; l'installateur n'oublie rien.
local Loader = (require :: any)("./support/Loader")

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local Data = Loader.load("data", "ObjetsTenusData")
	local AnimVieData = Loader.load("data", "AnimVieData")
	local EmoteData = Loader.load("data", "EmoteData")
	local ForgeAnimData = Loader.load("data", "ForgeAnimData")
	local GestureData = Loader.load("data", "GestureData")
	local GestureTimeline = Loader.load("logic", "GestureTimeline")
	local Vec = (require :: any)("../src/shared/logic/combat/Vec")
	local Lieux = (require :: any)("../src/shared/data/histoire/Lieux")
	local Drapeaux = (require :: any)("../src/server/histoire/Drapeaux")

	local CARTE = "art/export/carte/"
	local LOTS = { tenus = "objets_tenus", histoire = "objets_histoire" }
	local manifestes, modeles = {}, { tenus = {}, histoire = {} }
	for lot, dossier in LOTS do
		manifestes[lot] = serde.decode("json", fs.readFile(CARTE .. dossier .. "/manifeste.json"))
		for _, fiche in manifestes[lot].modeles do
			modeles[lot][fiche.nom] = fiche
		end
	end

	-- Restent en pièces, exprès.
	local LUMIERE, GRAIN, TOILE = "lumière", "grains de sel", "toile qui se tend"
	local HABITANT = "habitants, jamais le joueur"
	local A_MODELER = "petit, une seconde en main : pièces simples en attendant un modèle"
	local EN_PIECES = {
		mark = LUMIERE,
		palm = LUMIERE,
		marqueBras = LUMIERE,
		lueur = LUMIERE,
		lueur_mort = LUMIERE,
		eclat = LUMIERE,
		sel = GRAIN,
		cloth = TOILE,
		balai = HABITANT,
		beche = HABITANT,
		besace = HABITANT,
		linge = HABITANT,
		scie = HABITANT,
		etoffe = HABITANT,
		plateau = HABITANT,
		hampe = HABITANT,
		fiole = A_MODELER,
		fiole_melange = A_MODELER,
		pain = A_MODELER,
		rabot = A_MODELER,
		creuset = A_MODELER,
		navette = A_MODELER,
		racloir = A_MODELER,
	}

	-- Mots de tous les jours, qui ne disent rien du récit dans un nom d'outil.
	local MOTS_BANALS = { lame = true, eau = true, lanterne = true }

	-- { nom, objet } de tout ce que les gestes mettent en main.
	local function cites()
		local liste, vus = {}, {}
		local function noter(nom, objet)
			assert(objet ~= nil, "objet inconnu : " .. tostring(nom))
			if not vus[objet] then
				vus[objet] = true
				table.insert(liste, { nom = nom, objet = objet })
			end
		end
		for _, source in { AnimVieData, ForgeAnimData } do
			for _, geste in source.gestes do
				for _, nom in geste.objets do
					noter(nom, source.objets[nom])
				end
			end
		end
		for _, source in
			{
				{ GestureData.gestures, GestureData.objects },
				{ GestureData.marque.gestes, GestureData.marque.objets },
				{ EmoteData.emotes, EmoteData.objects },
			}
		do
			for _, geste in source[1] do
				if geste.object ~= nil then
					noter(geste.object, source[2][geste.object])
				end
			end
		end
		return liste
	end

	local function vec(t)
		return vector.create(t[1], t[2], t[3])
	end

	-- Corps immobile, mains devant soi.
	local function membre(x, y, z)
		return { pos = vector.create(x, y, z), rot = Vec.euler(0, 0, 0) }
	end
	local CORPS = {
		RightHand = membre(1, 0, -1.2),
		LeftHand = membre(-1, 0, -1.2),
		Head = membre(0, 1.6, 0),
		LeftLowerArm = membre(-1, -0.5, -0.8),
		UpperTorso = membre(0, 0, 0),
	}

	-- Boîte englobante de blocs { pos, rot, size }.
	local function englobe(blocs)
		local bas = vector.create(math.huge, math.huge, math.huge)
		local haut = -bas
		for _, b in blocs do
			for i = 0, 7 do
				local coin = vector.create(
					(if i % 2 == 0 then -0.5 else 0.5) * b.size.x,
					(if i // 2 % 2 == 0 then -0.5 else 0.5) * b.size.y,
					(if i // 4 == 0 then -0.5 else 0.5) * b.size.z
				)
				local p = b.pos + Vec.apply(b.rot, coin)
				bas, haut = vector.min(bas, p), vector.max(haut, p)
			end
		end
		return bas, haut
	end

	-- Mêmes calculs que HeldObjects.placerVrai.
	local function mailles(objet, tenu, t)
		local vrai = table.clone(objet)
		vrai.parts = tenu.elements
		local blocs = {}
		for index, p in GestureTimeline.place(vrai, CORPS, t) do
			local element = tenu.elements[index]
			for nom, piece in modeles.tenus[element.modele].pieces do
				local facteur = if element.seulement == nil or element.seulement == nom
					then p.size
					else vector.one
				table.insert(blocs, {
					pos = p.pos + Vec.apply(p.rot, vec(piece.centre) * facteur),
					rot = p.rot,
					size = vec(piece.taille) * facteur,
				})
			end
		end
		return blocs
	end

	describe("Vrais objets des gestes et de l'histoire", function()
		it("donne un GLB livré à chaque objet cité par un geste", function()
			local sans = {}
			for _, cite in cites() do
				local cle = cite.objet.modele
				if cle == nil then
					if EN_PIECES[cite.nom] == nil then
						table.insert(sans, cite.nom)
					end
					continue
				end
				local tenu = Data.tenus[cle]
				assert(tenu ~= nil, "clé inconnue : " .. cle)
				for _, element in tenu.elements do
					local fiche = modeles.tenus[element.modele]
					assert(fiche ~= nil, "absent du manifeste : " .. element.modele)
					assert(
						fs.isFile(CARTE .. LOTS.tenus .. "/" .. fiche.fichier),
						"GLB absent : " .. fiche.fichier
					)
				end
			end
			expect(table.concat(sans, " ")).to.equal("")
		end)

		it("pose chaque modèle là où était l'objet en pièces, fermé comme ouvert", function()
			local fautes = {}
			local liste = cites()
			table.insert(liste, { nom = "mug", objet = EmoteData.objects.mug, cle = "chope" })
			for _, cite in liste do
				local objet = cite.objet
				local cle = cite.cle or objet.modele
				if cle == nil then
					continue
				end
				local dernier = objet.stations[#objet.stations].t
				local instants = { math.max(objet.appear, objet.open[1]) }
				if objet.open[2] < 9 then
					table.insert(instants, math.max(objet.open[2], dernier) + 0.05)
				else
					instants = { math.max(objet.appear, dernier) + 0.01 }
				end
				for _, t in instants do
					local a0, a1 = englobe(GestureTimeline.place(objet, CORPS, t))
					local b0, b1 = englobe(mailles(objet, Data.tenus[cle], t))
					local ecart = vector.magnitude((a0 + a1 - b0 - b1) * 0.5)
					local grand = vector.magnitude(a1 - a0)
					local rapport = vector.magnitude(b1 - b0) / grand
					if ecart > math.max(0.3, grand * 0.22) or rapport < 0.6 or rapport > 1.6 then
						table.insert(
							fautes,
							string.format(
								"%s à %.2f s : écart %.2f, taille x%.2f",
								cite.nom,
								t,
								ecart,
								rapport
							)
						)
					end
				end
			end
			expect(table.concat(fautes, "\n")).to.equal("")
		end)

		it("ne garde et ne chauffe que des pièces qui existent", function()
			for _, cite in cites() do
				local tenu = if cite.objet.modele ~= nil then Data.tenus[cite.objet.modele] else nil
				if tenu == nil then
					continue
				end
				local parts = cite.objet.parts
				for _, index in tenu.garde or {} do
					expect(parts[index].screen == true or parts[index].on == "UT").to.equal(true)
				end
				if tenu.chaud ~= nil then
					local source = parts[tenu.chaud]
					expect(source.metal == true or source.openColor == "ironHot").to.equal(true)
					local chaude = false
					for _, element in tenu.elements do
						chaude = chaude or modeles.tenus[element.modele].pieces.Chaud ~= nil
					end
					expect(chaude).to.equal(true)
				end
				for _, element in tenu.elements do
					if element.seulement ~= nil then
						expect(modeles.tenus[element.modele].pieces[element.seulement] ~= nil).to.equal(
							true
						)
					end
				end
			end
		end)

		it("n'a que des noms uniques, neutres, et tous connus de l'installateur", function()
			local vus = {}
			local code = fs.readFile("tools/studio/installer_objets3d.luau")
			for lot in LOTS do
				for _, fiche in manifestes[lot].modeles do
					assert(vus[fiche.nom] == nil, "nom en double : " .. fiche.nom)
					vus[fiche.nom] = true
					expect(fiche.fichier).to.equal(fiche.nom .. ".glb")
					assert(
						string.find(code, "%f[%w_]" .. fiche.nom .. "%f[^%w_]") ~= nil,
						"oublié par l'installateur : " .. fiche.nom
					)
					-- Les choix du récit ne doivent pas se lire dans le nom d'un fichier.
					for mot in string.gmatch(fiche.nom, "[^_]+") do
						assert(
							Drapeaux[mot] == nil or MOTS_BANALS[mot],
							"nom qui en dit trop : " .. fiche.nom
						)
					end
				end
			end
		end)

		it("pose les objets de l'histoire à des points connus", function()
			for id, decor in Data.histoire do
				assert(Lieux.points[id] ~= nil, "point inconnu : " .. id)
				expect(#decor.objets > 0).to.equal(true)
				for _, pose in decor.objets do
					assert(
						modeles.histoire[pose.modele] ~= nil,
						"modèle inconnu : " .. pose.modele
					)
					-- L'objet reste à portée de l'invite.
					local loin = math.sqrt(pose.at[1] ^ 2 + pose.at[2] ^ 2)
					expect(loin < (Lieux.points[id].radius or Lieux.reach) - 4).to.equal(true)
				end
			end
			for _, nom in Data.ouverture.chute do
				expect(modeles.histoire[nom] ~= nil).to.equal(true)
			end
			expect(modeles.histoire[Data.ouverture.main] ~= nil).to.equal(true)
		end)
	end)
end
