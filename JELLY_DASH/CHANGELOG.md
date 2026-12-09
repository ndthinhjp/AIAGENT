# Changelog

## [0.1.0] – 2026-12-09 — Phase 1: Playable MVP

### Added
- Godot 4.3 project (GL Compatibility, landscape, stretch `canvas_items`/`expand`, safe-area aware UI).
- **Gameplay:** auto-run; hold-to-jump with sustained lift; release-to-fall with heavier fall gravity; max height cap; bounded air time; coyote time; jump buffering; delta-time physics (tested at 30/60/120 fps).
- **Obstacles:** candy spikes (1–3 tiles), rolling candy wheel, hanging wafer ceiling, gumdrop pillar — each with own art, appear animation and catalog-driven collision shapes.
- **18 hand-authored patterns** across 5 difficulty tiers, all proven passable by `PatternValidator` with a 6 px fairness margin.
- **Difficulty curve:** Tutorial 0–20 s, Easy 20–45 s, Normal 45–90 s, Hard 90–150 s, Expert 150 s+, smoothly blended, capped.
- **Score system:** distance + coins ×5 + cleared patterns ×10; Best score; coin total; distance.
- **Screens:** Home, HUD, Pause (3-2-1 resume countdown), Game Over (mood-matched Jelly, NEW BEST, stat tiles), Settings (Music / Sound / Vibration / Language / Privacy), first-run Tutorial (hold / release, skippable).
- **Bilingual vi/en** through `LanguageManager` + translation keys, device-language detection, live switching.
- **Save system:** versioned, validated, atomic with backup, idempotent coin ledger.
- **Audio:** synthesized SFX (jump, land, coin, hit, click, game over, new best, countdown) + procedural music loop; separate Music / Sound buses; haptics.
- **Design System:** `DesignTokens`, generated Theme, candy buttons, toggles, vector icon set, logo wordmark, app icon (SVG).
- **Tests:** 40 automated tests / 2,093 checks (unit, localization, gameplay, integration) + parse gate; screenshot tool for UI review.
- **Exports:** Android debug APK preset (no Gradle), Web preset, iOS preset (project-only).

### Fixed (found during Phase 1 QA)
- A tap shorter than one physics frame was lost (release cleared the jump buffer).
- Tapping the Pause button also triggered a jump on touch devices (raw touch events bypass GUI).
- Theme did not reach Controls under CanvasLayers (Godot 4 theme propagation) — theme now installed globally.
- Buttons collapsed to zero size (native Button ignores script `_get_minimum_size`).
- Ceiling icing polygon produced triangulation errors (duplicate vertices).
- Settings / Game Over cards overflowed 720p screens — redesigned for landscape.
