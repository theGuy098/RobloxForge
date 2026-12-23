--!nocheck
-- colorer_modeles_gris.luau : colore les MeshPart gris par defaut (import GLB) dans Studio (mode Edit).
-- Usage : coller dans execute_luau (Edit). DRY=true pour simuler. Traite par lots de BATCH, avec task.wait().
-- Couleurs : table COLORS (art/export/{arbres,batiments,decors,monstres}.json) puis repli par mot-cle du nom de piece.
local DRY = false
local BATCH = 200
local ROOTS = { workspace:FindFirstChild("World"), game:GetService("ReplicatedStorage"):FindFirstChild("MonsterVisuals"),
  game:GetService("ServerStorage") }
local SKIP = { WeaponVisuals = true, Docs = true, Tests = true, DevPackages = true, WorldGen = true }

local COLORS = {
	["Arbre_chene"] = {bois={88,64,46}, feuillage={74,104,46}},
	["Arbre_bouleau"] = {bois={206,200,188}, feuillage={126,150,62}, marques={50,44,40}},
	["Arbre_erable"] = {bois={88,64,46}, feuillage={170,92,40}},
	["Arbre_pommier"] = {bois={88,64,46}, feuillage={86,118,48}, fruits={176,48,38}},
	["Arbre_saule"] = {bois={88,64,46}, feuillage={122,142,70}},
	["Arbre_peuplier"] = {bois={88,64,46}, feuillage={82,112,52}},
	["Arbre_sapin"] = {bois={88,64,46}, feuillage={40,76,50}},
	["Arbre_epicea"] = {bois={88,64,46}, feuillage={52,84,62}},
	["Arbre_pin_parasol"] = {bois={112,72,50}, feuillage={66,96,52}},
	["Arbre_arbre_mort"] = {bois={104,94,84}},
	["Immeuble_ocre"] = {pierre={150,142,128}, mur={214,180,126}, bois={82,58,40}, fer={46,48,52}, encadrement={222,214,196}, vitre={74,96,112}, store={46,84,96}, toit={76,80,90}},
	["Immeuble_creme"] = {pierre={150,142,128}, mur={228,216,190}, bois={82,58,40}, fer={46,48,52}, encadrement={222,214,196}, vitre={74,96,112}, store={84,98,50}, toit={76,80,90}},
	["Immeuble_brique"] = {pierre={150,142,128}, mur={164,92,70}, bois={82,58,40}, vitre={74,96,112}, store={150,112,48}, encadrement={222,214,196}, fer={46,48,52}, volets={60,82,70}, toit={60,86,108}},
	["Immeuble_rose"] = {pierre={150,142,128}, mur={210,156,136}, bois={82,58,40}, fer={46,48,52}, encadrement={222,214,196}, vitre={74,96,112}, store={142,52,44}, volets={92,116,128}, toit={146,72,48}},
	["Immeuble_gris"] = {pierre={150,142,128}, mur={180,180,176}, bois={82,58,40}, vitre={74,96,112}, store={142,52,44}, encadrement={222,214,196}, fer={46,48,52}, toit={92,92,96}},
	["Immeuble_colombage"] = {pierre={150,142,128}, mur={222,206,174}, bois={82,58,40}, vitre={74,96,112}, store={150,112,48}, encadrement={222,214,196}, fer={46,48,52}, toit={146,72,48}},
	["Maison_bourgeoise"] = {pierre={150,142,128}, mur={196,204,192}, bois={82,58,40}, fer={46,48,52}, encadrement={222,214,196}, vitre={74,96,112}, store={142,52,44}, volets={80,66,50}, toit={60,86,108}},
	["Cathedrale"] = {pierre={178,168,148}, toit={70,84,96}, encadrement={222,214,196}, vitre={74,96,112}, bois={82,58,40}},
	["HotelDeVille"] = {pierre={150,142,128}, mur={204,188,158}, bois={82,58,40}, vitre={74,96,112}, store={46,84,96}, encadrement={222,214,196}, fer={46,48,52}, toit={62,74,90}},
	["Halle"] = {pierre={150,142,128}, bois={82,58,40}, toit={136,70,50}, mur={178,150,110}},
	["GrandMoulin"] = {pierre={150,142,128}, mur={218,208,188}, toit={130,62,46}, bois={82,58,40}, vitre={74,96,112}, toile={226,216,194}},
	["Rempart"] = {pierre={150,142,128}},
	["Tour"] = {pierre={150,142,128}, toit={70,84,96}, vitre={30,32,36}},
	["PorteDeVille"] = {pierre={150,142,128}, toit={70,84,96}, toile={126,44,40}, fer={46,48,52}},
	["Fontaine"] = {pierre_sombre={112,108,102}, pierre={150,142,128}, margelle={190,182,164}, eau={74,138,162}},
	["Lampadaire"] = {pierre={112,108,102}, fer={52,54,60}, lueur={255,206,112}},
	["Lampadaire_double"] = {pierre={112,108,102}, fer={52,54,60}, lueur={255,206,112}},
	["Etal_fruits"] = {bois_sombre={80,56,38}, bois={122,86,54}, planches={170,130,86}, toile={156,66,52}, toile_claire={224,212,184}, rouge={176,52,40}, orange={212,130,44}, vert={120,144,52}},
	["Etal_tissus"] = {bois_sombre={80,56,38}, bois={122,86,54}, planches={170,130,86}, toile={62,98,122}, toile_claire={224,212,184}, pourpre={116,70,104}, ocre={188,142,62}, sauge={104,128,104}},
	["Banc"] = {pierre={150,142,128}, fer={52,54,60}, bois={122,86,54}},
	["Puits"] = {pierre={150,142,128}, margelle={190,182,164}, eau={44,84,100}, bois_sombre={80,56,38}, bois={122,86,54}, corde={176,150,104}, seau={170,130,86}, fer={52,54,60}, toit={128,60,44}},
	["Tonneau"] = {bois={122,86,54}, fer={52,54,60}, couvercle={170,130,86}},
	["Tonneaux_pile"] = {bois={122,86,54}, fer={52,54,60}, couvercle={170,130,86}, cale={80,56,38}},
	["Caisse"] = {planches={170,130,86}, bois={122,86,54}},
	["Caisses_pile"] = {planches={170,130,86}, bois={122,86,54}},
	["Charrette"] = {bois_sombre={80,56,38}, bois={122,86,54}, fer={52,54,60}, planches={170,130,86}, sacs={176,150,104}},
	["Panneau_indicateur"] = {pierre={150,142,128}, bois_sombre={80,56,38}, fer={52,54,60}, planches={170,130,86}, bois={122,86,54}},
	["Pont_pierre"] = {pierre={150,142,128}, paves={190,182,164}, pierre_sombre={112,108,102}},
	["Ponton"] = {bois={122,86,54}, planches={170,130,86}, bois_sombre={80,56,38}, corde={176,150,104}},
	["Pierre_teleportation"] = {pierre_sombre={112,108,102}, pierre={150,142,128}, lueur={92,236,232}, monolithe={86,92,110}, or={212,172,80}},
	["Rocher_petit"] = {roche={124,118,108}, roche_sombre={98,94,88}},
	["Rocher_moyen"] = {roche={124,118,108}, roche_sombre={98,94,88}},
	["Rocher_grand"] = {roche={124,118,108}, roche_sombre={98,94,88}, mousse={86,110,52}},
	["Rocher_mousse"] = {roche={106,106,96}, mousse={86,110,52}, pied={224,212,184}, chapeau={166,70,50}},
	["Buisson"] = {feuillage={78,110,48}},
	["Buisson_baies"] = {feuillage={64,98,54}, baies={172,44,54}},
	["Buisson_sec"] = {bois_sec={140,108,72}, feuilles_seches={168,148,88}},
	["Roseaux"] = {tige_seche={162,148,88}, tige={112,128,62}, quenouille={96,62,40}},
	["Roseaux_touffe"] = {tige_seche={162,148,88}, tige={112,128,62}, vase={82,70,52}},
	["Champignon_geant"] = {pied={214,204,178}, lamelles={168,150,124}, chapeau={122,72,112}, taches={224,212,184}},
	["Champignons_grappe"] = {pied={214,204,178}, lamelles={168,150,124}, chapeau={64,126,128}, taches={224,212,184}},
	["Cactus_colonne"] = {cactus={88,122,72}, fleur={212,100,108}, sable={196,176,134}},
	["Cactus_rond"] = {cactus={96,128,70}, epines={224,212,184}, fleur={212,100,108}},
	["Cristal_sel"] = {sel={236,226,218}, sel_rose={222,184,176}, croute={206,198,182}},
	["Cristal_sel_amas"] = {sel_rose={222,184,176}, sel={236,226,218}, croute={206,198,182}},
	["Cristal_glace"] = {glace={150,206,236}, glace_claire={206,236,248}, neige={232,238,244}},
	["Cristal_glace_amas"] = {glace_claire={206,236,248}, glace={150,206,236}, neige={232,238,244}},
	["Rocher_neige"] = {roche={104,112,124}, neige={232,238,244}},
	["Rocher_volcanique"] = {basalte={52,46,46}, lave={255,108,28}},
	["Colonnes_basalte"] = {basalte_clair={80,72,70}, basalte={58,52,52}, lave={255,108,28}},
	["Ruine_colonne"] = {pierre_sombre={112,108,102}, pierre={190,182,164}, mousse={86,110,52}},
	["Ruine_arche"] = {pierre_sombre={112,108,102}, pierre={190,182,164}, pierre_claire={204,196,178}, mousse={86,110,52}},
	["Ruine_mur"] = {pierre_claire={190,182,164}, pierre={150,142,128}, mousse={86,110,52}},
	["Souche"] = {ecorce={92,68,48}, coupe={182,142,96}, cerne={138,100,66}, mousse={86,110,52}},
	["Tronc_couche"] = {ecorce={92,68,48}, coupe={182,142,96}, cerne={138,100,66}, mousse={86,110,52}, champignon={206,150,90}},
	["gelatin"] = {corps={96,190,112}, second={170,230,170}, ivoire={232,224,200}, sombre={34,28,30}},
	["crabe_de_roche"] = {corps={178,86,60}, second={226,170,130}, ivoire={232,224,200}, sombre={34,28,30}, detail={52,40,38}},
	["mouette_charognarde"] = {corps={222,220,208}, second={92,90,92}, ivoire={232,224,200}, sombre={34,28,30}, detail={226,158,48}},
	["rat_des_cales"] = {corps={104,82,70}, second={214,150,140}, sombre={34,28,30}, ivoire={232,224,200}},
	["lamproie_des_marees"] = {corps={72,96,108}, second={168,150,128}, detail={190,70,70}, sombre={34,28,30}, ivoire={232,224,200}},
	["naufrage_errant"] = {second={92,70,52}, sombre={34,28,30}, corps={110,128,112}, detail={150,200,170}, bois={104,74,48}, metal={150,154,162}},
	["vieux_crabe_roi"] = {corps={146,52,44}, second={214,160,92}, ivoire={232,224,200}, sombre={34,28,30}, detail={230,190,70}, or={226,178,58}},
	["epouvantail_cendre"] = {second={88,74,62}, sombre={34,28,30}, corps={156,130,80}, detail={232,150,50}, bois={104,74,48}, metal={150,154,162}},
	["loup_gris"] = {corps={112,112,118}, second={176,172,166}, sombre={34,28,30}, ivoire={232,224,200}},
	["heron_de_sel"] = {corps={232,228,224}, second={170,184,196}, ivoire={232,224,200}, sombre={34,28,30}, detail={216,110,70}},
	["saunier_creux"] = {second={112,92,72}, sombre={34,28,30}, corps={196,190,178}, detail={120,200,220}, bois={104,74,48}},
	["croute_vive"] = {corps={214,208,200}, second={240,236,232}, ivoire={232,224,200}, sombre={34,28,30}},
	["mulot_meunier"] = {corps={168,128,84}, second={232,212,180}, sombre={34,28,30}, ivoire={232,224,200}},
	["meunier_fendu"] = {second={96,70,50}, corps={176,160,132}, detail={238,160,52}, ivoire={232,224,200}, or={226,178,58}, sombre={34,28,30}},
	["sanglier_cuirasse"] = {corps={94,72,58}, second={126,128,128}, sombre={34,28,30}, ivoire={232,224,200}},
	["araignee_de_bruine"] = {corps={72,78,92}, second={150,170,184}, detail={170,230,240}},
	["cerf_spectre"] = {corps={150,180,176}, second={206,226,220}, sombre={34,28,30}, detail={120,240,220}},
	["souche_marcheuse"] = {second={86,112,58}, corps={98,74,52}, detail={190,220,90}},
	["chouette_grise"] = {corps={128,122,116}, second={200,192,178}, ivoire={232,224,200}, sombre={34,28,30}, detail={240,170,40}},
	["spore_errante"] = {corps={150,110,130}, second={214,196,170}, detail={180,240,150}, ivoire={232,224,200}},
	["cerf_blanc_des_brumes"] = {corps={228,232,228}, second={172,196,196}, sombre={34,28,30}, detail={140,240,230}, or={226,178,58}},
	["crapaud_de_tourbe"] = {corps={88,102,52}, second={170,156,86}, ivoire={232,224,200}, sombre={34,28,30}},
	["noye"] = {second={62,66,58}, sombre={34,28,30}, corps={94,124,116}, detail={190,240,200}},
	["feu_follet"] = {corps={96,200,190}, detail={236,255,236}, second={180,240,220}, sombre={34,28,30}},
	["sangsue_geante"] = {corps={70,44,50}, second={140,84,84}, detail={210,90,80}, sombre={34,28,30}, ivoire={232,224,200}},
	["libellule_des_vases"] = {corps={52,112,104}, second={180,220,224}, detail={220,200,60}, sombre={34,28,30}},
	["tortue_de_fange"] = {second={96,120,70}, corps={92,80,58}, ivoire={232,224,200}, sombre={34,28,30}, detail={180,160,90}},
	["mere_des_noyes"] = {corps={66,104,100}, second={40,52,56}, sombre={34,28,30}, detail={170,245,205}, metal={150,154,162}, or={226,178,58}},
	["gobelin_mineur"] = {second={102,76,52}, sombre={34,28,30}, corps={112,146,70}, ivoire={232,224,200}, bois={104,74,48}, metal={150,154,162}, detail={250,200,60}},
	["golem_de_schiste"] = {second={56,60,70}, corps={84,90,102}, detail={120,180,240}},
	["chauve_souris_de_fosse"] = {corps={66,52,60}, second={130,86,90}, detail={240,80,60}, sombre={34,28,30}, ivoire={232,224,200}},
	["scolopendre_de_veine"] = {corps={128,66,44}, second={220,160,70}, sombre={34,28,30}, ivoire={232,224,200}, detail={40,30,28}},
	["bouquetin_ferreux"] = {corps={122,108,96}, second={78,82,90}, sombre={34,28,30}, ivoire={232,224,200}},
	["cloporte_de_minerai"] = {corps={70,76,86}, second={150,110,80}, ivoire={232,224,200}, sombre={34,28,30}, detail={230,140,60}},
	["contremaitre_de_fer"] = {second={140,92,56}, corps={92,94,102}, detail={255,150,40}, bois={104,74,48}, metal={150,154,162}, or={226,178,58}, sombre={34,28,30}},
	["matriarche_des_galeries"] = {corps={52,38,50}, second={150,70,80}, detail={255,90,50}, sombre={34,28,30}, ivoire={232,224,200}, or={226,178,58}},
	["scorpion_de_verre"] = {corps={120,196,190}, second={210,240,232}, ivoire={232,224,200}, sombre={34,28,30}, detail={240,120,60}},
	["momie_de_sel"] = {second={168,148,112}, sombre={34,28,30}, corps={216,204,176}, detail={90,200,220}, ivoire={232,224,200}},
	["ver_des_dunes"] = {corps={190,142,90}, second={232,200,142}, detail={120,50,40}, sombre={34,28,30}, ivoire={232,224,200}},
	["chacal_vitreux"] = {corps={204,156,92}, second={70,56,52}, sombre={34,28,30}, detail={110,220,230}},
	["vautour_des_ruines"] = {corps={92,66,52}, second={214,170,150}, ivoire={232,224,200}, sombre={34,28,30}, detail={228,190,70}},
	["mirage"] = {corps={236,184,110}, second={250,226,170}, sombre={34,28,30}, detail={110,230,240}},
	["archiviste_desseche"] = {second={86,62,96}, sombre={34,28,30}, corps={206,190,150}, detail={100,230,235}, or={226,178,58}, ivoire={232,224,200}, bois={104,74,48}},
	["loup_blanc"] = {corps={232,238,244}, second={168,188,208}, sombre={34,28,30}, ivoire={232,224,200}},
	["yeti_de_crete"] = {second={120,142,166}, corps={222,228,232}, sombre={34,28,30}, ivoire={232,224,200}, detail={70,150,220}},
	["revenant_gele"] = {second={74,90,112}, sombre={34,28,30}, corps={146,184,204}, detail={180,240,255}, bois={104,74,48}, metal={150,154,162}},
	["gelee_de_givre"] = {corps={150,208,236}, second={220,244,252}, ivoire={232,224,200}, sombre={34,28,30}},
	["harfang_tranchant"] = {corps={240,242,244}, second={130,150,170}, ivoire={232,224,200}, sombre={34,28,30}, detail={250,196,40}},
	["tique_des_neiges"] = {second={96,116,150}, corps={176,196,214}, ivoire={232,224,200}, sombre={34,28,30}, detail={200,60,70}},
	["gardien_du_col_glace"] = {second={76,100,136}, corps={150,200,228}, detail={210,250,255}, or={226,178,58}, sombre={34,28,30}},
	["salamandre"] = {corps={208,82,36}, second={250,180,50}, sombre={34,28,30}, detail={40,26,24}},
	["elementaire_de_lave"] = {second={240,100,30}, corps={52,42,42}, detail={255,200,60}},
	["forgeron_calcine"] = {second={120,76,50}, sombre={34,28,30}, corps={58,50,48}, detail={255,130,30}, bois={104,74,48}, metal={150,154,162}},
	["scarabee_braise"] = {second={232,92,28}, corps={44,36,40}, ivoire={232,224,200}, sombre={34,28,30}, detail={255,196,60}},
	["phalene_de_cendre"] = {corps={138,128,124}, second={232,128,50}, detail={255,214,90}, sombre={34,28,30}},
	["scorie_bouillante"] = {corps={82,40,34}, second={244,116,32}, ivoire={232,224,200}, sombre={34,28,30}, detail={255,220,90}},
	["cendrier_premier"] = {second={244,92,24}, corps={46,36,38}, detail={255,208,70}, bois={104,74,48}, metal={150,154,162}, or={226,178,58}, sombre={34,28,30}},
	["wyrm_de_la_faille"] = {corps={98,36,32}, second={240,130,36}, detail={255,220,100}, sombre={34,28,30}, ivoire={232,224,200}, or={226,178,58}},
	["sentinelle_de_pierre"] = {second={116,112,102}, corps={178,172,156}, detail={240,200,90}, bois={104,74,48}, metal={150,154,162}, or={226,178,58}},
	["ombre_des_archives"] = {corps={48,40,66}, second={92,76,120}, sombre={34,28,30}, detail={200,150,255}, bois={104,74,48}, ivoire={232,224,200}},
	["gargouille_ebrechee"] = {corps={138,138,134}, second={92,96,98}, detail={240,200,90}, sombre={34,28,30}, ivoire={232,224,200}},
	["limier_de_marbre"] = {corps={214,210,200}, second={200,164,72}, sombre={34,28,30}, detail={130,100,240}},
	["scribe_mecanique"] = {corps={178,138,62}, second={104,82,54}, ivoire={232,224,200}, sombre={34,28,30}, detail={140,220,250}},
	["encre_vivante"] = {corps={36,30,54}, second={104,80,160}, ivoire={232,224,200}, sombre={34,28,30}, detail={230,200,255}},
	["statue_veilleuse"] = {second={196,160,70}, corps={204,198,180}, detail={150,220,255}, bois={104,74,48}, metal={150,154,162}, or={226,178,58}, sombre={34,28,30}},
	["souvenir_du_premier_forgeron"] = {corps={70,60,110}, second={212,170,76}, sombre={34,28,30}, detail={255,236,170}, bois={104,74,48}, metal={150,154,162}, or={226,178,58}},
}

