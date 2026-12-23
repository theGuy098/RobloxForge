--!strict
-- GENERE par tools/gen_weapon_skins.py : ne pas modifier à la main.
-- 3 skins par arme : Origine (palette Blender), Thème du nom, Animation (couleur des effets M1 et compétences).
-- Un skin = « nom;rôle:RRGGBB:matière:reflet% ;... » (matière : code de `materials`).
-- Clé = nom du modèle dans ReplicatedStorage.WeaponVisuals (« EPE-04 », « epees_001 »).

local WeaponSkins = {}

local materials: { [string]: string } = {
	L = "Leather",
	W = "Wood",
	M = "Metal",
	F = "Foil",
	D = "DiamondPlate",
	N = "Neon",
	G = "Glass",
	I = "Ice",
	S = "Slate",
	B = "Basalt",
	R = "Granite",
	P = "Marble",
	C = "CorrodedMetal",
	H = "Sandstone",
	V = "CrackedLava",
	A = "Fabric",
	O = "Limestone",
	E = "Glacier",
	Q = "Pebble",
	Z = "Salt",
	K = "Snow",
	T = "SmoothPlastic",
}

-- Teinte, parts de teinte, reflets (%) et rôles passés en Neon, selon la rareté de l'objet tenu.
type Tier = {
	teinte: { number },
	mel: { [string]: number },
	nu: number,
	reflet: { [string]: number },
	neon: { string },
}
local rarity: { [string]: Tier } = {
	commun = { teinte = { 0, 0, 0 }, mel = {}, nu = 0, reflet = {}, neon = {} },
	rare = {
		teinte = { 90, 160, 255 },
		mel = { gemme = 0.18, lueur = 0.18, orne = 0.08 },
		nu = 0.2,
		reflet = { tranchant = 10, orne = 10 },
		neon = {},
	},
	epique = {
		teinte = { 190, 110, 255 },
		mel = { gemme = 0.3, lueur = 0.3, orne = 0.16 },
		nu = 0.32,
		reflet = { tranchant = 20, orne = 25 },
		neon = { "gemme" },
	},
	legendaire = {
		teinte = { 255, 176, 60 },
		mel = { gemme = 0.42, lueur = 0.42, orne = 0.28, tranchant = 0.06 },
		nu = 0.45,
		reflet = { tranchant = 35, orne = 40 },
		neon = { "gemme", "lueur" },
	},
}

