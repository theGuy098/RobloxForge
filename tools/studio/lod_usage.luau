-- LECTURE SEULE. Compte, par nom de modèle, les exemplaires de MeshPart posés dans Workspace.World (un exemplaire =
-- un Model nommé comme son modèle source dans ReplicatedStorage.CarteVisuals). Renvoie du JSON : {"nom": nombre}.
-- À lancer en Edit avec execute_luau ; enregistrer la sortie dans tools/studio/lod_usage.json pour tools/studio/lod_plan.py.
local World = workspace:FindFirstChild("World")
if not World then
	return "{}"
end
local counts: { [string]: number } = {}
for _, item in World:GetDescendants() do
	if item:IsA("Model") and item:FindFirstChildWhichIsA("MeshPart") and not item:FindFirstChildOfClass("Humanoid") then
		local name = item.Name:gsub("%.%d+$", "")
		counts[name] = (counts[name] or 0) + 1
	end
end
return game:GetService("HttpService"):JSONEncode(counts)
