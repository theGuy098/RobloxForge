--!nocheck
-- Apparences imposées des grands rôles : pièces connues, couleurs complètes, repli quand une pièce manque.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcModules = Loader.load("data", "NpcModules")
local NpcComposer = Loader.load("logic", "NpcComposer")
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end
local ApparencesRoles = serverPart("ApparencesRoles")

-- Pièces des lots art/export/pnj_roles/roles_01.json et roles_02.json.
local NEUVES = {
	visage_pommettes = "faces",
	cheveux_nattes_cerclees = "hairs",
	tenue_feutre_rouge = "outfits",
	coiffe_feutre_haute = "hats",
	acc_masse_rubans = "accessories",
	visage_veilles = "faces",
	tenue_laine_blanche = "outfits",
	coiffe_blanche_nimbe = "hats",
	acc_hampe_anneau = "accessories",
	visage_enfant_rieur = "faces",
	cheveux_epis = "hairs",
	tenue_petit_manteau = "outfits",
	coiffe_oreilles_folles = "hats",
	acc_seau_bois = "accessories",
	visage_conte = "faces",
	cheveux_ailes = "hairs",
	tenue_longue_nuit = "outfits",
	coiffe_calotte_perles = "hats",
	acc_viele = "accessories",
	visage_grand_vent = "faces",
	tenue_gilet_laine = "outfits",
	coiffe_bord_roule = "hats",
	acc_selle_epaule = "accessories",
	visage_paix_fatiguee = "faces",
	cheveux_chignon_aiguilles = "hairs",
	tenue_chale_cendre = "outfits",
	acc_lanterne_felee = "accessories",
}

local function connue(dossier, id)
	if NEUVES[id] then
		return NEUVES[id] == dossier
	end
	for _, entry in NpcModules[dossier] do
		if entry.id == id then
			return true
		end
	end
	return false
end

return function()
	describe("apparences imposées", function()
		it("ne cite que des pièces du lot ou déjà en ligne", function()
			for id in ApparencesRoles.roles do
				expect(ApparencesRoles.pour(id, connue) ~= nil).to.equal(true)
			end
		end)
		it("donne une composition que NpcAssembler sait lire", function()
			for _, role in ApparencesRoles.roles do
				expect(type(NpcComposer.signature(role))).to.equal("string")
				for _, color in
					{
						role.skin,
						role.hairColor,
						role.eyeColor,
						role.fabric.tissu1,
						role.fabric.tissu2,
						role.fabric.cuir,
					}
				do
					expect(#color).to.equal(3)
				end
			end
		end)
		it(
			"garde l'habitant ordinaire si une pièce manque ou si le rôle n'est pas prévu",
			function()
				expect(ApparencesRoles.pour("selvent_khane", function(_, id)
					return id ~= "acc_masse_rubans"
				end)).to.equal(nil)
				expect(ApparencesRoles.pour("val_daube_nils", connue)).to.equal(nil)
			end
		)
		it(
			"donne une corpulence propre : les gabarits de NpcService sont rangés par identifiant",
			function()
				for _, role in ApparencesRoles.roles do
					for _, build in NpcModules.builds do
						expect(build.id ~= role.build.id).to.equal(true)
					end
				end
			end
		)
	end)
end
