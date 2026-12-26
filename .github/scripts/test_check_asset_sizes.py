"""Unit tests for check_asset_sizes.py."""

from pathlib import Path
import struct
import tempfile
import unittest

from check_asset_sizes import PNG_SIGNATURE, check_pictures


class CheckAssetSizesTest(unittest.TestCase):
    def setUp(self) -> None:
        self._folder = tempfile.TemporaryDirectory()
        self.addCleanup(self._folder.cleanup)

    def _write_png(self, name: str, width: int, height: int, extra: bytes = b"") -> Path:
        path = Path(self._folder.name) / name
        header = PNG_SIGNATURE + struct.pack(">I4sII", 13, b"IHDR", width, height)
        path.write_bytes(header + extra)
        return path

    def test_picture_at_the_limit_passes_and_counts_memory(self) -> None:
        path = self._write_png("ground.png", 2048, 2048)
        errors, warnings, memory = check_pictures([path])
        self.assertEqual((errors, warnings), ([], []))
        self.assertEqual(list(memory.values()), [16.0])

    def test_one_side_over_the_limit_fails(self) -> None:
        errors, _, _ = check_pictures([self._write_png("wide.png", 2049, 10)])
        self.assertEqual(len(errors), 1)
        self.assertIn("2049 x 10", errors[0])

    def test_mipmaps_add_a_third(self) -> None:
        path = self._write_png("lizard.png", 1024, 768)
        Path(f"{path}.import").write_text("[params]\nmipmaps/generate=true\n")
        _, _, memory = check_pictures([path])
        self.assertAlmostEqual(list(memory.values())[0], 4.0)

    def test_heavy_file_and_repeated_picture_only_warn(self) -> None:
        heavy = self._write_png("heavy.png", 8, 8, b"0" * (2 * 1024 * 1024))
        copies = [self._write_png(name, 9, 9) for name in ("a.png", "b.png")]
        errors, warnings, _ = check_pictures([heavy, *copies])
        self.assertEqual(errors, [])
        self.assertEqual(len(warnings), 2)

    def test_file_that_is_not_a_png_fails(self) -> None:
        path = Path(self._folder.name) / "fake.png"
        path.write_bytes(b"RIFF")
        errors, _, _ = check_pictures([path])
        self.assertIn("not a PNG", errors[0])


if __name__ == "__main__":
    unittest.main()
