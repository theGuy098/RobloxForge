--!nocheck
local Loader = require("../tests/support/Loader")
local Data = Loader.load("data","MobilierServicesData")
local Logic = Loader.load("logic","MobilierServices")
local S = Loader.load("data","ServicesVilleData")
local SV = Loader.load("logic","ServicesVille")
local CN = require("../src/shared/data/carte/CarteNoms")
local liste,coffres={},{}
for _,r in SV.reperes(S,{coffres=true,passeurs=true,crime=true,prison=true,guilde=true}) do table.insert(liste,{tag=r.tag,nom=r.nom,x=r.x,y=r.y+1,z=r.z}) end
for id,v in S.villes do coffres[id]=v.coffre; table.insert(liste,{tag=S.marche.tag,nom=id,x=v.coffre[1]+S.marche.dx,y=v.coffre[2]+1,z=v.coffre[3]}) end
local poses=Logic.plan(Data,liste,CN.villes,coffres)
for _,a in poses do if a.sorte=="marche" then
 for _,b in poses do if b.sorte=="coffre" and b.ville==a.ville then
  local c,s=math.cos(b.lacet),math.sin(b.lacet); local dx,dz=a.x-b.x,a.z-b.z
  print(a.ville, "droite",dx*c-dz*s,"devant",dx*s+dz*c, "xz",a.x,a.z,"coffre",b.x,b.z, a.lacet==b.lacet)
 end end
end end
local fs=require("@lune/fs"); local serde=require("@lune/serde")
local relief = Loader.load("logic","CarteRelief").new(require("../src/shared/data/carte"))
local V={} for _,v in CN.villes do V[v.id]=v end
local function rect(x,z,l,p,a) local o={} for _,c in {{-l,-p},{l,-p},{l,p},{-l,p}} do local u,v=c[1]/2,c[2]/2
 table.insert(o,{x=x+u*math.cos(a)+v*math.sin(a), z=z-u*math.sin(a)+v*math.cos(a)}) end return o end
local function emp(m,x,z,l) return Logic.coins(Data.modeles[m].emplace,x,z,l) end
for _,id in {"cantelame","croquevase"} do
 local p=serde.decode("json",fs.readFile(`docs/plans_villes/{id}/plan.json`))
 local orig= id=="cantelame" and {-1552.2,20408.8} or {17611.7,16740.4}
 local h0=relief.sample(orig[1],orig[2]); local best={}
 for dx=-40,40 do for dz=-40,40 do
  local x,z=math.round(orig[1])+dx,math.round(orig[2])+dz
  local h,e=relief.sample(x,z); if e or math.abs(h-h0)>3 then continue end
  local l=Logic.lacet(x,z,V[id].x,V[id].z); local mx,mz=Logic.monde(x,z,l,13,0)
  local hm,em=relief.sample(mx,mz); if em or math.abs(hm-h)>1.5 then continue end
  local ok=true
  for _,coins in {emp("coffre_de_ville",x,z,l), emp("comptoir_marche",mx,mz,l), rect(x+6,z,2,2,0)} do
   for _,lot in p.lots do local m=p.modeles_a_faire[lot.nom]
    if m and Logic.distance(coins,rect(lot.x,lot.z,m.largeur,m.profondeur,math.rad(lot.lacet)))<1.5 then ok=false end end
   for _,list in p.arbres do for _,t in list do if Logic.distance(coins,rect(t[1],t[2],0.1,0.1,0))<3 then ok=false end end end
  end
  if ok then table.insert(best,{d=math.sqrt((x-orig[1])^2+(z-orig[2])^2),x=x,z=z,h=h}) end
 end end
 table.sort(best,function(a,b) return a.d<b.d end)
 for i=1,3 do local b=best[i]; print(id,b.x,b.z,string.format("y=%.1f d=%.1f",b.h,b.d)) end
end
do
 local v=S.villes.anse_aux_mouettes; local c=v.coffre
 local l=Logic.lacet(c[1],c[3],V.anse_aux_mouettes.x,V.anse_aux_mouettes.z); local mx,mz=Logic.monde(c[1],c[3],l,13,0)
 local occ={emp("coffre_de_ville",c[1],c[3],l), emp("comptoir_marche",mx,mz,l)}
 local d0=json
 local maisons=serde.decode("json",fs.readFile("art/export/envoi/cote/anse_plan.json")).poses
 local best={}
 for dx=-30,30 do for dz=-30,30 do
  local x,z=v.poste[1]+dx,v.poste[3]+dz
  local h,e=relief.sample(x,z); if e or math.abs(h-v.poste[2])>1.5 then continue end
  local pl=Logic.lacet(x,z,V.anse_aux_mouettes.x,V.anse_aux_mouettes.z)
  local g=emp("guerite_garde",x,z,pl); local ok=true
  for _,o in occ do if Logic.distance(g,o)<6 then ok=false end end
  for _,m in maisons do if (m.x-x)^2+(m.z-z)^2<16^2 then ok=false end end
  if ok then table.insert(best,{d=math.sqrt(dx*dx+dz*dz),x=x,z=z,h=h}) end
 end end
 table.sort(best,function(a,b) return a.d<b.d end)
 print("centre",V.anse_aux_mouettes.x,V.anse_aux_mouettes.z,"comptoir",mx,mz)
 for i=1,8 do local b=best[i]; print("anse",b.x,b.z,string.format("y=%.1f d=%.1f",b.h,b.d)) end
end
