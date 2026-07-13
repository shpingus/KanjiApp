#!/usr/bin/env python3
"""Build the compact, offline Jōyō kanji reference bundled by the iOS app.

Input: KANJIDIC2 XML from EDRDG.
Output: KanjiExpedition/Resources/ReferenceData/kanji_reference.json.

The source data remains governed by EDRDG's CC BY-SA 4.0 licence. Keep the
attribution resource and update procedure alongside every generated output.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET


JOYO_GRADES = {1, 2, 3, 4, 5, 6, 8}


def text(node: ET.Element | None) -> str | None:
    return node.text if node is not None and node.text else None


def as_int(node: ET.Element | None) -> int | None:
    value = text(node)
    return int(value) if value else None


def record(character: ET.Element) -> dict[str, object] | None:
    misc = character.find("misc")
    grade = as_int(misc.find("grade") if misc is not None else None)
    if grade not in JOYO_GRADES:
        return None

    reading_meaning = character.find("reading_meaning")
    group = reading_meaning.find("rmgroup") if reading_meaning is not None else None
    readings = group.findall("reading") if group is not None else []
    meanings = group.findall("meaning") if group is not None else []

    return {
        "character": text(character.find("literal")),
        "grade": grade,
        "strokeCount": as_int(misc.find("stroke_count") if misc is not None else None),
        "frequency": as_int(misc.find("freq") if misc is not None else None),
        "legacyJLPT": as_int(misc.find("jlpt") if misc is not None else None),
        "onReadings": [
            reading.text
            for reading in readings
            if reading.attrib.get("r_type") == "ja_on" and reading.text
        ],
        "kunReadings": [
            reading.text
            for reading in readings
            if reading.attrib.get("r_type") == "ja_kun" and reading.text
        ],
        "meanings": [
            meaning.text
            for meaning in meanings
            if meaning.attrib.get("m_lang", "en") == "en" and meaning.text
        ],
    }


def build(input_path: Path, output_path: Path) -> int:
    root = ET.parse(input_path).getroot()
    header = root.find("header")
    entries = [entry for character in root.findall("character") if (entry := record(character))]
    entries.sort(key=lambda entry: str(entry["character"]))

    payload = {
        "schemaVersion": 1,
        "source": {
            "name": "KANJIDIC2",
            "fileVersion": text(header.find("file_version") if header is not None else None),
            "databaseVersion": text(header.find("database_version") if header is not None else None),
            "dateOfCreation": text(header.find("date_of_creation") if header is not None else None),
            "licence": "CC BY-SA 4.0",
            "attribution": "Electronic Dictionary Research and Development Group (EDRDG)",
        },
        "entryCount": len(entries),
        "entries": entries,
    }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return len(entries)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/kanji_reference.json"),
    )
    args = parser.parse_args()
    count = build(args.input, args.output)
    print(f"Wrote {count} Jōyō kanji records to {args.output}")


if __name__ == "__main__":
    main()
