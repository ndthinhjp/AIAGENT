# JELLY DASH — Quảng cáo (Phase 4)

## Kiến trúc

```
Gameplay / UI ──► AdsManager (autoload) ──► AdsProvider (interface)
                     │  AdsPolicy (giới hạn tần suất, thuần logic)   ├─ MockAdsProvider  (debug / PC / test)
                     │  xác thực phần thưởng theo token              ├─ AdMobProvider    (Android/iOS qua plugin AdMob)
                     └  consent → preload → retry có back-off        └─ AdsProvider      (không quảng cáo)
```

- Gameplay **chỉ** gọi `AdsManager`; đổi SDK không ảnh hưởng gameplay.
- `provider: "auto"` trong `data/config/ads_config.json`: dùng AdMob nếu plugin có trên thiết bị, bản debug dùng mock, bản release không có plugin thì **không có quảng cáo** (game vẫn chạy bình thường).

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
- App ID AdMob (dạng `ca-app-pub-XXXX~YYYY`) khai báo trong cấu hình plugin Android (`AndroidManifest`/export) và `Info.plist` (iOS) — không nằm trong code.

## Consent & quyền riêng tư
- `AdsManager` xin consent trước khi tải quảng cáo. Với trạng thái chưa rõ, chỉ yêu cầu quảng cáo **không cá nhân hóa**.
- Cài đặt → Quyền riêng tư có nút **Tùy chọn quảng cáo** (privacy options form của UMP trên thiết bị thật).
- Game không tự thu thập dữ liệu cá nhân; xem `docs/PRIVACY_POLICY.md`.

## Trạng thái — cần làm trên máy có Android SDK/Gradle (chưa thể làm trong môi trường này)
1. Cài plugin AdMob cho Godot 4.3 vào `addons/` + `android/plugins/` và bật **Use Gradle Build** trong preset Android.
2. Khai báo App ID AdMob trong cấu hình plugin.
3. Kiểm tra `AdMobProvider` với plugin thật: tên singleton/signal trong `admob_provider.gd` được viết theo API tài liệu của plugin **nhưng chưa chạy thử trên thiết bị**. Nếu plugin dùng tên khác, chỉ cần sửa file này.
4. Nối luồng consent UMP của plugin vào `AdMobProvider.request_consent()` / `show_privacy_options()`.
5. Thử trên máy thật với ID test: rewarded hoàn tất / đóng sớm / không có mạng; interstitial đúng tần suất.
6. Chỉ sau đó mới thêm `ads_production.json` và build release.
