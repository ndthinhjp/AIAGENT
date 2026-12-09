# JELLY DASH — Quảng cáo (AdMob)

## Kiến trúc

```
Gameplay / UI ──► AdsManager (autoload) ──► AdsProvider (interface)
                     │  AdsPolicy (giới hạn tần suất, thuần logic)   ├─ MockAdsProvider  (debug trên PC / test)
                     │  xác thực phần thưởng theo token              ├─ AdMobProvider    (Android/iOS — plugin Poing Studios v5)
                     └  consent → preload → retry có back-off        └─ AdsProvider      (không quảng cáo)
```

- Gameplay **chỉ** gọi `AdsManager`; đổi SDK không ảnh hưởng gameplay.
- `provider: "auto"` trong `data/config/ads_config.json`: trên điện thoại có plugin AdMob native → AdMob; chạy trên PC bản debug → mock ("TEST AD"); còn lại → không quảng cáo (game vẫn chạy bình thường).

## Vị trí quảng cáo

| Loại | Vị trí | Quy tắc |
|---|---|---|
| Rewarded | Hồi sinh ở Game Over | 1 lần/lượt, chỉ khi đã chạy ≥ 30 m, chỉ hiện khi quảng cáo đã tải xong |
| Rewarded | Nhân đôi xu ở Game Over | 1 lần/lượt, khi kiếm ≥ 5 xu |
| Rewarded | Nhân đôi quà hằng ngày | chỉ khi còn quà hôm nay |
| Interstitial | Khi rời Game Over (Chơi lại / Trang chủ) | tối đa 1 lần mỗi 3 lượt, cách nhau ≥ 120 s, không trong 60 s sau rewarded, không trong 2 lượt đầu của phiên (không bao giờ khi mở app), **không bao giờ trong gameplay** hay từ menu Tạm dừng |

Mọi con số nằm trong `ads_config.json → policy`.

## Xác thực phần thưởng
- Mỗi lần hiện rewarded có một **token** riêng. Chỉ khi provider báo `earned(token)` đúng token đang chờ **và** quảng cáo đóng lại thì mới gọi `on_done(true)` — đúng một lần.
- Quảng cáo không tải được, lỗi hiển thị, hoặc người chơi đóng sớm → `on_done(false)`, không thưởng.
- Xu từ quảng cáo đi qua `SaveManager.grant_coins("ad_<token>", n)` — một token không bao giờ trả thưởng hai lần (kể cả callback lặp hoặc tải lại game).
- Âm thanh được tắt trong lúc quảng cáo hiển thị và bật lại khi đóng.

## Ad Unit ID
- Repo chỉ chứa **ID test công khai của Google** (`ca-app-pub-3940256099942544/...`). Test tự động kiểm tra điều này.
- ID thật: tạo `data/config/ads_production.json` (đã nằm trong `.gitignore`) cùng cấu trúc với `test_units`:
  ```json
  {"android": {"rewarded": "ca-app-pub-XXXX/YYYY", "interstitial": "ca-app-pub-XXXX/ZZZZ"},
   "ios": {"rewarded": "...", "interstitial": "..."}}
  ```
  ID thật chỉ được dùng trong **bản release**; bản debug luôn dùng ID test.
- **App ID** AdMob (dạng `ca-app-pub-XXXX~YYYY`): Project → Project Settings → General → **Admob** → Android / iOS → `app_id` (lưu trong `project.godot`, mục `[admob]`). **Android: đã đặt App ID thật** `ca-app-pub-2919062484013109~7003831852`. iOS: vẫn là App ID test (chưa tạo app iOS trên AdMob). App ID không phải bí mật (nằm sẵn trong APK).
- **Cảnh báo:** bản release **không có** `ads_production.json` sẽ hiện quảng cáo **test** (không có doanh thu). Đây là cố ý để thử trên máy thật; nhớ thêm file trước khi build bản nộp store.

