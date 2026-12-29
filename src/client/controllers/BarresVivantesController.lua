--!strict
-- Les barres vivantes : un ruban courbe (Beam) à côté de chaque cible, du côté gauche de la caméra. Client seulement,
-- une ancre invisible par cible. Les règles sont dans logic/BarresVivantes. Drapeau `barresVivantes`.
-- Aucune connexion par cible : une passe 5 fois par seconde découvre les cibles et retire celles qui ont disparu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Barres = require(Shared.logic.BarresVivantes)
local HudVisibility = require(Shared.logic.HudVisibility)
local BossPhaseData = require(Shared.data.BossPhaseData)
local VfxPool = require(script.Parent.VfxPool)
local CombatPulse = require(script.Parent.Parent.ui.CombatPulse)

local BarresVivantesController = {}

-- À régler dans Studio : tour du ruban autour de sa courbe (degrés). 0 = axe Y de l'attache vers le haut.
local ROULIS = 0
local PASSE = 0.2 -- recherche des cibles (s)
local LOIN = 40 -- au-delà, mise à jour 10 fois par seconde
local MORT = 0.5 -- durée des éclats (s)
local TREMBLE, TREMBLE_DUREE = 0.08, 0.12
local ECLATS = 5

-- `teinte` et `q0` à `q3` : ce qui est déjà écrit sur le ruban, pour ne rien recalculer à l'identique.
type Ruban = {
	beam: Beam,
	a0: Attachment,
	a1: Attachment,
	opacite: number,
	vu: number,
	teinte: Color3?,
	q0: Vector3?,
	q1: Vector3?,
	q2: Vector3?,
	q3: Vector3?,
}
type Eclat = { rubans: { Ruban }, points: { Vector3 }, age: number }
type Fiche = {
	source: Instance, -- Part du monstre ou modèle du personnage
	joueur: Player?,
	genre: string,
	root: BasePart,
	distance: number,
	voulu: boolean,
	enPoint: boolean,
	alpha: number,
	ancre: Part,
	rubans: { [string]: Ruban },
	eclats: { Eclat },
	point: BillboardGui?,
	vie: Barres.Jauge,
	energie: Barres.Jauge?,
	seuils: { number },
	plancher: number?,
	arc: number,
	coupA: number,
	prochain: number, -- prochaine mise à jour (cibles lointaines)
	dernier: number,
	mort: number?, -- âge depuis la mort
}

local fiches: { [Instance]: Fiche } = {}
local monstres: { [BasePart]: boolean } = {}
local phasesDonjon: { [string]: any } = {}
local planchers: { [string]: number } = {}
local connexions: { RBXScriptConnection } = {}
local dossier: Folder? = nil
local started = false
local changement, derniereVie, derniereEnergie = -math.huge, 1, 1

