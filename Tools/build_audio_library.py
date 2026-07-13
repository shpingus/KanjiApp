#!/usr/bin/env python3
"""Build and verify Kanji Expedition's bundled Japanese speech clips.

The generator scans every string in every ``KanjiLesson`` declaration. It
creates clips for:

* complete strings whose visible content is Japanese, including punctuation;
* each exact Japanese run inside mixed-language teaching copy; and
* explicit catalog display values such as kanji, readings, words, choices,
  and context sentences.

Audio is synthesized with macOS ``say`` and converted to compact mono AAC
using ``afconvert``. Both tools ship with macOS. Generated filenames depend on
the visible key, spoken form, voice, and encoding settings, so changed content
cannot silently reuse an old clip.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from typing import Any, Iterable


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_CATALOG = ROOT / "KanjiExpedition/Models/KanjiCatalog.swift"
DEFAULT_OUTPUT = ROOT / "KanjiExpedition/Resources/Audio"
MANIFEST_NAME = "japanese_audio_manifest.json"

SCHEMA_VERSION = 1
DEFAULT_VOICE = "Kyoko"
DEFAULT_RATE = 175
AAC_BIT_RATE = 48_000
AAC_SAMPLE_RATE = 22_050

# A run intentionally excludes sentence punctuation. The manifest also keeps
# the full exact string when the complete display value is Japanese.
JAPANESE_ATOM = r"\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\u3041-\u3096\u30a1-\u30fa\u30fc\u3005\u3006\u30f5\u30f6"
JAPANESE_RUN_RE = re.compile(rf"[{JAPANESE_ATOM}]+(?:・[{JAPANESE_ATOM}]+)*")
FULL_JAPANESE_RE = re.compile(
    rf"^[{JAPANESE_ATOM}・\s。、！？!?「」『』（）()［］【】…：:；;・·]+$"
)
SINGLE_KANJI_RE = re.compile(r"^[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff]$")
STRING_RE = re.compile(r'"((?:\\.|[^"\\])*)"')
FIELD_RE = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*:")


# Single ideographs are intrinsically ambiguous to a speech engine. These
# choices match the lesson's taught standalone reading, not the first reading
# an OS happens to choose.
SINGLE_KANJI_READINGS = {
    "日": "ひ",
    "人": "ひと",
    "入": "はいる",
    "出": "でる",
    "本": "ほん",
    "山": "やま",
    "川": "かわ",
    "行": "いく",
    "口": "くち",
    "駅": "えき",
    "車": "くるま",
    "電": "でん",
    "東": "ひがし",
    "西": "にし",
    "円": "えん",
    "時": "とき",
    "右": "みぎ",
}


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def decode_swift_string(raw: str) -> str:
    try:
        return json.loads(f'"{raw}"')
    except json.JSONDecodeError as error:
        raise ValueError(f"Unsupported Swift string escape in {raw!r}") from error


def lesson_blocks(source: str) -> Iterable[tuple[str, str]]:
    declaration = re.compile(r"static let\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*KanjiLesson\(")
    for match in declaration.finditer(source):
        depth = 1
        index = match.end()
        in_string = False
        escaped = False
        while index < len(source) and depth:
            character = source[index]
            if in_string:
                if escaped:
                    escaped = False
                elif character == "\\":
                    escaped = True
                elif character == '"':
                    in_string = False
            elif character == '"':
                in_string = True
            elif character == "(":
                depth += 1
            elif character == ")":
                depth -= 1
            index += 1
        if depth:
            raise ValueError(f"Unclosed KanjiLesson declaration: {match.group(1)}")
        yield match.group(1), source[match.end() : index - 1]


def scalar_field(block: str, field: str) -> str:
    match = re.search(rf"\b{re.escape(field)}\s*:\s*\"((?:\\.|[^\"\\])*)\"", block)
    if not match:
        raise ValueError(f"Missing {field} in KanjiLesson")
    return decode_swift_string(match.group(1))


def normalized_reading(text: str) -> str:
    # Katakana middle dots inside furigana mark mora boundaries and should not
    # add pauses. The spaced inter-reading separator should add a short pause.
    return re.sub(r"\s*·\s*", "、", text).replace("・", "").strip()


def is_full_japanese_display(text: str) -> bool:
    return bool(text) and bool(JAPANESE_RUN_RE.search(text)) and bool(FULL_JAPANESE_RE.fullmatch(text))


def source_reference(lesson_id: str, field: str, kind: str) -> dict[str, str]:
    return {"lessonID": lesson_id, "field": field, "kind": kind}


def collect_entries(catalog_path: Path) -> tuple[dict[str, dict[str, Any]], str, int]:
    source_bytes = catalog_path.read_bytes()
    source = source_bytes.decode("utf-8")
    blocks = list(lesson_blocks(source))
    if not blocks:
        raise ValueError(f"No KanjiLesson declarations found in {catalog_path}")

    overrides: dict[str, str] = dict(SINGLE_KANJI_READINGS)
    all_values: list[tuple[str, str, str]] = []

    # Establish intentional pronunciations before collecting text. In
    # particular, this prevents an ambiguous compound from inheriting an OS
    # voice's context-free guess.
    for _, block in blocks:
        lesson_id = scalar_field(block, "id")
        kanji = scalar_field(block, "kanji")
        primary_reading = scalar_field(block, "primaryReading")
        audio_word = scalar_field(block, "audioWord")
        audio_reading = scalar_field(block, "audioReading")

        if kanji not in SINGLE_KANJI_READINGS:
            raise ValueError(f"Add an explicit standalone reading for lesson kanji {kanji!r}")
        overrides[primary_reading] = normalized_reading(primary_reading)
        previous = overrides.get(audio_word)
        if previous is not None and previous != audio_reading:
            raise ValueError(
                f"Conflicting pronunciations for {audio_word!r}: {previous!r} vs {audio_reading!r}"
            )
        overrides[audio_word] = audio_reading

        field_matches = list(FIELD_RE.finditer(block))
        for string_match in STRING_RE.finditer(block):
            value = decode_swift_string(string_match.group(1))
            preceding_fields = [item for item in field_matches if item.start() < string_match.start()]
            field = preceding_fields[-1].group(1) if preceding_fields else "declaration"
            all_values.append((lesson_id, field, value))

    entries: dict[str, dict[str, Any]] = {}
    japanese_catalog_string_count = 0

    def add(key: str, spoken_text: str, source: dict[str, str]) -> None:
        if not key:
            return
        if SINGLE_KANJI_RE.fullmatch(key) and key not in SINGLE_KANJI_READINGS:
            raise ValueError(f"Add an explicit reading for context-free kanji {key!r}")
        existing = entries.get(key)
        if existing is None:
            entries[key] = {"spokenText": spoken_text, "sources": [source]}
        else:
            if existing["spokenText"] != spoken_text:
                raise ValueError(
                    f"Conflicting spoken forms for {key!r}: "
                    f"{existing['spokenText']!r} vs {spoken_text!r}"
                )
            if source not in existing["sources"]:
                existing["sources"].append(source)

    for lesson_id, field, value in all_values:
        runs = list(JAPANESE_RUN_RE.finditer(value))
        if not runs:
            continue
        japanese_catalog_string_count += 1

        if is_full_japanese_display(value):
            add(
                value,
                overrides.get(value, normalized_reading(value)),
                source_reference(lesson_id, field, "fullDisplay"),
            )

        for run in runs:
            key = run.group(0)
            add(
                key,
                overrides.get(key, normalized_reading(key)),
                source_reference(lesson_id, field, "japaneseRun"),
            )

    for entry in entries.values():
        entry["sources"].sort(key=lambda source: (source["lessonID"], source["field"], source["kind"]))

    return entries, sha256_bytes(source_bytes), japanese_catalog_string_count


def command_path(name: str) -> str:
    result = shutil.which(name)
    if result is None:
        raise RuntimeError(f"Required macOS tool not found: {name}")
    return result


def installed_voices(say_path: str) -> str:
    result = subprocess.run(
        [say_path, "-v", "?"], check=True, capture_output=True, text=True
    )
    return result.stdout


def generate_clip(
    *,
    say_path: str,
    afconvert_path: str,
    voice: str,
    rate: int,
    spoken_text: str,
    destination: Path,
    temporary_directory: Path,
) -> None:
    raw_path = temporary_directory / f"{destination.stem}.aiff"
    subprocess.run(
        [say_path, "-v", voice, "-r", str(rate), "-o", str(raw_path), spoken_text],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )
    subprocess.run(
        [
            afconvert_path,
            str(raw_path),
            str(destination),
            "-f",
            "m4af",
            "-d",
            f"aac @{AAC_SAMPLE_RATE}",
            "-b",
            str(AAC_BIT_RATE),
            "-c",
            "1",
            "-q",
            "127",
            "-r",
            "127",
            "-s",
            "3",
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )


def clip_filename(key: str, spoken_text: str, voice: str, rate: int) -> str:
    identity = json.dumps(
        {
            "key": key,
            "spokenText": spoken_text,
            "voice": voice,
            "rate": rate,
            "codec": "AAC-LC",
            "bitRate": AAC_BIT_RATE,
            "channels": 1,
            "sampleRate": AAC_SAMPLE_RATE,
        },
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return f"ja_{sha256_bytes(identity)[:20]}.m4a"


def build_manifest(
    *,
    entries: dict[str, dict[str, Any]],
    source_digest: str,
    japanese_catalog_string_count: int,
    output_directory: Path,
    voice: str,
    rate: int,
    force: bool,
) -> dict[str, Any]:
    say_path = command_path("say")
    afconvert_path = command_path("afconvert")
    if not re.search(rf"^{re.escape(voice)}\s+ja_JP\b", installed_voices(say_path), re.MULTILINE):
        raise RuntimeError(f"Japanese voice {voice!r} is not installed")

    output_directory.mkdir(parents=True, exist_ok=True)
    expected_files: set[str] = set()

    with tempfile.TemporaryDirectory(prefix="kanji-audio-") as temporary:
        temporary_directory = Path(temporary)
        for index, key in enumerate(sorted(entries), start=1):
            entry = entries[key]
            filename = clip_filename(key, entry["spokenText"], voice, rate)
            expected_files.add(filename)
            destination = output_directory / filename
            if force or not destination.exists() or destination.stat().st_size < 1_000:
                print(f"[{index:03d}/{len(entries):03d}] {key} -> {entry['spokenText']}")
                generate_clip(
                    say_path=say_path,
                    afconvert_path=afconvert_path,
                    voice=voice,
                    rate=rate,
                    spoken_text=entry["spokenText"],
                    destination=destination,
                    temporary_directory=temporary_directory,
                )

    for stale_file in output_directory.glob("ja_*.m4a"):
        if stale_file.name not in expected_files:
            stale_file.unlink()

    rendered_entries: dict[str, dict[str, Any]] = {}
    total_bytes = 0
    for key in sorted(entries):
        entry = entries[key]
        filename = clip_filename(key, entry["spokenText"], voice, rate)
        path = output_directory / filename
        byte_count = path.stat().st_size
        total_bytes += byte_count
        rendered_entries[key] = {
            "file": filename,
            "spokenText": entry["spokenText"],
            "byteCount": byte_count,
            "sha256": sha256_file(path),
            "sources": entry["sources"],
        }

    return {
        "schemaVersion": SCHEMA_VERSION,
        "locale": "ja-JP",
        "sourceCatalogSHA256": source_digest,
        "generator": {
            "script": "Tools/build_audio_library.py",
            "command": "python3 Tools/build_audio_library.py",
            "synthesizer": "macOS say",
            "converter": "macOS afconvert",
        },
        "voice": {"name": voice, "speechRate": rate},
        "encoding": {
            "container": "m4a",
            "codec": "AAC-LC",
            "bitRate": AAC_BIT_RATE,
            "channels": 1,
            "sampleRate": AAC_SAMPLE_RATE,
        },
        "audit": {
            "japaneseCatalogStringCount": japanese_catalog_string_count,
            "entryCount": len(rendered_entries),
            "totalAudioBytes": total_bytes,
        },
        "entries": rendered_entries,
    }


def verify_manifest(
    *,
    expected_entries: dict[str, dict[str, Any]],
    expected_source_digest: str,
    expected_japanese_catalog_string_count: int,
    expected_voice: str,
    expected_rate: int,
    output_directory: Path,
) -> dict[str, Any]:
    manifest_path = output_directory / MANIFEST_NAME
    if not manifest_path.exists():
        raise ValueError(f"Missing manifest: {manifest_path}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))

    if manifest.get("schemaVersion") != SCHEMA_VERSION:
        raise ValueError("Unexpected audio manifest schema version")
    if manifest.get("locale") != "ja-JP":
        raise ValueError("Unexpected audio manifest locale")
    if manifest.get("sourceCatalogSHA256") != expected_source_digest:
        raise ValueError("Audio manifest is stale relative to KanjiCatalog.swift")
    if manifest.get("voice") != {"name": expected_voice, "speechRate": expected_rate}:
        raise ValueError("Audio manifest voice settings do not match the requested build")
    if manifest.get("encoding") != {
        "container": "m4a",
        "codec": "AAC-LC",
        "bitRate": AAC_BIT_RATE,
        "channels": 1,
        "sampleRate": AAC_SAMPLE_RATE,
    }:
        raise ValueError("Audio manifest encoding settings are unexpected")

    actual_entries = manifest.get("entries", {})
    expected_keys = set(expected_entries)
    actual_keys = set(actual_entries)
    if expected_keys != actual_keys:
        missing = sorted(expected_keys - actual_keys)
        unexpected = sorted(actual_keys - expected_keys)
        raise ValueError(f"Manifest key mismatch; missing={missing}, unexpected={unexpected}")

    referenced_files: set[str] = set()
    total_audio_bytes = 0
    for key, expected in expected_entries.items():
        actual = actual_entries[key]
        if actual.get("spokenText") != expected["spokenText"]:
            raise ValueError(f"Spoken text mismatch for {key!r}")
        if actual.get("sources") != expected["sources"]:
            raise ValueError(f"Source audit mismatch for {key!r}")
        filename = actual.get("file", "")
        expected_filename = clip_filename(
            key, expected["spokenText"], expected_voice, expected_rate
        )
        if filename != expected_filename:
            raise ValueError(f"Deterministic filename mismatch for {key!r}")
        referenced_files.add(filename)
        path = output_directory / filename
        if not path.is_file():
            raise ValueError(f"Missing audio file for {key!r}: {filename}")
        if path.stat().st_size != actual.get("byteCount"):
            raise ValueError(f"Byte count mismatch for {filename}")
        total_audio_bytes += path.stat().st_size
        if sha256_file(path) != actual.get("sha256"):
            raise ValueError(f"SHA-256 mismatch for {filename}")

    actual_files = {path.name for path in output_directory.glob("ja_*.m4a")}
    if referenced_files != actual_files:
        raise ValueError(
            f"Audio file set mismatch; unreferenced={sorted(actual_files - referenced_files)}, "
            f"missing={sorted(referenced_files - actual_files)}"
        )
    if manifest.get("audit") != {
        "japaneseCatalogStringCount": expected_japanese_catalog_string_count,
        "entryCount": len(expected_entries),
        "totalAudioBytes": total_audio_bytes,
    }:
        raise ValueError("Audio manifest audit totals are stale")
    return manifest


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", type=Path, default=DEFAULT_CATALOG)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--voice", default=DEFAULT_VOICE)
    parser.add_argument("--rate", type=int, default=DEFAULT_RATE)
    parser.add_argument("--force", action="store_true", help="Regenerate clips even when present")
    parser.add_argument(
        "--verify-only",
        action="store_true",
        help="Audit the committed manifest and clips without synthesizing audio",
    )
    return parser.parse_args()


def main() -> int:
    arguments = parse_arguments()
    entries, source_digest, japanese_catalog_string_count = collect_entries(arguments.catalog)

    try:
        if arguments.verify_only:
            manifest = verify_manifest(
                expected_entries=entries,
                expected_source_digest=source_digest,
                expected_japanese_catalog_string_count=japanese_catalog_string_count,
                expected_voice=arguments.voice,
                expected_rate=arguments.rate,
                output_directory=arguments.output,
            )
        else:
            manifest = build_manifest(
                entries=entries,
                source_digest=source_digest,
                japanese_catalog_string_count=japanese_catalog_string_count,
                output_directory=arguments.output,
                voice=arguments.voice,
                rate=arguments.rate,
                force=arguments.force,
            )
            manifest_path = arguments.output / MANIFEST_NAME
            temporary_path = manifest_path.with_suffix(".json.tmp")
            temporary_path.write_text(
                json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )
            os.replace(temporary_path, manifest_path)
            manifest = verify_manifest(
                expected_entries=entries,
                expected_source_digest=source_digest,
                expected_japanese_catalog_string_count=japanese_catalog_string_count,
                expected_voice=arguments.voice,
                expected_rate=arguments.rate,
                output_directory=arguments.output,
            )
    except (OSError, RuntimeError, ValueError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    audit = manifest["audit"]
    print(
        f"Verified {audit['entryCount']} Japanese audio keys in "
        f"{audit['totalAudioBytes']:,} bytes "
        f"({audit['japaneseCatalogStringCount']} catalog strings)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
