# Bộ Prompt Mẫu Cho Antigravity (Copy & Dán)

---

## 1. Prompt test nhanh 15 giây (Kiểm tra toàn bộ dây chuyền lần đầu)

```text
Dùng skill /roblox-story-shorts, chạy kiểm tra môi trường trước rồi làm 1 clip thử nghiệm ngắn khoảng 15 giây (4 shot, 9:16): "Ở thế giới này, ai càng ngủ nhiều càng giàu".

Làm từng bước một và dừng báo mình kiểm tra sau mỗi bước:
1. Viết script.json (4 shot) để mình duyệt.
2. Tạo giọng đọc tiếng Việt bằng ElevenLabs (/text-to-speech) cho từng shot + chạy audio_timing.py đo timing và xuất subtitles.srt.
3. Nạp 4 module StoryKit + ShotRunner + ShotData vào Place Roblox Studio đang mở qua MCP Roblox_Studio, dựng góc phố đơn giản với 2 nhân vật MainChar và RichNeighbor.
4. Hướng dẫn mình bấm [R] quay 9:16 trong Roblox Studio rồi chạy assemble_short.py ghép thành exports/test_short.mp4.
```

---

## 2. Prompt làm video Short đầy đủ (90–120 giây, có Hook + Twist)

```text
Dùng skill /roblox-story-shorts, làm một video Short dọc 9:16 dài khoảng 2 phút với chủ đề:
"Ở thế giới này, mỗi người chỉ được nói đúng 100 chữ mỗi ngày."

Yêu cầu:
- Bước 1: Đưa trước 3 hướng tiền đề + tiêu đề có cú twist cuối móc lại câu mở đầu để mình chọn.
- Giọng kể: tiếng Việt tự nhiên, nhịp nhanh, có xen câu thoại trực tiếp của nhân vật.
- Dựng cảnh bằng kho có sẵn trong ReplicatedStorage/Templates (nếu có) và áp dụng ánh sáng Noon -> Sunset -> Dramatic ở đoạn twist.
- Chỉ sang bước tiếp theo sau khi mình duyệt.
```

---

## 3. Prompt sửa đúng 1 shot bị lỗi (không làm lại cả video)

```text
Dùng skill /roblox-story-shorts: Shot 6 bị lệch góc máy và nhân vật MainChar nhìn sai hướng.
Hãy chỉ sửa đúng Shot 6 trong ReplicatedStorage/StoryKit/ShotData (chuyển sang cỡ cảnh CU, góc yawDeg = 10, mood = "shocked", faceToward về phía camera), giữ nguyên mọi shot khác, rồi hướng dẫn mình bấm phím 6 trong Studio để quay lại riêng take shot_06.mp4 và ghép lại video.
```

---

## 4. Prompt xuất bản sạch không burn phụ đề để đánh bóng thêm trên CapCut

```text
Dùng skill /roblox-story-shorts: chạy assemble_short.py với cờ --no-burn-sub để xuất video 1080x1920 đã trộn sẵn voice + SFX + nhạc nền chuẩn -14 LUFS thành exports/short_clean.mp4, sau đó dùng MCP capcut tạo project mới nhập exports/short_clean.mp4 và file subtitles.srt để mình chọn mẫu chữ động.
```
