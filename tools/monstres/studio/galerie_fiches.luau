-- Galerie des 38 modèles des fiches, côte à côte, de face, avec leur nom : une prise de vue par groupe.
-- Pour comparer chaque modèle à son image de référence (assets_src/monstres/<fiche>/_compare.png).
-- Réglage : GROUPES = nombre de rangées (une par prise de vue, espacées de 70 studs en Z) ; GROUPE = 0 détruit tout
-- (à faire avant de rendre le verrou).
-- Crée uniquement Workspace._Test_monstres (sol + clones). Renvoie la position de la caméra et la liste du groupe.
local GROUPE = 1 -- 0 : tout détruire
local GROUPES = 6
local PAR_GROUPE = 7
local IDS = {
	"cerbere_couronne",
	"golem_duo_noir_blanc",
	"oni_tambours",
	"djinn_soleil_noir",
	"cerf_celeste",
	"bouffon_boite",
	"dino_champignon",
	"dragon_lune_orange",
	"mage_horloge",
	"elephant_cirque",
	"fee_etoile_violette",
	"fleur_carnivore",
	"baleine_harpe",
	"kitsune_trois_queues",
	"orque_dino_magma",
	"smilodon_rose",
	"chauve_souris_geode",
	"loup_cristal_violet",
	"baleine_navire_squelette",
	"mante_geode_bouche",
	"rhinoceros_corne_or",
	"trex_rouge_flamme",
	"requin_violet_planete",
	"loup_etoile_bleu",
	"baleine_navire_etoile",
	"rongeur_gris_creme",
	"dragon_sakura_blanc",
	"crocodile_violet_herbe",
	"dino_noir_croissants",
	"dragonnet_rouge_ailes_beige",
	"corbeau_turquoise",
	"ours_polaire_lune",
	"phenix_eventails",
	"golem_livre_rose",
	"taupe_geode_violette",
	"pegase_mecanique",
	"golem_pierre_bleu",
	"ptero_jaune_blanc",
}
local Y0 = 800
local ECART = 2.5 -- studs entre deux modèles
local mv = game:GetService("ReplicatedStorage").MonsterVisuals
local old = workspace:FindFirstChild("_Test_monstres")
if old then
	old:Destroy()
end
if GROUPE == 0 then
	return "detruit"
end
local root = Instance.new("Folder")
root.Name = "_Test_monstres"
root.Parent = workspace
local sol = Instance.new("Part")
sol.Anchored, sol.CanCollide, sol.CanQuery, sol.CanTouch = true, false, false, false
sol.Size = Vector3.new(400, 1, 70 * GROUPES)
sol.Position = Vector3.new(0, Y0 - 0.5, 70 * (GROUPES - 1) / 2)
sol.Color = Color3.fromRGB(150, 152, 160)
sol.Material = Enum.Material.SmoothPlastic
sol.Name = "Sol"
sol.Parent = root

local sorties = {}
for g = 1, GROUPES do
	local z0 = (g - 1) * 70
	local choisis = {}
	for i = (g - 1) * PAR_GROUPE + 1, math.min(g * PAR_GROUPE, #IDS) do
		table.insert(choisis, IDS[i])
	end
	local clones, largeurs, hauteurMax, total = {}, {}, 0, 0
	for k, id in choisis do
		local c = mv[id]:Clone()
		c.Parent = root
		c:PivotTo(CFrame.new(0, Y0, z0))
		local taille = c:GetExtentsSize()
		clones[k], largeurs[k] = c, taille.X
		hauteurMax = math.max(hauteurMax, taille.Y)
		total += taille.X + ECART
	end
	local x = total / 2
	for k, c in clones do
		x -= largeurs[k] / 2
		c:PivotTo(CFrame.new(x, Y0, z0)) -- Racine au sol, face à -Z (vers la caméra)
		local nom = Instance.new("Part")
		nom.Name = "Nom"
		nom.Anchored, nom.CanCollide, nom.CanQuery, nom.CanTouch, nom.Transparency =
			true, false, false, false, 1
		nom.Size = Vector3.one
		nom.Position = Vector3.new(x, Y0 + hauteurMax + 1.2, z0)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(150, 20)
		gui.AlwaysOnTop = true
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 0.3
		t.BackgroundColor3 = Color3.new(0, 0, 0)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = string.format("%02d %s", table.find(IDS, choisis[k]) :: number, choisis[k])
		t.TextScaled = true
		t.Parent = gui
		gui.Parent = nom
		nom.Parent = root
		x -= largeurs[k] / 2 + ECART
	end
	local distance = math.max(total * 0.62, 20)
	table.insert(
		sorties,
		string.format(
			"groupe %d camera (0, %.1f, %.1f) cible (0, %.1f, %.1f) : %s",
			g,
			Y0 + hauteurMax * 0.6,
			z0 - distance,
			Y0 + hauteurMax * 0.45,
			z0,
			table.concat(choisis, ", ")
		)
	)
end
return table.concat(sorties, "\n")
