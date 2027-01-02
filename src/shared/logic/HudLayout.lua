--!strict
-- Disposition de l'interface permanente sur téléphone en paysage : UNE seule source des positions.
-- Les modules d'interface (CombatHud, SkillBar, Minimap, GuideHud...) lisent leurs emplacements ici, et
-- le test HudLayout.spec échoue si deux éléments permanents se chevauchent sur l'un des écrans types.
-- Logique pure : aucun service Roblox, tout est testable avec Lune.
--
-- Repère : chaque élément est ancré à un bord de la zone utile de son écran (voir `areaOf`) et décalé
-- vers l'intérieur. Les éléments « roblox » (saut, joystick) sont les emplacements que le moteur réserve
-- à ses propres commandes : estimations à vérifier sur appareil, comme TouchLayout.JUMP_RESERVE.

local TouchLayout = require("./TouchLayout")

local HudLayout = {}

export type Rect = { x0: number, y0: number, x1: number, y1: number }

-- `top` : barre supérieure de Roblox ; `left`, `right`, `bottom` : encoche et barre d'accueil de l'appareil.
export type Insets = { top: number, bottom: number, left: number, right: number }

export type Screen = { name: string, width: number, height: number, insets: Insets }

-- permanent : toujours affiché ; roblox : commande du moteur ; transient : s'efface (bandeaux, butin).
export type Group = "permanent" | "roblox" | "transient"

-- core : ScreenGui sous la barre Roblox (CoreUISafeInsets) ; device : encoche seulement (DeviceSafeInsets).
export type InsetKind = "core" | "device"

export type Element = {
	id: string,
	group: Group,
	inset: InsetKind,
	-- 0 : bord gauche, 0.5 : centre (x décale le centre), 1 : bord droit.
	anchorX: number,
	-- 0 : bord haut, 1 : bord bas.
	anchorY: number,
	-- Distance (px) entre le bord d'ancrage de la zone et le bord de l'élément qui lui fait face.
	x: number,
	y: number,
	w: number,
	h: number,
	-- Vrai : cible tactile, au moins MIN_TARGET sur son petit côté.
	interactive: boolean,
}

-- Cible tactile minimale (px), comme Theme.touchSize.
HudLayout.MIN_TARGET = 44

