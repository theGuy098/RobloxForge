--!strict
-- Corps et tenue fixes de certains grands rôles, au lieu de la composition tirée de l'identifiant (logic/NpcComposer).
-- Même format de composition, mêmes pièces (ServerStorage.Assets.Pnj.<categorie>.<id>) : seul le choix est imposé.
-- SECRET D'AUTEUR : la liste dit qui est qui ; elle reste côté serveur et les pièces portent des noms neutres.
-- Pièces neuves : art/blender/personnages/roles_01.py, rangées par tools/studio/organiser_pnj_roles.luau.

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
