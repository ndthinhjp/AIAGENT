# JELLY DASH – Design System (Phase 1)

Nguồn duy nhất: `scripts/ui/design_tokens.gd`. Theme sinh tự động bởi `scripts/ui/ui_theme.gd`.

## Màu
| Token | Hex | Dùng cho |
|---|---|---|
| JELLY_PINK | `#ff5fa2` | Màu chủ đạo, nút chính (PLAY, Chơi lại), Jelly mặc định, chữ "JELLY" |
| CANDY_PURPLE | `#9466ff` | Nút phụ, chữ "DASH", slogan, tiêu đề GAME OVER |
| SKY_BLUE | `#4fc3ff` | Bầu trời, nút Privacy, giọt thạch logo |
| MINT_GREEN | `#4ddba6` | Toggle bật, lựa chọn ngôn ngữ đang chọn, cỏ |
| LEMON_YELLOW | `#ffd23f` | Nhấn: Shop, NEW BEST, cúp |
| CREAM_WHITE | `#fff8ec` | Nền card, nút trung tính |
| INK | `#3a2357` | Chữ chính (không dùng đen thuần) |

Mỗi màn hình có một màu chủ đạo: Home = hồng, Settings = cream + tím, Game Over = cream + hồng.

## Chữ
- Tiêu đề / số / nút: **Baloo 2 ExtraBold (800)**. Nội dung: **Nunito Bold (700)**. Cả hai phủ 100% ký tự tiếng Việt (có test tự động).
- Thang: Logo 118 · Title 64 · H1 46 · Button 38 · H2 36 · Body 26 · Caption 21 · Score 64 (px logic tại 1280×720).
- Chữ trắng trên nền màu luôn có viền tối 10 px cùng tông → đọc rõ trên mọi nền.

## Kích thước & khoảng cách
- Spacing 4/8/16/24/32/48. Lề an toàn tối thiểu 24 px + safe area của thiết bị.
- Bo góc 14/24/36/pill. Vùng chạm tối thiểu 96 px logic (≈48 dp).
- Nút "candy": mặt màu + cạnh đáy đậm 8 px (cảm giác 3D), nhấn: co 92% + bật lại đàn hồi + âm click.

## Nhân vật Jelly
Superellipse bo tròn, đáy rộng hơn (khuôn thạch), gradient dọc, viền tối mềm, lõi sáng trong suốt, bong bóng bên trong, 2 điểm highlight (ánh sáng từ trên-trái — thống nhất toàn game), má hồng. 7 biểu cảm: HAPPY, FOCUS, SURPRISED, SCARED, SAD, EXCITED, DIZZY. Squash & stretch bằng lò xo (anticipation khi nhảy, follow-through khi tiếp đất).

## Tự kiểm tra (Phase 1)
| Câu hỏi | Kết quả |
|---|---|
| Logo cân đối? | Có – 2 dòng xếp chồng, giọt thạch điểm nhấn, slogan trên pill |
| Font phù hợp, dễ đọc? | Có – kiểm tra ảnh chụp vi/en ở 16:9, 20:9, 4:3 |
| Nhân vật nổi bật? | Có – Jelly lớn ở Home, có quầng sáng nền |
| Màu hài hòa? | Có – bảng màu pastel, chủ đạo hồng/tím |
| Nút dễ thao tác? | Có – tối thiểu 96 px, nút chính 118–126 px cao |
| Hai ngôn ngữ cùng chất lượng bố cục? | Có – nút tự giãn theo chữ, không cắt/tràn |
| Các màn hình đồng nhất? | Có – cùng card, nút, icon, typography |
