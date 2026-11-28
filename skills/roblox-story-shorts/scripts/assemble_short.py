#!/usr/bin/env python3
"""
assemble_short.py — Hậu kỳ hoàn chỉnh video Roblox Story Shorts 9:16 (1080x1920) bằng ffmpeg:
- Hỗ trợ 1 file quay liền (--video) HOẶC ghép nhiều take rời (--takes-dir + --timing).
- Tự scale/crop sạch 1080x1920, yuv420p, H.264 chuẩn YouTube Shorts / TikTok.
- Trộn giọng đọc (--voice) + nhạc nền hạ âm lượng (--bgm) + SFX theo mốc giây (--sfx-plan).
- Chuẩn hóa âm lượng -14 LUFS (loudnorm).
- Chuyển subtitles.srt -> ASS đặt đúng vùng an toàn 9:16 (tránh bị nút Like/Caption che) và burn sắc nét.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

VIDEO_EXTS = {".mp4", ".mov", ".mkv", ".webm", ".avi"}


def run_cmd(cmd: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def ffprobe_duration(media_path: Path) -> float:
    proc = run_cmd([
        "ffprobe",
        "-v", "error",
        "-show_entries", "format=duration",
        "-of", "default=noprint_wrappers=1:nokey=1",
        str(media_path),
    ])
    if proc.returncode != 0 or not proc.stdout.strip():
        raise RuntimeError(f"Không đọc được độ dài của {media_path}: {proc.stderr.strip()}")
    return float(proc.stdout.strip())


def parse_srt_timestamp(ts: str) -> float:
    m = re.match(r"(\d+):(\d+):(\d+)[,.](\d+)", ts.strip())
    if not m:
        return 0.0
    h, mn, s, ms = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
    return h * 3600 + mn * 60 + s + ms / 1000.0


def format_ass_time(seconds: float) -> str:
    cs_total = max(0, int(round(seconds * 100)))
    h = cs_total // 360_000
    rem = cs_total % 360_000
    m = rem // 6_000
    rem %= 6_000
    s = rem // 100
    cs = rem % 100
    return f"{h}:{m:02d}:{s:02d}.{cs:02d}"


def escape_ass_text(text: str) -> str:
    return text.replace("\\", r"\\").replace("{", r"\{").replace("}", r"\}").replace("\n", r"\N")


def srt_to_shorts_ass(
    srt_path: Path,
    ass_path: Path,
    font_name: str,
    font_size: int,
    margin_v: int,
    style_mode: str = "kinetic",
) -> Path:
    """
    Tạo file ASS tối ưu vùng an toàn 1080x1920 cho YouTube Shorts / TikTok.
    - kinetic (mặc định): Nổi bật từng từ màu vàng rực (&H0000EAFF&) kèm hiệu ứng pop nhẹ khi đọc tới từ đó.
    - static: Hiện cả cụm 3-5 từ cố định màu trắng viền đen sắc nét.
    """
    raw = srt_path.read_text(encoding="utf-8-sig")
    blocks = re.split(r"\r?\n\s*\r?\n", raw.strip())

    header = f"""[Script Info]
