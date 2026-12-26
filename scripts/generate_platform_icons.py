#!/usr/bin/env python3
"""Generate the original StrasseBrowser launcher icon for every platform."""

from __future__ import annotations

import json
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
RESAMPLE = Image.Resampling.LANCZOS

ANDROID_DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}


def _gradient(size: int, horizontal: bool, start: str, end: str) -> Image.Image:
    mask = Image.new("L", (size, size))
    draw = ImageDraw.Draw(mask)
    for position in range(size):
        value = round(255 * position / max(1, size - 1))
        if horizontal:
            draw.line((position, 0, position, size), fill=value)
        else:
            draw.line((0, position, size, position), fill=value)
    return ImageOps.colorize(mask, black=start, white=end)


def _bezier(
    start: tuple[float, float],
    control_a: tuple[float, float],
    control_b: tuple[float, float],
    end: tuple[float, float],
    steps: int = 100,
) -> list[tuple[int, int]]:
    points = []
    for index in range(steps + 1):
        t = index / steps
        inverse = 1 - t
        x = (
            inverse ** 3 * start[0]
            + 3 * inverse ** 2 * t * control_a[0]
            + 3 * inverse * t ** 2 * control_b[0]
            + t ** 3 * end[0]
        )
        y = (
            inverse ** 3 * start[1]
            + 3 * inverse ** 2 * t * control_a[1]
            + 3 * inverse * t ** 2 * control_b[1]
            + t ** 3 * end[1]
        )
        points.append((round(x), round(y)))
    return points


def draw_strasse_icon(size: int = 1024) -> Image.Image:
    vertical = _gradient(size, False, "#205FAD", "#26A88D")
    horizontal = _gradient(size, True, "#219A88", "#367BC7")
    background = Image.blend(vertical, horizontal, 0.42).convert("RGBA")

    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.ellipse(
        (-size * 0.22, -size * 0.22, size * 0.72, size * 0.58),
        fill=(255, 255, 255, 38),
    )
    glow_draw.ellipse(
        (size * 0.42, size * 0.48, size * 1.22, size * 1.25),
        fill=(5, 28, 54, 42),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.12))
    background = Image.alpha_composite(background, glow)

    scale = size
    first = _bezier(
        (0.30 * scale, 0.20 * scale),
        (0.76 * scale, 0.10 * scale),
        (0.88 * scale, 0.39 * scale),
        (0.58 * scale, 0.50 * scale),
    )
    second = _bezier(
        (0.58 * scale, 0.50 * scale),
        (0.26 * scale, 0.61 * scale),
        (0.19 * scale, 0.86 * scale),
        (0.70 * scale, 0.79 * scale),
    )
    road = first + second[1:]
    road_width = round(size * 0.205)

    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_draw.line(
        road,
        fill=(5, 35, 67, 112),
        width=round(road_width * 1.12),
        joint="curve",
    )
    cap_radius = round(road_width * 0.56)
    for x, y in (road[0], road[-1]):
        shadow_draw.ellipse(
            (x - cap_radius, y - cap_radius, x + cap_radius, y + cap_radius),
            fill=(5, 35, 67, 112),
        )
    shadow = shadow.filter(ImageFilter.GaussianBlur(size * 0.022))
    background = Image.alpha_composite(background, shadow)

    road_layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    road_draw = ImageDraw.Draw(road_layer)
    road_draw.line(
        road,
        fill=(248, 251, 255, 255),
        width=road_width,
        joint="curve",
    )
    for x, y in (road[0], road[-1]):
        radius = road_width // 2
        road_draw.ellipse(
            (x - radius, y - radius, x + radius, y + radius),
            fill=(248, 251, 255, 255),
        )

    dash_width = max(8, round(size * 0.014))
    for start in range(0, len(road) - 1, 18):
        segment = road[start : min(start + 9, len(road))]
        if len(segment) > 1:
            road_draw.line(
                segment,
                fill=(43, 116, 153, 205),
                width=dash_width,
                joint="curve",
            )
    background = Image.alpha_composite(background, road_layer)

    highlight = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    highlight_draw = ImageDraw.Draw(highlight)
    highlight_draw.rounded_rectangle(
        (size * 0.035, size * 0.035, size * 0.965, size * 0.965),
        radius=round(size * 0.22),
        outline=(255, 255, 255, 30),
        width=max(2, round(size * 0.004)),
    )
    background = Image.alpha_composite(background, highlight)
    return background.convert("RGB")


