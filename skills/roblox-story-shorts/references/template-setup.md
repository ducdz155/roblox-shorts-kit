# Hướng dẫn dựng `StoryTemplate.rbxl` (Kho tái sử dụng miễn phí)

Chuẩn bị 1 lần duy nhất (~20 phút), sau đó dùng lại cho hàng chục video mà cảnh vẫn đẹp, sạch và AI làm rất nhanh.

---

## 1. Cấu trúc khuyến nghị trong Roblox Studio

Tạo một file Place mới tên `StoryTemplate.rbxl` với cấu trúc:

```text
Workspace/
└── StoryScene/
    ├── Set/              # Bối cảnh hiện tại đang quay
    └── Actors/           # Các nhân vật hiện tại đang diễn (MainChar, Friend, Boss...)

ReplicatedStorage/
├── StoryKit/             # 4 module Luau của bộ skill này
│   ├── LightingPresets
│   ├── FaceModule
│   ├── ActorModule
│   ├── DirectorModule
│   └── ShotData          # Bảng shot của video hiện tại (AI tự cập nhật)
└── Templates/            # Kho mẫu dùng đi dùng lại (ẩn khỏi Workspace)
    ├── Sets/             # 3-5 bối cảnh đẹp nhặt từ Creator Store
    │   ├── Street_Suburb
    │   ├── Room_Poor
    │   ├── Room_Rich
    │   └── Classroom
    └── Actors/           # 4-6 nhân vật R15 đã mặc đủ quần áo & tóc
        ├── Boy_Casual
        ├── Girl_Casual
        ├── Dad_Tired
        └── Rich_Boss

StarterPlayer/
└── StarterPlayerScripts/
    └── ShotRunner        # LocalScript điều khiển chạy/quay & ẩn CoreGui
```

---

## 2. Cách nhặt bối cảnh & nhân vật đẹp miễn phí (không cần mua asset)

1. Mở tab **Toolbox (Creator Store)** trong Roblox Studio.
2. Tìm các model phổ biến miễn phí (nhớ chọn các model **không chứa Script lạ** — hoặc xóa toàn bộ `Script`/`LocalScript` bên trong model vừa kéo vào để an toàn):
   * Phố/nhà: tìm `"low poly street"`, `"stylized house"`, `"suburban house"`, `"cartoon city"`.
   * Nội thất: `"bedroom low poly"`, `"living room stylized"`, `"classroom"`.
3. Tạo nhân vật R15 chuẩn bằng **Avatar → Rig Builder → R15 Block Avatar** (hoặc Mesh Avatar):
   * Mặc sẵn áo, quần (`Shirt`, `Pants`) và tóc (`Accessory`) từ Roblox Catalogue để **không dính áo mặc định có logo Roblox**.
   * Kiểm tra nhân vật có `Humanoid`, `HumanoidRootPart`, `Head` và `Anchored = false` (chỉ neo chân hoặc neo `HumanoidRootPart` khi cần đứng cố định).
4. Kéo tất cả vào `ReplicatedStorage/Templates/` rồi **Save to File** thành `StoryTemplate.rbxl`.

---

## 3. Cấu hình Roblox Studio để quay 9:16 nét nhất

1. **Tắt Data access trong MCP:**
   * Nhấn chữ **MCP** ở góc dưới phải → **Assistant Settings → MCP Servers**:
     * **Bật** `Enable Studio as MCP server`.
     * **Tắt** `Data access` để tránh Studio cài hook gửi prompt ra ngoài.
2. **Đồ họa đẹp nhất khi quay:**
   * `File → Studio Settings → Rendering → Edit Quality Level` và `Quality Level` chọn **Level 21** (nếu máy có GPU rời; nếu máy yếu chọn Level 14–16).
   * `Lighting.Technology` đặt **`ShadowMap`** hoặc **`Future`** (`LightingPresets.luau` có hỗ trợ chỉnh thông số ánh sáng tự động).
3. **Bật khung hình dọc 9:16 (Device Emulator):**
   * Chuyển sang tab **Test** → bấm **Device** → chọn một máy dọc (hoặc bấm **Manage Devices → Add Device** tạo thiết bị tên `Shorts_9x16` với độ phân giải **`1080 x 1920`**).
   * Đặt tỷ lệ hiển thị `Fit to Window` hoặc `Actual Resolution` để khung quay sắc nét nhất.
4. **Cài OBS Studio quay đúng vùng 9:16:**
   * Tạo Scene mới, `Settings → Video`: Base & Output Resolution = **`1080x1920`**, FPS = **`60`**.
   * Add Source → **Window Capture** (chọn Roblox Studio) → giữ phím **`Alt`** kéo crop 4 cạnh vừa khít khung hình 9:16 của viewport Roblox Studio.

---

## 4. Tận dụng Blender / Animation ID (nếu đã cài `roblox-code-brain`)

* Nếu bạn đã export animation từ Blender lên Roblox, chỉ cần điền `rbxassetid://...` vào bảng `ActorModule.ANIMATION_IDS` trong `ReplicatedStorage/StoryKit/ActorModule`.
* Nếu chưa có Animation ID nào, **không cần lo**: `ActorModule` đã tích hợp sẵn chuyển động procedural (`idle`, `talk`, `shock`, `nod`, `shake`) và `FaceModule` đã tích hợp sẵn **12 biểu cảm khuôn mặt vector (SurfaceGui) + tự chớp mắt + mở miệng nói** chạy ngay lập tức mà không cần upload decal.
