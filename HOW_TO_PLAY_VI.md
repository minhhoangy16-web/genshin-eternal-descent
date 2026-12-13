# Hướng dẫn chạy game — GENSHIN: ETERNAL DESCENT (Milestone 5)

## Bước 1 — Cài Godot (chỉ làm 1 lần)
1. Mở trình duyệt, vào **godotengine.org** → bấm **Download**.
2. Chọn **Godot Engine (bản Standard)** — KHÔNG chọn bản ".NET".
3. File tải về là file .zip. Giải nén ra (chuột phải → *Extract All*). Bên trong có file `Godot_v4.x-stable_win64.exe`. Godot không cần cài đặt — chỉ cần nhấp đúp file .exe này để mở.

## Bước 2 — Giải nén dự án
1. Giải nén file `GenshinEternalDescent.zip` vào một thư mục dễ tìm, ví dụ `Documents\GenshinEternalDescent`.
2. Bên trong phải thấy file **project.godot**.

## Bước 3 — Mở dự án trong Godot
1. Mở Godot (nhấp đúp file .exe). Cửa sổ **Project Manager** hiện ra.
2. Bấm nút **Import** (góc trên bên trái).
3. Bấm **Browse**, đi tới thư mục `GenshinEternalDescent`, chọn file **project.godot** → **Open**.
4. Bấm **Import & Edit** (hoặc **Import**). Nếu Godot hỏi về việc chuyển đổi sang phiên bản mới hơn → bấm **OK / Convert**.
5. Lần đầu mở, Godot mất vài giây để "import". Chờ đến khi thanh tiến trình biến mất.

## Bước 4 — Chơi
- Bấm phím **F5** (hoặc nút ▶ hình tam giác ở góc trên bên phải).
- Menu chính hiện ra → bấm **Start Journey** (lần sau là **Continue**). Bạn sẽ vào **thành Mondstadt**.
- Ở Mondstadt, đi lại bằng WASD và bấm **E** khi đứng gần:
  - **Domain Gate** (cổng tím, bên phải): chọn vũ khí, chọn nguyên tố, rồi bấm **Begin Descent**.
  - **Tượng Thất Thần** (giữa, phía trên): dùng **Starglitter** mua nâng cấp vĩnh viễn (máu, sức mạnh, hồi máu, hồi sinh 1 lần...).
  - **Venti**: kể chuyện. Câu chuyện tiến triển dần theo quá trình chơi.
  - **Katheryne**: bảng thành tích và các lượt chơi gần nhất.
  - **Lisa**: mở khóa người ban chúc phúc mới (Xiangling, Fischl, Xingqiu, Nahida), thánh di vật mới và **nguyên tố Nham (Geo)**.
  - **Amber**: đi đến sân tập.
- Game **tự lưu** sau mỗi thay đổi. Chết thì vẫn giữ Starglitter và mọi nâng cấp.
- **Training Arena** = sân tập 3 đợt quái (chỉ để luyện tay, không mở khóa vũ khí).

### Một lượt "Descent" diễn ra thế nào
1. Mỗi lượt có **9 phòng**. Diệt hết quái → phần thưởng hiện giữa phòng → đi tới và bấm **E** để nhận.
2. Phần thưởng thẻ bài: chọn **1 trong 3 thẻ** (bấm chuột hoặc phím 1/2/3).
3. Nhận xong, các **cửa ở bức tường phía trên** mở ra. Biểu tượng trên cửa cho biết phòng sau thưởng gì. Đứng gần cửa và bấm **E**.
4. Bấm **Tab** (hoặc **M**) để xem **bản đồ** cả lượt chơi.
5. Phòng đặc biệt: **Tượng Thất Thần** (hồi 40% máu), **quầy của Marjorie** (tiêu Mora, bấm Buy 2 lần để xác nhận), **kho báu** (chọn thánh di vật), **phòng tinh nhuệ** (quái mạnh hơn, thưởng tốt hơn), phòng 9 là **Guardian**.
6. Chết là hết lượt — làm lại từ đầu với chúc phúc mới.

