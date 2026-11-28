# Luật Camera & Bố cục Khung hình 9:16 (Camera Grammar)

Khung dọc `9:16` khác hoàn toàn khung ngang `16:9`: nhân vật chiếm chiều cao lớn, không gian hai bên rất hẹp, và 20–25% vùng dưới + cạnh phải sẽ bị nút bấm YouTube Shorts / TikTok che khuất.

---

## 1. Bảng 6 cỡ cảnh chuẩn trong `DirectorModule.FrameActor`

| Mã cỡ cảnh | Ý nghĩa | Khoảng cách gợi ý | FOV | Dùng khi nào |
|---|---|---|---|---|
| **`WS`** | Toàn cảnh (Wide Shot) | `13–16` studs | `58°` | Mở đầu cảnh mới, so sánh 2 ngôi nhà/bối cảnh lớn. |
| **`MS`** | Trung cảnh (Medium Shot) | `7.5–9` studs | `50°` | Thấy từ đầu gối trở lên, nhân vật đi lại hoặc tương tác đạo cụ. |
| **`MCU`** | Trung cận (Medium Close-Up) | `4.8–5.8` studs | `46°` | **Cỡ cảnh chủ lực** cho kể chuyện và thoại (thấy từ ngực tới đỉnh đầu). |
| **`CU`** | Cận mặt (Close-Up) | `3.0–3.8` studs | `42°` | Biểu cảm mạnh (`shocked`, `crying`, `angry`, `smug`), lúc lật twist. |
| **`Low`** | Góc thấp ngước lên | `4.5–5.5` studs | `48°` | Nhân vật quyền lực, nhà giàu, khoảnh khắc oai phong hoặc đe dọa. |
| **`High`** | Góc cao nhìn xuống | `5.5–6.5` studs | `50°` | Nhân vật nhỏ bé, bất lực, thua thiệt, cô đơn. |

Ngoài ra còn có **`Director.FrameOTS(actorBehind, actorTarget)`** (góc qua vai) cho cảnh 2 nhân vật đối thoại.

---

## 2. 5 Quy tắc cắt cảnh giữ chân người xem

1. **Quy tắc 2–4 giây:** Không giữ nguyên 1 góc máy tĩnh quá `4.0` giây. Nếu 1 câu thoại dài 6 giây, hãy chia thành 2 shot (ví dụ `MCU` 3s → `CU` phản ứng của người nghe 3s).
2. **Luôn có chuyển động camera nhẹ (`dolly` / `pan`):**
   * Khi nhân vật nói chuyện bình thường: `dolly = 0.5` (tiến nhẹ lại gần 0.5 stud trong suốt shot).
   * Khi căng thẳng / giật mình: `dolly = 1.2`, `easingStyle = "Quad"` hoặc `mode = "shake"` nhẹ `0.12` stud trong 0.4 giây đầu.
   * Khi kết cảnh / cô đơn: `dolly = -0.8` (lùi chậm ra xa).
3. **Không lặp 2 cỡ cảnh giống hệt nhau liên tiếp** trên cùng 1 nhân vật (ví dụ tránh `MCU` → `MCU`; hãy xen `WS` → `MCU` → `CU` hoặc đổi góc `yawOffset` từ `-20°` sang `+25°`).
4. **Quy tắc 180 độ khi 2 người nói chuyện:** Giữ nhân vật A luôn nhìn sang phải khung hình và nhân vật B luôn nhìn sang trái khung hình để người xem không bị rối hướng.
5. **Chừa khoảng thở trên đầu & vùng an toàn phụ đề (Safe Area 9:16):**
   * Đặt mặt nhân vật nằm ở **phần 1/3 trên – giữa màn hình** (`30%–55%` tính từ trên xuống).
   * Tuyệt đối **không đặt chi tiết quan trọng ở 25% dưới cùng** (nơi hiển thị phụ đề + tiêu đề video của YouTube Shorts/TikTok) và **15% mép phải** (nơi đặt nút Like/Comment/Share).
