-- Range les lots de maillages PNJ dans ServerStorage.Assets.Pnj.<categorie>.<id> (contrat de NpcAssembler).
-- À lancer en Edit via execute_luau. Relançable sans doublon : un id déjà rangé est remplacé, jamais dupliqué.
-- Par lots : après TIME_BUDGET secondes, le script s'arrête et note son avancement (attribut Cursor) ;
-- le relancer jusqu'à « terminé ». Réglages : CONFIG.reset = true repart de zéro (efface ServerStorage.Assets.Pnj).
--
-- Contrat appliqué à chaque MeshPart rangé ("<id>__<PartieR15>__<slot>") :
--   * CFrame exprimé dans l'espace du personnage : origine (0, 0, 0) entre les pieds, Y vers le haut ;
--   * PivotOffset remis à l'identité (NpcAssembler lit alors le CFrame de la pièce) ;
--   * ancrée, sans collision ni ombre (NpcAssembler clone puis dégage ces réglages).
-- `CONFIG.fix` : correction mesurée à l'import, appliquée à toutes les pièces.
--
-- Rapport final : pièces manquantes par rapport à NpcModules et au nombre d'objets attendu par id.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CONFIG = {
	reset = false,
	fix = CFrame.identity, -- correction globale de l'import, à fixer après mesure
	timeBudget = 35, -- secondes par appel
	pauseEvery = 150, -- pièces entre deux task.wait()
}

