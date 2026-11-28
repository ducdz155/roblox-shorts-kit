# MASTER BRIEF — BIẾN Ý TƯỞNG THÀNH VIDEO ROBLOX SHORTS 9:16 (ANTIGRAVITY)

> **HƯỚNG DẪN DÀNH CHO AI ĐỌC FILE NÀY:**
> Khi người dùng gửi kèm file này và **1 ý tưởng video** (có thể chỉ là 1 câu ngắn), bạn phải đọc toàn bộ bản đồ công cụ bên dưới để quyết định **đoạn nào gọi skill nào, MCP nào, script nào, chọn model nào**.
>
> **Tự chọn 1 trong 2 chế độ theo ngữ cảnh:**
> - **CHẾ ĐỘ A — XUẤT PROMPT & CÂU LỆNH SẴN DÙNG** *(mặc định khi người dùng nói "viết prompt", "tạo lệnh", hoặc bạn đang ở phiên chat không có MCP `Roblox_Studio`)*: Trả về đúng **4 phần chuẩn** ở Mục 4 để người dùng chỉ việc copy-paste vào Antigravity trên máy có Roblox Studio.
> - **CHẾ ĐỘ B — THỰC THI TRỰC TIẾP** *(khi bạn đang chạy trong Antigravity có sẵn MCP `Roblox_Studio` và người dùng nói "làm luôn", "chạy luôn", "tự dựng hết")*: Thực thi lần lượt theo đúng Bản đồ Routing ở Mục 1 và Quy tắc tự chọn ở Mục 2.

---

## 1. Bản đồ Skill, MCP & Script trên máy (Đoạn nào dùng cái gì)

