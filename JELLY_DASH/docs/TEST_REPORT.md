# JELLY DASH – Test Report (Phase 1)

Ngày: 2026-12-09 · Engine: Godot 4.3-stable · Môi trường: Linux headless + Xvfb (Chromium cho bản Web)

## 1. Kiểm thử tự động — `tools/run_tests.sh`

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
| Android debug APK (ARMv7 + ARM64, ký debug, apksigner verify) | ✅ `export/android/JellyDash-debug.apk` (~49 MB, dữ liệu game ~0.7 MB) |
| Web (no-threads) | ✅ chạy được trên Chromium headless: Home → Play → gameplay + tutorial |
| iOS | ⚠️ Chỉ có cấu hình preset. Cần macOS + Xcode — **chưa build** |

## 4. Chưa kiểm thử / giới hạn còn lại
- **Chưa chạy trên thiết bị Android thật** (môi trường không có thiết bị/emulator). Cần kiểm tra: cảm ứng thực, rung, safe area/tai thỏ, FPS máy yếu, chuyển nền/quay lại.
- Hiệu năng 60 FPS mới đo gián tiếp (mô phỏng logic dài, pooling); cần profiler trên máy thật.
- Âm thanh là bản tổng hợp tạm (Phase 2 thay bằng âm thanh sản xuất).
- Shop hiển thị nhãn "SẮP CÓ / SOON" (Phase 3).
