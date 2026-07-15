#!/usr/bin/env python3
"""Build and verify Kanji Expedition's bundled Japanese speech clips.

The generator scans every string in every ``KanjiLesson`` declaration. It
creates clips for:

* complete strings whose visible content is Japanese, including punctuation;
* each exact Japanese run inside mixed-language teaching copy; and
* explicit catalog display values such as kanji, readings, words, choices,
  and context sentences.

Every kanji-bearing run must have an exact phonetic kana form in
``Tools/japanese_audio_readings.json``. Missing and unused readings are fatal,
and a final guard prevents kanji from ever reaching the speech engine. Audio
is synthesized with the pinned Supertonic 3 model and converted to compact
mono AAC using macOS ``afconvert``. Generated filenames depend on the visible
key, spoken form, model revision, voice, synthesis settings, and encoding
settings, so changed content cannot silently reuse an old clip.
"""

from __future__ import annotations

import argparse
import hashlib
from importlib import metadata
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
DEFAULT_READINGS = ROOT / "Tools/japanese_audio_readings.json"
MANIFEST_NAME = "japanese_audio_manifest.json"

SCHEMA_VERSION = 2
SUPERTONIC_PACKAGE = "supertonic"
SUPERTONIC_PACKAGE_VERSION = "1.3.1"
SUPERTONIC_MODEL = "supertonic-3"
SUPERTONIC_MODEL_REVISION = "724fb5abbf5502583fb520898d45929e62f02c0b"
SUPERTONIC_LANGUAGE = "ja"
DEFAULT_VOICE = "F1"
DEFAULT_SPEED = 0.95
DEFAULT_STEPS = 12
SYNTHESIS_SEED = 2_026_07_15
TRIM_SILENCE_DECIBELS = -50
TRIM_PADDING_SECONDS = 0.08
AAC_BIT_RATE = 64_000
AAC_SAMPLE_RATE = 44_100

# A run intentionally excludes sentence punctuation. The manifest also keeps
# the full exact string when the complete display value is Japanese.
KANJI_ATOM = r"\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\U00020000-\U0002fa1f\u3005\u3006"
KANA_ATOM = r"\u3040-\u309f\u30a0-\u30ff\u31f0-\u31ff"
JAPANESE_ATOM = rf"{KANJI_ATOM}{KANA_ATOM}"
JAPANESE_RUN_RE = re.compile(rf"[{JAPANESE_ATOM}]+(?:・[{JAPANESE_ATOM}]+)*")
FULL_JAPANESE_RE = re.compile(
    rf"^[{JAPANESE_ATOM}・\s。、！？!?「」『』（）()［］【】…：:；;・·]+$"
)
KANJI_RE = re.compile(rf"[{KANJI_ATOM}]")
KANA_RE = re.compile(rf"[{KANA_ATOM}]")
SPOKEN_KANA_RE = re.compile(
    rf"^[{KANA_ATOM}\s。、！？!?「」『』（）()［］【】…：:；;・]+$"
)
STRING_RE = re.compile(r'"((?:\\.|[^"\\])*)"')
FIELD_RE = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*:")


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


def validate_spoken_text(text: str, *, key: str) -> None:
    if KANJI_RE.search(text):
        raise ValueError(f"Synthesis text for {key!r} still contains kanji: {text!r}")
    if KANA_RE.search(text) is None or not SPOKEN_KANA_RE.fullmatch(text):
        raise ValueError(
            f"Synthesis text for {key!r} must contain only kana and Japanese punctuation: {text!r}"
        )


