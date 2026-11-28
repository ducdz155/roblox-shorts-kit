# Roblox Story Shorts Kit (Autopilot 1-Prompt cho Antigravity – Miễn Phí, Không Cần Pass)

Bộ công cụ tự động hóa hoàn chỉnh giúp Antigravity kết hợp **MCP `Roblox_Studio`** + **ElevenLabs skills** + **`ffmpeg` / MCP `capcut`** để biến **1 câu ý tưởng** thành video YouTube/TikTok Shorts kể chuyện dọc `9:16` (kiểu *"Ở thế giới này…"*).

## Trong bộ này có gì?

```text
roblox-shorts-kit/
├── IDEA_TO_VIDEO_MASTER.md                          # File tổng hợp gửi kèm ý tưởng để AI tự chọn skill & sinh prompt/lệnh
├── install-to-antigravity.ps1                       # Cài 1-click cả 2 skill vào Antigravity
└── skills/
    ├── roblox-shorts-autopilot/
    │   └── SKILL.md                                 # Skill TỔNG ĐIỀU PHỐI 1-Prompt (tự làm hết A-Z)
    └── roblox-story-shorts/
        ├── SKILL.md                                 # Quy trình 6 bước chi tiết
        ├── references/
        │   ├── story-formula.md                     # Công thức kịch bản 9:16 (Hook 3s -> Leo thang -> Twist)
        │   ├── template-setup.md                    # Cách làm StoryTemplate.rbxl + bật quay 9:16
        │   └── camera-grammar.md                    # Luật cỡ cảnh 9:16 & vùng an toàn phụ đề
        ├── luau/
        │   ├── LightingPresets.luau                 # 5 preset ánh sáng (Noon, Morning, Sunset, Night, Dramatic)
        │   ├── PropBuilderModule.luau               # Xe cộ tỷ lệ chuẩn R15 (siêu xe, sedan, xe máy VN) + điện thoại số dư, bảng hiệu 3D, tiền/vàng
        │   ├── SetBuilderModule.luau                # 5 bối cảnh stylized (Phố tương phản có xe, Phòng, Lớp học, Công viên, Siêu thị)
        │   ├── CharacterBuilderModule.luau          # Tự tạo nhân vật R15 có tóc 3D, quần áo, phụ kiện (không logo mặc định)
        │   ├── FaceModule.luau                      # 12 cảm xúc + chớp mắt + lip-sync khẩu hình tiếng Việt (không cần decal)
        │   ├── ActorModule.luau                     # Diễn xuất R15/R6 (Animation ID Blender + procedural fallback)
        │   ├── DirectorModule.luau                  # Điều phối camera 60fps, tự căn khung 9:16, quay lại đúng 1 shot lỗi
        │   └── ShotRunner.client.luau               # Ẩn CoreGui/LocalPlayer, phím [R] quay sạch, [1-9] quay riêng shot
        ├── scripts/
        │   ├── audio_timing.py                      # Check máy, cắt khoảng lặng, lip-sync WAV tiếng Việt, tự sinh ShotData.luau
        │   ├── studio_capture.py                    # Tự tìm cửa sổ Roblox Studio & quay vùng 9:16 bằng ffmpeg gdigrab
        │   └── assemble_short.py                    # Ghép 1080x1920 + voice + SFX + BGM -22dB + -14 LUFS + phụ đề kinetic nhảy màu từng từ
        └── examples/
            ├── viral-ideas-bank.md                  # Kho 20 ý tưởng viral (Hook + Twist + Preset + Prompt sẵn dùng)
            ├── shot_plan.example.json               # Mẫu kịch bản & shot plan
            ├── ShotData.example.luau                # Mẫu bảng shot chạy trực tiếp trong Roblox Studio
            └── prompts.md                           # Bộ prompt Autopilot 1 dòng & sửa 1 shot
```

---

## Cài đặt toàn bộ skill cần thiết trên máy có Roblox Studio (1 prompt duy nhất)

Mở **Antigravity** trên máy có Roblox Studio và dán nguyên đoạn này:

```text
Hãy giúp mình cài trọn bộ skill làm video Roblox Shorts Autopilot vào %USERPROFILE%\.gemini\config\skills\:
1. Clone tạm https://github.com/ducdz155/roblox-shorts-kit -> copy CẢ HAI thư mục `skills/roblox-story-shorts` và `skills/roblox-shorts-autopilot` vào `%USERPROFILE%\.gemini\config\skills\`.
2. Clone tạm https://github.com/elevenlabs/skills -> copy các thư mục `text-to-speech`, `sound-effects`, `music`, `speech-to-text`, `voice-isolator`, `setup-api-key` vào `%USERPROFILE%\.gemini\config\skills\`.
3. Clone tạm https://github.com/thegentleminh/thegentleminh-skills -> copy `plugins/dung-video/skills/dung-video` vào `%USERPROFILE%\.gemini\config\skills\dung-video`.
4. Kiểm tra `python`, `ffmpeg`, `ffprobe` (nếu thiếu ffmpeg hướng dẫn cài bằng `winget install Gyan.FFmpeg`) và cài `pip install elevenlabs`; xóa toàn bộ thư mục clone tạm sau khi xong.
5. Chạy `python "%USERPROFILE%\.gemini\config\skills\roblox-story-shorts\scripts\audio_timing.py" check` và báo cáo kết quả cho mình.
```

---

## Chạy thử ngay với 1 câu prompt

1. Khởi động lại Antigravity, tạo 1 thư mục dự án trống, đặt `ELEVENLABS_API_KEY` trong `.env`.
2. Mở **Roblox Studio** (Baseplate mới) → bật **MCP → Enable Studio as MCP server** & **tắt `Data access`** → bật **Test → Device → 9:16 (`1080x1920`)**.
3. Dán prompt Autopilot:
   ```text
   Dùng skill /roblox-shorts-autopilot, tự làm trọn gói 1 video Short 9:16 dài khoảng 25 giây: "Ở thế giới này, ai càng ngủ nhiều càng giàu". Tự dựng bối cảnh phố tương phản + 2 nhân vật trong Roblox Studio, tạo giọng + SFX + nhạc nền bằng ElevenLabs, lip-sync tiếng Việt, quay 9:16 và xuất MP4 phụ đề kinetic nhảy màu từng từ.
   ```
