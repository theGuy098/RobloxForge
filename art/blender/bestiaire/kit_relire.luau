-- Relit un animations.rbxmx avec le lecteur de fichiers Roblox de lune et compte ce qu'il contient (appelé par kit_anim.py).
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local racines = roblox.deserializeModel(fs.readFile(process.args[1]))
assert(#racines == 1 and racines[1].ClassName == "Folder", "un seul dossier attendu")
local total = { Keyframe = 0, Pose = 0, KeyframeMarker = 0 }
local noms = {}
for _, sequence in racines[1]:GetChildren() do
	assert(sequence.ClassName == "KeyframeSequence", sequence.ClassName)
	table.insert(noms, sequence.Name)
	local dernier = -1
	for _, item in sequence:GetDescendants() do
		total[item.ClassName] += 1
	end
	for _, image in sequence:GetChildren() do
		assert(image.Time > dernier, "images dans le désordre")
		dernier = image.Time
	end
end
print(`{#noms} séquences ({table.concat(noms, ", ")}), {total.Keyframe} images, {total.Pose} poses, {total.KeyframeMarker} repères`)
