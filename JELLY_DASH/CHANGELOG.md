# Changelog

## [0.4.0] – 2026-12-09 — Phase 4: Monetization

### Added
- **AdsManager** autoload with an SDK-agnostic **AdsProvider** interface: `MockAdsProvider` (debug/PC/tests, full-screen "TEST AD" with a clear close button), `AdMobProvider` (talks to the AdMob plugin's native singleton dynamically — **not yet verified on a device**, see `docs/ADS.md`), and a no-ads provider.
- **Rewarded ads:** revive at Game Over (once per run, ≥30 m, Jelly respawns with obstacles ahead cleared, 3-2-1 countdown, 2 s invulnerability), double coins at Game Over (once per run), double daily reward. Offers only appear when an ad is loaded and are clearly labelled "Watch ad".
- **Interstitial ads** only at Game Over → Play Again / Home, with configurable frequency caps (≤1 per 3 runs, ≥120 s apart, not within 60 s of a rewarded ad, never in the first 2 runs of a session, never during gameplay).
- **Reward validation:** per-request tokens, reward only on confirmed completion, exactly one callback, idempotent coin grants keyed by the ad token; failures/no-fill/early close never pay.
- Consent step before ad loading (non-personalised until consent), "Ad privacy options" button in Settings → Privacy, updated privacy text.
- Google **test** unit IDs only; production IDs read from a git-ignored file in release builds.
- Load retries with back-off; audio muted while an ad is on screen.
- A revived run is counted once in stats (save ledger tracks per-run progress).

### Tests
- 66 tests / 2,600+ checks: frequency caps, ≤1 interstitial per 3 runs, revive/double rules, reward only on completion, stray/replayed callbacks ignored, early close pays nothing, idempotent ad grants, test-ID-only check, revive flow end-to-end, double coins once.

## [0.3.0] – 2026-12-09 — Phase 3: Content & Progression

### Added
- **4 new obstacle types** (8 obstacle categories in total): moving wall (rises/sinks, candy-cane hazard cap), floating platform (bobbing, with ground shadow), falling candy block (drops when Jelly gets close, telegraph shadow + "!" marker), rhythm spikes (pop up on a beat, red/green beat lights). Multi-layer and combined-motion patterns mix them with the Phase 1 set.
- Dynamic hazards are a **pure function of the player's position** relative to the pattern, so `PatternValidator` and the game see identical geometry at any speed. 12 new patterns (30 total), all proven passable.
- **5 worlds** — Jelly Land, Candy City, Magic Forest, Sweet Desert, Ice Kingdom — each with its own palette, scenery (lollipops / candy houses / glowing mushrooms / candy cacti / ice crystals), ambient particles (petals / confetti / fireflies / sand / snow), obstacle colours, signature obstacle and synthesized music loop (own tempo, key and mode). Unlocked by best distance (0 / 250 / 600 / 1000 / 1500 m); World select on Home.
- **Shop with 20 cosmetic skins** in 5 groups (Basic, Candy, Animal, Magic, Special): own colour, pattern, accessory and trail effect; live preview, price, owned/equipped state, unlock and select. No gameplay advantage is sold.
- **Daily reward**: 7-day repeating calendar, once per local day, missing days never resets progress, clock-rollback safe.
- **14 achievements** with progress bars, rewards and claim buttons; Home badges for claimable rewards.
- Lifetime stats (runs, distance, pickups, patterns, best combo, daily claims, coins spent).
- Game Over notices for newly unlocked worlds and claimable achievements.
- Save format **v2** with migration from v1, validation of every new field, and an idempotent reward-grant ledger (daily, achievements, later ads).

### Tests
- 56 tests / 2,566 checks: dynamic hazard geometry, impossible dynamic patterns rejected, every world has ≥3 patterns per tier, shop/daily/achievement/world rules, v1→v2 migration, dynamic key families in translations.

## [0.2.0] – 2026-12-09 — Phase 2: Visual Polish

### Added
- **Animated splash screen** (Jelly drops in, squashes, logo + slogan pop in; tap to skip) after the static boot splash.
- **App icon set** rasterised from the vector master by `tools/export_icons.gd`: launcher 48–512 px, Android adaptive foreground/background (432 px, ground on the background layer so masks never cut it), iOS 76–180 px + 1024 App Store, Google Play 512. Wired into the Android and iOS export presets.
- **Logo PNGs** (`assets/logos/logo_jelly_dash.png`, `logo_wordmark.png`, transparent) rendered by `tools/render_brand.gd`.
- **Combo system:** coins and cleared patterns chained within 2.2 s build a combo (+1 score per link, capped at +10); "COMBO xN" counter on the HUD from x3.
- **Distance milestones:** every 250 m pays +5 coins (saved through the idempotent ledger) with a banner.
- New SFX: combo, milestone, unlock, purchase, reward, error.

### Fixed
- Candy-wheel swirl wedges could self-intersect while spinning ("triangulation failed" errors in long runs). Wedges are now built from two parallel spiral edges.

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
