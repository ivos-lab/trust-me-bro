#!/usr/bin/env python3
"""Check PNG sizes against the limits in game/assets/README.md."""

from hashlib import sha256
from pathlib import Path
import re
import struct
import sys

SIDE_MAX_PX = 2048
FILE_MAX_BYTES = 2 * 1024 * 1024
MB = 1024 * 1024
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
MIPMAPS_RE = re.compile(r"^mipmaps/generate=true$", re.MULTILINE)


def read_png_size(data: bytes) -> tuple[int, int]:
    """Return the width and height stored in a PNG header."""
    if len(data) < 24 or data[:8] != PNG_SIGNATURE:
        raise ValueError("not a PNG file")
    return struct.unpack(">II", data[16:24])


def get_memory_mb(width: int, height: int, has_mipmaps: bool) -> float:
    """Return the memory an uncompressed picture takes on the phone."""
    memory = width * height * 4 / MB
    return memory * 4 / 3 if has_mipmaps else memory


def check_pictures(paths: list[Path]) -> tuple[list[str], list[str], dict[str, float]]:
    """Return errors, warnings and the memory each folder needs."""
    errors: list[str] = []
    warnings: list[str] = []
    memory_by_folder: dict[str, float] = {}
    path_by_hash: dict[str, Path] = {}

    for path in paths:
        name = path.as_posix()
        data = path.read_bytes()
        try:
            width, height = read_png_size(data)
        except ValueError as error:
            errors.append(f"{name}: {error}")
            continue

        if max(width, height) > SIDE_MAX_PX:
            errors.append(
                f"{name}: {width} x {height} px is over {SIDE_MAX_PX} x {SIDE_MAX_PX}"
            )
        if len(data) > FILE_MAX_BYTES:
            warnings.append(f"{name}: the file is {len(data) / MB:.1f} MB, over 2 MB")

        digest = sha256(data).hexdigest()
        if digest in path_by_hash:
            warnings.append(f"{name}: same picture as {path_by_hash[digest].as_posix()}")
        else:
            path_by_hash[digest] = path

        import_file = Path(f"{path}.import")
        has_mipmaps = import_file.exists() and bool(
            MIPMAPS_RE.search(import_file.read_text(encoding="utf-8"))
        )
        folder = path.parent.as_posix()
        memory_by_folder[folder] = memory_by_folder.get(folder, 0.0) + get_memory_mb(
            width, height, has_mipmaps
        )

    return errors, warnings, memory_by_folder


def main(arguments: list[str]) -> int:
    errors, warnings, memory_by_folder = check_pictures([Path(a) for a in arguments])
    print("Phone memory by folder, uncompressed:")
    for folder, memory in sorted(memory_by_folder.items(), key=lambda item: -item[1]):
        print(f"  {memory:7.1f} MB  {folder}")
    for warning in warnings:
        print(f"::warning::{warning}")
    for error in errors:
        print(f"::error::{error}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