ScriptType: v4.00+
PlayResX: 1080
PlayResY: 1920
WrapStyle: 2
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Shorts,{font_name},{font_size},&H00FFFFFF,&H0000EAFF,&H00121216,&H96000000,-1,0,0,0,100,100,0,0,1,7,2,2,90,140,{margin_v},1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
    events: list[str] = []
    for block in blocks:
        lines = [ln.strip() for ln in block.splitlines() if ln.strip()]
        if len(lines) < 2:
            continue
        time_line = lines[1] if "-->" in lines[1] else lines[0]
        text_lines = lines[2:] if "-->" in lines[1] else lines[1:]
        if "-->" not in time_line or not text_lines:
            continue
        start_str, end_str = time_line.split("-->", 1)
        s_t = parse_srt_timestamp(start_str)
        e_t = parse_srt_timestamp(end_str)
        phrase = " ".join(text_lines).strip()
        words = phrase.split()

        if style_mode == "kinetic" and len(words) >= 2 and (e_t - s_t) >= 0.25:
            weights = [max(1, len(w)) for w in words]
            total_w = sum(weights)
            w_cursor = s_t
            for w_idx, w in enumerate(words):
                w_dur = (e_t - s_t) * (weights[w_idx] / total_w)
                w_end = e_t if w_idx == len(words) - 1 else (w_cursor + w_dur)
                parts: list[str] = []
                for j, tok in enumerate(words):
                    esc_tok = escape_ass_text(tok)
                    if j == w_idx:
                        # Từ đang đọc: màu vàng nổi bật + bật cỡ nhẹ
                        parts.append(r"{\c&H0000EAFF&\fscx110\fscy110}" + esc_tok + r"{\c&H00FFFFFF&\fscx100\fscy100}")
                    else:
                        parts.append(esc_tok)
                # Nhịp pop nhẹ cho câu đầu tiên của cụm
                prefix = r"{\t(0,70,\fscx106\fscy106)\t(70,150,\fscx100\fscy100)}" if w_idx == 0 else ""
                events.append(
                    f"Dialogue: 0,{format_ass_time(w_cursor)},{format_ass_time(max(w_cursor + 0.05, w_end))},Shorts,,0,0,0,,{prefix}{' '.join(parts)}"
                )
                w_cursor = w_end
        else:
            txt = escape_ass_text(phrase)
            prefix = r"{\t(0,80,\fscx108\fscy108)\t(80,160,\fscx100\fscy100)}" if style_mode == "kinetic" else ""
            events.append(f"Dialogue: 0,{format_ass_time(s_t)},{format_ass_time(e_t)},Shorts,,0,0,0,,{prefix}{txt}")

    ass_path.parent.mkdir(parents=True, exist_ok=True)
    ass_path.write_text(header + "\n".join(events) + "\n", encoding="utf-8")
    return ass_path


def escape_ffmpeg_filter_path(path: Path) -> str:
    """Escape đường dẫn Windows cho filter ass= của ffmpeg (C:/dir/a.ass -> C\\:/dir/a.ass)."""
    p = path.resolve().as_posix()
    p = p.replace("\\", "/")
    p = p.replace(":", r"\:")
    p = p.replace("'", r"\'")
    return p


