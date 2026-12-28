"""Offline conversion regression test; tiny generated TIFF fixtures are test data only."""
import json
from pathlib import Path
import tempfile
import unittest

import numpy as np
from PIL import Image
import tifffile

from convert_wasteland import GRID, convert, find_file


class TerrainConversionTests(unittest.TestCase):
    def test_download_name_variants(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in ("Height Map.tif", "Height+Map.tif", "Height%20Map.tif"):
                p = root / name
                p.touch()
                self.assertEqual(find_file(root, {"height map.tif"}), p)
                p.unlink()
            (root / "Height Map.tif").touch()
            (root / "Height+Map.tif").touch()
            with self.assertRaises(ValueError):
                find_file(root, {"height map.tif"})

    def test_float_tiff_and_repeat_install(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            src = root / "input"
            src.mkdir()
            height = np.linspace(0, 1, 64 * 64, dtype=np.float32).reshape((64, 64))
            tifffile.imwrite(src / "Hieght+Map.tif", height)
            tifffile.imwrite(src / "Base+Color.tif", np.stack([height, 1-height, height*0.5], axis=-1), photometric="rgb")
            originals = {p.name: p.read_bytes() for p in src.iterdir()}
            output = root / "installed"
            convert(src, output, 2048, 24)
            self.assertEqual((output / "height.u16").stat().st_size, GRID * GRID * 2)
            data = np.fromfile(output / "height.u16", dtype="<u2")
            self.assertLess(int(data[0]), int(data[-1]))
            with Image.open(output / "base_color.jpg") as im:
                self.assertEqual(im.size, (2048, 2048))
            self.assertEqual(json.loads((output / "terrain.json").read_text())["grid"], GRID)
            with self.assertRaises(FileExistsError):
                convert(src, output, 2048, 24)
            self.assertEqual(originals, {p.name: p.read_bytes() for p in src.iterdir()})


if __name__ == "__main__":
    unittest.main()
