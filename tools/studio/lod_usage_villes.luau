-- LECTURE SEULE (ne touche ni la caméra ni la scène). Pour chaque ville, compte par nom les exemplaires de modèles
-- à mailles (MeshPart) dont le pivot est à moins de RAYON studs du centre de la ville. Renvoie du JSON
-- {ville: {nom: nombre}}. Sortie à enregistrer dans tools/studio/lod_usage_villes.json pour lod_plan.py.
local RAYON = 450 -- studs : même portée que tools/studio/audit_corps.luau (RANGE)
local VILLES = {
	anse_aux_mouettes = Vector3.new(0, 0, 250),
	port_de_mareval = Vector3.new(-620, 0, 650),
	brechemoulin = Vector3.new(434, 0, -720),
}
local World = workspace:FindFirstChild("World")
if not World then
	return "{}"
end
local resultat: { [string]: { [string]: number } } = {}
for ville in VILLES do
	resultat[ville] = {}
end
for _, item in World:GetDescendants() do
	if item:IsA("Model") and item:FindFirstChildWhichIsA("MeshPart") and not item:FindFirstChildOfClass("Humanoid") then
		local pivot = item:GetPivot().Position
		local nom = item.Name:gsub("%.%d+$", "")
		for ville, centre in VILLES do
			local d = Vector3.new(pivot.X - centre.X, 0, pivot.Z - centre.Z).Magnitude
			if d <= RAYON then
				resultat[ville][nom] = (resultat[ville][nom] or 0) + 1
			end
		end
	end
end
return game:GetService("HttpService"):JSONEncode(resultat)
