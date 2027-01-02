--!strict
-- Les fêtes dans le monde : décor des places, marchand, tenues portées, moment commun. Démarré par FetesService,
-- donc seulement sous le drapeau `fetesSaison`. Rien de permanent : tout est dans Workspace.FetesSaison.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data: any = require(Shared.data.FetesVieData)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local FetesVie = require(Shared.logic.FetesVie)
local SeasonEvents = require(Shared.logic.SeasonEvents)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local PAS = 2 -- s
-- Écart de hauteur toléré entre le sol d'une pièce et le repère : au-delà c'est un toit ou un trou (studs).
local TOLERANCE = 8
local MARCHAND = 20 -- distance d'achat à l'étal (studs)

local FetesPlace = {}

type Ville = { dossier: Instance, centre: Vector3, fete: string, etal: Vector3? }

local racine: Folder? = nil
local villes: { [string]: Ville } = {}
-- Moment en cours par fête : début, compteurs par joueur, total de la chasse.
local moments: { [string]: { debut: number, joueurs: { [Player]: number }, total: number } } = {}
local balises: { [string]: { Vector3 } } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function bloc(parent: Instance, taille: Vector3, cf: CFrame, couleur: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Size = taille
	part.CFrame = cf
	part.Color = couleur
	part.Parent = parent
	return part
end

local function sol(x: number, y: number, z: number): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local cibles: { Instance } = { Workspace.Terrain }
	local carte = Workspace:FindFirstChild("Carte")
	if carte ~= nil then
		table.insert(cibles, carte)
	end
	params.FilterDescendantsInstances = cibles
	local hit = Workspace:Raycast(Vector3.new(x, y + 40, z), Vector3.new(0, -90, 0), params)
	if hit == nil or math.abs(hit.Position.Y - y) > TOLERANCE then
		return nil
	end
	return hit.Position.Y
end

local function modele(nom: string): Model?
	local domaine, court = string.match(nom, "^([^/]+)/(.+)$")
	local dossier = ReplicatedStorage:FindFirstChild("CarteVisuals")
	local groupe = dossier and dossier:FindFirstChild(domaine :: string)
	local trouve = groupe and groupe:FindFirstChild(court :: string)
	return if trouve ~= nil and trouve:IsA("Model") then trouve else nil
end

local function piece(parent: Instance, nom: string, x: number, y: number, z: number, angle: number)
	local taille = Data.tailles[nom]
	local repere = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(angle), 0)
	local source = modele(nom)
	if source ~= nil then
		local copie = source:Clone()
		for _, part in copie:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
			end
		end
		copie:PivotTo(repere)
		copie.Parent = parent
	else
		-- La guirlande pend, le reste est posé au sol.
		local haut = if string.find(nom, "guirlande") then 9 else taille[2] / 2
		bloc(
			parent,
			Vector3.new(taille[1], taille[2], taille[3]),
			repere * CFrame.new(0, haut, 0),
			Color3.fromRGB(taille[4], taille[5], taille[6])
		)
	end
	if string.find(nom, "lanterne_posee") or string.find(nom, "brasero") then
		local foyer = bloc(
			parent,
			Vector3.new(1, 1, 1),
			repere * CFrame.new(0, 4, 0),
			Color3.fromRGB(255, 180, 90)
		)
		foyer.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color = foyer.Color
		light.Range = 20
		light.Shadows = false
		light.Parent = foyer
	end
end

-- Un marchand simple derrière son étal, avec l'invite.
local function marchand(parent: Instance, x: number, y: number, z: number): Vector3
	bloc(parent, Vector3.new(2, 4, 1.2), CFrame.new(x, y + 2, z), Color3.fromRGB(120, 60, 80))
	local tete = bloc(
		parent,
		Vector3.new(1.4, 1.4, 1.4),
		CFrame.new(x, y + 4.7, z),
		Color3.fromRGB(220, 180, 140)
	)
	tete.Name = "MarchandDeFete"
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MarchandDeFete"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = tete
	prompt.Triggered:Connect(function(player: Player)
		RemoteService.push(player, "FetesAvis", { boutique = true })
	end)
	return Vector3.new(x, y, z)
end

local function particules(parent: Instance, centre: Vector3, fiche: any)
	local ciel = bloc(
		parent,
		Vector3.new(50, 1, 50),
		CFrame.new(centre.X, centre.Y + (if fiche.chute then 22 else 1), centre.Z),
		rgb(fiche.couleur)
	)
	ciel.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(ciel.Color)
	emitter.Size = NumberSequence.new(0.25)
	emitter.Rate = 8
	emitter.Lifetime = NumberRange.new(6)
	emitter.Speed = NumberRange.new(fiche.vitesse)
	emitter.EmissionDirection = if fiche.chute then Enum.NormalId.Bottom else Enum.NormalId.Top
	emitter.Parent = ciel
