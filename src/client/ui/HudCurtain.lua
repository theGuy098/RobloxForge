--!strict
-- Le rideau : une fenêtre ouverte (page, carte, dialogue, réglages, message d'or) masque l'écran de jeu, et la refermer
-- le rend tel quel. Une seule règle pour tout l'écran ; chaque barre inscrit son ScreenGui avec `HudCurtain.add`.
-- La roue du menu n'est pas une fenêtre : les barres du bas se montrent avec elle (HudVisibility).

local RunService = game:GetService("RunService")

local PageManager = require(script.Parent.PageManager)

local HudCurtain = {}

local MENU = "menu"

local screens: { ScreenGui } = {}
local covers: { [string]: true } = {}
local listeners: { (covered: boolean) -> () } = {}
local covered = false
local connection: RBXScriptConnection? = nil

-- Vrai tant qu'une fenêtre occupe l'écran.
function HudCurtain.covered(): boolean
	local id = PageManager.current()
	return (id ~= nil and id ~= MENU) or next(covers) ~= nil
end

local function step()
	local now = HudCurtain.covered()
	if now == covered then
		return
	end
	covered = now
	for _, screen in screens do
		screen.Enabled = not now
	end
	for _, callback in listeners do
		callback(now)
	end
end

local function watch()
	if connection == nil then
		connection = RunService.Heartbeat:Connect(step)
	end
end

-- Inscrit un écran de jeu entier.
function HudCurtain.add(screen: ScreenGui)
	table.insert(screens, screen)
	screen.Enabled = not covered
	watch()
end

-- Prévient à chaque changement (écran partagé entre une barre et une fenêtre : la minimap et la carte).
function HudCurtain.onChange(callback: (covered: boolean) -> ())
	table.insert(listeners, callback)
	watch()
end

-- Fenêtre qui ne prend ni la souris ni les commandes (message d'or sans choix) : masque quand même l'écran de jeu.
function HudCurtain.cover(name: string, on: boolean)
	if on then
		covers[name] = true
	else
		covers[name] = nil
	end
	watch()
end

-- Le combat s'annonce ici (CombatPulse) : un écran de la balade peut s'effacer sans charger le code du combat.
local combat: (() -> boolean)? = nil

function HudCurtain.watchCombat(active: () -> boolean)
	combat = active
end

function HudCurtain.inCombat(): boolean
	return combat ~= nil and combat()
end

return HudCurtain
