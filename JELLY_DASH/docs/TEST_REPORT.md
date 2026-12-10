# JELLY DASH – Test Report (0.7.1)

Ngày: 2026-12-09 · Engine: Godot 4.5.1-stable (0.6.0 trở đi; 0.5.0 trở về trước: 4.3-stable) · Môi trường: Linux headless + Xvfb (Chromium cho bản Web)

## 0g. Chưa phát hành — Bảng xếp hạng toàn cầu (Google Play Games)

- Tự động: 99 tests / 3.305 checks + 185 UI checks, 0 lỗi (luồng đăng nhập/gửi điểm/tải bảng bằng provider giả lập, phân tích JSON của plugin kể cả dữ liệu hỏng, giao diện tab Toàn cầu cả hai ngôn ngữ).
- Build thử trên bản sao dự án, bật plugin với Game ID giả: APK build + ký OK, manifest có `games.APP_ID` và plugin `GodotPlayGameServices`, lớp Kotlin của plugin có trong dex; bộ test vẫn qua (trừ đúng một check về ID rỗng, đã sửa để không phụ thuộc ID).
- **Chưa thử**: đăng nhập, gửi điểm, tải bảng với máy chủ Google thật — cần Game ID/Leaderboard ID thật, tài khoản tester và điện thoại.

## 0f. 0.8.0 — Tên người chơi + bảng Kỷ lục

- Tự động: 95 tests / 3.220 checks + 163 UI checks, 0 lỗi. Mới: làm sạch tên (khoảng trắng, ký tự điều khiển/zero-width, giới hạn 12, giữ dấu tiếng Việt), bảng top 10 (thứ tự, giới hạn, bỏ điểm 0, bỏ lượt dưới hạng 10, hồi sinh chỉ một dòng, đổi tên không sửa lượt cũ, dữ liệu bị sửa tay), giao diện (thẻ tên Home, hỏi tên một lần sau lượt đầu, bảng đặt tên, bảng Kỷ lục 10 dòng vừa khung 1280×720 cả hai ngôn ngữ, thẻ tên nằm trên đầu nhân vật khi chạy).
- Ảnh chụp render thật (tỉ lệ màn hình điện thoại 1560×720): `docs/screenshots/24_name_home_vi.png`, `25_name_panel_vi.png`, `26_records_vi.png`, `27_name_run_vi.png`.
- **Chưa thử trên điện thoại thật**, đặc biệt bàn phím ảo (gõ tiếng Việt có dấu, ô nhập được đẩy lên trên bàn phím).

## 0e. 0.7.4 — Mũi tên lật trang (chọn map, cửa hàng)

- Thêm mũi tên ‹ › ở mép danh sách ngang khi còn mục bị khuất; chạm để lật một trang, không chọn nhầm thẻ.
- Kiểm tra lại vuốt trong cửa hàng bằng sự kiện chạm thật ở tỉ lệ màn hình điện thoại (cửa sổ 2340×1080): nhóm Lễ hội (8 skin) cuộn được; các nhóm khác có 4 skin, vừa khung, không cần cuộn.
- Tự động: 92 tests / 3.098 checks + 115 UI checks, 0 lỗi. **Chưa thử trên điện thoại thật.**

## 0d. 0.7.3 — Vuốt để cuộn danh sách trên điện thoại

- Lỗi: trên điện thoại không kéo được danh sách chọn map (thẻ map là nút, nút "nuốt" cú chạm nên danh sách không nhận thao tác kéo; thanh cuộn quá mảnh).
- Sửa: lớp phủ `TouchScroller` trên danh sách — kéo > 14 px là cuộn (có quán tính), chạm rồi nhả tại chỗ là chọn thẻ dưới ngón tay. Áp dụng cho chọn map, shop, sự kiện, thành tựu.
- Kiểm thử tự động: `test_world_list_swipes_and_taps`, `test_all_scroll_lists_are_swipeable` — 91 tests / 3.088 checks + 105 UI checks, 0 lỗi.
- Kiểm thử thủ công bằng sự kiện chạm thật (`InputEventScreenTouch`/`ScreenDrag`) qua viewport dưới Xvfb: vuốt cuộn 356 px không chọn nhầm; chạm chọn đúng 1 map. Lần thử đầu phát hiện lớp phủ có kích thước 0 (container đặt lại kích thước) — đã sửa và thêm check.
- **Chưa thử trên điện thoại thật.**

