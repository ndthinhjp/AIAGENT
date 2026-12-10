# JELLY DASH

**BOUNCE. FLY. DON'T FALL!**

Game mobile 2D casual arcade (endless runner, side-scrolling, landscape, một ngón tay) — Godot 4.5 / GDScript, Android & iOS, song ngữ Tiếng Việt / English.

> Trạng thái **0.8.0 — tên người chơi hiện trên đầu Jelly + bảng Kỷ lục top 10 trên máy; vuốt để cuộn danh sách chọn map (và shop, sự kiện, thành tựu) trên điện thoại, thêm mũi tên ‹ › để lật trang; map sự kiện đang mở hiện đầu danh sách chọn thế giới; sửa lỗi bản release bị đóng trên điện thoại (đã thử trên Galaxy S26 Ultra); 7 thế giới (thêm 2 map sự kiện mùa: Giáng Sinh và Tết Nguyên Đán); Phase 1–5 xong phần làm được trong repo, đã kiểm thử tự động; AdMob đã tích hợp và build được APK/AAB qua Gradle** (xem `docs/TEST_REPORT.md`, `docs/ADS.md`, mục *Sự kiện mùa* bên dưới).
> **Chưa phát hành**: chưa thử trên máy thật, chưa build iOS (cần macOS), chưa nộp store. Các bước còn lại: `docs/RELEASE_CHECKLIST.md`.

![Home](docs/screenshots/01_home_vi.png)

## Chạy dự án

| Việc | Lệnh |
|---|---|
| Mở trong editor | Godot **4.5.1** → Import → chọn `project.godot` |
| Chạy test (headless) | `GODOT=/đường/dẫn/godot tools/run_tests.sh` |
| Kiểm tra pattern chướng ngại vật | `godot --headless --path . --script res://tools/validate_patterns.gd` |
| Chụp ảnh review UI (cần màn hình / Xvfb) | `godot --path . --resolution 1280x720 --script res://tools/screenshots.gd -- vi <thư_mục>` |
| Xuất APK debug Android (Gradle) | `godot --headless --path . --export-debug "Android" export/android/JellyDash-debug.apk` |
| Xuất AAB cho Google Play | `godot --headless --path . --export-release "Android Play (AAB)" export/android/JellyDash-release.aab` |
| Xuất APK release Android (ký bằng keystore của bạn) | xem `docs/RELEASE_CHECKLIST.md` → *Ký bản release* |
| Benchmark logic / đo draw call | `godot --headless --path . --script res://tools/benchmark.gd` · `xvfb-run godot --path . --script res://tools/render_stats.gd` |
| Xuất icon / logo | `tools/export_icons.gd`, `tools/render_brand.gd` (cần Xvfb) |
| Xuất bản Web | `godot --headless --path . --export-release "Web" export/web/index.html` |

**Điều khiển:** chạm/giữ màn hình (hoặc Space / ↑ / W trên PC) để nhảy — giữ lâu hơn để bay cao hơn, thả tay để rơi. Esc / P / nút Back Android = tạm dừng.

### Android
- Cả 3 preset dùng **Gradle build** (bắt buộc cho plugin AdMob), ARMv7 + ARM64, versionCode 6 / 0.6.0:
  - "Android" — APK debug (quảng cáo test).
  - "Android Release" — APK release để cài thử.
  - "Android Play (AAB)" — file **AAB** nộp Google Play.
- Keystore release lấy từ biến môi trường `GODOT_ANDROID_KEYSTORE_RELEASE_*` (không lưu mật khẩu trong repo).
- Lần đầu: **Project → Install Android Build Template**; plugin AdMob tự tải thư viện Android khi mở editor. Editor Settings cần Android SDK (`platforms;android-35`, `build-tools;35.0.0`, `ndk;28.1.13356709`) và JDK 17+. Chi tiết: `docs/ADS.md`.
- **Trước khi phát hành:** đổi `package/unique_name` (hiện là `com.jellydash.game` – tạm) sang package của bạn, tạo release keystore riêng, và bật Gradle build để xuất **AAB** cho Google Play + tích hợp plugin AdMob (xem `docs/ADS.md`).

### iOS
- Preset "iOS" đã cấu hình (`export_project_only=true`, iOS ≥ 12, bundle id tạm `com.jellydash.game`). Cần **macOS + Xcode** và Apple Team ID để build — không thể thực hiện trong môi trường Linux hiện tại.

## Kiến trúc

