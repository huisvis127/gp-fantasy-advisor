"""Build Google Play listing artwork and compliant screenshot canvases.

Requires Pillow. Screenshots are copied pixel-for-pixel from the verified
design-previews captures and centered on the permitted 1:2 canvas with a clear
example-data caption in the surrounding margin.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "play" / "assets"
PREVIEWS = ROOT / "design-previews"
LIME = (182, 255, 0)
INK = (8, 10, 11)
WHITE = (240, 243, 245)
MUTED = (175, 183, 190)


def font(path: Path, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(path), size)


def make_icon() -> None:
    source = Image.open(ROOT / "assets" / "app_icon.png").convert("RGB")
    icon = source.resize((512, 512), Image.Resampling.LANCZOS)
    icon.save(OUT / "app-icon-512.png", format="PNG", optimize=True)


def make_feature_graphic() -> None:
    image = Image.new("RGB", (1024, 500), INK)
    draw = ImageDraw.Draw(image)
    # Restrained diagonal panels echo the app's own dark/lime identity.
    draw.polygon([(690, 0), (1024, 0), (1024, 500), (870, 500)], fill=(20, 24, 27))
    draw.rectangle((0, 0, 14, 500), fill=LIME)
    icon = Image.open(ROOT / "assets" / "app_icon.png").convert("RGB")
    icon.thumbnail((330, 330), Image.Resampling.LANCZOS)
    image.paste(icon, (66, (500 - icon.height) // 2))

    bold = font(ROOT / "assets" / "fonts" / "BarlowCondensed-ExtraBold.ttf", 78)
    regular = font(ROOT / "assets" / "fonts" / "Barlow-SemiBold.ttf", 25)
    small = font(ROOT / "assets" / "fonts" / "Barlow-Medium.ttf", 19)
    draw.text((440, 142), "POLEWISE", font=bold, fill=WHITE)
    draw.text((440, 222), "CAR", font=bold, fill=LIME)
    draw.rounded_rectangle((442, 324, 600, 331), radius=3, fill=LIME)
    draw.text((440, 356), "ESTADÍSTICAS · CAMPEONATO · PLANIFICACIÓN", font=regular, fill=WHITE)
    draw.text((440, 404), "Una herramienta independiente para tu estrategia", font=small, fill=MUTED)
    image.save(OUT / "feature-graphic-1024x500.png", format="PNG", optimize=True)


SCREENSHOTS = {
    "screenshot-home.png": "home-01-populated-light-360.png",
    "screenshot-championship-drivers.png": "championship-01-drivers-dark-360.png",
    "screenshot-championship-teams.png": "championship-03-constructors-light-360.png",
    "screenshot-calendar.png": "circuit-01-grand-prix-list-dark-360.png",
}


def make_screenshot(output_name: str, preview_name: str) -> None:
    source_path = PREVIEWS / preview_name
    if not source_path.is_file():
        raise FileNotFoundError(
            f"Missing verified preview {source_path}. Run the visual review gallery first."
        )
    source = Image.open(source_path).convert("RGB")
    width, height = source.size
    if width < 320 or height < 320:
        raise ValueError(f"Preview {preview_name} is below Play screenshot minimum size: {source.size}")

    # No resize or crop: the original app pixels remain intact. The portrait
    # canvas is exactly 1:2 and leaves only side rails for the example label.
    canvas_size = (height // 2, height)
    if canvas_size[0] < width:
        raise ValueError(f"Preview {preview_name} is wider than the 1:2 canvas")
    background = source.getpixel((0, 0))
    canvas = Image.new("RGB", canvas_size, background)
    x, y = (canvas_size[0] - width) // 2, 0
    canvas.paste(source, (x, y))
    draw = ImageDraw.Draw(canvas)
    label = font(ROOT / "assets" / "fonts" / "Barlow-SemiBold.ttf", 10)
    text_color = LIME if sum(background) < 360 else (43, 54, 61)
    rail = Image.new("RGBA", (280, 14), (0, 0, 0, 0))
    ImageDraw.Draw(rail).text((0, 0), "VISTA PREVIA · DATOS DE EJEMPLO", font=label, fill=text_color)
    rail = rail.rotate(90, expand=True)
    left_margin_x = max(0, (x - rail.width) // 2)
    canvas.paste(rail, (left_margin_x, (height - rail.height) // 2), rail)
    canvas.save(OUT / output_name, format="PNG", optimize=True)


def verify() -> None:
    expected = {
        "app-icon-512.png": (512, 512),
        "feature-graphic-1024x500.png": (1024, 500),
        **{
            name: (Image.open(PREVIEWS / preview).height // 2, Image.open(PREVIEWS / preview).height)
            for name, preview in SCREENSHOTS.items()
        },
    }
    for name, size in expected.items():
        path = OUT / name
        with Image.open(path) as image:
            if image.format != "PNG" or image.mode != "RGB" or image.size != size:
                raise ValueError(f"Invalid Play asset {name}: {image.format}, {image.mode}, {image.size}")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    make_icon()
    make_feature_graphic()
    for output_name, preview_name in SCREENSHOTS.items():
        make_screenshot(output_name, preview_name)
    verify()
    print(f"Generated and verified {2 + len(SCREENSHOTS)} assets in {OUT}")


if __name__ == "__main__":
    main()