## 0c. 0.7.1 — Lỗi bản release bị đóng trên điện thoại

| Bước | Kết quả |
|---|---|
| Triệu chứng | APK release 0.6.0/0.7.0 bị đóng trên Galaxy S26 Ultra và một máy HyperOS; APK debug 0.6.0 chạy bình thường |
| Phân tích APK | App ID AdMob, thư viện native (căn lề 16 KB), AAR plugin, quyền — đều đúng và giống nhau giữa debug/release |
| Bản chẩn đoán A (không có AdMob) | vẫn đóng sau vài giây chơi → loại trừ AdMob |
| Bản chẩn đoán B (plugin có, không khởi tạo quảng cáo) | đóng khi bấm chọn map |
| Tái hiện trên máy chủ | bản Linux release + bot (chọn 3 map, chơi, thua, chơi lại; 2400×1080; âm thanh thật qua PulseAudio): không lỗi — lỗi chỉ xuất hiện trên ARM/Android |
| Sửa | bỏ luồng WorkerThreadPool tổng hợp nhạc (đoạn code đa luồng duy nhất), nhạc dựng sẵn thành file |
| Bản chẩn đoán C (đầy đủ + sửa + nhật ký) | **người dùng xác nhận chơi ổn trên S26 Ultra** |
| Test tự động | 88 test / 3.069 check, 0 lỗi · UI: 92 check, 0 lỗi |
| Chưa chắc chắn | chưa có log crash từ máy nên nguyên nhân gốc là suy luận có cơ sở, chưa được chứng minh bằng stack trace; nhật ký chẩn đoán vẫn có thể bật lại nếu lỗi tái xuất |

## 0b. 0.7.0 — Thế giới sự kiện mùa (Giáng Sinh, Tết Nguyên Đán)

| Hạng mục | Kết quả |
|---|---|
| Test tự động | **85 test / 3.028 check, 0 lỗi** (+10 test `test_seasonal_events.gd`) · bố cục UI (Xvfb): **92 check, 0 lỗi** (thêm bảng Sự kiện, từng tab sự kiện, nhóm skin Lễ hội; kiểm tra không còn key dịch thô hiển thị) |
| Lịch & cấu hình | khung hằng năm (kể cả qua năm mới), khoảng ngày theo năm (Tết 2026–2030), tắt toàn cục / từng sự kiện, `free_play` |
| Nhiệm vụ & phần thưởng | tiến độ, nhận thưởng 1 lần, skin trùng → xu, sang mùa mới reset nhiệm vụ nhưng giữ phần thưởng, tự trao nhiệm vụ xong mà chưa nhận |
| Đồng hồ | lùi đồng hồ > 36 h không mở được sự kiện đã đóng; chỉnh đồng hồ tiến lên khi offline **không** phát hiện được (đã ghi rõ, không tuyên bố chống gian lận) |
| Save | sanitize dữ liệu sự kiện/cosmetic/clock hỏng; thế giới mùa không lọt vào danh sách mở khóa vĩnh viễn |
| Hitbox | vật cản theo mùa vẽ phủ đúng hitbox của `ObstacleCatalog` (kiểm bằng hình học + ảnh gallery); hitbox và pattern không đổi nên validator 30 pattern vẫn áp dụng |
| Ảnh review (vi + en) | gameplay 2 map, gallery vật cản + vật phẩm, 8 skin, chọn thế giới (7 thẻ), bảng Sự kiện, Shop nhóm Lễ hội, trang trí Home |
| Render (Xvfb + llvmpipe) | Giáng Sinh ~280 (gồm tuyết 2 lớp), Tết ~360–480 (gồm cờ bay) draw call/khung (5 map gốc ~220). Hiệu ứng động gom 1 draw call |
| Chưa kiểm thử | máy thật (FPS, âm thanh, cảm ứng); vật cản "Xe Hội Xuân" chưa làm |

