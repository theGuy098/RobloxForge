-- Range les pièces des grands rôles (art/export/pnj_roles/roles_01.glb, puis roles_02.glb) dans ServerStorage.Assets.Pnj.<categorie>.<id>,
-- à côté des pièces des habitants et au même contrat (voir organiser_pnj.luau). À lancer en Edit, après l'envoi du GLB.
-- N'écrase rien : un id déjà rangé est laissé tel quel et signalé.
-- Un passage par lot : changer CONFIG.lot.
--
-- CONFIG.modelId : identifiant du modèle envoyé (à envoyer : aucun pour l'instant).
-- Sinon, modèle déjà importé dans Workspace, posé à l'origine, qui porte le nom du lot.
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local CONFIG = {
	modelId = 0,
	lot = "roles_01",
	fix = CFrame.identity, -- même correction d'import que dans organiser_pnj.luau
}

-- id -> dossier, nombre de pièces attendu (art/export/pnj_roles/<lot>.json).
local LOTS: { [string]: { [string]: { any } } } = {
	roles_01 = {
		visage_pommettes = { "faces", 8 },
		cheveux_nattes_cerclees = { "hairs", 2 },
		tenue_feutre_rouge = { "outfits", 31 },
		coiffe_feutre_haute = { "hats", 6 },
		acc_masse_rubans = { "accessories", 7 },
		visage_veilles = { "faces", 8 },
		tenue_laine_blanche = { "outfits", 25 },
		coiffe_blanche_nimbe = { "hats", 4 },
		acc_hampe_anneau = { "accessories", 4 },
	},
	roles_02 = {
		visage_enfant_rieur = { "faces", 8 },
		cheveux_epis = { "hairs", 1 },
		tenue_petit_manteau = { "outfits", 30 },
		coiffe_oreilles_folles = { "hats", 3 },
		acc_seau_bois = { "accessories", 3 },
		visage_conte = { "faces", 8 },
		cheveux_ailes = { "hairs", 3 },
		tenue_longue_nuit = { "outfits", 25 },
		coiffe_calotte_perles = { "hats", 4 },
		acc_viele = { "accessories", 4 },
		visage_grand_vent = { "faces", 8 },
		tenue_gilet_laine = { "outfits", 27 },
		coiffe_bord_roule = { "hats", 5 },
		acc_selle_epaule = { "accessories", 5 },
		visage_paix_fatiguee = { "faces", 8 },
		cheveux_chignon_aiguilles = { "hairs", 3 },
		tenue_chale_cendre = { "outfits", 22 },
		acc_lanterne_felee = { "accessories", 4 },
	},
}
local ATTENDU = LOTS[CONFIG.lot]
if ATTENDU == nil then
	return "lot inconnu : " .. CONFIG.lot
end

local assets = ServerStorage:FindFirstChild("Assets")
local racine = assets and assets:FindFirstChild("Pnj")
if racine == nil then
	return "ServerStorage.Assets.Pnj absent : lancer d'abord organiser_pnj.luau"
end

local lot
if CONFIG.modelId ~= 0 then
	lot = InsertService:LoadAsset(CONFIG.modelId)
else
	local source = workspace:FindFirstChild(CONFIG.lot)
	lot = source and source:Clone()
end
if lot == nil then
	return "lot introuvable : renseigner CONFIG.modelId ou importer " .. CONFIG.lot
end

local parId, rapport = {}, {}
for _, piece in lot:GetDescendants() do
	if piece:IsA("MeshPart") then
		local nom = piece.Name:gsub("%.%d+$", ""):gsub("%s+$", "")
		local id = string.split(nom, "__")[1]
		if ATTENDU[id] then
			piece.Name = nom
			parId[id] = parId[id] or {}
			table.insert(parId[id], piece)
		else
			table.insert(rapport, "nom inattendu : " .. piece.Name)
		end
	end
end

for id, attendu in ATTENDU do
	local categorie = racine:FindFirstChild(attendu[1])
	local pieces = parId[id] or {}
	if categorie == nil then
		table.insert(rapport, "dossier absent : " .. attendu[1])
	elseif #pieces ~= attendu[2] then
		-- Incomplet : pas rangé, le jeu garde l'habitant ordinaire.
		table.insert(
			rapport,
			string.format("%s : %d pièces sur %d, non rangé", id, #pieces, attendu[2])
		)
	elseif categorie:FindFirstChild(id) then
		table.insert(rapport, id .. " : déjà rangé, laissé tel quel")
	else
		local dossier = Instance.new("Folder")
		dossier.Name = id
		for _, piece in pieces do
			piece.CFrame = CONFIG.fix * piece.CFrame
			piece.PivotOffset = CFrame.identity
			piece.Anchored = true
			piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.CastShadow =
				false, false, false, false
			piece.CollisionFidelity = Enum.CollisionFidelity.Box
			piece.RenderFidelity = Enum.RenderFidelity.Automatic
			piece.Parent = dossier
		end
		dossier:SetAttribute("Pieces", #pieces)
		dossier.Parent = categorie
		table.insert(rapport, id .. " : rangé")
	end
end
lot:Destroy()
return table.concat(rapport, "\n")