def load_authored_readings(path: Path) -> tuple[dict[str, str], str]:
    source_bytes = path.read_bytes()
    payload = json.loads(source_bytes)
    if not isinstance(payload, dict) or payload.get("schemaVersion") != 1:
        raise ValueError(f"Unsupported Japanese audio reading schema in {path}")
    if set(payload) != {"schemaVersion", "readings"}:
        raise ValueError(f"Unexpected fields in Japanese audio readings: {sorted(payload)}")

    readings = payload.get("readings")
    if not isinstance(readings, dict) or not readings:
        raise ValueError(f"Japanese audio readings must be a non-empty object: {path}")

    validated: dict[str, str] = {}
    for key, spoken_text in readings.items():
        if not isinstance(key, str) or not isinstance(spoken_text, str):
            raise ValueError("Every Japanese audio reading must map one string to another string")
        if JAPANESE_RUN_RE.fullmatch(key) is None or KANJI_RE.search(key) is None:
            raise ValueError(f"Reading key must be one complete kanji-bearing Japanese run: {key!r}")
        validate_spoken_text(spoken_text, key=key)
        validated[key] = spoken_text
    return validated, sha256_bytes(source_bytes)


def spoken_text_for(key: str, readings: dict[str, str]) -> str:
    def replace_run(match: re.Match[str]) -> str:
        run = match.group(0)
        if KANJI_RE.search(run) is None:
            return run
        try:
            return readings[run]
        except KeyError as error:
            raise ValueError(f"Missing authored Japanese audio reading for {run!r}") from error

    spoken_text = normalized_reading(JAPANESE_RUN_RE.sub(replace_run, key))
    validate_spoken_text(spoken_text, key=key)
    return spoken_text


def is_full_japanese_display(text: str) -> bool:
    return bool(text) and bool(JAPANESE_RUN_RE.search(text)) and bool(FULL_JAPANESE_RE.fullmatch(text))


def source_reference(lesson_id: str, field: str, kind: str) -> dict[str, str]:
    return {"lessonID": lesson_id, "field": field, "kind": kind}


def collect_entries(
    catalog_path: Path,
    readings_path: Path = DEFAULT_READINGS,
) -> tuple[dict[str, dict[str, Any]], str, str, int, int]:
    source_bytes = catalog_path.read_bytes()
    source = source_bytes.decode("utf-8")
    blocks = list(lesson_blocks(source))
    if not blocks:
        raise ValueError(f"No KanjiLesson declarations found in {catalog_path}")

    authored_readings, readings_digest = load_authored_readings(readings_path)
    all_values: list[tuple[str, str, str]] = []

    # Cross-check the lesson's core teaching fields against the authored map.
    # The map remains the sole synthesis source for kanji-bearing text.
    for _, block in blocks:
        lesson_id = scalar_field(block, "id")
        kanji = scalar_field(block, "kanji")
        primary_reading = scalar_field(block, "primaryReading")
        audio_word = scalar_field(block, "audioWord")
        audio_reading = scalar_field(block, "audioReading")

        standalone_reading = authored_readings.get(kanji)
        primary_options = {
            normalized_reading(option)
            for option in re.split(r"\s*·\s*", primary_reading)
            if option.strip()
        }
        if standalone_reading not in primary_options:
            raise ValueError(
                f"Standalone reading for {kanji!r} must match one of {sorted(primary_options)}; "
                f"found {standalone_reading!r}"
            )

        expected_audio_reading = normalized_reading(audio_reading)
        actual_audio_reading = spoken_text_for(audio_word, authored_readings)
        if actual_audio_reading != expected_audio_reading:
            raise ValueError(
                f"Authored reading for lesson word {audio_word!r} is {actual_audio_reading!r}; "
                f"audioReading requires {expected_audio_reading!r}"
            )

        field_matches = list(FIELD_RE.finditer(block))
        for string_match in STRING_RE.finditer(block):
            value = decode_swift_string(string_match.group(1))
            preceding_fields = [item for item in field_matches if item.start() < string_match.start()]
            field = preceding_fields[-1].group(1) if preceding_fields else "declaration"
            all_values.append((lesson_id, field, value))

    required_readings = {
        match.group(0)
        for _, _, value in all_values
        for match in JAPANESE_RUN_RE.finditer(value)
        if KANJI_RE.search(match.group(0)) is not None
    }
    actual_readings = set(authored_readings)
    if required_readings != actual_readings:
        missing = sorted(required_readings - actual_readings)
        unused = sorted(actual_readings - required_readings)
        raise ValueError(
            f"Authored Japanese audio reading mismatch; missing={missing}, unused={unused}"
        )

    entries: dict[str, dict[str, Any]] = {}
    japanese_catalog_string_count = 0

    def add(key: str, source: dict[str, str]) -> None:
        if not key:
            return
        spoken_text = spoken_text_for(key, authored_readings)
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
                source_reference(lesson_id, field, "fullDisplay"),
            )

        for run in runs:
            key = run.group(0)
            add(
                key,
                source_reference(lesson_id, field, "japaneseRun"),
            )

    for entry in entries.values():
        entry["sources"].sort(key=lambda source: (source["lessonID"], source["field"], source["kind"]))

    return (
        entries,
        sha256_bytes(source_bytes),
        readings_digest,
        japanese_catalog_string_count,
        len(authored_readings),
    )


