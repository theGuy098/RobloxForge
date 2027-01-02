--!strict
-- Horizon lointain : trois plans de crêtes autour du joueur, là où le terrain n'est plus chargé. On voit depuis le Val
-- d'Aube les montagnes où l'on ira, et jamais le vide au bout du sol.
-- Rien n'est simulé : des blocs et des coins ancrés, sans collision ni ombre, propres à ce client. Leur forme vient de
-- la carte (logic/Horizon) et n'est recalculée que lorsque le joueur a marché ; leur teinte suit l'Atmosphere.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Horizon = require(Shared.logic.Horizon)

type Anneau = {
	de: number, -- tranche de distances vraies que ce plan résume (studs)
	a: number,
	rayon: number, -- où il est dessiné : au-delà du terrain chargé, assez près pour ne pas être coupé (studs)
	brume: number, -- part de la couleur de l'air
	teinte: Color3,
}

local SECTEURS = 72 -- 5 degrés chacun
local ANNEAUX: { Anneau } = {
	{ de = 1150, a = 3400, rayon = 1250, brume = 0.2, teinte = Color3.fromRGB(86, 108, 80) },
	{ de = 3400, a = 9500, rayon = 1650, brume = 0.45, teinte = Color3.fromRGB(94, 110, 112) },
	{ de = 9500, a = 32000, rayon = 2100, brume = 0.68, teinte = Color3.fromRGB(112, 126, 146) },
}
local NEIGE = Color3.fromRGB(226, 232, 240)
local NEIGE_DE, NEIGE_A = 950, 1600 -- altitude des crêtes qui blanchissent (studs)
local RELIEF = 1.18 -- crêtes un peu relevées : à travers la brume, l'oeil attend plus haut que la vérité
local SOUS = 900 -- profondeur du mur sous le regard (studs) : il ferme le vide au pied de l'horizon
local EPAISSEUR = 8
local MARCHE = 160 -- distance parcourue avant de recalculer les crêtes (studs)
local MONTEE = 45 -- pareil en hauteur
local FONDU = 1.2 -- durée du passage d'une forme à la suivante (secondes)
local SUIVI = 1 / 20 -- l'horizon suit la caméra vingt fois par seconde
local PAR_PAS = 5 -- secteurs lus à chaque passage : un tour d'horizon prend moins d'une seconde
local TEINTE = 1 -- secondes entre deux accords de couleur

local HorizonController = {}