-- Barre supérieure de Roblox sur téléphone (points) : 57 mesurés sur une vraie capture (téléphone de l'utilisateur,
-- 1544 x 720 px pour 814 x 380 points), 58 pour la barre actuelle de Roblox. L'écran réel applique ses propres marges
-- aux ScreenGui (ScreenInsets CoreUISafeInsets, lisibles à l'exécution avec GuiService.TopbarInset) : cette constante
-- ne sert qu'au test de chevauchement. Le simulateur d'appareil de Studio n'émule PAS cette barre (marge 0 mesurée).
HudLayout.TOP_BAR = 58
-- Bords latéraux du ScreenGui sur ce téléphone (points), mesurés sur la même capture.
HudLayout.SIDE_INSET = 27

-- Écrans de référence en paysage. Encoche : 59 px de chaque côté et 21 px en bas, comme les iPhone récents ;
-- le 667 x 375 n'en a pas.
HudLayout.screens = {
	{
		name = "667x375",
		width = 667,
		height = 375,
		insets = { top = HudLayout.TOP_BAR, bottom = 0, left = 0, right = 0 },
	},
	{
		-- Téléphone réel de l'utilisateur (capture 1544 x 720 px) : barre 57-58, bords 27, saut de 69 à 52 du bord.
		name = "814x380",
		width = 814,
		height = 380,
		insets = {
			top = HudLayout.TOP_BAR,
			bottom = 0,
			left = HudLayout.SIDE_INSET,
			right = HudLayout.SIDE_INSET,
		},
	},
	{
		-- Le plus étroit : le plus petit téléphone (667 x 375) avec les bords de 27 mesurés sur le téléphone réel.
		-- Un panneau (guide) qui touche un bouton de combat y est détecté comme un bouton sur un bouton.
		name = "667x375-bords27",
		width = 667,
		height = 375,
		insets = {
			top = HudLayout.TOP_BAR,
			bottom = 0,
			left = HudLayout.SIDE_INSET,
			right = HudLayout.SIDE_INSET,
		},
	},
	{
		name = "852x393",
		width = 852,
		height = 393,
		insets = { top = HudLayout.TOP_BAR, bottom = 21, left = 59, right = 59 },
	},
	{
		name = "932x430",
		width = 932,
		height = 430,
		insets = { top = HudLayout.TOP_BAR, bottom = 21, left = 59, right = 59 },
	},
} :: { Screen }

-- Colonne de gauche : la marque (bouton du menu en rond, placée par TouchLayout.mark), puis la minimap et son
-- intitulé à sa droite.
local MARGIN = 8
local MENU_SIZE = TouchLayout.MARK_SIZE
local MENU_X = 12
local MENU_Y = 12
local MINIMAP_SIZE = 115
local ZONE_LABEL_HEIGHT = 16
-- Minicarte du vrai continent, en haut à droite, sous la barre de Roblox. Elle partage ce coin avec la grappe de combat et
-- s'efface dès que l'arme est en main (ui/CartePageMini) : d'où son groupe « transient ».
local MINICARTE_SIZE = 90
-- 4 px sous la barre : 8 px restent avant le bouton Attaque sur 812 x 375 avec barre d'accueil.
local MINICARTE_TOP = 4
local MINICARTE_LABEL_HEIGHT = 34 -- deux lignes : le nom ne dépasse jamais du rond
-- Le guide de quête occupe la bande du haut, entre la minimap et les compétences de combat.
local GUIDE_X = MENU_X + MENU_SIZE + MARGIN + MINIMAP_SIZE + MARGIN
local GUIDE_WIDTH = 200
local GUIDE_MAX_HEIGHT = 120
-- Roblox : saut (70 px sur petit écran, 20 px du bas) et joystick (estimations).
local JUMP_SIZE = 69 -- diamètre mesuré sur le téléphone réel
local JOYSTICK_SIZE = 120

local function el(
	id: string,
	group: Group,
	inset: InsetKind,
	anchorX: number,
	anchorY: number,
	x: number,
	y: number,
	w: number,
	h: number,
	interactive: boolean
): Element
	return {
		id = id,
		group = group,
		inset = inset,
		anchorX = anchorX,
		anchorY = anchorY,
		x = x,
		y = y,
		w = w,
		h = h,
		interactive = interactive,
	}
end

-- Les boutons de combat : distance du bord droit et du bord bas de la zone sûre (px). La réserve du bas
-- (130 px) laisse le saut de Roblox libre.
local JUMP_RESERVE = 130
-- Barre d'état : 312 px, pour tenir entre le joystick et le saut même sur 667 px de large avec des bords de 27.
local STATUS_WIDTH = 312
-- Roue du menu ouverte : haut de la barre d'état, dans la bande de Roblox (px).
HudLayout.STATUS_RAISED_Y = 3
type CombatSpec = { id: string, fromRight: number, fromBottom: number, size: number }
local COMBAT: { CombatSpec } = {
	-- Grappe en trois colonnes, collée au bord droit : Attaque en bas à droite, l'Ultime juste au-dessus
	-- d'elle ; Esquive puis la compétence 1 ; Garde puis la compétence 2. Elle tient en 204 px de large
	-- (254 avant) et laisse libre le centre de l'écran.
	{ id = "attack", fromRight = 12, fromBottom = JUMP_RESERVE, size = 64 },
	{ id = "ultimate", fromRight = 13, fromBottom = JUMP_RESERVE + 72, size = 62 },
	{ id = "dodge", fromRight = 84, fromBottom = JUMP_RESERVE, size = 56 },
	{ id = "skill1", fromRight = 84, fromBottom = JUMP_RESERVE + 64, size = 56 },
	{ id = "guard", fromRight = 148, fromBottom = JUMP_RESERVE, size = 56 },
	{ id = "skill2", fromRight = 148, fromBottom = JUMP_RESERVE + 64, size = 56 },
}

-- Barre de compétences : 4 cases de 56 px et 3 écarts de 8 px.
HudLayout.SKILL_SIDE = 56
HudLayout.SKILL_GAP = 8
-- Capacités d'armure : 3 cases de 48 px de haut, mêmes écarts ; 64 px de large pour qu'aucun mot de leur nom ne soit
-- coupé (« Bénédiction » demande 60 px à 12 points).
HudLayout.ARMOR_SIDE = 48
HudLayout.ARMOR_WIDTH = 64

local list: { Element } = {
	el("menu", "permanent", "core", 0, 0, MENU_X, MENU_Y, MENU_SIZE, MENU_SIZE, true),
	el(
		"minimap",
		"permanent",
		"core",
		0,
		0,
		MENU_X + MENU_SIZE + MARGIN,
		MARGIN,
		MINIMAP_SIZE,
		MINIMAP_SIZE,
		true
	),
	el(
		"zone_label",
		"permanent",
		"core",
		0,
		0,
		MENU_X + MENU_SIZE + MARGIN,
		MARGIN + MINIMAP_SIZE + 2,
		MINIMAP_SIZE,
		ZONE_LABEL_HEIGHT,
		false
	),
	el(
		"minicarte",
		"transient",
		"core",
		1,
		0,
		MARGIN,
		MINICARTE_TOP,
		MINICARTE_SIZE,
		MINICARTE_SIZE,
		true
	),
	-- Le nom à gauche du rond : dessous, il passait sur le bouton Attaque des petits écrans (640 x 360).
	el(
		"minicarte_nom",
		"transient",
		"core",
		1,
		0,
		MARGIN + MINICARTE_SIZE + 4,
		MINICARTE_TOP,
		MINICARTE_SIZE,
		MINICARTE_LABEL_HEIGHT,
		false
	),
	el("guide", "permanent", "core", 0, 0, GUIDE_X, MARGIN, GUIDE_WIDTH, GUIDE_MAX_HEIGHT, false),
	el(
		"skillbar",
		"permanent",
		"core",
		0.5,
		1,
		0,
		66,
		HudLayout.SKILL_SIDE * 4 + HudLayout.SKILL_GAP * 3,
		HudLayout.SKILL_SIDE,
		true
	),
	el(
		"armorbar",
		"permanent",
		"core",
		0.5,
		1,
		-- Décalée vers la gauche : 8 px libres avant la garde, même sur 667 px de large avec des bords de 27.
		-10,
		-- Juste au-dessus des compétences : 66 + 56, plus l'écart entre deux cibles.
		66 + HudLayout.SKILL_SIDE + HudLayout.SKILL_GAP,
		HudLayout.ARMOR_WIDTH * 3 + HudLayout.SKILL_GAP * 2,
		HudLayout.ARMOR_SIDE,
		true
	),
	-- Monter et descendre (MountController, drapeau mounts) : à gauche, entre le menu et la jauge de danger (Hazard).
	el("mount", "permanent", "core", 0, 0, 12, 87, 58, 48, true),
	-- Trajet en cours (VoyageController, drapeau voyage) : la bande du guide, qu'il remplace le temps du voyage.
	el("voyage", "transient", "core", 0, 0, GUIDE_X - 4, 4, 240, 44, true),
	el("status", "permanent", "device", 0.5, 1, 0, 8, STATUS_WIDTH, 52, false),
	el("jump", "roblox", "device", 1, 1, 25, 20, JUMP_SIZE, JUMP_SIZE, true),
	el("joystick", "roblox", "device", 0, 1, 30, 20, JOYSTICK_SIZE, JOYSTICK_SIZE, true),
}
for _, spec in COMBAT do
	table.insert(
		list,
		el(
			spec.id,
			"permanent",
			"device",
			1,
			1,
			spec.fromRight,
			spec.fromBottom,
			spec.size,
			spec.size,
			true
		)
	)
end

HudLayout.elements = list

-- Bande centrale réservée aux bandeaux transitoires (boss, évènement, indice) : de la fin du guide au
-- début des boutons de combat. Les transitoires y partagent la même voie et masquent le guide.
HudLayout.band = { left = GUIDE_X, width = GUIDE_WIDTH, top = MARGIN }
-- Attributs du joueur posés par les bandeaux transitoires ; le guide s'efface tant que l'un est vrai.
HudLayout.BANNER_ATTRIBUTES = {
	"AvisVisible",
	"BossBarVisible",
	"AssautVisible",
	"LootVisible",
	"WorldEventVisible",
	"TutorialHintVisible",
	"HazardVisible",
	"RiftVisible",
	"VoyageVisible",
}
-- Butin : il partage la bande, sous la barre du boss. Hauteur de cette barre, et d'une ligne qui passe sur deux rangs.
HudLayout.BOSS_BAR_HEIGHT = 44
HudLayout.LOOT_LINE = 38
function HudLayout.lootTop(boss: boolean): number
	return HudLayout.band.top + (if boss then HudLayout.BOSS_BAR_HEIGHT + MARGIN else 0)
end
-- Hauteur libre (px) pour le butin dans un écran d'interface de hauteur `height` : jusqu'aux capacités d'armure, et
-- toujours au moins une ligne.
function HudLayout.lootRoom(height: number, boss: boolean): number
	local armorTop = height - 66 - HudLayout.SKILL_SIDE - HudLayout.SKILL_GAP - HudLayout.ARMOR_SIDE
	return math.max(HudLayout.LOOT_LINE, armorTop - MARGIN - HudLayout.lootTop(boss))
end
-- Vrai si un bandeau plus important que `name` occupe déjà la bande (ordre de BANNER_ATTRIBUTES).
function HudLayout.outranked(name: string, isOn: (string) -> boolean): boolean
	for _, other in HudLayout.BANNER_ATTRIBUTES do
		if other == name then
			return false
		elseif isOn(other) then
			return true
		end
	end
	return false
end
-- Attribut posé par le menu latéral ouvert ; minimap, intitulé de zone et guide s'effacent.
HudLayout.DRAWER_ATTRIBUTE = "MenuDrawerOpen"

local byId: { [string]: Element } = {}
for _, element in list do
	byId[element.id] = element
end

function HudLayout.get(id: string): Element
	local found = byId[id]
	assert(found ~= nil, "élément de disposition inconnu : " .. id)
	return found
end

-- Zone utile d'un écran pour un genre de ScreenGui.
function HudLayout.areaOf(screen: Screen, inset: InsetKind): Rect
	local insets = screen.insets
	return {
		x0 = insets.left,
		y0 = if inset == "core" then insets.top else 0,
		x1 = screen.width - insets.right,
		y1 = screen.height - insets.bottom,
	}
end

-- Rectangle de l'élément dans le repère de l'écran (pixels depuis l'angle haut gauche).
function HudLayout.rect(screen: Screen, element: Element): Rect
	local area = HudLayout.areaOf(screen, element.inset)
	local x0: number
	if element.anchorX == 0 then
		x0 = area.x0 + element.x
	elseif element.anchorX == 1 then
		x0 = area.x1 - element.x - element.w
	else
		x0 = (area.x0 + area.x1) / 2 + element.x - element.w / 2
	end
	local y0 = if element.anchorY == 0 then area.y0 + element.y else area.y1 - element.y - element.h
	return { x0 = x0, y0 = y0, x1 = x0 + element.w, y1 = y0 + element.h }
end

-- Deux rectangles se chevauchent s'ils partagent une surface (des bords qui se touchent ne comptent pas).
function HudLayout.overlaps(a: Rect, b: Rect): boolean
	return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
end

-- Éléments d'un groupe, dans l'ordre de la table.
function HudLayout.ofGroup(group: Group): { Element }
	local out: { Element } = {}
	for _, element in list do
		if element.group == group then
			table.insert(out, element)
		end
	end
	return out
end

-- Paires d'éléments (permanents et du moteur) qui se chevauchent sur un écran : liste vide = disposition juste.
function HudLayout.conflicts(screen: Screen): { { string } }
	local found: { { string } } = {}
	local fixed: { Element } = {}
	for _, element in list do
		if element.group ~= "transient" then
			table.insert(fixed, element)
		end
	end
	for i = 1, #fixed do
		local a = HudLayout.rect(screen, fixed[i])
		for j = i + 1, #fixed do
			if HudLayout.overlaps(a, HudLayout.rect(screen, fixed[j])) then
				table.insert(found, { fixed[i].id, fixed[j].id })
			end
		end
	end
	return found
end

-- Valeurs de positionnement pour un objet d'interface : (ancre x, ancre y, échelle x, décalage x,
-- échelle y, décalage y). L'appelant en fait un AnchorPoint et un UDim2.
function HudLayout.placement(element: Element): (number, number, number, number, number, number)
	local offsetX = if element.anchorX == 1 then -element.x else element.x
	local offsetY = if element.anchorY == 1 then -element.y else element.y
	return element.anchorX, element.anchorY, element.anchorX, offsetX, element.anchorY, offsetY
end

-- Styles des boutons tactiles : états prêt, pressé, en recharge, indisponible. Couleurs en RVB 0-255, celles de la
-- nuit de ui/Palette (papier, bois, encre) : ce module reste pur et ne lit pas le dossier client.
HudLayout.style = {
	face = { 28, 23, 19 },
	-- Plus opaque qu'avant (0,45) : lisible sur un ciel clair et sur l'herbe.
	faceTransparency = 0.25,
	-- Enfoncé : le fond se réchauffe et se renforce, le contour passe à l'or.
	pressedFace = { 72, 56, 42 },
	pressedTransparency = 0.05,
	pressedScale = 0.92,
	caption = { 251, 247, 238 },
	-- Voile de recharge (noir) et sa transparence.
	shade = { 0, 0, 0 },
	shadeTransparency = 0.35,
	-- Indisponible (énergie ou niveau) : voile entier plus léger, nom en gris clair, contour grisé.
	unavailableTransparency = 0.5,
	unavailableCaption = { 200, 196, 188 },
	unavailableStroke = { 150, 142, 130 },
	pressedStroke = { 255, 214, 120 },
	-- Fonds sur lesquels le texte doit rester lisible : ciel clair, nuage, herbe claire.
	backgrounds = {
		sky = { 190, 220, 250 },
		cloud = { 255, 255, 255 },
		grass = { 130, 180, 90 },
	},
}

local function channel(value: number): number
	local v = value / 255
	return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
end

-- Luminance relative WCAG d'une couleur RVB 0-255.
function HudLayout.luminance(rgb: { number }): number
	return 0.2126 * channel(rgb[1]) + 0.7152 * channel(rgb[2]) + 0.0722 * channel(rgb[3])
end

-- Rapport de contraste WCAG entre deux couleurs.
function HudLayout.contrast(a: { number }, b: { number }): number
	local la, lb = HudLayout.luminance(a), HudLayout.luminance(b)
	local hi, lo = math.max(la, lb), math.min(la, lb)
	return (hi + 0.05) / (lo + 0.05)
end

-- Couleur obtenue en posant `top` (transparence `transparency`) sur `back`.
function HudLayout.composite(top: { number }, transparency: number, back: { number }): { number }
	local a = 1 - transparency
	return {
		top[1] * a + back[1] * (1 - a),
		top[2] * a + back[2] * (1 - a),
		top[3] * a + back[3] * (1 - a),
	}
end

return HudLayout
