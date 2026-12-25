"""Builds the Google Play listing graphics for Expenzo.

Inputs are raw app screenshots (1080x2160, rendered from the real screens)
in docs/play-store/raw/. Outputs, all within Play's size rules:

- docs/play-store/screenshots/NN-name.png  1080x1920 phone screenshots,
  each a captioned frame around one raw screenshot
- docs/play-store/feature-graphic.png      1024x500 feature graphic
- docs/play-store/icon-512.png             512x512 hi-res app icon

Run from the repo root:  python3 tool/make_store_graphics.py
Needs Pillow (pip install pillow).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "docs/play-store/raw"
OUT = ROOT / "docs/play-store"
FONTS = ROOT / "assets/fonts"
LOGO = ROOT / "assets/images/app_logo.png"

BLUE = (15, 102, 239)  # R.colors.primaryColor
DEEP = (9, 64, 160)
WHITE = (255, 255, 255)
SOFT = (220, 232, 255)

# (raw screenshot, output name, headline, subline), in store order.
SCREENS = [
    ("tab0_overview", "01-overview", "See where your money goes",
     "Budget, spending and what's left, at a glance"),
    ("add_expense", "02-add-expense", "Log an expense in seconds",
     "Amount, category, done"),
    ("budget_details", "03-budgets", "Stay on budget",
     "Set limits per category and watch them fill"),
    ("tab2_analytics", "04-analytics", "Spot your spending trends",
     "Six months of spending against your budget"),
    ("reminders", "05-reminders", "Never miss a bill",
     "Reminders before every due date"),
    ("tab1_dashboard", "06-dashboard", "Your month, one screen",
     "Recent spending and progress in one place"),
]


def font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / f"Inter_18pt-{weight}.ttf"), size)


def gradient(size, top, bottom) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size, top)
    draw = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        draw.line([(0, y), (w, y)], fill=tuple(
            round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return img


def rounded(img: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def paste_with_shadow(canvas, img, xy, radius):
    """Pastes [img] with rounded corners and a soft drop shadow."""
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    x, y = xy
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x, y + 18, x + img.size[0], y + img.size[1] + 18], radius,
        fill=(0, 0, 0, 90))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(28)))
    canvas.alpha_composite(rounded(img, radius), (x, y))


def centered(draw, text, y, fnt, fill, width):
    w = draw.textlength(text, font=fnt)
    draw.text(((width - w) / 2, y), text, font=fnt, fill=fill)


def screenshot(raw_name, out_name, headline, subline):
    W, H = 1080, 1920
    canvas = gradient((W, H), BLUE, DEEP).convert("RGBA")
    draw = ImageDraw.Draw(canvas)
    centered(draw, headline, 110, font("Bold", 64), WHITE, W)
    centered(draw, subline, 200, font("Medium", 34), SOFT, W)

    shot = Image.open(RAW / f"{raw_name}.png").convert("RGB")
    # Scale the phone screen to sit under the caption and bleed off the
    # bottom edge, the way store frames usually do.
    target_w = 860
    shot = shot.resize((target_w, round(shot.height * target_w / shot.width)),
                       Image.LANCZOS)
    paste_with_shadow(canvas, shot, ((W - target_w) // 2, 300), 48)
    canvas.convert("RGB").save(OUT / "screenshots" / f"{out_name}.png",
                               optimize=True)


def feature_graphic():
    W, H = 1024, 500
    canvas = gradient((W, H), BLUE, DEEP).convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    logo = Image.open(LOGO).convert("RGBA")
    badge = Image.new("RGBA", (120, 120), (0, 0, 0, 0))
    ImageDraw.Draw(badge).rounded_rectangle([0, 0, 119, 119], 30, fill=WHITE)
    logo.thumbnail((92, 92), Image.LANCZOS)
    badge.alpha_composite(logo, ((120 - logo.width) // 2,
                                 (120 - logo.height) // 2))
    canvas.alpha_composite(badge, (64, 96))

    draw.text((64, 246), "Expenzo", font=font("Bold", 72), fill=WHITE)
    draw.text((66, 338), "Track every expense.", font=font("Medium", 34),
              fill=SOFT)
    draw.text((66, 384), "Stay on budget.", font=font("Medium", 34),
              fill=SOFT)

    # A tilted-free phone crop on the right, cut off by the bottom edge.
    shot = Image.open(RAW / "tab0_overview.png").convert("RGB")
    shot = shot.resize((330, round(shot.height * 330 / shot.width)),
                       Image.LANCZOS)
    phone = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    paste_with_shadow(phone, shot, (W - 330 - 70, 60), 36)
    canvas.alpha_composite(phone)
    canvas.convert("RGB").save(OUT / "feature-graphic.png", optimize=True)


def icon():
    size = 512
    canvas = Image.new("RGBA", (size, size), WHITE + (255,))
    logo = Image.open(LOGO).convert("RGBA")
    logo.thumbnail((380, 380), Image.LANCZOS)
    canvas.alpha_composite(logo, ((size - logo.width) // 2,
                                  (size - logo.height) // 2))
    # Play wants a 32-bit PNG without transparency at the edges; a white
    # square is the safe choice and Play applies the rounded mask itself.
    canvas.convert("RGB").save(OUT / "icon-512.png", optimize=True)


if __name__ == "__main__":
    (OUT / "screenshots").mkdir(parents=True, exist_ok=True)
    for args in SCREENS:
        screenshot(*args)
    feature_graphic()
    icon()
    print("done")
