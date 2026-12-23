-- Essai de distinction d'un boss SANS pièce ajoutée : de gauche à droite, l'espèce normale, le boss à l'échelle seule
-- (ce que le jeu faisait), le boss avec proportions + buste penché, le même avec le contour chaud (Highlight unique).
-- Mêmes constantes que MonsterVisuals (BOSS_PROPORTIONS, BOSS_PENCHE, BOSS_CONTOUR_*). Crée Workspace._Test_monstres
-- (détruit par `nettoyer = true`). Renvoie les mesures. Verrou Studio requis.
local ESPECE = "naufrage_errant"
local ECHELLE_BOSS = 1.8 -- 9,4 / 5,2 : taille du boss sur celle de l'espèce, dans le bestiaire
local PROPORTIONS = Vector3.new(1.18, 0.92, 1.12)
local PENCHE = 0.08
local CONTOUR = Color3.fromRGB(255, 170, 60)
local CONTOUR_TRANSPARENCE = 0.4
local Y0 = 800
local RS = game:GetService("ReplicatedStorage")
local source = game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator
local copie = source:Clone()
copie.Parent = source.Parent
local ModelAnimator = require(copie)
copie:Destroy()

local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace
local sol = Instance.new("Part")
sol.Anchored, sol.CanCollide, sol.CanQuery, sol.CanTouch = true, false, false, false
sol.Size = Vector3.new(120, 1, 60)
sol.Position = Vector3.new(0, Y0 - 0.5, 0)
sol.Color = Color3.fromRGB(110, 120, 95)
sol.Material = Enum.Material.Grass
sol.Parent = root

local function poser(modele, x, echelle, penche, contour)
	modele.Parent = root
	if echelle ~= 1 then
		modele:ScaleTo(modele:GetScale() * echelle)
	end
	local rig = ModelAnimator.new(modele)
	local pose = if penche then { Racine = { rx = -PENCHE } } else {}
	local ech = if penche then { x = PROPORTIONS.X, y = PROPORTIONS.Y, z = PROPORTIONS.Z } else nil
	ModelAnimator.colle(rig, Y0, true)
	ModelAnimator.apply(rig, CFrame.new(x, Y0, 0), pose, ech)
	for _ = 1, 6 do
		ModelAnimator.colle(rig, Y0, true)
		ModelAnimator.apply(rig, CFrame.new(x, Y0, 0), pose, ech)
	end
	if contour then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = CONTOUR
		h.OutlineTransparency = CONTOUR_TRANSPARENCE
		h.Adornee = modele
		h.Parent = modele
	end
	local taille = modele:GetExtentsSize()
	return string.format("x=%.0f taille %.1f x %.1f x %.1f", x, taille.X, taille.Y, taille.Z)
end

local mv = RS.MonsterVisuals
local mesures = {}
table.insert(mesures, "normal " .. poser(mv[ESPECE]:Clone(), -24, 1, false, false))
table.insert(
	mesures,
	"boss echelle seule " .. poser(mv[ESPECE]:Clone(), -8, ECHELLE_BOSS, false, false)
)
table.insert(
	mesures,
	"boss proportions+penche " .. poser(mv[ESPECE]:Clone(), 8, ECHELLE_BOSS, true, false)
)
table.insert(mesures, "boss + contour " .. poser(mv[ESPECE]:Clone(), 24, ECHELLE_BOSS, true, true))
return table.concat(mesures, "\n")