## Consent & quyền riêng tư
- `AdsManager` xin consent trước khi tải quảng cáo. Với trạng thái chưa rõ, chỉ yêu cầu quảng cáo **không cá nhân hóa**.
- Cài đặt → Quyền riêng tư có nút **Tùy chọn quảng cáo** (privacy options form của UMP trên thiết bị thật).
- Game không tự thu thập dữ liệu cá nhân; xem `docs/PRIVACY_POLICY.md`.

## Plugin AdMob (đã tích hợp)
- Plugin: **Poing Studios godot-admob-plugin v5.1.0** (MIT), nằm trong `addons/admob/` và được bật sẵn trong `project.godot`. Yêu cầu **Godot ≥ 4.5** — dự án đã nâng lên **Godot 4.5.1**.
- `AdMobProvider` (`scripts/ads/admob_provider.gd`) dùng API GDScript của plugin: `MobileAds`, `RewardedAdLoader`/`RewardedAd`, `InterstitialAdLoader`/`InterstitialAd`, `OnUserEarnedRewardListener`, `FullScreenContentCallback`, UMP (`UserMessagingPlatform`, `ConsentRequestParameters`). Script plugin được nạp **lười** — bản build không có plugin native vẫn chạy.
- Giới hạn nội dung quảng cáo: `max_ad_content_rating = "PG"`.
- Thưởng chỉ khi SDK gọi `on_user_earned_reward` cho đúng lần hiện đó; nếu SDK báo "đã đóng" trước "đã nhận thưởng", provider chờ 0,5 s để không mất thưởng hợp lệ. Thưởng đến sau khi đã kết thúc bị bỏ qua.
- Test: `tests/unit/test_admob_provider.gd` chạy provider với **mock chính thức của plugin** (cùng tên signal như SDK native): tải/hiện/đóng, thưởng đúng một lần, thưởng đến muộn, đóng sớm không thưởng, lỗi hiển thị, interstitial, và luồng đầy đủ qua `AdsManager`.

## Build Android có AdMob
1. Mở dự án bằng **Godot 4.5.1**. Lần đầu mở editor, plugin tự tải thư viện Android vào `addons/admob/android/bin/` (bị git-ignore theo quy ước của plugin); hoặc dùng **Project → Tools → AdMob Manager → Android → Download & Install**.
2. **Project → Install Android Build Template** (tạo thư mục `android/`, đã git-ignore).
3. Editor Settings → Export → Android: Android SDK (cần `platforms;android-35`, `build-tools;35.0.0`, `ndk;28.1.13356709`) và Java SDK 17+.
4. Hai preset Android đã bật **Use Gradle Build** và nén thư viện native.
5. Export: preset "Android" (debug, luôn dùng quảng cáo test) hoặc "Android Release" (ký bằng keystore của bạn — xem `RELEASE_CHECKLIST.md`). Gradle cần mạng tới `dl.google.com` và Maven Central lần build đầu.

Đã kiểm chứng trong môi trường phát triển: build Gradle debug + release thành công; manifest có `com.google.android.gms.ads.APPLICATION_ID`, các plugin `PoingGodotAdMob*`, quyền `INTERNET`, `ACCESS_NETWORK_STATE`, `AD_ID`; APK release (59 MB, ARMv7 + ARM64) ký và `apksigner verify` OK.

## Còn phải làm
1. **Chạy APK trên điện thoại thật** (môi trường phát triển không có thiết bị/emulator): quảng cáo test hiện ra, xem hết → được thưởng, đóng sớm → không, mất mạng → nút xem quảng cáo không hiện, interstitial đúng tần suất.
2. Kiểm tra form consent UMP: trong AdMob → Privacy & messaging tạo thông báo GDPR; thử bằng chế độ debug geography EEA.
3. ~~App ID Android~~ (đã xong). Tạo `ads_production.json` với 2 Ad unit ID thật, build release.
4. iOS: tải `ios-template` của plugin, điền App ID trong `ios/plugins/poing-godot-admob-ads.gdip`, build trên macOS/Xcode; thêm App Tracking Transparency.
