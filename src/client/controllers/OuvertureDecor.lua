--!strict
-- Le décor de l'ouverture, chez le joueur seulement : foule, Nils et le forgeron, lanternes, éclats, géant de pierre,
-- gris du temps arrêté et lumières de la vallée. Tout tient dans un dossier, détruit d'un coup à la fin.
-- Aucune pièce ne touche ni ne blesse personne. Effets nommés : data/OuvertureData.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ObjetsTenusData = require(Shared.data.ObjetsTenusData)
local Data = require(Shared.data.OuvertureData)
local HeldObjects = require(script.Parent.Parent.ui.HeldObjects)
local ServerConfig = require(Shared.data.ServerConfig)

-- Drapeau `gestesVie` : le corps attend l'éclat puis ferme la main. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

-- Un objet déplacé d'un bloc : chaque pièce garde son écart à l'origine.
type Bloc = {
	model: Model,
	pieces: { { part: BasePart, ecart: CFrame } },
	at: CFrame,
	but: Vector3?,
	vitesse: number,
}
type Travail = { age: number, duree: number, libre: boolean, pas: (part: number) -> () }

export type Options = {
	-- Lieux envoyés par le serveur : { x, y, z, lacet }.
	lieux: { [string]: any },
	points: { Vector3 },
	palier: string,
	vueOr: ViewportFrame?,
}

export type Decor = {
	effet: (repere: any) -> (),
	image: (dt: number) -> (),
	detruire: () -> (),
}

local COULEURS = {
	habits = {
		Color3.fromRGB(150, 70, 60),
		Color3.fromRGB(70, 100, 130),
		Color3.fromRGB(110, 120, 70),
		Color3.fromRGB(140, 110, 80),
		Color3.fromRGB(120, 80, 120),
	},
	peau = Color3.fromRGB(214, 170, 135),
	nils = Color3.fromRGB(215, 140, 60),
	forgeron = Color3.fromRGB(80, 62, 52),
	bois = Color3.fromRGB(120, 85, 55),
	ombre = Color3.fromRGB(10, 10, 14),
	poussiere = Color3.fromRGB(170, 155, 130),
}
local FIGURANTS_COPIES = 4
-- Habitants que la scène joue elle-même : les vrais sont cachés chez ce joueur, le temps de la scène.
local DOUBLURES = { val_daube_forgeron = true, val_daube_nils = true }
local CENT = 100
local VRAI = "Vrai"