local function couleur(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local IVOIRE, FOND, ENERGIE = couleur(Barres.IVOIRE), couleur(Barres.FOND), couleur(Barres.ENERGIE)
local BLANC = Color3.fromRGB(255, 252, 244)

----------------------------------------------------------------------------------------------------
-- Rubans.

local function attache(parent: Part): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parent
	return a
end

local function nouveauRuban(parent: Part): Ruban
	local a0, a1 = attache(parent), attache(parent)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera = false
	beam.LightInfluence = 0
	beam.LightEmission = 0
	beam.Segments = 10
	beam.TextureSpeed = 0
	beam.Enabled = false
	beam.Parent = parent
	return { beam = beam, a0 = a0, a1 = a1, opacite = 1, vu = -1 }
end

local function ruban(fiche: Fiche, nom: string): Ruban
	local r = fiche.rubans[nom]
	if r == nil then
		r = nouveauRuban(fiche.ancre)
		fiche.rubans[nom] = r
	end
	return r
end

-- Attache dont l'axe X suit la courbe (annexe B du guide).
local function axes(position: Vector3, sens: Vector3): CFrame
	local x = if sens.Magnitude > 1e-4 then sens.Unit else Vector3.xAxis
	local haut = if math.abs(x.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis
	local z = x:Cross(haut).Unit
	return CFrame.fromMatrix(position, x, z:Cross(x), z) * CFrame.Angles(math.rad(ROULIS), 0, 0)
end

local function poser(r: Ruban, q0: Vector3, q1: Vector3, q2: Vector3, q3: Vector3)
	-- Les points sont relatifs à l'ancre : ils ne bougent que si la courbe change.
	if r.q0 == q0 and r.q1 == q1 and r.q2 == q2 and r.q3 == q3 then
		return
	end
	r.q0, r.q1, r.q2, r.q3 = q0, q1, q2, q3
	r.a0.CFrame = axes(q0, q1 - q0)
	r.a1.CFrame = axes(q3, q3 - q2)
	r.beam.CurveSize0 = (q1 - q0).Magnitude
	r.beam.CurveSize1 = (q3 - q2).Magnitude
end

local function droit(r: Ruban, a: Vector3, b: Vector3)
	r.beam.FaceCamera = true
	poser(r, a, a:Lerp(b, 1 / 3), a:Lerp(b, 2 / 3), b)
end

local function peindre(
	r: Ruban,
	teinte: Color3,
	largeur: number,
	opacite: number,
	alpha: number,
	z: number
)
	local beam = r.beam
	if r.opacite ~= opacite or r.vu ~= alpha then
		r.opacite, r.vu = opacite, alpha
		beam.Transparency = NumberSequence.new(1 - opacite * alpha)
	end
	if r.teinte ~= teinte then
		r.teinte = teinte
		beam.Color = ColorSequence.new(teinte)
	end
	beam.Width0, beam.Width1 = largeur, largeur
	beam.ZOffset = z
	beam.Enabled = alpha > 0.01
end

local function eteindre(fiche: Fiche, nom: string)
	local r = fiche.rubans[nom]
	if r then
		r.beam.Enabled = false
	end
end

local function bezier(p: { Vector3 }, t: number): Vector3
	local a, b, c = p[1]:Lerp(p[2], t), p[2]:Lerp(p[3], t), p[3]:Lerp(p[4], t)
	return a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
end

local function courbe(rayon: number, hauteur: number): { Vector3 }
	local points = {}
	for i, q in Barres.arc(rayon) do
		points[i] = Vector3.new(q.x, hauteur, q.z)
	end
	return points
end

-- Ruban limité à la part `r` de la courbe ; caché à zéro (les axes n'ont plus de direction).
local function remplir(
	fiche: Fiche,
	nom: string,
	points: { Vector3 },
	r: number,
	teinte: Color3,
	largeur: number,
	opacite: number,
	z: number
)
	if r <= 0.005 then
		eteindre(fiche, nom)
		return
	end
	local objet = ruban(fiche, nom)
	poser(objet, Barres.couper(points[1], points[2], points[3], points[4], math.min(r, 1)))
	peindre(objet, teinte, largeur, opacite, fiche.alpha, z)
end

----------------------------------------------------------------------------------------------------
-- Éclats : un arc qui se brise (mort, ou phase vidée).

local function briser(fiche: Fiche, points: { Vector3 }, teinte: Color3, largeur: number)
	local eclat: Eclat = { rubans = {}, points = {}, age = 0 }
	local nombre = if VfxPool.reducedMotion() then 1 else ECLATS
	for i = 1, nombre do
		local r = nouveauRuban(fiche.ancre)
		local de, a = (i - 1) / nombre, i / nombre - (if nombre > 1 then 0.03 else 0)
		local q0, q1, q2, q3 = Barres.morceau(points[1], points[2], points[3], points[4], de, a)
		poser(r, q0, q1, q2, q3)
		peindre(r, teinte, largeur, 1, fiche.alpha, 0.08)
		table.insert(eclat.rubans, r)
		table.insert(eclat.points, q0:Lerp(q3, 0.5))
	end
	table.insert(fiche.eclats, eclat)
end

local function detruireRuban(r: Ruban)
	r.beam:Destroy()
	r.a0:Destroy()
	r.a1:Destroy()
end

local function animerEclats(fiche: Fiche, dt: number)
	for i = #fiche.eclats, 1, -1 do
		local eclat = fiche.eclats[i]
		eclat.age += dt
		local part = eclat.age / MORT
		for j, r in eclat.rubans do
			if part >= 1 then
				detruireRuban(r)
				continue
			end
			if #eclat.rubans > 1 then
				local sens = eclat.points[j].Unit
				local pas = sens * dt * 2 - Vector3.yAxis * dt * 4 * part
				r.a0.CFrame += pas
				r.a1.CFrame += pas
			end
			r.beam.Transparency = NumberSequence.new(1 - (1 - part) * fiche.alpha)
		end
		if part >= 1 then
			table.remove(fiche.eclats, i)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Cibles.

local function retirer(source: Instance)
	local fiche = fiches[source]
	if fiche then
		fiche.ancre:Destroy()
		fiches[source] = nil
	end
end

local function nombre(source: Instance, nom: string): number?
	local v = source:GetAttribute(nom)
	return if type(v) == "number" then v else nil
end

-- Vie (0 à 1) lue chez le joueur (Humanoid) ou sur le Part du monstre (Health, MaxHealth). nil si illisible.
local function vieDe(source: Instance): number?
	if source:IsA("Model") then
		local h = source:FindFirstChildOfClass("Humanoid")
		return if h and h.MaxHealth > 0 then math.clamp(h.Health / h.MaxHealth, 0, 1) else nil
	end
	local vie, max = nombre(source, "Health"), nombre(source, "MaxHealth")
	if source:GetAttribute("Dead") == true then
		return 0
	end
	return if vie and max and max > 0 then math.clamp(vie / max, 0, 1) else nil
end

local function seuilsDe(source: Instance, genre: string): { number }
	local phases: any = nil
	local espece = source:GetAttribute("Species")
	if genre == "boss" and type(espece) == "string" then
		local boss = BossPhaseData.bosses[espece]
		-- Un boss de donjon (EchelleBoss) a ses propres phases.
		phases = if source:GetAttribute("EchelleBoss") ~= nil and phasesDonjon[espece]
			then phasesDonjon[espece]
			elseif boss then boss.phases
			else phasesDonjon[espece]
	end
	return Barres.seuils(phases, source:GetAttribute("Rare") == true)
end

local function creer(source: Instance, genre: string, root: BasePart, vie: number): Fiche
	local ancre = Instance.new("Part")
	ancre.Name = "AncreBarres"
	ancre.Size = Vector3.one * 0.05
	ancre.Transparency = 1
	ancre.Anchored = true
	ancre.CanCollide = false
	ancre.CanQuery = false
	ancre.CanTouch = false
	ancre.CastShadow = false
	ancre.Position = root.Position
	ancre.Parent = dossier
	local seuils = seuilsDe(source, genre)
	local espece = source:GetAttribute("Species")
	local plancher = if source:GetAttribute("EchelleBoss") ~= nil
			and type(espece) == "string"
		then planchers[espece]
		else nil
	return {
		source = source,
		genre = genre,
		root = root,
		distance = 0,
		voulu = true,
		enPoint = false,
		alpha = 0,
		ancre = ancre,
		rubans = {},
		eclats = {},
		vie = Barres.jauge(vie),
		seuils = seuils,
		plancher = plancher,
		arc = Barres.arcs(seuils, vie, plancher).index,
		coupA = -math.huge,
		prochain = 0,
		dernier = os.clock(),
	}
end

-- Groupe et visée verrouillée : lecture seule, chargés une fois au démarrage (rien n'est lancé).
local social: any = nil
local verrou: any = nil

local function chargerVoisins()
	local ok, module = pcall(function(): any
		return require(script.Parent.SocialController)
	end)
	social = if ok then module else nil
	ok, module = pcall(function(): any
		return require(script.Parent.combat.Verrouillage)
	end)
	verrou = if ok then module else nil
end

local function membres(): { [number]: boolean }
	local amis: { [number]: boolean } = {}
	if social then
		for _, membre in social.getParty().members do
			amis[membre.userId] = true
		end
	end
	return amis
end

local function passe(now: number)
	local moi = Players.LocalPlayer
	local personnage = moi.Character
	local monRoot = personnage and personnage:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local depuis = if monRoot and monRoot:IsA("BasePart")
		then monRoot.Position
		else camera.CFrame.Position
	local vise: Vector3? = if verrou then verrou.point() else nil
	local amis = membres()
	local liste: { any } = {}

	local function proposer(
		source: Instance,
		joueur: Player?,
		genre: string,
		root: BasePart,
		extra: any
	)
		local vie = vieDe(source)
		if vie == nil then
			return
		end
		local fiche: Fiche? = fiches[source]
		if fiche and fiche.genre ~= genre then
			-- Boss qui s'éveille ou se rendort : ses arcs changent.
			retirer(source)
			fiche = nil
		end
		local distance = (root.Position - depuis).Magnitude
		extra.genre, extra.distance, extra.vie = genre, distance, vie
		extra.affiche = fiche ~= nil and fiche.voulu
		if Barres.visible(extra) then
			table.insert(liste, {
				source = source,
				joueur = joueur,
				genre = genre,
				root = root,
				distance = if genre == "soi" then -1 else distance,
				vie = vie,
			})
		end
	end

	for part in monstres do
		if part.Parent == nil then
			monstres[part] = nil
		elseif part.Transparency < 0.5 and part:GetAttribute("Dort") ~= true then
			proposer(
				part,
				nil,
				if part:GetAttribute("Boss") == true then "boss" else "monstre",
				part,
				{
					vise = vise ~= nil and (part.Position - vise).Magnitude < 0.5,
					passif = part:GetAttribute("Passive") == true,
					-- Un boss de donjon éveillé est en combat : ses arcs se montrent dès le début.
					enCombat = part:GetAttribute("EchelleBoss") ~= nil
						and part:GetAttribute("Boss") == true,
				}
			)
		end
	end
	for _, joueur in Players:GetPlayers() do
		local modele = joueur.Character
		local root = modele and modele:FindFirstChild("HumanoidRootPart")
		if modele == nil or root == nil or not root:IsA("BasePart") then
			continue
		end
		if joueur == moi then
			local vie = vieDe(modele) or 1
			local energie = moi:GetAttribute("EnergyRatio")
			local e = if type(energie) == "number" then energie else 1
			if math.abs(vie - derniereVie) > 0.002 or math.abs(e - derniereEnergie) > 0.002 then
				derniereVie, derniereEnergie, changement = vie, e, now
			end
			proposer(modele, joueur, "soi", root, {
				energie = e,
				enCombat = CombatPulse.active(),
				recent = now - changement < HudVisibility.STAY.health,
			})
		else
			proposer(modele, joueur, if amis[joueur.UserId] then "allie" else "joueur", root, {
				enCombat = type(modele:GetAttribute("WeaponCategory")) == "string"
					and modele:GetAttribute("Sheathed") == false,
			})
		end
	end

	for _, fiche in fiches do
		fiche.voulu = false
	end
	local rubans, points = Barres.choisir(liste)
	for _, groupe in { rubans, points } do
		for _, c in groupe do
			local fiche = fiches[c.source]
			if fiche == nil then
				fiche = creer(c.source, c.genre, c.root, c.vie)
				fiches[c.source] = fiche
			end
			fiche.voulu = true
			fiche.root = c.root
			fiche.joueur = c.joueur
			fiche.distance = math.max(0, c.distance)
			fiche.enPoint = groupe == points
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Dessin d'une cible.

local function montrerPoint(fiche: Fiche, teinte: Color3?)
	local point = fiche.point
	if teinte == nil then
		if point then
			point.Enabled = false
		end
		return
	end
	if point == nil then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(8, 8)
		gui.Adornee = fiche.ancre
		local rond = Instance.new("Frame")
		rond.Name = "Rond"
		rond.Size = UDim2.fromScale(1, 1)
		rond.BorderSizePixel = 0
		local coin = Instance.new("UICorner")
		coin.CornerRadius = UDim.new(1, 0)
		coin.Parent = rond
		rond.Parent = gui
		gui.Parent = fiche.ancre
		point = gui
		fiche.point = gui
	end
	local gui = point :: BillboardGui
	gui.Enabled = true
	local rond = gui:FindFirstChild("Rond") :: Frame
	rond.BackgroundColor3 = teinte
	rond.BackgroundTransparency = 1 - fiche.alpha
end

local function dessiner(fiche: Fiche, now: number, dt: number)
	local root = fiche.root
	local camera = Workspace.CurrentCamera :: Camera
	local estJoueur = fiche.source:IsA("Model")
	local taille = root.Size
	local k = if estJoueur then 1 else Barres.echelle(taille.X)
	-- Un boss long reste entier à l'intérieur de ses arcs.
	local envergure = if fiche.genre == "boss" then math.max(taille.X, taille.Z) else taille.X
	local rayon = if estJoueur then 2.6 else math.max(2.6, envergure * 0.6 + 0.8)
	local hauteur = root.Position.Y + (if estJoueur then 1.5 else taille.Y * 0.25)
	if fiche.genre == "boss" then
		-- Un boss géant garde ses arcs à hauteur du joueur.
		local moi = Players.LocalPlayer.Character
		local mien = moi and moi:FindFirstChild("HumanoidRootPart")
		if mien and mien:IsA("BasePart") then
			local bas = root.Position.Y - taille.Y / 2 + 1
			hauteur = math.max(bas, math.min(hauteur, mien.Position.Y + 3))
		end
	end

	-- Le repère suit la caméra, pas le corps : -X à gauche de l'écran, +Z vers la caméra.
	local droite = camera.CFrame.RightVector * Vector3.new(1, 0, 1)
	droite = if droite.Magnitude > 1e-3 then droite.Unit else Vector3.xAxis
	local position = Vector3.new(root.Position.X, hauteur, root.Position.Z)
	local calme = VfxPool.reducedMotion()
	if not calme and now - fiche.coupA < TREMBLE_DUREE then
		position += Vector3.new(0, TREMBLE * math.sin((now - fiche.coupA) * 160), 0)
	end
	fiche.ancre.CFrame = CFrame.fromMatrix(position, droite, Vector3.yAxis)

	local vie = vieDe(fiche.source)
	if vie ~= nil and Barres.suivre(fiche.vie, vie, dt) then
		fiche.coupA = now
	end

	local arcs = Barres.arcs(fiche.seuils, fiche.vie.montre, fiche.plancher)
	local trace = Barres.arcs(fiche.seuils, fiche.vie.trace, fiche.plancher)
	local etat = Barres.etat(arcs.rempli)
	local teinte = couleur(etat.couleur)

	if fiche.enPoint then
		for _, r in fiche.rubans do
			r.beam.Enabled = false
		end
		montrerPoint(fiche, teinte)
		return
	end
	montrerPoint(fiche, nil)

	local t = Barres.EPAISSEUR_VIE * k
	local points = courbe(rayon, 0)
	if arcs.index > fiche.arc and fiche.mort == nil then
		briser(fiche, points, IVOIRE, t)
	end
	fiche.arc = arcs.index

	if fiche.mort then
		for _, r in fiche.rubans do
			r.beam.Enabled = false
		end
		return
	end

	-- Fond sombre : la part perdue. Contour ivoire fin en haut et en bas.
	remplir(fiche, "fond", points, 1, FOND, t, 0.5, 0)
	local bord = math.max(0.03, t * 0.1)
	remplir(fiche, "bordHaut", courbe(rayon, t / 2), 1, IVOIRE, bord, 0.9, 0.06)
	remplir(fiche, "bordBas", courbe(rayon, -t / 2), 1, IVOIRE, bord, 0.9, 0.06)
	remplir(
		fiche,
		"trace",
		points,
		if trace.index < arcs.index then 1 else trace.rempli,
		BLANC,
		t,
		0.85,
		0.02
	)
	local battement = if etat.signe == "felure" and not calme
		then 1 + 0.15 * math.sin(now * 2 * math.pi * 0.8)
		else 1
	remplir(fiche, "vie", points, arcs.rempli, teinte, t * battement, 1, 0.04)

	-- Cran au milieu (30 à 60 %).
	if etat.signe == "cran" then
		local milieu = bezier(points, 0.5)
		local cran = ruban(fiche, "cran")
		droit(cran, milieu - Vector3.yAxis * t * 0.55, milieu + Vector3.yAxis * t * 0.55)
		peindre(cran, IVOIRE, t * 0.22, 1, fiche.alpha, 0.1)
	else
		eteindre(fiche, "cran")
	end
	-- Fêlure (sous 30 %) : une ligne claire brisée le long de ce qui reste.
	local precedent: Vector3? = nil
	for i = 0, 4 do
		local nom = "felure" .. i
		if etat.signe ~= "felure" or arcs.rempli <= 0.02 then
			eteindre(fiche, nom)
			continue
		end
		local zigzag = if i == 0 or i == 4 then 0 elseif i % 2 == 0 then -0.3 else 0.3
		local ici = bezier(points, arcs.rempli * i / 4) + Vector3.yAxis * t * zigzag
		if precedent then
			local r = ruban(fiche, nom)
			droit(r, precedent, ici)
			peindre(r, BLANC, t * 0.12, 1, fiche.alpha, 0.1)
		end
		precedent = ici
	end

	-- Arcs en réserve : fins, empilés au-dessus.
	for i = 1, #fiche.seuils - 1 do
		local nom = "reserve" .. i
		if i <= arcs.restants then
			local y = t / 2 + (i - 0.5) * t * 0.4
			remplir(fiche, nom, courbe(rayon, y), 1, IVOIRE, t * 0.2, 0.85, 0.04)
		else
			eteindre(fiche, nom)
		end
	end

	-- Énergie : seulement la mienne, aucun attribut ne publie celle des autres.
	if fiche.genre == "soi" then
		local valeur = Players.LocalPlayer:GetAttribute("EnergyRatio")
		if type(valeur) == "number" then
			local jauge = fiche.energie or Barres.jauge(valeur)
			fiche.energie = jauge
			Barres.suivre(jauge, valeur, dt)
			local fine = Barres.EPAISSEUR_ENERGIE
			local dessous = courbe(rayon * 0.96, -(t + fine) / 2 - 0.08)
			-- Plus courte que la vie.
			local a, b, c, d = Barres.couper(dessous[1], dessous[2], dessous[3], dessous[4], 0.75)
			local court = { a, b, c, d }
			remplir(fiche, "fondEnergie", court, 1, FOND, fine, 0.5, 0)
			remplir(fiche, "energie", court, jauge.montre, ENERGIE, fine, 1, 0.04)
		end
	end
end

local function image(now: number, dt: number)
	for source, fiche in fiches do
		local parti = source.Parent == nil
			or fiche.root.Parent == nil
			or (
				fiche.joueur ~= nil
				and (fiche.joueur.Parent == nil or fiche.joueur.Character ~= source)
			)
		local vie = vieDe(source)
		if fiche.mort == nil and vie ~= nil and vie <= 0 and fiche.alpha > 0 then
			fiche.mort = 0
			if not fiche.enPoint then
				local k = if source:IsA("Model") then 1 else Barres.echelle(fiche.root.Size.X)
				local rayon = if source:IsA("Model")
					then 2.6
					else math.max(2.6, fiche.root.Size.X * 0.6 + 0.8)
				briser(fiche, courbe(rayon, 0), IVOIRE, Barres.EPAISSEUR_VIE * k)
			end
			for _, r in fiche.rubans do
				r.beam.Enabled = false
			end
			montrerPoint(fiche, nil)
		end
		if fiche.mort then
			fiche.mort += dt
			animerEclats(fiche, dt)
			if fiche.mort >= MORT then
				retirer(source)
			end
			continue
		end
		if parti or vie == nil then
			retirer(source)
			continue
		end
		local avant = fiche.alpha
		fiche.alpha = math.clamp(
			avant
				+ (if fiche.voulu then dt / HudVisibility.FADE_IN else -dt / HudVisibility.FADE_OUT),
			0,
			1
		)
		if not fiche.voulu and fiche.alpha <= 0 then
			retirer(source)
			continue
		end
		animerEclats(fiche, dt)
		if fiche.distance < LOIN or now >= fiche.prochain then
			fiche.prochain = now + 0.1
			dessiner(fiche, now, math.min(now - fiche.dernier, 0.25))
			fiche.dernier = now
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Démarrage.

local function lien(connexion: RBXScriptConnection)
	table.insert(connexions, connexion)
end

-- Les monstres vivent dans Workspace.Greybox (monde, repères, donjons), à côté du décor du gabarit.
local function suivreGreybox(greybox: Instance)
	local function noter(item: Instance)
		if
			item:IsA("BasePart")
			and (
				item:GetAttribute("Health") ~= nil
				or item:GetAttribute("Level") ~= nil
				or item:GetAttribute("Species") ~= nil
			)
		then
			monstres[item] = true
		end
	end
	lien(greybox.ChildAdded:Connect(noter))
	lien(greybox.ChildRemoved:Connect(function(item: Instance)
		-- La fiche reste : si le monstre est parti mort, ses éclats finissent.
		monstres[item :: BasePart] = nil
	end))
	for _, item in greybox:GetChildren() do
		noter(item)
	end
end

local function lirePhasesDonjon()
	local donjons = Shared.data:FindFirstChild("donjons")
	for _, module in if donjons then donjons:GetChildren() else {} do
		if module:IsA("ModuleScript") then
			local ok, def = pcall(require :: any, module)
			local boss = ok and type(def) == "table" and def.boss
			if boss and type(boss.species) == "string" then
				phasesDonjon[boss.species] = boss.phases
				planchers[boss.species] = boss.calmAt
			end
		end
	end
end

function BarresVivantesController.start()
	if started then
		return
	end
	started = true
	lirePhasesDonjon()
	task.spawn(chargerVoisins)
	CombatPulse.start()
	local f = Instance.new("Folder")
	f.Name = "BarresVivantes"
	f.Parent = Workspace
	dossier = f

	local suivi: Instance? = nil
	local function chercher(item: Instance)
		if item.Name == "Greybox" and item ~= suivi then
			suivi = item
			suivreGreybox(item)
		end
	end
	lien(Workspace.ChildAdded:Connect(chercher))
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox then
		chercher(greybox)
	end

	local prochaine = 0
	lien(RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		if now >= prochaine then
			prochaine = now + PASSE
			passe(now)
		end
		image(now, math.min(dt, 0.25))
	end))
end

function BarresVivantesController.stop()
	for _, connexion in connexions do
		connexion:Disconnect()
	end
	table.clear(connexions)
	for source in fiches do
		retirer(source)
	end
	table.clear(monstres)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	started = false
end

return BarresVivantesController