def concat_takes_by_timing(takes_dir: Path, timing_path: Path, work_dir: Path, fps: int) -> Path:
    """Ghép các file takes/shot_01.mp4, shot_02.mp4... khớp đúng thời lượng từng shot trong timing.json."""
    timing = json.loads(timing_path.read_text(encoding="utf-8"))
    shots = timing.get("shots", [])
    if not shots:
        raise RuntimeError("timing.json không có danh sách shots.")

    normalized_takes: list[Path] = []
    for shot in shots:
        sid = int(shot["id"])
        target_dur = float(shot["duration"])
        candidates = [
            takes_dir / f"shot_{sid:02d}{ext}" for ext in VIDEO_EXTS
        ] + [
            takes_dir / f"shot_{sid}{ext}" for ext in VIDEO_EXTS
        ]
        found = next((c for c in candidates if c.is_file()), None)
        if not found:
            raise RuntimeError(f"Thiếu file video cho Shot {sid} trong {takes_dir} (ví dụ shot_{sid:02d}.mp4).")

        clip_out = work_dir / f"norm_shot_{sid:02d}.mp4"
        src_dur = ffprobe_duration(found)
        vf_parts = [
            "scale=1080:1920:force_original_aspect_ratio=increase",
            "crop=1080:1920",
            f"fps={fps}",
        ]
        if src_dur < target_dur:
            pad = max(0.05, target_dur - src_dur + 0.1)
            vf_parts.append(f"tpad=stop_mode=clone:stop_duration={pad:.3f}")

        proc = run_cmd([
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(found),
            "-vf", ",".join(vf_parts),
            "-t", f"{target_dur:.3f}",
            "-an",
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p",
            str(clip_out),
        ])
        if proc.returncode != 0:
            raise RuntimeError(f"Lỗi chuẩn hóa {found.name}: {proc.stderr.strip()}")
        normalized_takes.append(clip_out)

    concat_list = work_dir / "concat.txt"
    concat_lines = [f"file '{p.resolve().as_posix()}'" for p in normalized_takes]
    concat_list.write_text("\n".join(concat_lines) + "\n", encoding="utf-8")

    merged_video = work_dir / "merged_takes.mp4"
    proc = run_cmd([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-f", "concat", "-safe", "0",
        "-i", str(concat_list),
        "-c", "copy",
        str(merged_video),
    ])
    if proc.returncode != 0:
        raise RuntimeError(f"Lỗi nối takes: {proc.stderr.strip()}")
    return merged_video


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")

    ap = argparse.ArgumentParser(description="Ghép video 9:16 + giọng đọc + SFX + nhạc nền + phụ đề chuẩn YouTube Shorts.")
    src_group = ap.add_mutually_exclusive_group(required=True)
    src_group.add_argument("--video", help="File video quay liền từ Roblox Studio.")
    src_group.add_argument("--takes-dir", help="Thư mục chứa từng file take (shot_01.mp4, shot_02.mp4...).")

    ap.add_argument("--timing", default="", help="Đường dẫn timing.json (bắt buộc khi dùng --takes-dir).")
    ap.add_argument("--voice", required=True, help="File giọng đọc chính (ví dụ audio_clean/voice_full.mp3).")
    ap.add_argument("--bgm", default="", help="File nhạc nền tùy chọn (tự động loop và hạ âm lượng).")
    ap.add_argument("--bgm-db", type=float, default=-22.0, help="Mức âm lượng nhạc nền tính theo dB (mặc định -22).")
    ap.add_argument("--sfx-plan", default="", help="File JSON danh sách SFX: [{\"file\": \"...\", \"at\": 2.5, \"volume_db\": -6}].")
    ap.add_argument("--srt", default="", help="File phụ đề .srt để burn lên vùng an toàn 9:16.")
    ap.add_argument("--sub-style", choices=["kinetic", "static"], default="kinetic", help="Kiểu phụ đề: kinetic (nhảy màu vàng từng từ, mặc định) hoặc static.")
    ap.add_argument("--no-burn-sub", action="store_true", help="Không burn phụ đề (để đưa sang CapCut làm chữ động).")
    ap.add_argument("--font", default="Be Vietnam Pro", help="Tên font tiếng Việt cài trên Windows (mặc định: Be Vietnam Pro).")
    ap.add_argument("--font-size", type=int, default=68, help="Cỡ chữ phụ đề trên khung 1080x1920 (mặc định: 68).")
    ap.add_argument("--margin-v", type=int, default=370, help="Khoảng cách phụ đề từ đáy lên (mặc định 370px cho vùng an toàn Shorts).")
    ap.add_argument("--fps", type=int, default=60, help="FPS xuất video (mặc định 60).")
    ap.add_argument("--crf", type=int, default=18, help="Chất lượng H.264 CRF (nhỏ = nét hơn, mặc định 18).")
    ap.add_argument("--trim-start", type=float, default=0.0, help="Cắt bỏ số giây đầu của file --video (ví dụ 1.0s chờ OBS).")
    ap.add_argument("--out", required=True, help="Đường dẫn file MP4 đầu ra (không trùng file đầu vào).")

    args = ap.parse_args()

    voice_path = Path(args.voice).resolve()
    out_path = Path(args.out).resolve()
    if not voice_path.is_file():
        print(f"Lỗi: Không tìm thấy file giọng đọc: {voice_path}", file=sys.stderr)
        return 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    voice_dur = ffprobe_duration(voice_path)

    with tempfile.TemporaryDirectory(prefix="roblox_short_") as tmp:
        work_dir = Path(tmp)

        if args.takes_dir:
            if not args.timing:
                print("Lỗi: Khi dùng --takes-dir bắt buộc phải truyền kèm --timing <timing.json>.", file=sys.stderr)
                return 1
            video_input = concat_takes_by_timing(
                Path(args.takes_dir).resolve(),
                Path(args.timing).resolve(),
                work_dir,
                fps=args.fps,
            )
            trim_start = 0.0
        else:
            video_input = Path(args.video).resolve()
            if not video_input.is_file():
                print(f"Lỗi: Không tìm thấy file video: {video_input}", file=sys.stderr)
                return 1
            if video_input == out_path:
                print("Lỗi: Đường dẫn --out không được trùng với file --video gốc.", file=sys.stderr)
                return 1
            trim_start = max(0.0, float(args.trim_start))

        # 1. Chuẩn bị danh sách input cho ffmpeg
        cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error"]
        if trim_start > 0:
            cmd.extend(["-ss", f"{trim_start:.3f}"])
        cmd.extend(["-i", str(video_input)])  # input 0: video
        cmd.extend(["-i", str(voice_path)])   # input 1: voice

        audio_streams = ["[1:a]"]
        filter_parts: list[str] = []
        next_idx = 2

        if args.bgm:
            bgm_path = Path(args.bgm).resolve()
            if bgm_path.is_file():
                cmd.extend(["-stream_loop", "-1", "-i", str(bgm_path)])
                filter_parts.append(
                    f"[{next_idx}:a]atrim=0:{voice_dur:.3f},volume={args.bgm_db}dB,"
                    f"afade=t=out:st={max(0.0, voice_dur - 1.2):.3f}:d=1.2[bgm]"
                )
                audio_streams.append("[bgm]")
                next_idx += 1

        if args.sfx_plan:
            plan_path = Path(args.sfx_plan).resolve()
            if plan_path.is_file():
                sfx_items = json.loads(plan_path.read_text(encoding="utf-8"))
                for s_idx, item in enumerate(sfx_items):
                    sfx_file = Path(item["file"])
                    if not sfx_file.is_absolute():
                        sfx_file = (plan_path.parent / sfx_file).resolve()
                    if not sfx_file.is_file():
                        print(f"Cảnh báo: Bỏ qua SFX không tồn tại: {sfx_file}")
                        continue
                    delay_ms = max(0, int(round(float(item.get("at", 0.0)) * 1000)))
                    vol_db = float(item.get("volume_db", -6.0))
                    cmd.extend(["-i", str(sfx_file)])
                    tag = f"sfx{s_idx}"
                    filter_parts.append(
                        f"[{next_idx}:a]volume={vol_db}dB,adelay={delay_ms}|{delay_ms}[{tag}]"
                    )
                    audio_streams.append(f"[{tag}]")
                    next_idx += 1

        # 2. Chuỗi filter Video (scale/crop 1080x1920 + phụ đề ASS nếu có)
        vf_chain = [
            "scale=1080:1920:force_original_aspect_ratio=increase",
            "crop=1080:1920",
            f"fps={args.fps}",
        ]
        if args.srt and not args.no_burn_sub:
            srt_path = Path(args.srt).resolve()
            if srt_path.is_file():
                ass_path = out_path.with_suffix(".ass")
                srt_to_shorts_ass(srt_path, ass_path, args.font, args.font_size, args.margin_v, style_mode=args.sub_style)
                escaped_ass = escape_ffmpeg_filter_path(ass_path)
                vf_chain.append(f"ass='{escaped_ass}'")
                print(f"- Đã tạo phụ đề ASS: {ass_path}")

        filter_parts.append(f"[0:v]{','.join(vf_chain)}[vout]")

        # 3. Chuỗi filter Audio (amix + loudnorm -14 LUFS chuẩn YouTube/TikTok)
        if len(audio_streams) == 1:
            filter_parts.append(f"{audio_streams[0]}loudnorm=I=-14:TP=-1.5:LRA=11[aout]")
        else:
            filter_parts.append(
                f"{''.join(audio_streams)}amix=inputs={len(audio_streams)}:duration=first:normalize=0,"
                f"loudnorm=I=-14:TP=-1.5:LRA=11[aout]"
            )

        cmd.extend([
            "-filter_complex", ";".join(filter_parts),
            "-map", "[vout]",
            "-map", "[aout]",
            "-t", f"{voice_dur:.3f}",
            "-c:v", "libx264", "-preset", "medium", "-crf", str(args.crf),
            "-pix_fmt", "yuv420p", "-movflags", "+faststart",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000",
            str(out_path),
        ])

        proc = run_cmd(cmd)
        if proc.returncode != 0:
            print(f"Lỗi ffmpeg khi xuất video:\n{proc.stderr}", file=sys.stderr)
            return 1

    print(f"Hoàn tất! Video 9:16 đã lưu tại: {out_path} ({voice_dur:.2f}s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
