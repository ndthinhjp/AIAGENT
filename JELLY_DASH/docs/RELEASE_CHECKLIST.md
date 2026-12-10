# JELLY DASH — Release checklist (0.7.0)

Ký hiệu: ✅ đã làm & kiểm chứng trong repo · ⬜ còn phải làm (cần máy/tài khoản của chủ sở hữu) · ⚠️ đã làm một phần

> Trạng thái thật: **chưa phát hành**. Chưa nộp lên Google Play hay App Store, chưa qua xét duyệt.

## A. Chất lượng & kiểm thử
| | Mục | Ghi chú |
|---|---|---|
| ✅ | Test tự động trên Godot 4.5.1: 75 test / 2.679 check (headless) + 48 check bố cục UI (Xvfb) | `GODOT=… tools/run_tests.sh` |
| ✅ | Mọi pattern chướng ngại vượt qua được ở mọi tốc độ | `tools/validate_patterns.gd` |
| ✅ | Mọi bảng UI vừa màn 1280×720 ở cả vi và en | `tests/integration/test_ui_fit.gd` |
| ✅ | Ảnh chụp review 16:9, 20:9 (2400×1080), 4:3 (2048×1536), vi + en | `tools/screenshots.gd` |
| ✅ | Benchmark logic: chi phí logic p99 ≤ 0,18 ms/khung, không rò node | `tools/benchmark.gd` |
| ✅ | Render: nền parallax "bake" thành texture → ~220 draw call/khung (trước ~7.500) | `tools/render_stats.gd` |
| ⬜ | **Thử trên máy Android thật** (máy yếu ~2 GB RAM, máy tầm trung, máy tai thỏ, tablet): cảm ứng, rung, safe area, FPS, nhiệt, pin, chuyển nền/quay lại, xoay màn, mất mạng | Môi trường hiện tại không có thiết bị/emulator |
| ⬜ | **Thử trên iPhone/iPad thật** | Cần macOS + Xcode |
| ⬜ | Profiler GPU trên máy thật (mục tiêu 60 FPS ổn định) | |
| ⬜ | Thử nghiệm nội bộ (Internal testing) ≥ 1 tuần với vài người chơi | |

## B. Android
| | Mục | Ghi chú |
|---|---|---|
| ✅ | Preset **"Android Release"**: ARMv7 + ARM64, versionName 0.5.0, versionCode 5, quyền INTERNET + ACCESS_NETWORK_STATE (cho quảng cáo) + VIBRATE | `export_presets.cfg` |
| ✅ | Build APK release ký bằng keystore **thử** → `apksigner verify` OK, manifest đúng package/version/quyền | Keystore thử chỉ nằm ngoài repo |
| ✅ | Icon launcher + adaptive icon (fg/bg 432) | `assets/icons/` |
| ✅ | Không đóng gói tests/tools/docs vào bản build | `exclude_filter` |
| ⬜ | Đổi `package/unique_name` (`com.jellydash.game` là **tạm**) — không đổi được sau khi đã phát hành | |
| ⬜ | Tạo **upload keystore thật** và cất giữ an toàn (mất là không cập nhật được app); bật Play App Signing | xem mục "Ký bản release" |
| ✅ | Gradle build + plugin AdMob v5.1.0 → APK release (59 MB) và **AAB** (preset "Android Play (AAB)") build + ký thành công | `docs/ADS.md` |
| ⬜ | Đặt `target_sdk` theo yêu cầu hiện hành của Google Play (kiểm tra trong Play Console) | |
| ✅ | Quyền `AD_ID`, `INTERNET`, `ACCESS_NETWORK_STATE` + `APPLICATION_ID` trong manifest (kiểm tra bằng aapt2) | |
| ✅ | App ID AdMob Android thật đã đặt (Project Settings → Admob → Android → app_id) | iOS: chưa |

### Ký bản release (không đưa mật khẩu vào repo)
```bash
keytool -genkeypair -v -keystore jellydash-upload.keystore -alias jellydash \
        -keyalg RSA -keysize 2048 -validity 10000        # cất file + mật khẩu ở nơi an toàn
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/đường/dẫn/jellydash-upload.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=jellydash
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=********
godot --headless --path . --export-release "Android Release" export/android/JellyDash-release.apk
apksigner verify --print-certs export/android/JellyDash-release.apk
```

