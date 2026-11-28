# Công thức Kịch bản Short 9:16 (Kiểu "Ở thế giới này…")

Mục tiêu: Giữ tỷ lệ xem hết (retention) cao trong 60–150 giây bằng nhịp nhanh, tương phản thị giác rõ ràng (giàu vs nghèo, bình thường vs ngược đời) và cú twist cuối móc lại chi tiết mở đầu.

---

## 1. Cấu trúc 4 phần chuẩn (cho video ~90–120 giây)

| Phần | Thời lượng | Mục đích | Gợi ý hình ảnh Roblox |
|---|---|---|---|
| **1. Hook (Móc câu)** | `0–4s` (1–2 shot) | Nêu ngay **luật ngược đời** của thế giới trong câu đầu tiên. Không chào hỏi ("Xin chào các bạn..."). | Cảnh tương phản mạnh ngay khung đầu (WS hoặc CU sốc). |
| **2. Thiết lập & Thiệt thòi** | `4–25s` (6–8 shot) | Giới thiệu nhân vật chính + lý do nhân vật ở **đáy xã hội** dưới luật đó + đối thủ ở **đỉnh xã hội**. Gài 1 chi tiết nhỏ tưởng vô hại (chi tiết này sẽ bật twist ở cuối). | Nhà nhỏ vs biệt thự, biểu cảm `sad` / `sweat`, cận vật phẩm biểu tượng. |
| **3. Leo thang 3 nấc** | `25–85s` (15–20 shot) | Nấc 1: Nhân vật thử làm theo luật nhưng thất bại hài hước/thảm hại.<br>Nấc 2: Bị đối thủ chế giễu hoặc gặp sự cố đẩy tới đường cùng.<br>Nấc 3: Thời khắc quyết định / thử thách công khai trước mọi người. | Đổi bối cảnh (phố → nhà → quảng trường/lớp học), đổi ánh sáng `Noon` → `Sunset` / `Dramatic`. |
| **4. Cú Twist & Kết mở** | `85–115s` (5–8 shot) | Lật ngược tình thế nhờ **chính chi tiết đã gài ở Phần 2** (hoặc luật thế giới có kẽ hở bất ngờ). Chốt bằng 1 câu ngắn đắt giá gọi lại câu đầu. | Zoom chậm (`CU`), đổi nhạc nền, biểu cảm `shocked` → `smug`/`happy`. |

---

## 2. Nguyên tắc viết thoại tiếng Việt nghe tự nhiên

* **Độ dài câu:** Mỗi shot chỉ **10–18 từ** (đọc mất `2.2–3.8 giây`). Câu nào quá 22 từ phải tách thành 2 shot với 2 góc máy khác nhau.
* **Văn nói, không văn viết:**
  * Tránh: *"Do đó, cậu bé cảm thấy vô cùng tuyệt vọng trước hoàn cảnh nghiệt ngã."*
  * Nên: *"Cả nhà tôi nhìn tờ hóa đơn mà chết lặng."*
* **Có đối thoại trực tiếp ngắn:** Cứ 4–5 câu dẫn chuyện nên xen 1 câu thoại trực tiếp của nhân vật (`"Ủa, cái này tính tiền thật hả?"`) để đổi góc cận mặt + biểu cảm rõ.
* **Tạo câu có hình ảnh cụ thể:** Mọi câu nói đều phải chuyển hóa được thành thứ nhìn thấy trong Roblox Studio (ví dụ thay *"anh ta rất giàu"* bằng *"nhà thằng hàng xóm dát vàng tới tận cái hàng rào"*).

---

## 3. Checklist chống lặp giữa các video liên tiếp

Khi làm video mới, kiểm tra để khác 2 video gần nhất ở ít nhất 2 điểm:
1. **Dạng luật thế giới:**
   * Đổi giá trị (ngủ = tiền, nói dối = cao lên, nước lã = vàng)
   * Giới hạn sinh tồn (mỗi người chỉ có 100 chữ mỗi ngày, không được chạm đất)
   * Đảo ngược vai vế (trẻ con làm sếp, điểm 0 mới được thưởng)
2. **Ngôi kể & giọng điệu:** Ngôi thứ nhất hài hước / Ngôi thứ ba kịch tính / Nhìn từ góc người ngoài cuộc.
3. **Kiểu kết:** Twist hả hê / Twist rùng mình nhẹ / Twist ấm áp cảm động.

---

## 4. Định dạng chuẩn cho `<project>/script.json`

```json
{
  "title": "Ở thế giới này, ai càng ngủ nhiều càng giàu",
  "narrator_style": "giọng kể trẻ trung, nhịp nhanh, có điểm nhấn",
  "lighting_default": "Noon",
  "actors": [
    { "name": "MainChar", "role": "Bé trai 9 tuổi, nhà nghèo vì ba mất ngủ" },
    { "name": "RichNeighbor", "role": "Ông hàng xóm ngủ 20 tiếng/ngày" }
  ],
  "shots": [
    {
      "id": 1,
      "text": "Ở thị trấn này, cứ ngủ thêm một tiếng là tài khoản tự nhảy thêm mười triệu.",
      "speaker": "Narrator",
      "actor_focus": "MainChar",
      "mood": "neutral",
      "shot_type": "WS",
      "visual": "Toàn cảnh phố nắng gắt, trái là nhà gỗ cũ, phải là biệt thự vàng.",
      "sfx": "whoosh"
    }
  ]
}
```