end

local function decorer(id: string, point: { number }, fete: string): Ville
	local dossier = Instance.new("Folder")
	dossier.Name = id
	dossier:SetAttribute("Fete", fete)
	dossier:SetAttribute("Centre", Vector3.new(point[1], point[2], point[3]))
	local ville: Ville =
		{ dossier = dossier, centre = Vector3.new(point[1], point[2], point[3]), fete = fete }
	local fiche = Data.fetes[fete]
	for _, entry in fiche.decor do
		local nom = entry[1] :: string
		local x, z = point[1] + (entry[2] :: number), point[3] + (entry[3] :: number)
		local y = sol(x, point[2], z)
		if y ~= nil then
			piece(dossier, nom, x, y, z, entry[4] :: number)
			if nom == "val_daube_village/etal_lanternes" then
				ville.etal = marchand(dossier, x - 5, y, z)
			end
		end
	end
	particules(dossier, ville.centre, fiche.particules)
	dossier.Parent = racine
	return ville
end

local function positionDe(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root ~= nil then root.Position else nil
end

local function plat(a: Vector3, b: Vector3): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

-- Pose et retire le décor selon la fête en cours et la présence de joueurs.
local function tenirDecor(now: number)
	local active = SeasonEvents.active(now)[1]
	for id, point in ServicesVilleData.villes do
		local centre = Vector3.new(point.coffre[1], point.coffre[2], point.coffre[3])
		local proche, loin = false, true
		for _, player in Players:GetPlayers() do
			local at = positionDe(player)
			if at ~= nil then
				local distance = plat(at, centre)
				proche = proche or distance < Data.pose
				loin = loin and distance > Data.retire
			end
		end
		local ville = villes[id]
		if ville ~= nil and (loin or active == nil or ville.fete ~= active.id) then
			ville.dossier:Destroy()
			villes[id] = nil
			balises[id] = nil
		elseif ville == nil and proche and active ~= nil and Data.fetes[active.id] ~= nil then
			villes[id] = decorer(id, point.coffre, active.id)
		end
	end
end

local function avis(player: Player, fete: string, etat: string, ecus: number?)
	RemoteService.push(player, "FetesAvis", { moment = fete, etat = etat, ecus = ecus })
end

local function payer(player: Player, fete: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	-- Noté puis versé, sans attente entre les deux.
	local ecus = FetesVie.reussir(data, fete, os.time())
	if ecus ~= nil then
		ProgressionService.grant(player, 0, ecus)
		avis(player, fete, "reussi", ecus)
	end
end

local function poserBalises(id: string, ville: Ville)
	local points = {}
	for i = 1, Data.courseBalises do
		local angle = i / Data.courseBalises * 2 * math.pi
		local x = ville.centre.X + math.cos(angle) * Data.courseRayon
		local z = ville.centre.Z + math.sin(angle) * Data.courseRayon
		local y = sol(x, ville.centre.Y, z) or ville.centre.Y
		local at = Vector3.new(x, y, z)
		table.insert(points, at)
		local part = bloc(
			ville.dossier,
			Vector3.new(1, 8, 1),
			CFrame.new(x, y + 4, z),
			Color3.fromRGB(240, 200, 100)
		)
		part.Name = "Balise" .. i
		part.Material = Enum.Material.Neon
	end
	balises[id] = points
end

-- Le moment commun : banquet et feu (rester près), course (balises dans l'ordre), chasse (abattre ensemble).
local function tenirMoment(now: number)
	-- Plus de course en cours : les balises s'en vont.
	local course = false
	for fete, fiche in Data.fetes do
		course = course or (fiche.moment.genre == "course" and FetesVie.moment(fete, now) ~= nil)
	end
	if not course then
		for id in balises do
			for _, part in villes[id].dossier:GetChildren() do
				if string.match(part.Name, "^Balise") then
					part:Destroy()
				end
			end
			balises[id] = nil
		end
	end
	for fete, fiche in Data.fetes do
		local debut = FetesVie.moment(fete, now)
		local courant = moments[fete]
		if debut == nil then
			moments[fete] = nil
			continue
		end
		if courant == nil or courant.debut ~= debut then
			courant = { debut = debut, joueurs = {}, total = 0 }
			moments[fete] = courant
			for _, player in Players:GetPlayers() do
				avis(player, fete, "debut")
			end
		end
		local etat = courant
		local genre = fiche.moment.genre
		if genre == "chasse" then
			continue
		end
		for id, ville in villes do
			if genre == "course" and balises[id] == nil then
				poserBalises(id, ville)
			end
			for _, player in Players:GetPlayers() do
				local at = positionDe(player)
				if at == nil then
					continue
				end
				if genre == "course" then
					local passe = etat.joueurs[player] or 0
					local cible: Vector3? = (balises[id] :: { Vector3 })[passe + 1]
					if cible ~= nil and plat(at, cible) < 10 and math.abs(at.Y - cible.Y) < 20 then
						etat.joueurs[player] = passe + 1
						if passe + 1 >= Data.courseBalises then
							payer(player, fete)
						end
					end
				elseif
					plat(at, ville.centre) < Data.momentRayon
					and math.abs(at.Y - ville.centre.Y) < 30
				then
					local reste = (etat.joueurs[player] or 0) + PAS
					etat.joueurs[player] = reste
					if reste >= Data.momentPresence then
						payer(player, fete)
					end
				end
			end
		end
	end
end

-- Un monstre abattu pendant une chasse en groupe. Le but grandit avec le nombre de chasseurs : seul, c'est faisable.
function FetesPlace.abattu(player: Player)
	for fete, etat in moments do
		if Data.fetes[fete].moment.genre ~= "chasse" then
			continue
		end
		etat.joueurs[player] = (etat.joueurs[player] or 0) + 1
		etat.total += 1
		local chasseurs = 0
		for _ in etat.joueurs do
			chasseurs += 1
		end
		if etat.total >= Data.chasseBase + Data.chasseParJoueur * (chasseurs - 1) then
			for chasseur in etat.joueurs do
				payer(chasseur, fete)
			end
		end
	end
end

-- La tenue portée : quelques pièces soudées au personnage, sans collision ni poids.
function FetesPlace.habiller(player: Player)
	local character = player.Character
	local data: any = DataService.get(player)
	if character == nil or data == nil then
		return
	end
	local avant = character:FindFirstChild("TenueFete")
	if avant ~= nil then
		avant:Destroy()
	end
	local _, porte = FetesVie.lire(data)
	local tenue = if porte ~= nil then FetesVie.tenue(porte) else nil
	if tenue == nil then
		return
	end
	local tete = character:FindFirstChild("Head") :: BasePart?
	local torse = (
		character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	) :: BasePart?
	if tete == nil or torse == nil then
		return
	end
	local modeleTenue = Instance.new("Model")
	modeleTenue.Name = "TenueFete"
	for _, forme in Data.formes[tenue.forme] do
		local membre: BasePart = if forme[1] == "tete" then tete else torse
		local cf = CFrame.new(forme[5], forme[6], forme[7])
			* CFrame.Angles(0, 0, math.rad(forme[8]))
		local part = bloc(
			modeleTenue,
			Vector3.new(forme[2], forme[3], forme[4]),
			membre.CFrame * cf,
			rgb(tenue.couleur)
		)
		part.Anchored = false
		part.Massless = true
		part.CanQuery = false
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = membre
		soudure.Part1 = part
		soudure.Parent = part
		if tenue.forme == "lanterne" then
			local light = Instance.new("PointLight")
			light.Color = part.Color
			light.Range = 12
			light.Parent = part
		end
	end
	modeleTenue.Parent = character
end

-- Vrai si le joueur se tient à l'étal d'une ville en fête.
function FetesPlace.pres(player: Player): boolean
	local at = positionDe(player)
	if at == nil then
		return false
	end
	for _, ville in villes do
		if ville.etal ~= nil and (at - ville.etal).Magnitude < MARCHAND then
			return true
		end
	end
	return false
end

local function suivre(player: Player)
	player.CharacterAdded:Connect(function()
		task.delay(1, FetesPlace.habiller, player)
	end)
	task.delay(3, FetesPlace.habiller, player)
end

-- Un pas de la boucle (exposé pour les tests).
function FetesPlace.pas()
	local now = os.time()
	tenirDecor(now)
	tenirMoment(now)
end

function FetesPlace.start()
	if racine ~= nil then
		return
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "FetesSaison"
	dossier.Parent = Workspace
	racine = dossier
	Players.PlayerAdded:Connect(suivre)
	for _, player in Players:GetPlayers() do
		suivre(player)
	end
	task.spawn(function()
		while true do
			local ok, err = pcall(FetesPlace.pas :: any)
			if not ok then
				warn("[RobloxForge] FetesPlace : " .. tostring(err))
			end
			task.wait(PAS)
		end
	end)
end

return FetesPlace
