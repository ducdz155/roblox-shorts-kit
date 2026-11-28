# Bộ Prompt Mẫu Cho Antigravity (Copy & Dán)

---

## 1. Prompt Autopilot 1 dòng (Tự làm hết từ A–Z!)

```text
Dùng skill /roblox-shorts-autopilot, tự làm trọn gói 1 video Short 9:16 dài khoảng 25 giây: "Ở thế giới này, ai càng ngủ nhiều càng giàu".
Tự làm hết từ A đến Z: tạo thư mục dự án, viết kịch bản, tạo giọng + SFX + nhạc nền bằng ElevenLabs, phân tích lip-sync tiếng Việt, dựng bối cảnh phố tương phản (nhà nghèo vs biệt thự vàng) + 2 nhân vật đẹp trong Roblox Studio, tự sinh ShotData.luau và quay + ghép xuất MP4 có phụ đề nhảy màu từng từ. Chỉ dừng 1 lần sau khi viết kịch bản cho mình duyệt nhanh rồi chạy tiếp hết luôn.
```

---

## 2. Prompt Autopilot "lười tối đa" (Không cần hỏi duyệt kịch bản)

```text
Dùng skill /roblox-shorts-autopilot, tự làm hết không cần hỏi 1 video Short 9:16 (~30 giây) chủ đề: "Ở thế giới này, ai nói dối thì đầu sẽ to dần lên". Tự dựng bối cảnh lớp học và 2 nhân vật, tạo giọng ElevenLabs + SFX + lip-sync + ShotData trong Roblox Studio, rồi hướng dẫn đúng lúc quay 9:16 và xuất ra exports/final_short.mp4 với phụ đề kinetic.
```

---

## 3. Prompt sửa đúng 1 shot bị lỗi (không làm lại cả video)

```text
Dùng skill /roblox-story-shorts: Shot 4 bị lệch góc máy và nhân vật MainChar nhìn sai hướng.
Hãy chỉ sửa đúng Shot 4 trong `script.json` (cỡ cảnh CU, yawDeg = 10, mood = "shocked"), chạy lại `generate-shotdata`, cập nhật `ReplicatedStorage/StoryKit/ShotData` trong Studio, rồi giúp mình quay lại đúng Shot 4 và ghép lại video.
```

---

## 4. Prompt xuất sạch để đánh bóng thêm trên CapCut MCP

```text
Dùng skill /roblox-story-shorts: chạy `assemble_short.py --no-burn-sub` để xuất `exports/short_clean.mp4` (đã trộn sẵn voice + SFX + nhạc nền chuẩn -14 LUFS), rồi dùng MCP `capcut` tự tạo project nhập `exports/short_clean.mp4` và `subtitles.srt`.
```
