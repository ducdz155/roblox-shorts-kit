#!/usr/bin/env python3
"""
audio_timing.py — Kiểm tra môi trường, cắt khoảng lặng, đo thời lượng từng câu giọng đọc,
ghép thành voice_full.mp3, xuất timing.json (khớp DirectorModule) và subtitles.srt chuẩn Shorts 9:16.

Chỉ dùng thư viện chuẩn Python + ffmpeg/ffprobe.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

AUDIO_EXTS = {".mp3", ".wav", ".m4a", ".ogg", ".flac", ".aac"}


def natural_key(path: Path) -> list[int | str]:
    return [int(tok) if tok.isdigit() else tok.lower() for tok in re.split(r"(\d+)", path.name)]


def run_cmd(cmd: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def ffprobe_duration(audio_path: Path) -> float:
    proc = run_cmd([
        "ffprobe",
        "-v", "error",
        "-show_entries", "format=duration",
        "-of", "default=noprint_wrappers=1:nokey=1",
        str(audio_path),
    ])
    if proc.returncode != 0:
        raise RuntimeError(f"ffprobe lỗi với {audio_path.name}: {proc.stderr.strip()}")
    val = proc.stdout.strip()
    if not val:
        raise RuntimeError(f"Không đọc được độ dài của {audio_path.name}")
    return float(val)


def format_srt_time(seconds: float) -> str:
    ms_total = max(0, int(round(seconds * 1000)))
    hours = ms_total // 3_600_000
    rem = ms_total % 3_600_000
    minutes = rem // 60_000
    rem %= 60_000
    secs = rem // 1000
    ms = rem % 1000
    return f"{hours:02d}:{minutes:02d}:{secs:02d},{ms:03d}"


def chunk_shorts_caption(text: str, max_words: int = 5) -> list[str]:
    """Tách câu tiếng Việt thành các cụm ngắn 3-5 từ để phụ đề Shorts dễ đọc, không chiếm màn hình."""
    cleaned = re.sub(r"\s+", " ", text.strip())
    if not cleaned:
        return []

    # Ưu tiên ngắt theo dấu phẩy/chấm/chấm hỏi trước
    clauses = [c.strip() for c in re.split(r"(?<=[,.;:!?…])\s+", cleaned) if c.strip()]
    chunks: list[str] = []

    for clause in clauses:
        words = clause.split(" ")
        if len(words) <= max_words:
            chunks.append(clause)
            continue

        idx = 0
        while idx < len(words):
            remaining = len(words) - idx
            if remaining <= max_words:
                chunks.append(" ".join(words[idx:]))
                break
            # Tránh để sót 1 từ lẻ ở dòng cuối (ví dụ 6 từ -> chia 3 + 3 thay vì 5 + 1)
            if remaining == max_words + 1:
                take = max(2, remaining // 2)
            else:
                take = max_words
            chunks.append(" ".join(words[idx : idx + take]))
            idx += take

    return chunks


def trim_clip_silence(src: Path, dst: Path, threshold_db: float = -42.0) -> Path:
    """Cắt khoảng lặng đầu/cuối để nhịp kể chuyện dồn dập; nếu lỗi hoặc rỗng sẽ giữ bản chuẩn hóa."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    af = (
        f"silenceremove=start_periods=1:start_threshold={threshold_db}dB:start_duration=0.04,"
        f"areverse,"
        f"silenceremove=start_periods=1:start_threshold={threshold_db}dB:start_duration=0.06,"
        f"areverse"
    )
    proc = run_cmd([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-af", af,
        "-ar", "48000", "-ac", "1", "-c:a", "pcm_s16le",
        str(dst),
    ])
    if proc.returncode == 0 and dst.exists() and ffprobe_duration(dst) >= 0.25:
        return dst

    # Fallback: chỉ chuyển sang 48kHz mono WAV không cắt khoảng lặng
    proc2 = run_cmd([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(src),
        "-ar", "48000", "-ac", "1", "-c:a", "pcm_s16le",
        str(dst),
    ])
    if proc2.returncode != 0:
        raise RuntimeError(f"ffmpeg không xử lý được {src.name}: {proc2.stderr.strip()}")
    return dst


