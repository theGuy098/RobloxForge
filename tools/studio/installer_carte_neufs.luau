-- Range les meubles des services importés par le 3D Importer (art/export/carte/mobilier_services/<nom>.glb, voir
-- IMPORT_STUDIO.md) dans ReplicatedStorage.CarteVisuals.mobilier_services.<nom> : pivot au sol au milieu du meuble,
-- façade vers +z, attribut OrigineAuSol, pièces nommées Wood, Stone... sans collision (les boîtes de collision sont
-- posées en jeu par MobilierServicesService, d'après data/MobilierServicesData).
-- À lancer en mode Edit (barre de commande ou MCP execute_luau). Relançable : l'ancien gabarit de même nom va dans
-- ServerStorage.AnciensModeles.mobilier_services. Ne publie rien, n'enregistre rien. NON ESSAYÉ DANS STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local DOMAINE = "mobilier_services"
-- Écart toléré (studs) entre les centres des pièces importées et ceux du GLB.
local TOLERANCE = 0.25

-- Centre de chaque pièce dans le GLB (axes Roblox, origine au sol) et couleur par défaut du manifeste.
-- stylua: ignore
local DATA: { [string]: { [string]: { c: { number }, rgb: { number } } } } = {
	coffre_de_ville = { Cloth = { c = { 0, 5.75, 1.21 }, rgb = { 59, 93, 156 } }, Metal = { c = { -0.001, 4.078, 0.132 }, rgb = { 246, 192, 109 } }, Stone = { c = { 0, 0.375, 0 }, rgb = { 221, 214, 196 } }, Wood = { c = { 0, 4.585, -0.1 }, rgb = { 159, 115, 75 } } },
	comptoir_marche = { Cloth = { c = { 0, 4.78, -0.706 }, rgb = { 240, 228, 199 } }, Metal = { c = { 0.14, 4.54, 0.643 }, rgb = { 226, 178, 77 } }, Paper = { c = { -2.9, 3.54, 0.3 }, rgb = { 207, 201, 177 } }, Stone = { c = { 0.019, 0.241, -0.393 }, rgb = { 200, 184, 158 } }, Wood = { c = { 0, 4.635, -1.293 }, rgb = { 183, 134, 88 } } },
	tableau_primes = { Cloth = { c = { 0, 5.398, 0.53 }, rgb = { 177, 62, 51 } }, Metal = { c = { 0, 5.78, 0.172 }, rgb = { 242, 198, 207 } }, Paper = { c = { -0.02, 4.354, 0.53 }, rgb = { 218, 210, 183 } }, Stone = { c = { -0.006, 0.241, 0 }, rgb = { 188, 180, 161 } }, Wood = { c = { 0, 4.1, -0.506 }, rgb = { 117, 82, 54 } } },
	guichet_guilde = { Cloth = { c = { 0, 6.693, 2.08 }, rgb = { 226, 211, 183 } }, Glow = { c = { 0, 7.136, -0.3 }, rgb = { 231, 156, 73 } }, Metal = { c = { 0, 6.479, 1.156 }, rgb = { 232, 182, 85 } }, Paper = { c = { -1.244, 3.75, 0.44 }, rgb = { 235, 219, 186 } }, Stone = { c = { 0, 4.05, -0.1 }, rgb = { 201, 193, 173 } }, Wood = { c = { 0, 5.135, -0.017 }, rgb = { 171, 129, 88 } } },
	poste_passeur = { Cloth = { c = { 0.272, 2.9, 0.337 }, rgb = { 207, 176, 148 } }, Glow = { c = { 2.05, 7.748, -1 }, rgb = { 238, 162, 76 } }, Metal = { c = { 1.737, 5.2, 0.07 }, rgb = { 250, 200, 106 } }, Paper = { c = { 4.3, 4.7, -0.87 }, rgb = { 226, 218, 189 } }, Stone = { c = { -1.942, 0.75, 0.026 }, rgb = { 212, 199, 176 } }, Wood = { c = { -0.175, 4.8, 0.095 }, rgb = { 170, 127, 86 } } },
	guerite_garde = { Cloth = { c = { 1.049, 5.551, 1.557 }, rgb = { 208, 177, 142 } }, Glow = { c = { 0, 6.636, 0.2 }, rgb = { 231, 156, 73 } }, Metal = { c = { 0.276, 8.93, 0.77 }, rgb = { 224, 182, 188 } }, Paper = { c = { 2.9, 2.99, -0.2 }, rgb = { 226, 214, 183 } }, Stone = { c = { 0, 0.175, -0.05 }, rgb = { 197, 186, 165 } }, Wood = { c = { 0.455, 5.94, -0.048 }, rgb = { 162, 113, 76 } } },
	enclume_forge = { Glow = { c = { -0.276, 3.34, 0.055 }, rgb = { 226, 99, 39 } }, Metal = { c = { 0.525, 1.892, 0.057 }, rgb = { 103, 101, 104 } }, Wood = { c = { 0.014, 1.76, 0 }, rgb = { 174, 127, 84 } } },
	foyer_forge = { Glow = { c = { -0.084, 3.799, 0.03 }, rgb = { 219, 149, 71 } }, Metal = { c = { 0.22, 5.775, 0.07 }, rgb = { 249, 193, 119 } }, Stone = { c = { 0, 6, 0 }, rgb = { 210, 198, 178 } }, Wood = { c = { 3.183, 2.205, -0.451 }, rgb = { 179, 135, 92 } } },
	meule_aiguiser = { Metal = { c = { 0.148, 3.591, 0.707 }, rgb = { 241, 190, 195 } }, Stone = { c = { 0, 2.7, 0 }, rgb = { 207, 191, 165 } }, Water = { c = { 0, 0.91, 0 }, rgb = { 84, 125, 131 } }, Wood = { c = { 0.275, 2.75, 0.075 }, rgb = { 178, 130, 85 } } },
	bac_trempe = { Metal = { c = { 0.579, 2.718, 0.101 }, rgb = { 208, 168, 164 } }, Water = { c = { 0, 1.125, 0 }, rgb = { 74, 114, 124 } }, Wood = { c = { 0.584, 2.8, -0.251 }, rgb = { 174, 130, 88 } } },
	etabli_artisan = { Cloth = { c = { -2.142, 4.055, -0.042 }, rgb = { 205, 193, 170 } }, Metal = { c = { -0.3, 4.294, 0.75 }, rgb = { 209, 167, 169 } }, Paper = { c = { -0.308, 4.09, 0.011 }, rgb = { 222, 216, 189 } }, Wood = { c = { 0, 3.45, 0.18 }, rgb = { 177, 130, 85 } } },
	cellule_prison = { Cloth = { c = { -1.141, 0.87, -1.424 }, rgb = { 219, 206, 180 } }, Metal = { c = { 0, 4.575, 2.303 }, rgb = { 220, 175, 109 } }, Stone = { c = { 0, 4.15, 0 }, rgb = { 220, 206, 188 } }, Wood = { c = { -0.268, 1.815, 0.3 }, rgb = { 163, 119, 77 } } },
	grille_egout = { Cloth = { c = { -0.124, 2.475, 0.709 }, rgb = { 94, 123, 67 } }, Metal = { c = { 0, 2.706, 0.727 }, rgb = { 98, 97, 100 } }, Stone = { c = { 0, 3.299, 0.103 }, rgb = { 224, 214, 193 } }, Water = { c = { 0.023, 0.21, 0.775 }, rgb = { 96, 145, 155 } } },
}

local function dossier(parent: Instance, nom: string): Instance
	local trouve = parent:FindFirstChild(nom)
	if trouve == nil then
		local neuf = Instance.new("Folder")
		neuf.Name = nom
		neuf.Parent = parent
		return neuf
	end
	return trouve
end

-- « coffre_de_ville__Wood.001 » -> « Wood »
local function nomPiece(nom: string): string
	return (nom:gsub("^.*__", ""):gsub("%.%d+$", ""):gsub("%d+$", ""))
end

local function importe(nom: string): Instance?
	return Workspace:FindFirstChild(nom, true) or ServerStorage:FindFirstChild(nom)
end

-- Repère du GLB dans la place : quart de tour et position qui collent le mieux aux centres des pièces.
local function caler(pieces: { MeshPart }, fiche): (CFrame?, number)
	local meilleur: CFrame? = nil
	local ecart = math.huge
	for quart = 0, 3 do
		local tour = CFrame.Angles(0, quart * math.pi / 2, 0)
		local somme = Vector3.zero
		local paires = {}
		for _, piece in pieces do
			local c = fiche[nomPiece(piece.Name)].c
			local voulu = tour * Vector3.new(c[1], c[2], c[3])
			somme += piece.Position - voulu
			table.insert(paires, { piece.Position, voulu })
		end
		local origine = somme / #paires
		local pire = 0
		for _, paire in paires do
			pire = math.max(pire, (paire[1] - paire[2] - origine).Magnitude)
		end
		if pire < ecart then
			meilleur, ecart = CFrame.new(origine) * tour, pire
		end
	end
	return meilleur, ecart
end

local racine = dossier(dossier(ReplicatedStorage, "CarteVisuals"), DOMAINE)
local compte, journal = 0, {}

for nom, fiche in DATA do
	local source = importe(nom)
	if source == nil then
		if racine:FindFirstChild(nom) == nil then
			table.insert(journal, `{nom} : à importer`)
		end
		continue
	end

	local modele = Instance.new("Model")
	modele.Name = nom
	local pieces: { MeshPart } = {}
	local vues: { [string]: boolean } = {}
	local inconnue: string? = nil
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local role = nomPiece(d.Name)
			if fiche[role] == nil then
				inconnue = d.Name
				break
			end
			local copie = d:Clone()
			copie:ClearAllChildren()
			for _, enfant in d:GetChildren() do
				if enfant:IsA("SurfaceAppearance") then
					enfant:Clone().Parent = copie
				end
			end
			copie.Parent = modele
			vues[role] = true
			table.insert(pieces, copie)
		end
	end
	local manque: { string } = {}
	for role in fiche do
		if not vues[role] then
			table.insert(manque, role)
		end
	end
	if inconnue or #manque > 0 then
		table.insert(
			journal,
			`{nom} : REFUSÉ, pièce {inconnue or "manquante : " .. table.concat(manque, ", ")}`
		)
		modele:Destroy()
		continue
	end

	local repere, ecart = caler(pieces, fiche)
	if repere == nil or ecart > TOLERANCE then
		table.insert(
			journal,
			`{nom} : REFUSÉ, écart de {string.format("%.2f", ecart)} stud (échelle ou axes à l'import)`
		)
		modele:Destroy()
		continue
	end

	local inverse = repere:Inverse()
	for _, piece in pieces do
		local role = nomPiece(piece.Name)
		local rgb = fiche[role].rgb
		piece.CFrame = inverse * piece.CFrame
		piece.Name = role
		piece.Anchored = true
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		piece.Material = if role == "Glow"
			then Enum.Material.Neon
			elseif role == "Water" then Enum.Material.Glass
			else Enum.Material.SmoothPlastic
		piece.Transparency = if role == "Water" then 0.35 else 0
		piece.CastShadow = role ~= "Glow" and role ~= "Water"
	end
	modele.WorldPivot = CFrame.identity
	modele:SetAttribute("OrigineAuSol", true)

	local ancien = racine:FindFirstChild(nom)
	if ancien then
		ancien.Parent = dossier(dossier(ServerStorage, "AnciensModeles"), DOMAINE)
	end
	modele.Parent = racine
	compte += 1
end

table.sort(journal)
local total = 0
for nom in DATA do
	if racine:FindFirstChild(nom) then
		total += 1
	end
end
local bilan =
	`[mobilier_services] rangés maintenant : {compte}, présents : {total} sur 13\n{table.concat(
		journal,
		"\n"
	)}`
print(bilan)
return bilan