### Phản ứng nguyên tố (Milestone 3)
Aether dùng Phong (Anemo). Các nguyên tố khác đến từ **quái**, **bẫy trên sàn** và **chúc phúc**. Khi hai nguyên tố gặp nhau sẽ xảy ra phản ứng:
| Phản ứng | Cách tạo | Hiệu ứng |
|---|---|---|
| Swirl (Khuếch tán) | Phong + Hỏa/Thủy/Lôi/Băng | Lan nguyên tố sang quái xung quanh |
| Vaporize / Melt | Hỏa + Thủy / Hỏa + Băng | Đòn đánh mạnh gấp 1,5–2 lần |
| Overloaded | Hỏa + Lôi | Nổ, hất văng quái |
| Superconduct | Băng + Lôi | Quái nhận thêm 40% sát thương vật lý |
| Electro-Charged | Thủy + Lôi | Giật điện nhiều lần, lan sang quái đang ướt |
| Frozen | Thủy + Băng | Quái bị đóng băng; đòn tụ lực đập vỡ băng (Shatter) |
| Burning | Thảo + Hỏa | Cháy, mất máu dần |
| Bloom | Thảo + Thủy | Tạo hạt Thảo; gặp Lôi thành đạn đuổi, gặp Hỏa thì nổ lớn |
| Crystallize | Nham + Hỏa/Thủy/Lôi/Băng | Rơi pha lê — bước lên để nhận khiên |

- **Slime nguyên tố** luôn mang nguyên tố của nó. Khi chết, nó để lại vũng nguyên tố.
- **Bẫy trên sàn**:
  - Vũng nước, cỏ, điện tĩnh: chỉ ảnh hưởng quái.
  - Than hồng: làm bạn bỏng nhẹ.
  - Băng: làm bạn chậm lại.
  - Miệng lửa và trụ điện: phát sáng cảnh báo rồi mới phun hoặc giật. Thấy cảnh báo thì tránh ra.
- Thả Palm Vortex (chuột phải) lên vũng nước hoặc than hồng để **hút nguyên tố** đó vào lốc xoáy.
- Trên bản đồ (Tab), **viên ngọc màu** cạnh mỗi phòng cho biết nguyên tố của phòng.
- **Người ban chúc phúc mới**:
  - Xiangling: Guoba phun lửa.
  - Fischl: quạ Oz bắn sét.
  - Xingqiu: kiếm nước xoay quanh bạn.
  - Nahida: thêm nguyên tố Thảo vào đòn đánh.

### Trùm Maguu Kenki (phòng 9)
- **Giai đoạn 1:**
  - Chém 3 nhát: hình quạt đỏ hiện trước mỗi nhát. Đứng xa hoặc lướt né.
  - Lao chém: một đường kẻ đỏ hiện ra. Bước ra khỏi đường đó.
  - Bão gió: vòng tròn đỏ quanh hắn. Chạy ra ngoài vòng.
- **Giai đoạn 2 (66% máu):**
  - Bắn quạt băng: trúng sẽ bị chậm.
  - Hai bóng phân thân: lao qua chỗ bạn đứng theo đường kẻ đỏ.
- **Giai đoạn 3 (33% máu):**
  - Mưa băng: vòng tròn rơi quanh bạn, để lại vũng băng.
  - **Kenki's Judgment:** hắn nhảy ra giữa sân và gồng 2,3 giây. Cả sân bị đánh, **trừ vòng xanh quanh hắn**. Hãy chạy LẠI GẦN hắn! Lúc gồng, hắn nhận thêm 30% sát thương.
- **Thanh vàng dưới thanh máu là "Poise":** đánh liên tục, nhất là dùng phản ứng nguyên tố và đòn tụ lực, sẽ làm vỡ nó. Khi vỡ, hắn bị choáng 3,5 giây.
- Mỗi lần đổi giai đoạn, hắn bất tử một lúc và đẩy bạn ra. Không thể bỏ qua giai đoạn.
- Thắng hoặc thua đều hiện **màn hình tổng kết** (sát thương, phản ứng, chúc phúc...) và cho **Starglitter**. Starglitter được giữ lại để mua nâng cấp ở thành Mondstadt (Milestone 5).

### Nguyên tố Nham (Geo) và gặp gỡ trong hầm
- **Geo** mở khóa khi đánh bại Maguu Kenki lần đầu, hoặc mua ở chỗ Lisa:
  - Chuột phải: thiên thạch rơi xuống, để lại cột đá chắn đường.
  - Q: 4 đợt sóng đá, đồng thời làm nổ các cột đá.
- Ở **phòng 3** luôn có một **cuộc gặp gỡ** (biểu tượng bong bóng hồng trên bản đồ). Bạn sẽ gặp Bennett, Furina, Nahida hoặc Venti, và chọn 1 trong 2 phần thưởng.

