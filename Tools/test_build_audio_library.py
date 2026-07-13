#!/usr/bin/env python3
"""Regression tests for authored Japanese audio pronunciation enforcement."""

from __future__ import annotations

import json
from pathlib import Path
import sys
import tempfile
import unittest


sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_audio_library as audio  # noqa: E402


class JapaneseAudioReadingTests(unittest.TestCase):
    def setUp(self) -> None:
        self.payload = json.loads(audio.DEFAULT_READINGS.read_text(encoding="utf-8"))

    def readings_file(self, directory: str, readings: dict[str, str]) -> Path:
        path = Path(directory) / "readings.json"
        path.write_text(
            json.dumps({"schemaVersion": 1, "readings": readings}, ensure_ascii=False),
            encoding="utf-8",
        )
        return path

    def test_catalog_has_an_exact_authored_reading_set(self) -> None:
        entries, _, _, _, authored_count = audio.collect_entries(audio.DEFAULT_CATALOG)

        self.assertEqual(authored_count, 49)
        self.assertEqual(entries["日本"]["spokenText"], "にほん")
        self.assertEqual(entries["日本へ行く。"]["spokenText"], "にほんえいく。")
        self.assertEqual(entries["本を読む。"]["spokenText"], "ほんおよむ。")
        for key, entry in entries.items():
            self.assertIsNone(audio.KANJI_RE.search(entry["spokenText"]), key)

    def test_missing_authored_reading_is_fatal(self) -> None:
        readings = dict(self.payload["readings"])
        readings.pop("東口")
        with tempfile.TemporaryDirectory() as temporary:
            path = self.readings_file(temporary, readings)
            with self.assertRaisesRegex(ValueError, "missing=.*東口"):
                audio.collect_entries(audio.DEFAULT_CATALOG, path)

    def test_unused_authored_reading_is_fatal(self) -> None:
        readings = dict(self.payload["readings"])
        readings["未使用"] = "みしよう"
        with tempfile.TemporaryDirectory() as temporary:
            path = self.readings_file(temporary, readings)
            with self.assertRaisesRegex(ValueError, "unused=.*未使用"):
                audio.collect_entries(audio.DEFAULT_CATALOG, path)

    def test_lesson_word_must_match_its_taught_audio_reading(self) -> None:
        readings = dict(self.payload["readings"])
        readings["日本"] = "にっぽん"
        with tempfile.TemporaryDirectory() as temporary:
            path = self.readings_file(temporary, readings)
            with self.assertRaisesRegex(ValueError, "audioReading requires 'にほん'"):
                audio.collect_entries(audio.DEFAULT_CATALOG, path)

    def test_generate_clip_rejects_kanji_before_invoking_a_tool(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            with self.assertRaisesRegex(ValueError, "still contains kanji"):
                audio.generate_clip(
                    say_path="/tool-must-not-run",
                    afconvert_path="/tool-must-not-run",
                    voice="Kyoko",
                    rate=175,
                    spoken_text="日本",
                    destination=Path(temporary) / "unsafe.m4a",
                    temporary_directory=Path(temporary),
                )


if __name__ == "__main__":
    unittest.main()
