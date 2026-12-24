--!nocheck
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local Carte = require("../../src/shared/data/carte")
local r = CarteRelief.new(Carte)
-- carte des hauteurs autour du Colosse
local function map(x0,x1,dx,z0,z1,dz)
 io = {}
 for z=z0,z1,dz do local row={} for x=x0,x1,dx do local h,eau,_,p,_,ro,de=r.sample(x,z)
  table.insert(row, (eau and " ~~~" or string.format("%4d",h))..(p>0.9 and "!" or (ro<(de or 0) and "=" or (p>0.6 and "'" or " ")))) end print(string.format("%5d|",z)..table.concat(row)) end
end
print("COLOSSE x -400..200"); map(-400,200,30,7180,7660,30)
print("GARDE"); map(-3350,-1850,75,3000,3700,50)
print("BRECHE"); map(-3300,-2700,40,4850,5450,40)
