---
name: roblox-story-shorts
description: >-
  Tạo video YouTube/TikTok Shorts kể chuyện dọc 9:16 (kiểu "Ở thế giới này…")
  quay trực tiếp trong Roblox Studio qua MCP Roblox_Studio, kết hợp ElevenLabs
  (giọng đọc, SFX, nhạc nền) và ffmpeg/CapCut hậu kỳ — hoàn toàn miễn phí,
  không cần Pass. Dùng khi người dùng muốn làm video kể chuyện trong Roblox
  Studio, lên kịch bản Short, dựng cảnh và quay camera 9:16, sửa một shot cụ
  thể, hoặc ghép voice/SFX/phụ đề thành video hoàn chỉnh.
---

# Roblox Story Shorts (Bản tự chủ – Không cần Pass)

Quy trình 6 bước chuẩn hóa để sản xuất video Short kể chuyện tiếng Việt (dọc `9:16`, 30 giây – 2,5 phút) bằng **MCP `Roblox_Studio`** + **ElevenLabs skills** (hoặc giọng tự thu) + **`ffmpeg` / MCP `capcut`**.

> **Nguyên tắc vàng:**
> 1. Luôn nói chuyện với người dùng bằng **tiếng Việt tự nhiên, ngắn gọn**.
> 2. **Không bao giờ** tự ý sửa hoặc xóa file gốc bên ngoài thư mục dự án video hiện tại (`<project>`).
> 3. **Duyệt xong bước nào mới chạy bước kế tiếp** (nhất là Kịch bản và Bố cục cảnh).
> 4. **Làm giọng đọc trước, đo giây chính xác, rồi mới dựng Shot Plan và quay camera.** Không quay trước rồi mới ghép giọng.
> 5. Ưu tiên dùng tài nguyên có sẵn trong `StoryTemplate.rbxl` hoặc Roblox Creator Store/Catalogue; chỉ tạo khối `Part` đơn giản khi thật sự cần đạo cụ phụ.

---

## Kiểm tra môi trường trước khi chạy (Bước 0)

Chạy script kiểm tra trong thư mục của skill:

```powershell
python "<skill_dir>/scripts/audio_timing.py" check
```

Đồng thời kiểm tra:
1. **MCP `Roblox_Studio`**: gọi tool kiểm tra kết nối (ví dụ `list_roblox_studios`) để chắc chắn Roblox Studio đang mở một Place. Nếu chưa thấy, nhắc người dùng mở Roblox Studio → bật **MCP → Enable Studio as MCP server** (và **tắt Data access**).
2. **Thư mục dự án `<project>`**: mỗi video nằm trong một thư mục riêng gồm:
   ```text
   <project>/
   ├── script.json          # Kịch bản chia theo từng câu + mô tả shot
   ├── audio_raw/           # File giọng từng câu (shot_01.mp3, shot_02.mp3...)
   ├── audio_clean/         # File giọng đã cắt khoảng lặng + voice_full.mp3
   ├── sfx/                 # Hiệu ứng âm thanh + sfx_plan.json
   ├── timing.json          # Thời lượng từng shot khớp chính xác giọng đọc
   ├── subtitles.srt        # Phụ đề cụm ngắn 3-5 từ
   ├── takes/               # Video quay từ Roblox Studio (full hoặc từng shot)
   └── exports/             # Video thành phẩm 1080x1920 (-14 LUFS)
   ```

---

## Quy trình 6 bước

### Bước 1: Tiền đề & Kịch bản (Chờ người dùng duyệt)
1. Đọc [references/story-formula.md](./references/story-formula.md) để giữ đúng nhịp viral Shorts (Hook 0–3s, 3 nấc leo thang, cú Twist móc lại câu mở đầu).
2. Nếu người dùng chỉ đưa 1 ý tưởng ngắn, đề xuất **3 hướng tiền đề + tiêu đề** để họ chọn 1.
3. Viết kịch bản chia thành từng **câu/shot ngắn (2–4 giây/câu)** lưu vào `<project>/script.json` theo cấu trúc:
   ```json
   {
     "title": "Ở thế giới này, ai càng ngủ nhiều càng giàu",
     "aspect": "9:16",
     "lighting_default": "Noon",
     "shots": [
       {
         "id": 1,
         "text": "Ở thị trấn này, ai càng ngủ nhiều thì tài khoản càng nhảy số.",
         "mood": "neutral",
         "shot_type": "WS",
         "visual": "Toàn cảnh góc phố nắng gắt: bên trái nhà gỗ cũ, bên phải biệt thự vàng.",
         "sfx": "whoosh"
       }
     ]
   }
   ```
4. Cho người dùng xem kịch bản (và hỏi họ chọn **ElevenLabs TTS** hay **tự thu giọng**) → chỉ qua Bước 2 sau khi họ duyệt.

---

