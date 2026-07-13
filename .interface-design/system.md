# Kanji Expedition interface system

## Direction

Intent: a busy adult learner opens the app for five to ten minutes and should feel that Japan is becoming readable. The interface is a premium field journal, not a flashcard dashboard or combat game.

Onboarding: ask one question only—why this learner wants Japanese—and turn it into a visible route. Never present a slider matrix during first use. Route changes belong in a small settings surface, not the learning loop.

Domain: station stamps, rail maps, manga gutters, furigana, noren curtains, travel journals, exam booklets, shop labels, brush ink.

Signature: Comprehension Reveal. Unknown Japanese is shown as quiet ghost ink; learned text resolves into crisp ink and receives a vermilion stamp. It appears on the expedition map, lesson feedback, drawing canvas, passport, and completion screen.

Reject:
- card-grid dashboard -> illustrated daily route with one dominant action;
- hearts/energy punishment -> clue-assisted detours and durable mastery;
- generic fantasy combat -> real reading situations and original manga-like micro-scenes.

## Visual system

- Palette: washi paper, sumi ink, deep indigo, vermilion stamp ink, muted matcha, aged brass.
- Color rule: indigo structures the interface; vermilion is reserved for the primary action, stamps, and earned progress; matcha is success only.
- Depth: surface color shifts and hairline ink borders. No floating-card shadow stack or decorative gradients.
- Surfaces: paper base -> warm raised paper -> indigo inverse surface -> vermilion stamp overlay.
- Typography: serif display voice for chapter titles and kanji specimens; system sans for controls and explanations; rounded monospaced numerals for progress where useful.
- Spacing: 8-point base. Major sections 32, card padding 20 or 24, controls 12 or 16.
- Radius: 12 controls, 20 cards, 28 immersive lesson panels.
- Motion: 180-350 ms smooth transitions, route-line draw, ink reveal, and automatic stamp reveal. Reduce Motion replaces travel with opacity changes and keeps an explicit continue control.

## Reusable patterns

- `InkCard`: raised-paper surface with one-pixel ink-soft border.
- `VermilionButtonStyle`: full-width primary action with restrained pressed scaling.
- `MasterySeal`: four-segment skill progress represented as an inked seal.
- `RouteNode`: numbered district stop with locked/current/complete state.
- `QuestHeader`: step progress, clue balance, and close action.
- `ComprehensionReveal`: ghost Japanese resolving to readable ink.
- `Route choice`: exactly three large, narrative choices; the chosen route is saved immediately and a compact Route settings screen can revise it.
- `Writing practice`: first encounters use numbered tracing; returning kanji begin in recall mode and reveal the next stroke only on demand or after a miss.
- `Automatic stamp`: the final challenge commits progress before the completion screen appears; no “press the stamp” confirmation step.