### Mở khóa vũ khí
- **Claymore**: vượt tổng cộng 5 phòng trong các lượt Descent.
- **Polearm**: hoàn thành một lượt Descent (thắng Guardian).
- **Bow**: hạ 10 Hilichurl cung thủ. **Catalyst**: kích hoạt 15 lần Swirl.

### Điều khiển
| Phím | Hành động |
|---|---|
| W A S D | Di chuyển |
| Chuột | Ngắm |
| Chuột trái | Chém (bấm liên tục = combo 4 đòn) |
| Giữ chuột trái rồi thả | Đòn tụ lực (chém xoay 360°) |
| Chuột phải | Kỹ năng Phong — Palm Vortex (hút quái lại rồi nổ) |
| Q | Bộc phá Phong — Gust Surge (lốc xoáy, cần đầy thanh năng lượng) |
| Space | Lướt né (bất tử trong lúc lướt, đi xuyên quái) |
| E | Tương tác (nhận thưởng, vào cửa, tượng, quầy hàng, rương) |
| Tab / M | Mở/đóng bản đồ |
| 1 / 2 / 3 | Chọn thẻ phần thưởng |
| Esc | Tạm dừng |
| F1 | Bật/tắt dòng hướng dẫn |

### Mẹo
- Vòng tròn đỏ dưới đất = Hilichurl sắp đập vào đó. Lướt ra ngoài!
- Đường kẻ đỏ = cung thủ đang ngắm. Khi đường kẻ chuyển đậm = sắp bắn → lướt sang ngang.
- Abyss Mage có khiên lửa: đòn Phong (chuột phải, Q) phá khiên nhanh gấp 1,6 lần. Phá khiên xong nó bị choáng 2,4 giây.
- Dùng Palm Vortex lên Abyss Mage → **Swirl** lan lửa sang các quái xung quanh và lốc xoáy của bạn hút thêm nguyên tố Hỏa.

## Danh sách kiểm tra 5 phút (giúp mình biết cái gì chạy được)
1. Menu chính hiện ra, có hình Aether đứng trên vách đá → ✅/❌
2. Bấm New Run → vào màn chơi, nhân vật đi được bằng WASD → ✅/❌
3. Chuột trái chém được, quái bị đẩy lùi, hiện số sát thương → ✅/❌
4. Space lướt được, chuột phải tạo lốc nhỏ, Q dùng được khi thanh năng lượng đầy → ✅/❌
5. Diệt hết quái phòng 1 → có phần thưởng, bấm E → hiện 3 thẻ → chọn 1 → cửa mở → ✅/❌
6. Bấm Tab → thấy bản đồ 9 phòng, có viên ngọc màu cạnh phòng → ✅/❌
7. Gặp Slime màu, đánh chết → có vũng nguyên tố trên sàn → ✅/❌
8. Thấy chữ phản ứng (Swirl, Frozen, Vaporize…) hiện lên khi chiến đấu → ✅/❌
9. Đến phòng 9 gặp Maguu Kenki, có thanh máu lớn phía trên → ✅/❌
10. Thắng hoặc thua → màn hình tổng kết hiện ra, nút **Return to Mondstadt** đưa bạn về thành → ✅/❌
11. Ở Mondstadt nói chuyện với Venti, mua 1 nâng cấp ở Tượng Thất Thần, tắt game rồi mở lại → nâng cấp vẫn còn → ✅/❌

## Nếu có lỗi
1. Ở dưới cùng cửa sổ Godot, bấm tab **Output** (và tab **Debugger** → **Errors** nếu game bị dừng).
2. Chụp màn hình (phím **Windows + Shift + S**) hoặc bôi đen dòng chữ màu đỏ → chuột phải → **Copy**.
3. Dán vào chat cho mình, kèm một câu mô tả bạn đang làm gì khi lỗi xảy ra. Bạn không cần hiểu lỗi — mình sẽ sửa.

## Chạy bộ kiểm tra tự động (QA)
1. Trong Godot, bấm **Ctrl+O**, gõ `res://scenes/tests/qa_runner.tscn` rồi Enter.
2. Bấm **F6** (chạy cảnh hiện tại). Đợi khoảng 8–9 phút — game sẽ tự đánh, tự lướt, tự dùng chiêu.
3. Kết quả nằm ở dòng cuối tab **Output** ("QA RESULT: … passed, … failed") và trong file `docs/QA_REPORT.txt`.