### Bước 2: Giọng đọc + SFX + Đo timing chính xác
1. **Giọng đọc:**
   * Nếu dùng **ElevenLabs**: kích hoạt skill `/text-to-speech`, tạo riêng từng file `audio_raw/shot_01.mp3`, `shot_02.mp3`, ... theo từng câu trong `script.json` (tách file theo shot giúp sửa 1 câu không phải tạo lại cả bài và đo timing chính xác tuyệt đối).
   * Nếu người dùng **tự thu**: tạo danh sách câu rõ ràng để họ thu vào `audio_raw/shot_01.wav` (có thể lọc nhiễu bằng `/voice-isolator` nếu cài).
2. **Đo thời lượng & cắt khoảng lặng:**
   ```powershell
   python "<skill_dir>/scripts/audio_timing.py" measure "<project>/audio_raw" --script "<project>/script.json" --out-dir "<project>" --trim-silence
   ```
   Lệnh này tự động tạo:
   * `<project>/audio_clean/voice_full.mp3` (giọng liền mạch, không khoảng lặng thừa)
   * `<project>/timing.json` (mốc `start`, `end`, `duration` chính xác đến 0.01s cho từng shot)
   * `<project>/subtitles.srt` (tự tách cụm 3–5 từ/dòng chuẩn phụ đề Shorts)
3. **SFX & Nhạc nền (tùy chọn nhưng rất nên có):**
   * Dùng `/sound-effects` tạo 3–5 SFX dùng lặp (`whoosh.mp3`, `pop.mp3`, `shock.mp3`, `coin.mp3`, `reveal.mp3`) vào `<project>/sfx/`.
   * Ghi mốc giây chèn SFX vào `<project>/sfx/sfx_plan.json` (dựa theo `start` trong `timing.json`).
   * Dùng `/music` (hoặc file nhạc không bản quyền của người dùng) lưu thành `<project>/sfx/bgm.mp3`.

---

### Bước 3: Nạp bộ khung Luau & Dựng cảnh trong Roblox Studio
1. Kiểm tra Place đang mở đã có bộ module trong `ReplicatedStorage/StoryKit/` chưa. Nếu chưa, dùng MCP `Roblox_Studio` nạp các module từ `<skill_dir>/luau/`:
   * `ReplicatedStorage/StoryKit/LightingPresets` ([LightingPresets.luau](./luau/LightingPresets.luau))
   * `ReplicatedStorage/StoryKit/FaceModule` ([FaceModule.luau](./luau/FaceModule.luau)) — có sẵn 12 cảm xúc + `PlayMouthTrack` lip-sync tiếng Việt
   * `ReplicatedStorage/StoryKit/ActorModule` ([ActorModule.luau](./luau/ActorModule.luau))
   * `ReplicatedStorage/StoryKit/PropBuilderModule` ([PropBuilderModule.luau](./luau/PropBuilderModule.luau)) — xe cộ tỷ lệ chuẩn R15 (siêu xe, sedan, xe máy Việt Nam), điện thoại số dư, bảng hiệu chữ Việt 3D, tiền/vàng, `SnapToFloor` & `FitHeight`
   * `ReplicatedStorage/StoryKit/SetBuilderModule` ([SetBuilderModule.luau](./luau/SetBuilderModule.luau)) — tự dựng 5 bối cảnh đẹp (Phố tương phản có sẵn xe, Phòng nội thất, Lớp học, Công viên, Siêu thị/Cửa hàng)
   * `ReplicatedStorage/StoryKit/CharacterBuilderModule` ([CharacterBuilderModule.luau](./luau/CharacterBuilderModule.luau)) — tự tạo nhân vật R15 mặc đồ + tóc 3D + phụ kiện
   * `ReplicatedStorage/StoryKit/DirectorModule` ([DirectorModule.luau](./luau/DirectorModule.luau))
   * `StarterPlayer/StarterPlayerScripts/ShotRunner` ([ShotRunner.client.luau](./luau/ShotRunner.client.luau))
2. **Dựng bối cảnh & nhân vật** vào `Workspace/StoryScene/`:
   * Đọc [references/template-setup.md](./references/template-setup.md).
   * Nếu Place đã có `ReplicatedStorage/Templates`, ưu tiên **Clone** từ đó.
   * Nếu Place trống, gọi `SetBuilderModule.BuildStreetSet()` (hoặc `BuildRoomSet` / `BuildClassroomSet`) và `CharacterBuilderModule.Build(...)` thay vì xây khối hộp thô. Nếu chèn model từ Creator Store, luôn gọi `SetBuilderModule.SanitizeModel(model)` để xóa script lạ.
   * Áp dụng ánh sáng đẹp ngay lập tức qua `LightingPresets.Apply("Noon" | "Sunset" | "Night" | "Dramatic")`.
   * Nếu có plugin animation trên máy (như Blender/Rojo animation workflow), gắn Animation ID vào bảng `ActorModule.ANIMATION_IDS`; nếu chưa có, `ActorModule` đã có sẵn chuyển động procedural (`idle`, `talk`, `shock`, `nod`, `shake`) dùng được ngay.

