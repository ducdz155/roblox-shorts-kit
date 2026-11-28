---
name: roblox-shorts-autopilot
description: >-
  Chế độ TỰ ĐỘNG HÓA HOÀN TOÀN (1-Prompt Autopilot) để tạo video YouTube/TikTok
  Shorts 9:16 trong Roblox Studio từ một câu ý tưởng duy nhất. Agent tự lập thư
  mục dự án, tự viết kịch bản Hook-Twist, tự tạo giọng đọc + SFX + nhạc nền
  (ElevenLabs), tự phân tích lip-sync khẩu hình tiếng Việt, tự dựng bối cảnh và
  nhân vật đẹp trong Roblox Studio qua MCP, tự nạp toàn bộ module Luau +
  ShotData, hỗ trợ tự quay 9:16 bằng studio_capture.py và tự ghép xuất MP4
  1080x1920 có phụ đề kinetic nhảy màu từng từ chuẩn -14 LUFS (hoặc đẩy sang
  CapCut MCP). Dùng khi người dùng nói "tự làm hết", "autopilot", "chỉ cần đưa
  ý tưởng tự dựng từ A đến Z", hoặc "làm trọn gói video Roblox Short".
---

# Roblox Shorts Autopilot (1 Prompt → Tự Làm Hết A–Z)

Skill này điều phối toàn bộ hệ sinh thái trên máy (**`roblox-story-shorts` + `Roblox_Studio` MCP + ElevenLabs skills + `ffmpeg` + tùy chọn `capcut` MCP**) để biến **1 câu ý tưởng** thành file video `1080x1920` hoàn chỉnh với ít thao tác tay nhất.

