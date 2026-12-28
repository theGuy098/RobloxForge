--!nocheck
-- Écrit le lot d'un quartier d'Auréval (.rbxm) : sol colonne par colonne, bâtiments, mobilier et outils Studio.
-- Usage (racine) : lune run tools/carte/villes/aureval_lot <dossier des plan_*.json> <quartier> <sortie.rbxm>
-- Le sol tient compte de TOUS les plans du dossier : deux lots voisins écrivent la même chose là où ils se recouvrent.
local fs, process, roblox, serde =
	require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local VilleGeo = require("../../../src/shared/logic/VilleGeo")
local CarteRelief = require("../../../src/shared/logic/CarteRelief")
local CarteSols = require("../../../src/shared/logic/CarteSols")
local SolsData = require("../../../src/shared/data/SolsData")
local carte = require("../../../src/shared/data/carte")
local Donnees = require("./aureval_donnees")
local Sol = require("./aureval_sol")
local Mobilier = require("./aureval_mobilier")
local Instance = roblox.Instance

local VOXEL, BANDE = 4, 32
local SEUIL_CASE = 128 -- studs : bords du rectangle calés sur les morceaux de TerrainContinent
local PAVE, PAVE_USE, BATTUE, LISIERE = 27, 28, 30, 29 -- cases de SolsData, sans variante
local DEJA_SCULPTE = 1652 -- z (studs) à partir duquel la place contient déjà le terrain du Val d'Aube
local RACCORD = 9 -- studs entre la dalle d'un bâtiment et le sol voisin
local PAVES_RANG3 = {
	grand_marche = PAVE_USE,
	enclumes = PAVE_USE,
	portes = PAVE_USE,
	faubourg_sud = BATTUE,
	faubourg_nord = BATTUE,
}

local dossier, voulu, sortie = process.args[1], process.args[2], process.args[3]
local lecteur = CarteRelief.new(carte)
local sol = Sol.composer(Donnees.lieux, lecteur.height)
local meubles = serde.decode("json", fs.readFile("art/export/envoi/aureval/mobilier_aureval.json"))
local envois = serde.decode("json", fs.readFile("tools/carte/villes/aureval_envois.json"))

-- Tous les plans : rues, bâtiments, places.
local rues, batis, places = VilleGeo.index(24), VilleGeo.index(40), {}
local lieu, plan
local plans = {}
for _, l in Donnees.lieux do
	local p = serde.decode("json", fs.readFile(`{dossier}/plan_{l.id}.json`)).plan
	table.insert(plans, { lieu = l, plan = p })
	if l.id == voulu then
		lieu, plan = l, p
	end
	for _, r in p.rues do
		for _, q in r.points do
			rues.ajouter(
				q.x,
				q.z,
				{ x = q.x, z = q.z, demi = r.largeur / 2, rang = r.rang, id = l.id }
			)
		end
	end
	for _, b in p.batiments do
		batis.ajouter(b.x, b.z, b)
	end
	table.insert(places, { x = p.place.x, z = p.place.z, r = p.place.r, pave = true })
	for _, q in p.parcs do
		table.insert(places, { x = q.x, z = q.z, r = q.r, pave = q.pave })
	end
end

sol = Sol.niveler(plans, sol) -- même sol que celui des plans

local noms, numeros = {}, {}
local function case(nom)
	nom = tostring(nom)
	if numeros[nom] == nil then
		table.insert(noms, nom)
		numeros[nom] = #noms - 1
	end
	return numeros[nom]
end
local function colonne(x, z)
	local h, niveau, _, _, rive, axe, demi, genre = lecteur.sample(x, z)
	-- Au sud, la rivière et le sol du Val d'Aube sont déjà sculptés dans la place : on n'y touche que là où on taille.
	local ancien = z >= DEJA_SCULPTE
	if niveau then
		return h,
			case(if ancien then "garder" else SolsData.cases.val_rive.numero),
			if ancien then nil else niveau
	end
	local brut = h
	h = sol(x, z)
	local grain = math.noise(x * 0.31, z * 0.29, 9.1)
	-- Rue la plus proche, comptée depuis son bord.
	local bord, rang, id = math.huge, 9, nil
	rues.pres(x, z, 24, function(s)
		local d = VilleGeo.dist(x, z, s.x, s.z) - s.demi
		if d < bord then
			bord, rang, id = d, s.rang, s.id
		end
		return nil
	end)
	local bati, ecart = nil, math.huge
	batis.pres(x, z, 44, function(b)
		local d = VilleGeo.distance(b, x, z)
		if d < ecart then
			bati, ecart = b, d
		end
		return nil
	end)
	if bati and ecart < RACCORD and bord > 0 then
		local t = math.clamp((ecart - 2) / (RACCORD - 2), 0, 1)
		h = bati.y + (h - bati.y) * t * t * (3 - 2 * t)
	end
	for _, p in places do
		if VilleGeo.dist(x, z, p.x, p.z) < p.r + (if p.pave then 0 else 1.5 * grain) then
			return h, case(if p.pave then PAVE else LISIERE), nil
		end
	end
	if bord < 0.6 + 0.8 * grain then
		return h,
			case(
				if rang == 1 or rang == 4
					then PAVE
					elseif rang == 2 then PAVE_USE
					else PAVES_RANG3[id]
			),
			nil
	elseif ecart < 2.5 then
		return h, case(BATTUE), nil
	elseif bord < 5 + 4 * grain or ecart < 7 + 6 * grain then
		return h, case(if grain > 0.12 then BATTUE else LISIERE), nil
	end
	if ancien and math.abs(h - brut) < 0.05 then
		return h, case("garder"), nil
	end
	local dx = (sol(x + 4, z) - sol(x - 4, z)) / 8
	local dz = (sol(x, z + 4) - sol(x, z - 4)) / 8
	local matiere = CarteSols.pick(lecteur.biome(x, z), x, z, dx, dz, rive, false, axe, demi, genre)
	return h,
		case(
			CarteSols.slot(SolsData, "val_d_aube", matiere, genre ~= nil and axe < demi + 6)
				or matiere
		),
		nil
