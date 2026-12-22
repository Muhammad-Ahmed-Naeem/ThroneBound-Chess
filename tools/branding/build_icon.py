"""Build the original king emblem and Windows icon with Pillow."""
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
king = [
    (476,170),(548,170),(548,233),(613,233),(613,305),(548,305),
    (548,356),(601,356),(650,323),(694,354),(635,466),(598,502),
    (585,561),(599,626),(632,685),(677,705),(711,757),(711,838),
    (313,838),(313,757),(347,705),(392,685),(425,626),(439,561),
    (426,502),(389,466),(330,354),(374,323),(423,356),(476,356),
    (476,305),(411,305),(411,233),(476,233),
]
mask = Image.new("L", icon.size)
ImageDraw.Draw(mask).polygon(king, fill=255)
metal = Image.new("RGBA",icon.size)
draw = ImageDraw.Draw(metal)
for y in range(size):
    t = y / size
    draw.line((0,y,size,y), fill=(int(255-42*t), int(226-66*t), int(160-67*t)))
icon.paste(metal,(0,0),mask)
draw = ImageDraw.Draw(icon)
draw.line(king+[king[0]],fill="#f8d79b",width=7,joint="curve")
for y,left,right in [(502,426,598),(687,394,630),(760,322,702)]:
    draw.line((left,y,right,y),fill="#9a6734",width=14)

icon.resize((512,512),Image.Resampling.LANCZOS).save(destination/"thronebound.png",optimize=True)
icon.save(destination/"thronebound.ico",sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
