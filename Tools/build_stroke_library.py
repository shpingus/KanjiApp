#!/usr/bin/env python3
"""Compile bundled KanjiVG SVG paths into a compact offline stroke library.

The app consumes ``kanji_strokes.bin`` instead of parsing SVG at runtime. The
binary keeps ordered centre lines for every Joyo kanji in a fixed-point format:

    header: magic, schema, samples/stroke, entry count, total stroke count
    index:  Unicode scalar, first-stroke offset, stroke count (one per kanji)
    data:   fixed number of UInt16 x/y pairs per stroke

KanjiVG currently uses only M/m, C/c and S/s commands in the Joyo corpus. This
script intentionally rejects any other command so an upstream format change is
noticed during data refresh rather than silently degrading handwriting guides.

KanjiVG-derived output is licensed CC BY-SA 3.0. Keep the bundled attribution
and the Sources & Licences screen whenever this output is redistributed.
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import xml.etree.ElementTree as ET


MAGIC = b"KXST"
SCHEMA_VERSION = 1
POINTS_PER_STROKE = 32
HEADER = struct.Struct("<4sHHII")
INDEX_ENTRY = struct.Struct("<IIB3x")
POINT = struct.Struct("<HH")
CURVE_SUBDIVISIONS = 16
MAX_QUANTIZED = 65_535

NUMBER = r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?"
TOKEN_RE = re.compile(rf"[MmCcSs]|{NUMBER}")
STROKE_ID_RE = re.compile(r".+-s(?P<number>[1-9]\d*)$")

Point = tuple[float, float]


class StrokeBuildError(ValueError):
    """Raised when the trusted source corpus is not in the expected format."""


def is_command(token: str) -> bool:
    return token in {"M", "m", "C", "c", "S", "s"}


def tokenize(path_data: str) -> list[str]:
    tokens = TOKEN_RE.findall(path_data)
    remainder = TOKEN_RE.sub("", path_data).replace(",", "").strip()
    if remainder:
        raise StrokeBuildError(f"Unsupported SVG syntax: {remainder!r}")
    if not tokens:
        raise StrokeBuildError("SVG path has no commands")
    return tokens


def read_values(tokens: list[str], position: int, count: int) -> tuple[list[float], int]:
    if position + count > len(tokens) or any(is_command(token) for token in tokens[position : position + count]):
        raise StrokeBuildError("SVG command has too few coordinate values")
    return [float(token) for token in tokens[position : position + count]], position + count


def add_cubic(points: list[Point], start: Point, control_one: Point, control_two: Point, end: Point) -> None:
    for step in range(1, CURVE_SUBDIVISIONS + 1):
        t = step / CURVE_SUBDIVISIONS
        inverse = 1 - t
        points.append((
            inverse**3 * start[0] + 3 * inverse**2 * t * control_one[0] + 3 * inverse * t**2 * control_two[0] + t**3 * end[0],
            inverse**3 * start[1] + 3 * inverse**2 * t * control_one[1] + 3 * inverse * t**2 * control_two[1] + t**3 * end[1],
        ))


def parse_path(path_data: str) -> list[Point]:
    """Flatten one KanjiVG centre-line path while retaining its direction."""
    tokens = tokenize(path_data)
    points: list[Point] = []
    current: Point | None = None
    previous_control: Point | None = None
    command: str | None = None
    position = 0

    while position < len(tokens):
        if is_command(tokens[position]):
            command = tokens[position]
            position += 1
        elif command is None:
            raise StrokeBuildError("SVG coordinate appears before its command")

        if command in {"M", "m"}:
            values, position = read_values(tokens, position, 2)
            origin = current or (0.0, 0.0)
            current = (
                values[0] + (origin[0] if command == "m" else 0),
                values[1] + (origin[1] if command == "m" else 0),
            )
            points.append(current)
            previous_control = None
            if position < len(tokens) and not is_command(tokens[position]):
                raise StrokeBuildError("Only one moveto coordinate is supported per KanjiVG stroke")
            continue

        if current is None:
            raise StrokeBuildError("SVG curve appears before its initial moveto")

        if command in {"C", "c"}:
            found_curve = False
            while position < len(tokens) and not is_command(tokens[position]):
                values, position = read_values(tokens, position, 6)
                origin = current
                offset = (origin[0], origin[1]) if command == "c" else (0.0, 0.0)
                control_one = (values[0] + offset[0], values[1] + offset[1])
                control_two = (values[2] + offset[0], values[3] + offset[1])
                end = (values[4] + offset[0], values[5] + offset[1])
                add_cubic(points, current, control_one, control_two, end)
                current = end
                previous_control = control_two
                found_curve = True
            if not found_curve:
                raise StrokeBuildError("SVG cubic command has no curve")
            continue

        if command in {"S", "s"}:
            found_curve = False
            while position < len(tokens) and not is_command(tokens[position]):
                values, position = read_values(tokens, position, 4)
                origin = current
                control_one = origin if previous_control is None else (
                    2 * origin[0] - previous_control[0],
                    2 * origin[1] - previous_control[1],
                )
                offset = (origin[0], origin[1]) if command == "s" else (0.0, 0.0)
                control_two = (values[0] + offset[0], values[1] + offset[1])
                end = (values[2] + offset[0], values[3] + offset[1])
                add_cubic(points, current, control_one, control_two, end)
                current = end
                previous_control = control_two
                found_curve = True
            if not found_curve:
                raise StrokeBuildError("SVG smooth cubic command has no curve")
            continue

        raise StrokeBuildError(f"Unsupported SVG command: {command!r}")

    if len(points) < 2:
        raise StrokeBuildError("SVG stroke does not contain a drawable curve")
    return points


def resample(points: list[Point], count: int) -> list[Point]:
    lengths = [0.0]
    for start, end in zip(points, points[1:]):
        lengths.append(lengths[-1] + ((end[0] - start[0]) ** 2 + (end[1] - start[1]) ** 2) ** 0.5)
    total = lengths[-1]
    if total <= 0:
        raise StrokeBuildError("SVG stroke has zero length")

    sampled: list[Point] = []
    upper = 1
    for sample_index in range(count):
        desired = total * sample_index / (count - 1)
        while upper < len(lengths) - 1 and lengths[upper] < desired:
            upper += 1
        lower = upper - 1
        span = lengths[upper] - lengths[lower]
        progress = 0.0 if span == 0 else (desired - lengths[lower]) / span
        start, end = points[lower], points[upper]
        sampled.append((
            start[0] + (end[0] - start[0]) * progress,
            start[1] + (end[1] - start[1]) * progress,
        ))
    return sampled


def parse_view_box(root: ET.Element) -> tuple[float, float, float, float]:
    view_box = root.attrib.get("viewBox")
    values = [float(value) for value in re.findall(NUMBER, view_box or "")]
    if len(values) != 4 or values[2] <= 0 or values[3] <= 0:
        raise StrokeBuildError(f"Invalid SVG viewBox: {view_box!r}")
    return values[0], values[1], values[2], values[3]


def tag_name(element: ET.Element) -> str:
    return element.tag.rsplit("}", 1)[-1]


def load_strokes(path: Path) -> tuple[tuple[float, float, float, float], list[list[Point]]]:
    root = ET.parse(path).getroot()
    strokes: list[tuple[int, list[Point]]] = []
    for element in root.iter():
        if tag_name(element) != "path":
            continue
        match = STROKE_ID_RE.fullmatch(element.attrib.get("id", ""))
        if not match:
            continue
        path_data = element.attrib.get("d")
        if not path_data:
            raise StrokeBuildError(f"{path.name} stroke {match.group('number')} has no path data")
        strokes.append((int(match.group("number")), parse_path(path_data)))

    strokes.sort(key=lambda stroke: stroke[0])
    expected = list(range(1, len(strokes) + 1))
    actual = [number for number, _ in strokes]
    if actual != expected:
        raise StrokeBuildError(f"{path.name} has non-contiguous stroke IDs: {actual[:8]}")
    if not strokes:
        raise StrokeBuildError(f"{path.name} has no KanjiVG stroke paths")
    return parse_view_box(root), [points for _, points in strokes]


def quantize(points: list[Point], view_box: tuple[float, float, float, float]) -> list[tuple[int, int]]:
    origin_x, origin_y, width, height = view_box
    normalized: list[tuple[int, int]] = []
    for x, y in points:
        relative_x = min(1.0, max(0.0, (x - origin_x) / width))
        relative_y = min(1.0, max(0.0, (y - origin_y) / height))
        normalized.append((round(relative_x * MAX_QUANTIZED), round(relative_y * MAX_QUANTIZED)))
    return normalized


def load_characters(reference_path: Path) -> list[str]:
    reference = json.loads(reference_path.read_text(encoding="utf-8"))
    characters = [str(entry["character"]) for entry in reference["entries"]]
    if len(characters) != 2_136 or len(set(characters)) != len(characters):
        raise StrokeBuildError("Reference library must contain exactly 2,136 unique Joyo kanji")
    if any(len(character) != 1 for character in characters):
        raise StrokeBuildError("Reference library contains a non-scalar kanji record")
    return sorted(characters, key=ord)


def build(input_directory: Path, reference_path: Path, output_path: Path) -> tuple[int, int, str]:
    records: list[tuple[int, list[list[tuple[int, int]]]]] = []
    total_strokes = 0
    for character in load_characters(reference_path):
        filename = f"{ord(character):05x}.svg"
        source = input_directory / filename
        if not source.is_file():
            raise StrokeBuildError(f"Missing KanjiVG source for {character}: {source}")
        view_box, paths = load_strokes(source)
        strokes = [quantize(resample(path, POINTS_PER_STROKE), view_box) for path in paths]
        records.append((ord(character), strokes))
        total_strokes += len(strokes)

    first_stroke = 0
    index = bytearray()
    point_data = bytearray()
    for scalar, strokes in records:
        if len(strokes) > 255:
            raise StrokeBuildError(f"{chr(scalar)} has too many strokes for the compact index")
        index.extend(INDEX_ENTRY.pack(scalar, first_stroke, len(strokes)))
        for stroke in strokes:
            if len(stroke) != POINTS_PER_STROKE:
                raise StrokeBuildError("Resampled stroke has an unexpected point count")
            for point in stroke:
                point_data.extend(POINT.pack(*point))
        first_stroke += len(strokes)

    output = bytearray()
    output.extend(HEADER.pack(MAGIC, SCHEMA_VERSION, POINTS_PER_STROKE, len(records), total_strokes))
    output.extend(index)
    output.extend(point_data)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(output)
    return len(records), total_strokes, hashlib.sha256(output).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--input",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/KanjiVG"),
        help="Directory containing canonical KanjiVG SVGs",
    )
    parser.add_argument(
        "--reference",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/kanji_reference.json"),
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("KanjiExpedition/Resources/ReferenceData/kanji_strokes.bin"),
    )
    args = parser.parse_args()
    entries, strokes, digest = build(args.input, args.reference, args.output)
    print(f"Wrote {entries:,} kanji / {strokes:,} strokes / {args.output.stat().st_size:,} bytes")
    print(f"SHA-256 {digest}")


if __name__ == "__main__":
    main()
