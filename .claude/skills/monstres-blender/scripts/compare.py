# Planche de comparaison : référence | rendu capture | fondu 50 % | contour du rendu sur la référence
# + zooms x3 par zone (ref à gauche, rendu à droite) + boîte englobante du rendu.
import sys, json
from PIL import Image, ImageFilter
ref_p, out_dir = sys.argv[1], sys.argv[2]
zones = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
ref = Image.open(ref_p).convert("RGB")
cap = Image.open(out_dir + "/capture.png").convert("RGB").resize(ref.size)
a = Image.open(out_dir + "/capture_alpha.png").split()[-1].resize(ref.size)
m = a.point(lambda v: 255 if v > 235 else 0)
print("bbox rendu (x0,y0,x1,y1):", m.getbbox())
edge = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(3))
ov = Image.blend(ref, cap, .5)
ov2 = ref.copy(); ov2.paste(Image.new("RGB", ref.size, (255, 0, 0)), (0, 0), edge)
W = Image.new("RGB", (ref.width * 4, ref.height), "white")
for i, im in enumerate((ref, cap, ov, ov2)): W.paste(im, (i * ref.width, 0))
W.save(out_dir + "/_compare.png")
for name, box in zones.items():
    r = ref.crop(box); c = cap.crop(box); k = 3
    Z = Image.new("RGB", (r.width * k * 2 + 10, r.height * k), "white")
    Z.paste(r.resize((r.width * k, r.height * k)), (0, 0)); Z.paste(c.resize((c.width * k, c.height * k)), (r.width * k + 10, 0))
    Z.save(out_dir + "/_zoom_%s.png" % name)
