"""Package the Polewise car artwork for Android and Play.

The master is an ImageGen edit of the supplied Polewise Moto M v2 reference.
Raster variants only resize the master; Android adaptive/themed variants use
the same angular C outline in native vectors, inside Android's safe circle.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MASTER = ROOT / "assets/branding/polewise-car-icon-source.png"
RES = ROOT / "android/app/src/main/res"

# C outline traced from the observed master, in a 1024-square coordinate grid.
# Center it and scale it to fit the adaptive icon's 66/108 diameter safe area.
C_OUTLINE = [
    (239, 244), (786, 244), (898, 358), (898, 416),
    (749, 416), (698, 369), (325, 369), (279, 416),
    (279, 551), (325, 592), (698, 592), (749, 544),
    (898, 544), (898, 612), (790, 713), (233, 713),
    (126, 612), (126, 355),
]


def vector_path() -> str:
    points = [(512 + (x - 512) * 0.68, 512 + (y + 33 - 512) * 0.68) for x, y in C_OUTLINE]
    safe_radius = 1024 * 33 / 108
    if any((x - 512) ** 2 + (y - 512) ** 2 > safe_radius ** 2 for x, y in points):
        raise ValueError("Adaptive C extends beyond Android's safe area")
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in points) + " Z"


def write_vectors() -> None:
    path = vector_path()
    prefix = '''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="1024" android:viewportHeight="1024">
'''
    foreground = prefix + f'''    <path android:pathData="{path}">
        <aapt:attr name="android:fillColor">
            <gradient android:type="linear" android:startX="250" android:startY="350"
                android:endX="780" android:endY="680">
                <item android:offset="0" android:color="#DDFF15" />
                <item android:offset="0.55" android:color="#ADFC00" />
                <item android:offset="1" android:color="#12E4B4" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
'''
    monochrome = prefix + f'    <path android:fillColor="#FFFFFFFF" android:pathData="{path}" />\n</vector>\n'
    (RES / "drawable/ic_launcher_foreground_vector.xml").write_text(foreground, encoding="utf-8")
    (RES / "drawable/ic_launcher_monochrome.xml").write_text(monochrome, encoding="utf-8")


def main() -> None:
    master = Image.open(MASTER).convert("RGB")
    if master.width != master.height:
        raise ValueError("The icon master must be square")
    master.resize((1024, 1024), Image.Resampling.LANCZOS).save(ROOT / "assets/app_icon.png", optimize=True)
    for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        directory = RES / f"mipmap-{density}"
        master.resize((size, size), Image.Resampling.LANCZOS).save(directory / "ic_launcher.png", optimize=True)
        # Retain the existing splash dimensions, so startup layout is unchanged.
        splash_size = size * 4
        master.resize((splash_size, splash_size), Image.Resampling.LANCZOS).save(directory / "launch_image.png", optimize=True)
    master.convert("RGBA").save(RES / "drawable-nodpi/ic_launcher_foreground.png", optimize=True)
    write_vectors()
    print("C icon packaged: 1024 master, five launcher sizes, five splash sizes, adaptive and monochrome vectors.")


if __name__ == "__main__":
    main()