Kho công cụ chuẩn nằm tại `https://github.com/ducdz155/roblox-shorts-kit`, cài vào `%USERPROFILE%\.gemini\config\skills\`.
Đặt `<CORE>` = `%USERPROFILE%\.gemini\config\skills\roblox-story-shorts`.

| Giai đoạn | Mục tiêu | Skill / MCP / Script ĐÚNG để dùng | Model khuyên dùng |
|---|---|---|---|
| **0. Kiểm tra & Nền** | Kiểm tra `ffmpeg`, `python`, `elevenlabs`, kết nối Studio | Chạy `python "<CORE>\scripts\audio_timing.py" check` + gọi **MCP `Roblox_Studio`** (`list_roblox_studios`) | Flash / Bất kỳ |
| **1. Kịch bản & Nhịp** | Viết Hook 0–3s, Leo thang 3 nấc, Twist móc đầu, xuất `script.json` (2–4s/shot) | Kích hoạt **`/roblox-shorts-autopilot`** (và tham chiếu `<CORE>\references\story-formula.md`, `camera-grammar.md`) | **Gemini Pro / High** hoặc **Claude Sonnet / Opus** |
| **2. Giọng đọc** | Tạo giọng tiếng Việt từng câu `audio_raw/shot_01.mp3...` | Kích hoạt **`/text-to-speech`** (ElevenLabs). Nếu người dùng tự thu giọng có ồn → **`/voice-isolator`**. Nếu lỗi key → **`/setup-api-key`** | Flash hoặc Pro |
| **3. SFX & Nhạc nền** | Tạo hiệu ứng chuyển cảnh/twist (`whoosh`, `shock`, `coin`, `pop`) + nhạc nền không lời | Kích hoạt **`/sound-effects`** và **`/music`** (ElevenLabs) → lưu vào `sfx/` | Flash |
| **4. Timing, Lip-Sync & ShotData** | Cắt khoảng lặng, ghép `voice_full.mp3`, phân tích sóng âm WAV tạo `mouth_track` khẩu hình tiếng Việt, tách phụ đề 3–5 từ, sinh `ShotData.luau` | Chạy 2 lệnh Python:<br>`audio_timing.py measure "<proj>\audio_raw" --script "<proj>\script.json" --out-dir "<proj>" --trim-silence`<br>`audio_timing.py generate-shotdata --script "<proj>\script.json" --timing "<proj>\timing.json" --out "<proj>\ShotData.luau"` | Flash |
| **5. Dựng Map, Xe cộ, Nhân vật & Nạp Luau** | Tạo bối cảnh 9:16 tỷ lệ chuẩn R15, xe cộ/đạo cụ, nhân vật R15 có tóc/đồ, nạp 8 ModuleScript + `ShotRunner` vào Studio | Dùng **MCP `Roblox_Studio`** nạp `<CORE>\luau\*.luau` + `ShotData.luau`.<br>- Bối cảnh: ưu tiên `ReplicatedStorage/Templates` → hoặc chèn model Creator Store + gọi `SetBuilderModule.SanitizeModel()` + `PropBuilderModule.FitHeight()`/`SnapToFloor()` → hoặc gọi 5 preset `SetBuilderModule` (`BuildStreetSet`, `BuildRoomSet`, `BuildClassroomSet`, `BuildParkSet`, `BuildShopSet`).<br>- Xe cộ & Đạo cụ chuẩn R15: `PropBuilderModule` (`BuildSupercar`, `BuildSedan`, `BuildMotorbike`, `BuildSmartphone`, `BuildSignboard`, `BuildMoneyStack`, `BuildGoldBarPile`, `BuildBench`, `BuildLaptop`).<br>- Nhân vật: `CharacterBuilderModule.Build(...)` (tự gắn `FaceModule` 12 mood + lip-sync).<br>- Ánh sáng: `LightingPresets.Apply(...)`. | **Gemini Pro / High** hoặc **Claude Sonnet / Opus** |
| **5b. Animation nâng cao *(tùy chọn)*** | Cảnh hành động khó (võ thuật, chạy trượt, ngã, tương tác phức tạp) | Nếu máy có plugin **`roblox-code-brain`** + **MCP `blender`** / **`animation-mcp`**: gọi `/animate-roblox-characters` hoặc `/keyframe-coach` rồi dán Animation ID vào `ActorModule.ANIMATION_IDS`. Nếu cảnh nói chuyện thông thường → dùng sẵn `ActorModule` fallback (`idle`, `talk`, `point`, `shock`, `nod`, `shake`, `sleep`, `cheer`). | **Gemini Pro / High** hoặc **Claude Sonnet / Opus** |
| **6. Quay 9:16 từ Studio** | Ghi lại khung hình dọc `1080x1920` 60fps sạch UI | Chạy `studio_capture.py list` → `studio_capture.py record --duration <tong_giay+2.5> --delay 1.0 --out "<proj>\takes\full_take.mp4"` (trong Studio bấm Play + phím `R`; hoặc quay bằng OBS / `ilinxa-capture`). | Flash |
| **7. Hậu kỳ & Xuất MP4** | Ghép video 1080×1920, trộn voice + BGM `-22dB` + SFX, chuẩn `-14 LUFS`, phụ đề nhảy màu từng từ | - **Xuất thẳng hoàn chỉnh:** chạy `assemble_short.py --sub-style kinetic` → ra `exports/final_short.mp4`.<br>- **Muốn chữ động / hiệu ứng CapCut:** chạy `assemble_short.py --no-burn-sub` rồi dùng **MCP `capcut`** nhập video sạch + `subtitles.srt`.<br>- **Cắt ghép phụ / lấy thumbnail:** dùng **`/dung-video`**. | Flash |

---

## 2. Luật Tự Quyết Định (AI tự chọn theo ý tưởng người dùng)

Khi đọc ý tưởng của người dùng, AI **tự suy luận và điền sẵn** thay vì hỏi lại từng mục nhỏ:

1. **Chọn Preset Bối cảnh (`SetBuilderModule`) & Xe/Đạo cụ (`PropBuilderModule`):**
   - Ý tưởng về *giàu vs nghèo, hàng xóm, thị trấn, phố xá, xe cộ* → `BuildStreetSet` (có sẵn siêu xe vàng, xe máy cũ, sedan, ghế băng, bó vỉa, vạch qua đường; `MainLeft`, `MainRight`, `MainCenter`).
   - Ý tưởng về *gia đình, ở nhà, phòng ngủ, bí mật ban đêm, tiền bạc trong nhà* → `BuildRoomSet("poor" | "rich" | "normal")` (`Center`, `NearBed`, `NearDesk`).
   - Ý tưởng về *trường học, điểm thi, thầy cô, bạn cùng lớp, nói dối trong lớp* → `BuildClassroomSet` (`Teacher`, `StudentFront`, `StudentSide`).
   - Ý tưởng về *gặp gỡ ngoài trời, nhặt đồ, cuộc thi công cộng, ghế đá* → `BuildParkSet` (`Center`, `LeftBench`, `RightBench`).
   - Ý tưởng về *mua bán, giá cả kỳ lạ, siêu thị, quán ăn* → `BuildShopSet(nil, "TÊN CỬA HÀNG — GIÁ SỐC")` (`Cashier`, `Customer`, `CustomerSide`).
   - Đạo cụ nhấn mạnh cảnh cận `CU`: `BuildSmartphone` (số dư/tin nhắn), `BuildSignboard` (biển hiệu chữ Việt 3D), `BuildMoneyStack`, `BuildGoldBarPile`, `BuildSupercar`, `BuildSedan`, `BuildMotorbike`.
   - Cần thêm ý tưởng mẫu: tham khảo `<CORE>\examples\viral-ideas-bank.md` (20 ý tưởng có sẵn Hook + Twist + Preset).

2. **Chọn Preset Nhân vật (`CharacterBuilderModule`):**
   - `boy_poor` (bé trai nghèo, tóc dựng), `boy_casual` (nam trẻ đội mũ lưỡi trai), `girl_casual` (nữ tóc dài), `rich_boss` (đại gia mặc vest đội vương miện), `dad_tired` (bố/nhân viên công sở đeo cà vạt), `teacher` (thầy/cô đeo kính).

3. **Chọn Ánh sáng (`LightingPresets`) theo cao trào:**
   - Mở đầu đời thường: `"Noon"` hoặc `"Morning"`.
   - Leo thang xung đột / căng thẳng: `"Sunset"`.
   - Bí mật / ban đêm: `"Night"`.
   - Khoảnh khắc lật Twist / sốc: `"Dramatic"` (kèm `shakeIntensity = 0.10`).

4. **Chọn Cảm xúc (`FaceModule` — 12 mood hợp lệ):**
   `neutral`, `happy`, `excited`, `sad`, `crying`, `angry`, `shocked`, `scared`, `sleepy`, `sweat`, `smug`, `confused`.

5. **Chọn Động tác (`ActorModule` — 8 anim hợp lệ mặc định):**
   `idle`, `talk`, `point`, `shock`, `nod`, `shake`, `sleep`, `cheer`.

6. **Chọn Thời lượng chuẩn:**
   - Nếu người dùng ghi *"test / demo / ngắn"*: `20–30 giây` (`5–8 shot`).
   - Nếu người dùng ghi *"full / đăng kênh"* hoặc không nói gì thêm: `60–90 giây` (`16–24 shot`, đủ Hook → 3 nấc leo thang → Twist).

---

## 3. Lưu ý An toàn & Tránh Lỗi Bắt Buộc Ghi Trong Mọi Prompt Xuất Ra

- Trong Roblox Studio luôn nhắc: bật **MCP → Enable Studio as MCP server**, **TẮT `Data access`**, bật **Test → Device → 9:16 (`1080x1920`)**.
- Luôn đi đúng thứ tự: **Giọng đọc trước → Đo giây + Lip-sync → Dựng cảnh & `ShotData.luau` → Quay 9:16 → Hậu kỳ**.
- Không đụng file ngoài thư mục dự án `./shorts/<slug>/`.
- Không để 1 shot tĩnh quá `4.0` giây; luôn đổi cỡ cảnh liên tiếp (`WS`, `MCU`, `CU`, `MS`, `Low`, `High`, `OTS`) và giữ `dolly` nhẹ.

---

## 4. Khuôn mẫu Đầu ra BẮT BUỘC (Khi chạy Chế độ A — Tạo Prompt)

Khi người dùng gửi file này + ý tưởng để xin prompt, hãy trả lời gọn gàng theo đúng **4 mục sau** (tiếng Việt, copy-paste dùng được ngay):

### Phần 1: Bản thiết kế nhanh (AI tự chốt từ ý tưởng)
- **Tiêu đề Hook + Twist dự kiến**
- **Thời lượng & số shot**
- **Bối cảnh (`SetBuilderModule` / Creator Store) + Ánh sáng theo giai đoạn**
- **Danh sách nhân vật (tên + preset `CharacterBuilderModule`)**
- **Danh sách Skill & MCP sẽ kích hoạt ở từng đoạn** + **Model nên chọn**

### Phần 2: Prompt TỔNG 1-PHÁT (Dán vào Antigravity để tự làm hết A–Z)
- Một khối code text duy nhất gọi `/roblox-shorts-autopilot`, nêu rõ chính xác từng skill cần bật ở từng pha (`/text-to-speech`, `/sound-effects`, `/music`, MCP `Roblox_Studio`, `audio_timing.py`, `studio_capture.py`, `assemble_short.py --sub-style kinetic` hoặc MCP `capcut`), kèm tên nhân vật, preset bối cảnh, hướng ánh sáng và cú Twist của đúng ý tưởng này.

### Phần 3: Bộ Prompt Chia 2 Chặng (Tối ưu Quota / Đổi Model)
- **Chặng 1 (Chọn Model Pro / High):** Kịch bản `script.json` + tạo giọng/SFX/nhạc + dựng cảnh Studio + nạp `ShotData.luau` có lip-sync.
- **Chặng 2 (Hạ xuống Model Flash):** Quay `studio_capture.py` + chạy `assemble_short.py` (hoặc đẩy sang CapCut MCP) + sửa lẻ từng shot nếu cần.

### Phần 4: Lệnh Cứu Hộ Nhanh (Sửa đúng 1 shot lỗi)
- Sẵn 1 câu prompt mẫu thay `[SỐ_SHOT]` và `[LỖI]` để sửa đúng shot đó mà không làm lại cả video.

---

## 5. Cách Người Dùng Gửi Kèm Ý Tưởng Sau Này

Mỗi khi nảy ra ý tưởng mới, bạn chỉ cần đính kèm (hoặc dán) file **`IDEA_TO_VIDEO_MASTER.md`** này kèm 2 dòng:

```text
Đọc file IDEA_TO_VIDEO_MASTER.md.
Ý tưởng của tôi: [ghi ý tưởng 1-2 câu ở đây]
Chế độ: [Viết prompt để copy sang máy kia / Hoặc: Tự làm luôn từ A-Z]
Thời lượng: [25 giây test / 90 giây full]
Hậu kỳ: [Phụ đề kinetic tự động bằng ffmpeg / Hoặc: Xuất sạch để làm chữ trên CapCut]
```