def build_voice_full(clips: list[Path], gap_sec: float, out_mp3: Path) -> None:
    """Ghép danh sách WAV sạch thành 1 file voice_full.mp3 với khoảng nghỉ nhỏ giữa các shot."""
    out_mp3.parent.mkdir(parents=True, exist_ok=True)
    if not clips:
        raise RuntimeError("Không có file âm thanh nào để ghép.")

    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error"]
    for clip in clips:
        cmd.extend(["-i", str(clip)])

    filter_parts: list[str] = []
    concat_inputs: list[str] = []

    for i in range(len(clips)):
        if gap_sec > 0 and i < len(clips) - 1:
            filter_parts.append(f"[{i}:a]apad=pad_dur={gap_sec:.3f}[a{i}]")
            concat_inputs.append(f"[a{i}]")
        else:
            concat_inputs.append(f"[{i}:a]")

    filter_parts.append(f"{''.join(concat_inputs)}concat=n={len(clips)}:v=0:a=1[outa]")
    cmd.extend([
        "-filter_complex", ";".join(filter_parts),
        "-map", "[outa]",
        "-c:a", "libmp3lame", "-b:a", "192k",
        str(out_mp3),
    ])

    proc = run_cmd(cmd)
    if proc.returncode != 0:
        raise RuntimeError(f"Lỗi ghép voice_full.mp3: {proc.stderr.strip()}")


def cmd_check(_args: argparse.Namespace) -> int:
    print("=== Kiểm tra môi trường Roblox Story Shorts ===")
    py_ver = f"{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}"
    py_ok = sys.version_info >= (3, 10)
    print(f"- Python: {py_ver} ({'OK' if py_ok else 'Nên dùng Python 3.10+'})")

    ffmpeg_path = shutil.which("ffmpeg")
    ffprobe_path = shutil.which("ffprobe")
    print(f"- ffmpeg: {'OK (' + ffmpeg_path + ')' if ffmpeg_path else 'CHƯA CÀI (cài bằng: winget install Gyan.FFmpeg)'}")
    print(f"- ffprobe: {'OK' if ffprobe_path else 'CHƯA CÀI'}")

    has_elevenlabs_pkg = importlib.util.find_spec("elevenlabs") is not None
    has_elevenlabs_key = bool(os.environ.get("ELEVENLABS_API_KEY", "").strip())
    print(f"- Python elevenlabs SDK: {'OK' if has_elevenlabs_pkg else 'Chưa cài (pip install elevenlabs)'}")
    print(f"- Biến môi trường ELEVENLABS_API_KEY: {'Đã có' if has_elevenlabs_key else 'Chưa đặt (có thể đặt trong .env của project)'}")

    return 0 if (ffmpeg_path and ffprobe_path) else 1


