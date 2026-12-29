--!strict
-- La marque visible sur l'avant-bras gauche des joueurs : six dessins selon le niveau (logic/MarqueDessin). Éteinte,
-- c'est une cicatrice d'or ; à l'ouverture du menu, la lumière court du poignet au coude.
-- Pièces locales soudées au bras, sans collision ni requête. Le palier des autres vient de l'attribut `PalierMarque`,
-- posé par GestureService. Drapeau : `marqueAvantBras`.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MarqueDessin = require(Shared.logic.MarqueDessin)
local Theme = require(script.Parent.Parent.ui.Theme)
local State = require(script.Parent.State)

local MarqueBras = {}

MarqueBras.ATTRIBUT = "PalierMarque"
local DOSSIER = "MarqueBras"
-- Au-delà, le dessin ne se voit plus sur un téléphone ; et jamais plus de quelques joueurs à la fois (environ 30 pièces
-- par bras au dernier palier).
local PORTEE, VOISINS = 45, 6
local PERIODE = 1

type Dessin = {
	bras: BasePart,
	taille: Vector3,
	palier: number,
	dossier: Folder,
	traits: { { part: Part, v: number } },
	k: number,
}

local dessins: { [Model]: Dessin } = {}
local demarre = false

local CICATRICE = Theme.gold.core:Lerp(Color3.new(0, 0, 0), 0.38)

local function retirer(corps: Model)
	local dessin = dessins[corps]
	if dessin ~= nil then
		dessins[corps] = nil
		dessin.dossier:Destroy()
	end
end

local function colorer(dessin: Dessin, k: number)
	dessin.k = k
	for _, trait in dessin.traits do
		trait.part.Color = CICATRICE:Lerp(Theme.object.markCore, MarqueDessin.eclat(trait.v, k))
	end
end

local function dessiner(corps: Model, palier: number)
	local bras = corps:FindFirstChild("LeftLowerArm")
	if bras == nil or not bras:IsA("BasePart") then
		return
	end
	local deja = dessins[corps]
	if deja ~= nil then
		if
			deja.bras == bras
			and deja.taille == bras.Size
			and deja.palier == palier
			and deja.dossier.Parent == corps
		then
			return
		end
		retirer(corps)
	end
	local dossier = Instance.new("Folder")
	dossier.Name = DOSSIER
	local traits: { { part: Part, v: number } } = {}
	for _, piece in MarqueDessin.pieces(palier, bras.Size :: any) do
		local part = Instance.new("Part")
		part.Name = "Trait"
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Massless = true
		part.Material = Enum.Material.Neon
		part.Size = piece.taille :: any
		local soudure = Instance.new("Weld")
		soudure.Part0 = bras
		soudure.Part1 = part
		soudure.C0 = CFrame.new(piece.pos :: any) * CFrame.Angles(0, 0, piece.tourne)
		soudure.Parent = part
		part.Parent = dossier
		table.insert(traits, { part = part, v = piece.v })
	end
	dossier.Parent = corps
	local dessin: Dessin = {
		bras = bras,
		taille = bras.Size,
		palier = palier,
		dossier = dossier,
		traits = traits,
		k = 0,
	}
	dessins[corps] = dessin
	colorer(dessin, 0)
end

local function palierDe(joueur: Player): number?
	if joueur == Players.LocalPlayer and State.player ~= nil then
		return MarqueDessin.palier(State.player.level)
	end
	local lu = joueur:GetAttribute(MarqueBras.ATTRIBUT)
	return if type(lu) == "number"
		then math.clamp(math.floor(lu), 1, #MarqueDessin.NIVEAUX)
		else nil
end

local function rafraichir()
	local moi = Players.LocalPlayer.Character
	local ici = if moi ~= nil and moi.PrimaryPart ~= nil then moi.PrimaryPart.Position else nil
	local proches: { { corps: Model, palier: number, distance: number } } = {}
	for _, joueur in Players:GetPlayers() do
		local corps = joueur.Character
		local palier = palierDe(joueur)
		local racine = if corps ~= nil then corps.PrimaryPart else nil
		if corps ~= nil and palier ~= nil and racine ~= nil and ici ~= nil then
			local distance = if corps == moi then 0 else (racine.Position - ici).Magnitude
			if distance <= PORTEE then
				table.insert(proches, { corps = corps, palier = palier, distance = distance })
			end
		end
	end
	table.sort(proches, function(a, b)
		return a.distance < b.distance
	end)
	local gardes: { [Model]: boolean } = {}
	for rang, voisin in proches do
		if rang <= VOISINS + 1 then
			gardes[voisin.corps] = true
			dessiner(voisin.corps, voisin.palier)
		end
	end
	for corps in table.clone(dessins) do
		if not gardes[corps] then
			retirer(corps)
		end
	end
end

-- Lumière de la marque : 0 cicatrice, 1 allumée jusqu'au coude.
function MarqueBras.allumer(corps: Model, k: number)
	local dessin = dessins[corps]
	if dessin ~= nil and dessin.k ~= k then
		colorer(dessin, k)
	end
end

function MarqueBras.start()
	if demarre then
		return
	end
	demarre = true
	task.spawn(function()
		while true do
			local ok, message = pcall(rafraichir :: () -> any)
			if not ok then
				warn(`[RobloxForge] MarqueBras : {message}`)
				return
			end
			task.wait(PERIODE)
		end
	end)
end

return MarqueBras