| ⬜ | **Play Games Services** (bảng xếp hạng toàn cầu): chốt package name trước, tạo dự án Play Games + OAuth client (SHA-1 của upload key và khóa Play App Signing), tạo bảng xếp hạng, thêm tester, gửi Game ID + Leaderboard ID để bật plugin; thử đăng nhập/gửi điểm trên máy thật; xuất bản cấu hình Play Games khi phát hành | xem `docs/ONLINE_LEADERBOARD.md` |

## C. iOS
| | Mục | Ghi chú |
|---|---|---|
| ✅ | Preset "iOS": icon đủ cỡ (76/120/152/167/180/1024), short_version 0.5.0, build 5 | |
| ⬜ | Build trên **macOS + Xcode**, điền Team ID, provisioning profile | Không thể trong môi trường Linux |
| ⬜ | Plugin AdMob iOS + `GADApplicationIdentifier` + `SKAdNetworkItems` trong Info.plist | |
| ⬜ | Hộp thoại **App Tracking Transparency** + `NSUserTrackingUsageDescription` | Bắt buộc nếu dùng IDFA |
| ⬜ | Privacy manifest (`PrivacyInfo.xcprivacy`) — SDK quảng cáo cung cấp manifest riêng; kiểm tra lại khi build | |

## D. Quảng cáo (chỉ làm sau khi gameplay ổn định trên máy thật)
| | Mục | Ghi chú |
|---|---|---|
| ✅ | Chỉ dùng **ID test** của Google trong repo; ID thật đọc từ `data/config/ads_production.json` (git-ignore) | test tự kiểm tra |
| ✅ | Tần suất: interstitial ≤ 1/3 ván, không lúc chơi, không lúc mở app, không ngay sau rewarded | `AdsPolicy` + test |
| ✅ | Chỉ thưởng khi SDK xác nhận hoàn tất (token, idempotent) | test |
| ✅ | `AdMobProvider` viết theo API thật của plugin, test với mock chính thức của plugin (7 test) | `tests/unit/test_admob_provider.gd` |
| ⬜ | Chạy trên điện thoại thật với quảng cáo test: thưởng / đóng sớm / mất mạng / tần suất | |
| ⬜ | Thêm `data/config/ads_production.json` (2 Ad unit ID thật) trước khi build bản nộp store — thiếu file này bản release hiện quảng cáo **test** | |
| ⬜ | Nối UMP consent thật; thử ở chế độ EEA debug geography | |
| ⬜ | Tạo app + ad unit trên AdMob, khai báo `app-ads.txt` trên website nhà phát hành | |

## E. Store listing
| | Mục | Ghi chú |
|---|---|---|
| ✅ | Tên, mô tả ngắn/dài, từ khóa, ghi chú phát hành — vi + en | `docs/STORE_LISTING.md` |
| ✅ | Icon 512 (Play) + 1024 (App Store) | `assets/icons/` |
| ✅ | Feature graphic 1024×500 | `docs/store/feature_graphic_1024x500.png` |
| ✅ | Ảnh chụp 1920×1080 vi + en (render thật) | `docs/store/vi/`, `docs/store/en/` |
| ⬜ | Ảnh đúng kích thước iPhone 6.9"/iPad 13" (chụp lại bằng `tools/screenshots.gd --resolution …`) | |
| ✅ | Chính sách quyền riêng tư (md + html) | `docs/PRIVACY_POLICY.md`, `docs/privacy_policy.html` |
| ⬜ | Điền tên nhà phát hành + email liên hệ, đăng policy lên URL công khai | |
| ⬜ | Bảng câu hỏi IARC, Target audience (đề xuất 13+), Data safety / App Privacy | bản nháp trong `STORE_LISTING.md` |

## F. Phát hành
| | Mục |
|---|---|
| ⬜ | Tạo app trên Play Console → Internal testing → Closed testing (tài khoản cá nhân mới: đáp ứng yêu cầu số tester/số ngày hiện hành) → Production |
| ⬜ | TestFlight → App Review |
| ⬜ | Theo dõi crash/ANR (Android vitals) tuần đầu; chuẩn bị bản vá 0.5.x |

Chỉ khi cả hai cửa hàng **đã duyệt và công khai** mới được ghi "đã phát hành".
