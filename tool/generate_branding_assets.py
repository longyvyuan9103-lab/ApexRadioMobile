"""Derive Apex Radio Android and Flutter branding from the approved concept image.

The source image is never modified. Coordinates are relative to the 1254 x 1254
concept so regeneration remains deterministic.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "reference" / "design" / "apex-radio-icon-concept.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
ASSETS = ROOT / "assets" / "branding"
PREVIEW = ROOT / "docs" / "verification" / "branding" / "branding-preview.png"
BG = (2, 13, 20)


def feather(image: Image.Image, edge: int) -> Image.Image:
    """Fade only crop boundaries into the common dark background."""
    rgba = image.convert("RGBA")
    mask = Image.new("L", rgba.size, 255)
    pixels = mask.load()
    width, height = rgba.size
    for y in range(height):
        for x in range(width):
            distance = min(x, y, width - 1 - x, height - 1 - y)
            if distance < edge:
                value = max(0.0, min(1.0, distance / edge))
                pixels[x, y] = round(255 * value * value * (3 - 2 * value))
    rgba.putalpha(mask)
    return rgba


def fitted(image: Image.Image, width: int) -> Image.Image:
    height = round(image.height * width / image.width)
    return image.resize((width, height), Image.Resampling.LANCZOS)


def centered_paste(canvas: Image.Image, image: Image.Image, y: int) -> None:
    canvas.alpha_composite(image, ((canvas.width - image.width) // 2, y))


def write(path: Path, image: Image.Image) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


def main() -> None:
    source = Image.open(SOURCE).convert("RGB")
    if source.size != (1254, 1254):
        raise RuntimeError(f"Unexpected concept dimensions: {source.size}")

    flag = feather(source.crop((120, 270, 615, 530)), 24)
    wordmark = feather(source.crop((790, 440, 1140, 535)), 10)

    splash = Image.new("RGBA", (900, 650), (*BG, 255))
    splash_flag = fitted(flag, 760)
    splash_wordmark = fitted(wordmark, 610)
    total_height = splash_flag.height + 18 + splash_wordmark.height
    top = (splash.height - total_height) // 2
    centered_paste(splash, splash_flag, top)
    centered_paste(splash, splash_wordmark, top + splash_flag.height + 18)

    ASSETS.mkdir(parents=True, exist_ok=True)
    write(ASSETS / "apex_splash.png", splash)
    write(RES / "drawable-xxhdpi" / "apex_splash.png", splash)

    splash_mark = Image.new("RGBA", (720, 360), (*BG, 255))
    centered_paste(splash_mark, fitted(flag, 690), (360 - fitted(flag, 690).height) // 2)
    write(RES / "drawable-xxhdpi" / "apex_splash_mark.png", splash_mark)

    legacy = Image.new("RGBA", (1024, 1024), (*BG, 255))
    centered_paste(legacy, fitted(flag, 810), (1024 - fitted(flag, 810).height) // 2)
    mask = Image.new("L", legacy.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 1023, 1023), radius=225, fill=255)
    legacy.putalpha(mask)
    border = ImageDraw.Draw(legacy)
    border.rounded_rectangle((8, 8, 1015, 1015), radius=218, outline=(57, 74, 86, 220), width=4)

    for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        icon = legacy.resize((size, size), Image.Resampling.LANCZOS)
        write(RES / f"mipmap-{density}" / "ic_launcher.png", icon)
        write(RES / f"mipmap-{density}" / "ic_launcher_round.png", icon)

    adaptive = Image.new("RGBA", (1024, 1024), (*BG, 255))
    adaptive_flag = fitted(flag, 640)
    centered_paste(adaptive, adaptive_flag, (1024 - adaptive_flag.height) // 2)
    for density, size in {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}.items():
        write(RES / f"mipmap-{density}" / "ic_launcher_foreground.png", adaptive.resize((size, size), Image.Resampling.LANCZOS))

    preview = Image.new("RGBA", (1400, 900), (*BG, 255))
    preview.alpha_composite(legacy.resize((500, 500), Image.Resampling.LANCZOS), (45, 60))
    preview.alpha_composite(splash, (590, 30))
    for index, size in enumerate((128, 72, 48)):
        icon = legacy.resize((size, size), Image.Resampling.LANCZOS)
        preview.alpha_composite(icon, (75 + index * 175, 650))
    preview.alpha_composite(adaptive.resize((320, 320), Image.Resampling.LANCZOS), (690, 570))
    write(PREVIEW, preview)

    for path in (
        ASSETS / "apex_splash.png",
        RES / "drawable-xxhdpi" / "apex_splash_mark.png",
        RES / "mipmap-mdpi" / "ic_launcher.png",
        RES / "mipmap-xxxhdpi" / "ic_launcher_foreground.png",
        PREVIEW,
    ):
        print(f"{path.relative_to(ROOT)} {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
