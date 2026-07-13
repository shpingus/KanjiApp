#!/usr/bin/env python3
"""Extract Jōyō KanjiVG SVGs for offline stroke-order reference.

Input is the official KanjiVG *main* release ZIP. The output keeps original
SVGs and metadata intact so future drawing modes can derive exact paths.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import zipfile


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=Path)
    parser.add_argument(
        "--reference",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/kanji_reference.json"),
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/KanjiVG"),
    )
    args = parser.parse_args()

    library = json.loads(args.reference.read_text(encoding="utf-8"))
    filenames = {f"{ord(entry['character']):05x}.svg" for entry in library["entries"]}
    args.output.mkdir(parents=True, exist_ok=True)

    extracted = 0
    with zipfile.ZipFile(args.archive) as archive:
        by_name = {Path(name).name: name for name in archive.namelist() if name.endswith(".svg")}
        missing = sorted(filenames - by_name.keys())
        if missing:
            raise SystemExit(f"KanjiVG archive is missing {len(missing)} required files; first: {missing[0]}")
        for filename in filenames:
            destination = args.output / filename
            destination.write_bytes(archive.read(by_name[filename]))
            extracted += 1

    print(f"Wrote {extracted} KanjiVG SVG references to {args.output}")


if __name__ == "__main__":
    main()
