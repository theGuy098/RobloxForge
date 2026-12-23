-- RETOUR ARRIÈRE de tools/studio/slim_grouper.luau : remet chaque modèle dans son parent d'origine (l'attribut
-- SlimOrigine vaut le nom complet de ce parent, qui est aussi le parent de la grappe), retire l'attribut puis
-- détruit les grappes vides (créées par le script : attribut SlimTech). À lancer en Edit avec execute_luau.
-- Ne supprime jamais un modèle non vide ni un modèle sans l'attribut SlimTech.
local BATCH = 20 -- modèles remis en place entre deux pauses

local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end

local holders = {}
for _, d in World:GetDescendants() do
	if d:IsA("Model") and d:GetAttribute("SlimTech") == true then
		table.insert(holders, d)
	end
end

local restored, removed, lost = 0, 0, 0
for _, holder in holders do
	local parent = holder.Parent
	for _, member in holder:GetChildren() do
		if member:IsA("Model") and parent ~= nil then
			member:SetAttribute("SlimOrigine", nil)
			member.Parent = parent
			restored += 1
			if restored % BATCH == 0 then
				task.wait()
			end
		else
			lost += 1
		end
	end
	if #holder:GetChildren() == 0 then
		holder:Destroy()
		removed += 1
	end
end
return string.format(
	"ANNULÉ : %d modèles remis en place, %d grappes retirées, %d éléments non déplacés",
	restored,
	removed,
	lost
)