-- Ordre de rangement = nom du dossier de NpcAssembler.
local CATEGORIES = { "faces", "hairs", "beards", "outfits", "hats", "accessories" }
-- Repli si Rojo n'a pas encore synchronisé shared/data/PnjModelIds.lua.
local FALLBACK_IDS = {
	faces = 129322782871946,
	hairs = 74810751807492,
	beards = 94910829181396,
	outfits = 110974790973570,
	hats = 106497478437563,
	accessories = 125287749256235,
}
-- Nombre d'objets attendu par id, tiré de art/export/pnj_modules.json (généré, ne pas éditer à la main).
local ATTENDU = {
	faces = "f_douce=8 f_vive=8 f_ronde=8 f_fiere=8 f_reveuse=8 f_franche=8 f_aquiline=8 f_large=8 f_fine=8 f_severe=8 f_joviale=8 f_mure=8 f_doyenne=8 f_ancienne=8 h_jeune=8 h_carre=8 h_maigre=8 h_rond=8 h_beau=8 h_solide=8 h_aigle=8 h_bonhomme=8 h_calme=8 h_large=8 h_ruse=8 h_burine=8 h_sage=8 h_ancien=8",
	hairs = "cheveux_rase=1 cheveux_ras_haut=1 cheveux_couronne=1 cheveux_tonsure=1 cheveux_court=1 cheveux_court_raie=1 cheveux_brosse=1 cheveux_arriere=1 cheveux_plaque=1 cheveux_meche=1 cheveux_ebouriffe=1 cheveux_herisse=1 cheveux_crete=1 cheveux_bol=1 cheveux_boucles_courtes=1 cheveux_boucles_rondes=1 cheveux_boucles_longues=1 cheveux_ondule_court=1 cheveux_mi_long=1 cheveux_long_lisse=1 cheveux_long_ondule=1 cheveux_long_frange=1 cheveux_long_cote=1 cheveux_long_homme=1 cheveux_carre=1 cheveux_carre_frange=1 cheveux_chignon_haut=2 cheveux_chignon_bas=2 cheveux_deux_chignons=1 cheveux_chignon_homme=2 cheveux_queue_haute=2 cheveux_queue_basse=2 cheveux_couettes=2 cheveux_tresse_cote=2 cheveux_tresse_dos=2 cheveux_deux_tresses=2 cheveux_couronne_tressee=1 cheveux_demi_attache=2 cheveux_locks_longues=1 cheveux_locks_courtes=1 cheveux_nattes_collees=2",
	beards = "barbe_naissante=1 barbe_moustache=1 barbe_guidon=1 barbe_fine=1 barbe_tombante=1 barbe_mouche=1 barbe_bouc=1 barbe_bouc_pointu=1 barbe_collier=1 barbe_favoris=1 barbe_courte=1 barbe_fournie=1 barbe_longue=1 barbe_fourchue=1 barbe_tressee=2",
	outfits = "forge_h=24 forge_f=28 chantier_h=24 chantier_f=27 atelier_h=28 atelier_f=25 contremaitre_manteau=25 fournil_h=28 fournil_f=26 comptoir_h=23 comptoir_f=24 etal_h=28 etal_f=27 marchand_riche_h=25 marchand_riche_f=23 tailleur_h=25 tailleur_f=24 lavoir_h=23 lavoir_f=26 simples_h=21 simples_f=27 soignant=24 alchimie_f=27 lettre_h=25 lettre_f=24 erudit=25 conteur_h=25 crieur_f=27 crieur_h=27 berger_h=26 berger_f=26 potager_h=25 potager_f=26 ecurie_f=24 pecheur_h=25 pecheur_f=27 chasse_h=28 chasse_f=28 peaux=31 route_h=24 route_f=26 caravane=23 garde_h=29 garde_f=29 officier=29 milice=27 ronde_h=25 ronde_f=26 suie_h=27 suie_f=25 cire_f=28 deuil=25 pauvre_h=25 pauvre_f=24 simple_h=25 simple_f=25 quotidien_h=25 quotidien_f=22 bourgeois_h=27 bourgeois_f=26 noble_h=26 noble_f=24 grand_froid_h=29 grand_froid_f=29 desert_h=19 desert_f=22 ete=23",
	hats = "coiffe_feutre=2 coiffe_grand_bord=2 coiffe_paille=2 coiffe_conique=2 coiffe_beret=2 coiffe_beret_plume=4 coiffe_bonnet_laine=2 coiffe_toque_fourrure=2 coiffe_toque_blanche=1 coiffe_chapeau_noble=3 coiffe_haut_de_forme=2 coiffe_pointu=2 coiffe_tricorne=2 coiffe_diademe=2 coiffe_bandeau=1 coiffe_couronne_fleurs=5 coiffe_capuche=1 coiffe_capuche_fourrure=2 coiffe_coiffe_lin=1 coiffe_fichu=1 coiffe_turban=3 coiffe_voile=2 coiffe_casque=1 coiffe_chapel_de_fer=1 coiffe_casque_cuir=2 coiffe_casque_mineur=3",
	accessories = "acc_marteau=3 acc_pinces=1 acc_bourse=2 acc_sacoche=3 acc_pelle_a_pain=2 acc_panier_pain=2 acc_panier_fruits=4 acc_panier_herbes=5 acc_lance=3 acc_bouclier=2 acc_epee=2 acc_baton_cristal=3 acc_houlette=1 acc_perche_lanterne=3 acc_perche=2 acc_lanterne=2 acc_livre=3 acc_parchemin=3 acc_etui_cartes=3 acc_fioles=9 acc_herbes=3 acc_fourche=2 acc_beche=2 acc_balai=3 acc_canne_a_peche=4 acc_poissons=3 acc_maillet=2 acc_scie=2 acc_canne=3 acc_trousseau=1 acc_medaillon=2 acc_carquois=3 acc_arc=3 acc_cisailles=1 acc_metre_ruban=1 acc_seau=3 acc_cloche=2 acc_chope=3 acc_hotte=3 acc_pioche=2 acc_lunettes=1 acc_collier=2 acc_gourde=2 acc_besace_droite=2",
}

local started = os.clock()
local ids = FALLBACK_IDS
do
	local data = ReplicatedStorage:FindFirstChild("Shared")
		and ReplicatedStorage.Shared.data:FindFirstChild("PnjModelIds")
	if data then
		local ok, loaded = pcall(require, data)
		if ok then
			ids = loaded
		end
	end
end