Lỗi phát hiện & sửa trong 0.7.0: shop nhóm Lễ hội tràn màn hình tiếng Việt; câu đối bị cắt chữ; cổ áo dài che miệng Jelly; ảnh panel chụp khi đang mờ dần; nhãn "Sự kiện mùa" hiện key thô và tên thế giới dài tràn thẻ (đã thêm test chặn); hiệu ứng mùa tốn ~400 draw call (đã gom batch).

## 0a. 0.6.0 — Godot 4.5.1 + AdMob

| Hạng mục | Kết quả |
|---|---|
| Nâng Godot 4.3 → 4.5.1 | Toàn bộ test cũ chạy đạt không cần sửa code; ảnh chụp các màn hình không đổi |
| Test tự động | **75 test / 2.679 check, 0 lỗi** (+7 test AdMob) · bố cục UI (Xvfb): 48 check, 0 lỗi |
| `AdMobProvider` với mock chính thức của plugin | tải / hiện / đóng; thưởng đúng 1 lần đúng token; thưởng đến sau "đã đóng" (≤ 0,5 s) vẫn được tính; đóng sớm và thưởng lạc không trả; lỗi hiển thị không trả; interstitial; luồng đầy đủ qua `AdsManager` |
| Build Gradle | APK debug, APK release (59 MB), **AAB** (59 MB) — ký và verify OK; manifest có App ID AdMob, plugin `PoingGodotAdMob*`, quyền INTERNET/ACCESS_NETWORK_STATE/AD_ID, minSdk 24, targetSdk 35 |
| Chưa kiểm thử | Chạy trên điện thoại thật (không có thiết bị/emulator — máy build không có KVM); form consent UMP thật |

## 0. Tóm tắt 0.5.0 (Phase 1–5)

| Hạng mục | Kết quả |
|---|---|
| Test tự động (headless) | **68 test / 2.659 check, 0 lỗi** — unit (motor, difficulty, save, progression, ads), localization, gameplay (30 pattern), integration (luồng game, hồi sinh, x2 xu, UI vừa màn) |
| Test bố cục UI với font thật (Xvfb) | **2 test / 48 check, 0 lỗi** — mọi bảng (Settings, Shop ×5 nhóm, Daily, Achievements, Worlds, Pause, Game Over + quảng cáo) vừa 1280×720 ở **vi và en** |
| Benchmark logic (`tools/benchmark.gd`, 5 thế giới × 2 phút mô phỏng) | p99 ≤ **0,17 ms**/khung (ngân sách 60 FPS: 16,7 ms); số node ổn định (pool khởi động +~20 rồi không tăng) |
| Render (`tools/render_stats.gd`, Xvfb + llvmpipe CPU) | trước tối ưu: **~7.500–9.800 draw call/khung, ~14 FPS** → sau khi bake nền vào texture: **~210–230 draw call/khung, ~43 FPS** (trên GPU thật sẽ cao hơn nhiều; phải đo lại trên máy thật) |
| Ảnh chụp review | 1280×720, 1920×1080 (vi+en), 2400×1080 (20:9), 2048×1536 (4:3) — tất cả màn hình mới (Shop, Daily, Achievements, Worlds, Game Over có quảng cáo, quảng cáo test) |
| Build | APK debug + **APK release ký thử** (apksigner verify OK, manifest: `com.jellydash.game` 0.5.0 / code 5, INTERNET, ACCESS_NETWORK_STATE, VIBRATE), Web |

Lỗi phát hiện & sửa trong Phase 5:
- Nền parallax tốn hàng nghìn draw call mỗi khung (vẽ lại 4 bản sao vector + đường viền khử răng cưa) → bake mỗi lớp một lần vào SubViewport ở đúng tỉ lệ màn hình, hiển thị bằng sprite.
- Bảng Shop **tràn màn hình ở tiếng Việt** (rộng 1.281 px > 1.280) do 5 tab chữ dài → tab dùng padding gọn (`CandyButton.compact`), card trở về 1.120 px; thêm `test_ui_fit.gd` để chặn tái phát.
- Ảnh tài liệu `docs/` bị đóng gói vào APK → thêm `docs/*` vào `exclude_filter` (APK release 48,1 → 46,8 MB; phần lớn dung lượng là engine 2 kiến trúc — AAB sẽ tách theo kiến trúc).

## 1. Kiểm thử tự động — `tools/run_tests.sh`

