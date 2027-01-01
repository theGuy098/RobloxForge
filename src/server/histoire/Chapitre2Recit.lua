--!strict
-- Le récit que joue le serveur, chapitres 2 et 3 compris. Ils restent côté serveur (secret d'auteur) : le client
-- n'a donc pas leurs textes. Ce module les lit ici et rend les scènes déjà traduites pour le joueur.

local Recit: any
local RecitComplet: any
local Lieux: any
local Histoire: any
local Prologue: any
local Chapitre1: any
local Chapitre2: any
local Chapitre3: any
if game ~= nil then
	local shared = (game :: any):GetService("ReplicatedStorage"):WaitForChild("Shared")
	local here = (script :: any).Parent
	Recit = (require :: any)(shared.data.histoire.Recit)
	Lieux = (require :: any)(shared.data.histoire.Lieux)
	Histoire = (require :: any)(shared.data.textes.Histoire)
	Prologue = (require :: any)(shared.data.histoire.Prologue)
	local module = shared.data.histoire:FindFirstChild("Chapitre1")
	Chapitre1 = if module ~= nil then (require :: any)(module) else nil
	RecitComplet = (require :: any)(here.RecitComplet)
	Chapitre2 = (require :: any)(here.Chapitre2)
	Chapitre3 = (require :: any)(here.Chapitre3)
else
	Recit = (require :: any)("../../shared/data/histoire/Recit")
	Lieux = (require :: any)("../../shared/data/histoire/Lieux")
	Histoire = (require :: any)("../../shared/data/textes/Histoire")
	Prologue = (require :: any)("../../shared/data/histoire/Prologue")
	Chapitre1 = (require :: any)("../../shared/data/histoire/Chapitre1")
	RecitComplet = (require :: any)("./RecitComplet")
	Chapitre2 = (require :: any)("./Chapitre2")
	Chapitre3 = (require :: any)("./Chapitre3")
end

local function assemble(): any
	-- Sans le chapitre 1, les chapitres 2 et 3 ne se joue pas : l'histoire s'arrête devant.
	if Chapitre1 == nil then
		return table.clone(RecitComplet)
	end
	for _, chapitre in { Chapitre2, Chapitre3 } do
		for id, centre in chapitre.centres do
			Lieux.centres[id] = centre
		end
	end
	local story = RecitComplet.complete(Recit.build({ Prologue, Chapitre1, Chapitre2, Chapitre3 }))
	story.retours = {}
	for _, chapitre in { Chapitre2, Chapitre3 } do
		for scene, retours in chapitre.retours do
			story.retours[scene] = retours
		end
	end
	return story
end

local Chapitre2Recit = assemble()

-- Texte que le client n'a pas (chapitre gardé au serveur), dans la langue demandée. Nil pour une clé qu'il
-- connaît : il la traduira lui-même.
function Chapitre2Recit.secret(key: string, langue: string?): string?
	local texts = Chapitre2Recit.textes
	if Histoire.fr[key] ~= nil or texts.fr[key] == nil then
		return nil
	end
	return texts[if langue == "en" then "en" else "fr"][key]
end

-- Scène à envoyer : telle quelle si le client a ses textes, sinon une copie déjà traduite (`keyed` faux).
function Chapitre2Recit.scene(scene: any, langue: string?): any
	local first = scene.nodes[scene.start]
	if Chapitre2Recit.secret(first.text) == nil then
		return scene
	end
	local lang = if langue == "en" then "en" else "fr"
	local function lire(key: string): string
		return Chapitre2Recit.textes[lang][key] or Histoire[lang][key] or key
	end
	local copy = table.clone(scene)
	copy.keyed = false
	copy.nodes = {}
	for name, node in scene.nodes do
		local translated = table.clone(node)
		translated.speaker = lire(node.speaker)
		translated.text = lire(node.text)
		translated.choices = {}
		for index, choice in node.choices do
			local option = table.clone(choice)
			option.text = lire(choice.text)
			translated.choices[index] = option
		end
		copy.nodes[name] = translated
	end
	return copy
end

return Chapitre2Recit
