# Bảng xếp hạng toàn cầu — Google Play Games Services

Trạng thái: **code đã xong và có test, nhưng tính năng đang TẮT** cho tới khi có Game ID và Leaderboard ID thật. Khi tắt, bảng Kỷ lục chỉ có tab "Trên máy", giống bản 0.8.0.

## Cách hoạt động
- Plugin: [GodotPlayGameServices](https://github.com/godot-sdk-integrations/godot-play-game-services) v3.4.0 (MIT, thuộc tổ chức godot-sdk-integrations; demo của plugin được thử với Godot 4.5.1). Mã nằm trong `addons/GodotPlayGameServices/` và dùng Play Games Services v2 (`play-services-games-v2:21.0.0`).
- `OnlineScores` (autoload, file `scripts/online/online_scores.gd`) chỉ làm việc qua `OnlineProvider`:
  - `PlayGamesProvider` gọi thẳng vào singleton Android của plugin;
  - `MockOnlineProvider` dùng cho test và ảnh chụp.
- Đăng nhập:
  - Play Games v2 tự đăng nhập khi mở game nếu máy đã có tài khoản Play Games;
  - nếu chưa, tab **Toàn cầu** có nút *Đăng nhập Play Games*.
- Gửi điểm:
  - ngay sau khi đăng nhập, game gửi điểm cao nhất đang lưu trên máy;
  - sau đó gửi mỗi lượt chơi vượt điểm đã gửi;
  - Google tự giữ điểm cao nhất của mỗi người.
- Tab **Toàn cầu** hiển thị:
  - top 10 mọi thời đại (công khai), kèm huy chương;
  - hạng của chính người chơi, kể cả khi ngoài top 10;
  - nút *Mở trong Google Play* để mở màn hình bảng xếp hạng gốc của Google.
- Tên hiển thị trên bảng toàn cầu là **tên hồ sơ Play Games** của người chơi. Tên tự đặt trong game không bao giờ rời khỏi máy.
- Trên máy không có Play Games (PC, iOS, bản build chưa bật plugin), tính năng tự tắt và không gây lỗi.

## Việc cần làm trên Play Console (chủ tài khoản tự làm)
Tên menu có thể hơi khác theo thời điểm; tài liệu gốc: <https://developer.android.com/games/pgs/console/setup>.

1. **Tạo app** `com.jellydash.game` trong Play Console (nếu chưa có).
2. Vào **Play Games Services → Thiết lập và quản lý (Setup and management) → Cấu hình (Configuration)**:
   - chọn tạo dự án Play Games mới;
   - ghi lại **Project ID / Game ID**, một dãy số khoảng 12 chữ số.
3. **Thông tin xác thực (Credentials) → Thêm (Android)**:
   - Play Console sẽ yêu cầu tạo *OAuth consent screen* và một *OAuth client* loại Android trên Google Cloud;
   - package name: `com.jellydash.game`;
   - **SHA-1**: thêm đủ các khóa ký bên dưới (mỗi SHA-1 một OAuth client nếu cần).

   | Khóa ký | Dùng khi | SHA-1 |
   |---|---|---|
   | Khóa thử mà Claude dùng để ký các APK gửi bạn | thử bản APK cài tay | `CA:4E:EF:41:CB:54:A9:ED:B3:17:9F:14:F9:78:C3:42:08:D2:9C:1F` |
   | Upload key của bạn | bản build bạn tự ký | `keytool -list -v -keystore <file>` |
   | Khóa **Play App Signing** | bản cài từ Google Play | Play Console → Kiểm tra và phát hành → Tính toàn vẹn của ứng dụng → Ký ứng dụng |

4. **Bảng xếp hạng (Leaderboards) → Thêm bảng xếp hạng**:
   - tên: "Kỷ lục" (thêm bản dịch "Best score");
   - định dạng: *Số (Numeric)*;
   - thứ tự: *Lớn hơn là tốt hơn (Larger is better)*.

   Có thể đặt giới hạn điểm để chặn điểm vô lý, ví dụ tối đa 10.000.000. Ghi lại **Leaderboard ID** (dạng `CgkI…`).
5. **Người thử nghiệm (Testers)**: thêm Gmail của những người sẽ thử. Trước khi cấu hình Play Games được *xuất bản*, chỉ tester mới đăng nhập được.
6. Gửi cho Claude **Game ID** và **Leaderboard ID**. Hai mã này không bí mật và được lưu trong repo.

## Việc Claude làm khi có ID
Mỗi bước dưới đây đã được thử trên một bản sao của dự án với ID giả: APK build và ký được; manifest có `com.google.android.gms.games.APP_ID` và đăng ký plugin; các test vẫn qua.

1. Bật plugin trong `project.godot`:
   - thêm `"res://addons/GodotPlayGameServices/plugin.cfg"` vào `[editor_plugins]`;
   - thêm autoload `GodotPlayGameServices`.
2. Ghi `godot_play_game_services/game_id="<Game ID>"` vào các preset Android trong `export_presets.cfg`. Khi plugin đang bật mà Game ID còn trống, Gradle sẽ báo lỗi, vì vậy plugin chỉ được bật khi đã có ID.
3. Ghi `"leaderboard_id": "<Leaderboard ID>"` vào `data/config/online_config.json`.
4. Nâng phiên bản, chạy test, build APK/AAB.
5. Phần chỉ thử được trên điện thoại thật có tài khoản tester:
   - đăng nhập;
   - gửi điểm;
   - xem bảng.

## Quyền riêng tư
- Khi người chơi đăng nhập Play Games, Google xử lý tài khoản Play Games, điểm số và tên/ảnh hồ sơ hiện công khai trên bảng xếp hạng.
- Game không tự gửi gì khác.
- Chính sách quyền riêng tư (`docs/PRIVACY_POLICY.md`, `docs/privacy_policy.html`) đã có mục này.
- Mục Data safety trên Play Console cần đối chiếu lại hướng dẫn mới nhất của Google cho Play Games Services trước khi nộp.
