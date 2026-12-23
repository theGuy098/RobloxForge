--!strict
-- Entrées de catalogue de la faune (WildlifeData) : une par espèce, calculées à partir de ses données, jamais
-- écrites à la main. Sans elles, un animal resterait « Generique » : ni foulées de quadrupède, ni vol, ni fuite ni
-- gestes (data/monstres/gestes_animaux). `bete` -> Quadrupede ; `volant` -> Volant.
-- Fusionné dans catalogue.lua (voir sa dernière ligne et tools/lune/generer_catalogue).

local Types = require("./types")
local WildlifeData = require("../WildlifeData")

type MonstreDef = Types.MonstreDef

local CatalogueFaune = {}

-- Vitesses en studs par seconde : celles du profil de monstre par défaut (data/MonsterAIData), que ces animaux
-- avaient déjà tant qu'ils n'avaient pas d'entrée. La fuite utilise la vitesse `run` de WildlifeData, côté serveur.
local VITESSE_MARCHE = 4
local VITESSE_COURSE = 12
-- Cadence de la marche (1 = celle d'un monstre moyen) : les grands animaux ont des foulées plus lentes.
local CADENCE_MAX = 1.15
local CADENCE_MIN = 0.7
local CADENCE_PAR_STUD = 0.04 -- baisse de cadence par stud de taille
-- Amplitude des foulées : un animal de proie bondit plus qu'il ne frappe.
local AMPLITUDE = 0.95
-- Valeurs de repli d'une attaque : la faune n'attaque que si elle se défend (WildlifeData.defends).
local M1_DEFAUT = { portee = "Contact", membre = "Tete", coups = 1, cadenceKey = "normale" }
local CHARGE_DEFAUT = { longueur = 6, preparation = 0.9 }
local CONE_DEFAUT = { angle = 60, portee = 5, preparation = 0.9 }

function CatalogueFaune.morphotype(
	espece: { silhouette: string, flying: boolean }
): Types.Morphotype
	return if espece.flying or espece.silhouette == "volant" then "Volant" else "Quadrupede"
end

function CatalogueFaune.construire(): { [string]: MonstreDef }
	local sortie: { [string]: MonstreDef } = {}
	for _, espece in WildlifeData.species do
		local taille: number = espece.size
		sortie[espece.id] = {
			id = espece.id,
			morphotype = CatalogueFaune.morphotype(espece :: any),
			apparence = espece.id,
			taille = taille,
			vitesseMarche = VITESSE_MARCHE,
			vitesseCourse = VITESSE_COURSE,
			animParams = {
				vitesse = math.clamp(
					CADENCE_MAX - taille * CADENCE_PAR_STUD,
					CADENCE_MIN,
					CADENCE_MAX
				),
				amplitude = AMPLITUDE,
				posture = 0,
			},
			m1 = table.clone(M1_DEFAUT) :: any,
			charge = table.clone(CHARGE_DEFAUT),
			cone = table.clone(CONE_DEFAUT),
		}
	end
	return sortie
end

return CatalogueFaune