def command_path(name: str) -> str:
    result = shutil.which(name)
    if result is None:
        raise RuntimeError(f"Required macOS tool not found: {name}")
    return result


class SupertonicSynthesizer:
    """One long-lived, reproducibly configured Supertonic inference session."""

    def __init__(self, *, voice: str, speed: float, steps: int) -> None:
        try:
            installed_version = metadata.version(SUPERTONIC_PACKAGE)
            import numpy as np
            from supertonic import TTS
            from supertonic.config import get_model_revision
        except (ImportError, metadata.PackageNotFoundError) as error:
            raise RuntimeError(
                "Supertonic audio dependencies are missing; run "
                "`uv venv .venv-audio --python 3.12 && "
                "uv pip install --python .venv-audio/bin/python "
                "-r Tools/audio-requirements.txt`, then invoke this script with "
                "`.venv-audio/bin/python`"
            ) from error

        if installed_version != SUPERTONIC_PACKAGE_VERSION:
            raise RuntimeError(
                f"Expected {SUPERTONIC_PACKAGE} {SUPERTONIC_PACKAGE_VERSION}, "
                f"found {installed_version}"
            )
        actual_revision = get_model_revision(SUPERTONIC_MODEL)
        if actual_revision != SUPERTONIC_MODEL_REVISION:
            raise RuntimeError(
                f"Expected {SUPERTONIC_MODEL} revision {SUPERTONIC_MODEL_REVISION}, "
                f"found {actual_revision}"
            )
        if not 5 <= steps <= 12:
            raise ValueError("Supertonic synthesis steps must be between 5 and 12")
        if not 0.7 <= speed <= 2.0:
            raise ValueError("Supertonic speech speed must be between 0.7 and 2.0")

        self._numpy = np
        self._tts = TTS(model=SUPERTONIC_MODEL)
        try:
            self._voice_style = self._tts.get_voice_style(voice)
        except (FileNotFoundError, ValueError) as error:
            raise RuntimeError(f"Supertonic voice {voice!r} is not available") from error
        self.voice = voice
        self.speed = speed
        self.steps = steps

    def synthesize_to_file(self, spoken_text: str, destination: Path) -> None:
        # Supertonic samples the initial latent from NumPy's global RNG. Reset
        # it for every clip so a clean rebuild produces byte-identical inputs.
        self._numpy.random.seed(SYNTHESIS_SEED)
        waveform, _ = self._tts.synthesize(
            text=spoken_text,
            voice_style=self._voice_style,
            total_steps=self.steps,
            speed=self.speed,
            lang=SUPERTONIC_LANGUAGE,
            verbose=False,
        )
        amplitude_threshold = 10 ** (TRIM_SILENCE_DECIBELS / 20)
        audible_samples = self._numpy.flatnonzero(
            self._numpy.max(self._numpy.abs(waveform), axis=0) >= amplitude_threshold
        )
        if audible_samples.size == 0:
            raise RuntimeError(f"Supertonic produced no audible speech for {spoken_text!r}")
        padding = round(TRIM_PADDING_SECONDS * self._tts.sample_rate)
        first_sample = max(0, int(audible_samples[0]) - padding)
        last_sample = min(waveform.shape[1], int(audible_samples[-1]) + padding + 1)
        self._tts.save_audio(waveform[:, first_sample:last_sample], str(destination))


