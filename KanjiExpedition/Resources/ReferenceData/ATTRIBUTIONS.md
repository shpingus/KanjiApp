# Offline Japanese reference data

## KANJIDIC2

This app's bundled kanji metadata is derived from KANJIDIC2, maintained by the Electronic Dictionary Research and Development Group (EDRDG). KANJIDIC2 is licensed under CC BY-SA 4.0. Source: https://www.edrdg.org/wiki/index.php/KANJIDIC_Project

## KanjiVG

The bundled, packed stroke centre-line library is derived from KanjiVG, copyright Ulrich Apel and contributors, licensed under CC BY-SA 3.0. It preserves ordered drawing paths for the app's handwriting guides while excluding the source SVG corpus from the application bundle. Source: https://github.com/KanjiVG/kanjivg

## Update policy

Kanji metadata is generated through `Tools/build_kanji_reference.py`; handwriting paths are generated through `Tools/package_kanjivg.py` followed by `Tools/build_stroke_library.py`. Updates must preserve these credits, link to the source licences, and retain version information in the generated output.
