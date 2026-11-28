# Roblox Story Shorts Starter Kit (Cho Antigravity – Miễn Phí, Không Cần Pass)

Bộ khung hoàn chỉnh giúp Antigravity kết hợp **MCP `Roblox_Studio`** + **ElevenLabs skills** + **`ffmpeg` / MCP `capcut`** để sản xuất video YouTube/TikTok Shorts kể chuyện dọc `9:16` (kiểu *"Ở thế giới này…"*).

## Trong bộ này có gì?

```text
roblox-shorts-kit/
├── install-to-antigravity.ps1                       # Chạy 1-click để cài vào Antigravity
└── skills/roblox-story-shorts/
    ├── SKILL.md                                     # Quy trình 6 bước chuẩn cho Antigravity
    ├── references/
    │   ├── story-formula.md                         # Công thức kịch bản 9:16 (Hook 3s -> Leo thang -> Twist)
    │   ├── template-setup.md                        # Cách làm StoryTemplate.rbxl + bật quay 9:16
    │   └── camera-grammar.md                        # Luật cỡ cảnh 9:16 & vùng an toàn phụ đề
    ├── luau/
    │   ├── LightingPresets.luau                     # 5 preset ánh sáng đẹp (Noon, Morning, Sunset, Night, Dramatic)
    │   ├── FaceModule.luau                          # 12 cảm xúc + chớp mắt + mở miệng nói (chạy ngay, không cần decal)
    │   ├── ActorModule.luau                         # Diễn xuất R15/R6 (hỗ trợ Animation ID Blender + fallback chạy ngay)
    │   ├── DirectorModule.luau                      # Điều phối camera 60fps, tự căn khung 9:16, quay lại đúng 1 shot lỗi
    │   └── ShotRunner.client.luau                   # Ẩn CoreGui/LocalPlayer, phím tắt [R] quay sạch, [1-9] quay riêng shot
    ├── scripts/
    │   ├── audio_timing.py                          # Kiểm tra máy, cắt khoảng lặng, đo timing, tạo subtitles.srt 3-5 từ
    │   └── assemble_short.py                        # Ghép video 1080x1920 + voice + SFX + BGM -22dB + loudnorm -14 LUFS + ASS
    └── examples/
        ├── shot_plan.example.json                   # Mẫu kịch bản & shot plan
        ├── ShotData.example.luau                    # Mẫu bảng shot chạy trực tiếp trong Roblox Studio
        └── prompts.md                               # 4 prompt mẫu copy-paste vào Antigravity
```

---

## Cài đặt toàn bộ skill cần thiết trên máy có Roblox Studio

### Cách 1: Dán 1 prompt vào Antigravity để nó tự cài hết
Mở Antigravity trên máy kia và dán:

```text
Hãy giúp mình cài trọn bộ skill làm video Roblox Shorts vào %USERPROFILE%\.gemini\config\skills\:
1. Clone tạm https://github.com/ducdz155/roblox-shorts-kit -> copy `skills/roblox-story-shorts` vào `%USERPROFILE%\.gemini\config\skills\roblox-story-shorts`.
2. Clone tạm https://github.com/elevenlabs/skills -> copy các thư mục `text-to-speech`, `sound-effects`, `music`, `speech-to-text`, `voice-isolator`, `setup-api-key` vào `%USERPROFILE%\.gemini\config\skills\`.
3. Clone tạm https://github.com/thegentleminh/thegentleminh-skills -> copy `plugins/dung-video/skills/dung-video` vào `%USERPROFILE%\.gemini\config\skills\dung-video` (bản miễn phí hỗ trợ cắt ghép ffmpeg nhanh).
4. Kiểm tra `python`, `ffmpeg`, `ffprobe` và cài gói `pip install elevenlabs` nếu chưa có; xóa toàn bộ thư mục clone tạm sau khi xong.
5. Chạy `python "%USERPROFILE%\.gemini\config\skills\roblox-story-shorts\scripts\audio_timing.py" check` và báo cáo kết quả cho mình.
```

### Cách 2: Cài thủ công bằng PowerShell

```powershell
git clone https://github.com/ducdz155/roblox-shorts-kit.git
cd roblox-shorts-kit
powershell -ExecutionPolicy Bypass -File .\install-to-antigravity.ps1
```

Cài `ffmpeg` (nếu chưa có):
```powershell
winget install Gyan.FFmpeg
```

---

## Chuẩn bị Roblox Studio & Chạy demo

1. Mở **Roblox Studio** → tạo **Baseplate mới** (hoặc mở `StoryTemplate.rbxl`).
2. Nhấn chữ **MCP** (góc dưới phải) → bật **Enable Studio as MCP server** → **tắt mục Data access**.
3. Tab **Test → Device** → chọn khung dọc **9:16 (`1080x1920`)**.
4. Khởi động lại Antigravity, tạo 1 thư mục trống cho video mới, đặt biến `ELEVENLABS_API_KEY` trong `.env` (nếu dùng giọng ElevenLabs), rồi dán prompt demo trong `skills/roblox-story-shorts/examples/prompts.md`.