local connection: RBXScriptConnection? = nil
local dossier: Folder? = nil
local lecteur: Horizon.Lecteur? = nil
local pieces: { BasePart } = {} -- par secteur et par anneau : bloc, puis coin
local cadres: { CFrame } = {}
local hauteurs: { { number } } = {} -- crêtes affichées, par anneau (studs au-dessus de l'oeil)
local cibles: { { number } } = {}
local neiges: { { number } } = {}
local vues: { Horizon.Crete } = {}
local vu: Vector3? = nil -- d'où l'on a regardé la dernière fois
local pose: Vector3? = nil -- d'où les pièces ont été posées la dernière fois
local secteur = 0 -- secteur en cours de lecture, 0 quand rien n'est en cours
local depuisSuivi, depuisTeinte, fondu, plan = 0, 0, 0, 1

local function nouvellePiece(classe: string, parent: Instance): BasePart
	local p = Instance.new(classe) :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0
	p.Size = Vector3.new(EPAISSEUR, 10, 10)
	p.Parent = parent
	return p
end

-- Secteur `s` de l'anneau `n` : un bloc jusqu'à la crête la plus basse des deux bords, un coin pour la pente.
local function former(n: number, s: number)
	local anneau = ANNEAUX[n]
	local a0 = (s - 1) / SECTEURS * 2 * math.pi
	local a1 = s / SECTEURS * 2 * math.pi
	local h0, h1 = hauteurs[n][s], hauteurs[n][s % SECTEURS + 1]
	local r = anneau.rayon
	local p0 = Vector3.new(math.sin(a0) * r, 0, -math.cos(a0) * r)
	local p1 = Vector3.new(math.sin(a1) * r, 0, -math.cos(a1) * r)
	local milieu, corde = (p0 + p1) / 2, (p1 - p0).Magnitude + 4
	local bas, saut = math.min(h0, h1), math.max(math.abs(h1 - h0), 0.05)
	local index = ((n - 1) * SECTEURS + s - 1) * 2 + 1
	-- Repère : Z le long de la corde, X vers l'extérieur.
	local face = CFrame.lookAt(milieu, p1)
	local bloc, coin = pieces[index], pieces[index + 1]
	bloc.Size = Vector3.new(EPAISSEUR, bas + SOUS, corde)
	cadres[index] = face * CFrame.new(0, (bas - SOUS) / 2, 0)
	coin.Size = Vector3.new(EPAISSEUR, saut, corde)
	-- Un WedgePart monte vers son +Z : retourné si la crête la plus haute est du côté de p1 (-Z du repère).
	local sens = if h1 > h0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	cadres[index + 1] = face * CFrame.new(0, bas + saut / 2, 0) * sens
end

-- Fin d'un tour d'horizon : les crêtes vues deviennent les formes à atteindre.
local function viser()
	for n, crete in vues do
		for s = 1, SECTEURS do
			local pente = crete.pente[s]
			cibles[n][s] = math.max(if pente > 0 then pente * RELIEF else pente, -0.4)
				* ANNEAUX[n].rayon
			neiges[n][s] = math.clamp((crete.sommet[s] - NEIGE_DE) / (NEIGE_A - NEIGE_DE), 0, 1)
		end
	end
	fondu = FONDU
end

local function regarder(s: number)
	local oeil = vu :: Vector3
	local l = lecteur :: Horizon.Lecteur
	Horizon.secteur(l, oeil.X, oeil.Y, oeil.Z, s, SECTEURS, ANNEAUX :: any, vues)
end

local function teindre()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local air = if atmosphere then atmosphere.Color else Lighting.FogColor
	for n, anneau in ANNEAUX do
		local base = anneau.teinte:Lerp(air, anneau.brume)
		local blanc = NEIGE:Lerp(air, anneau.brume)
		for s = 1, SECTEURS do
			local index = ((n - 1) * SECTEURS + s - 1) * 2 + 1
			local neige = math.max(neiges[n][s], neiges[n][s % SECTEURS + 1])
			pieces[index].Color = base:Lerp(blanc, neige * 0.35)
			pieces[index + 1].Color = base:Lerp(blanc, neige * 0.8)
		end
	end
end

local function battre(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	depuisSuivi += dt
	depuisTeinte += dt
	if depuisSuivi < SUIVI then
		return
	end
	local pas = depuisSuivi
	depuisSuivi = 0
	local oeil = camera.CFrame.Position
	local avant = vu
	if not avant then
		vu = oeil
		for s = 1, SECTEURS do
			regarder(s)
		end
		viser()
		for n in ANNEAUX do
			hauteurs[n] = table.clone(cibles[n])
		end
	elseif secteur > 0 then
		for _ = 1, PAR_PAS do
			regarder(secteur)
			secteur = (secteur + 1) % (SECTEURS + 1)
			if secteur == 0 then
				viser()
				break
			end
		end
	elseif
		fondu <= 0
		and (
			(Vector3.new(oeil.X, 0, oeil.Z) - Vector3.new(avant.X, 0, avant.Z)).Magnitude
				> MARCHE
			or math.abs(oeil.Y - avant.Y) > MONTEE
		)
	then
		vu = oeil
		secteur = 1
	end
	local reforme = fondu > 0
	if fondu > 0 then
		local part = math.min(pas / fondu, 1)
		for n in ANNEAUX do
			for s = 1, SECTEURS do
				hauteurs[n][s] += (cibles[n][s] - hauteurs[n][s]) * part
			end
		end
		fondu -= pas
		if fondu <= 0 or not avant then
			for n in ANNEAUX do
				for s = 1, SECTEURS do
					former(n, s)
				end
			end
		else
			-- Un plan par passage : la forme bouge lentement, personne ne voit l'alternance.
			plan = plan % #ANNEAUX + 1
			for s = 1, SECTEURS do
				former(plan, s)
			end
		end
	end
	if depuisTeinte >= TEINTE then
		depuisTeinte = 0
		teindre()
	end
	-- Caméra immobile et crêtes inchangées : les pièces sont déjà à leur place (216 à déplacer sinon, 20 fois par seconde).
	if not reforme and pose == oeil then
		return
	end
	pose = oeil
	local places = table.create(#cadres)
	for index, cadre in cadres do
		places[index] = cadre + oeil
	end
	Workspace:BulkMoveTo(pieces, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function HorizonController.start()
	if connection then
		return
	end
	lecteur = Horizon.new(require(Shared.data.carte.Horizon) :: any)
	local parent = Instance.new("Folder")
	parent.Name = "Horizon"
	for n in ANNEAUX do
		cibles[n] = table.create(SECTEURS, 0)
		hauteurs[n] = table.create(SECTEURS, 0)
		neiges[n] = table.create(SECTEURS, 0)
		for _ = 1, SECTEURS do
			table.insert(pieces, nouvellePiece("Part", parent))
			table.insert(pieces, nouvellePiece("WedgePart", parent))
		end
	end
	parent.Parent = Workspace
	dossier = parent
	vues = Horizon.cretes(SECTEURS, ANNEAUX :: any)
	vu, pose, secteur, fondu, depuisSuivi, depuisTeinte = nil, nil, 0, 0, SUIVI, TEINTE
	connection = RunService.RenderStepped:Connect(battre)
end

function HorizonController.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	table.clear(pieces)
	table.clear(cadres)
	lecteur = nil
end

return HorizonController
