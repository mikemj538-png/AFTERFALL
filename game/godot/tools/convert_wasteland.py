"""Convert a locally licensed TIFF pack offline; never uploads source files."""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile
from urllib.parse import unquote_plus

import numpy as np
from PIL import Image
import tifffile

SOURCE = "https://www.cgtrader.com/free-3d-models/exterior/cityscape/large-scale-wasteland-terrain"
GRID = 513


def find_file(folder, names):
    # CGTrader can save URL-encoded names such as Hieght+Map.tif.
    # Normalize names for matching only; do not rename source files.
    def normalized(name):
        return " ".join(unquote_plus(name).casefold().split())

    accepted = {normalized(name) for name in names}
    choices = sorted(f for f in folder.rglob("*") if f.is_file() and normalized(f.name) in accepted)
    if len(choices) != 1:
        raise ValueError(f"Expected exactly one of {sorted(names)} in {folder}, found {choices}")
    return choices[0]


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def read_tiff(path, temp):
    # Use disk-backed arrays to avoid allocating an entire 768 MB TIFF in RAM.
    with tifffile.TiffFile(path) as tif:
        if len(tif.series) != 1:
            raise ValueError(f"{path.name}: expected a single image")
        series = tif.series[0]
        print(f"{path.name}: {series.shape}, {series.dtype}, axes={series.axes}", flush=True)
        arr = series.asarray(out=str(temp))
        axes = series.axes
    if axes == "SYX":
        arr = np.moveaxis(arr, 0, -1)
    elif axes not in ("YX", "YXS", "YXC"):
        raise ValueError(f"Unsupported TIFF layout: {axes}")
    return arr


def resize_plane(plane, size):
    # Pillow's F mode preserves floating point elevation during resizing.
    im = Image.fromarray(np.asarray(plane, dtype=np.float32))
    return np.asarray(im.resize((size, size), Image.Resampling.BILINEAR), dtype=np.float32)


def convert(source, output, color_size, elevation):
    height = find_file(source, {"hieght map.tif", "height map.tif", "height map.tiff", "hieght map.tiff"})
    color = find_file(source, {"base color.tif", "base color.tiff"})
    if output.exists():
        raise FileExistsError(f"{output} already exists. Move that folder to a backup before reinstalling.")
    output.parent.mkdir(parents=True, exist_ok=True)
    # Stage on the same drive; failure leaves the installed project untouched.
    with tempfile.TemporaryDirectory(prefix="afterfall-terrain-", dir=output.parent) as scratch:
        work = Path(scratch)
        stage = work / "converted"
        stage.mkdir()
        data = read_tiff(height, work / "height.tmp")
        if data.ndim == 3 and data.shape[2] == 1:
            data = data[:, :, 0]
        if data.ndim != 2 or data.shape[0] != data.shape[1]:
            raise ValueError("Expected square, single-channel height map; no guessing at RGB elevation.")
        if not np.isfinite(data).all():
            raise ValueError("Height map contains non-finite values.")
        hmin, hmax = float(data.min()), float(data.max())
        if hmax <= hmin:
            raise ValueError("Height map has no elevation variation.")
        terrain = resize_plane(data, GRID)
        normalized = np.clip((terrain - hmin) / (hmax - hmin), 0, 1)
        np.rint(normalized * 65535).astype("<u2").tofile(stage / "height.u16")
        # PNG is provided for other editors; Godot reads the identical U16 data.
        Image.fromarray(np.rint(normalized * 65535).astype(np.uint16)).save(stage / "height.png")
        height_shape = list(data.shape)
        del data
        (work / "height.tmp").unlink(missing_ok=True)
        rgb = read_tiff(color, work / "color.tmp")
        if rgb.ndim != 3 or rgb.shape[2] not in (3, 4) or rgb.shape[0] != rgb.shape[1]:
            raise ValueError("Expected square RGB/RGBA base-color TIFF.")
        if list(rgb.shape[:2]) != height_shape:
            raise ValueError("Height and color dimensions differ; check source maps before aligning.")
        channels = []
        for channel in range(3):
            plane = rgb[:, :, channel]
            if not np.isfinite(plane).all():
                raise ValueError("Invalid base color values.")
            if np.issubdtype(plane.dtype, np.unsignedinteger):
                scale = np.iinfo(plane.dtype).max
            elif np.issubdtype(plane.dtype, np.floating):
                lo, hi = float(plane.min()), float(plane.max())
                if lo < -0.001 or hi > 1.001:
                    raise ValueError("Float RGB is outside expected 0–1. Check color encoding.")
                scale = 1
            else:
                raise ValueError(f"Unsupported color type {plane.dtype}")
            reduced = resize_plane(plane, color_size)
            channels.append(np.rint(np.clip(reduced / scale, 0, 1) * 255).astype(np.uint8))
        Image.fromarray(np.stack(channels, axis=-1), "RGB").save(stage / "base_color.jpg", quality=94, subsampling=0)
        del plane, rgb
        (work / "color.tmp").unlink(missing_ok=True)
        manifest = {"version": 1, "source": SOURCE, "author": "AL-Studios",
                    "license": "Royalty Free License (no AI)", "grid": GRID,
                    "world_size_m": 600, "height_range_m": elevation,
                    "source_dimensions": height_shape, "source_height_min": hmin,
                    "source_height_max": hmax, "color_size": color_size,
                    "source_sha256": {height.name: digest(height), color.name: digest(color)},
                    "orientation": "image top = north, image left = west"}
        (stage / "terrain.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        stage.rename(output)
    print(f"Installed offline terrain: {output}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--color-size", type=int, choices=(2048, 4096), default=4096)
    parser.add_argument("--height-range", type=float, default=24, choices=(12, 18, 24, 30))
    args = parser.parse_args()
    convert(args.source.resolve(), args.output.resolve(), args.color_size, args.height_range)


if __name__ == "__main__":
    main()
