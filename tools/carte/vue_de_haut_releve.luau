-- Relevé des bâtiments et des arbres posés, pour tools/carte/vue_de_haut.py. À lancer dans Studio (lecture seule) ; le
-- texte rendu se range dans tools/carte/vue_de_haut_<lieu>.json : `batiments` { nom, x, z, lacet }, `especes`
-- { numéro = { nom, { pièce = couleur } } }, `arbres` { numéro, x, z, largeur }.
local LIEU = "ValDAube"
local racine = workspace.Carte[LIEU]
local batiments, especes, arbres = {}, {}, {}
for _, dossier in { racine:FindFirstChild("Village") } do
	for _, modele in dossier:GetChildren() do
		local pose = modele:GetPivot()
		local _, lacet = pose:ToOrientation()
		-- L'outil de pose note le vrai modèle ; à défaut, « maison_ronde_-57_7087 » le porte dans son nom.
		local nom = modele:GetAttribute("Modele")
			or string.match(modele.Name, "^(.-)_%-?%d+_%-?%d+$")
			or modele.Name
		table.insert(batiments, { nom, pose.X, pose.Z, math.deg(lacet) })
	end
end
local numeros, suivant = {}, 0
for _, arbre in racine.Arbres:GetChildren() do
	if numeros[arbre.Name] == nil then
		suivant += 1
		numeros[arbre.Name] = suivant
		local couleurs = {}
		for _, piece in arbre:GetDescendants() do
			if piece:IsA("BasePart") then
				local c = piece.Color
				couleurs[piece.Name] = { c.R * 255 // 1, c.G * 255 // 1, c.B * 255 // 1 }
			end
		end
		especes[tostring(suivant)] = { arbre.Name, couleurs }
	end
	local place = arbre:GetPivot().Position
	local _, taille = arbre:GetBoundingBox()
	table.insert(arbres, {
		numeros[arbre.Name],
		math.round(place.X),
		math.round(place.Z),
		math.round(math.max(taille.X, taille.Z)),
	})
end
return game:GetService("HttpService")
	:JSONEncode({ batiments = batiments, especes = especes, arbres = arbres })
