"""Génère, à partir des manifestes de lots (art/export/monstres_v2/<lot>.json) :
  - src/shared/data/MonsterModelIdsV2.lua : lots, numéros d'asset (0 tant que le pilote n'a rien envoyé), espèces, vérifications ;
  - tools/studio/installer_monstres_v2.luau : installateur Studio autonome (pivots, centres de pièces, couleurs et squelettes embarqués).
Les numéros d'asset viennent de art/export/monstres_v2/model_ids.json ({"lot_01": 123456789}), écrit par le pilote après l'envoi.
Usage : python art/blender/monstres_v2/generer_donnees.py"""
import glob
import json
import os

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXPORT = os.path.join(RACINE, "art", "export", "monstres_v2")
SORTIE_LUA = os.path.join(RACINE, "src", "shared", "data", "MonsterModelIdsV2.lua")
SORTIE_INSTALLEUR = os.path.join(RACINE, "tools", "studio", "installer_monstres_v2.luau")
SQUELETTES = os.path.join(RACINE, "tools", "monstres", "squelettes.json")


# Seuls les vrais tissus gardent Fabric en jeu ; pelages, peaux, plumes, cuir et végétaux passent en SmoothPlastic (le grain sombre
# du Fabric jure avec le style des PNJ, demande du pilote).
TISSUS = {"bandana", "cape", "capuche", "chapeau", "chemise", "cire", "corde", "gilet", "haillons", "haillons2", "manteau", "manteau2",
          "paille", "pantalon", "robe", "robe2", "sac", "tabard", "toile", "feuille"}


def matiere(role, mat):
    return "SmoothPlastic" if mat == "Fabric" and role not in TISSUS else mat


RESERVES = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return",
            "then", "true", "until", "while", "continue"}


def cle(k):
    """Clé de table Lua sûre : un mot réservé (ex. `or`) devient [\"or\"]."""
    return f'["{k}"]' if (k in RESERVES or not k.replace("_", "a").isalnum() or k[0].isdigit()) else k


