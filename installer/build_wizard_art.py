"""Generate ThroneBound Chess Inno Setup wizard artwork from official repo assets.

Uses only existing project assets:
- docs/media/cover/thronebound-chess-cover.jpg (background hall & board, cropped cleanly below title text)
- assets/branding/thronebound.png (cross-free gold knight emblem)
- assets/fonts/Cinzel.ttf (game display typeface)

Outputs multi-DPI PNGs into installer/assets/:
- wizard-side-{240x459,328x628,492x942}.png (164:314 aspect ratio for Welcome / Finished pages)
- wizard-small-{64,96,128,192}.png (square badge for inner page headers)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
COVER_PATH = ROOT / "docs" / "media" / "cover" / "thronebound-chess-cover.jpg"
ICON_PATH = ROOT / "assets" / "branding" / "thronebound.png"
FONT_PATH = ROOT / "assets" / "fonts" / "Cinzel.ttf"
OUT_DIR = ROOT / "installer" / "assets"

# Game palette (from scripts/ui/menu_style.gd)
CHARCOAL = (22, 19, 24)       # #161318
BURGUNDY = (68, 25, 30)       # deep burgundy tint
ANTIQUE_GOLD = (191, 153, 91) # #bf995b
GOLD_SOFT = (191, 153, 91, 175)
IVORY = (246, 231, 202)       # #f6e7ca
IVORY_MUTED = (228, 214, 191) # #e4d6bf

SIDE_SIZES = [(240, 459), (328, 628), (492, 942)]
SMALL_SIZES = [64, 96, 128, 192]


def draw_tracked_text(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont,
                      center_x: float, y: float, fill: tuple, tracking: float) -> float:
    """Draw centered text with letter spacing and return total height."""
    widths = []
    for ch in text:
        bbox = draw.textbbox((0, 0), ch, font=font)
        widths.append(bbox[2] - bbox[0])
    total_w = sum(widths) + tracking * max(0, len(text) - 1)
    x = center_x - total_w / 2.0
    max_h = 0
    for ch, w in zip(text, widths):
        bbox = draw.textbbox((0, 0), ch, font=font)
        max_h = max(max_h, bbox[3] - bbox[1])
        draw.text((x, y), ch, font=font, fill=fill)
        x += w + tracking
    return max_h


def build_side_master() -> Image.Image:
    """Compose a high-resolution 164:314 side panel master (656x1256)."""
    w, h = 656, 1256
    canvas = Image.new("RGBA", (w, h), (*CHARCOAL, 255))

    cover = Image.open(COVER_PATH).convert("RGB")
    cw, ch = cover.size  # 3840x2160

    # 1. Background hall crop (strictly below the 'CHESS' text in the cover: y >= ~40%)
    #    Centered horizontally on the Gothic arch, torches, burgundy banners, knight & pieces.
    #    Wait: cover text ends around y=38% (820px), bottom credit starts around y=88% (1900px).
    crop_top = int(ch * 0.40)
    crop_bottom = int(ch * 0.87)
    crop_h = crop_bottom - crop_top
    # Place art across the lower 62% of the panel, fading smoothly into charcoal/burgundy above.
    art_h = int(h * 0.64)
    art_w = int(art_h * (cw * 0.44 / crop_h))
    center_x = int(cw * 0.468)
    half_src_w = int((w / art_h) * crop_h * 0.49)
    crop_left = max(0, center_x - half_src_w)
    crop_right = min(cw, crop_left + 2 * half_src_w)
    art = cover.crop((crop_left, crop_top, crop_right, crop_bottom))
    art = art.resize((w, art_h), Image.Resampling.LANCZOS)
    art = ImageEnhance.Brightness(art).enhance(0.90)
    art = ImageEnhance.Contrast(art).enhance(1.06)
    art = ImageEnhance.Color(art).enhance(1.08)

    # Subtle burgundy/charcoal top gradient mask so art dissolves cleanly into the header area
    mask = Image.new("L", (w, art_h), 255)
    mdraw = ImageDraw.Draw(mask)
    fade_top = int(art_h * 0.34)
    for y in range(fade_top):
        t = y / max(1, fade_top - 1)
        alpha = int(255 * (t * t * (3 - 2 * t)))  # smoothstep
        mdraw.line((0, y, w, y), fill=alpha)
    canvas.paste(art, (0, h - art_h), mask)

    # Rich charcoal -> burgundy subtle atmosphere at top half
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    odraw = ImageDraw.Draw(overlay)
    for y in range(h):
        t = y / (h - 1)
        # Subtle warm burgundy bloom behind the emblem area (~28% height)
        bloom = max(0.0, 1.0 - abs(t - 0.25) / 0.24)
        bloom_a = int(68 * bloom * bloom)
        if bloom_a > 0:
            odraw.line((0, y, w, y), fill=(*BURGUNDY, bloom_a))
    # Subtle bottom edge darkening so panel grounds cleanly
    bot_fade = int(h * 0.14)
    for i in range(bot_fade):
        t = i / max(1, bot_fade - 1)
        a = int(175 * (t * t))
        odraw.line((0, h - bot_fade + i, w, h - bot_fade + i), fill=(*CHARCOAL, a))
    # Very light right-edge vignette so it meets the wizard body cleanly
    for i in range(28):
        t = i / 27.0
        a = int(95 * (t * t))
        odraw.line((w - 28 + i, 0, w - 28 + i, h), fill=(*CHARCOAL, a))

    canvas = Image.alpha_composite(canvas, overlay)

    # 2. Restrained antique gold inner separator on right edge & subtle top/bottom accents
    draw = ImageDraw.Draw(canvas)
    draw.line((w - 2, 0, w - 2, h), fill=(*ANTIQUE_GOLD, 165), width=2)
    draw.line((w - 1, 0, w - 1, h), fill=(*CHARCOAL, 220), width=1)

    # 3. Emblem (gold knight badge)
    emblem_size = 188
    emblem = Image.open(ICON_PATH).convert("RGBA").resize(
        (emblem_size, emblem_size), Image.Resampling.LANCZOS
    )
    # Soft drop shadow under emblem
    shadow = Image.new("RGBA", (emblem_size + 40, emblem_size + 40), (0, 0, 0, 0))
    s_alpha = emblem.split()[3].point(lambda a: int(a * 0.65))
    shadow.paste((0, 0, 0, 255), (20, 24), s_alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(10))
    ex = (w - emblem_size) // 2
    ey = 104
    canvas.alpha_composite(shadow, (ex - 20, ey - 20))
    canvas.alpha_composite(emblem, (ex, ey))

    # 4. Crisp minimal Cinzel title block
    draw = ImageDraw.Draw(canvas)
    title_font = ImageFont.truetype(str(FONT_PATH), 56)
    sub_font = ImageFont.truetype(str(FONT_PATH), 34)
    studio_font = ImageFont.truetype(str(FONT_PATH), 21)

    # Subtle text shadow helper
    def title_line(text: str, font, y: float, fill, tracking: float) -> None:
        draw_tracked_text(draw, text, font, w / 2.0, y + 2, (0, 0, 0, 170), tracking)
        draw_tracked_text(draw, text, font, w / 2.0, y, fill, tracking)

    title_line("THRONEBOUND", title_font, 332, (*IVORY, 255), 5.0)
    title_line("CHESS", sub_font, 404, (*IVORY_MUTED, 255), 11.0)

    # Minimal gold divider rule with tiny center diamond
    rule_y = 468
    draw.line((138, rule_y, w // 2 - 14, rule_y), fill=GOLD_SOFT, width=2)
    draw.line((w // 2 + 14, rule_y, w - 138, rule_y), fill=GOLD_SOFT, width=2)
    draw.polygon(
        [(w // 2, rule_y - 5), (w // 2 + 5, rule_y), (w // 2, rule_y + 5), (w // 2 - 5, rule_y)],
        fill=(*ANTIQUE_GOLD, 220),
    )

    title_line("SKYVAULT STUDIOS", studio_font, 492, (*ANTIQUE_GOLD, 245), 3.6)

    return canvas.convert("RGB")


def build_small_images() -> None:
    icon = Image.open(ICON_PATH).convert("RGBA")
    for sz in SMALL_SIZES:
        # Preserve alpha around the rounded badge so it sits cleanly on any header surface.
        bg = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
        pad = max(2, round(sz * 0.04))
        inner = sz - pad * 2
        resized = icon.resize((inner, inner), Image.Resampling.LANCZOS)
        bg.alpha_composite(resized, (pad, pad))
        out = OUT_DIR / f"wizard-small-{sz}.png"
        bg.save(out, format="PNG", optimize=True)
        print(f"Wrote {out.relative_to(ROOT)} ({sz}x{sz})")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    master = build_side_master()
    for w, h in SIDE_SIZES:
        resized = master.resize((w, h), Image.Resampling.LANCZOS)
        out = OUT_DIR / f"wizard-side-{w}x{h}.png"
        resized.save(out, format="PNG", optimize=True)
        print(f"Wrote {out.relative_to(ROOT)} ({w}x{h})")
    # Also save a 240x459 preview check? SIDE_SIZES already includes it.
    build_small_images()


if __name__ == "__main__":
    main()
