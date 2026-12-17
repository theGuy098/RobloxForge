--!strict
-- Contrats communs des monstres (document « PNJ et monstres », §12).
-- Ce module ne contient que des types ; chaque système les respecte.

export type Morphotype =
	"Bipede"
	| "BipedeBestial"
	| "Quadrupede"
	| "Hexapode"
	| "Octopode"
	| "Crustace"
	| "Serpentiforme"
	| "Amorphe"
	| "Volant"
	| "Flottant"
	| "Massif"

export type PorteeM1 = "Contact" | "Melee" | "Allonge" | "Distance"

export type MembreAttaque =
	"Morsure"
	| "Griffe"
	| "Pince"
	| "Queue"
	| "Tete"
	| "Ecrasement"
	| "ArmeTenue"
	| "Tir"
	| "Sort"

-- `style` : geste du M1 (griffes, morsure, ecrasement, coup_poing, coup_queue, corne, piqure, bec, lame,
-- pince, tentacule, crachat) ; `allure` : manière de se déplacer (standard, trot, lourd, rampant,
-- bondissant, glissant, furtif, boiteux, tremblant). Voir data/monstres/styles.lua.
export type AnimParams = {
	vitesse: number,
	amplitude: number,
	posture: number,
	style: string?,
	allure: string?,
}

export type MonstreDef = {
	id: string,
	morphotype: Morphotype,
	apparence: string, -- clé dans apparence.lua
	taille: number, -- hauteur de référence en studs
	vitesseMarche: number,
	vitesseCourse: number,
	animParams: AnimParams,
	m1: { portee: PorteeM1, membre: MembreAttaque, coups: number, cadenceKey: string },
	charge: { longueur: number, preparation: number },
	cone: { angle: number, portee: number, preparation: number },
	attaquesPerso: { string }?,
}

export type BossDef = MonstreDef & { attaqueReprise: string, competences: { string } }

-- Pose : décalage d'une articulation par rapport au repos, sans API Roblox (testable avec Lune).
-- x, y, z : fraction de la hauteur du monstre. rx, ry, rz : radians.
-- Repère : l'avant est -Z, le haut +Y, la gauche -X. rx positif lève le museau et avance un pied.
export type Transform = {
	x: number?,
	y: number?,
	z: number?,
	rx: number?,
	ry: number?,
	rz: number?,
}

export type Pose = { [string]: Transform } -- clé : nom d'articulation de squelettes.lua
export type Echelle = { x: number, y: number, z: number } -- écrasement/étirement du corps entier

-- Animations : "marche" et "course" reçoivent t en CYCLES (1 = une foulée complète) ;
-- toutes les autres reçoivent t en secondes depuis leur début.
export type AnimName =
	"repos"
	| "marche"
	| "course"
	| "reaction"
	| "etourdi"
	| "mort"
	| "m1"
	| "charge_prepare"
	| "charge"
	| "charge_fin"
	| "cone_prepare"
	| "cone_frappe"

export type PoseParams = {
	amplitude: number,
	posture: number,
	phase: number, -- décalage propre à l'individu, 0 à 1
	duree: number?, -- durée de l'animation en secondes (préparations, frappes)
	style: string?, -- geste du M1 de l'espèce
	allure: string?, -- manière de marcher et de courir
	variante: string?, -- variante de la compétence en cours (souffle, onde, attrape, bond...)
}

-- Interface de chaque module src/shared/logic/monstres/poses/<Nom>.lua :
--   sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
--   foulee(anim: AnimName, hauteur: number): number   -- studs parcourus par cycle
export type PoseModule = {
	sample: (AnimName, number, PoseParams) -> (Pose, Echelle?),
	foulee: (AnimName, number) -> number,
}

-- Attributs posés par le serveur sur le Part du monstre et lus par le client :
--   Species (string)      identifiant d'espèce
--   AnimState (string)    "idle" | "walk" | "run" | "stunned" | "recover"
--   AttackKind (string)   "m1" | "charge" | "cone", posé avant d'incrémenter AttackCount
--   AttackVariant (string) variante de la compétence ("" : aucune), posée avec AttackKind
--   AttackCount (number)  +1 à chaque nouvelle attaque
--   AttackStart (number)  workspace:GetServerTimeNow() au début
--   AttackPrepare (number) secondes avant l'impact
--   AttackDuration (number) secondes, attaque entière
--   AttackCancel (number) +1 quand l'attaque en cours est annulée
--   HitCount (number)     +1 à chaque coup reçu d'un joueur
--   Frozen (boolean)      animations figées
--   SpeedFactor (number)  vitesse de lecture (ralentissement : 0.6)
-- Mort : le Part est transparent (Transparency >= 0.5), comme aujourd'hui.
-- Salle d'exposition : un Part avec Demo = true enchaîne les animations en boucle.

-- Modèle rigué (ReplicatedStorage.MonsterVisuals.<espèce>) : un Part invisible par articulation,
-- nommé comme dans squelettes.lua ; un Motor6D du même nom relie le parent à l'enfant ;
-- les maillages « Monstre_<id>__<Articulation>__<rôle> » sont soudés à leur articulation ;
-- PrimaryPart = « Racine ». Sans Motor6D, le modèle est animé d'un seul bloc.

return {}
