--!nocheck
-- Range les vrais objets tenus et les objets de l'histoire dans ReplicatedStorage, là où le jeu les cherche
-- (data/ObjetsTenusData, client/ui/HeldObjects). À lancer en Edit (execute_luau ou barre de commande), sous verrou.
--
-- Avant : le lot passé par lots_village.py, puis par la Fabrique (docs/reprise/branchement/objets3d.md, étapes 1 à 3).
-- La Fabrique remet déjà les pièces à l'endroit (demi-tour de l'import) et leur donne couleur, matière et variante.
--
--   ServerStorage.<BIB>.<nom> { Visuel, Collisions }  ->  ReplicatedStorage.ObjetsTenus.<nom>    (sans collision)
--                                                         ReplicatedStorage.ObjetsHistoire.<nom> (boîtes gardées)
-- Pivot à l'origine du modèle : le point de prise, ou le sol. La bibliothèque n'est pas touchée.
-- Relançable : un modèle déjà rangé est remplacé. ACTION = "annuler" retire les deux dossiers (Ctrl+Z marche aussi).
local ACTION = "installer"
local BIB = "ModelesObjets3D"

local Historique = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TENUS, HISTOIRE = "ObjetsTenus", "ObjetsHistoire"
-- Triangles affichés : ces petits objets n'ont pas de version lointaine.
local PRECIS = Enum.RenderFidelity.Precise

-- >>> noms des manifestes (tests/ObjetsTenus.spec.lua vérifie qu'il n'en manque aucun)
local LOTS = {
	[TENUS] = [[
pioche hache faucille gerbe panier panier_garni canne_a_peche couteau_cuisine louche broche
cuillere gobelet chope bol marteau_forge marteau_fin pince_forge lame_ebauche pierre_a_polir
seau lingot epee_neuve champignon pomme poisson plat_garni epee_brisee carte_feuille
carte_baton carnet_droit carnet_gauche carnet_page grimoire_droit grimoire_gauche grimoire_page
contrat sac_corps sac_rabat sac_contenu trousse_outils bourse lanterne_main
	]],
	[HISTOIRE] = [[
fragment_a fragment_b fragment_c fragment_petit fragment_plante trace_a eclat_a eclat_b eclat_c
gravats_a poulailler_a poule_a poule_b poule_c planche_a touffe_pale_a touffe_pale_b panier_a
echelle_a tas_bardeaux_a ardoise_a gamelle_a livre_a livre_b livre_c livret_a montant_a
cuvette_a jouet_a latte_a grand_tableau_a fleurs_mot_a
	]],
}
-- <<<

local rapport = {}
local function dire(f, ...)
	table.insert(rapport, string.format(f, ...))
end

local enregistrement = Historique:TryBeginRecording("Objets 3D")
local function fin()
	if enregistrement then
		Historique:FinishRecording(enregistrement, Enum.FinishRecordingOperation.Commit)
	end
	return table.concat(rapport, "\n")
end

if ACTION == "annuler" then
	for nom in LOTS do
		local dossier = ReplicatedStorage:FindFirstChild(nom)
		if dossier then
			dossier:Destroy()
			dire("%s retiré", nom)
		end
	end
	return fin()
end

local bib = ServerStorage:FindFirstChild(BIB)
if not bib then
	dire("ServerStorage.%s absent : lance d'abord la Fabrique avec bib = %q", BIB, BIB)
	return fin()
end

local function ranger(source, solide)
	local m = Instance.new("Model")
	m.Name = source.Name
	local nombre = 0
	for _, p in source.Visuel:GetChildren() do
		if p:IsA("BasePart") then
			local q = p:Clone()
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
			q.CastShadow = q.Material ~= Enum.Material.Neon
			pcall(function()
				q.RenderFidelity = PRECIS
			end)
			q.Parent = m
			nombre += 1
		end
	end
	local boites = solide and source:FindFirstChild("Collisions")
	if boites then
		boites:Clone().Parent = m
	end
	m.WorldPivot = CFrame.identity
	return m, nombre
end

for nomDossier, liste in LOTS do
	local dossier = ReplicatedStorage:FindFirstChild(nomDossier) or Instance.new("Folder")
	dossier.Name, dossier.Parent = nomDossier, ReplicatedStorage
	local faits, manque = 0, {}
	for nom in string.gmatch(liste, "[%w_]+") do
		local source = bib:FindFirstChild(nom)
		if not source or not source:FindFirstChild("Visuel") then
			table.insert(manque, nom)
			continue
		end
		local m, pieces = ranger(source, nomDossier == HISTOIRE)
		if pieces == 0 then
			m:Destroy()
			table.insert(manque, nom)
			continue
		end
		local ancien = dossier:FindFirstChild(nom)
		if ancien then
			ancien:Destroy()
		end
		m.Parent = dossier
		faits += 1
	end
	dire(
		"%s : %d rangés%s",
		nomDossier,
		faits,
		if #manque > 0 then ", MANQUENT " .. table.concat(manque, " ") else ""
	)
end
return fin()