-- repli : mot-cle (dans le nom de piece) -> couleur + materiau
local RULES = {
	{ "feuill", {74,104,46}, Enum.Material.Grass }, { "leaf", {74,104,46}, Enum.Material.Grass },
	{ "tronc", {88,64,46}, Enum.Material.Wood }, { "bois", {104,74,48}, Enum.Material.Wood },
	{ "wood", {104,74,48}, Enum.Material.Wood }, { "toit", {120,62,48}, Enum.Material.Brick },
	{ "tuile", {150,70,50}, Enum.Material.Brick }, { "brique", {150,70,50}, Enum.Material.Brick },
	{ "pierre", {150,142,128}, Enum.Material.Slate }, { "mur", {214,180,126}, Enum.Material.Concrete },
	{ "vitre", {74,96,112}, Enum.Material.Glass }, { "eau", {74,138,162}, Enum.Material.Glass },
	{ "fer", {46,48,52}, Enum.Material.Metal }, { "metal", {150,154,162}, Enum.Material.Metal },
	{ "or", {226,178,58}, Enum.Material.Metal }, { "ivoire", {232,224,200}, Enum.Material.SmoothPlastic },
	{ "sombre", {34,28,30}, Enum.Material.SmoothPlastic }, { "corps", {170,150,120}, Enum.Material.SmoothPlastic },
}
local MAT = { bois = Enum.Material.Wood, tronc = Enum.Material.Wood, feuillage = Enum.Material.Grass,
	pierre = Enum.Material.Slate, pierre_sombre = Enum.Material.Slate, margelle = Enum.Material.Slate, mur = Enum.Material.Concrete,
	toit = Enum.Material.Slate, vitre = Enum.Material.Glass, eau = Enum.Material.Glass, fer = Enum.Material.Metal,
	metal = Enum.Material.Metal, ["or"] = Enum.Material.Metal, encadrement = Enum.Material.Concrete }

