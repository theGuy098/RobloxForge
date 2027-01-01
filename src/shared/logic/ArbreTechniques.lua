--!strict
-- Les nœuds « technique » de l'arbre de la marque : des compétences communes déjà écrites (data/SkillData),
-- utilisables sans classe, puis améliorées. Rien n'est sauvegardé : tout se relit de `arbre.noeuds`.
-- Chiffres dans ProgressionData.arbre.techniques. Logique pure ; le serveur décide avec `pour`, la barre affiche
-- avec les mêmes calculs.

local ProgressionData = require("../data/ProgressionData")
local SkillData = require("../data/SkillData")
local ArbreEffets = require("./ArbreEffets")
local ArbreMarque = require("./ArbreMarque")
local Skills = require("./Skills")
local StatsAuto = require("./StatsAuto")

local regles = ProgressionData.arbre.techniques

local ArbreTechniques = {}

ArbreTechniques.CASES = 4 -- cases de la barre de compétences

local originales = Skills.new(SkillData)

-- La compétence d'une branche, telle qu'écrite dans SkillData.
function ArbreTechniques.competence(secteur: number): any
	local branche = regles.branches[secteur]
	return if branche then originales.get(branche.competence) else nil
end

-- L'amélioration apportée par la technique numéro `rang` de la branche (2 à 4) ; nil au rang 1.
function ArbreTechniques.amelioration(secteur: number, rang: number): string?
	local branche = regles.branches[secteur]
	return if branche then branche.ameliorations[rang - 1] else nil
end

-- Techniques prises par branche (de 1 à 4), et branches dans l'ordre de leur première technique.
function ArbreTechniques.rangs(noeuds: any): ({ [number]: number }, { number })
	local rangs: { [number]: number } = {}
	local ordre: { number } = {}
	for _, id in ArbreEffets.utiles(noeuds) do
		local anneau, secteur, voie = ArbreMarque.lireId(id)
		if anneau and secteur and voie and anneau <= regles.dernierAnneau then
			if ArbreMarque.fiche(anneau, secteur, voie).genre == "technique" then
				if rangs[secteur] == nil then
					table.insert(ordre, secteur)
				end
				rangs[secteur] = math.min(4, (rangs[secteur] or 0) + 1)
			end
		end
	end
	return rangs, ordre
end

-- La compétence d'une branche au rang `rang`, pour un joueur de la classe `classId` (nil : sans classe).
local function variante(secteur: number, rang: number, classId: string?, noeuds: any): any
	local branche = regles.branches[secteur]
	local base = ArbreTechniques.competence(secteur)
	if base == nil then
		return nil
	end
	local sienne = classId == base.classId
	local bonus: { [string]: number } = { force = 0, recharge = 0, cout = 0, portee = 0, duree = 0 }
	for i = 2, rang do
		local nom = ArbreTechniques.amelioration(secteur, i)
		if nom then
			bonus[nom] += regles.pas[nom]
		end
	end
	local clefs: { [string]: string } = {
		TechForce = "force",
		TechRecharge = "recharge",
		TechCout = "cout",
		TechPortee = "portee",
		TechDuree = "duree",
	}
	for clef in ArbreEffets.clefs(noeuds) do
		for nom, valeur in ProgressionData.arbre.clefs[clef] do
			if clefs[nom] then
				bonus[clefs[nom]] += valeur
			end
		end
	end

	local part = if sienne
		then { degats = 1, soin = 1, garde = 1, recharge = 1 }
		else regles.sansClasse
	local force = 1 + bonus.force
	local def = table.clone(base)
	def.arbre = true
	def.level = 1
	def.stat = if sienne then base.stat else (branche.stat or base.stat)
	def.cost = math.floor(base.cost * (1 - bonus.cout) + 0.5)
	def.cooldown = base.cooldown * part.recharge * (1 - bonus.recharge)
	def.multiplier = base.multiplier
		* force
		* (if base.kind == "heal" then part.soin else part.degats)
	local shape = table.clone(base.shape)
	for _, champ in { "range", "radius" } do
		if shape[champ] and shape[champ] > 0 then
			shape[champ] *= 1 + bonus.portee
		end
	end
	def.shape = shape
	local effects = {}
	for index, effet in base.effects do
		local copie: any = table.clone(effet)
		if copie.duration then
			copie.duration *= 1 + bonus.duree
		end
		if copie.type == "bleed" or copie.type == "burn" then
			copie.multiplier *= force * part.degats
		elseif copie.type == "shield" or copie.type == "regen" then
			copie.multiplier *= force * part.soin
		elseif copie.type == "guard" then
			copie.magnitude *= force * part.garde
		end
		effects[index] = copie
	end
	def.effects = effects
	return def
