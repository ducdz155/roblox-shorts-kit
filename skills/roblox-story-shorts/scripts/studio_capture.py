#!/usr/bin/env python3
"""
studio_capture.py — Hỗ trợ tự động tìm cửa sổ Roblox Studio trên Windows và quay trực tiếp
vùng 9:16 thành file MP4 bằng ffmpeg (gdigrab), không cần cài OBS thủ công.

Lưu ý: Khi quay trên Windows, cửa sổ Roblox Studio phải đang mở trên màn hình (không minimize).
"""

from __future__ import annotations

import argparse
import ctypes
from ctypes import wintypes
import shutil
import subprocess
import sys
import time
from pathlib import Path


class RECT(ctypes.Structure):
    _fields_ = [
        ("left", wintypes.LONG),
        ("top", wintypes.LONG),
        ("right", wintypes.LONG),
        ("bottom", wintypes.LONG),
    ]


def find_roblox_studio_windows() -> list[dict[str, object]]:
    """Liệt kê tất cả cửa sổ Roblox Studio đang mở và tọa độ của chúng trên Windows."""
    if sys.platform != "win32":
        return []

    user32 = ctypes.windll.user32
    try:
        # Đảm bảo tọa độ đúng theo pixel thật trên màn hình có DPI scaling (125%, 150%...)
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
    except Exception:
        try:
            user32.SetProcessDPIAware()
        except Exception:
            pass

    results: list[dict[str, object]] = []
    EnumWindowsProc = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)

    def callback(hwnd: int, _lparam: int) -> bool:
        if not user32.IsWindowVisible(hwnd):
            return True
        length = user32.GetWindowTextLengthW(hwnd)
        if length <= 0:
            return True
        buf = ctypes.create_unicode_buffer(length + 1)
        user32.GetWindowTextW(hwnd, buf, length + 1)
        title = buf.value
        if "roblox studio" in title.lower():
            rect = RECT()
            user32.GetWindowRect(hwnd, ctypes.byref(rect))
            w = rect.right - rect.left
            h = rect.bottom - rect.top
            if w > 200 and h > 200:
                results.append({
                    "hwnd": hwnd,
                    "title": title,
                    "left": rect.left,
                    "top": rect.top,
                    "width": w,
                    "height": h,
                })
        return True

    user32.EnumWindows(EnumWindowsProc(callback), 0)
    return results


def compute_center_9x16_region(win: dict[str, object], top_trim: int = 135, bottom_trim: int = 38) -> tuple[int, int, int, int]:
    """Tính vùng quay 9:16 căn giữa bên trong viewport Roblox Studio (bỏ thanh Ribbon trên cùng và Status bar dưới)."""
    left = int(win["left"])
    top = int(win["top"]) + top_trim
    avail_w = max(180, int(win["width"]))
    avail_h = max(320, int(win["height"]) - top_trim - bottom_trim)

    # Giữ đúng tỷ lệ 9:16 và kích thước chẵn (bắt buộc cho libx264 yuv420p)
    target_w = int(avail_h * 9 / 16)
    if target_w > avail_w:
        target_w = avail_w
        target_h = int(target_w * 16 / 9)
    else:
        target_h = avail_h

    target_w = (target_w // 2) * 2
    target_h = (target_h // 2) * 2
    x = left + (avail_w - target_w) // 2
    y = top + (avail_h - target_h) // 2
    return max(0, x), max(0, y), max(180, target_w), max(320, target_h)


def cmd_list(_args: argparse.Namespace) -> int:
    wins = find_roblox_studio_windows()
    if not wins:
        print("Không tìm thấy cửa sổ Roblox Studio nào đang mở (hãy mở Roblox Studio và không thu nhỏ xuống thanh taskbar).")
        return 1
    for i, w in enumerate(wins, start=1):
        x, y, rw, rh = compute_center_9x16_region(w)
        print(f"[{i}] {w['title']}")
        print(f"    Cửa sổ: left={w['left']}, top={w['top']}, {w['width']}x{w['height']}")
        print(f"    Vùng 9:16 đề xuất: x={x}, y={y}, {rw}x{rh}")
    return 0


def cmd_record(args: argparse.Namespace) -> int:
    if not shutil.which("ffmpeg"):
        print("Lỗi: Chưa cài ffmpeg (cài bằng: winget install Gyan.FFmpeg).", file=sys.stderr)
        return 1

    if args.region:
        parts = [int(v.strip()) for v in args.region.split(",")]
        if len(parts) != 4:
            print("Lỗi: --region phải có dạng x,y,width,height (ví dụ: 420,160,540,960).", file=sys.stderr)
            return 1
        x, y, w, h = parts
        w = (w // 2) * 2
        h = (h // 2) * 2
    else:
        wins = find_roblox_studio_windows()
        if not wins:
            print("Lỗi: Không thấy cửa sổ Roblox Studio. Hãy mở Roblox Studio (không thu nhỏ) rồi chạy lại.", file=sys.stderr)
            return 1
        x, y, w, h = compute_center_9x16_region(wins[0], top_trim=args.top_trim, bottom_trim=args.bottom_trim)
        print(f"Đã phát hiện: {wins[0]['title']} -> Quay vùng 9:16: x={x}, y={y}, {w}x{h}")

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)

    if args.delay > 0:
        print(f"Bắt đầu quay sau {args.delay:.1f} giây (hãy giữ cửa sổ Roblox Studio nổi trên cùng)...")
        time.sleep(args.delay)

    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-f", "gdigrab",
        "-framerate", str(args.fps),
        "-offset_x", str(x),
        "-offset_y", str(y),
        "-video_size", f"{w}x{h}",
        "-draw_mouse", "0",
        "-i", "desktop",
        "-t", f"{args.duration:.2f}",
        "-c:v", "libx264", "-preset", "ultrafast", "-crf", "16",
        "-pix_fmt", "yuv420p",
        str(out_path),
    ]

    print(f"Đang quay {args.duration:.2f}s @ {args.fps}fps -> {out_path} ...")
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if proc.returncode != 0:
        print(f"Lỗi ffmpeg gdigrab:\n{proc.stderr}", file=sys.stderr)
        return 1

    print(f"Quay xong! File lưu tại: {out_path}")
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    ap = argparse.ArgumentParser(description="Quay tự động vùng 9:16 của cửa sổ Roblox Studio trên Windows bằng ffmpeg.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("list", help="Tìm cửa sổ Roblox Studio và in vùng quay 9:16 đề xuất.")

    r = sub.add_parser("record", help="Quay trực tiếp vùng 9:16 của Roblox Studio ra MP4.")
    r.add_argument("--duration", type=float, required=True, help="Thời lượng quay tính bằng giây.")
    r.add_argument("--out", required=True, help="Đường dẫn file MP4 lưu lại (ví dụ takes/full_take.mp4).")
    r.add_argument("--fps", type=int, default=60, help="FPS quay (mặc định 60).")
    r.add_argument("--delay", type=float, default=1.5, help="Chờ bao nhiêu giây trước khi bắt đầu ghi (mặc định 1.5s).")
    r.add_argument("--region", default="", help="Tùy chọn vùng quay thủ công x,y,w,h.")
    r.add_argument("--top-trim", type=int, default=135, help="Số pixel bỏ phần thanh Ribbon phía trên (mặc định 135).")
    r.add_argument("--bottom-trim", type=int, default=38, help="Số pixel bỏ thanh trạng thái phía dưới (mặc định 38).")

    args = ap.parse_args()
    if args.cmd == "list":
        return cmd_list(args)
    if args.cmd == "record":
        return cmd_record(args)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
