--!strict
-- Marges de zone sûre (encoche, coins arrondis, barre d'accueil) pour une interface qui occupe tout l'écran
-- (ScreenGui avec IgnoreGuiInset et ScreenInsets = None). Logique pure : l'appelant lit les deux rectangles
-- avec GuiService:GetInsetArea(None) et GuiService:GetInsetArea(DeviceSafeInsets), puis les passe ici.

local SafeInsets = {}

export type Area = { minX: number, minY: number, maxX: number, maxY: number }
export type Insets = { left: number, top: number, right: number, bottom: number }

local NO_INSETS: Insets = { left = 0, top = 0, right = 0, bottom = 0 }

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

local function valid(area: Area?): boolean
	return area ~= nil
		and finite(area.minX)
		and finite(area.minY)
		and finite(area.maxX)
		and finite(area.maxY)
end

-- Distance (en pixels) entre chaque bord de l'écran entier (`full`) et le bord de la zone sûre (`safe`).
-- Une zone absente ou non finie, ou une zone sûre qui déborde de l'écran, donne 0 : jamais de marge négative.
function SafeInsets.compute(full: Area?, safe: Area?): Insets
	if not valid(full) or not valid(safe) then
		return table.clone(NO_INSETS)
	end
	local screen = full :: Area
	local inside = safe :: Area
	return {
		left = math.max(0, inside.minX - screen.minX),
		top = math.max(0, inside.minY - screen.minY),
		right = math.max(0, screen.maxX - inside.maxX),
		bottom = math.max(0, screen.maxY - inside.maxY),
	}
end

-- Lit les marges auprès de GuiService (passé en paramètre pour rester testable). GetInsetArea peut manquer
-- ou échouer selon la plateforme : dans ce cas, aucune marge.
function SafeInsets.read(guiService: any, noneEnum: any, safeEnum: any): Insets
	local ok, full, safe = pcall(function()
		return guiService:GetInsetArea(noneEnum), guiService:GetInsetArea(safeEnum)
	end)
	if not ok or full == nil or safe == nil then
		return table.clone(NO_INSETS)
	end
	local function area(rect: any): Area
		return { minX = rect.Min.X, minY = rect.Min.Y, maxX = rect.Max.X, maxY = rect.Max.Y }
	end
	return SafeInsets.compute(area(full), area(safe))
end

-- Marge d'un côté : au moins `base` pixels (confort visuel), et jamais moins que la zone sûre plus `gap`.
function SafeInsets.margin(inset: number, base: number, gap: number): number
	return math.max(base, math.max(0, inset) + gap)
end

return SafeInsets