def cmd_measure(args: argparse.Namespace) -> int:
    audio_dir = Path(args.audio_dir).resolve()
    out_dir = Path(args.out_dir).resolve()
    clean_dir = out_dir / "audio_clean"
    clean_dir.mkdir(parents=True, exist_ok=True)

    if not audio_dir.is_dir():
        print(f"Lỗi: Không tìm thấy thư mục âm thanh: {audio_dir}", file=sys.stderr)
        return 1

    raw_files = sorted(
        [p for p in audio_dir.iterdir() if p.is_file() and p.suffix.lower() in AUDIO_EXTS],
        key=natural_key,
    )
    if not raw_files:
        print(f"Lỗi: Không tìm thấy file âm thanh ({', '.join(sorted(AUDIO_EXTS))}) trong {audio_dir}", file=sys.stderr)
        return 1

    script_texts: dict[int, str] = {}
    if args.script:
        script_path = Path(args.script).resolve()
        if script_path.is_file():
            data = json.loads(script_path.read_text(encoding="utf-8"))
            for idx, shot in enumerate(data.get("shots", []), start=1):
                sid = int(shot.get("id", idx))
                script_texts[sid] = str(shot.get("text", "")).strip()

    gap = max(0.0, float(args.gap))
    clean_wavs: list[Path] = []
    timing_shots: list[dict[str, object]] = []
    srt_entries: list[tuple[float, float, str]] = []
    cursor = 0.0

    for idx, raw_file in enumerate(raw_files, start=1):
        clean_wav = clean_dir / f"shot_{idx:02d}.wav"
        if args.trim_silence:
            trim_clip_silence(raw_file, clean_wav, threshold_db=args.silence_db)
        else:
            proc = run_cmd([
                "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
                "-i", str(raw_file),
                "-ar", "48000", "-ac", "1", "-c:a", "pcm_s16le",
                str(clean_wav),
            ])
            if proc.returncode != 0:
                raise RuntimeError(f"Lỗi chuyển WAV {raw_file.name}: {proc.stderr.strip()}")

        speech_dur = ffprobe_duration(clean_wav)
        shot_gap = gap if idx < len(raw_files) else 0.0
        shot_dur = speech_dur + shot_gap
        start_t = cursor
        end_t = cursor + shot_dur
        text = script_texts.get(idx, "")

        timing_shots.append({
            "id": idx,
            "file": raw_file.name,
            "start": round(start_t, 3),
            "end": round(end_t, 3),
            "speech_duration": round(speech_dur, 3),
            "duration": round(shot_dur, 3),
            "text": text,
        })

        if text:
            chunks = chunk_shorts_caption(text, max_words=args.max_words)
            if chunks:
                weights = [max(1, len(c)) for c in chunks]
                total_w = sum(weights)
                sub_cursor = start_t
                for c_idx, (chunk, w) in enumerate(zip(chunks, weights)):
                    c_dur = speech_dur * (w / total_w)
                    c_end = (start_t + speech_dur) if c_idx == len(chunks) - 1 else (sub_cursor + c_dur)
                    srt_entries.append((sub_cursor, max(sub_cursor + 0.15, c_end), chunk))
                    sub_cursor = c_end

        clean_wavs.append(clean_wav)
        cursor = end_t

    voice_full = clean_dir / "voice_full.mp3"
    build_voice_full(clean_wavs, gap, voice_full)

    timing_out = out_dir / "timing.json"
    timing_payload = {
        "total_duration": round(cursor, 3),
        "gap_seconds": gap,
        "voice_full": str(voice_full),
        "shot_count": len(timing_shots),
        "shots": timing_shots,
    }
    timing_out.write_text(json.dumps(timing_payload, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"Đã xử lý {len(timing_shots)} shot | Tổng thời lượng: {cursor:.2f}s")
    print(f"- Voice ghép liền mạch: {voice_full}")
    print(f"- Bảng timing:          {timing_out}")

    if srt_entries:
        srt_out = out_dir / "subtitles.srt"
        lines: list[str] = []
        for num, (s_t, e_t, content) in enumerate(srt_entries, start=1):
            lines.append(str(num))
            lines.append(f"{format_srt_time(s_t)} --> {format_srt_time(e_t)}")
            lines.append(content)
            lines.append("")
        srt_out.write_text("\n".join(lines), encoding="utf-8")
        print(f"- Phụ đề Shorts (.srt): {srt_out} ({len(srt_entries)} dòng)")

    return 0


def build_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(description="Đo timing giọng đọc và tạo phụ đề cho Roblox Story Shorts.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("check", help="Kiểm tra Python, ffmpeg, ffprobe và ElevenLabs.")

    m = sub.add_parser("measure", help="Đo thời lượng từng shot, cắt khoảng lặng, ghép voice_full.mp3 và tạo timing.json.")
    m.add_argument("audio_dir", help="Thư mục chứa shot_01.mp3, shot_02.mp3...")
    m.add_argument("--script", default="", help="Đường dẫn script.json để tự sinh subtitles.srt.")
    m.add_argument("--out-dir", default=".", help="Thư mục project để lưu audio_clean/, timing.json, subtitles.srt.")
    m.add_argument("--trim-silence", action="store_true", help="Tự động cắt khoảng lặng đầu/cuối mỗi file giọng.")
    m.add_argument("--silence-db", type=float, default=-42.0, help="Ngưỡng dB nhận diện khoảng lặng (mặc định -42).")
    m.add_argument("--gap", type=float, default=0.12, help="Khoảng nghỉ giữa các shot tính bằng giây (mặc định 0.12s).")
    m.add_argument("--max-words", type=int, default=5, help="Số từ tối đa mỗi dòng phụ đề Shorts (mặc định 5).")

    return ap


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = build_parser()
    args = parser.parse_args()
    if args.cmd == "check":
        return cmd_check(args)
    if args.cmd == "measure":
        return cmd_measure(args)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