def square_icon(source: Image.Image, size: int) -> Image.Image:
    return ImageOps.fit(source, (size, size), method=RESAMPLE, centering=(0.5, 0.5))


def write_android_icon(source: Image.Image) -> bool:
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    if not res.exists():
        return False

    written = 0
    for density, icon_size in ANDROID_DENSITIES.items():
        folder = res / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        for filename in ("ic_launcher.png", "ic_launcher_round.png", "ic_launcher_foreground.png"):
            square_icon(source, icon_size).save(folder / filename, format="PNG", optimize=True)
            written += 1

    adaptive_dir = res / "mipmap-anydpi-v26"
    adaptive_xml = list(adaptive_dir.glob("*.xml")) if adaptive_dir.exists() else []
    adaptive_text = "\n".join(path.read_text(encoding="utf-8") for path in adaptive_xml)
    if "ic_launcher_foreground" in adaptive_text:
        nodpi = res / "drawable-nodpi"
        nodpi.mkdir(parents=True, exist_ok=True)
        square_icon(source, 432).save(
            nodpi / "ic_launcher_foreground.png",
            format="PNG",
            optimize=True,
        )
        written += 1

    print(f"Android launcher resources generated: {written}")
    return written > 0


def write_android_splash(source: Image.Image) -> bool:
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    if not res.exists():
        return False

    drawable = res / "drawable-nodpi"
    drawable.mkdir(parents=True, exist_ok=True)
    square_icon(source, 432).save(
        drawable / "pyramid_splash_logo.png",
        format="PNG",
        optimize=True,
    )
    print("Android launch logo generated from the StrasseBrowser icon")
    return True


def write_ios_icons(source: Image.Image) -> bool:
    app_icon = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    contents_path = app_icon / "Contents.json"
    if not contents_path.exists():
        return False

    data = json.loads(contents_path.read_text(encoding="utf-8"))
    written = 0
    for entry in data.get("images", []):
        filename = entry.get("filename")
        logical_size = entry.get("size")
        scale = entry.get("scale", "1x")
        if not filename or not logical_size:
            continue

        size_match = re.fullmatch(r"([0-9]+(?:\.[0-9]+)?)x([0-9]+(?:\.[0-9]+)?)", logical_size)
        scale_match = re.fullmatch(r"([0-9]+(?:\.[0-9]+)?)x", scale)
        if not size_match or not scale_match:
            continue

        factor = float(scale_match.group(1))
        width = max(1, round(float(size_match.group(1)) * factor))
        height = max(1, round(float(size_match.group(2)) * factor))
        output = source.resize((width, height), RESAMPLE)
        destination = app_icon / filename
        destination.parent.mkdir(parents=True, exist_ok=True)
        output.save(destination, format="PNG", optimize=True)
        written += 1

    if written == 0:
        raise RuntimeError(f"No valid iOS icon entries found in {contents_path}")
    print(f"iOS AppIcon images generated: {written}")
    return True


def write_windows_icon(source: Image.Image) -> bool:
    icon_path = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    if not icon_path.parent.exists():
        return False

    icon_path.parent.mkdir(parents=True, exist_ok=True)
    square_icon(source, 256).save(
        icon_path,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print(f"Windows application icon generated: {icon_path}")
    return True


def main() -> None:
    source = draw_strasse_icon()
    results = [
        write_android_icon(source),
        write_android_splash(source),
        write_ios_icons(source),
        write_windows_icon(source),
    ]
    if not any(results):
        raise RuntimeError("No generated Flutter platform folders were found; run flutter create first.")

    print(f"Original StrasseBrowser icon generated ({source.width}x{source.height})")


if __name__ == "__main__":
    main()