```
project.godot            Autoload: SaveManager, SeasonalEvents, LanguageManager, AudioManager, AdsManager · plugin AdMob
addons/admob/            Poing Studios godot-admob-plugin v5.1.0 (MIT)
scenes/
  main/main.tscn         Router Home ↔ Game (fade), nút Back Android
  menus/home.tscn        Màn hình chính
  game/game.tscn         World (parallax, LevelGenerator, Player, Effects) + UI layer
  characters/            jelly_player.tscn
  obstacles/             spike, candy_wheel, ceiling_block, gumdrop_pillar, moving_wall,
                         floating_platform, falling_drop, pulse_spikes
  collectibles/          coin.tscn
scripts/
  core/                  physics_config.gd, difficulty_config.gd (Resource), draw_kit.gd, main.gd,
                         crash_trail.gd (nhật ký chẩn đoán, mặc định TẮT)
  player/                jelly_motor.gd (vật lý thuần, tất định), jelly_player.gd
  characters/            jelly_view.gd (nhân vật vẽ vector, 7 biểu cảm)
  levels/                pattern_library.gd, pattern_validator.gd, level_generator.gd, parallax_world.gd,
                         seasonal_scenery.gd (nền Giáng Sinh/Tết), seasonal_fx.gd (đèn, pháo hoa, chim én)
  events/                event_calendar.gd (lịch dương + âm), seasonal_event_manager.gd (autoload SeasonalEvents)
  obstacles/             obstacle_catalog.gd (hình học hitbox dùng chung, cả vật cản động), obstacle.gd + 8 loại,
                         seasonal_obstacle_art.gd (diện mạo vật cản theo mùa, cùng hitbox)
  progression/           skin_catalog.gd, daily_reward.gd, achievements.gd
  ads/                   ads_manager.gd, ads_policy.gd, ads_provider.gd, mock_ads_provider.gd, admob_provider.gd
  collectibles/          coin.gd, coin_art.gd, event_item_art.gd (vật phẩm sự kiện)
  gameplay/game.gd       State machine READY → RUNNING ⇄ PAUSED → DYING → OVER
  effects/               effects_layer.gd (popup điểm, particle – có pool & giới hạn)
  ui/                    design_tokens.gd, ui_theme.gd, ui_kit.gd, candy_button.gd, candy_toggle.gd,
                         icon_glyph.gd, safe_area_margin.gd, hud.gd, home_screen.gd, splash_screen.gd,
                         panels/ (shop, daily, achievements, world, event), home_decor.gd, tutorial
  save/ localization/ audio/
data/
  config/                physics_config.tres, difficulty_config.tres   ← chỉnh thông số ở đây
  config/ads_config.json    ID quảng cáo TEST + chính sách tần suất (ID thật: ads_production.json, git-ignore)
  obstacles/patterns.json   30 pattern có kiểm chứng
  skins/skins.json  progression/achievements.json, daily_rewards.json
  translations/translations.json   toàn bộ chuỗi UI (vi/en)
  worlds/worlds.json     7 thế giới: bảng màu, cảnh vật, vật cản, nhạc, điều kiện mở khóa / sự kiện
  events/events.json     sự kiện mùa: bật/tắt, ngày, vật phẩm, skin, nhiệm vụ, phần thưởng
tests/                   unit/ localization/ gameplay/ integration/ + run_tests.gd
tools/                   run_tests.sh, validate_patterns.gd, screenshots.gd, world_shots.gd, benchmark.gd,
                         render_stats.gd, seasonal_shots.gd, render_music.gd, export_icons.gd, render_brand.gd, build_web_preview.py
docs/                    TEST_REPORT, ADS, DESIGN_SYSTEM, STORE_LISTING, PRIVACY_POLICY (+html),
                         RELEASE_CHECKLIST, screenshots/, store/
```

**Nguyên tắc chính**
- **Không hardcode thông số:** RUN_SPEED, JUMP_INITIAL_VELOCITY, HOLD_LIFT_FORCE, HOLD_MAX_DURATION, GRAVITY, FALL_GRAVITY_MULTIPLIER, MAX_JUMP_HEIGHT, MAX_AIR_TIME, coyote time, jump buffer, hitbox → `data/config/physics_config.tres`. Đường cong độ khó → `difficulty_config.tres`.
- **Một nguồn sự thật cho va chạm:** `ObstacleCatalog` sinh cả CollisionShape2D trong game lẫn hình học cho validator → pattern được chứng minh vượt qua được là vượt qua được thật.
- **Pattern không random hoàn toàn:** pattern viết tay + `PatternValidator` chạy chính `JellyMotor` để tìm chuỗi giữ/thả (quyết định mỗi 50 ms, hitbox phình thêm 6 px biên an toàn) ở tốc độ thấp/giữa/cao của mọi tier. Pattern không qua được sẽ làm test đỏ.
- **Song ngữ:** mọi text UI là translation key; `LanguageManager` nạp JSON vào `TranslationServer`, tự nhận ngôn ngữ thiết bị (vi → Tiếng Việt, còn lại → English), đổi ngay không cần khởi động lại, lưu lựa chọn.
- **Lưu dữ liệu:** JSON có version + migration + sanitize, ghi atomic + backup, sổ cái coin theo run (idempotent, không cộng trùng), flush khi app pause/background/đóng.
- **Hình ảnh:** toàn bộ nhân vật, vật cản, nền, icon được vẽ vector bằng code (sắc nét mọi độ phân giải, build nhỏ), theo Design Tokens. Xem `docs/DESIGN_SYSTEM.md`.
- **Hiệu năng:** object pooling (vật cản, coin, popup, particle), nền parallax vẽ một lần vào texture (SubViewport, đúng độ phân giải màn hình) rồi trượt sprite — ~220 draw call/khung (map sự kiện ~270–480 do vật cản chi tiết hơn; hiệu ứng động gom vào 1 draw call), renderer GL Compatibility (phủ rộng thiết bị Android cũ + Web).

