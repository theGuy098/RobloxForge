--!nocheck
-- Met dans la place le code préparé par tools/studio/envoyer_code.py, lot par lot, sans Rojo. À lancer en Edit, sous
-- verrou. Python remplit les réglages ci-dessous et écrit une copie prête dans .claude/envoi/<profil>/.
--   ACTION = "poser"     : pose les lots DE à A (rejouable : un module identique n'est pas réécrit) ;
--   ACTION = "verifier"  : compare chaque module, longueur et texte, et retire ceux qui ne sont plus au manifeste ;
--   ACTION = "activer"   : allume les deux scripts d'entrée, seulement si « verifier » ne trouve rien ;
--   ACTION = "retirer"   : enlève tout ce que cet outil a posé, et rien d'autre.
-- Les scripts d'entrée restent éteints jusqu'à « activer » : un envoi coupé ne laisse jamais un jeu à moitié lancé.
local ACTION = "@ACTION@"
local PROFIL = "@PROFIL@"
local ADRESSE = "http://127.0.0.1:@PORT@/"
local DE, A = 1, 999
local PLACE = 137621574860810
local MARQUE = "EnvoiCode"

local HttpService = game:GetService("HttpService")
assert(game.PlaceId == PLACE, "ce n'est pas la place Orrevane")

local RACINES = {
	{ game:GetService("ReplicatedStorage"), "Shared" },
	{ game:GetService("ServerScriptService"), "Server" },
	{ game:GetService("ServerScriptService"), "ServerPackages" },
	{ game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"), "Client" },
}

local function lire(nom)
	return HttpService:JSONDecode(HttpService:GetAsync(ADRESSE .. nom, true))
end

if ACTION == "retirer" then
	local n = 0
	for _, r in RACINES do
		local trouve = r[1]:FindFirstChild(r[2])
		if trouve and trouve:GetAttribute(MARQUE) then
			trouve:Destroy()
			n += 1
		end
	end
	return `{n} dossier(s) de code retiré(s)`
end

local manifeste = lire("manifeste.json")
assert(manifeste.profil == PROFIL, "le serveur local sert un autre profil : " .. manifeste.profil)
local classes = {}
for _, m in manifeste.modules do
	classes[m.chemin] = m.classe
end

-- Objet d'un chemin « ReplicatedStorage/Shared/data/X » ; créé avec la bonne classe si `creer`.
local function objet(chemin, creer)
	local morceaux = string.split(chemin, "/")
	local ici, courant = game:GetService(morceaux[1]), morceaux[1]
	for i = 2, #morceaux do
		courant ..= "/" .. morceaux[i]
		local suivant = ici:FindFirstChild(morceaux[i])
		local classe = classes[courant] or "Folder"
		if creer and courant ~= "StarterPlayer/StarterPlayerScripts" then
			if suivant and not suivant:GetAttribute(MARQUE) then
				error(
					courant .. " existe déjà et ne vient pas de cet outil : rien n'est écrasé"
				)
			end
			if suivant == nil or suivant.ClassName ~= classe then
				local neuf = Instance.new(classe)
				neuf.Name = morceaux[i]
				neuf:SetAttribute(MARQUE, PROFIL)
				if neuf:IsA("BaseScript") then
					neuf.Enabled = false
				end
				if suivant then
					for _, enfant in suivant:GetChildren() do
						enfant.Parent = neuf
					end
					suivant:Destroy()
				end
				neuf.Parent = ici
				suivant = neuf
			end
		end
		if suivant == nil then
			return nil
		end
		ici = suivant
	end
	return ici
end

if ACTION == "poser" then
	local ecrits, pareils = 0, 0
	for lot = DE, math.min(A, manifeste.lots) do
		for _, m in lire(string.format("lot_%02d.json", lot)) do
			local script = objet(m.chemin, true)
			if script.Source == m.source then
				pareils += 1
			else
				script.Source = m.source
				ecrits += 1
			end
			assert(#script.Source == #m.source, "texte coupé par Studio : " .. m.chemin)
		end
		task.wait()
	end
	objet("ReplicatedStorage/Shared", true):SetAttribute("Profil", PROFIL)
	return `lots {DE} à {math.min(A, manifeste.lots)} sur {manifeste.lots} : {ecrits} écrits, {pareils} déjà à jour`
end

-- Vérification, commune à « verifier » et « activer ».
local ecarts, attendus = {}, {}
for lot = 1, manifeste.lots do
	for _, m in lire(string.format("lot_%02d.json", lot)) do
		attendus[m.chemin] = true
		local script = objet(m.chemin, false)
		if script == nil or not script:IsA("LuaSourceContainer") then
			table.insert(ecarts, m.chemin .. " : absent")
		elseif #script.Source ~= #m.source then
			table.insert(ecarts, `{m.chemin} : {#script.Source} caractères au lieu de {#m.source}`)
		elseif script.Source ~= m.source then
			table.insert(ecarts, m.chemin .. " : même longueur, texte différent")
		end
	end
	task.wait()
end
local retires = 0
local function nettoyer(ici, chemin)
	for _, enfant in ici:GetChildren() do
		local c = chemin .. "/" .. enfant.Name
		if enfant:IsA("LuaSourceContainer") and enfant:GetAttribute(MARQUE) and not attendus[c] then
			enfant:Destroy()
			retires += 1
		else
			nettoyer(enfant, c)
		end
	end
end
for _, r in RACINES do
	local trouve = r[1]:FindFirstChild(r[2])
	if trouve and trouve:GetAttribute(MARQUE) then
		local service = if r[2] == "Client" then "StarterPlayer/StarterPlayerScripts" else r[1].Name
		nettoyer(trouve, service .. "/" .. r[2])
	end
end
local resume =
	`{#manifeste.modules} modules attendus, {#ecarts} écart(s), {retires} ancien(s) retiré(s)`
if #ecarts > 0 then
	return resume .. "\n" .. table.concat(ecarts, "\n", 1, math.min(40, #ecarts))
end
if ACTION == "activer" then
	for _, chemin in { "ServerScriptService/Server", "StarterPlayer/StarterPlayerScripts/Client" } do
		objet(chemin, false).Enabled = true
	end
	return resume .. ", scripts d'entrée allumés"
end
return resume
