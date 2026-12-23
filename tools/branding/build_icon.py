"""Build the original knight emblem and Windows icon with Pillow."""
from pathlib import Path

from PIL import Image, ImageDraw

destination = Path(__file__).resolve().parents[2] / "assets" / "branding"
destination.mkdir(exist_ok=True)
size = 1024
icon = Image.new("RGBA", (size, size))
field = Image.new("RGBA", icon.size)
mask = Image.new("L", icon.size)
ImageDraw.Draw(mask).rounded_rectangle((20,20,1004,1004), radius=211, fill=255)
draw = ImageDraw.Draw(field)
for y in range(size):
    t = y / size
    draw.line((0,y,size,y), fill=(int(57-37*t), int(27-16*t), int(34-19*t)))
draw.rounded_rectangle((41,41,983,983), radius=199, outline="#b78f56", width=12)
draw.rounded_rectangle((70,70,954,954), radius=172, outline="#643f32", width=5)
draw.polygon([(512,112),(864,397),(512,900),(160,397)], fill="#321c24")
draw.line([(512,112),(864,397),(512,900),(160,397),(512,112)], fill="#684737", width=5)
icon.paste(field,(0,0),mask)
# A left-facing knight in profile, with the mane rising into a pointed ear.
knight = [
    (696, 828), (322, 828), (322, 751), (361, 705), (412, 688),
    (457, 630), (481, 572), (494, 515), (470, 481), (417, 483),
    (375, 522), (325, 528), (285, 488), (279, 448), (315, 410),
    (365, 380), (394, 334), (455, 290), (506, 274), (551, 190),
    (590, 157), (601, 261), (643, 291), (684, 341), (713, 406),
    (731, 484), (730, 556), (708, 630), (665, 693), (696, 738),
]
mask = Image.new("L", icon.size)
ImageDraw.Draw(mask).polygon(knight, fill=255)
metal = Image.new("RGBA",icon.size)
draw = ImageDraw.Draw(metal)
for y in range(size):
    t = y / size
    draw.line((0,y,size,y), fill=(int(255-42*t), int(226-66*t), int(160-67*t)))
icon.paste(metal,(0,0),mask)
draw = ImageDraw.Draw(icon)
draw.line(knight+[knight[0]],fill="#f8d79b",width=7,joint="curve")
# Cut the eye and plane of the neck into the gold silhouette.
draw.polygon([(423,371),(471,344),(504,353),(460,386)], fill="#48291d")
draw.polygon([(318,467),(350,449),(367,464),(334,481)], fill="#86542b")
draw.polygon([
    (593,280),(644,325),(685,407),(700,488),(695,548),(664,630),
    (620,687),(505,687),(549,626),(589,567),(617,502),(626,434),(614,367)
], fill="#a76a36")
draw.line([(597,289),(581,355),(597,421),(587,502),(552,565)],
          fill="#f4d093",width=8,joint="curve")
draw.line([(393,707),(651,707)],fill="#f3d79c",width=13)
draw.line([(330,755),(688,755)],fill="#8b562e",width=15)

icon.resize((512,512),Image.Resampling.LANCZOS).save(destination/"thronebound.png",optimize=True)
icon.save(destination/"thronebound.ico",sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