## Sự kiện mùa (0.7.0)

![Tết](docs/screenshots/21_world_tet_vi.png)
![Giáng Sinh](docs/screenshots/20_world_christmas_vi.png)

Hai thế giới đặc biệt, chỉ mở trong mùa sự kiện, dùng chung gameplay, vật lý và hitbox với 5 thế giới gốc (chỉ thay diện mạo):

| | **Giáng Sinh Vui Vẻ** (`merry_christmas`) | **Tết Nguyên Đán** (`tet`) |
|---|---|---|
| Thời gian (mặc định) | 01/12 – 06/01 hằng năm | quanh Tết âm lịch: bảng ngày dương lịch cho 2026–2030, ngoài bảng dùng khung 20/01 – 25/02 |
| Nền | núi tuyết, lâu đài băng, nhà gỗ đèn ấm, thông trang trí, hàng rào đèn nháy, tuyết rơi 2 lớp (xa/gần) | làng quê mái ngói, cờ đỏ sao vàng bay trên nóc nhà và cổng làng, cổng "Chúc Mừng Năm Mới", câu đối, mai, đào, quất, bánh chưng, bánh tét, mâm ngũ quả, đèn lồng, chim én, cánh hoa rơi |
| Vật cản (cùng hitbox) | gai băng, quả cầu tuyết, hộp quà / người tuyết, rào kẹo gậy, bệ băng, nhũ băng rơi, gờ băng | chậu mai/đào, dưa hấu, tháp quà Tết, giỏ tre, bệ bao lì xì, đèn lồng thả dây, Cổng Xuân |
| Vật phẩm thay một phần xu | bông tuyết, ngôi sao, kẹo gậy, chuông vàng | bao lì xì, đồng xu vàng, hoa mai, hoa đào, ngôi sao xuân |
| Phần thưởng | 3 skin, trail, trang trí Home, xu | 5 skin (áo dài đỏ/vàng, khăn đóng, hoa mai, hoa đào), trail, trang trí Home |

- **Cấu hình**: `data/events/events.json` — `events_enabled` (tắt toàn bộ), `enabled` từng sự kiện, `free_play` (mở mọi lúc, để test), khung ngày, tỉ lệ vật phẩm `event_item_share`, nhiệm vụ, phần thưởng. Không cần sửa code để đổi ngày hay thêm năm.
- **Lặp lại hằng năm**: tiến độ nhiệm vụ tính theo mùa (năm); sang mùa mới nhiệm vụ làm lại, phần thưởng đã nhận **giữ vĩnh viễn** (nhận lại skin đã có → đổi thành xu). Nhiệm vụ xong mà chưa bấm nhận được tự trao khi sang mùa mới.
- **Đồng hồ offline**: lưu thời điểm lần cuối mở game; nếu đồng hồ máy bị lùi quá 36 giờ, sự kiện chỉ được coi là mở khi nó cũng mở tại thời điểm đã lưu. Đây là kiểm tra hợp lý cơ bản, **không phải chống gian lận tuyệt đối** (không phát hiện được việc chỉnh đồng hồ tiến lên khi offline).
- Hiệu ứng (đèn, cờ bay, pháo hoa, chim én, tuyết) chỉ ở bầu trời/nền phía sau, không che đường chạy. Pháo hoa Tết chỉ ở nửa trên màn hình.
- Chữ trong map Tết là tiếng Việt thật ("Chúc Mừng Năm Mới", "An Khang Thịnh Vượng", "Vạn Sự Như Ý", "Mừng Xuân"), không dùng chữ giả hay hoạ tiết Trung Quốc. Nhạc Tết dùng thang ngũ cung, nhạc Giáng Sinh có chuông — đều tổng hợp bằng code.

## Tên người chơi & Kỷ lục (0.8.0)

![Tên trên đầu Jelly](docs/screenshots/27_name_run_vi.png)
![Kỷ lục](docs/screenshots/26_records_vi.png)