*(Log và bảng dưới đây là của Phase 1; số liệu hiện tại ở mục 0. Chạy lại `tools/run_tests.sh` để xem log đầy đủ của 68 test.)*

```
Parse gate: OK
  PASS  test_difficulty.gd::test_tiers_by_time (5 checks, 0 ms)
  PASS  test_difficulty.gd::test_speed_is_monotonic_smooth_and_capped (1802 checks, 7 ms)
  PASS  test_difficulty.gd::test_gaps_shrink_but_stay_positive (2 checks, 0 ms)
  PASS  test_motor.gd::test_tap_gives_short_hop (2 checks, 0 ms)
  PASS  test_motor.gd::test_hold_goes_higher_and_is_capped (3 checks, 0 ms)
  PASS  test_motor.gd::test_no_infinite_flight (3 checks, 0 ms)
  PASS  test_motor.gd::test_never_below_ground (5 checks, 1 ms)
  PASS  test_motor.gd::test_no_jump_in_mid_air (2 checks, 0 ms)
  PASS  test_motor.gd::test_jump_buffer_fires_on_landing (1 checks, 0 ms)
  PASS  test_motor.gd::test_stale_press_is_not_buffered (1 checks, 0 ms)
  PASS  test_motor.gd::test_coyote_time (2 checks, 0 ms)
  PASS  test_motor.gd::test_frame_rate_independent (3 checks, 0 ms)
  PASS  test_save.gd::test_defaults (4 checks, 0 ms)
  PASS  test_save.gd::test_roundtrip (6 checks, 0 ms)
  PASS  test_save.gd::test_coins_never_double_counted (7 checks, 1 ms)
  PASS  test_save.gd::test_new_best_only_when_higher (4 checks, 1 ms)
  PASS  test_save.gd::test_corrupt_save_uses_backup (3 checks, 1 ms)
  PASS  test_save.gd::test_everything_corrupt_gives_defaults (2 checks, 0 ms)
  PASS  test_save.gd::test_sanitize_repairs_bad_values (7 checks, 0 ms)
  PASS  test_save.gd::test_migration_from_v0 (2 checks, 0 ms)
  PASS  test_save.gd::test_ledger_is_bounded (2 checks, 0 ms)
  PASS  test_translations.gd::test_every_key_has_both_languages (92 checks, 0 ms)
  PASS  test_translations.gd::test_placeholders_match (46 checks, 0 ms)
  PASS  test_translations.gd::test_brand_is_never_translated (3 checks, 0 ms)
  PASS  test_translations.gd::test_vietnamese_is_really_vietnamese (1 checks, 0 ms)
  PASS  test_translations.gd::test_every_key_used_in_code_exists (2 checks, 2 ms)
  PASS  test_translations.gd::test_switching_language_live (4 checks, 0 ms)
  PASS  test_translations.gd::test_device_language_detection (1 checks, 0 ms)
  PASS  test_translations.gd::test_fonts_cover_every_character (2 checks, 10 ms)
  PASS  test_patterns.gd::test_all_patterns_passable_with_fairness_margin (19 checks, 747 ms)
  PASS  test_patterns.gd::test_every_tier_has_patterns (5 checks, 1 ms)
  PASS  test_patterns.gd::test_coins_never_inside_hazards (18 checks, 2 ms)
  PASS  test_patterns.gd::test_validator_rejects_impossible (3 checks, 761 ms)
  PASS  test_patterns.gd::test_validator_solution_replays_in_motor (2 checks, 7 ms)
  PASS  test_game_flow.gd::test_first_tap_starts_without_jumping (4 checks, 79 ms)
  PASS  test_game_flow.gd::test_score_and_distance_grow (3 checks, 60 ms)
  PASS  test_game_flow.gd::test_collision_ends_run_and_saves_once (9 checks, 929 ms)
  PASS  test_game_flow.gd::test_pause_and_resume (5 checks, 1551 ms)
  PASS  test_game_flow.gd::test_long_run_is_stable (4 checks, 3848 ms)
  PASS  test_game_flow.gd::test_area_collision_matches_catalog (2 checks, 151 ms)
40 tests, 2093 checks, 0 failed
```