end

-- Les compétences que ces nœuds donnent ou améliorent, dans l'ordre où le joueur les a prises.
function ArbreTechniques.liste(noeuds: any, classId: string?): { any }
	local rangs, ordre = ArbreTechniques.rangs(noeuds)
	local liste = {}
	for _, secteur in ordre do
		local def = variante(secteur, rangs[secteur], classId, noeuds)
		if def then
			table.insert(liste, def)
		end
	end
	return liste
end

-- Le moteur de règles d'une compétence de l'arbre (l'énergie et les recharges restent celles du lanceur).
function ArbreTechniques.moteur(def: any): Skills.Skills
	return Skills.new({
		classes = { [def.classId] = { def } },
		resource = SkillData.resource,
		rangeTolerance = SkillData.rangeTolerance,
	})
end

-- Serveur : ce profil tient-il `skillId` de son arbre ? Rend la définition à appliquer, sinon nil.
function ArbreTechniques.pour(profil: any, skillId: string): any
	if not StatsAuto.converti(profil) then
		return nil
	end
	for _, def in ArbreTechniques.liste(profil.arbre.noeuds, profil.classId) do
		if def.id == skillId then
			return def
		end
	end
	return nil
end

-- Les cases de la barre : la classe d'abord (améliorée s'il y a lieu), l'arbre ensuite ; ce que le joueur a choisi
-- d'y mettre (`choix`, au plus quatre identifiants) prend les dernières cases.
function ArbreTechniques.barre(classe: { any }, arbre: { any }, choix: { string }): { any }
	local parId: { [string]: any } = {}
	for _, def in arbre do
		parId[def.id] = def
	end
	local tout: { any }, vus: { [string]: any } = {}, {}
	for _, def in classe do
		vus[def.id] = parId[def.id] or def
		table.insert(tout, vus[def.id])
	end
	for _, def in arbre do
		if not vus[def.id] then
			vus[def.id] = def
			table.insert(tout, def)
		end
	end
	local choisies: { any }, prises: { [string]: boolean } = {}, {}
	for _, id in choix do
		if vus[id] and not prises[id] and #choisies < ArbreTechniques.CASES then
			prises[id] = true
			table.insert(choisies, vus[id])
		end
	end
	local barre = {}
	for _, def in tout do
		if not prises[def.id] and #barre + #choisies < ArbreTechniques.CASES then
			table.insert(barre, def)
		end
	end
	for _, def in choisies do
		table.insert(barre, def)
	end
	return barre
end

-- Côté joueur : ses nœuds utiles (attribut « ArbreTechniques ») et son choix (attribut « ArbreBarre », gardé
-- pour la partie en cours seulement).
local function mots(player: any, attribut: string): { string }
	local texte = player:GetAttribute(attribut)
	return if type(texte) == "string" then string.split(texte, ",") else {}
end

function ArbreTechniques.barreDe(player: any, classe: { any }, classId: string?): { any }
	local arbre = ArbreTechniques.liste(mots(player, "ArbreTechniques"), classId)
	if #arbre == 0 then
		return classe
	end
	return ArbreTechniques.barre(classe, arbre, mots(player, "ArbreBarre"))
end

function ArbreTechniques.choix(player: any): { string }
	return mots(player, "ArbreBarre")
end

-- Met la compétence dans la barre, ou la retire du choix si elle y était.
function ArbreTechniques.choisir(player: any, skillId: string)
	local choix = mots(player, "ArbreBarre")
	local index = table.find(choix, skillId)
	if index then
		table.remove(choix, index)
	else
		table.insert(choix, skillId)
		if #choix > ArbreTechniques.CASES then
			table.remove(choix, 1)
		end
	end
	player:SetAttribute("ArbreBarre", if #choix > 0 then table.concat(choix, ",") else nil)
end

return ArbreTechniques
