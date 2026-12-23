--!strict
-- Identifiants des lots de maillages PNJ envoyés à Roblox (un modèle par catégorie de NpcModules).
-- Source des fichiers : art/export/pnj_modules/<categorie>.glb, produits par art/blender/npc_modules.py.
-- Rangement dans Studio : tools/studio/organiser_pnj.luau (ServerStorage.Assets.Pnj.<categorie>.<id>).
-- Clé = nom du dossier de NpcAssembler (faces, hairs, beards, outfits, hats, accessories).
return {
	faces = 129322782871946,
	hairs = 74810751807492,
	beards = 94910829181396,
	outfits = 110974790973570,
	hats = 106497478437563,
	accessories = 125287749256235,
} :: { [string]: number }
