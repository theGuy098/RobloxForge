--!nocheck
-- Prépare ServerStorage.BibliothequeVegetation.{proche,moyen,loin} pour le service VegetationContinent : les lots veg_*
-- (tools/carte/lots_vegetation.py) assemblés par la Fabrique, habillés de leurs planches de feuilles, et les arbres
-- feuillus acceptés du Val d'Aube copiés de ServerStorage.ArbresPetitesFeuilles. En Edit, sous verrou, relançable.
-- Avant de lancer : remplir LOTS (tools/carte/envois_lots.json) et PLANCHES (images envoyées).
local LOTS = { -- numéros des .rbxm veg_*
	veg_coniferes_a = 0,
	veg_coniferes_b = 0,
	veg_cote_givre = 0,
	veg_regions = 0,
	veg_buissons = 0,
	veg_plantes = 0,
}
local PLANCHES = { -- images de art/export/vegetation
	rameaux_c = "",
	rameaux_c_clair = "",
	rameaux_d = "",
	rameaux_e = "",
	buissons_pre = "",
	plantes_pre = "",
	ecorces_couleur = "rbxassetid://120981039626918",
	ecorces_relief = "rbxassetid://103077911287513",
}
local RUGOSITE = "rbxassetid://122044125330147" -- blanc : sans lui les feuilles brillent à contre-jour
local SECONDES = 100

local SS = game:GetService("ServerStorage")
for nom, id in PLANCHES do
	assert(id ~= "", "planche à envoyer d'abord : " .. nom)
end
for nom, id in LOTS do
	assert(id ~= 0, "numéro de lot absent : " .. nom)
end

local function dossier(nom, parent)
	local d = parent:FindFirstChild(nom) or Instance.new("Folder")
	d.Name, d.Parent = nom, parent
	return d
end
local bib = dossier("BibliothequeVegetation", SS)
local rangs =
	{ [""] = dossier("proche", bib), _LOD1 = dossier("moyen", bib), _LOD2 = dossier("loin", bib) }

-- Planche d'une pièce, d'après le modèle et le nom de la pièce (manifestes d'Atelier).
local function planche(lot, modele, piece)
	if piece == "Tronc" then
		return "ecorces_couleur"
	elseif lot == "veg_buissons" then
		return "buissons_pre"
	elseif lot == "veg_plantes" then
		return "plantes_pre"
	elseif lot == "veg_cote_givre" then
		return "rameaux_d"
	elseif lot == "veg_regions" then
		return "rameaux_e"
	end
	return if modele == "melese_dore" then "rameaux_c_clair" else "rameaux_c"
end

local Fabrique = require(SS._Outils_carte.Fabrique:Clone())
local brut = "BibliothequeVegetation_brut"
local rapport = {}
for lot, numero in LOTS do
	table.insert(rapport, lot .. " : " .. Fabrique(numero, { bib = brut, secondes = SECONDES }))
	for _, m in SS[brut]:GetChildren() do
		if m:GetAttribute("Lot") ~= numero then
			continue
		end
		local base, niveau = m.Name, ""
		local b, n = string.match(m.Name, "^(.-)(_LOD%d)$")
		if b then
			base, niveau = b, n
		end
		local copie = m:Clone()
		copie.Name = base
		for _, p in copie.Visuel:GetChildren() do
			local herbe = lot == "veg_plantes"
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.CastShadow = not herbe and niveau ~= "_LOD2"
			if p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
				continue
			end
			local nom = planche(lot, base, p.Name)
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
				or Instance.new("SurfaceAppearance")
			sa.ColorMap = PLANCHES[nom]
			sa.Color = p.Color
			if nom == "ecorces_couleur" then
				sa.NormalMap = PLANCHES.ecorces_relief
			else
				sa.AlphaMode = Enum.AlphaMode.Transparency
				sa.RoughnessMap = RUGOSITE
				p.DoubleSided = lot ~= "veg_buissons" -- les cartes des buissons ont déjà leurs deux faces
			end
			sa.Parent = p
		end
		local rang = rangs[niveau]
		if rang:FindFirstChild(base) then
			rang[base]:Destroy()
		end
		copie.Parent = rang
	end
	task.wait()
end

-- Feuillus : mêmes modèles que le Val d'Aube, avec sa nuance moyenne.
local TONS = {
	Feuilles_ombre = Color3.fromRGB(28, 74, 44),
	Feuilles_milieu = Color3.fromRGB(74, 118, 52),
	Feuilles_lumiere = Color3.fromRGB(116, 146, 64),
	Fleurs = Color3.fromRGB(214, 194, 184),
	Tronc = Color3.fromRGB(128, 112, 94),
	Tronc_clair = Color3.fromRGB(211, 201, 188),
}
local feuillus = SS:FindFirstChild("ArbresPetitesFeuilles")
assert(
	feuillus,
	"ServerStorage.ArbresPetitesFeuilles absente (remplacer_arbres.luau, « bibliotheque »)"
)
for niveau, rang in { moyen = rangs._LOD1, loin = rangs._LOD2 } do
	for _, m in feuillus[niveau]:GetChildren() do
		local copie = m:Clone()
		for _, p in copie:GetChildren() do
			if TONS[p.Name] then
				p.Color = TONS[p.Name]
				if p:FindFirstChildOfClass("SurfaceAppearance") then
					p.SurfaceAppearance.Color = TONS[p.Name]
				end
			end
		end
		if rang:FindFirstChild(copie.Name) then
			rang[copie.Name]:Destroy()
		end
		copie.Parent = rang
	end
end
table.insert(
	rapport,
	string.format(
		"bibliothèque : %d proches, %d moyens, %d loin",
		#rangs[""]:GetChildren(),
		#rangs._LOD1:GetChildren(),
		#rangs._LOD2:GetChildren()
	)
)
return table.concat(rapport, "\n")