- **Tên hiển thị**: người chơi tự đặt (tối đa 12 ký tự, giữ dấu tiếng Việt; có nút *Ngẫu nhiên* gợi ý tên dễ thương). Tên hiện trong thẻ hồng nhỏ có trái tim trên đầu Jelly — cả ở Home và khi chạy, nằm trên mũ/tai của skin. Mở bảng đặt tên bằng cách chạm thẻ tên trên Home ("+ Đặt tên" khi chưa có) hoặc nút *Đổi tên* trong Kỷ lục; game tự hỏi **một lần** sau lượt chơi đầu tiên. Để trống = không hiện thẻ. Ô nhập tự đẩy lên trên bàn phím ảo.
- **Kỷ lục** (nút bục vinh quang trên Home): 10 lượt điểm cao nhất **trên máy này** — huy chương vàng/bạc/đồng, tên lúc chơi, thế giới, quãng đường, ngày; lượt vừa chơi được tô viền hồng. Màn Game Over báo "Vào bảng Kỷ lục: hạng #N" (hạng 1 thì đã có ruy băng *Kỷ lục mới*). Lượt hồi sinh chỉ tính một dòng.
- **Quyền riêng tư**: tên và kỷ lục chỉ nằm trong file save trên máy, không gửi đi đâu. Chưa có bảng xếp hạng online — nếu làm (ví dụ Google Play Games Services / Game Center) cần đăng ký dịch vụ trên Play Console/App Store Connect, cập nhật chính sách quyền riêng tư và khai báo Data safety.

## Bảng xếp hạng toàn cầu (đang chờ ID Play Games)

![Tab Toàn cầu (dữ liệu giả lập)](docs/screenshots/28_records_global_mock_vi.png)

Bảng Kỷ lục có thêm tab **Toàn cầu** dùng **Google Play Games Services**: người chơi đăng nhập Play Games → điểm cao nhất được gửi lên, xem top 10 mọi thời đại và hạng của mình (kể cả ngoài top), nút mở màn hình bảng xếp hạng của Google. Tên trên bảng toàn cầu là tên hồ sơ Play Games; tên tự đặt trong game không rời máy. **Code + test đã xong nhưng tính năng đang tắt** cho tới khi chủ tài khoản tạo dự án Play Games và gửi Game ID + Leaderboard ID — các bước ở `docs/ONLINE_LEADERBOARD.md`. Ảnh trên dùng dữ liệu giả lập, không phải người chơi thật.

## Lộ trình

| Phase | Nội dung | Trạng thái |
|---|---|---|
| 1 – Playable MVP | Gameplay, vật lý, 4 loại vật cản, coin, điểm, Best, Game Over, Restart, Pause, Tutorial, Settings, song ngữ, save, test | ✅ Xong |
| 2 – Visual Polish | Logo PNG, app icon đủ kích cỡ (Android adaptive + iOS), splash, combo, mốc quãng đường, SFX mới, particle | ✅ Xong |
| 3 – Content & Progression | Shop + 20 skin, 5 thế giới, Daily Reward, 14 Achievement, thêm 4 loại vật cản động (tường di động, bệ bay, vật rơi, bẫy theo nhịp) | ✅ Xong |
| 4 – Monetization | AdsManager + mock, rewarded (hồi sinh, x2 xu, x2 quà ngày), interstitial có frequency cap, consent, xác thực thưởng | ✅ Xong trong repo · ⚠️ plugin AdMob thật **chưa** kiểm chứng trên thiết bị |
| 5 – Mobile Release | Tối ưu render, preset release + APK ký thử, store listing vi/en, ảnh store, privacy policy, release checklist | ⚠️ Phần trong repo xong · ⬜ iOS, máy thật, nộp store (cần máy/tài khoản của bạn) |
| 0.7 – Thế giới sự kiện mùa | Giáng Sinh Vui Vẻ + Tết Nguyên Đán: nền, vật cản, vật phẩm, 8 skin, trail, trang trí Home, nhạc, nhiệm vụ, SeasonalEventManager | ✅ Xong trong repo, đã test tự động · ⬜ chưa thử máy thật |

## Tài nguyên & giấy phép
- Font **Baloo 2** và **Nunito** – SIL Open Font License (`assets/fonts/OFL.txt`).
- Toàn bộ nhạc và SFX được tổng hợp bằng code (`AudioManager`) — không dùng âm thanh bên thứ ba. Nhạc nền 7 thế giới được tổng hợp trước bằng `tools/render_music.gd` vào `assets/audio/music/` (chạy lại công cụ này nếu đổi mục `music` trong worlds.json).
- Không dùng hình ảnh bên thứ ba.
- Plugin **GodotPlayGameServices** v3.4.0 – MIT (`addons/GodotPlayGameServices/LICENSE`), dùng cho bảng xếp hạng toàn cầu.