local assets = ServerStorage:FindFirstChild("Assets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "Assets"
	assets.Parent = ServerStorage
end
if CONFIG.reset then
	local old = assets:FindFirstChild("Pnj")
	if old then
		old:Destroy()
	end
end
local root = assets:FindFirstChild("Pnj")
if not root then
	root = Instance.new("Folder")
	root.Name = "Pnj"
	root.Parent = assets
end

local function folder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

-- Nom propre d'une pièce : retire les suffixes que l'import ajoute aux doublons (.001, espaces).
local function cleanName(name)
	return (name:gsub("%.%d+$", ""):gsub("%s+$", ""))
end

local cursor = root:GetAttribute("Cursor") or 1
local report = {}
local totalParts = 0
for index = cursor, #CATEGORIES do
	local category = CATEGORIES[index]
	if os.clock() - started > CONFIG.timeBudget then
		root:SetAttribute("Cursor", index)
		return string.format("pause avant %s (%d/%d) : relancer", category, index, #CATEGORIES)
	end
	local ok, container = pcall(InsertService.LoadAsset, InsertService, ids[category])
	if not ok then
		report[#report + 1] = "ECHEC LoadAsset " .. category .. " : " .. tostring(container)
		continue
	end
	local group = folder(root, category)
	local byId = {}
	local seen = 0
	for _, item in container:GetDescendants() do
		if item:IsA("MeshPart") then
			local name = cleanName(item.Name)
			local pieces = string.split(name, "__")
			if #pieces == 3 then
				byId[pieces[1]] = byId[pieces[1]] or {}
				table.insert(byId[pieces[1]], item)
			else
				report[#report + 1] = "nom inattendu : " .. category .. "/" .. item.Name
			end
		end
	end
	local count = 0
	for id, parts in byId do
		local old = group:FindFirstChild(id)
		if old then
			old:Destroy()
		end
		local dossier = Instance.new("Folder")
		dossier.Name = id
		for _, part in parts do
			part.Name = cleanName(part.Name)
			part.CFrame = CONFIG.fix * part.CFrame
			part.PivotOffset = CFrame.identity
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.CollisionFidelity = Enum.CollisionFidelity.Box
			part.RenderFidelity = Enum.RenderFidelity.Automatic
			part.Parent = dossier
			count += 1
			seen += 1
			if count % CONFIG.pauseEvery == 0 then
				task.wait()
			end
		end
		dossier:SetAttribute("Pieces", #parts)
		dossier.Parent = group
	end
	container:Destroy()
	totalParts += seen
	report[#report + 1] = string.format(
		"%s : %d ids, %d pièces",
		category,
		(function()
			local n = 0
			for _ in byId do
				n += 1
			end
			return n
		end)(),
		seen
	)
	task.wait()
end
root:SetAttribute("Cursor", nil)

-- Vérification : chaque id de NpcModules et chaque nombre d'objets attendu.
local modules = require(ReplicatedStorage.Shared.data.NpcModules)
local missing, short = {}, {}
for _, category in CATEGORIES do
	local group = root:FindFirstChild(category)
	local expected = {}
	for id, n in string.gmatch(ATTENDU[category], "(%S+)=(%d+)") do
		expected[id] = tonumber(n)
	end
	for _, entry in modules[category] do
		local dossier = group and group:FindFirstChild(entry.id)
		if not dossier then
			missing[#missing + 1] = category .. "/" .. entry.id
		elseif #dossier:GetChildren() ~= expected[entry.id] then
			short[#short + 1] = string.format(
				"%s/%s : %d pièces sur %s",
				category,
				entry.id,
				#dossier:GetChildren(),
				tostring(expected[entry.id])
			)
		end
	end
end
report[#report + 1] = "ids manquants (" .. #missing .. ") : " .. table.concat(missing, ", ")
report[#report + 1] = "ids incomplets (" .. #short .. ") : " .. table.concat(short, " ; ")
return "terminé\n" .. table.concat(report, "\n")
