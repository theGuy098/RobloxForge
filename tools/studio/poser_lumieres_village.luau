--!nocheck
-- Lumières du village POSÉES EN DUR, pour la place sans script : une PointLight « LumierePosee » sur chaque attache
-- « PointCarte » nommée « lumiere » (attributs Portee, Intensite, Couleur). Version sobre : visibles à 16 h 36 sans
-- éblouir, chaudes à l'intérieur. En Edit, sous verrou, après poser_village.luau ; relançable, n'enregistre rien.
-- Quand les scripts tournent, NightLightsController les éteint et prend la main (NightLightsData.STATIC_NAME).
-- Annuler : détruire les PointLight « LumierePosee ».
local NOM = "LumierePosee"
local PORTEE, PORTEE_MAX = 1.5, 48 -- mêmes échelles que NightLightsData
local DEHORS, DEDANS = 0.9, 0.5 -- éclat par unité d'Intensite : lanterne d'une porte ; salle ou foyer (murs clairs)
local CREME, PART_CREME = Color3.fromRGB(255, 220, 186), 0.45 -- à l'intérieur seulement
local SEUIL_DEDANS = 1.8 -- NightLightsData.INDOOR_INTENSITY
local village = workspace.Carte.ValDAube.Village
local posees, ombres = 0, 0
for _, maison in village:GetChildren() do
	local points = maison:FindFirstChild("Points")
	for _, a in if points then points:GetChildren() else {} do
		if a.Name == "lumiere" and a:GetAttribute("Portee") then
			local l = a:FindFirstChild(NOM) or Instance.new("PointLight")
			local dedans = a:GetAttribute("Intensite") >= SEUIL_DEDANS
			l.Name = NOM
			l.Range = math.min(a:GetAttribute("Portee") * PORTEE, PORTEE_MAX)
			l.Brightness = a:GetAttribute("Intensite") * (if dedans then DEDANS else DEHORS)
			local teinte = a:GetAttribute("Couleur")
			l.Color = if dedans then teinte:Lerp(CREME, PART_CREME) else teinte
			-- Une ombre seulement à l'intérieur (sinon la lumière traverse le mur) : deux à l'auberge, une à la forge.
			l.Shadows, l.Enabled = dedans, true
			l.Parent = a
			posees += 1
			ombres += if dedans then 1 else 0
		end
	end
end
return posees .. " lumières posées, dont " .. ombres .. " avec ombre"