end

-- Rectangle du quartier : tout ce que son sol touche, calé.
local R = lieu.rayon * 1.32
local function cale(v, f)
	return f(v / SEUIL_CASE) * SEUIL_CASE
end
local x0, x1 = cale(lieu.centre.x - R, math.floor), cale(lieu.centre.x + R, math.ceil)
local z0, z1 = cale(lieu.centre.z - R, math.floor), cale(lieu.centre.z + R, math.ceil)
if lieu.rectangle then
	x0, x1, z0, z1 = lieu.rectangle.x0, lieu.rectangle.x1, lieu.rectangle.z0, lieu.rectangle.z1
end
local nx, nz = (x1 - x0) / VOXEL, (z1 - z0) / VOXEL
local hauteurs, matieres, eau, mini, maxi = {}, {}, {}, math.huge, -math.huge
for i = 0, nx - 1 do
	for k = 0, nz - 1 do
		local h, m, niveau = colonne(x0 + (i + 0.5) * VOXEL, z0 + (k + 0.5) * VOXEL)
		table.insert(hauteurs, h)
		table.insert(matieres, m)
		if niveau then
			table.insert(eau, string.format("%d,%d,%.1f", i, k, niveau))
		end
		mini, maxi = math.min(mini, h), math.max(maxi, h)
	end
end
local pas = (maxi - mini) / 8099

-- Écriture ----------------------------------------------------------------------------------------------------
local racine = Instance.new("Model")
racine.Name = "Lot"
local function texte(nom, valeur, parent)
	local v = Instance.new("StringValue")
	v.Name, v.Value, v.Parent = nom, valeur, parent or racine
	return v
end
local function signe(v)
	return string.char(35 + v + (if v >= 57 then 1 else 0))
end
local solDossier = Instance.new("Folder")
solDossier.Name, solDossier.Parent = "Sol", racine
for b = 0, math.ceil(nx / BANDE) - 1 do
	local morceaux = {}
	for i = b * BANDE, math.min(nx, (b + 1) * BANDE) - 1 do
		for k = 0, nz - 1 do
			local o = i * nz + k + 1
			local q = math.clamp(math.round((hauteurs[o] - mini) / pas), 0, 8099)
			table.insert(morceaux, signe(q // 90) .. signe(q % 90) .. signe(matieres[o]))
		end
	end
	texte("B" .. b, table.concat(morceaux), solDossier)
end
texte("Eau", table.concat(eau, ";"))
local lignes = {}
for _, b in plan.batiments do
	table.insert(
		lignes,
		string.format("%s %.2f %.2f %.2f %.4f %d", b.modele, b.x, b.y, b.z, b.yaw, b.ilot)
	)
end
texte("Batiments", table.concat(lignes, "\n"))
local tailles = {}
for nom, f in meubles do
	tailles[nom] = f.taille
end
local objets = Mobilier(lieu, plan, tailles)
lignes = {}
for _, o in objets do
	table.insert(
		lignes,
		string.format("%s %.2f %.2f %.2f %.1f", o.nom, o.x, sol(o.x, o.z), o.z, o.yaw)
	)
end
texte("Mobilier", table.concat(lignes, "\n"))
lignes = {}
for _, a in plan.arbres do
	table.insert(lignes, string.format("%.1f %.2f %.1f", a.x, sol(a.x, a.z), a.z))
end
texte("Arbres", table.concat(lignes, "\n"))
lignes = {}
for nom, f in meubles do
	local morceaux = {}
	for role, p in f.pieces do
		table.insert(
			morceaux,
			string.format(
				"%s:%g,%g,%g,%d,%d,%d",
				role,
				p.c[1],
				p.c[2],
				p.c[3],
				p.couleur[1],
				p.couleur[2],
				p.couleur[3]
			)
		)
	end
	table.insert(lignes, nom .. " " .. table.concat(morceaux, " "))
end
table.sort(lignes)
texte("Meubles", table.concat(lignes, "\n"))
for nom, fichier in
	{ Terrain = "aureval_terrain", Pose = "aureval_pose", Meubles_outil = "aureval_meubles" }
do
	local m = Instance.new("ModuleScript")
	m.Name, m.Source, m.Parent = nom, fs.readFile(`tools/studio/villes/{fichier}.luau`), racine
end
for cle, v in
	{
		Lieu = lieu.id,
		X0 = x0,
		Z0 = z0,
		NX = nx,
		NZ = nz,
		Mini = mini,
		Pas = pas,
		Cases = table.concat(noms, ","),
		AssetMobilier = tostring(
			envois.mobilier_aureval and string.format("%d", envois.mobilier_aureval.numero) or ""
		),
	}
do
	racine:SetAttribute(cle, v)
end
fs.writeFile(sortie, roblox.serializeModel({ racine }))
print(
	string.format(
		"%s : rectangle x[%d, %d] z[%d, %d], %d colonnes, sol %.1f à %.1f, %d eau, %d bâtiments, %d meubles, cases %s, %d Ko",
		lieu.id,
		x0,
		x1,
		z0,
		z1,
		nx * nz,
		mini,
		maxi,
		#eau,
		#plan.batiments,
		#objets,
		table.concat(noms, ","),
		#fs.readFile(sortie) // 1024
	)
)