def nombre(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def vec(v):
    return "{ " + ", ".join(nombre(x) for x in v) + " }"


def lire_lots():
    lots = {}
    vus = {}                                   # id -> lot : une espèce refaite dans un lot plus récent remplace l'ancienne
    for chemin in sorted(glob.glob(os.path.join(EXPORT, "lot_*.json"))):      # lot_01, lot_05, lot_b_01, lot_c_01... (un par agent)
        d = json.load(open(chemin, encoding="utf-8"))
        for e in d["especes"]:
            if e["id"] in vus and vus[e["id"]] != d["lot"]:
                print(f"AVERTISSEMENT : {e['id']} est dans {vus[e['id']]} et {d['lot']} ; {d['lot']} (le dernier par ordre alphabétique) l'emporte")
                lots[vus[e["id"]]]["especes"] = [x for x in lots[vus[e["id"]]]["especes"] if x["id"] != e["id"]]
            vus[e["id"]] = d["lot"]
        lots[d["lot"]] = d
    lots = {k: v for k, v in lots.items() if v["especes"]}       # un lot entièrement remplacé disparaît
    ids = {}
    p = os.path.join(EXPORT, "model_ids.json")
    if os.path.exists(p):
        ids = json.load(open(p, encoding="utf-8"))
    return lots, ids


def generer_ids(lots, ids):
    out = ["--!strict",
           "-- GÉNÉRÉ par art/blender/monstres_v2/generer_donnees.py : ne pas modifier à la main.",
           "-- Monstres v2 (agent « bestiaire ») : lots de GLB (15 Mo au plus), espèces qu'ils contiennent, mesures du modèle.",
           "-- assetId = 0 : lot pas encore envoyé à Roblox (le pilote l'envoie après contrôle, puis écrit art/export/monstres_v2/model_ids.json).",
           "-- Les modèles se posent dans ReplicatedStorage.MonsterVisuals par tools/studio/installer_monstres_v2.luau ;",
           "-- l'ancien gabarit va dans ServerStorage.MonsterVisualsAnciens (retour arrière possible).",
           "",
           "export type Lot = { glb: string, octets: number, assetId: number, especes: { string } }",
           "export type Espece = {",
           "\tlot: string,",
           "\tregion: string,",
           "\tsousFamille: string,",
           "\tmorphotype: string,",
           "\thauteur: number,",
           "\ttailleBestiaire: number,",
           "\ttriangles: number,",
           "\tpieces: number,",
           "\tboss: boolean,",
           "}",
           "",
           "local Donnees: {",
           "\tdossierAnciens: string,",
           "\tlots: { [string]: Lot },",
           "\tespeces: { [string]: Espece },",
           "} = {",
           '\tdossierAnciens = "MonsterVisualsAnciens",',
           "\tlots = {"]
    for nom, d in lots.items():
        out.append(f'\t\t["{nom}"] = {{')
        out.append(f'\t\t\tglb = "art/export/monstres_v2/{d["glb"]}",')
        out.append(f'\t\t\toctets = {d["octets"]},')
        out.append(f'\t\t\tassetId = {int(ids.get(nom, 0))},')
        out.append("\t\t\tespeces = {")
        for e in d["especes"]:
            out.append(f'\t\t\t\t"{e["id"]}",')
        out.append("\t\t\t},")
        out.append("\t\t},")
    out.append("\t},")
    out.append("\tespeces = {")
    for nom, d in lots.items():
        for e in d["especes"]:
            out.append(f'\t\t["{e["id"]}"] = {{')
            out.append(f'\t\t\tlot = "{nom}", region = "{e["region"]}", sousFamille = "{e["sous_famille"]}", morphotype = "{e["morphotype"]}",')
            out.append(f'\t\t\thauteur = {nombre(e["hauteur"])}, tailleBestiaire = {nombre(e["taille_bestiaire"])}, triangles = {e["triangles"]}, '
                       f'pieces = {e["pieces"]}, boss = {"true" if e["boss"] else "false"},')
            out.append("\t\t},")
    out.append("\t},")
    out.append("}")
    out.append("")
    out.append("local MonsterModelIdsV2 = {}")
    out.append("MonsterModelIdsV2.dossierAnciens = Donnees.dossierAnciens")
    out.append("MonsterModelIdsV2.lots = Donnees.lots")
    out.append("MonsterModelIdsV2.especes = Donnees.especes")
    out.append("")
    out.append("-- Lot qui contient l'espèce, ou nil.")
    out.append("function MonsterModelIdsV2.lotDe(id: string): string?")
    out.append("\tlocal e = Donnees.especes[id]")
    out.append("\treturn if e then e.lot else nil")
    out.append("end")
    out.append("")
    out.append("-- Numéro d'asset Roblox du lot qui contient l'espèce ; nil tant que le lot n'a pas été envoyé.")
    out.append("function MonsterModelIdsV2.assetDe(id: string): number?")
    out.append("\tlocal lot = MonsterModelIdsV2.lotDe(id)")
    out.append("\tlocal numero = if lot then Donnees.lots[lot].assetId else 0")
    out.append("\treturn if numero > 0 then numero else nil")
    out.append("end")
    out.append("")
    out.append("-- Lots à envoyer (assetId = 0), triés.")
    out.append("function MonsterModelIdsV2.lotsEnAttente(): { string }")
    out.append("\tlocal liste = {}")
    out.append("\tfor nom, lot in Donnees.lots do")
    out.append("\t\tif lot.assetId == 0 then")
    out.append("\t\t\ttable.insert(liste, nom)")
    out.append("\t\tend")
    out.append("\tend")
    out.append("\ttable.sort(liste)")
    out.append("\treturn liste")
    out.append("end")
    out.append("")
    out.append("return MonsterModelIdsV2")
    out.append("")
    open(SORTIE_LUA, "w", encoding="utf-8", newline="\n").write("\n".join(out))


INSTALLEUR_ENTETE = '''--!nocheck
-- GÉNÉRÉ par art/blender/monstres_v2/generer_donnees.py : ne pas modifier à la main.
-- Installe les monstres v2 (GLB de art/export/monstres_v2, une fois envoyés à Roblox) dans ReplicatedStorage.MonsterVisuals.
-- À lancer en mode Edit, sous le verrou Studio (tools/verrou_studio.sh) : execute_luau avec ce fichier.
--   MODE = "installer" : pour chaque espèce, l'ancien gabarit est DÉPLACÉ dans ServerStorage.MonsterVisualsAnciens (jamais écrasé),
--                         puis le modèle v2 est posé sous le même nom. Rejouable : un modèle déjà en v2 est ignoré (FORCE = true : refait).
--   MODE = "retour"    : remet l'ancien gabarit à sa place (supprime le modèle v2).
--   MODE = "matiere"   : passe en SmoothPlastic tout Fabric d'un modèle v2 dont le rôle n'est pas un vrai tissu (TISSUS), sans rien reconstruire.
--   MODE = "verifier"  : compte les maillages, les Motor6D, la hauteur et l'écart au sol, sans rien changer.
-- Contrat : docs/monstres/contrat_modeles.md (Racine au sol, avant -Z, une Part invisible par articulation, un Motor6D par
-- articulation, C1 = identité, maillages « Monstre_<id>__<Articulation>__<role> » soudés à leur articulation, 1 unité = 1 stud).
local MODE = "installer"
local SEULEMENT = nil -- par exemple { "rat_des_cales", "heron_de_sel" } ; nil = toutes les espèces des lots envoyés
local FORCE = false

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
'''

INSTALLEUR_LOGIQUE = r'''
local VERSION_MODELE = 2
local DOSSIER_ANCIENS = "MonsterVisualsAnciens"

local function point(t)
	return Vector3.new(t[1], t[2], t[3])
end

-- Repère de Blender (avant -Y, gauche +X) -> repère du jeu (avant -Z, gauche -X).
local function versJeu(v)
	return Vector3.new(-v.X, v.Z, v.Y)
end

local function appliquer(m, v)
	return m[1] * v.X + m[2] * v.Y + m[3] * v.Z
end

local function appliquerTransposee(m, v)
	return Vector3.new(m[1]:Dot(v), m[2]:Dot(v), m[3]:Dot(v))
end

local function norme(m)
	return math.sqrt(m[1]:Dot(m[1]) + m[2]:Dot(m[2]) + m[3]:Dot(m[3]))
end

-- Similitude studio = cs + k.R.(blender - cb), moindres carrés sur des paires { blender, studio } (comme InstallateurRigsFiches).
local function similitude(paires)
	local origine = paires[1][2]
	local cb, cs = Vector3.zero, Vector3.zero
	for _, p in paires do
		cb += p[1]
		cs += p[2] - origine
	end
	cb /= #paires
	cs /= #paires
	local r = { Vector3.zero, Vector3.zero, Vector3.zero }
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		r[1] += s * b.X
		r[2] += s * b.Y
		r[3] += s * b.Z
	end
	for _ = 1, 40 do
		local det = r[1]:Dot(r[2]:Cross(r[3]))
		if math.abs(det) < 1e-9 then
			return nil, "pièces alignées ou confondues"
		end
		local inverse = { r[2]:Cross(r[3]) / det, r[3]:Cross(r[1]) / det, r[1]:Cross(r[2]) / det }
		local g = math.sqrt(norme(inverse) / norme(r))
		local ecart = 0
		for i = 1, 3 do
			local suivant = (r[i] * g + inverse[i] / g) / 2
			ecart += (suivant - r[i]).Magnitude
			r[i] = suivant
		end
		if ecart < 1e-6 then
			break
		end
	end
	if r[1]:Dot(r[2]:Cross(r[3])) < 0 then
		return nil, "import en miroir (gauche et droite inversées)"
	end
	local haut, bas = 0, 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		haut += s:Dot(appliquer(r, b))
		bas += b:Dot(b)
	end
	local k = haut / bas
	local residu = 0
	for _, p in paires do
		local b, s = p[1] - cb, p[2] - origine - cs
		residu = math.max(residu, (s - appliquer(r, b) * k).Magnitude / k)
	end
	return { r = r, k = k, residu = residu, cb = cb, cs = cs, origine = origine }
end

local function versBlender(sim, s)
	return sim.cb + appliquerTransposee(sim.r, s - sim.origine - sim.cs) / sim.k
end

local function neutraliser(part)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- Boîte des pièces visibles : (bas, haut) en Y.
local function hauteurModele(modele)
	local bas, haut = math.huge, -math.huge
	for _, item in modele:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local cf, s = item.CFrame, item.Size
			local demi = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
			bas = math.min(bas, cf.Position.Y - demi)
			haut = math.max(haut, cf.Position.Y + demi)
		end
	end
	return bas, haut
end

local function collecter(racine, id)
	local trouve = {}
	for _, item in racine:GetDescendants() do
		if item:IsA("MeshPart") then
			local ident, art, role = string.match(item.Name, "^Monstre_(.-)__(%w+)__(%w+)")
			if ident == id then
				local cle = art .. "__" .. role
				trouve[cle] = trouve[cle] or {}
				table.insert(trouve[cle], item)
			end
		end
	end
	return trouve
end

local function habiller(mesh, couleur)
	mesh:ClearAllChildren()
	if couleur then
		mesh.Color = Color3.fromRGB(couleur[1], couleur[2], couleur[3])
		mesh.Material = Enum.Material[couleur[4]] or Enum.Material.Plastic
	end
	mesh.TextureID = ""
	mesh.Transparency = 0
end

local function construire(id, rig, trouve, sim)
	local squelette = SQUELETTES[rig.morphotype]
	local modele = Instance.new("Model")
	modele.Name = id
	modele:SetAttribute("Morphotype", rig.morphotype)
	modele:SetAttribute("Hauteur", rig.hauteur)
	modele:SetAttribute("VersionModele", VERSION_MODELE)
	modele:SetAttribute("ModeleV2", true) -- le client préfère ce gabarit à `variantOf` (demande du pilote)
	local arts = {}
	local function articulation(nom)
		local part = Instance.new("Part")
		part.Name = nom
		part.Size = Vector3.new(0.1, 0.1, 0.1)
		part.CFrame = CFrame.new(versJeu(point(rig.pivots[nom])))
		part.Transparency = 1
		part.CastShadow = false
		part.Anchored = false
		neutraliser(part)
		part.Parent = modele
		arts[nom] = part
		return part
	end
	local racine = articulation("Racine")
	racine.Anchored = true
	modele.PrimaryPart = racine
	for _, os_ in squelette do
		local nom, parent = os_[1], os_[2]
		local part = articulation(nom)
		local moteur = Instance.new("Motor6D")
		moteur.Name = nom
		moteur.Part0 = arts[parent]
		moteur.Part1 = part
		moteur.C0 = arts[parent].CFrame:ToObjectSpace(part.CFrame)
		moteur.C1 = CFrame.identity
		moteur.Parent = part
	end
	local function redresser(v)
		return versJeu(appliquerTransposee(sim.r, v))
	end
	for cle, liste in trouve do
		local art, role = string.match(cle, "^(%w+)__(%w+)$")
		do
			local source = liste[1]
			local mesh = source:Clone()
			mesh.Name = source.Name
			habiller(mesh, rig.roles[role])
			neutraliser(mesh)
			mesh.Anchored = false
			mesh.CastShadow = source.Size.Magnitude > 1.2 -- pas d'ombre portée pour les petites pièces (budget mobile)
			local cf = source.CFrame
			mesh.Size = source.Size
			mesh.CFrame = CFrame.fromMatrix(
				versJeu(versBlender(sim, cf.Position)),
				redresser(cf.RightVector),
				redresser(cf.UpVector),
				redresser(-cf.LookVector)
			)
			local soudure = Instance.new("Weld")
			soudure.Name = "Soudure"
			soudure.Part0 = arts[art]
			soudure.Part1 = mesh
			soudure.C0 = arts[art].CFrame:ToObjectSpace(mesh.CFrame)
			soudure.Parent = mesh
			mesh.Parent = modele
		end
	end
	return modele
end

local function dossier(parent, nom)
	local d = parent:FindFirstChild(nom)
	if not d then
		d = Instance.new("Folder")
		d.Name = nom
		d.Parent = parent
	end
	return d
end

local assetsCharges = {}
local function chargerLot(lot)
	if assetsCharges[lot] then
		return assetsCharges[lot]
	end
	local numero = LOTS[lot].assetId
	if numero == 0 then
		return nil, "lot " .. lot .. " pas encore envoyé à Roblox (assetId = 0)"
	end
	local ok, asset = pcall(function()
		return InsertService:LoadAsset(numero)
	end)
	if not ok then
		return nil, "chargement de l'asset : " .. tostring(asset)
	end
	assetsCharges[lot] = asset
	return asset
end

local function installer(id)
	local rig = ESPECES[id]
	local visuels = dossier(ReplicatedStorage, "MonsterVisuals")
	local anciens = dossier(ServerStorage, DOSSIER_ANCIENS)
	local actuel = visuels:FindFirstChild(id)
	if actuel and actuel:GetAttribute("VersionModele") == VERSION_MODELE and not FORCE then
		return true, "déjà en v2"
	end
	local asset, erreur = chargerLot(rig.lot)
	if not asset then
		return false, erreur
	end
	local trouve = collecter(asset, id)
	local manquants, doubles, paires, total = {}, 0, {}, 0
	for _, liste in trouve do
		total += 1
		if #liste > 1 then
			doubles += 1
		end
	end
	for _, ref in rig.refs do
		local liste = trouve[ref[1]]
		if not liste then
			table.insert(manquants, ref[1])
		else
			table.insert(paires, { Vector3.new(ref[2], ref[3], ref[4]), liste[1].CFrame.Position })
		end
	end
	if #manquants > 0 or doubles > 0 or total ~= rig.n or #paires < 4 then
		return false, string.format("maillages manquants [%s], doubles %d, trouvés %d / %d", table.concat(manquants, ","), doubles, total, rig.n)
	end
	local sim, err = similitude(paires)
	if not sim then
		return false, err
	end
	-- L'importer convertit 1 m de GLB en 1 stud : l'échelle estimée (bruitée) est remplacée par 1.
	local kEstime = sim.k
	sim.k = 1
	if sim.residu > 0.6 * rig.hauteur then
		return false, string.format("pièces déplacées ou déformées (écart %.3f)", sim.residu)
	end
	local modele = construire(id, rig, trouve, sim)
	local bas, haut = hauteurModele(modele)
	local h = haut - bas
	-- remplacement : l'ancien gabarit part dans ServerStorage.MonsterVisualsAnciens (jamais écrasé : on y garde le plus ancien)
	if actuel then
		if actuel:GetAttribute("VersionModele") == VERSION_MODELE then
			actuel:Destroy() -- FORCE : on refait un modèle v2, la sauvegarde existe déjà
		else
			local deja = anciens:FindFirstChild(id)
			if deja then
				actuel.Name = id .. "_" .. tostring(os.time())
			end
			actuel.Parent = anciens
		end
	end
	modele.Parent = visuels
	local drapeau = (math.abs(h - rig.hauteur) > 0.15 * rig.hauteur) and " [HAUTEUR A VERIFIER]" or ""
	return true,
		string.format("%d maillages, échelle estimée %.3f, écart %.3f, hauteur %.2f (attendu %.2f), bas %.3f%s", #paires, kEstime, sim.residu, h, rig.hauteur, bas - (modele.PrimaryPart.Position.Y), drapeau)
end

local function retour(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local anciens = ServerStorage:FindFirstChild(DOSSIER_ANCIENS)
	local ancien = anciens and anciens:FindFirstChild(id)
	if not (visuels and ancien) then
		return false, "pas d'ancien gabarit sauvegardé"
	end
	local actuel = visuels:FindFirstChild(id)
	if actuel then
		if actuel:GetAttribute("VersionModele") ~= VERSION_MODELE then
			return false, "le modèle en place n'est pas un v2 : rien touché"
		end
		actuel:Destroy()
	end
	ancien.Parent = visuels
	return true, "ancien gabarit remis"
end

local function matiere(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local m = visuels and visuels:FindFirstChild(id)
	if not (m and m:GetAttribute("VersionModele") == VERSION_MODELE) then
		return false, "pas un modèle v2"
	end
	local changes = 0
	for _, item in m:GetDescendants() do
		if item:IsA("MeshPart") and item.Material == Enum.Material.Fabric then
			local role = string.match(item.Name, "__(%w+)$")
			if not TISSUS[role] then
				item.Material = Enum.Material.SmoothPlastic
				changes += 1
			end
		end
	end
	return true, string.format("%d pièces passées en SmoothPlastic", changes)
end

local function verifier(id)
	local visuels = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local m = visuels and visuels:FindFirstChild(id)
	if not m then
		return false, "absent"
	end
	local moteurs, meshs = 0, 0
	for _, item in m:GetDescendants() do
		if item:IsA("Motor6D") then
			moteurs += 1
		elseif item:IsA("MeshPart") then
			meshs += 1
		end
	end
	local bas, haut = hauteurModele(m)
	return true,
		string.format("v%s, %d Motor6D, %d maillages, hauteur %.2f, bas %.3f", tostring(m:GetAttribute("VersionModele")), moteurs, meshs, haut - bas, bas - m.PrimaryPart.Position.Y)
end

local ids = {}
for id in ESPECES do
	if not SEULEMENT or table.find(SEULEMENT, id) then
		table.insert(ids, id)
	end
end
table.sort(ids)
local action = if MODE == "retour" then retour elseif MODE == "verifier" then verifier elseif MODE == "matiere" then matiere else installer
local lignes, ok = {}, 0
for _, id in ids do
	local fait, reussi, message = pcall(action, id)
	if not fait then
		message = "erreur : " .. tostring(reussi)
		reussi = false
	end
	if reussi then
		ok += 1
	end
	table.insert(lignes, string.format("%s %s : %s", reussi and "[ok]" or "[--]", id, tostring(message)))
end
for _, asset in assetsCharges do
	asset:Destroy()
end
pcall(function()
	game:GetService("ChangeHistoryService"):SetWaypoint("Monstres v2 : " .. MODE)
end)
table.insert(lignes, 1, string.format("Monstres v2 (%s) : %d / %d", MODE, ok, #ids))
return table.concat(lignes, "\n")
'''


def generer_installateur(lots, ids):
    squelettes = json.load(open(SQUELETTES, encoding="utf-8"))
    morpho = sorted({e["morphotype"] for d in lots.values() for e in d["especes"]})
    out = [INSTALLEUR_ENTETE]
    out.append("-- Squelettes (tools/monstres/squelettes.json) : { articulation, parent }, parents d'abord.")
    out.append("local SQUELETTES = {")
    for mo in morpho:
        out.append(f'\t{mo} = {{')
        out.append("\t\t" + ", ".join(f'{{ "{a}", "{p}" }}' for a, p in squelettes[mo]) + ",")
        out.append("\t},")
    out.append("}")
    out.append("")
    out.append("local LOTS = {")
    for nom, d in lots.items():
        out.append(f'\t{nom} = {{ assetId = {int(ids.get(nom, 0))} }},')
    out.append("}")
    out.append("")
    out.append("-- Repère de Blender du modèle final : 1 unité = 1 stud, Z haut, avant -Y, gauche +X, origine = Racine (au sol, au centre).")
    out.append("-- Vrais tissus : seuls ces rôles gardent Fabric (pelages, peaux et plumes : SmoothPlastic).")
    out.append("local TISSUS = { " + ", ".join(f"{cle(t)} = true" for t in sorted(TISSUS)) + " }")
    out.append("local ESPECES = {")
    for nom, d in lots.items():
        for e in d["especes"]:
            out.append(f'\t{cle(e["id"])} = {{')
            out.append(f'\t\tlot = "{nom}",')
            out.append(f'\t\tmorphotype = "{e["morphotype"]}",')
            out.append(f'\t\thauteur = {nombre(e["hauteur"])},')
            out.append("\t\tpivots = {")
            for pn, pv in sorted(e["pivots"].items()):
                out.append(f"\t\t\t{cle(pn)} = {vec(pv)},")
            out.append("\t\t},")
            plat = sorted((f"{art}__{r}", c) for art, roles in e["parties"].items() for r, c in roles.items())
            out.append(f"\t\tn = {len(plat)},")
            out.append("\t\trefs = {")        # 6 pièces bien écartées : suffisent à caler la similitude (le reste vient des noms de maillages)
            choisis = [plat[0]]
            while len(choisis) < min(6, len(plat)):
                choisis.append(max(plat, key=lambda p: min(sum((p[1][i] - q[1][i]) ** 2 for i in range(3)) for q in choisis)))
            for cl, c in choisis:
                out.append(f'\t\t\t{{ "{cl}", {nombre(c[0])}, {nombre(c[1])}, {nombre(c[2])} }},')
            out.append("\t\t},")
            out.append("\t\troles = {")
            for r, v in sorted(e["roles"].items()):
                out.append(f'\t\t\t{cle(r)} = {{ {v["rgb"][0]}, {v["rgb"][1]}, {v["rgb"][2]}, "{matiere(r, v["mat"])}" }},')
            out.append("\t\t},")
            out.append("\t},")
    out.append("}")
    out.append(INSTALLEUR_LOGIQUE)
    open(SORTIE_INSTALLEUR, "w", encoding="utf-8", newline="\n").write("\n".join(out))


def formater():
    """Formate le .lua généré avec stylua s'il est disponible (même résultat que le dépôt)."""
    import shutil
    import subprocess
    exe = shutil.which("stylua") or os.path.join(os.path.expanduser("~"), ".rokit", "bin", "stylua.exe")
    if os.path.exists(exe) or shutil.which("stylua"):
        subprocess.run([exe, SORTIE_LUA], cwd=RACINE, check=False)


def main():
    lots, ids = lire_lots()
    assert lots, "aucun manifeste art/export/monstres_v2/lot_*.json : lancer construire.py d'abord"
    generer_ids(lots, ids)
    generer_installateur(lots, ids)
    formater()
    print("écrit", SORTIE_LUA, "et", SORTIE_INSTALLEUR, "pour", sum(len(d["especes"]) for d in lots.values()), "espèces")


main()