---

### Bước 4: Lập bảng Shot Plan & Tự sinh `ShotData.luau` (có Lip-Sync)
1. Đọc [references/camera-grammar.md](./references/camera-grammar.md).
2. Chạy lệnh sinh tự động `ShotData.luau` khớp 100% thời lượng + `mouthTrack` lip-sync tiếng Việt từ `timing.json`:
   ```powershell
   python "<skill_dir>/scripts/audio_timing.py" generate-shotdata --script "<project>/script.json" --timing "<project>/timing.json" --out "<project>/ShotData.luau"
   ```
3. Nạp nội dung `<project>/ShotData.luau` vào ModuleScript `ReplicatedStorage/StoryKit/ShotData` qua MCP `Roblox_Studio`. Tham khảo thêm [examples/shot_plan.example.json](./examples/shot_plan.example.json).

---

### Bước 5: Xem trước & Quay màn hình 9:16 từ Roblox Studio
1. Nhắc người dùng kiểm tra 3 thứ trước khi bấm Play/Run trong Roblox Studio:
   * Bật **Device Emulator** tỷ lệ **9:16** (`1080x1920`).
   * Để cửa sổ Roblox Studio nổi trên cùng, màn hình không bị tắt.
   * Có thể quay trực tiếp không cần cài OBS bằng script [studio_capture.py](./scripts/studio_capture.py):
     ```powershell
     python "<skill_dir>/scripts/studio_capture.py" list
     python "<skill_dir>/scripts/studio_capture.py" record --duration <tong_giay + 2.5> --out "<project>/takes/full_take.mp4"
     ```
     (Hoặc dùng OBS Studio 60fps nếu muốn.)
2. Trong lúc Play, `ShotRunner` tự động ẩn toàn bộ giao diện Roblox (`CoreGui`) và hỗ trợ phím tắt:
   * **`R`** — Chạy toàn bộ các shot từ đầu tới cuối (0 chữ HUD trên màn hình, dùng để quay).
   * **`1`..`9`** hoặc gọi `Director.PlayShot(N)` — Quay lại **đúng 1 shot bị lỗi** mà không cần quay lại cả video.
   * **`T`** — Bật/tắt bảng thông tin góc nhỏ (số shot + thời gian) khi duyệt thử.
   * **`Space`** — Dừng / Reset về shot 1.
3. Khi người dùng báo lỗi một shot (ví dụ *"Shot 5 nhân vật quay lưng rồi"*): chỉ sửa đúng entry Shot 5 trong `ShotData` (hoặc chỉnh vị trí đạo cụ trong `Workspace/StoryScene`), rồi cho quay lại đúng Shot 5 vào `takes/shot_05.mp4`.

---

### Bước 6: Hậu kỳ, Ghép âm thanh & Xuất video 9:16 (Phụ đề Kinetic nhảy màu từng từ)
Chạy lệnh dựng tự động bằng `ffmpeg`:

```powershell
python "<skill_dir>/scripts/assemble_short.py" `
  --video "<project>/takes/full_take.mp4" `
  --voice "<project>/audio_clean/voice_full.mp3" `
  --srt "<project>/subtitles.srt" `
  --sub-style kinetic `
  --bgm "<project>/sfx/bgm.mp3" `
  --sfx-plan "<project>/sfx/sfx_plan.json" `
  --out "<project>/exports/final_short.mp4"
```

*(Nếu quay rời từng shot trong `<project>/takes/shot_01.mp4`, `shot_02.mp4`..., thay `--video` bằng `--takes-dir "<project>/takes" --timing "<project>/timing.json"`.)*

Script sẽ tự động:
* Scale/crop đúng `1080x1920` (9:16), chuẩn màu `yuv420p`, `H.264`.
* Trộn `voice_full.mp3` + nhạc nền hạ xuống `-22dB` + SFX đúng mốc giây.
* Chuẩn hóa âm lượng tổng thể `-14 LUFS` chuẩn YouTube/TikTok.
* Render **phụ đề ASS kiểu Kinetic** (nhảy màu vàng nổi bật từng từ khi đọc + bật cỡ nhẹ, đặt đúng vùng an toàn 9:16 không bị nút Like/Comment/Caption che).
* Nếu máy có **MCP `capcut`** và người dùng muốn dùng thêm hiệu ứng CapCut, thêm cờ `--no-burn-sub` rồi nạp vào CapCut MCP.

---

## Xử lý khi gặp lỗi
* Không đổ lỗi chung chung; đọc log lỗi chính xác từ Roblox Studio hoặc `ffmpeg`, giải thích ngắn gọn bằng tiếng Việt dễ hiểu, sửa đúng chỗ bị lỗi rồi chạy kiểm chứng lại.
* Không bao giờ xóa `audio_raw/` hay file video gốc của người dùng.
