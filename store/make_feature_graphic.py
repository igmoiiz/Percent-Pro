import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

logo_path, out_path = sys.argv[1], sys.argv[2]
W, H = 1024, 500
F = "C:/Windows/Fonts/"

# Background: vertical slate gradient matching the logo's backdrop.
top, bottom = (30, 40, 48), (10, 13, 18)
bg = Image.new("RGB", (W, H))
d = ImageDraw.Draw(bg)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))

# Soft indigo glows (app primary #6366F1).
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse((60, 40, 460, 460), fill=(99, 102, 241, 70))
g.ellipse((700, -160, 1180, 260), fill=(99, 102, 241, 40))
glow = glow.filter(ImageFilter.GaussianBlur(90))
bg = Image.alpha_composite(bg.convert("RGBA"), glow)

# Logo with a radial fade so its square backdrop melts into the background.
S = 440
logo = Image.open(logo_path).convert("RGB").resize((S, S), Image.LANCZOS)
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).ellipse((40, 40, S - 40, S - 40), fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(45))
bg.paste(logo, (40, (H - S) // 2), mask)

d = ImageDraw.Draw(bg)
title = ImageFont.truetype(F + "segoeuib.ttf", 76)
tag = ImageFont.truetype(F + "segoeuisl.ttf", 30)
chip = ImageFont.truetype(F + "segoeui.ttf", 21)

x = 500
d.text((x, 120), "Percent", font=title, fill=(241, 245, 249))
pw = d.textlength("Percent", font=title)
d.text((x + pw, 120), "Pro", font=title, fill=(129, 140, 248))
d.text((x + 2, 222), "Percentages made simple.", font=tag, fill=(203, 213, 225))

# Feature chips.
cy = 300
cx = x
rows = [["Discounts", "Tips & Split"], ["Profit & Loss", "Tax & Original Price"]]
for row in rows:
    cx = x
    for label in row:
        tw = d.textlength(label, font=chip)
        w, h = tw + 36, 44
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(layer).rounded_rectangle(
            (cx, cy, cx + w, cy + h), radius=22,
            fill=(99, 102, 241, 50), outline=(129, 140, 248, 200), width=2)
        bg = Image.alpha_composite(bg, layer)
        d = ImageDraw.Draw(bg)
        d.text((cx + 18, cy + h / 2), label, font=chip, fill=(226, 232, 240), anchor="lm")
        cx += w + 14
    cy += 58

bg.convert("RGB").save(out_path, "PNG", optimize=True)
print(Image.open(out_path).size)
