# Kanji Expedition

Kanji Expedition is an iOS 17+ SwiftUI learning game built around practical goals: JLPT progress, manga reading, and travel in Japan. A one-choice onboarding route sets the first material a learner sees; it can be changed later in Route settings. The playable Station District teaches sixteen practical kanji through sound, guided handwriting, recognition, and context, then turns each result into visible route and mastery progress.

## The playable loop

1. **Briefing** — reveal meaning, readings, and why this kanji matters.
2. **Listen** — hear clear Japanese pronunciation and identify the matching reading.
3. **Write** — draw every stroke in order with live shape and direction scoring. The guide can complete a stroke, so support never becomes a dead end.
4. **Use** — solve a practical context challenge.
5. **Automatic stamp** — the final answer immediately records XP, mastery growth, route progress, a review date, and a passport stamp. The learner returns to the district automatically, with an accessible “Continue now” escape hatch.

The reward model favors independent recall over guided completion. Difficulty can scale along four independent axes: less visual guidance, closer audio distractors, richer compounds/context, and longer intervals before review. The system records audio, writing, recognition, and context mastery separately so future sessions can target the weakest skill instead of repeating a generic lesson.

## Product structure

- **Expedition:** the daily session and visible district route.
- **Passport:** the kanji collection and per-character mastery state.
- **Route:** a single onboarding choice—JLPT, manga, or exploring Japan—plus one compact setting to change it later.
- **Persistence:** SwiftData models for player progress, kanji mastery, and practice attempts.
- **Audio:** 146 bundled mono AAC clips generated with the compact Supertonic 3 model's F1 voice and played from local files through `AVAudioPlayer`. Every visible Japanese glyph, reading, sentence, answer, and inline teaching token is tappable; playback needs no network connection or runtime speech synthesis, and the generation model is not shipped in the app. Kanji-bearing clips use human-authored phonetic kana, so compounds such as `日本`, `入口`, `電車`, and `三時` never depend on the speech engine choosing a reading.
- **Drawing:** normalized stroke templates, resampling, distance scoring, and direction penalties. First encounters trace with guidance; returning kanji shift to recall writing and reveal help only when needed.
- **Offline reference library:** 2,136 Jōyō kanji records derived from KANJIDIC2 plus a 2.8 MB, indexed KanjiVG-derived stroke database covering 22,366 ordered strokes. The original SVG corpus remains in the repository for reproducible builds but is excluded from the app bundle.
- **Accessibility:** VoiceOver labels, 44-point controls, Reduce Motion handling, and a non-gesture guided-writing path.

The visual system is documented in [`.interface-design/system.md`](.interface-design/system.md). The broader product architecture is in [`Design/Kanji-Expedition-System-Design.docx`](Design/Kanji-Expedition-System-Design.docx).

## Run it

Open [`KanjiExpedition.xcodeproj`](KanjiExpedition.xcodeproj), select the `KanjiExpedition` scheme, and run on an iPhone simulator.

From the command line:

```sh
xcodebuild -project KanjiExpedition.xcodeproj \
  -scheme KanjiExpedition \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

The project is generated from [`project.yml`](project.yml) with XcodeGen. Debug launch arguments `--skip-onboarding`, `--start-lesson`, `--lesson-id=<catalog-id>`, `--lesson-step=0...4`, `--writing-mastery=0...1`, and `--section=passport|goals` open specific states for visual QA. Source data acknowledgements are in [`ATTRIBUTIONS.md`](ATTRIBUTIONS.md).

## Offline data build

The app ships generated data, not live API calls. The build scripts keep upstream source material out of the runtime path:

```sh
python3 Tools/build_kanji_reference.py <path-to-kanjidic2.xml>
python3 Tools/package_kanjivg.py <path-to-kanjivg-main.zip>
python3 Tools/build_stroke_library.py
uv venv .venv-audio --python 3.12
uv pip install --python .venv-audio/bin/python -r Tools/audio-requirements.txt
.venv-audio/bin/python Tools/build_audio_library.py
```

`build_stroke_library.py` validates the KanjiVG path structure, preserves its ordered stroke centre lines, and produces the binary the iOS app reads lazily. `build_audio_library.py` audits every Japanese-bearing catalog field, creates deterministically named local AAC files with pinned Supertonic package/model revisions and a fixed synthesis seed, and writes a manifest with the spoken form, source field, size, and SHA-256 for every clip. Kanji-bearing synthesis text comes from [`Tools/japanese_audio_readings.json`](Tools/japanese_audio_readings.json); its values are phonetic kana, including pronounced particle forms such as `わ` and `え`. Generation fails if a required reading is missing, a stale reading is unused, or any kanji reaches the speech engine. Run the builder with `--verify-only` to validate the checked-in mapping and audio without installing or loading Supertonic. See [`KanjiExpedition/Resources/ReferenceData/ATTRIBUTIONS.md`](KanjiExpedition/Resources/ReferenceData/ATTRIBUTIONS.md) for the required mobile-app source and licence acknowledgements.

## Next content increment

Keep the interaction system stable and expand authored encounters first: grow the validated sixteen-kanji catalog to a curated 25-kanji Station District pack, then build compound-word encounters and a district boss that tests transfer without guides. Human-recorded audio can later replace selected generated clips without changing the file-backed player or UI controls. Adaptive session composition, offline reference data, and performance-based review spacing are already active.