| Nhóm | Bao phủ |
|---|---|
| unit/test_motor | Tap ngắn, giữ để bay cao, trần MAX_JUMP_HEIGHT, không bay vô hạn, không xuyên đất, không nhảy giữa không trung, jump buffer, press cũ không tự nhảy, coyote time, độc lập frame-rate (30/60/120 fps) |
| unit/test_difficulty | Tier theo thời gian, tốc độ tăng đều – không giật – có trần, khoảng cách pattern |
| unit/test_save | Mặc định, round-trip, coin không cộng trùng, Best chỉ khi cao hơn, file hỏng → backup, tất cả hỏng → mặc định, sửa giá trị sai, migration v0→v1, sổ cái có giới hạn |
| localization/test_translations | Mọi key có vi + en, placeholder khớp, thương hiệu không dịch, mọi key dùng trong code đều tồn tại, đổi ngôn ngữ trực tiếp, nhận ngôn ngữ thiết bị, **font phủ mọi ký tự tiếng Việt** |
| gameplay/test_patterns | 18/18 pattern vượt qua được ở mọi tốc độ của tier (biên an toàn 6 px), mỗi tier ≥ 3 pattern, coin không nằm trong vật cản, validator loại pattern bất khả thi, lời giải phát lại không va chạm |
| integration/test_game_flow | Chạm đầu tiên chỉ bắt đầu (không nhảy), điểm/quãng đường tăng, va chạm → Game Over → lưu đúng 1 lần, Restart, Pause/Resume đóng băng thế giới, **chạy 11 phút mô phỏng không rò bộ nhớ/không tăng node**, va chạm Area2D khớp hình học validator (cách 2 px: không chạm; chồng 4 px: chạm) |

## 2. Kiểm thử hình ảnh / UI (ảnh chụp render thật)
Công cụ `tools/screenshots.gd` chụp Home, Settings, Privacy, Ready, Gameplay, Pause, Game Over, Tutorial ở:
- 1280×720 (16:9) — en & vi
- 2400×1080 (20:9, máy màn dài) — vi
- 2048×1536 (4:3, tablet) — en

Kết quả: không cắt/tràn chữ ở cả hai ngôn ngữ, dấu tiếng Việt hiển thị đủ (ữ, ể, ỷ, ầ, ư, đ…), nút tự giãn theo độ dài chữ. Một số ảnh trong `docs/screenshots/`.

Lỗi phát hiện & đã sửa trong vòng review: theme không áp vào Control dưới CanvasLayer; nút co về 0; card Settings/Game Over tràn màn 720p; logo bị slogan che; nút Shop bị cắt khi chữ dài; polygon icing lỗi triangulation.

## 3. Build
| Mục | Kết quả |
|---|---|
| Android debug APK (ARMv7 + ARM64, ký debug, apksigner verify) | ✅ `export/android/JellyDash-debug.apk` |
| Android **release** APK (preset "Android Release", ký bằng keystore thử, apksigner verify) | ✅ `export/android/JellyDash-release.apk` (~46,8 MB) — keystore thật do chủ sở hữu tạo |
| Android AAB (Gradle build + plugin AdMob) | ⬜ chưa — cần Android SDK đầy đủ + mạng tải dependency, xem `docs/RELEASE_CHECKLIST.md` |
| Web (no-threads) | ✅ chạy được trên Chromium headless |
| iOS | ⚠️ Chỉ có cấu hình preset + icon. Cần macOS + Xcode — **chưa build** |

## 4. Chưa kiểm thử / giới hạn còn lại
- **Chưa chạy trên thiết bị Android/iOS thật** (môi trường không có thiết bị/emulator). Cần kiểm tra: cảm ứng thực, rung, safe area/tai thỏ, FPS & nhiệt độ máy yếu, chuyển nền/quay lại, mất mạng khi đang tải quảng cáo.
- FPS mới đo trên GPU giả lập bằng CPU (llvmpipe); cần profiler trên máy thật.
- `AdMobProvider` viết theo tài liệu plugin nhưng **chưa chạy với SDK thật**; consent UMP thật chưa nối. Bản release hiện tại không có plugin → không hiện quảng cáo (game vẫn chạy bình thường).
- Chưa nộp store, chưa qua xét duyệt — **chưa phát hành**.
