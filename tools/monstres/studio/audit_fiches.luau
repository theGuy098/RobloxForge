-- Audit en lecture seule des 38 modèles des fiches dans ReplicatedStorage.MonsterVisuals.
-- Compare chaque gabarit à ce que devraient être ses pièces (rigs_fiches.lua) et ses couleurs (rigs_fiches_couleurs.lua) :
--  * pièces manquantes (maillages attendus absents), articulations manquantes, pièces libres (non reliées à Racine) ;
--  * couleurs perdues : écart de couleur (plus grand écart de canal, 0 à 255) entre le maillage et la couleur du rôle ;
--  * matières : maillages dont la matière diffère de celle attendue ;
--  * hauteur mesurée contre la hauteur du rig, écart au sol de la boîte (min Y des pièces visibles - Racine.Y).
-- Ne crée ni ne modifie rien (les clones de mesure ne sont pas parentés). Renvoie un tableau texte trié par gravité.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Rigs = require(Shared.data.monstres.rigs_fiches)
local Couleurs = require(Shared.data.monstres.rigs_fiches_couleurs)
local Squelettes = require(Shared.data.monstres.squelettes)
local ModelAnimator =
	require(game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator)
local mv = RS.MonsterVisuals

local EPS_COULEUR = 25 -- écart de canal (0-255) au-delà duquel on parle de couleur perdue
local lignes = {}
for id, rig in Rigs do
	local m = mv:FindFirstChild(id)
	if not m then
		table.insert(lignes, { gravite = 1000, texte = id .. " : ABSENT de MonsterVisuals" })
		continue
	end
	local attendus = {}
	local nAttendus = 0
	for art, roles in rig.parties do
		for role in roles do
			attendus[art .. "__" .. role] = true
			nAttendus += 1
		end
	end
	local maillages, nMotors = 0, 0
	local trouves = {}
	local ecartMax, ecartSomme, nCouleur, nPerdues, nMatiere = 0, 0, 0, 0, 0
	local perdues = {}
	local roleCols = Couleurs[id] or {}
	local minY, maxY = math.huge, -math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") then
			nMotors += 1
		elseif d:IsA("MeshPart") then
			maillages += 1
			local art, role = string.match(d.Name, "^Monstre_.-__(.-)__(.+)$")
			if art then
				trouves[art .. "__" .. role] = true
				local att = roleCols[role]
				if att then
					local r, g, b =
						math.round(att[1] * 255), math.round(att[2] * 255), math.round(att[3] * 255)
					local e = math.max(
						math.abs(d.Color.R * 255 - r),
						math.abs(d.Color.G * 255 - g),
						math.abs(d.Color.B * 255 - b)
					)
					ecartSomme += e
					nCouleur += 1
					ecartMax = math.max(ecartMax, e)
					if e > EPS_COULEUR then
						nPerdues += 1
						perdues[role] =
							string.format("%d>%d,%d,%d", math.round(d.Color.R * 255), r, g, b)
					end
					if d.Material.Name ~= att[4] then
						nMatiere += 1
					end
				end
			end
			if d.Transparency < 1 then
				local cf, s = d.CFrame, d.Size
				local demi = (
					cf.RightVector:Abs() * s.X
					+ cf.UpVector:Abs() * s.Y
					+ cf.LookVector:Abs() * s.Z
				) / 2
				minY = math.min(minY, cf.Position.Y - demi.Y)
				maxY = math.max(maxY, cf.Position.Y + demi.Y)
			end
		end
	end
	local manquantes = {}
	for cle in attendus do
		if not trouves[cle] then
			table.insert(manquantes, cle)
		end
	end
	table.sort(manquantes)
	local squelette = Squelettes[rig.morphotype]
	local nArt = squelette and #squelette or 0
	local racine = m.PrimaryPart
	local libres = -1
	local ok, res = pcall(function()
		local c = m:Clone()
		local r = ModelAnimator.new(c)
		local n = #r.libres
		c:Destroy()
		return n
	end)
	if ok then
		libres = res
	end
	local hauteur = maxY - minY
	local ecartH = (hauteur - rig.hauteur) / rig.hauteur
	local sol = if racine then minY - racine.Position.Y else 0
	local nCols = 0
	for _ in roleCols do
		nCols += 1
	end
	local gravite = #manquantes * 3
		+ nPerdues * 2
		+ (if libres > 0 then libres * 2 else 0)
		+ (if nMotors < nArt then (nArt - nMotors) * 1.5 else 0)
		+ nMatiere * 0.5
		+ (if math.abs(ecartH) > 0.15 then 6 else 0)
		+ (if math.abs(sol) > 0.1 then 4 else 0)
	local perdTxt = {}
	for role, t in perdues do
		table.insert(perdTxt, role .. " " .. t)
	end
	table.sort(perdTxt)
	table.insert(lignes, {
		gravite = gravite,
		texte = string.format(
			"%-26s %-12s g=%5.1f maill %d/%d manq %d joints %d/%d libres %d coul>%d: %d/%d (max %.0f moy %.1f) matiere!= %d H %.2f/%.2f (%+.0f%%) sol %+.2f%s%s",
			id,
			rig.morphotype,
			gravite,
			maillages,
			nAttendus,
			#manquantes,
			nMotors,
			nArt,
			libres,
			EPS_COULEUR,
			nPerdues,
			nCouleur,
			ecartMax,
			if nCouleur > 0 then ecartSomme / nCouleur else 0,
			nMatiere,
			hauteur,
			rig.hauteur,
			ecartH * 100,
			sol,
			if #manquantes > 0
				then " | MANQUE " .. table.concat(manquantes, ",", 1, math.min(#manquantes, 6))
				else "",
			if #perdTxt > 0
				then " | COULEURS " .. table.concat(perdTxt, "; ", 1, math.min(#perdTxt, 6))
				else ""
		),
	})
end
table.sort(lignes, function(a, b)
	return a.gravite > b.gravite
end)
local out = {}
for _, l in lignes do
	table.insert(out, l.texte)
end
return table.concat(out, "\n")