local skins: { [string]: { string } } = {
	["epees_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Argent;tranchant:B6FFFF:F:30;metal:C8CCD6:M:30;orne:E1E6F0:F:25;gemme:C7B1FA:G:20;cuir:645A6C:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["haches_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:754113:M:10;orne:DC9035:M:20;gemme:B2CA5E:G:0;cuir:432000:L:0;bois:684C2B:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:A27B5E:M:18;orne:DDAB7D:D:18;gemme:D87A70:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["lances_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Sylve;tranchant:608C54:M:5;metal:465C3C:M:0;orne:96C45A:M:0;cuir:64532E:L:0;bois:608040:W:0",
		"Animation;tranchant:9FF4FF:F:22;metal:79AFD8:M:18;orne:A6C4DF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["dagues_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;gemme:007FDE:G:30;cuir:18141A:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:5B9B88:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["arcs_001"] = {
		"Origine;tranchant:C4CAD0:M:8;orne:70685E:M:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Sylve;tranchant:608C54:M:5;orne:96C45A:M:0;cuir:64532E:L:0;bois:608040:W:0",
		"Animation;tranchant:FFF1CE:F:22;orne:D5C496:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["arbaletes_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Acier;tranchant:7A889B:M:15;metal:45475A:M:10;orne:4F8297:D:0;cuir:543C43:L:0;bois:65634F:W:0",
		"Animation;tranchant:FFD6FF:F:22;metal:B4A2CE:M:18;orne:AEB3BD:D:18;cuir:5A5348:A:0;bois:554230:W:0",
	},
	["batons_feu_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:FF7E1A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Braise;tranchant:5C3026:C:0;metal:463A38:M:0;orne:9F512C:M:10;lueur:C1AF3C:N:0;cuir:381A12:L:0;bois:54301F:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["batons_givre_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:3BD6FF:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Givre;tranchant:9EBDF5:I:0;metal:98C0DE:E:0;orne:E6F2FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:8DE5FF:F:22;metal:0083A3:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["batons_lumiere_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E6C44A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Aube;tranchant:D1FFE6:F:25;metal:D6B25C:M:20;orne:FFDC61:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:958E68:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:83774E:W:0",
	},
	["batons_damnes_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:AA60EE:G:0;lueur:AA60EE:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:0097FF:N:0;lueur:0097FF:N:0;cuir:1E1626:L:0;bois:2C2638:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:AA4E70:N:0;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["masses_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;metal:594E3D:S:0;orne:779771:H:0;gemme:869549:G:0;cuir:454734:L:0;bois:7D6D5D:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["fleaux_001"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:5B493C:M:0;orne:BB886E:M:0;gemme:A5BB65:N:0;cuir:2E2315:L:0;bois:605650:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:886DA5:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["EPE-01"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;cuir:48565E:L:0",
		"Brume;tranchant:7A9B9F:M:10;metal:BEDFD7:M:0;orne:E0FCFF:P:0;gemme:69B67E:G:0;cuir:55716A:L:0",
		"Animation;tranchant:B3CCFF:F:22;metal:4A7DA8:M:18;orne:84B0E8:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-02"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0",
		"Os;tranchant:AF9989:P:5;metal:837564:H:0;orne:DED6B6:P:5;gemme:DDBB63:N:0;cuir:4B4231:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-03"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;cuir:384A3E:L:0",
		"Sel;tranchant:FFF3EC:Z:0;metal:B4AAA6:M:0;orne:DCCEC8:Z:0;gemme:FFA88A:G:0;cuir:6E5A52:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-04"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;gemme:E3C455:G:0;cuir:80542E:L:0",
		"Aube;tranchant:FFF1A3:F:25;metal:D6B25C:M:20;orne:FFEA7E:M:30;gemme:9CD590:N:0;cuir:C8B08C:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-05"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0",
		"Acier;tranchant:9F9BB1:M:15;metal:3C5C5F:M:10;orne:8C7F91:D:0;gemme:36D8DD:G:0;cuir:4A382D:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:C9B0FB:N:0;cuir:777C87:A:0",
	},
	["EPE-06"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:AA5AFF:N:0;cuir:1E1626:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6084A5:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-07"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;cuir:48565E:L:0",
		"Os;tranchant:FFE7BF:P:5;metal:BAA383:H:0;orne:CDBB95:P:5;gemme:B4D265:N:0;cuir:46342A:L:0",
		"Animation;tranchant:B3CCFF:F:22;metal:4A7DA8:M:18;orne:84B0E8:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-08"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;gemme:FFB43C:G:0;cuir:6E4620:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6084A5:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-09"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;gemme:BF008A:G:30;cuir:0D000D:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:C9B0FB:N:0;cuir:777C87:A:0",
	},
	["EPE-10"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;gemme:E3C455:G:0;cuir:80542E:L:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFED70:M:35;gemme:FF8C4F:G:0;cuir:583818:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-11"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Cendre;tranchant:766E6A:S:0;metal:5B493C:M:0;orne:BB886E:M:0;gemme:FF8870:N:0;cuir:2E2315:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-12"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Braise;tranchant:5C3026:C:0;metal:463A38:M:0;orne:B2562A:M:10;gemme:FF725D:N:0;cuir:381A12:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-13"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:B90074:G:30;cuir:00001A:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-14"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0",
		"Argent;tranchant:E9C6EF:F:30;metal:FFD4F7:M:30;orne:EBF3FF:F:25;gemme:00DDDA:G:20;cuir:755F6C:L:0",
		"Animation;tranchant:9BC7EE:F:22;metal:617C96:M:18;orne:61BDFF:D:18;gemme:AFADF8:N:0;cuir:777C87:A:0",
	},
	["EPE-15"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0",
		"Ombre;tranchant:3A2C54:S:0;metal:291139:M:0;orne:562B9D:M:10;gemme:FF67B2:N:0;cuir:241832:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-16"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0",
		"Pierre;tranchant:7B6B4B:R:0;metal:543C38:S:0;orne:AAA08C:H:0;gemme:D7A564:G:0;cuir:565441:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6084A5:M:18;orne:8CB3DF:D:18;gemme:4FC4FF:N:0;cuir:777C87:A:0",
	},
	["EPE-17"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;lueur:4CC1FE:N:0;cuir:342E34:L:0",
		"Verre;tranchant:A7FFFE:G:25;metal:89D1DA:G:10;orne:B9E2E8:G:15;gemme:00DCE6:N:0;lueur:52D49A:N:0;cuir:6693A2:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;gemme:C9B0FB:N:0;lueur:00C8CF:N:0;cuir:777C87:A:0",
	},
	["EPE-18"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0",
		"Lune;tranchant:FFD3FF:F:20;metal:6066AE:M:0;orne:D5B3EE:M:15;lueur:B9AAF3:N:0;cuir:3C4264:L:0",
		"Animation;tranchant:BEDDFF:F:22;metal:718AAE:M:18;orne:8CB3DF:D:18;lueur:55C7FF:N:0;cuir:777C87:A:0",
	},
	["EPE-19"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF801C:N:0;cuir:7C2E1C:L:0",
		"Bronze;tranchant:886C2F:M:15;metal:825430:M:10;orne:D69650:M:20;lueur:CCCA6F:N:0;cuir:563422:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;lueur:55C7FF:N:0;cuir:777C87:A:0",
	},
	["EPE-20"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0",
		"Acier;tranchant:8F9BD4:M:15;metal:00727D:M:10;orne:68888F:D:0;lueur:C3B1FB:N:0;cuir:5D4344:L:0",
		"Animation;tranchant:BEDDFF:F:22;metal:718AAE:M:18;orne:8CB3DF:D:18;lueur:55C7FF:N:0;cuir:777C87:A:0",
	},
	["EPE-21"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:378CEC:M:20;lueur:46DAD2:N:0;cuir:1D3460:L:0",
		"Animation;tranchant:9BC7EE:F:22;metal:617C96:M:18;orne:61BDFF:D:18;lueur:979EEA:N:0;cuir:777C87:A:0",
	},
	["EPE-22"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:5AAAFF:N:0;cuir:263A6E:L:0",
		"Acier;tranchant:AFA1B5:M:15;metal:4D3C4B:M:10;orne:8C7F91:D:0;lueur:DCB4FC:N:0;cuir:463C38:L:0",
		"Animation;tranchant:A1CAFF:F:22;metal:496D8E:M:18;orne:8CB3DF:D:18;lueur:2FD5FF:N:0;cuir:777C87:A:0",
	},
	["EPE-23"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:5AAAFF:N:0;cuir:263A6E:L:0",
		"Aube;tranchant:FFEEBE:F:25;metal:D6B25C:M:20;orne:FFD76E:M:30;lueur:D9C777:N:0;cuir:C8B08C:L:0",
		"Animation;tranchant:A1CAFF:F:22;metal:496D8E:M:18;orne:8CB3DF:D:18;lueur:2FD5FF:N:0;cuir:777C87:A:0",
	},
	["EPE-24"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:76D9AB:N:0;cuir:384A3E:L:0",
		"Bronze;tranchant:9E622C:M:15;metal:60351F:M:10;orne:D69650:M:20;lueur:FBBA61:N:0;cuir:563422:L:0",
		"Animation;tranchant:BEDBFD:F:22;metal:6E85A1:M:18;orne:8CB3DF:D:18;lueur:55C7FF:N:0;cuir:777C87:A:0",
	},
	["EPE-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0",
		"Lune;tranchant:E6C9FF:F:20;metal:A291CC:M:0;orne:D5B3EE:M:15;lueur:B9AAF3:N:0;cuir:3C4264:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;lueur:00C8CF:N:0;cuir:777C87:A:0",
	},
	["EPE-26"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;lueur:965AE6:N:0;cuir:18141A:L:0",
		"Animation;tranchant:94D0FF:F:22;metal:476C99:M:18;orne:8CB3DF:D:18;lueur:55C7FF:N:0;cuir:777C87:A:0",
	},
	["HAC-01"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Venin;tranchant:5A8232:M:10;metal:33431F:M:0;orne:82BE32:F:10;gemme:00DD9E:N:0;cuir:3C3822:L:0;bois:505A32:W:0",
		"Animation;tranchant:FFCCA4:F:22;metal:B88871:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-02"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:49341C:M:0;orne:BC6F64:M:0;gemme:9B9F49:N:0;cuir:3C412F:L:0;bois:605650:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:DA777B:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["HAC-03"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Sylve;tranchant:608C54:M:5;metal:465C3C:M:0;orne:96C45A:M:0;gemme:00DAAE:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFC592:F:22;metal:937567:M:18;orne:F8BF94:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-04"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Lune;tranchant:B3CEFF:F:20;metal:6E7CAA:M:0;orne:D1BCFF:M:15;gemme:BEB5FF:N:0;lueur:B9AAF3:N:0;cuir:4C5480:L:0;bois:646E96:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-05"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:0073C4:G:30;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-06"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4A282C:M:0;orne:B02834:M:15;gemme:C20061:N:0;cuir:3A161A:L:0;bois:4E1F20:W:0",
		"Animation;tranchant:FFCCA4:F:22;metal:B88871:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-07"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Lune;tranchant:ABC9FF:F:20;metal:6D81BB:M:0;orne:AAB9EB:M:15;gemme:C1B4FF:N:0;lueur:B9AAF3:N:0;cuir:3C4264:L:0;bois:646E96:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:8D7862:M:18;orne:E6AE92:D:18;gemme:D47D65:N:0;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["HAC-08"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;gemme:FF801C:G:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;gemme:A79700:N:0;cuir:42221A:L:0;bois:442100:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:A08573:M:18;orne:DDAB7D:D:18;gemme:FF969C:N:0;cuir:6C3A31:A:0;bois:6C3927:W:0",
	},
	["HAC-09"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:38542C:M:0;orne:A4D267:M:0;gemme:00D092:N:0;lueur:00C589:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFCCA4:F:22;metal:B88871:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-10"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:AA5AFF:N:0;cuir:1E1626:L:0;bois:2C2034:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:DA777B:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["HAC-11"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Givre;tranchant:B0E2F8:I:0;metal:82AAC8:E:0;orne:D6F0FF:I:0;gemme:3AD6FF:N:0;cuir:788CA0:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:FFDDC3:F:22;metal:9A8775:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6E3419:W:0",
	},
	["HAC-12"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:74AFFF:M:20;gemme:D6C948:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-13"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Pierre;tranchant:96907E:R:0;metal:475342:S:0;orne:A0A08A:H:0;gemme:DDB970:G:0;cuir:50463C:L:0;bois:8D7357:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-14"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:454735:M:0;orne:985D55:M:0;gemme:A47400:N:0;cuir:463E2D:L:0;bois:71565A:W:0",
		"Animation;tranchant:FFC592:F:22;metal:937567:M:18;orne:F8BF94:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-15"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;gemme:3CD6FF:G:0;cuir:304260:L:0;bois:607082:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:53A1FF:M:20;gemme:D6C948:N:0;cuir:584A5F:L:0;bois:5D5F85:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-16"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:CBE0FF:M:15;metal:7B97A4:M:10;orne:8C96A4:D:0;gemme:65BBFC:G:0;cuir:5D4344:L:0;bois:575441:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;gemme:DA777B:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["HAC-17"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:864F21:M:10;orne:FFA763:M:20;gemme:DC9D00:G:0;cuir:503324:L:0;bois:835632:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:8D7862:M:18;orne:E6AE92:D:18;gemme:D47D65:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["HAC-18"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:8FD968:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:66876D:H:0;orne:D7D7C3:P:5;lueur:57DCBF:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:FFC592:F:22;metal:937567:M:18;orne:F8BF94:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-19"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:37DBD9:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Brume;tranchant:7A9B9F:M:10;metal:BEDFD7:M:0;orne:E0FCFF:P:0;lueur:00C7FF:N:0;cuir:59787E:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:9D7C66:M:18;orne:DDAB7D:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-20"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;lueur:BE78FF:N:0;cuir:1E1626:L:0;bois:2C2034:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:A27B5E:M:18;orne:DDAB7D:D:18;lueur:FF9D96:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-21"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Pierre;tranchant:7B6B4B:R:0;metal:543C38:S:0;orne:A0A08A:H:0;lueur:FF8B87:N:0;cuir:565441:L:0;bois:776F5C:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:CC9585:M:18;orne:DDAB7D:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-22"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:8FD968:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:66876D:H:0;orne:D7D7C3:P:5;lueur:57DCBF:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:FFC592:F:22;metal:937567:M:18;orne:F8BF94:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-23"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:8FD968:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:864F21:M:10;orne:C1843F:M:20;lueur:FE8D8C:N:0;cuir:5C422E:L:0;bois:705331:W:0",
		"Animation;tranchant:FFC592:F:22;metal:937567:M:18;orne:F8BF94:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-24"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:38542C:M:0;orne:A4D267:M:0;lueur:00C589:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFCCA4:F:22;metal:B88871:M:18;orne:DDAB7D:D:18;lueur:F8BA7E:N:0;cuir:723A2C:A:0;bois:6C3927:W:0",
	},
	["HAC-25"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:F54632:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6BA4:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:FFDAB4:F:22;metal:A0866B:M:18;orne:DDAB7D:D:18;lueur:EEBF79:N:0;cuir:723A2C:A:0;bois:6F3F28:W:0",
	},
	["HAC-26"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Givre;tranchant:B0E2F8:I:0;metal:82AAC8:E:0;orne:D6F0FF:I:0;lueur:1DD9F5:N:0;cuir:788CA0:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:FCD5B2:F:22;metal:99816D:M:18;orne:DDAB7D:D:18;lueur:C8CB7B:N:0;cuir:723A2C:A:0;bois:6B3528:W:0",
	},
	["LAN-01"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:0073C4:G:30;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7C8EA1:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-02"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;cuir:293452:L:0;bois:3C5078:W:0",
		"Animation;tranchant:84D0F4:F:22;metal:5E6E75:M:18;orne:A6C4DF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-03"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:AA5AFF:N:0;cuir:1E1626:L:0;bois:2C2034:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7A94AB:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-04"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Acier;tranchant:7A889B:M:15;metal:45475A:M:10;orne:637E9D:D:0;gemme:65BBFC:G:0;cuir:543C43:L:0;bois:605448:W:0",
		"Animation;tranchant:9FF4FF:F:22;metal:79AFD8:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-05"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Orage;tranchant:9390B8:D:10;metal:3A3C5F:M:0;orne:6EAAFF:M:20;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:8DCEF8:F:22;metal:607BA8:M:18;orne:B0D0FF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-06"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:5B493C:M:0;orne:BB886E:M:0;gemme:FF8870:N:0;cuir:2E2315:L:0;bois:605650:W:0",
		"Animation;tranchant:9FF4FF:F:22;metal:79AFD8:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-07"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:38542C:M:0;orne:A4D267:M:0;gemme:EAB646:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:8D99B4:M:18;orne:A6C4DF:D:18;gemme:5FD1AC:N:0;cuir:646F50:A:0;bois:5A6242:W:0",
	},
	["LAN-08"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;cuir:293452:L:0;bois:3C5078:W:0",
		"Animation;tranchant:84D0F4:F:22;metal:5E6E75:M:18;orne:A6C4DF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-09"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Aube;tranchant:FFEEBE:F:25;metal:D6B25C:M:20;orne:FFD76E:M:30;gemme:EEBE7A:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:88D6FF:F:22;metal:277294:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-10"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:E2BAE0:M:15;metal:005E86:M:10;orne:878094:D:0;gemme:65BBFC:G:0;lueur:A9ADF8:N:0;cuir:5D4344:L:0;bois:674E4A:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7A94AB:M:18;orne:A6C4DF:D:18;gemme:A2C97E:N:0;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-11"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:8B735D:H:0;orne:DED6B6:P:5;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:D4E7FF:F:22;metal:7C8EA1:M:18;orne:A6C4DF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-12"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;gemme:FFB43C:G:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7994B4:M:18;orne:A6C4DF:D:18;gemme:39B08C:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-13"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:F0AA3C:G:0;lueur:FBBA61:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:AED1FF:F:22;metal:5E7E92:M:18;orne:C5EFFF:D:18;gemme:A2C97E:N:0;lueur:B7B4FF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-14"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7C8EA1:M:18;orne:A6C4DF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-15"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;gemme:3CD6FF:G:0;lueur:3CD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Givre;tranchant:7DE5ED:I:0;metal:008BB8:E:0;orne:9DFFFF:I:0;gemme:57DAC4:N:0;lueur:00DBCB:N:0;cuir:788CA0:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:98B9DB:F:22;metal:727A8C:M:18;orne:BEDAF0:D:18;gemme:A2C97E:N:0;lueur:79ADFB:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-16"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Pierre;tranchant:7B6B4B:R:0;metal:543C38:S:0;orne:AAA08C:H:0;gemme:D7A564:G:0;cuir:675848:L:0;bois:857464:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7994B4:M:18;orne:A6C4DF:D:18;gemme:39B08C:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-17"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Brume;tranchant:91B3B4:M:10;metal:76A08A:M:0;orne:98BDAA:P:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:AED1FF:F:22;metal:5E7E92:M:18;orne:C5EFFF:D:18;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-18"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3CD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Orage;tranchant:8E7DAD:D:10;metal:394B79:M:0;orne:53A1FF:M:20;lueur:00B0A3:N:0;cuir:584A5F:L:0;bois:5D5F85:W:0",
		"Animation;tranchant:98B9DB:F:22;metal:727A8C:M:18;orne:BEDAF0:D:18;lueur:79ADFB:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-19"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:76D9AB:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Acier;tranchant:919FB3:M:15;metal:544C5E:M:10;orne:878094:D:0;lueur:A9ADF8:N:0;cuir:4A382D:L:0;bois:605448:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7C8EA1:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-20"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:F54632:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6BA4:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7F94A6:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-21"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:37DBD9:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Brume;tranchant:7A9B9F:M:10;metal:BEDFD7:M:0;orne:E0FCFF:P:0;lueur:69B67E:N:0;cuir:59787E:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:8DCEF8:F:22;metal:607BA8:M:18;orne:B0D0FF:D:18;lueur:56C6FF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-22"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:F54632:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6BA4:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7F94A6:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-23"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Os;tranchant:F3E7C0:P:5;metal:BBAD90:H:0;orne:CDBEA0:P:5;lueur:BBD06E:N:0;cuir:3A2322:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:9FF4FF:F:22;metal:79AFD8:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-24"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:3D5233:M:0;orne:96C45A:M:0;lueur:00E0A1:N:0;cuir:624A29:L:0;bois:608040:W:0",
		"Animation;tranchant:D1E8FD:F:22;metal:7994B4:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Pierre;tranchant:96907E:R:0;metal:645E4B:S:0;orne:AAA08C:H:0;lueur:E3C377:N:0;cuir:50463C:L:0;bois:786858:W:0",
		"Animation;tranchant:88D6FF:F:22;metal:277294:M:18;orne:A6C4DF:D:18;lueur:00D4DC:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["LAN-26"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Argent;tranchant:FFD6FF:F:30;metal:D6CEE4:M:30;orne:FBFBFF:F:25;lueur:A2AEFF:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:9FF4FF:F:22;metal:79AFD8:M:18;orne:A6C4DF:D:18;lueur:4CCCFF:N:0;cuir:5C6B4D:A:0;bois:5A6242:W:0",
	},
	["DAG-01"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;gemme:007FDE:G:30;cuir:18141A:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:5B9B88:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-02"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:0093FF:N:0;cuir:1E1626:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-03"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;cuir:384A3E:L:0",
		"Lune;tranchant:CDDCFF:F:20;metal:6E7CAA:M:0;orne:AAB9EB:M:15;gemme:7BB7FC:N:0;cuir:3C4264:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:8ED1B1:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-04"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:B90074:G:30;cuir:00001A:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:417BC0:N:0;cuir:462958:A:0",
	},
	["DAG-05"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0",
		"Argent;tranchant:C8B1CC:F:30;metal:FFD4F7:M:30;orne:EBF3FF:F:25;gemme:00DDDA:G:20;cuir:6E6E78:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:698F83:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-06"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0",
		"Verre;tranchant:8EBCCB:G:25;metal:57C3D9:G:10;orne:B8ECF9:G:15;gemme:41DBD2:N:0;cuir:6E8C96:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:698F83:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-07"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;gemme:0093FF:N:0;cuir:1E1626:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-08"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:B90074:G:30;cuir:00001A:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:417BC0:N:0;cuir:462958:A:0",
	},
	["DAG-09"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0",
		"Acier;tranchant:9F9BB1:M:15;metal:4A5769:M:10;orne:8C96A4:D:0;gemme:36D8DD:G:0;cuir:4A382D:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:57816D:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-10"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;gemme:C6C952:G:0;cuir:6E4620:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-11"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;cuir:384A3E:L:0",
		"Brume;tranchant:B5C8DB:M:10;metal:A7AEC4:M:0;orne:ACCAD6:P:0;gemme:00DBEC:G:0;cuir:647074:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:8ED1B1:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-12"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0",
		"Cendre;tranchant:766E6A:S:0;metal:5B493C:M:0;orne:BB886E:M:0;gemme:FF8870:N:0;cuir:2E2315:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:5B9B88:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-13"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0",
		"Argent;tranchant:C8B1CC:F:30;metal:FFD4F7:M:30;orne:EBF3FF:F:25;gemme:00DDDA:G:20;cuir:6E6E78:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:698F83:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-14"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0",
		"Lune;tranchant:CDDCFF:F:20;metal:6E7CAA:M:0;orne:AAB9EB:M:15;gemme:7BB7FC:N:0;cuir:3C4264:L:0",
		"Animation;tranchant:BAFFEC:F:22;metal:56A4A0:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-15"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0",
		"Sang;tranchant:8A1824:M:20;metal:4A282C:M:0;orne:B02834:M:15;gemme:E6283C:N:0;cuir:3A161A:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:698F83:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-16"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;gemme:3FD1FF:N:0;cuir:28365A:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:417BC0:N:0;cuir:462958:A:0",
	},
	["DAG-17"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0",
		"Venin;tranchant:5A8232:M:10;metal:3C4C28:M:0;orne:82BE32:F:10;gemme:ECC31C:N:0;cuir:3C3822:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;gemme:9268AC:N:0;cuir:462958:A:0",
	},
	["DAG-18"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:8FD968:N:0;cuir:422824:L:0",
		"Venin;tranchant:5A8232:M:10;metal:3C4C28:M:0;orne:82BE32:F:10;lueur:F1C04A:N:0;cuir:3C3822:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;lueur:56DBC3:N:0;cuir:462958:A:0",
	},
	["DAG-19"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:F54632:N:0;cuir:7A201E:L:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6BA4:N:0;cuir:3A161A:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-20"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0",
		"Acier;tranchant:CBE0FF:M:15;metal:7C8BAD:M:10;orne:8C96A4:D:0;lueur:6ABAFC:N:0;cuir:5D4344:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-21"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;lueur:FBBA61:N:0;cuir:563422:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:698F83:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-22"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0",
		"Acier;tranchant:9DA6BB:M:15;metal:5F637F:M:10;orne:8C96A4:D:0;lueur:6ABAFC:N:0;cuir:463C38:L:0",
		"Animation;tranchant:BAFFEC:F:22;metal:56A4A0:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-23"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0",
		"Pierre;tranchant:827B67:R:0;metal:533D35:S:0;orne:AAA08C:H:0;lueur:EFBE79:N:0;cuir:50463C:L:0",
		"Animation;tranchant:BAFFEC:F:22;metal:56A4A0:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-24"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0",
		"Brume;tranchant:D3DFF5:M:10;metal:84ACC0:M:0;orne:ACCAD6:P:0;lueur:00D8FF:N:0;cuir:647074:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:5B9B88:M:18;orne:84CCB0:D:18;lueur:56DBC3:N:0;cuir:462958:A:0",
	},
	["DAG-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0",
		"Cendre;tranchant:766E6A:S:0;metal:544E4A:M:0;orne:966E5A:M:0;lueur:FFAA64:N:0;cuir:443628:L:0",
		"Animation;tranchant:AAF4DF:F:22;metal:57816D:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["DAG-26"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA64EB:N:0;cuir:1E1A1E:L:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:F4BE5A:N:0;cuir:6E4620:L:0",
		"Animation;tranchant:B7EEDA:F:22;metal:6A9288:M:18;orne:84CCB0:D:18;lueur:68DAB6:N:0;cuir:462958:A:0",
	},
	["ARC-01"] = {
		"Origine;tranchant:DAE2EA:M:8;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Brume;tranchant:95AA9A:M:10;orne:AAC4C8:P:0;gemme:2FDBDF:G:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:FFE7C1:F:22;orne:D7CB9C:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-02"] = {
		"Origine;tranchant:9CA0A8:M:8;orne:7C6852:M:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Bronze;tranchant:BE7E46:M:15;orne:D69650:M:20;cuir:633F2D:L:0;bois:905A3E:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-03"] = {
		"Origine;tranchant:BCC4AC:M:8;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;orne:A4D267:M:0;gemme:EAB646:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFF1B5:F:22;orne:D5C496:D:18;gemme:51BE97:N:0;cuir:45672E:A:0;bois:4C582C:W:0",
	},
	["ARC-04"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:6EAAFF:M:20;gemme:D4A900:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FEEAC0:F:22;metal:978162:M:18;orne:D5C496:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-05"] = {
		"Origine;tranchant:EAE2CA:M:8;orne:9E8E70:M:0;cuir:422824:L:0;bois:584638:W:0",
		"Cendre;tranchant:766E6A:S:0;orne:985D55:M:0;cuir:463E2D:L:0;bois:71565A:W:0",
		"Animation;tranchant:FFE89E:F:22;orne:E7D1A3:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-06"] = {
		"Origine;tranchant:EEF4FA:M:8;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Lune;tranchant:B3CEFF:F:20;orne:D1BCFF:M:15;gemme:BEB5FF:N:0;cuir:4C5480:L:0;bois:646E96:W:0",
		"Animation;tranchant:FEEAC0:F:22;orne:D5C496:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-07"] = {
		"Origine;tranchant:E2EAF6:M:8;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Sylve;tranchant:608C54:M:5;orne:96C45A:M:0;gemme:00D5A3:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFF1CD:F:22;orne:D5C496:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-08"] = {
		"Origine;tranchant:BCC4AC:M:8;orne:6E8C3A:M:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Venin;tranchant:5A8232:M:10;orne:82BE32:F:10;cuir:3C3822:L:0;bois:5A654E:W:0",
		"Animation;tranchant:FFF1B5:F:22;orne:D5C496:D:18;cuir:45672E:A:0;bois:4C582C:W:0",
	},
	["ARC-09"] = {
		"Origine;tranchant:7E7E94:M:8;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Os;tranchant:A4A793:P:5;orne:A69087:P:5;gemme:EAB566:N:0;cuir:46342A:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-10"] = {
		"Origine;tranchant:9CA0A8:M:8;orne:7C6852:M:0;gemme:E8923E:G:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Verre;tranchant:CBEDF4:G:25;orne:B4DCE6:G:15;gemme:1FD9F7:N:0;lueur:2EDBDF:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;gemme:94B66C:N:0;lueur:B5B161:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-11"] = {
		"Origine;tranchant:DEAC70:M:8;orne:54866E:M:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Sylve;tranchant:608C54:M:5;orne:96C45A:M:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-12"] = {
		"Origine;tranchant:C4CAD0:M:8;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Lune;tranchant:ABC9FF:F:20;orne:AAB9EB:M:15;gemme:7BB7FC:N:0;cuir:3C4264:L:0;bois:646E96:W:0",
		"Animation;tranchant:FFF1CE:F:22;orne:D5C496:D:18;gemme:94B66C:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-13"] = {
		"Origine;tranchant:BCC4AC:M:8;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;orne:A4D267:M:0;gemme:EAB646:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FFF1B5:F:22;orne:D5C496:D:18;gemme:51BE97:N:0;cuir:45672E:A:0;bois:4C582C:W:0",
	},
	["ARC-14"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:F5E8C6:F:22;metal:958E7B:M:18;orne:D5C496:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-15"] = {
		"Origine;tranchant:EAE2CA:M:8;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;orne:A1D0A9:P:5;gemme:00DAAD:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:FFE89E:F:22;orne:E7D1A3:D:18;gemme:C8A75F:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-16"] = {
		"Origine;tranchant:A8A49A:M:8;orne:5C5852:M:0;gemme:B0D185:G:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Bronze;tranchant:BE7E46:M:15;orne:D69650:M:20;gemme:F0AA3C:G:0;lueur:F69473:N:0;cuir:582F19:L:0;bois:78442A:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;gemme:35A580:N:0;lueur:EEBF63:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-17"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:6EAAFF:M:20;cuir:10345B:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FEEAC0:F:22;metal:958B77:M:18;orne:D5C496:D:18;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-18"] = {
		"Origine;tranchant:F4ECD2:M:8;orne:E0AA34:M:0;lueur:E3C455:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Or;tranchant:E1BA4D:F:30;orne:FFED70:M:35;lueur:FFA170:N:0;cuir:583818:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEC9F:F:22;orne:D5C496:D:18;lueur:A3D38B:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-19"] = {
		"Origine;tranchant:7E7E94:M:8;orne:704C96:M:0;lueur:AA64EB:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;orne:32214A:M:20;lueur:0089E8:N:0;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;lueur:DCC577:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-20"] = {
		"Origine;tranchant:C4CAD0:M:8;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;orne:C69C98:H:0;lueur:FF9C97:N:0;cuir:454734:L:0;bois:786858:W:0",
		"Animation;tranchant:FFF1CE:F:22;orne:D5C496:D:18;lueur:B3D083:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-21"] = {
		"Origine;tranchant:EEF4FA:M:8;orne:96A8C4:M:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Sylve;tranchant:608C54:M:5;orne:96C45A:M:0;lueur:78DD73:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:FEEAC0:F:22;orne:D5C496:D:18;lueur:DCC577:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-22"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Aube;tranchant:FFC7B0:F:25;metal:D6B25C:M:20;orne:FFD76E:M:30;lueur:FE9D8A:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FFF1B5:F:22;metal:C5A68A:M:18;orne:D5C496:D:18;lueur:E8C178:N:0;cuir:45672E:A:0;bois:4C582C:W:0",
	},
	["ARC-23"] = {
		"Origine;tranchant:DEAC70:M:8;orne:54866E:M:0;lueur:76D9AB:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Sylve;tranchant:608C54:M:5;orne:96C45A:M:0;lueur:00D6EC:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:F5E8C6:F:22;orne:D5C496:D:18;lueur:DCC577:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-24"] = {
		"Origine;tranchant:C4CAD0:M:8;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Bronze;tranchant:BE7E46:M:15;orne:D69650:M:20;lueur:FF8B74:N:0;cuir:4C2012:L:0;bois:704C30:W:0",
		"Animation;tranchant:FFF1CE:F:22;orne:D5C496:D:18;lueur:B3D083:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:6EAAFF:M:20;lueur:00C9CF:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FFE7C1:F:22;metal:8B8467:M:18;orne:D7CB9C:D:18;lueur:DCC577:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARC-26"] = {
		"Origine;tranchant:CEDCDE:M:8;orne:9CB2B4:M:0;lueur:37DBD9:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Brume;tranchant:7A9B9F:M:10;orne:E0FCFF:P:0;lueur:00C7FF:N:0;cuir:59787E:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:FEEAC0:F:22;orne:D5C496:D:18;lueur:DCC577:N:0;cuir:4B6031:A:0;bois:4C582C:W:0",
	},
	["ARB-01"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:7CCBD2:M:15;metal:00708B:M:10;orne:607690:D:0;gemme:65BBFC:G:0;cuir:4D353D:L:0;bois:69624E:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:919AAF:M:18;orne:AEB3BD:D:18;gemme:8F9A4D:N:0;cuir:5A4A3F:A:0;bois:453B29:W:0",
	},
	["ARB-02"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:49341C:M:0;orne:C17963:M:0;cuir:222716:L:0;bois:605650:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:919AAF:M:18;orne:AEB3BD:D:18;cuir:5A4A3F:A:0;bois:453B29:W:0",
	},
	["ARB-03"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;gemme:F54632:G:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;gemme:DF0077:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:7E95A5:M:18;orne:AEB3BD:D:18;gemme:B38E49:N:0;cuir:564537:A:0;bois:584734:W:0",
	},
	["ARB-04"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;metal:594E3D:S:0;orne:B5A582:H:0;gemme:869549:G:0;cuir:343A29:L:0;bois:786858:W:0",
		"Animation;tranchant:FFD6FF:F:22;metal:B4A2CE:M:18;orne:AEB3BD:D:18;gemme:D87A6E:N:0;cuir:5A5348:A:0;bois:554230:W:0",
	},
	["ARB-05"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Acier;tranchant:84D3DB:M:15;metal:463644:M:10;orne:527178:D:0;cuir:472F33:L:0;bois:4C5745:W:0",
		"Animation;tranchant:A6ACC1:F:22;metal:677487:M:18;orne:C5E8EC:D:18;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-06"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Orage;tranchant:7EB9F6:D:10;metal:1F4773:M:0;orne:74AFFF:M:20;gemme:9AB000:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:A2A2B8:F:22;metal:71687B:M:18;orne:AEB3BD:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:4F372A:W:0",
	},
	["ARB-07"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Verre;tranchant:8CDBE2:G:25;metal:57C3D9:G:10;orne:54C0CD:G:15;gemme:41DBD2:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:A6ACC1:F:22;metal:677487:M:18;orne:C5E8EC:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-08"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:7CCBD2:M:15;metal:00708B:M:10;orne:607690:D:0;lueur:CBB0FF:N:0;cuir:4D353D:L:0;bois:69624E:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:919AAF:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:5A4A3F:A:0;bois:453B29:W:0",
	},
	["ARB-09"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;gemme:3CD6FF:G:0;cuir:304260:L:0;bois:607082:W:0",
		"Orage;tranchant:7AB2DD:D:10;metal:405281:M:0;orne:53A1FF:M:20;gemme:9AB000:N:0;cuir:584A5F:L:0;bois:5D5F85:W:0",
		"Animation;tranchant:C0AFC2:F:22;metal:877F93:M:18;orne:BEB5CA:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-10"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Pierre;tranchant:958B68:R:0;metal:847253:S:0;orne:92A482:H:0;gemme:F79190:G:0;cuir:343A29:L:0;bois:786858:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:919AAF:M:18;orne:AEB3BD:D:18;gemme:8F9A4D:N:0;cuir:5A4A3F:A:0;bois:453B29:W:0",
	},
	["ARB-11"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Bronze;tranchant:9E622C:M:15;metal:60351F:M:10;orne:D69650:M:20;cuir:4C2B1A:L:0;bois:835632:W:0",
		"Animation;tranchant:D8DBE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;cuir:564537:A:0;bois:51493C:W:0",
	},
	["ARB-12"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:B2CA5E:G:0;cuir:4C2012:L:0;bois:7D583B:W:0",
		"Animation;tranchant:FFD6FF:F:22;metal:B4A2CE:M:18;orne:AEB3BD:D:18;gemme:D87A6E:N:0;cuir:5A5348:A:0;bois:554230:W:0",
	},
	["ARB-13"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:B2CA5E:G:0;cuir:4C2B1A:L:0;bois:7D583B:W:0",
		"Animation;tranchant:A6ACC1:F:22;metal:677487:M:18;orne:C5E8EC:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-14"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Os;tranchant:FFE7BF:P:5;metal:BAA383:H:0;orne:CDBB95:P:5;gemme:B4D265:N:0;cuir:36251B:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:FFD9FE:F:22;metal:65596A:M:18;orne:D4ADC7:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-15"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Acier;tranchant:83A3AA:M:15;metal:34656A:M:10;orne:607690:D:0;gemme:C0B2FD:G:0;lueur:33D8DF:N:0;cuir:332619:L:0;bois:69624E:W:0",
		"Animation;tranchant:C9A2B1:F:22;metal:6C5765:M:18;orne:AEB3BD:D:18;gemme:BD8A4D:N:0;lueur:BBB0FF:N:0;cuir:564537:A:0;bois:413C2F:W:0",
	},
	["ARB-16"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA64EB:G:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;gemme:0073C4:G:30;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:D8DBE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;gemme:BD8A4D:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-17"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;cuir:342E34:L:0;bois:624630:W:0",
		"Orage;tranchant:8FAFD5:D:10;metal:395C8A:M:0;orne:6EAAFF:M:20;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:C9A2B1:F:22;metal:6C5765:M:18;orne:AEB3BD:D:18;cuir:564537:A:0;bois:413C2F:W:0",
	},
	["ARB-18"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA64EB:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Acier;tranchant:74B0B5:M:15;metal:055E78:M:10;orne:607690:D:0;lueur:00DBEB:N:0;cuir:472F33:L:0;bois:65634F:W:0",
		"Animation;tranchant:D8DBE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:564537:A:0;bois:554230:W:0",
	},
	["ARB-19"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:7CCBD2:M:15;metal:00708B:M:10;orne:607690:D:0;lueur:CBB0FF:N:0;cuir:4D353D:L:0;bois:69624E:W:0",
		"Animation;tranchant:E5EEFF:F:22;metal:919AAF:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:5A4A3F:A:0;bois:453B29:W:0",
	},
	["ARB-20"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:8FD968:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:8A7456:H:0;orne:E7D4AE:P:5;lueur:E7C275:N:0;cuir:392E16:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:C6CCE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:5A4A3B:A:0;bois:4A3A17:W:0",
	},
	["ARB-21"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;lueur:FF68D5:N:0;cuir:1C1424:L:0;bois:2C2034:W:0",
		"Animation;tranchant:C9A2B1:F:22;metal:6C5765:M:18;orne:AEB3BD:D:18;lueur:BBB0FF:N:0;cuir:564537:A:0;bois:413C2F:W:0",
	},
	["ARB-22"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Pierre;tranchant:7B6B4B:R:0;metal:543C38:S:0;orne:AD9D7B:H:0;lueur:DDAE6A:N:0;cuir:303B2A:L:0;bois:776F5C:W:0",
		"Animation;tranchant:D3DFF4:F:22;metal:7B94B5:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:5A5348:A:0;bois:4B392B:W:0",
	},
	["ARB-23"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Acier;tranchant:83A3AA:M:15;metal:34656A:M:10;orne:607690:D:0;lueur:33D8DF:N:0;cuir:332619:L:0;bois:69624E:W:0",
		"Animation;tranchant:C9A2B1:F:22;metal:6C5765:M:18;orne:AEB3BD:D:18;lueur:BBB0FF:N:0;cuir:564537:A:0;bois:413C2F:W:0",
	},
	["ARB-24"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF801C:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:663823:W:0",
		"Animation;tranchant:D8DBE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:564537:A:0;bois:604E3A:W:0",
	},
	["ARB-25"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:5B493C:M:0;orne:BB886E:M:0;lueur:FF9381:N:0;cuir:2E2315:L:0;bois:715654:W:0",
		"Animation;tranchant:FFD6FF:F:22;metal:B4A2CE:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:5A5348:A:0;bois:554230:W:0",
	},
	["ARB-26"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:76D9AB:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Givre;tranchant:90E9FF:I:0;metal:84B9DF:E:0;orne:E3FDFF:I:0;lueur:C7A8F2:N:0;cuir:788CA0:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:D8DBE3:F:22;metal:80858F:M:18;orne:AEB3BD:D:18;lueur:64C1FF:N:0;cuir:564537:A:0;bois:51493C:W:0",
	},
	["BFE-01"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:663823:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-02"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:663823:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-03"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Braise;tranchant:5C3026:C:0;metal:311B1B:M:0;orne:975623:M:10;lueur:90C55A:N:0;cuir:42221A:L:0;bois:623B1E:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-04"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:FF7E1A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Or;tranchant:FFD162:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:D3CA59:N:0;cuir:6E4620:L:0;bois:925F2F:W:0",
		"Animation;tranchant:FF9272:F:22;metal:6E392D:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-05"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:2C351C:M:0;orne:966E5A:M:0;lueur:FF95B4:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-06"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Magma;tranchant:2E2220:B:0;metal:170B00:M:0;orne:FF6B00:V:0;lueur:C6C33E:N:0;cuir:2A1A16:L:0;bois:3B252D:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-07"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:FF7E1A:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Braise;tranchant:5C3026:C:0;metal:463A38:M:0;orne:9F512C:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:54301F:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-08"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6C9D:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-09"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Bronze;tranchant:A76A33:M:15;metal:4E3500:M:10;orne:E5A35D:M:20;lueur:A7D46E:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-10"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:FFB028:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFED70:M:35;lueur:AAC96F:N:0;cuir:583818:L:0;bois:925F2F:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FFA18F:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-11"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:D3CA59:N:0;cuir:6E4620:L:0;bois:925F2F:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-12"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:FF7E1A:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Lune;tranchant:B3CEFF:F:20;metal:6E7CAA:M:0;orne:D1BCFF:M:15;lueur:7BB9FF:N:0;cuir:4C5480:L:0;bois:646E96:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-13"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6C9D:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-14"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:FF7E1A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:535542:M:0;orne:966E5A:M:0;lueur:BDB860:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:FF9272:F:22;metal:6E392D:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-15"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:663823:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-16"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:FF7E1A:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:291139:M:0;orne:562B9D:M:10;lueur:BE78FF:N:0;cuir:241832:L:0;bois:2C2034:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-17"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Venin;tranchant:5A8232:M:10;metal:324B2A:M:0;orne:82BE32:F:10;lueur:98D949:N:0;cuir:3C3822:L:0;bois:505A32:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-18"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:FF7E1A:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Bronze;tranchant:A76A33:M:15;metal:4E3500:M:10;orne:E5A35D:M:20;lueur:CCCA6F:N:0;cuir:633F2D:L:0;bois:905A3E:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-19"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:FF7E1A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Magma;tranchant:2E2220:B:0;metal:1E1816:M:0;orne:FF5B00:V:0;lueur:C6C33E:N:0;cuir:2A1A16:L:0;bois:3A2A24:W:0",
		"Animation;tranchant:FF9272:F:22;metal:6E392D:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-20"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:FF7E1A:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Sang;tranchant:8A1824:M:20;metal:5B242D:M:0;orne:B02834:M:15;lueur:FF8FDA:N:0;cuir:3A161A:L:0;bois:582828:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-21"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Magma;tranchant:2E2220:B:0;metal:1E1816:M:0;orne:FF5B00:V:0;lueur:95D777:N:0;cuir:2A1A16:L:0;bois:2E2315:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-22"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:FF7E1A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Braise;tranchant:5C3026:C:0;metal:473543:M:0;orne:9F512C:M:10;lueur:C1AF3C:N:0;cuir:42221A:L:0;bois:402215:W:0",
		"Animation;tranchant:FF9272:F:22;metal:6E392D:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-23"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:FF7E1A:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Bronze;tranchant:A76A33:M:15;metal:4E3500:M:10;orne:E5A35D:M:20;lueur:CCCA6F:N:0;cuir:582F19:L:0;bois:78442A:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-24"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:FFB028:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFED70:M:35;lueur:AAC96F:N:0;cuir:583818:L:0;bois:925F2F:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:FFA18F:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-25"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;lueur:FF7E1A:N:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Aube;tranchant:FFF9C9:F:25;metal:D6B25C:M:20;orne:FFD76E:M:30;lueur:D9C777:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FFC4A1:F:22;metal:996142:M:18;orne:FF9C3D:D:18;lueur:FF949C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BFE-26"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:FA3E22:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;lueur:965AE6:N:0;cuir:18141A:L:0;bois:221E22:W:0",
		"Animation;tranchant:FCA775:F:22;metal:996142:M:18;orne:DD6F2C:D:18;lueur:D8B66C:N:0;cuir:95451B:A:0;bois:89421A:W:0",
	},
	["BGI-01"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Givre;tranchant:89EEEC:I:0;metal:5D85BC:E:0;orne:EBF1FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-02"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Givre;tranchant:89EEEC:I:0;metal:5D85BC:E:0;orne:EBF1FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-03"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:708CFF:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;lueur:D344C9:N:0;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:B7E6FD:F:22;metal:6A8DA1:M:18;orne:84C1DF:D:18;lueur:34D2FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-04"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;lueur:57DAC4:N:0;cuir:293452:L:0;bois:3C5078:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-05"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Givre;tranchant:89EEEC:I:0;metal:5D85BC:E:0;orne:EBF1FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-06"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:20DBEA:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Brume;tranchant:7A9B9F:M:10;metal:BEDFD7:M:0;orne:E0FCFF:P:0;lueur:79D9AA:N:0;cuir:59787E:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:8AD8FF:F:22;metal:437399:M:18;orne:84D0F9:D:18;lueur:00BBFF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-07"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;gemme:3BD6FF:G:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Argent;tranchant:EFC5DE:F:30;metal:F4DCEC:M:30;orne:EEF3FF:F:25;gemme:E69CD5:G:20;lueur:00B8A9:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;gemme:85B2FF:N:0;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-08"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Verre;tranchant:8AD3CA:G:25;metal:7FB8A5:G:10;orne:ECF5FF:G:15;lueur:4AD2BC:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-09"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:3BD6FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Acier;tranchant:AAADC3:M:15;metal:5F5263:M:10;orne:527178:D:0;lueur:F3AFFF:N:0;cuir:463C38:L:0;bois:504D3A:W:0",
		"Animation;tranchant:94E0FF:F:22;metal:53859B:M:18;orne:7DDCF7:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-10"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Lune;tranchant:B8C3FB:F:20;metal:6579B3:M:0;orne:BEC1FF:M:15;lueur:F3AEEA:N:0;cuir:3C405D:L:0;bois:6B6991:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-11"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:3BD6FF:G:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Pierre;tranchant:96907E:R:0;metal:645E4B:S:0;orne:AAA08C:H:0;gemme:CCA961:G:0;lueur:E3C377:N:0;cuir:50463C:L:0;bois:8D7C6B:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;gemme:85B2FF:N:0;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-12"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;lueur:57DAC4:N:0;cuir:293452:L:0;bois:3C5078:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-13"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:20DBEA:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Argent;tranchant:FFD9FF:F:30;metal:D1DAF0:M:30;orne:EEF3FF:F:25;lueur:ADACFE:N:0;cuir:6F6A7D:L:0;bois:969696:W:0",
		"Animation;tranchant:8AD8FF:F:22;metal:437399:M:18;orne:84D0F9:D:18;lueur:00BBFF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-14"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:3BD6FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Acier;tranchant:AAADC3:M:15;metal:5F5263:M:10;orne:527178:D:0;lueur:F3AFFF:N:0;cuir:463C38:L:0;bois:504D3A:W:0",
		"Animation;tranchant:94E0FF:F:22;metal:53859B:M:18;orne:7DDCF7:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-15"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Givre;tranchant:89EEEC:I:0;metal:5D85BC:E:0;orne:EBF1FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-16"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;lueur:FBBA61:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-17"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:F4BE5A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-18"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:3BD6FF:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Argent;tranchant:FFE0F6:F:30;metal:C8CCD6:M:30;orne:EBF3FF:F:25;lueur:00B8A9:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:B7E6FD:F:22;metal:618BA6:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-19"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:20DBEA:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Verre;tranchant:97FFFF:G:25;metal:AADEEB:G:10;orne:CCFCFF:G:15;lueur:78D9AA:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:8AD8FF:F:22;metal:437399:M:18;orne:84D0F9:D:18;lueur:00BBFF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-20"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:3BD6FF:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Lune;tranchant:CEC8FF:F:20;metal:7476AF:M:0;orne:BEC1FF:M:15;lueur:F3AEEA:N:0;cuir:3C4264:L:0;bois:6B6991:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:226F8C:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-21"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:3BD6FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;lueur:D67DFF:N:0;cuir:1E1626:L:0;bois:2C2034:W:0",
		"Animation;tranchant:84DDFE:F:22;metal:3E7688:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-22"] = {
		"Origine;tranchant:E4F6FF:M:8;metal:94BED8:M:4;orne:68A0CE:M:0;lueur:3BD6FF:N:0;cuir:304260:L:0;bois:607082:W:0",
		"Os;tranchant:D7CEB0:P:5;metal:AAA08C:H:0;orne:CDBEA0:P:5;lueur:BBD06E:N:0;cuir:46342A:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:84D2FA:F:22;metal:597C87:M:18;orne:87D2E0:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:296382:W:0",
	},
	["BGI-23"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:3BD6FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Brume;tranchant:94B3AC:M:10;metal:76A08A:M:0;orne:B9D3C6:P:0;lueur:4BD2BC:N:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:94E0FF:F:22;metal:53859B:M:18;orne:7DDCF7:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-24"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:3BD6FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Givre;tranchant:94C6B8:I:0;metal:6CC5F0:E:0;orne:E6F2FF:I:0;lueur:00DBCB:N:0;cuir:7D91A5:L:0;bois:BECDD7:W:0",
		"Animation;tranchant:94E0FF:F:22;metal:53859B:M:18;orne:7DDCF7:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-25"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:3BD6FF:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Os;tranchant:E4DCC4:P:5;metal:AAA08C:H:0;orne:CDBEA0:P:5;lueur:BBD06E:N:0;cuir:5D4442:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:B7E6FD:F:22;metal:6893AE:M:18;orne:84C1DF:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BGI-26"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:3BD6FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;lueur:57DAC4:N:0;cuir:1D3460:L:0;bois:3C5078:W:0",
		"Animation;tranchant:94E0FF:F:22;metal:53859B:M:18;orne:7DDCF7:D:18;lueur:8DB3FF:N:0;cuir:507697:A:0;bois:506A7F:W:0",
	},
	["BLU-01"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Aube;tranchant:DFFCAF:F:25;metal:D6B25C:M:20;orne:FFED71:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:E4CA9B:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-02"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Or;tranchant:FFD162:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:FFA77A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-03"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:D6C778:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:8ED88B:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:FFA982:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-04"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:56D3FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D3934E:M:20;lueur:FF9F63:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:D9C677:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-05"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Argent;tranchant:EEF0F8:F:30;metal:C8CCD6:M:30;orne:E1E6F0:F:25;lueur:43CCFF:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-06"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:E6C44A:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Or;tranchant:FFC652:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:FFA77A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FFDF98:F:22;metal:77795B:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-07"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Aube;tranchant:DFFCAF:F:25;metal:D6B25C:M:20;orne:FFED71:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:E4CA9B:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-08"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:E6C44A:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Argent;tranchant:FFD9FF:F:30;metal:D1DAF0:M:30;orne:EEF3FF:F:25;lueur:43CCFF:N:0;cuir:6F6A7D:L:0;bois:969696:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:A3946F:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-09"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Or;tranchant:FFD162:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:FFA77A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-10"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;gemme:E6C44A:G:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Os;tranchant:B2A392:P:5;metal:D38D7C:H:0;orne:C8BBAA:P:5;gemme:00BCA1:N:0;lueur:FFAB85:N:0;cuir:46342A:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;gemme:A1D48D:N:0;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-11"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:D6C778:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Verre;tranchant:8CDBE2:G:25;metal:57C3D9:G:10;orne:C1EBF0:G:15;lueur:2EDBDF:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:FFA982:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-12"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Aube;tranchant:DFFCAF:F:25;metal:D6B25C:M:20;orne:FFED71:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:E4CA9B:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-13"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:E6C44A:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Lune;tranchant:CDDCFF:F:20;metal:6E7CAA:M:0;orne:AAB9EB:M:15;lueur:7BB9FF:N:0;cuir:3C4264:L:0;bois:646E96:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:A69F6C:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-14"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Or;tranchant:FFC652:F:30;metal:C89632:M:25;orne:FFED70:M:35;lueur:FFA77A:N:0;cuir:583818:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-15"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;lueur:E6C44A:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:7C472D:M:10;orne:DD8E55:M:20;lueur:FF9E6D:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FFDC96:F:22;metal:817659:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-16"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Brume;tranchant:BECED0:M:10;metal:7E9BA6:M:0;orne:AAC4C8:P:0;lueur:2FDBDF:N:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-17"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:D6C778:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Verre;tranchant:8CDBE2:G:25;metal:57C3D9:G:10;orne:C1EBF0:G:15;lueur:2EDBDF:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:FFA982:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-18"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:E6C44A:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Aube;tranchant:D8FFC0:F:25;metal:D6B25C:M:20;orne:FFDC61:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FFDF98:F:22;metal:77795B:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-19"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:56D3FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;lueur:00DAD0:N:0;cuir:293452:L:0;bois:3C5078:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:D9C677:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-20"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Or;tranchant:FFD162:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:FFA77A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-21"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:56D3FF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Aube;tranchant:BAECCA:F:25;metal:D6B25C:M:20;orne:FFDC61:M:30;lueur:93D880:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:D9C677:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-22"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:D6C778:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Braise;tranchant:5C3026:C:0;metal:463A38:M:0;orne:B2562A:M:10;lueur:FF7B95:N:0;cuir:42221A:L:0;bois:54301F:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:FFA982:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-23"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:D6C778:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D3934E:M:20;lueur:FF9DB9:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:FFA982:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-24"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Aube;tranchant:F8FFFB:F:25;metal:D6B25C:M:20;orne:FFDC61:M:30;lueur:FFAA81:N:0;cuir:C8B08C:L:0;bois:DEC496:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-25"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;lueur:E6C44A:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Argent;tranchant:EEF0F8:F:30;metal:C8CCD6:M:30;orne:E1E6F0:F:25;lueur:43CCFF:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:999072:M:18;orne:DDC886:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BLU-26"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:E6C44A:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:FFA77A:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FCEBB9:F:22;metal:998D6F:M:18;orne:F1D493:D:18;lueur:A0D48E:N:0;cuir:95875D:A:0;bois:897850:W:0",
	},
	["BDA-01"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;gemme:AA60EE:G:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:291139:M:0;orne:353FB1:M:10;gemme:0097FF:N:0;lueur:0097FF:N:0;cuir:241832:L:0;bois:1F192E:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:AA4E70:N:0;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-02"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Brume;tranchant:BECED0:M:10;metal:8C9CA0:M:0;orne:AAC4C8:P:0;lueur:2FDBDF:N:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-03"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:AA60EE:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;lueur:0597FF:N:0;cuir:18141A:L:0;bois:221E22:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-04"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Os;tranchant:EBE9CA:P:5;metal:AAA08C:H:0;orne:CDBEA0:P:5;lueur:BBD06E:N:0;cuir:46342A:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-05"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:86DC58:G:0;lueur:86DC58:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:837564:H:0;orne:DED6B6:P:5;gemme:DDBB63:N:0;lueur:E7C275:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:825393:N:0;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-06"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:291139:M:0;orne:353FB1:M:10;lueur:0097FF:N:0;cuir:241832:L:0;bois:1F192E:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-07"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;lueur:0597FF:N:0;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-08"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;gemme:E83446:G:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;gemme:B66400:N:0;lueur:CE7C23:N:0;cuir:3A161A:L:0;bois:5D1F2A:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:825393:N:0;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-09"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Pierre;tranchant:96947E:R:0;metal:645E4B:S:0;orne:AAA08C:H:0;lueur:E3C377:N:0;cuir:50463C:L:0;bois:786858:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-10"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Braise;tranchant:5C3026:C:0;metal:5E422D:M:0;orne:B2562A:M:10;lueur:FFA03C:N:0;cuir:42221A:L:0;bois:54301F:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-11"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:86DC58:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4A282C:M:0;orne:B02834:M:15;lueur:FF505A:N:0;cuir:3D0F1C:L:0;bois:582828:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-12"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:2C351C:M:0;orne:966E5A:M:0;lueur:FFB26C:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-13"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:AA60EE:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;lueur:0597FF:N:0;cuir:18141A:L:0;bois:221E22:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-14"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:86DC58:G:0;lueur:86DC58:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:AF9989:P:5;metal:837564:H:0;orne:DED6B6:P:5;gemme:DDBB63:N:0;lueur:E7C275:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:825393:N:0;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-15"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:AA60EE:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;lueur:0097FF:N:0;cuir:1E1626:L:0;bois:2C2638:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-16"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Magma;tranchant:2E2220:B:0;metal:1E1816:M:0;orne:FF781E:V:0;lueur:F4BE46:N:0;cuir:2A1A16:L:0;bois:2E2315:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-17"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:AA60EE:G:0;lueur:AA60EE:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;gemme:0073C4:G:30;lueur:0597FF:N:0;cuir:18141A:L:0;bois:221E22:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;gemme:AA4E70:N:0;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-18"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:AA60EE:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Lune;tranchant:CDDCFF:F:20;metal:6E7CAA:M:0;orne:AAB9EB:M:15;lueur:7BB9FF:N:0;cuir:3C4264:L:0;bois:646E96:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-19"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:86DC58:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Brume;tranchant:B1C9DA:M:10;metal:7E9BA6:M:0;orne:AAC4C8:P:0;lueur:2FDBDF:N:0;cuir:647074:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-20"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:AA60EE:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Venin;tranchant:5A8232:M:10;metal:33431F:M:0;orne:82BE32:F:10;lueur:98D949:N:0;cuir:3C3822:L:0;bois:505A32:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-21"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA60EE:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Cendre;tranchant:6D6250:S:0;metal:6F6050:M:0;orne:966E5A:M:0;lueur:FFAA64:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-22"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Braise;tranchant:5C3026:C:0;metal:311B1B:M:0;orne:A65A1B:M:10;lueur:FFA03C:N:0;cuir:42221A:L:0;bois:623B1E:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-23"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:AA60EE:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Os;tranchant:F3E7C0:P:5;metal:BBAD90:H:0;orne:CDBEA0:P:5;lueur:BBD06E:N:0;cuir:3A2322:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-24"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;lueur:AA60EE:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:6EAAFF:M:20;lueur:4FC8FF:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:FFA0CA:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-25"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:E83446:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Acier;tranchant:99C4E0:M:15;metal:508298:M:10;orne:8C96A4:D:0;lueur:6ABAFC:N:0;cuir:463C38:L:0;bois:605448:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["BDA-26"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;lueur:86DC58:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Pierre;tranchant:96907E:R:0;metal:64605A:S:0;orne:B7CCBB:H:0;lueur:E3C377:N:0;cuir:50463C:L:0;bois:7D6D5D:W:0",
		"Animation;tranchant:C180EA:F:22;metal:714693:M:18;orne:913CC5:D:18;lueur:C992EC:N:0;cuir:3A1947:A:0;bois:3E1E3E:W:0",
	},
	["MAS-01"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;gemme:FFB43C:G:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FFE4BF:F:22;metal:978068:M:18;orne:D4B798:D:18;gemme:B9ACFF:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-02"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Azur;tranchant:3C82DC:M:20;metal:28508C:M:0;orne:5AAAF5:M:20;gemme:2FC8FF:N:0;cuir:28365A:L:0;bois:3C5078:W:0",
		"Animation;tranchant:EEDBC3:F:22;metal:9A8978:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-03"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;lueur:76D9AB:N:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Pierre;tranchant:96907E:R:0;metal:484B38:S:0;orne:897366:H:0;gemme:CCA961:G:0;lueur:B6D16C:N:0;cuir:514334:L:0;bois:7D6D5D:W:0",
		"Animation;tranchant:EEDBC3:F:22;metal:908578:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-04"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Sylve;tranchant:608C54:M:5;metal:465C3C:M:0;orne:96C45A:M:0;cuir:64532E:L:0;bois:608040:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-05"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:A89B91:P:5;metal:6E9877:H:0;orne:B4CD9C:P:5;gemme:DDBB63:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:F0B191:F:22;metal:827262:M:18;orne:F3CEB3:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:705861:W:0",
	},
	["MAS-06"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Pierre;tranchant:7B6B4B:R:0;metal:543C38:S:0;orne:79957F:H:0;gemme:D7A564:G:0;cuir:565441:L:0;bois:776F5C:W:0",
		"Animation;tranchant:F7E7CE:F:22;metal:D0AD94:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-07"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Aube;tranchant:FFF1A3:F:25;metal:D6B25C:M:20;orne:FFEA7E:M:30;cuir:C8B08C:L:0;bois:E4CA9B:W:0",
		"Animation;tranchant:EAB2A8:F:22;metal:827262:M:18;orne:CCB392:D:18;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-08"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Cendre;tranchant:726052:S:0;metal:4A3D2E:M:0;orne:9A6950:M:0;gemme:E68C50:N:0;lueur:FF8D7C:N:0;cuir:3C252C:L:0;bois:4F503C:W:0",
		"Animation;tranchant:F7E7CE:F:22;metal:D0AD94:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;lueur:DDAE6B:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-09"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Orage;tranchant:96AAD2:D:10;metal:505C82:M:0;orne:74AFFF:M:20;gemme:D6C948:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FFE1C2:F:22;metal:908578:M:18;orne:CCB392:D:18;gemme:D9AAFF:N:0;cuir:616068:A:0;bois:705861:W:0",
	},
	["MAS-10"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Argent;tranchant:DEEAFF:F:30;metal:C8CCD6:M:30;orne:E1E6F0:F:25;gemme:37C9FF:G:20;cuir:818196:L:0;bois:969696:W:0",
		"Animation;tranchant:EEDBC3:F:22;metal:9A8978:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-11"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;gemme:FF801C:G:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Braise;tranchant:5C3026:C:0;metal:1B1400:M:0;orne:8B3623:M:10;gemme:FF6F80:N:0;cuir:42221A:L:0;bois:663823:W:0",
		"Animation;tranchant:EEDBC3:F:22;metal:9A8978:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-12"] = {
		"Origine;tranchant:F4ECD2:M:8;metal:C6BAA0:M:4;orne:E0AA34:M:0;gemme:E3C455:G:0;lueur:E3C455:N:0;cuir:80542E:L:0;bois:BEA278:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFED70:M:35;gemme:FF8C4F:G:0;lueur:A1D580:N:0;cuir:583818:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:EAB2A8:F:22;metal:827262:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;lueur:FFAB81:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-13"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Ombre;tranchant:3A2C54:S:0;metal:28203A:M:0;orne:603C96:M:10;lueur:BE78FF:N:0;cuir:1E1626:L:0;bois:2C2034:W:0",
		"Animation;tranchant:F7E7CE:F:22;metal:D0AD94:M:18;orne:CCB392:D:18;lueur:DDAE6B:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-14"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;lueur:8FD968:N:0;cuir:422824:L:0;bois:584638:W:0",
		"Os;tranchant:A89B91:P:5;metal:6E9877:H:0;orne:B4CD9C:P:5;gemme:DDBB63:N:0;lueur:57DCBF:N:0;cuir:4B4231:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:F0B191:F:22;metal:827262:M:18;orne:F3CEB3:D:18;gemme:A8B0FE:N:0;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:705861:W:0",
	},
	["MAS-15"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;gemme:5AAAFF:G:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:F0AA3C:G:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FFE1C2:F:22;metal:908578:M:18;orne:CCB392:D:18;gemme:D9AAFF:N:0;cuir:616068:A:0;bois:705861:W:0",
	},
	["MAS-16"] = {
		"Origine;tranchant:D68A50:M:8;metal:584642:M:4;orne:C45C22:M:0;gemme:FF801C:G:0;cuir:7C2E1C:L:0;bois:482E22:W:0",
		"Acier;tranchant:ACB4C0:M:15;metal:5A6E88:M:10;orne:8C96A4:D:0;gemme:48CEFF:G:0;cuir:463C38:L:0;bois:64503A:W:0",
		"Animation;tranchant:EEDBC3:F:22;metal:9A8978:M:18;orne:CCB392:D:18;gemme:A8B0FE:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-17"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Argent;tranchant:FFD3FF:F:30;metal:E3D5EA:M:30;orne:E1E6F0:F:25;gemme:00C0C3:G:20;cuir:818196:L:0;bois:969696:W:0",
		"Animation;tranchant:FFE4BF:F:22;metal:978068:M:18;orne:D4B798:D:18;gemme:B9ACFF:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-18"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;metal:594E3D:S:0;orne:779771:H:0;lueur:FF9C97:N:0;cuir:454734:L:0;bois:7D6D5D:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;lueur:92A659:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-19"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Orage;tranchant:92ADDF:D:10;metal:465278:M:0;orne:6EAAFF:M:20;lueur:4FC8FF:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;lueur:92A659:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-20"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;metal:594E3D:S:0;orne:779771:H:0;lueur:FF9C97:N:0;cuir:454734:L:0;bois:7D6D5D:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;lueur:92A659:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-21"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;lueur:6BD0FF:N:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;lueur:FF8E78:N:0;cuir:563422:L:0;bois:704C30:W:0",
		"Animation;tranchant:FFD9BA:F:22;metal:8F8270:M:18;orne:CCB392:D:18;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:645260:W:0",
	},
	["MAS-22"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:593F3F:M:0;orne:966E5A:M:0;lueur:FF8D7C:N:0;cuir:3C322C:L:0;bois:4C513E:W:0",
		"Animation;tranchant:FFC7B0:F:22;metal:C09089:M:18;orne:CCB392:D:18;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-23"] = {
		"Origine;tranchant:E2EAF6:M:8;metal:9CACC4:M:4;orne:3868BC:M:0;lueur:5AAAFF:N:0;cuir:263A6E:L:0;bois:68584A:W:0",
		"Verre;tranchant:B0F5E3:G:25;metal:8CD1CC:G:10;orne:B4DCE6:G:15;lueur:2EDBDF:N:0;cuir:6E8C96:L:0;bois:A0B8BE:W:0",
		"Animation;tranchant:FFE1C2:F:22;metal:908578:M:18;orne:CCB392:D:18;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:705861:W:0",
	},
	["MAS-24"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Acier;tranchant:B3C8E6:M:15;metal:445871:M:10;orne:8C96A4:D:0;lueur:6ABAFC:N:0;cuir:543C43:L:0;bois:4C4E3B:W:0",
		"Animation;tranchant:F7E7CE:F:22;metal:D0AD94:M:18;orne:CCB392:D:18;lueur:DDAE6B:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;lueur:AAC96F:N:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:FFE4BF:F:22;metal:978068:M:18;orne:D4B798:D:18;lueur:EFBE7A:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["MAS-26"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Brume;tranchant:A9F5EE:M:10;metal:96C7CE:M:0;orne:AAC4C8:P:0;lueur:2FDBDF:N:0;cuir:517171:L:0;bois:96A0A0:W:0",
		"Animation;tranchant:FFE2C1:F:22;metal:AD9978:M:18;orne:CCB392:D:18;lueur:92A659:N:0;cuir:616068:A:0;bois:5E5859:W:0",
	},
	["FLE-01"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:12101A:M:30;orne:3C285A:M:20;gemme:783CC8:G:30;cuir:18141A:L:0;bois:221E22:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:886DA5:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-02"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:C6E3FF:M:15;metal:7B97A4:M:10;orne:8C96A4:D:0;gemme:65BBFC:G:0;lueur:6ABAFC:N:0;cuir:5D4344:L:0;bois:575441:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-03"] = {
		"Origine;tranchant:DEAC70:M:8;metal:A26C3E:M:4;orne:54866E:M:0;gemme:76D9AB:G:0;cuir:384A3E:L:0;bois:60402A:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:544E4A:M:0;orne:966E5A:M:0;gemme:DB9246:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:602D2D:W:0",
	},
	["FLE-04"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Acier;tranchant:9DA6BB:M:15;metal:375B6F:M:10;orne:8C96A4:D:0;gemme:65BBFC:G:0;cuir:463C38:L:0;bois:6C564C:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-05"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:F0AA3C:G:0;cuir:533220:L:0;bois:704C30:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-06"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:38542C:M:0;orne:A4D267:M:0;gemme:00D092:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-07"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Sylve;tranchant:608C54:M:5;metal:465C3C:M:0;orne:96C45A:M:0;gemme:00DAAE:N:0;cuir:5A462C:L:0;bois:608040:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-08"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Sylve;tranchant:608C54:M:5;metal:3D5233:M:0;orne:96C45A:M:0;gemme:00D196:N:0;cuir:624A29:L:0;bois:608040:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-09"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;gemme:E8923E:G:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Acier;tranchant:C6E3FF:M:15;metal:7B97A4:M:10;orne:8C96A4:D:0;gemme:65BBFC:G:0;lueur:6ABAFC:N:0;cuir:5D4344:L:0;bois:575441:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-10"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;gemme:E2AA5A:G:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Pierre;tranchant:928B76:R:0;metal:594E3D:S:0;orne:B8AD99:H:0;gemme:869549:G:0;cuir:454734:L:0;bois:786858:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:886DA5:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-11"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;lueur:37DBD9:N:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Orage;tranchant:87A7CC:D:10;metal:2D476A:M:0;orne:6EAAFF:M:20;gemme:D6C948:N:0;lueur:4FC8FF:N:0;cuir:3C425C:L:0;bois:5A6482:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-12"] = {
		"Origine;tranchant:EAE2CA:M:8;metal:C4BA9E:M:4;orne:9E8E70:M:0;gemme:8FD968:G:0;cuir:422824:L:0;bois:584638:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;gemme:F0AA3C:G:0;cuir:583A23:L:0;bois:755134:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-13"] = {
		"Origine;tranchant:EEF4FA:M:8;metal:B2BCC8:M:4;orne:96A8C4:M:0;gemme:6BD0FF:G:0;cuir:3E425A:L:0;bois:74645C:W:0",
		"Os;tranchant:E9D4B0:P:5;metal:AB9D80:H:0;orne:CDBEA0:P:5;gemme:B4D265:N:0;cuir:46342A:L:0;bois:C8BEA0:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-14"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;gemme:9ED84C:G:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Acier;tranchant:9DA6BB:M:15;metal:375B6F:M:10;orne:8C96A4:D:0;gemme:65BBFC:G:0;cuir:463C38:L:0;bois:6C564C:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-15"] = {
		"Origine;tranchant:CEDCDE:M:8;metal:88989C:M:4;orne:9CB2B4:M:0;gemme:37DBD9:G:0;cuir:48565E:L:0;bois:78746C:W:0",
		"Venin;tranchant:5A8232:M:10;metal:3C4C28:M:0;orne:82BE32:F:10;gemme:75DF2D:N:0;cuir:3C3822:L:0;bois:505A32:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-16"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;gemme:B0D185:G:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Or;tranchant:F0C85A:F:30;metal:C89632:M:25;orne:FFD65A:M:35;gemme:FFB43C:G:0;cuir:6E4620:L:0;bois:8C5A2A:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-17"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;gemme:4CC1FE:G:0;cuir:342E34:L:0;bois:624630:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:FFA763:M:20;gemme:F0AA3C:G:0;cuir:533220:L:0;bois:835632:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:7E6894:M:18;orne:B391DF:D:18;gemme:CB6A6D:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-18"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:49341C:M:0;orne:C17963:M:0;lueur:FF9596:N:0;cuir:3C412F:L:0;bois:605650:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-19"] = {
		"Origine;tranchant:BAAAA8:M:8;metal:60585A:M:4;orne:A62824:M:0;lueur:F54632:N:0;cuir:7A201E:L:0;bois:502C24:W:0",
		"Sang;tranchant:8A1824:M:20;metal:4C2323:M:0;orne:B0004B:M:15;lueur:FF6BA4:N:0;cuir:3A161A:L:0;bois:461725:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:702F30:W:0",
	},
	["FLE-20"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Bronze;tranchant:BE7E46:M:15;metal:825430:M:10;orne:D69650:M:20;lueur:FF8B74:N:0;cuir:432000:L:0;bois:704C30:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:886DA5:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-21"] = {
		"Origine;tranchant:7E7E94:M:8;metal:32323C:M:4;orne:704C96:M:0;lueur:AA64EB:N:0;cuir:1E1A1E:L:0;bois:2E2626:W:0",
		"Obsidienne;tranchant:1C1A24:M:45;metal:000027:M:30;orne:32214A:M:20;lueur:FF56AE:N:0;cuir:00001A:L:0;bois:121726:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:84B6FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-22"] = {
		"Origine;tranchant:BCC4AC:M:8;metal:747A6C:M:4;orne:6E8C3A:M:0;lueur:9ED84C:N:0;cuir:3E4E28:L:0;bois:5C4A2A:W:0",
		"Cendre;tranchant:766E6A:S:0;metal:593F3F:M:0;orne:966E5A:M:0;lueur:FFAA64:N:0;cuir:3C322C:L:0;bois:605650:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-23"] = {
		"Origine;tranchant:9CA0A8:M:8;metal:54565C:M:4;orne:7C6852:M:0;lueur:E8923E:N:0;cuir:3E2A1E:L:0;bois:684A30:W:0",
		"Cendre;tranchant:7C665B:S:0;metal:49341C:M:0;orne:C17963:M:0;lueur:FF9596:N:0;cuir:3C412F:L:0;bois:605650:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-24"] = {
		"Origine;tranchant:A8A49A:M:8;metal:807C74:M:4;orne:5C5852:M:0;lueur:B0D185:N:0;cuir:463426:L:0;bois:6E543A:W:0",
		"Argent;tranchant:EEF0F8:F:30;metal:C8CCD6:M:30;orne:E1E6F0:F:25;lueur:43CCFF:N:0;cuir:6E6E78:L:0;bois:969696:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:8373A1:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-25"] = {
		"Origine;tranchant:DAE2EA:M:8;metal:8E98A6:M:4;orne:B08C48:M:0;lueur:4CC1FE:N:0;cuir:342E34:L:0;bois:624630:W:0",
		"Venin;tranchant:5A8232:M:10;metal:3C4C28:M:0;orne:82BE32:F:10;lueur:98D949:N:0;cuir:3C3822:L:0;bois:505A32:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:7E6894:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
	["FLE-26"] = {
		"Origine;tranchant:C4CAD0:M:8;metal:80858C:M:4;orne:70685E:M:0;lueur:E2AA5A:N:0;cuir:543A2A:L:0;bois:A89276:W:0",
		"Sylve;tranchant:608C54:M:5;metal:465C3C:M:0;orne:96C45A:M:0;lueur:93D963:N:0;cuir:64532E:L:0;bois:608040:W:0",
		"Animation;tranchant:DBC1FD:F:22;metal:886DA5:M:18;orne:B391DF:D:18;lueur:DBB5FF:N:0;cuir:662F31:A:0;bois:62302C:W:0",
	},
}

WeaponSkins.materials = materials
WeaponSkins.rarity = rarity
WeaponSkins.skins = skins

return WeaponSkins