local OuvertureDecor = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function OuvertureDecor.nouveau(options: Options): Decor
	local decor = {} :: any
	local hasard = Random.new(Data.pointsOr.graine)
	local palier = options.palier
	local dossier = Instance.new("Folder")
	dossier.Name = "OuvertureDecor"
	dossier.Parent = Workspace
	local travaux: { Travail } = {}
	local figures: { Bloc } = {}
	local foule: { Bloc } = {}
	local lanternes: { Bloc } = {}
	local eclats: { { bloc: Bloc, marque: BasePart, age: number, de: Vector3, vers: Vector3 } } = {}
	local nils: Bloc? = nil
	local maitre: Bloc? = nil
	local etal: Bloc? = nil
	local geant: Bloc? = nil
	local maLanterne: Bloc? = nil
	local guide: BasePart? = nil
	local eclatVenu: BasePart? = nil
	local gris: ColorCorrectionEffect? = nil
	local caches: { BasePart } = {}
	local etiquettes: { BillboardGui } = {}

	local function cacherDoublures()
		local habitants = Workspace:FindFirstChild("Npcs")
		if habitants == nil then
			return
		end
		for id in DOUBLURES do
			local vrai = habitants:FindFirstChild(id)
			if vrai == nil then
				continue
			end
			for _, part in vrai:GetDescendants() do
				if part:IsA("BasePart") and part.LocalTransparencyModifier ~= 1 then
					part.LocalTransparencyModifier = 1
					table.insert(caches, part)
				elseif part:IsA("BillboardGui") and part.Enabled then
					part.Enabled = false
					table.insert(etiquettes, part)
				end
			end
		end
	end
	local fige, pluie, reste = false, false, 0
	local reposGeant = CFrame.new()
	local arretGeant = CFrame.new()

	local function lieu(id: string): Vector3
		local at = options.lieux[id]
		return Vector3.new(at[1], at[2], at[3])
	end

	local function joueur(): CFrame
		local character = Players.LocalPlayer.Character
		local root = if character ~= nil
			then character:FindFirstChild("HumanoidRootPart") :: any
			else nil
		return if root ~= nil then root.CFrame else CFrame.new(lieu("place") + Vector3.new(0, 3, 0))
	end

	local function main(): Vector3
		local character = Players.LocalPlayer.Character
		local hand = if character ~= nil
			then (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: any
			else nil
		return if hand ~= nil then hand.Position else joueur().Position
	end

	local function piece(
		parent: Instance,
		taille: Vector3,
		cf: CFrame,
		couleur: Color3,
		matiere: Enum.Material?
	): Part
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.CastShadow = false
		part.Size = taille
		part.CFrame = cf
		part.Color = couleur
		part.Material = matiere or Enum.Material.SmoothPlastic
		part.Parent = parent
		return part
	end

	local function bloc(model: Model, at: CFrame): Bloc
		local pieces = {}
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery =
					true, false, false, false
				table.insert(pieces, { part = part, ecart = at:ToObjectSpace(part.CFrame) })
			end
		end
		model.Parent = dossier
		return { model = model, pieces = pieces, at = at, but = nil, vitesse = 0 }
	end

	local function poser(objet: Bloc, at: CFrame)
		objet.at = at
		for _, item in objet.pieces do
			item.part.CFrame = at * item.ecart
		end
	end

	local function travail(duree: number?, pas: (part: number) -> (), libre: boolean?)
		table.insert(
			travaux,
			{ age = 0, duree = math.max(duree or 0.01, 0.01), libre = libre == true, pas = pas }
		)
	end

	-- Figurants : copiés des habitants déjà chargés, sinon trois blocs.
	local function figure(position: Vector3, couleur: Color3, taille: number): Bloc
		local model = Instance.new("Model")
		local at = CFrame.new(position)
		local function ajouter(t: Vector3, haut: number, teinte: Color3)
			piece(model, t * taille, at * CFrame.new(0, haut * taille, 0), teinte)
		end
		ajouter(Vector3.new(1.6, 2, 1), 1, couleur:Lerp(Color3.new(0, 0, 0), 0.35))
		ajouter(Vector3.new(2, 2, 1.1), 3, couleur)
		ajouter(Vector3.new(1.2, 1.2, 1.2), 4.6, COULEURS.peau)
		local result = bloc(model, at)
		table.insert(figures, result)
		return result
	end

	local function copies(): { Model }
		local list: { Model } = {}
		local dossierPnj = Workspace:FindFirstChild("Npcs")
		if dossierPnj ~= nil then
			for _, child in dossierPnj:GetChildren() do
				if
					child:IsA("Model")
					and not DOUBLURES[child.Name]
					and #list < FIGURANTS_COPIES
				then
					table.insert(list, child)
				end
			end
		end
		return list
	end

	local function creerFoule()
		if #foule > 0 then
			return
		end
		local total = Data.foule.parPalier[palier] or Data.foule.parPalier.bas
		local modeles = copies()
		for index, groupe in Data.foule.groupes do
			for _ = 1, math.max(1, math.floor(total * groupe[4])) do
				local angle, loin =
					hasard:NextNumber(0, 2 * math.pi), hasard:NextNumber(2, Data.foule.rayon)
				local position = lieu(groupe[1])
					+ Vector3.new(
						groupe[2] + math.cos(angle) * loin,
						0,
						groupe[3] + math.sin(angle) * loin
					)
				local modele: Model? = modeles[(#foule % math.max(#modeles, 1)) + 1]
				local copie: any = if modele ~= nil then modele:Clone() else nil
				if copie ~= nil then
					local pivot = copie:GetPivot()
					local result = bloc(copie, pivot)
					poser(result, CFrame.new(position + Vector3.new(0, 3, 0)) * pivot.Rotation)
					table.insert(figures, result)
					table.insert(foule, result)
				else
					local couleur = COULEURS.habits[(index + #foule) % #COULEURS.habits + 1]
					table.insert(foule, figure(position, couleur, 1))
				end
			end
		end
	end

	local function personnages()
		cacherDoublures()
		if nils == nil then
			nils = figure(lieu("maitre") + Vector3.new(5, 0, 2), COULEURS.nils, 0.75)
		end
		if maitre == nil then
			maitre = figure(lieu("maitre"), COULEURS.forgeron, 1.2)
		end
	end

	local function tourner(objet: Bloc, vers: Vector3)
		local from = objet.at.Position
		local plat = Vector3.new(vers.X, from.Y, vers.Z)
		if (plat - from).Magnitude > 0.1 then
			poser(objet, CFrame.lookAt(from, plat))
		end
	end

	local function aller(objet: Bloc, vers: Vector3, vitesse: number)
		objet.but, objet.vitesse = Vector3.new(vers.X, objet.at.Position.Y, vers.Z), vitesse
	end

	local function lanterne(position: Vector3): Bloc
		local model = Instance.new("Model")
		local flamme = rgb(Data.lanternes.couleur)
		local corps =
			piece(model, Vector3.new(0.8, 1, 0.8), CFrame.new(position), flamme, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = flamme, 10, 1
		light.Parent = corps
		local result = bloc(model, CFrame.new(position))
		table.insert(lanternes, result)
		return result
	end

	local function monter(objet: Bloc)
		local depart = objet.at.Position
		local derive = Vector3.new(hasard:NextNumber(-6, 6), 0, hasard:NextNumber(-6, 6))
		local vie = Data.lanternes.vie
		travail(vie, function(part)
			poser(
				objet,
				CFrame.new(
					depart + derive * part + Vector3.new(0, Data.lanternes.montee * vie * part, 0)
				)
			)
		end)
	end

	local function lacher(nombre: number, rayon: number)
		for _ = 1, nombre do
			local autour = Vector3.new(
				hasard:NextNumber(-rayon, rayon),
				hasard:NextNumber(3, 9),
				hasard:NextNumber(-rayon, rayon)
			)
			monter(lanterne(lieu("place") + autour))
		end
	end

	local function bouffee(position: Vector3, couleur: Color3, nombre: number, vie: number)
		local porteur =
			piece(dossier, Vector3.new(8, 1, 8), CFrame.new(position), couleur, nil) :: Part
		porteur.Transparency = 1
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(couleur)
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(vie * 0.6, vie)
		emitter.Speed = NumberRange.new(3, 12)
		emitter.SpreadAngle = Vector2.new(70, 70)
		emitter.Parent = porteur
		emitter:Emit(nombre)
	end

	-- Vrai modèle posé en ce point (drapeau objets3D), ou nil.
	local function vraiModele(nom: string, position: Vector3): Model?
		local model = HeldObjects.modele(ObjetsTenusData.dossiers.histoire, nom)
		if model ~= nil then
			model:PivotTo(CFrame.new(position))
		end
		return model
	end

	local function eclat(vers: Vector3)
		local de = vers + Vector3.new(0, Data.eclats.hauteur, -Data.eclats.hauteur / 4)
		-- Chacun son tour, sans `hasard` : le tirage du reste de la scène ne change pas.
		local chute = ObjetsTenusData.ouverture.chute
		local model = vraiModele(chute[#eclats % #chute + 1], de)
		if model == nil then
			local simple = Instance.new("Model")
			piece(
				simple,
				Vector3.new(1.2, 3.5, 1.2),
				CFrame.new(de),
				rgb(Data.eclats.couleur),
				Enum.Material.Neon
			)
			model = simple
		end
		local marque = piece(
			dossier,
			Vector3.new(Data.eclats.touche, 0.2, Data.eclats.touche),
			CFrame.new(vers + Vector3.new(0, 0.2, 0)),
			rgb(Data.eclats.couleur),
			Enum.Material.Neon
		)
		marque.Transparency = 0.6
		table.insert(eclats, {
			bloc = bloc(model :: Model, CFrame.new(de)),
			marque = marque :: BasePart,
			age = 0,
			de = de,
			vers = vers,
		})
	end

	local function finEclats()
		pluie = false
		for _, item in eclats do
			item.bloc.model:Destroy()
			item.marque:Destroy()
		end
		table.clear(eclats)
	end

	-- Le géant : la copie du colosse de la vallée, ou des blocs s'il n'est pas chargé.
	local function creerGeant(): Bloc
		if geant ~= nil then
			return geant
		end
		local carte = Workspace:FindFirstChild("Carte")
		local region = if carte ~= nil then carte:FindFirstChild("ValDAube") else nil
		local source = if region ~= nil then region:FindFirstChild("Colosse", true) else nil
		local model: Model
		local at = CFrame.new(lieu("colline"))
		if source ~= nil and source:IsA("Model") then
			at = source:GetPivot()
			model = source:Clone()
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and table.find(Data.colosse.sansPieces, part.Name) then
					part:Destroy()
				end
			end
			-- Tant qu'il n'est pas tombé, il n'est pas sur la colline.
			for _, part in source:GetDescendants() do
				if part:IsA("BasePart") and not table.find(Data.colosse.sansPieces, part.Name) then
					part.LocalTransparencyModifier = 1
					table.insert(caches, part)
				end
			end
		else
			model = Instance.new("Model")
			for _, b in Data.colosse.secours do
				piece(
					model,
					Vector3.new(b[4], b[5], b[6]),
					at * CFrame.new(b[1], b[2], b[3]),
					rgb(Data.colosse.pierre),
					Enum.Material.Slate
				)
			end
		end
		reposGeant = at
		local result = bloc(model, at)
		geant = result
		return result
	end

	local function voirGeant(visible: boolean)
		if geant ~= nil then
			(geant :: Bloc).model.Parent = if visible then dossier else nil
		end
	end

	local function glisser(objet: Bloc, de: CFrame, vers: CFrame, duree: number?)
		travail(duree, function(part)
			poser(objet, de:Lerp(vers, part))
		end)
	end

	local effets: { [string]: (repere: any) -> () } = {}

	effets.fete = function()
		creerGeant()
		voirGeant(false)
		creerFoule()
		personnages()
	end
	effets.guide_forge = function()
		local part = piece(
			dossier,
			Vector3.new(0.6, 24, 0.6),
			CFrame.new(lieu("maitre") + Vector3.new(0, 16, 0)),
			rgb(Data.lanternes.couleur),
			Enum.Material.Neon
		)
		part.Transparency = 0.55
		guide = part
	end
	effets.maitre_tend = function()
		if guide ~= nil then
			(guide :: BasePart):Destroy()
			guide = nil
		end
		personnages()
		local m = maitre :: Bloc
		tourner(m, joueur().Position)
		maLanterne = lanterne(m.at.Position + m.at.LookVector * 2 + Vector3.new(0, 3.5, 0))
	end
	effets.lanterne_main = function()
		maLanterne = maLanterne or lanterne(main())
	end
	effets.ruban_nu = function() end
	effets.ruban_noue = function()
		local objet = maLanterne or lanterne(main())
		maLanterne = objet
		local ruban = piece(
			objet.model,
			Vector3.new(0.2, 1, 0.1),
			objet.at * CFrame.new(0.5, -0.7, 0),
			COULEURS.habits[1],
			nil
		)
		table.insert(
			objet.pieces,
			{ part = ruban :: BasePart, ecart = objet.at:ToObjectSpace(ruban.CFrame) }
		)
	end
	effets.foule_lanternes = function()
		creerFoule()
		for index, habitant in foule do
			if index % 2 == 0 then
				lanterne(habitant.at.Position + Vector3.new(0, 3, 0))
			end
		end
	end
	effets.lanterne_monte = function()
		if maLanterne ~= nil then
			monter(maLanterne :: Bloc)
			maLanterne = nil
		end
		for _, objet in table.clone(lanternes) do
			monter(objet)
		end
	end
	effets.cent_lanternes = function()
		lacher(Data.lanternes.modeles[palier] or Data.lanternes.modeles.bas, 45)
		bouffee(
			lieu("place") + Vector3.new(0, 25, 0),
			rgb(Data.lanternes.couleur),
			math.min(CENT, Data.lanternes.particules[palier] or CENT),
			Data.lanternes.vie
		)
	end
	effets.nils_tourne = function()
		personnages()
		poser(nils :: Bloc, CFrame.new(joueur().Position + Vector3.new(4, -3, -2)))
		tourner(nils :: Bloc, joueur().Position)
	end
	-- La cloche s'entend (repère sonore voisin) ; rien à bouger.
	effets.cloche = function() end
	effets.silence = function()
		for _, habitant in figures do
			habitant.but = nil
		end
	end
	effets.lanternes_mortes = function()
		for _, objet in lanternes do
			for _, item in objet.pieces do
				item.part.Material = Enum.Material.SmoothPlastic
				item.part.Color = COULEURS.ombre
				local light = item.part:FindFirstChildOfClass("PointLight")
				if light ~= nil then
					light.Enabled = false
				end
			end
		end
		table.clear(travaux)
		for _, objet in lanternes do
			glisser(objet, objet.at, objet.at - Vector3.new(0, 30, 0), 4)
		end
	end
	effets.panique = function()
		creerFoule()
		for index, habitant in foule do
			local abri = Data.foule.fuite[index % #Data.foule.fuite + 1]
			aller(
				habitant,
				Vector3.new(abri[1], 0, abri[2])
					+ Vector3.new(hasard:NextNumber(-6, 6), 0, hasard:NextNumber(-6, 6)),
				Data.foule.course * hasard:NextNumber(0.7, 1)
			)
		end
	end
	effets.eclats = function()
		pluie = true
	end
	effets.eclat_devant = function()
		local at = joueur()
		eclat(at.Position + at.LookVector * Data.eclats.devant - Vector3.new(0, 3, 0))
	end
	effets.nils_coince = function()
		personnages()
		local ici = lieu("etal")
		poser(nils :: Bloc, CFrame.new(ici));
		(nils :: Bloc).but = nil
		if etal == nil then
			local model = Instance.new("Model")
			local at = CFrame.new(ici + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(18))
			piece(model, Vector3.new(7, 0.6, 4), at, COULEURS.bois, Enum.Material.Wood)
			etal = bloc(model, at)
		end
	end
	effets.etal_leve = function()
		if etal ~= nil then
			local objet = etal :: Bloc
			glisser(objet, objet.at, objet.at + Vector3.new(0, 4, 0), 0.8)
		end
	end
	effets.nils_abri = function()
		personnages()
		aller(nils :: Bloc, lieu("abri"), Data.foule.course)
	end
	effets.eclats_fin = finEclats
	effets.ombre = function(repere)
		creerGeant()
		local disque = piece(
			dossier,
			Vector3.new(1, 1, 1),
			CFrame.new(lieu("etal") + Vector3.new(0, 260, 0)),
			COULEURS.ombre,
			nil
		)
		disque.Shape = Enum.PartType.Ball
		disque.Transparency = 0.35
		travail(repere.sur, function(part)
			disque.Size = Vector3.new(1, 1, 1) * (1 + 220 * part)
			if part >= 1 then
				disque:Destroy()
			end
		end)
	end
	effets.foule_regarde = function()
		for _, habitant in foule do
			habitant.but = nil
			tourner(habitant, lieu("etal"))
		end
	end
	effets.chute = function(repere)
		local objet = creerGeant()
		voirGeant(true)
		local reglage = Data.colosse
		local face = joueur()
		local cible = face.Position
			+ face.LookVector * reglage.mainDistance
			+ Vector3.new(0, reglage.mainHauteur - 3, 0)
		local rotation = reposGeant.Rotation * CFrame.Angles(math.rad(reglage.penche), 0, 0)
		local ecart = Vector3.new(reglage.main[1], reglage.main[2], reglage.main[3])
		arretGeant = CFrame.new(cible - rotation * ecart) * rotation
		glisser(objet, arretGeant + Vector3.new(0, reglage.depart, 0), arretGeant, repere.sur)
	end
	effets.temps_arrete = function()
		fige = true
		if gris == nil then
			local effet = Instance.new("ColorCorrectionEffect")
			effet.Name = "OuvertureGris"
			effet.Parent = Lighting
			gris = effet
		end
		local effet = gris :: ColorCorrectionEffect
		local reglage = Data.gris
		travail(reglage.sur, function(part)
			effet.Saturation = reglage.saturation * part
			effet.Contrast = reglage.contraste * part
			effet.TintColor = Color3.new(1, 1, 1):Lerp(rgb(reglage.teinte), part)
		end, true)
	end
	effets.eclat_vient = function(repere)
		if Geste ~= nil then
			Geste.jouer("eclat_attendre")
		end
		local de = joueur().Position + Vector3.new(0, 22, -30)
		local part = piece(
			dossier,
			Vector3.new(0.6, 1.6, 0.6),
			CFrame.new(de),
			rgb(Data.eclats.couleur),
			Enum.Material.Neon
		)
		-- Le vrai éclat voyage avec la pièce, devenue invisible, et sa copie avec lui.
		local vrai = vraiModele(ObjetsTenusData.ouverture.main, de)
		if vrai ~= nil then
			part.Transparency = 1
			vrai.Name = VRAI
			vrai.Parent = part
		end
		local function placer(porteur: BasePart, cf: CFrame)
			porteur.CFrame = cf
			local model = porteur:FindFirstChild(VRAI)
			if model ~= nil then
				-- L'origine du modèle est sa pointe basse.
				(model :: Model):PivotTo(cf * CFrame.new(0, -porteur.Size.Y / 2, 0))
			end
		end
		eclatVenu = part
		-- La copie dessinée par-dessus l'image garde son or pendant que tout est gris.
		local vue = options.vueOr
		local double: BasePart? = nil
		if vue ~= nil then
			local copie = part:Clone()
			copie.Parent = vue
			vue.CurrentCamera = Workspace.CurrentCamera
			vue.Visible = true
			double = copie
		end
		travail(repere.sur, function(alpha)
			local cf = CFrame.new(de:Lerp(main(), alpha)) * CFrame.Angles(alpha * 4, alpha * 6, 0)
			placer(part, cf)
			if double ~= nil then
				placer(double :: BasePart, cf)
			end
		end, true)
	end
	local function eteindreEclat()
		if eclatVenu ~= nil then
			(eclatVenu :: BasePart):Destroy()
			eclatVenu = nil
		end
		local vue = options.vueOr
		if vue ~= nil then
			vue:ClearAllChildren()
			vue.Visible = false
		end
	end
	effets.eclat_paume = function(repere)
		travail(repere.sur, function(alpha)
			if alpha >= 1 then
				eteindreEclat()
			end
		end, true)
	end
	effets.marque = function()
		eteindreEclat()
		if Geste ~= nil then
			Geste.jouer("eclat_fermer", { sansOutils = true })
		end
		local part = piece(
			dossier,
			Vector3.new(0.5, 0.1, 0.5),
			CFrame.new(main()),
			rgb(Data.eclats.couleur),
			Enum.Material.Neon
		)
		travail(20, function(alpha)
			part.CFrame = CFrame.new(main())
			if alpha >= 1 then
				part:Destroy()
			end
		end, true)
	end
	effets.temps_repart = function()
		fige = false
		eteindreEclat()
		if gris ~= nil then
			(gris :: ColorCorrectionEffect):Destroy()
			gris = nil
		end
	end
	effets.coup = function()
		bouffee(main(), rgb(Data.eclats.couleur), 20, 0.8)
	end
	effets.rejete = function(repere)
		local objet = creerGeant()
		voirGeant(true)
		glisser(objet, objet.at, reposGeant, repere.sur)
	end
	effets.poussiere = function(repere)
		bouffee(lieu("colline"), COULEURS.poussiere, 120, repere.sur or 4)
	end
	effets.main_fermee = function()
		local reglage = Data.colosse
		bouffee(
			reposGeant * Vector3.new(reglage.main[1], reglage.main[2], reglage.main[3]),
			COULEURS.poussiere,
			30,
			2
		)
	end
	effets.points_or = function(repere)
		local combien = math.min(
			Data.pointsOr.parPalier[palier] or Data.pointsOr.parPalier.bas,
			#options.points
		)
		local allumes = 0
		travail(repere.sur, function(alpha)
			while allumes < math.floor(combien * alpha) do
				allumes += 1
				piece(
					dossier,
					Vector3.new(3, 3, 3),
					CFrame.new(options.points[allumes]),
					rgb(Data.eclats.couleur),
					Enum.Material.Neon
				)
			end
		end)
	end
	effets.matin = function()
		finEclats()
		table.clear(travaux)
		for _, objet in lanternes do
			objet.model:Destroy()
		end
		table.clear(lanternes)
		for _, habitant in foule do
			habitant.model.Parent = nil
		end
		creerGeant()
		voirGeant(true)
		poser(geant :: Bloc, reposGeant)
		personnages()
		poser(maitre :: Bloc, CFrame.new(lieu("devant_forge") + Vector3.new(3, 0, 1)));
		(nils :: Bloc).model.Parent = nil
	end
	effets.maitre_regarde = function()
		personnages()
		tourner(maitre :: Bloc, joueur().Position)
	end
	effets.debout = function() end

	function decor.effet(repere: any)
		local effet = effets[repere.effet]
		assert(effet ~= nil, "effet inconnu : " .. tostring(repere.effet))
		effet(repere)
	end

	function decor.image(dt: number)
		-- Les travaux ajoutés pendant la boucle attendent l'image suivante.
		for _, t in table.clone(travaux) do
			if fige and not t.libre then
				continue
			end
			t.age += dt
			t.pas(math.min(t.age / t.duree, 1))
			if t.age >= t.duree then
				local at = table.find(travaux, t)
				if at ~= nil then
					table.remove(travaux, at)
				end
			end
		end
		if maLanterne ~= nil then
			poser(maLanterne :: Bloc, CFrame.new(main() - Vector3.new(0, 0.8, 0)))
		end
		if fige then
			return
		end
		for _, objet in figures do
			local but = objet.but
			if but ~= nil then
				local vers = (but :: Vector3) - objet.at.Position
				local pas = objet.vitesse * dt
				if vers.Magnitude <= pas then
					poser(objet, objet.at + vers)
					objet.but = nil
				else
					poser(objet, objet.at + vers.Unit * pas)
				end
			end
		end
		if pluie then
			reste += dt * (Data.eclats.parSeconde[palier] or Data.eclats.parSeconde.bas)
			while reste >= 1 do
				reste -= 1
				if #eclats < (Data.eclats.enVol[palier] or Data.eclats.enVol.bas) then
					local rayon = Data.eclats.rayon
					local angle, loin =
						hasard:NextNumber(0, 2 * math.pi), hasard:NextNumber(rayon[1], rayon[2])
					eclat(
						joueur().Position
							+ Vector3.new(math.cos(angle) * loin, -3, math.sin(angle) * loin)
					)
				end
			end
		end
		for index = #eclats, 1, -1 do
			local item = eclats[index]
			item.age += dt
			local part = math.min(item.age / Data.eclats.chute, 1)
			poser(item.bloc, CFrame.new(item.de:Lerp(item.vers, part)))
			if part >= 1 then
				item.bloc.model:Destroy()
				item.marque:Destroy()
				table.remove(eclats, index)
			end
		end
	end

	function decor.detruire()
		if Geste ~= nil and Geste.actuel() == "eclat_attendre" then
			Geste.finir(nil, true)
		end
		table.clear(travaux)
		for _, part in caches do
			part.LocalTransparencyModifier = 0
		end
		table.clear(caches)
		for _, etiquette in etiquettes do
			etiquette.Enabled = true
		end
		table.clear(etiquettes)
		if gris ~= nil then
			(gris :: ColorCorrectionEffect):Destroy()
			gris = nil
		end
		-- Les figurants mis de côté n'ont plus de parent : détruits un par un.
		for _, objet in figures do
			objet.model:Destroy()
		end
		if geant ~= nil then
			(geant :: Bloc).model:Destroy()
		end
		dossier:Destroy()
	end

	return decor :: any
end

return OuvertureDecor
