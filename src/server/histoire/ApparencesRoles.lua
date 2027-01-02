--!strict
-- Corps et tenue fixes de certains grands rôles, au lieu de la composition tirée de l'identifiant (logic/NpcComposer).
-- Même format de composition, mêmes pièces (ServerStorage.Assets.Pnj.<categorie>.<id>) : seul le choix est imposé.
-- SECRET D'AUTEUR : la liste dit qui est qui ; elle reste côté serveur et les pièces portent des noms neutres.
-- Pièces neuves : art/blender/personnages/roles_01.py et roles_02.py, rangées par tools/studio/organiser_pnj_roles.luau.

local ApparencesRoles = {}

export type Role = {
	sex: string,
	build: { id: string, width: number, depth: number, height: number },
	face: { id: string },
	hair: { id: string }?,
	beard: { id: string }?,
	outfit: { id: string },
	hat: { id: string }?,
	accessory: { id: string }?,
	skin: { number },
	hairColor: { number },
	eyeColor: { number },
	fabric: { id: string, tissu1: { number }, tissu2: { number }, cuir: { number } },
}

-- Dossier de ServerStorage.Assets.Pnj pour chaque champ d'une composition (le même que NpcAssembler).
ApparencesRoles.dossiers = (
	{
		outfit = "outfits",
		face = "faces",
		hair = "hairs",
		beard = "beards",
		hat = "hats",
		accessory = "accessories",
	} :: any
) :: { [string]: string }

local function laineBlanche(coiffe: string?, objet: string?): Role
	return {
		sex = "homme",
		build = { id = "role_laine_blanche", width = 0.98, depth = 0.98, height = 1.05 },
		face = { id = "visage_veilles" },
		hair = { id = "cheveux_arriere" },
		beard = { id = "barbe_courte" },
		outfit = { id = "tenue_laine_blanche" },
		hat = if coiffe then { id = coiffe } else nil,
		accessory = if objet then { id = objet } else nil,
		skin = { 232, 190, 156 },
		hairColor = { 196, 192, 186 },
		eyeColor = { 112, 130, 140 },
		fabric = {
			id = "laine_blanche",
			tissu1 = { 240, 240, 238 },
			tissu2 = { 204, 160, 76 },
			cuir = { 122, 92, 64 },
		},
	}
end

ApparencesRoles.roles = {
	selvent_khane = {
		sex = "femme",
		build = { id = "role_feutre_rouge", width = 1.05, depth = 1.04, height = 1 },
		face = { id = "visage_pommettes" },
		hair = { id = "cheveux_nattes_cerclees" },
		outfit = { id = "tenue_feutre_rouge" },
		hat = { id = "coiffe_feutre_haute" },
		accessory = { id = "acc_masse_rubans" },
		skin = { 190, 142, 104 },
		hairColor = { 150, 148, 146 },
		eyeColor = { 84, 58, 40 },
		fabric = {
			id = "feutre_rouge",
			tissu1 = { 164, 48, 40 },
			tissu2 = { 222, 168, 76 },
			cuir = { 72, 48, 36 },
		},
	},
	cathedrale_primat = laineBlanche("coiffe_blanche_nimbe", "acc_hampe_anneau"),
	-- Seul et sans garde : ni coiffe ni hampe.
	visiteur = laineBlanche(nil, nil),
	selvent_enfant = {
		sex = "homme",
		build = { id = "role_petit_manteau", width = 0.84, depth = 0.86, height = 0.62 },
		face = { id = "visage_enfant_rieur" },
		hair = { id = "cheveux_epis" },
		outfit = { id = "tenue_petit_manteau" },
		hat = { id = "coiffe_oreilles_folles" },
		accessory = { id = "acc_seau_bois" },
		skin = { 206, 160, 120 },
		hairColor = { 44, 32, 26 },
		eyeColor = { 84, 58, 40 },
		fabric = {
			id = "petit_manteau",
			tissu1 = { 52, 128, 138 },
			tissu2 = { 226, 138, 62 },
			cuir = { 92, 64, 46 },
		},
	},
	selvent_conteuse = {
		sex = "femme",
		build = { id = "role_longue_nuit", width = 0.95, depth = 0.95, height = 1.06 },
		face = { id = "visage_conte" },
		hair = { id = "cheveux_ailes" },
		outfit = { id = "tenue_longue_nuit" },
		hat = { id = "coiffe_calotte_perles" },
		accessory = { id = "acc_viele" },
		skin = { 170, 122, 86 },
		hairColor = { 24, 20, 20 },
		eyeColor = { 124, 92, 48 },
		fabric = {
			id = "longue_nuit",
			tissu1 = { 62, 52, 112 },
			tissu2 = { 222, 148, 92 },
			cuir = { 70, 42, 40 },
		},
	},
	selvent_dresseur = {
		sex = "homme",
		build = { id = "role_gilet_laine", width = 1.02, depth = 1, height = 1.03 },
		face = { id = "visage_grand_vent" },
		hair = { id = "cheveux_queue_basse" },
		beard = { id = "barbe_tombante" },
		outfit = { id = "tenue_gilet_laine" },
		hat = { id = "coiffe_bord_roule" },
		accessory = { id = "acc_selle_epaule" },
		skin = { 146, 101, 70 },
		hairColor = { 70, 46, 30 },
		eyeColor = { 92, 66, 42 },
		fabric = {
			id = "gilet_laine",
			tissu1 = { 186, 142, 84 },
			tissu2 = { 74, 104, 112 },
			cuir = { 88, 58, 40 },
		},
	},
	dernier_feu_veuve = {
		sex = "femme",
		build = { id = "role_chale_cendre", width = 1.14, depth = 1.12, height = 0.93 },
		face = { id = "visage_paix_fatiguee" },
		hair = { id = "cheveux_chignon_aiguilles" },
		outfit = { id = "tenue_chale_cendre" },
		accessory = { id = "acc_lanterne_felee" },
		skin = { 220, 176, 138 },
		hairColor = { 150, 148, 146 },
		eyeColor = { 92, 96, 84 },
		fabric = {
			id = "chale_cendre",
			tissu1 = { 74, 72, 84 },
			tissu2 = { 172, 84, 58 },
			cuir = { 84, 62, 50 },
		},
	},
} :: { [string]: Role }

-- Composition imposée de `npcId`, ou nil : rôle sans apparence fixe, ou une pièce pas encore rangée. Dans ce cas
-- l'habitant garde sa composition tirée au sort. `existe(dossier, id)` dit si la pièce est là.
function ApparencesRoles.pour(npcId: string, existe: (string, string) -> boolean): Role?
	local role = ApparencesRoles.roles[npcId]
	if role == nil then
		return nil
	end
	for champ, dossier in ApparencesRoles.dossiers do
		local piece = (role :: any)[champ]
		if piece ~= nil and not existe(dossier, piece.id) then
			return nil
		end
	end
	return role
end

return ApparencesRoles