> **Đường dẫn bộ công cụ đi kèm:**
> Toàn bộ module Luau và script Python nằm ở thư mục anh em:
> `../roblox-story-shorts/` (tức `%USERPROFILE%\.gemini\config\skills\roblox-story-shorts\`).
> Gọi tắt là `<CORE_DIR>`.

---

## Nguyên tắc vận hành Autopilot

1. **Không hỏi lặt vặt nhiều vòng.** Khi người dùng đưa 1 ý tưởng (kèm thời lượng hoặc mặc định ~45–60 giây cho lần đầu / 90–120 giây nếu yêu cầu bản đầy đủ), tự động chạy liền mạch theo 7 pha bên dưới.
2. **Mốc dừng tối thiểu:**
   * Nếu người dùng ghi rõ **"tự làm hết không cần hỏi"** → chỉ dừng đúng 1 lần trước Pha 6 nếu cần họ giữ cửa sổ Roblox Studio nổi trên cùng để quay.
   * Nếu người dùng không ghi bỏ qua duyệt → dừng 1 lần duy nhất sau Pha 1 để duyệt nhanh `script.json`, xong chạy một mạch Pha 2 → Pha 7.
3. **An toàn tuyệt đối:**
   * Mọi file video/âm thanh chỉ ghi trong `<project>` (tự tạo thư mục `shorts/<slug>/` trong workspace hiện tại).
   * Không bao giờ xóa file ngoài `<project>`.
   * Nếu chèn model miễn phí từ Creator Store vào Roblox Studio, **luôn gọi `SetBuilderModule.SanitizeModel(model)`** để gỡ sạch script lạ.

---

## Quy trình tự động 7 pha

### Pha 0: Kiểm tra nhanh toàn hệ thống (1 lượt song song)
1. Chạy `python "<CORE_DIR>/scripts/audio_timing.py" check`.
   * Nếu thiếu `ffmpeg` → hỏi người dùng đồng ý rồi cài bằng `winget install Gyan.FFmpeg`.
   * Nếu thiếu gói `elevenlabs` → cài `pip install elevenlabs`.
2. Gọi tool kiểm tra kết nối của **MCP `Roblox_Studio`** (như `list_roblox_studios`) để xác nhận Roblox Studio đang mở.
3. Tự tạo cấu trúc thư mục dự án `<project>` = `./shorts/<slug>/` gồm `audio_raw/`, `audio_clean/`, `sfx/`, `takes/`, `exports/`.

---

### Pha 1: Tự viết kịch bản & kế hoạch cảnh (`<project>/script.json`)
Đọc `<CORE_DIR>/references/story-formula.md`, `<CORE_DIR>/references/camera-grammar.md` (và tham khảo `<CORE_DIR>/examples/viral-ideas-bank.md` nếu cần gợi ý Hook/Twist), sau đó tạo `<project>/script.json` gồm:
* `title`, `set_preset` (`"street"` | `"room_poor"` | `"room_rich"` | `"room_normal"` | `"classroom"` | `"park"` | `"shop"`), `lighting_default` (`"Noon"` | `"Morning"` | `"Sunset"` | `"Night"` | `"Dramatic"`).
* `props`: các đạo cụ/xe đặc trưng theo kịch bản từ `PropBuilderModule` (`BuildSupercar`, `BuildSedan`, `BuildMotorbike`, `BuildSmartphone`, `BuildSignboard`, `BuildMoneyStack`, `BuildGoldBarPile`, `BuildBench`, `BuildLaptop`).
* `actors`: danh sách nhân vật kèm `preset` khớp với `CharacterBuilderModule` (`"boy_poor"`, `"boy_casual"`, `"girl_casual"`, `"rich_boss"`, `"dad_tired"`, `"teacher"`) và `spawn` (`"MainLeft"`, `"MainRight"`, `"MainCenter"`, `"Center"`, `"Cashier"`, `"Customer"`...).
* `shots`: mỗi shot 10–18 từ (2–4 giây), có `id`, `text`, `actor_focus`, `mood` (1 trong 12 mood của `FaceModule`), `anim` (`idle`, `talk`, `point`, `shock`, `nod`, `shake`, `sleep`, `cheer`), `shot_type` (`WS`, `MS`, `MCU`, `CU`, `Low`, `High`), `lighting` (nếu đổi bối cảnh/cao trào), và `sfx` (tên hiệu ứng nếu có: `whoosh`, `shock`, `coin`, `pop`).

---

### Pha 2: Tự tạo Giọng đọc + SFX + Nhạc nền (ElevenLabs)
1. Kiểm tra `ELEVENLABS_API_KEY` (trong biến môi trường hoặc `.env`).
2. Dùng skill `/text-to-speech` sinh lần lượt từng file `<project>/audio_raw/shot_01.mp3`, `shot_02.mp3`, ... theo từng câu trong `script.json` (giữ cùng một `voice_id` tiếng Việt tự nhiên cho người kể; nếu có đối thoại nhân vật khác có thể chọn voice khác).
3. Dùng skill `/sound-effects` sinh các file SFX xuất hiện trong `script.json` (mỗi loại 1 file tái sử dụng: `<project>/sfx/whoosh.mp3`, `shock.mp3`, `coin.mp3`, `pop.mp3`).
4. Dùng skill `/music` sinh 1 đoạn nhạc nền ngắn không lời `<project>/sfx/bgm.mp3` (nếu người dùng không cung cấp nhạc sẵn).
*(Nếu không có `ELEVENLABS_API_KEY`: báo ngắn gọn và cho phép người dùng bỏ sẵn file ghi âm vào `audio_raw/` hoặc tạo giọng bằng công cụ TTS có sẵn trên máy rồi đi tiếp Pha 3.)*

---

### Pha 3: Tự đo timing, phân tích Lip-Sync tiếng Việt & Sinh `ShotData.luau`
Chạy 2 lệnh tự động:
```powershell
python "<CORE_DIR>/scripts/audio_timing.py" measure "<project>/audio_raw" --script "<project>/script.json" --out-dir "<project>" --trim-silence
python "<CORE_DIR>/scripts/audio_timing.py" generate-shotdata --script "<project>/script.json" --timing "<project>/timing.json" --out "<project>/ShotData.luau"
```
Sau đó tự tạo `<project>/sfx/sfx_plan.json` ghép đúng mốc `start` từ `<project>/timing.json` với trường `sfx` của từng shot trong `<project>/script.json`:
```json
[
  { "file": "whoosh.mp3", "at": 0.0, "volume_db": -8 },
  { "file": "shock.mp3", "at": 9.65, "volume_db": -5 }
]
```

---

### Pha 4: Tự nạp toàn bộ Luau + Tự dựng Bối cảnh, Xe cộ & Nhân vật trong Roblox Studio
Qua **MCP `Roblox_Studio`**, thực hiện tự động:
1. Tạo thư mục `ReplicatedStorage/StoryKit` (nếu chưa có) và nạp đầy đủ **8 ModuleScript** (chú ý nạp `PropBuilderModule` trước `SetBuilderModule`):
   * `LightingPresets` ← `<CORE_DIR>/luau/LightingPresets.luau`
   * `FaceModule` ← `<CORE_DIR>/luau/FaceModule.luau`
   * `ActorModule` ← `<CORE_DIR>/luau/ActorModule.luau`
   * `PropBuilderModule` ← `<CORE_DIR>/luau/PropBuilderModule.luau`
   * `SetBuilderModule` ← `<CORE_DIR>/luau/SetBuilderModule.luau`
   * `CharacterBuilderModule` ← `<CORE_DIR>/luau/CharacterBuilderModule.luau`
   * `DirectorModule` ← `<CORE_DIR>/luau/DirectorModule.luau`
   * `ShotData` ← `<project>/ShotData.luau` (đã có sẵn `mouthTrack` lip-sync!)
2. Nạp LocalScript `StarterPlayer/StarterPlayerScripts/ShotRunner` ← `<CORE_DIR>/luau/ShotRunner.client.luau`.
   * Nếu muốn tự chạy ngay khi bấm Play, đổi `AUTO_PLAY_ON_START = true` trong `ShotRunner`.
3. Chạy 1 đoạn lệnh khởi tạo bối cảnh, xe cộ, đạo cụ & nhân vật trong Studio (qua tool `run_code` / `execute_luau` của MCP `Roblox_Studio`):
   * Kiểm tra `ReplicatedStorage/Templates` trước; nếu trống thì gọi `SetBuilderModule.BuildStreetSet()` (hoặc `BuildRoomSet`, `BuildClassroomSet`, `BuildParkSet`, `BuildShopSet` đúng `set_preset` của `script.json`).
   * Đặt thêm xe cộ/đạo cụ đặc trưng từ `PropBuilderModule` (`BuildSupercar`, `BuildSedan`, `BuildMotorbike`, `BuildSmartphone`, `BuildSignboard`, `BuildMoneyStack`, `BuildGoldBarPile`) và dùng `PropBuilderModule.SnapToFloor()` / `FitHeight()` đảm bảo tỷ lệ chuẩn R15 không bay lơ lửng.
   * Nếu chèn model đẹp miễn phí từ Creator Store bằng MCP, luôn gọi `SetBuilderModule.SanitizeModel(model)` + `PropBuilderModule.FitHeight()` + `SnapToFloor()`.
   * Gọi `CharacterBuilderModule.Build(name, preset, spawnPos)` cho từng nhân vật trong `script.json`, hướng mặt về phía camera (`+Z`) bằng `ActorModule.FaceTarget`.
   * Áp dụng ánh sáng mở đầu bằng `LightingPresets.Apply(lighting_default)`.

---

### Pha 5: Quay 9:16 từ Roblox Studio
1. Chạy `python "<CORE_DIR>/scripts/studio_capture.py" list` để phát hiện cửa sổ Roblox Studio và tọa độ vùng `9:16`.
2. Nhắc người dùng kiểm tra 1 dòng: Roblox Studio đang mở trên cùng, bật **Test → Device → 9:16 (1080×1920)**, rồi bấm **Play** (hoặc dùng tool Play của MCP nếu hỗ trợ) và nhấn phím **`R`** (nếu `AUTO_PLAY_ON_START = false`).
3. Chạy quay tự động bằng `ffmpeg` (dư thêm 1.5 giây cuối để không bị cụt):
   ```powershell
   python "<CORE_DIR>/scripts/studio_capture.py" record --duration <total_duration + 2.5> --delay 1.0 --out "<project>/takes/full_take.mp4"
   ```
   *(Hoặc nếu người dùng thích quay bằng OBS / `ilinxa-capture`, lưu vào `<project>/takes/full_take.mp4` rồi báo xong.)*

---

### Pha 6: Tự hậu kỳ & Xuất MP4 1080×1920 có phụ đề Kinetic nhảy màu từng từ
Chạy:
```powershell
python "<CORE_DIR>/scripts/assemble_short.py" `
  --video "<project>/takes/full_take.mp4" `
  --trim-start 1.0 `
  --voice "<project>/audio_clean/voice_full.mp3" `
  --srt "<project>/subtitles.srt" `
  --sub-style kinetic `
  --bgm "<project>/sfx/bgm.mp3" `
  --sfx-plan "<project>/sfx/sfx_plan.json" `
  --out "<project>/exports/final_short.mp4"
```
* **Tùy chọn CapCut MCP:** Nếu người dùng muốn đánh bóng thêm trên CapCut và máy có MCP `capcut`, chạy thêm 1 bản `--no-burn-sub --out "<project>/exports/final_short_clean.mp4"`, rồi dùng MCP `capcut` tự tạo project nhập `final_short_clean.mp4` + `subtitles.srt`.

---

### Pha 7: Bàn giao & Sửa nhanh từng shot
Báo ngắn gọn cho người dùng:
* Đường dẫn file thành phẩm `<project>/exports/final_short.mp4` (kèm thời lượng, số shot, phụ đề kinetic).
* Nếu người dùng muốn sửa **đúng 1 shot** (ví dụ *"Shot 4 góc hơi xa"* hoặc *"Shot 6 đổi mặt giận"*): chỉ sửa đúng shot đó trong `script.json` → chạy lại `generate-shotdata` → cập nhật `ShotData` trong Studio → quay riêng shot đó (`takes/shot_04.mp4`) hoặc quay lại rồi ghép lại ngay, không làm lại từ đầu.