def generate_clip(
    *,
    synthesizer: SupertonicSynthesizer,
    afconvert_path: str,
    spoken_text: str,
    destination: Path,
    temporary_directory: Path,
) -> None:
    # Last line of defence: never let the speech engine infer a kanji reading.
    validate_spoken_text(spoken_text, key=destination.name)
    raw_path = temporary_directory / f"{destination.stem}.wav"
    synthesizer.synthesize_to_file(spoken_text, raw_path)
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


def clip_filename(
    key: str,
    spoken_text: str,
    voice: str,
    speed: float,
    steps: int,
) -> str:
    identity = json.dumps(
        {
            "key": key,
            "spokenText": spoken_text,
            "synthesizer": SUPERTONIC_PACKAGE,
            "packageVersion": SUPERTONIC_PACKAGE_VERSION,
            "model": SUPERTONIC_MODEL,
            "modelRevision": SUPERTONIC_MODEL_REVISION,
            "language": SUPERTONIC_LANGUAGE,
            "voice": voice,
            "speed": speed,
            "steps": steps,
            "seed": SYNTHESIS_SEED,
            "trimSilenceDecibels": TRIM_SILENCE_DECIBELS,
            "trimPaddingSeconds": TRIM_PADDING_SECONDS,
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
    readings_digest: str,
    japanese_catalog_string_count: int,
    authored_reading_count: int,
    output_directory: Path,
    voice: str,
    speed: float,
    steps: int,
    force: bool,
) -> dict[str, Any]:
    afconvert_path = command_path("afconvert")
    synthesizer = SupertonicSynthesizer(voice=voice, speed=speed, steps=steps)

    output_directory.mkdir(parents=True, exist_ok=True)
    expected_files: set[str] = set()

    with tempfile.TemporaryDirectory(prefix="kanji-audio-") as temporary:
        temporary_directory = Path(temporary)
        for index, key in enumerate(sorted(entries), start=1):
            entry = entries[key]
            filename = clip_filename(key, entry["spokenText"], voice, speed, steps)
            expected_files.add(filename)
            destination = output_directory / filename
            if force or not destination.exists() or destination.stat().st_size < 1_000:
                print(f"[{index:03d}/{len(entries):03d}] {key} -> {entry['spokenText']}")
                generate_clip(
                    synthesizer=synthesizer,
                    afconvert_path=afconvert_path,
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
        filename = clip_filename(key, entry["spokenText"], voice, speed, steps)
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
        "authoredReadingsSHA256": readings_digest,
        "generator": {
            "script": "Tools/build_audio_library.py",
            "command": "python3 Tools/build_audio_library.py",
            "readings": "Tools/japanese_audio_readings.json",
            "synthesizer": SUPERTONIC_PACKAGE,
            "packageVersion": SUPERTONIC_PACKAGE_VERSION,
            "model": SUPERTONIC_MODEL,
            "modelRevision": SUPERTONIC_MODEL_REVISION,
            "language": SUPERTONIC_LANGUAGE,
            "steps": steps,
            "seed": SYNTHESIS_SEED,
            "trimSilenceDecibels": TRIM_SILENCE_DECIBELS,
            "trimPaddingSeconds": TRIM_PADDING_SECONDS,
            "converter": "macOS afconvert",
        },
        "voice": {"name": voice, "speed": speed},
        "encoding": {
            "container": "m4a",
            "codec": "AAC-LC",
            "bitRate": AAC_BIT_RATE,
            "channels": 1,
            "sampleRate": AAC_SAMPLE_RATE,
        },
        "audit": {
            "japaneseCatalogStringCount": japanese_catalog_string_count,
            "authoredKanjiReadingCount": authored_reading_count,
            "entryCount": len(rendered_entries),
            "totalAudioBytes": total_bytes,
        },
        "entries": rendered_entries,
    }


def verify_manifest(
    *,
    expected_entries: dict[str, dict[str, Any]],
    expected_source_digest: str,
    expected_readings_digest: str,
    expected_japanese_catalog_string_count: int,
    expected_authored_reading_count: int,
    expected_voice: str,
    expected_speed: float,
    expected_steps: int,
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
    if manifest.get("authoredReadingsSHA256") != expected_readings_digest:
        raise ValueError("Audio manifest is stale relative to the authored Japanese readings")
    if manifest.get("generator") != {
        "script": "Tools/build_audio_library.py",
        "command": "python3 Tools/build_audio_library.py",
        "readings": "Tools/japanese_audio_readings.json",
        "synthesizer": SUPERTONIC_PACKAGE,
        "packageVersion": SUPERTONIC_PACKAGE_VERSION,
        "model": SUPERTONIC_MODEL,
        "modelRevision": SUPERTONIC_MODEL_REVISION,
        "language": SUPERTONIC_LANGUAGE,
        "steps": expected_steps,
        "seed": SYNTHESIS_SEED,
        "trimSilenceDecibels": TRIM_SILENCE_DECIBELS,
        "trimPaddingSeconds": TRIM_PADDING_SECONDS,
        "converter": "macOS afconvert",
    }:
        raise ValueError("Audio manifest generator settings are unexpected")
    if manifest.get("voice") != {"name": expected_voice, "speed": expected_speed}:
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
        validate_spoken_text(actual.get("spokenText", ""), key=key)
        if actual.get("sources") != expected["sources"]:
            raise ValueError(f"Source audit mismatch for {key!r}")
        filename = actual.get("file", "")
        expected_filename = clip_filename(
            key,
            expected["spokenText"],
            expected_voice,
            expected_speed,
            expected_steps,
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
        "authoredKanjiReadingCount": expected_authored_reading_count,
        "entryCount": len(expected_entries),
        "totalAudioBytes": total_audio_bytes,
    }:
        raise ValueError("Audio manifest audit totals are stale")
    return manifest


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", type=Path, default=DEFAULT_CATALOG)
    parser.add_argument("--readings", type=Path, default=DEFAULT_READINGS)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--voice", default=DEFAULT_VOICE)
    parser.add_argument("--speed", type=float, default=DEFAULT_SPEED)
    parser.add_argument("--steps", type=int, default=DEFAULT_STEPS)
    parser.add_argument("--force", action="store_true", help="Regenerate clips even when present")
    parser.add_argument(
        "--verify-only",
        action="store_true",
        help="Audit the committed manifest and clips without synthesizing audio",
    )
    return parser.parse_args()


def main() -> int:
    arguments = parse_arguments()

    try:
        (
            entries,
            source_digest,
            readings_digest,
            japanese_catalog_string_count,
            authored_reading_count,
        ) = collect_entries(arguments.catalog, arguments.readings)
        if arguments.verify_only:
            manifest = verify_manifest(
                expected_entries=entries,
                expected_source_digest=source_digest,
                expected_readings_digest=readings_digest,
                expected_japanese_catalog_string_count=japanese_catalog_string_count,
                expected_authored_reading_count=authored_reading_count,
                expected_voice=arguments.voice,
                expected_speed=arguments.speed,
                expected_steps=arguments.steps,
                output_directory=arguments.output,
            )
        else:
            manifest = build_manifest(
                entries=entries,
                source_digest=source_digest,
                readings_digest=readings_digest,
                japanese_catalog_string_count=japanese_catalog_string_count,
                authored_reading_count=authored_reading_count,
                output_directory=arguments.output,
                voice=arguments.voice,
                speed=arguments.speed,
                steps=arguments.steps,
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
                expected_readings_digest=readings_digest,
                expected_japanese_catalog_string_count=japanese_catalog_string_count,
                expected_authored_reading_count=authored_reading_count,
                expected_voice=arguments.voice,
                expected_speed=arguments.speed,
                expected_steps=arguments.steps,
                output_directory=arguments.output,
            )
    except (OSError, RuntimeError, ValueError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    audit = manifest["audit"]
    print(
        f"Verified {audit['entryCount']} Japanese audio keys in "
        f"{audit['totalAudioBytes']:,} bytes "
        f"({audit['japaneseCatalogStringCount']} catalog strings, "
        f"{audit['authoredKanjiReadingCount']} authored kanji readings)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