local function isGrey(p)
	local c = p.Color
	return p:IsA("MeshPart") and p.TextureID == "" and not p:FindFirstChildWhichIsA("SurfaceAppearance")
		and math.abs(c.R - 0.639) < 0.01 and math.abs(c.G - 0.635) < 0.01 and math.abs(c.B - 0.647) < 0.01
end

local function resolve(p)
	local piece = p.Name:match("_([^_]+)$") or p.Name
	local a = p.Parent
	while a and a ~= game do
		local k1 = a.Name:gsub("^Monstre_", "")
		local k2 = a.Name:gsub("^Arbre_", "")
		for _, key in ipairs({ a.Name, k1, k2 }) do
			local m = COLORS[key] or COLORS["Monstre_" .. key] or COLORS["Arbre_" .. key]
			if m and m[piece] then return Color3.fromRGB(table.unpack(m[piece])), MAT[piece], "json" end
		end
		a = a.Parent
	end
	local low = p.Name:lower()
	for _, r in ipairs(RULES) do
		if low:find(r[1], 1, true) then return Color3.fromRGB(table.unpack(r[2])), r[3], "regle" end
	end
	return nil
end

local list = {}
for _, root in ipairs(ROOTS) do
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("MeshPart") and isGrey(d) then
				local skip = false
				for _, anc in ipairs({ d:GetFullName():match("^[^.]+%.([^.]+)") }) do skip = SKIP[anc] or false end
				if not skip then table.insert(list, d) end
			end
		end
	end
end

local stats = { json = 0, regle = 0, reste = 0 }
local reste = {}
for i, p in ipairs(list) do
	local col, mat, src = resolve(p)
	if col then
		stats[src] += 1
		if not DRY then p.Color = col if mat then p.Material = mat end end
	else
		stats.reste += 1
		table.insert(reste, p:GetFullName())
	end
	if i % BATCH == 0 then task.wait() end
end
return string.format("gris=%d json=%d regle=%d reste=%d%s", #list, stats.json, stats.regle, stats.reste,
	#reste > 0 and ("\n" .. table.concat(reste, "\n", 1, math.min(#reste, 20))) or "")
