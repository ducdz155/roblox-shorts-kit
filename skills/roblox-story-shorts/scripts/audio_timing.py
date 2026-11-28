#!/usr/bin/env python3
"""
audio_timing.py — Công cụ trung tâm cho Roblox Story Shorts:
1. check             : Kiểm tra Python, ffmpeg, ffprobe, ElevenLabs SDK & API key.
2. measure           : Cắt khoảng lặng, đo thời lượng từng câu, ghép voice_full.mp3,
                       phân tích khẩu hình tiếng Việt (mouth_track) trực tiếp từ sóng âm WAV,
                       xuất timing.json và subtitles.srt chuẩn cụm 3-5 từ.
3. generate-shotdata : Tự động sinh file ShotData.luau (--!strict) khớp chính xác
                       timing + khẩu hình lip-sync + góc máy 9:16 để nạp thẳng vào Roblox Studio.

Chỉ dùng thư viện chuẩn Python + ffmpeg/ffprobe.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import math
import os
import re
import shutil
import struct
import subprocess
import sys
import unicodedata
import wave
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
            if remaining == max_words + 1:
                take = max(2, remaining // 2)
            else:
                take = max_words
            chunks.append(" ".join(words[idx : idx + take]))
            idx += take

    return chunks


def text_to_vietnamese_visemes(text: str) -> list[str]:
    """Ánh xạ chữ tiếng Việt sang 4 nhóm khẩu hình cơ bản: C (đóng/m-b-p), A (a/ă/â), O (o/ô/ơ/u/ư), E (e/ê/i/y)."""
    if not text:
        return ["A", "E", "O", "A"]
    decomposed = unicodedata.normalize("NFD", text.lower())
    plain = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    plain = plain.replace("đ", "d")

    visemes: list[str] = []
    for ch in plain:
        if ch in "mbp":
            visemes.append("C")
        elif ch == "a":
            visemes.append("A")
        elif ch in "ou":
            visemes.append("O")
        elif ch in "eiy":
            visemes.append("E")
        elif ch in ",.;:!?":
            visemes.append("C")
    return visemes or ["A", "E", "O"]


def build_vietnamese_mouth_track(wav_path: Path, text: str, step_sec: float = 0.06) -> str:
    """
    Đọc sóng âm PCM từ WAV sạch (16-bit mono) theo từng khung 60ms để tạo chuỗi khẩu hình
    khớp chính xác nhịp nói / khoảng ngắt của giọng đọc tiếng Việt.
    """
    visemes = text_to_vietnamese_visemes(text)
    with wave.open(str(wav_path), "rb") as wf:
        sr = wf.getframerate()
        nchannels = wf.getnchannels()
        sampwidth = wf.getsampwidth()
        nframes = wf.getnframes()
        raw = wf.readframes(nframes)

    if sampwidth != 2 or nframes == 0:
        return ""

    total_samples = len(raw) // 2
    samples = struct.unpack(f"<{total_samples}h", raw)
    if nchannels > 1:
        samples = samples[::nchannels]

    step_samples = max(1, int(sr * step_sec))
    rms_values: list[float] = []
    for i in range(0, len(samples), step_samples):
        chunk = samples[i : i + step_samples]
        if not chunk:
            continue
        mean_sq = sum(s * s for s in chunk) / len(chunk)
        rms_values.append(math.sqrt(mean_sq))

    if not rms_values:
        return ""

    sorted_rms = sorted(rms_values)
    ref_peak = sorted_rms[int(0.9 * (len(sorted_rms) - 1))] if len(sorted_rms) > 1 else sorted_rms[0]
    if ref_peak < 1e-6:
        return "C" * len(rms_values)

    silence_thresh = max(180.0, ref_peak * 0.14)
    out_chars: list[str] = []
    n_frames = len(rms_values)
    v_len = len(visemes)

    for idx, rms in enumerate(rms_values):
        if rms < silence_thresh:
            out_chars.append("C")
            continue
        v_pos = min(v_len - 1, int((idx / max(1, n_frames)) * v_len))
        vis = visemes[v_pos]
        # Khi âm lượng đỉnh mạnh mà rơi vào 'C' (phụ âm ngắn) -> mở nhẹ sang A/E cho tự nhiên
        if vis == "C" and rms > ref_peak * 0.65:
            vis = "E"
        out_chars.append(vis)

    return "".join(out_chars)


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


def lua_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ").replace("\r", "")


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
    mouth_step = 0.06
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
        mouth_track = build_vietnamese_mouth_track(clean_wav, text, step_sec=mouth_step)

        timing_shots.append({
            "id": idx,
            "file": raw_file.name,
            "start": round(start_t, 3),
            "end": round(end_t, 3),
            "speech_duration": round(speech_dur, 3),
            "duration": round(shot_dur, 3),
            "text": text,
            "mouth_step": mouth_step,
            "mouth_track": mouth_track,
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

    print(f"Đã xử lý {len(timing_shots)} shot | Tổng thời lượng: {cursor:.2f}s (kèm mouth_track lip-sync)")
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


def cmd_generate_shotdata(args: argparse.Namespace) -> int:
    """Tự động sinh file ShotData.luau (--!strict) từ script.json + timing.json."""
    script_data = json.loads(Path(args.script).resolve().read_text(encoding="utf-8"))
    timing_data = json.loads(Path(args.timing).resolve().read_text(encoding="utf-8"))

    timing_by_id = {int(s["id"]): s for s in timing_data.get("shots", [])}
    script_shots = script_data.get("shots", [])
    default_lighting = script_data.get("lighting_default", "Noon")
    actors_meta = script_data.get("actors", [])
    default_actor = actors_meta[0]["name"] if actors_meta else "MainChar"

    # Tự động xoay vòng cỡ cảnh & góc máy để tránh 2 shot liên tiếp nhàm chán
    shot_cycle = ["WS", "MCU", "CU", "MS", "Low", "MCU"]
    yaw_cycle = [-16, 14, -8, 18, -20, 10]

    luau_lines = [
        "--!strict",
        "-- Tự động sinh bởi audio_timing.py generate-shotdata",
        "-- Đặt tại: ReplicatedStorage/StoryKit/ShotData (ModuleScript)",
        "",
        "return {",
    ]

    for idx, s in enumerate(script_shots, start=1):
        sid = int(s.get("id", idx))
        t_info = timing_by_id.get(sid, {})
        dur = float(t_info.get("duration", s.get("duration", 3.0)))
        text = str(s.get("text", t_info.get("text", ""))).strip()
        mouth_track = str(t_info.get("mouth_track", ""))
        mouth_step = float(t_info.get("mouth_step", 0.06))

        cam = s.get("camera") or {}
        focus_actor = str(cam.get("actor") or s.get("actor_focus") or default_actor)
        shot_type = str(cam.get("shotType") or s.get("shot_type") or shot_cycle[(idx - 1) % len(shot_cycle)])
        yaw_deg = float(cam.get("yawDeg", yaw_cycle[(idx - 1) % len(yaw_cycle)]))
        dolly = float(cam.get("dolly", 0.65 if shot_type != "WS" else 1.0))
        shake_int = float(cam.get("shakeIntensity", 0.10 if str(s.get("mood", "")) in {"shocked", "scared", "angry"} else 0.0))

        lighting = s.get("lighting") or (default_lighting if idx == 1 else None)
        mood = str(s.get("mood", "neutral"))
        anim = str(s.get("anim", "shock" if mood in {"shocked", "scared"} else ("sleep" if mood == "sleepy" else "talk")))

        luau_lines.append("\t{")
        luau_lines.append(f"\t\tid = {sid},")
        luau_lines.append(f"\t\tduration = {dur:.3f},")
        if lighting:
            luau_lines.append(f'\t\tlighting = "{lua_escape(str(lighting))}",')
            if idx > 1:
                luau_lines.append("\t\tlightingTween = 0.45,")
        luau_lines.append(f'\t\tcaption = "{lua_escape(text)}",')
        luau_lines.append("\t\tcamera = {")
        luau_lines.append(f'\t\t\tactor = "{lua_escape(focus_actor)}",')
        luau_lines.append(f'\t\t\tshotType = "{lua_escape(shot_type)}",')
        luau_lines.append(f"\t\t\tyawDeg = {yaw_deg:.1f},")
        luau_lines.append(f"\t\t\tdolly = {dolly:.2f},")
        if shake_int > 0:
            luau_lines.append(f"\t\t\tshakeIntensity = {shake_int:.2f},")
            luau_lines.append("\t\t\tshakeDuration = 0.35,")
        luau_lines.append("\t\t},")

        actions = s.get("actions")
        luau_lines.append("\t\tactions = {")
        if isinstance(actions, list) and actions:
            for act in actions:
                a_name = str(act.get("actor", focus_actor))
                a_mood = str(act.get("mood", mood))
                a_anim = str(act.get("anim", anim))
                a_talk = bool(act.get("talking", a_name == focus_actor))
                luau_lines.append("\t\t\t{")
                luau_lines.append(f'\t\t\t\tactor = "{lua_escape(a_name)}",')
                luau_lines.append(f'\t\t\t\tmood = "{lua_escape(a_mood)}",')
                luau_lines.append(f'\t\t\t\tanim = "{lua_escape(a_anim)}",')
                if a_talk and mouth_track:
                    luau_lines.append(f'\t\t\t\tmouthTrack = "{mouth_track}",')
                    luau_lines.append(f"\t\t\t\tmouthStep = {mouth_step:.3f},")
                else:
                    luau_lines.append(f"\t\t\t\ttalking = {'true' if a_talk else 'false'},")
                luau_lines.append("\t\t\t},")
        else:
            luau_lines.append("\t\t\t{")
            luau_lines.append(f'\t\t\t\tactor = "{lua_escape(focus_actor)}",')
            luau_lines.append(f'\t\t\t\tmood = "{lua_escape(mood)}",')
            luau_lines.append(f'\t\t\t\tanim = "{lua_escape(anim)}",')
            if mouth_track:
                luau_lines.append(f'\t\t\t\tmouthTrack = "{mouth_track}",')
                luau_lines.append(f"\t\t\t\tmouthStep = {mouth_step:.3f},")
            else:
                luau_lines.append("\t\t\t\ttalking = true,")
            luau_lines.append("\t\t\t},")
        luau_lines.append("\t\t},")
        luau_lines.append("\t},")

    luau_lines.append("}")
    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(luau_lines) + "\n", encoding="utf-8")
    print(f"Đã sinh ShotData.luau ({len(script_shots)} shot) tại: {out_path}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(description="Đo timing giọng đọc, phân tích lip-sync và sinh ShotData.luau cho Roblox Story Shorts.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("check", help="Kiểm tra Python, ffmpeg, ffprobe và ElevenLabs.")

    m = sub.add_parser("measure", help="Đo thời lượng từng shot, cắt khoảng lặng, tạo mouth_track lip-sync, voice_full.mp3 và subtitles.srt.")
    m.add_argument("audio_dir", help="Thư mục chứa shot_01.mp3, shot_02.mp3...")
    m.add_argument("--script", default="", help="Đường dẫn script.json để sinh lip-sync tiếng Việt và subtitles.srt.")
    m.add_argument("--out-dir", default=".", help="Thư mục project để lưu audio_clean/, timing.json, subtitles.srt.")
    m.add_argument("--trim-silence", action="store_true", help="Tự động cắt khoảng lặng đầu/cuối mỗi file giọng.")
    m.add_argument("--silence-db", type=float, default=-42.0, help="Ngưỡng dB nhận diện khoảng lặng (mặc định -42).")
    m.add_argument("--gap", type=float, default=0.12, help="Khoảng nghỉ giữa các shot tính bằng giây (mặc định 0.12s).")
    m.add_argument("--max-words", type=int, default=5, help="Số từ tối đa mỗi dòng phụ đề Shorts (mặc định 5).")

    g = sub.add_parser("generate-shotdata", help="Tự động sinh ShotData.luau (--!strict) từ script.json và timing.json.")
    g.add_argument("--script", required=True, help="Đường dẫn script.json.")
    g.add_argument("--timing", required=True, help="Đường dẫn timing.json.")
    g.add_argument("--out", required=True, help="Đường dẫn file ShotData.luau đầu ra.")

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
    if args.cmd == "generate-shotdata":
        return cmd_generate_shotdata(args)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
