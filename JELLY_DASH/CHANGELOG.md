# Changelog

## [Unreleased] — Global leaderboard (Google Play Games), switched off until IDs exist

> Code and tests are done. The feature stays **off** in builds until the Play Games *Game ID* and *Leaderboard ID* are created in Play Console (steps in `docs/ONLINE_LEADERBOARD.md`); without them the Records board looks exactly like 0.8.0. Sign-in, score upload and loading the board **have not been tried against real Google servers or on a device** yet.

### Added
- `OnlineScores` autoload + `OnlineProvider` interface: `PlayGamesProvider` (talks to the GodotPlayGameServices Android singleton directly), `MockOnlineProvider` (tests/screenshots). Config `data/config/online_config.json` (`provider`, `leaderboard_id`, `top_count`).
- Records board: tabs **This device / Global** (tabs only appear when the global board is available). Global tab: sign-in button, loading / failed (retry) / empty states, top 10 all-time public scores with medals, the player's own rank even outside the top, "Open in Google Play" (Google's own leaderboard screen). Names come from Play Games profiles; the in-game name is never uploaded.
- Score upload: local best right after sign-in, then every run that beats it (Google keeps each player's best). Loads time out after 15 s.
- `addons/GodotPlayGameServices` v3.4.0 (MIT) — plugin files added but **not enabled** (enabling it with an empty Game ID breaks the Gradle build). A build with the plugin enabled and a dummy Game ID was made in a scratch copy: APK built and signed, manifest has `com.google.android.gms.games.APP_ID` and the plugin entry, tests pass.
- 13 new strings (vi/en). Privacy policy section 2b (Google Play Games); Data safety note; release checklist item; `docs/ONLINE_LEADERBOARD.md`.

### Tests
- `test_online.gd` (off without Play Games, Play Games JSON parsing incl. junk and failure, sign-in refused/accepted, best submitted on sign-in, only better runs submitted, board load, failed load), `test_records_global_tab` (tabs hidden when off; sign-in button, top 10 + own rank outside the top, fits 1280×720 in vi/en, no raw keys). 99 tests / 3,305 checks + 185 UI checks, 0 failed.

## [0.8.0] – 2026-12-10 — Player name above Jelly + Records board

> Not released. Tested automatically and with screenshots; **not yet run on a physical device** (on-screen keyboard behaviour in particular).

### Added
- **Player name**: optional display name (max 12 characters, Vietnamese marks kept; spaces trimmed/collapsed, control and zero-width characters removed) shown in a small candy tag (white pill, pink rim, heart, tail) above Jelly — on Home and during runs, placed above each skin's hat/ears (`JellyView.head_top()`), following the bounce but not the tilt. `NameTag` node, `NamePanel` (text box, *Random* cute-name button per language, live preview, Save). Opened by tapping the tag on Home ("+ Add name" when empty) or *Change name* on the Records board; asked **once** automatically after the first finished run. The panel lifts the text box above the on-screen keyboard.
- **Records board** (`RecordsPanel`, new podium button on Home): the 10 best runs on this device — gold/silver/bronze medals, name at the time of the run, world, distance, date, score; the last run is highlighted. Game Over shows "On the Records board: rank #N!" for ranks 2–10 (rank 1 already shows the *New best* ribbon). A revived run is listed once with its final score. Swipe-scrollable.
- Save: `player_name`, `name_prompted`, `top_scores` (validated and capped on load; tampered entries repaired or dropped). Old saves load with an empty name and board.
- 15 new strings (vi/en).

### Privacy
- Name and records stay in the local save, never sent anywhere (not to ads). Privacy policy (md + html) and Data safety notes updated. There is no online leaderboard.

### Changed
- Version 0.8.0 / code 12.

### Tests
- `test_player_name_is_cleaned`, `test_records_board_top10` (order, cap 10, zero score ignored, below-10th ignored, revive counted once, old entries keep their name, tampered data), `test_name_tag_and_records` (Home tag + placeholder, prompt once after the first run, panel preview/dice/save, 10-row board fits 1280×720 in both languages with no raw keys, tag above the player's head in a run). 95 tests / 3,220 checks + 163 UI checks, 0 failed.

## [0.7.4] – 2026-12-10 — Page arrows on horizontal lists

> Not released. Tested automatically; **not yet run on a physical device.**

### Added
- Round ‹ › arrows at the edges of horizontal lists (world select, shop skin tiles) while more items are hidden in that direction; a tap on an arrow scrolls one page (80% of the visible width) smoothly and never selects the card under it. They make it clear there are more maps/skins and give a way to reach them besides swiping.

### Checked
- Shop swipe (already added in 0.7.3) re-checked with real touch events at the phone's aspect ratio (2340×1080 window → 1560×720 view): the seasonal group (8 skins) scrolls on swipe. The other groups have 4 skins and fit without scrolling.

### Changed
- Version 0.7.4 / code 11.

### Tests
- World list: arrows only where there is more to see, arrow tap pages and chooses nothing. New `test_shop_tiles_swipe_and_page`. 92 tests / 3,098 checks + 115 UI checks, 0 failed.

## [0.7.3] – 2026-12-10 — Swipe to scroll lists on phones

> Not released. Tested automatically (including real touch events sent through the engine); **not yet run on a physical device.**

### Fixed
- **World select could not be swiped on phones**, so maps past the first few could not be reached: every world card is a button, the button took the touch, and the list under it never saw the drag (the scrollbar alone is too thin to grab with a finger). New `TouchScroller` overlay (`scripts/ui/touch_scroller.gd`) sits on top of a list and decides per touch: moved more than 14 px → swipe the list (with a short fling); lifted without moving → tap the card under the finger. Mouse wheel still scrolls on desktop.
- Same overlay on the other scrolling lists: shop skin tiles, event rewards, achievements.

### Changed
- Version 0.7.3 / code 10.

### Tests
- `test_world_list_swipes_and_taps` (swipe scrolls and chooses nothing, swipe back clamps at the start, a small wobble still counts as a tap and chooses the card under it, the wheel scrolls, the overlay covers the whole list) and `test_all_scroll_lists_are_swipeable`. Also checked by hand with real `InputEventScreenTouch`/`ScreenDrag` events through the viewport under Xvfb: swipe scrolled 356 px with no pick, tap picked exactly one world. 91 tests / 3,088 checks + 105 UI checks, 0 failed.

## [0.7.2] – 2026-12-10 — Running event first in world select

### Changed
- World select: seasonal worlds whose event is open right now are shown **first**, so a running event (e.g. Merry Christmas in December) is visible without scrolling; regular worlds follow in their usual order, and seasonal worlds that are not open yet (with their opening date) stay at the end. The selected world is still scrolled into view.
- Version 0.7.2 / code 9.

### Tests
- `test_world_select_puts_open_event_first` (in season and out of season). 89 tests / 3,075 checks + 92 UI checks, 0 failed.

## [0.7.1] – 2026-12-10 — Fix: release build closing on phones

> Not released. The fix was confirmed by the user on a Galaxy S26 Ultra (diagnostic build 0.7.0-diagC).

### Fixed
- **Release builds closed by themselves on Android** (0.6.0 and 0.7.0; debug builds were fine) when choosing a world or a few seconds into a run. AdMob was ruled out with two diagnostic builds (one without the plugin still crashed). The only multithreaded code in the game — world music synthesised on a `WorkerThreadPool` task, started on world switches — was removed: the 7 music loops are now rendered ahead of time by `tools/render_music.gd` into `assets/audio/music/<world>.wav` (16-bit PCM, forward loop, same sound as before) and loaded on demand. The diagnostic build with this change no longer crashes on the device. The exact faulting line was not captured (no device log), so the root cause is very likely, not proven, to be that thread.
- Debug export preset now declares INTERNET and ACCESS_NETWORK_STATE itself, like the release presets (before, debug APKs only got them through the AdMob plugin's manifest).

### Added
- `CrashTrail` autoload (off by default; project setting `jelly_dash/diagnostics/crash_trail`): flushed breadcrumb log of key game steps; after an abrupt end, Home shows the last steps once for a tester to screenshot. Local only, no personal data.
- `tests/unit/test_audio.gd`: music files exist and loop, no threads, crash trail off by default.

### Changed
- Version 0.7.1 / code 8. APK about 5 MB larger (uncompressed music; can move to QOA compression later).

## [0.7.0] – 2026-12-09 — Seasonal worlds: Merry Christmas + Vietnamese Lunar New Year

> Not released. Tested automatically and with screenshots only; **not yet run on a physical device.**

### Added
- **2 seasonal worlds (7 in total)**, open only during their event and sharing the existing gameplay, physics and hitboxes (only the look changes):
  - **Merry Christmas** (`merry_christmas`): snowy mountains, ice castle, gingerbread-style houses with warm windows, decorated pines, blinking string lights, snowfall in two depths (small far flakes + large soft near flakes, round so they are never confused with the collectible snowflake; always behind Jelly and hazards), night sky with twinkling stars.
  - **Tết Nguyên Đán / Vietnamese Lunar New Year** (`tet`): Vietnamese village with tiled roofs, bamboo, the national flag (cờ đỏ sao vàng: 2:3 red field, centred five-pointed yellow star with one point up, star radius 1/5 of the length) waving on every house ridge and on both village-gate pillars, a gate with "Chúc Mừng Năm Mới", real Vietnamese câu đối ("An Khang Thịnh Vượng", "Vạn Sự Như Ý"), mai and đào trees, kumquat trees with lì xì, bánh chưng, bánh tét, mâm ngũ quả, swaying red lanterns, swallows, falling petals and sky fireworks at milestones.
- **Seasonal obstacle looks** drawn over the unchanged hitboxes: ice spikes, frost vent, snowball, gift box / snowman, candy-cane barrier, ice platform, falling icicle, icicle ledge (Christmas); mai/đào flower pots, watermelon, Tết gift tower, bamboo basket wall, lucky-envelope platform, lantern lowered on a rope, Spring Gate "Mừng Xuân" (Tết).
- **Event collectibles** replace 40% of coins in a seasonal world (configurable): snowflake, star, candy cane, golden bell / lucky envelope, golden coin, mai blossom, đào blossom, spring star — each with its own sound and burst.
- **SeasonalEventManager** (autoload `SeasonalEvents`) + `EventCalendar`, all data-driven from `data/events/events.json`: global and per-event switches, `free_play` for testing, yearly windows (crossing New Year supported) and dated ranges per year (Tết 2026–2030), item share, missions and rewards. Missions reset every season; **owned rewards are kept forever** (a duplicate skin pays coins); finished-but-unclaimed missions are auto-claimed on a new season.
- **Offline clock sanity check**: remembers the last time seen; if the device clock moves back more than 36 h, an event only counts as open if it was also open at the remembered time. This is a basic sanity check, not anti-cheat (moving the clock forward offline cannot be detected).
- **Rewards**: 8 event skins (Santa, Reindeer, Cozy Scarf; Red / Yellow Áo Dài, Khăn Đóng, Hoa Mai, Hoa Đào), 2 trails, 2 Home decorations (Christmas garland and tree; Tết mai branch, lanterns, kumquat, bánh chưng). Event skins cannot be bought — the shop shows them as "Event reward".
- **UI**: world select is a horizontal scroller of 7 cards (preview, name, representative Jelly, lock state, "Seasonal event" ribbon, opening date or days left); new **Seasonal events** panel (tabs per event, item counts, missions with progress and reward preview, claim, equip cosmetics); event button with a notification dot on Home; event item counter in the HUD; Tết greetings when picking up lucky envelopes.
- **Audio** (synthesized, original): bell and pluck instruments, a pentatonic mode, Christmas music with bells and shaker, Tết music with drum and woodblock; new SFX (snowflake, star chime, gift pop, bell, jingle, snow step, envelope, Tết coin, petal, firework, swallow, drum).
- ~55 new translation keys (vi/en).

### Performance
- Live seasonal effects (lights, stars, flags, lanterns, swallows, fireworks) are sent as **one triangle array per frame** (`DrawKit.batch_begin/batch_end`): Christmas ~660 → ~280 draw calls, Tết ~750 → ~360–480 (varies with obstacles on screen), versus ~220 in the original worlds.

### Tests
- `tests/unit/test_seasonal_events.gd` (10 tests): calendar, switches, missions/rewards, new season keeps rewards, auto-claim, clock rollback, save sanitising, item share, world completeness, game integration.
- UI-fit test now also covers the events panel and fails if any visible label shows a raw translation key.
- 85 tests / 3,028 checks + 92 UI-fit checks, 0 failed.

### Not done / known limits
- "Spring Festival Cart" obstacle from the brief was not implemented (Tết has 7 other signature obstacles).
- Not run on a physical device; draw-call numbers come from software GL under Xvfb.

## [0.6.0] – 2026-12-09 — Godot 4.5.1 + AdMob integration

### Changed
- **Engine upgraded from Godot 4.3 to 4.5.1** (required by the AdMob plugin). No code changes were needed; `.uid` files added as Godot 4.4+ expects. Version 0.6.0 / code 6.
- All Android presets use **Gradle build** with compressed native libraries; new preset **"Android Play (AAB)"** for Google Play.
- Android build template (`android/`) and the plugin's Android binaries are git-ignored and installed by the editor.

### Added
- **Poing Studios godot-admob-plugin v5.1.0** (MIT) vendored in `addons/admob/` (without its C# sources and AI-assistant files) and enabled.
- `AdMobProvider` rewritten against the plugin's real GDScript API (`MobileAds`, `RewardedAdLoader`/`RewardedAd`, `InterstitialAdLoader`/`InterstitialAd`, `OnUserEarnedRewardListener`, UMP consent + privacy options form). The previous version targeted a singleton API the plugin does not have and would never have shown ads.
- Ads limited to content rating PG. A late "reward earned" callback (after "dismissed") is still honoured within 0.5 s; stray rewards are ignored.
- Release builds log a warning when they would show Google test ads (no `ads_production.json`).
- Real AdMob **App ID for Android** set in Project Settings (`[admob]`); ad units stay on Google's test IDs until `ads_production.json` is provided.

### Tests
- `tests/unit/test_admob_provider.gd` (7 tests) drives the provider through the plugin's official desktop mocks. 75 tests / 2,679 checks + 48 UI-fit checks, 0 failed.

### Verified builds
- Debug APK, release APK (59 MB) and AAB built with Gradle, signed with a test key and verified; manifest contains the real AdMob Android App ID and plugin entries. **Not yet run on a physical device.**

## [0.5.0] – 2026-12-09 — Phase 5: Mobile Release preparation

> Not released: no store submission or review has happened. See `docs/RELEASE_CHECKLIST.md` for what still needs a real device, macOS or store accounts.

### Performance
- Parallax background layers (sky, clouds, hills, scenery, bushes, ground) are now **baked once into textures** at the screen's real resolution (SubViewport, re-baked only on world/size change) and scrolled as sprites: **~7,500–9,800 → ~220 draw calls per frame** (≈14 → 43 FPS on CPU-emulated GL).
- `tools/benchmark.gd` (logic cost per frame, node/object counts per world) and `tools/render_stats.gd` (FPS + draw calls per world).

### Release
- New **"Android Release"** export preset: versionName 0.5.0 / versionCode 5, INTERNET + ACCESS_NETWORK_STATE for ads, keystore taken from `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables (no secrets in the repo). A release APK was built and verified with a throwaway test key.
- iOS preset version 0.5.0 / build 5; project version 0.5.0.
- `docs/` is excluded from exported builds (screenshots were being packed into the APK).

### Store & legal
- `docs/STORE_LISTING.md`: vi/en title, subtitle, short & full descriptions, keywords (length-checked), release notes, content-rating answers, target-audience recommendation, Data safety / App Privacy draft.
- `docs/PRIVACY_POLICY.md` + `docs/privacy_policy.html` (bilingual, AdMob disclosure; publisher name and contact e-mail to be filled in).
- Store screenshots 1920×1080 (vi + en) and a 1024×500 feature graphic in `docs/store/`.
- `docs/RELEASE_CHECKLIST.md`: done vs. to-do for testing, Android, iOS, ads, listing and rollout.

### Fixed
- Shop panel overflowed the screen in Vietnamese (1,281 px card on a 1,280 px screen) because of the five long group tabs. Tabs now use compact padding (`CandyButton.compact`).

### Tests
- `tests/integration/test_ui_fit.gd`: every modal (Settings, Shop in all 5 groups, Daily, Achievements, Worlds, Pause, Game Over with ad offers) fits 1280×720 in vi and en. Widths are checked headless; heights are checked under Xvfb, which `tools/run_tests.sh` runs automatically when available (headless font metrics are inflated).
- 68 tests / 2,659 checks headless + 48 UI-fit checks with real font metrics, 0 failed.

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
