-- Bibliothèque solide : ServerStorage.ModelesVillage.<nom> (Model, pivot à l'origine, façade vers +Z)
local AS,IS,MS=game:GetService("AssetService"),game:GetService("InsertService"),game:GetService("MaterialService")
local LIBRES={Foliage=true,FoliageB=true,Fleur=true,Glow=true,Cloth=true,AccentB=true,Papier=true}
local SANS_OMBRE={Glow=true,Glass=true,Fleur=true,Papier=true}
local R={Wood={{96,66,44},"Wood","RF_poutre"},WoodB={{150,112,74},"Wood","RF_bois"},Accent={{84,122,116},"Fabric","RF_tapis"},AccentB={{168,74,52},"Fabric","RF_tapis"},Cloth={{222,208,180},"Fabric","RF_tapis"},Cuivre={{190,112,66},"Metal","RF_metal_martele"},Glow={{255,184,92},"Neon"},Paille={{196,164,106},"Grass","RF_chaume"},Pain={{198,138,72},"SmoothPlastic"},Papier={{240,216,168},"Fabric"},StoneB={{172,162,144},"Limestone","RF_pierre_lisse"},Stone={{178,166,146},"Cobblestone","RF_pierre_champs"},Trim={{74,70,68},"Metal","RF_metal_martele"},Fleur={{226,120,110},"Fabric"},Foliage={{92,124,62},"LeafyGrass"},FoliageB={{146,170,92},"LeafyGrass"},Glass={{255,206,128},"Glass"},Wall={{236,226,204},"Plaster","RF_torchis"},Roof={{194,163,105},"Grass","RF_chaume"},Etain={{168,172,176},"Metal","RF_metal_brosse"},Or={{236,184,74},"Metal","RF_metal_brosse"},Bronze={{150,110,60},"Metal","RF_metal_martele"}}
local B="bois"
local L={
{"maison_longere",104667561809363,{Foliage={226,170,110},Roof={196,164,106},Wood={168,172,176}},"Roof Wood"},
{"maison_colombage",132659868800946,{Foliage={226,153,110},Roof={150,112,78,B},Wood={96,70,68}},""},
{"maison_perron",75717830756319,{Foliage={226,124,110},Roof={185,155,100},Stone={186,172,146},Wall={185,109,65},Wood={148,111,73}},""},
{"maison_ronde",128299352091456,{Foliage={226,124,110},Wall={238,222,188},Wood={196,146,74}},""},
{"maison_tisserands",80350155549665,{Foliage={216,181,90},Roof={150,112,134,B},Wall={214,182,150},Wood={96,70,68}},""},
{"forge_haldren",74490953093437,{Accent={62,86,92,B},Roof={112,98,88,B},Stone={166,152,132},Wall={214,194,158}},"Wood"},
{"auberge_lueur",122012403647542,{Accent={158,70,46,B},Roof={176,144,94},Wall={236,214,170}},"Wood"},
{"halle_marche",74061014024253,{Roof={146,100,72,B}},"Wood"},
{"tour_cloche",119907692252834,{Accent={86,118,112,B},Roof={104,96,92,B},Stone={184,172,150}},"Wood WoodB"},
{"cloche_felee",107640099138267,{},"Wood"},
{"maison_longere_interieur",131781341185540,{StoneB={236,226,204},Trim={186,110,68},WoodB={150,116,80}},"Cloth Trim Wood"},
{"maison_colombage_interieur",90641241966874,{StoneB={236,226,204},Trim={189,112,68},WoodB={150,116,110}},"Cloth Wood"},
{"forge_haldren_atelier",82822226137063,{Cuivre={196,138,86},WoodB={140,104,70}},"Etain Wood WoodB"},
{"forge_haldren_chambre",107693813874913,{AccentB={96,104,112},Cuivre={196,138,86},WoodB={140,104,70}},"Wood WoodB"},
{"auberge_lueur_salle",110112185225517,{AccentB={150,58,44},Cuivre={196,138,86}},"Wood WoodB"},
{"auberge_lueur_etage",102321783995919,{Accent={64,92,120,B},AccentB={150,58,44},Foliage={96,122,86}},"Wood WoodB"},
{"mat_lanternes",121448803118042,{Foliage={96,126,62}},"Paille Wood"},
{"guirlande_24",76786222477410,{},"Paille Trim"},{"guirlande_40",124256990223505,{},"Paille Trim"},
{"etal_lanternes",78785935978372,{},"Wood"},{"etal_soupe",125883540977202,{AccentB={188,120,52}},"Wood"},
{"etal_fruits_village",117269546046663,{AccentB={104,132,74},Fleur={204,72,52}},"Wood"},
{"etal_jouets",104310081777179,{Accent={86,116,158},AccentB={202,96,70}},"Wood WoodB"},
{"etal_renverse",71345691578229,{AccentB={196,70,56}},"Wood"},
{"estrade_musiciens",103911941916289,{},"Wood"},{"table_fete",89322886950093,{Fleur={204,78,58}},"Wood"},{"banc_fete",111594631872718,{},"Wood"},
{"lanterne_posee_allumee",112645933296644,{AccentB={196,70,56}},"Wood"},{"lanterne_portee_allumee",124179909631812,{AccentB={196,70,56}},"Etain Glow Trim"},
}
return function(secondes)
 local deb,o,faits=os.clock(),{},0
 local bib=game.ServerStorage:FindFirstChild("ModelesVillage") or Instance.new("Folder"); bib.Name="ModelesVillage"; bib.Parent=game.ServerStorage
 for _,e in L do
  if bib:FindFirstChild(e[1]) then faits+=1 continue end
  if os.clock()-deb>secondes then break end
  local ok,s=pcall(IS.LoadAsset,IS,e[2]) if not ok then o[#o+1]=e[1].." "..tostring(s) continue end
  local m=Instance.new("Model"); m.Name=e[1]; local rate=false
  for _,p in s:GetDescendants() do if p:IsA("MeshPart") then
   local role=string.match(p.Name,"__(.+)$") or p.Name; local d=R[role]
   if not d then o[#o+1]=e[1].."."..role.."?" rate=true continue end
   local c,mat,var=d[1],d[2],d[3]; local x=e[3][role]
   if x then c=x if x[4]==B then mat,var="Wood","RF_bois" end end
   local solide=not LIBRES[role]
   local ok2,q=pcall(AS.CreateMeshPartAsync,AS,p.MeshContent,{CollisionFidelity=if solide then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
   if not ok2 then o[#o+1]=e[1].."."..role.." "..tostring(q) rate=true continue end
   q.Name=role; q.Size=p.Size; q.Color=Color3.fromRGB(c[1],c[2],c[3]); q.Material=Enum.Material[mat]
   if var then local v=MS:FindFirstChild(var) if v then q.Material=v.BaseMaterial else o[#o+1]="variante "..var end q.MaterialVariant=var end
   q.DoubleSided=string.find(" "..e[4].." "," "..role.." ",1,true)~=nil
   q.Transparency=role=="Glass" and 0.35 or 0; q.CastShadow=not SANS_OMBRE[role]
   q.Anchored,q.CanCollide,q.CanTouch,q.CanQuery=true,solide,false,solide
   q.CFrame=CFrame.new(-p.Position.X,p.Position.Y,-p.Position.Z)*CFrame.Angles(0,math.pi,0); q.Parent=m
  end end
  s:Destroy(); m.WorldPivot=CFrame.identity
  if not rate then m.Parent=bib faits+=1 end
 end
 return faits.."/"..#L.." en "..math.floor(os.clock()-deb).." s ; "..table.concat(o," | ")
end
