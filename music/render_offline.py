#!/usr/bin/env python3
"""Cross-platform offline MIDI -> OGG loop renderer using FluidSynth + GeneralUser-GS.sf2 + FFmpeg."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import mido
import numpy as np

MUSIC_DIR = Path(__file__).resolve().parent
MIDI_DIR = MUSIC_DIR / "midi"
PREVIEW_DIR = MUSIC_DIR / "previews"
SAMPLE_RATE = 44100

SF2_CANDIDATES = (
    MUSIC_DIR / "sf2" / "GeneralUser-GS.sf2",
    Path.home() / ".local" / "share" / "soundfonts" / "GeneralUser-GS.sf2",
    Path("/usr/share/sounds/sf2/GeneralUser-GS.sf2"),
    Path("/usr/share/sounds/sf2/FluidR3_GM.sf2"),
    Path("/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls"),
)


def find_soundfont(explicit: str | None = None) -> Path:
    if explicit:
        p = Path(explicit).expanduser()
        if p.exists():
            return p
        raise FileNotFoundError(f"SoundFont not found: {p}")
    env_sf2 = os.environ.get("ARCADE_SF2")
    if env_sf2 and Path(env_sf2).expanduser().exists():
        return Path(env_sf2).expanduser()
    for candidate in SF2_CANDIDATES:
        if candidate.exists():
            return candidate
    raise FileNotFoundError(
        "No SoundFont found. Place GeneralUser-GS.sf2 in music/sf2/GeneralUser-GS.sf2 "
        "or set ARCADE_SF2=/path/to/soundfont.sf2"
    )


def render_midi(midi_path: Path, out_ogg: Path, sf2: Path) -> None:
    mid = mido.MidiFile(midi_path)
    total_sec = max(mid.length, 1.0)
    half_start = int((total_sec * 0.5) * SAMPLE_RATE)
    loop_end = int(total_sec * SAMPLE_RATE)

    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        raw_wav = td_path / "raw.wav"
        trim_wav = td_path / "trim.wav"

        subprocess.run(
            [
                "fluidsynth", "-ni", "-R", "1", "-C", "1", "-g", "1.0",
                "-F", str(raw_wav), "-r", str(SAMPLE_RATE), str(sf2), str(midi_path),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

        with wave.open(str(raw_wav), "rb") as wf:
            frames = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
            arr = frames.reshape(-1, wf.getnchannels())

        if half_start > SAMPLE_RATE and arr.shape[0] >= loop_end:
            seg = arr[half_start:loop_end]
        else:
            seg = arr[: min(loop_end, arr.shape[0])]

        peak = float(np.max(np.abs(seg))) if seg.size else 1.0
        if peak > 0.0:
            seg = seg * (0.88 / peak)

        pcm = np.clip(seg * 32767.0, -32768, 32767).astype(np.int16)
        with wave.open(str(trim_wav), "wb") as wf:
            wf.setnchannels(pcm.shape[1])
            wf.setsampwidth(2)
            wf.setframerate(SAMPLE_RATE)
            wf.writeframes(pcm.tobytes())

        subprocess.run(
            ["ffmpeg", "-y", "-i", str(trim_wav), "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-b:a", "192k", str(out_ogg)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def main() -> None:
    if not shutil.which("fluidsynth") or not shutil.which("ffmpeg"):
        raise RuntimeError("Both 'fluidsynth' and 'ffmpeg' must be installed on PATH.")

    args = [a for a in sys.argv[1:] if not a.startswith("--sf2=")]
    sf2_arg = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--sf2=")), None)
    sf2 = find_soundfont(sf2_arg)
    print(f"Using SoundFont: {sf2}")

    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    (PREVIEW_DIR / ".gdignore").touch()

    midis = sorted(MIDI_DIR.glob("*.mid"))
    if args:
        wanted = set(args)
        midis = [m for m in midis if m.name in wanted or m.stem in wanted]

    for m in midis:
        out_ogg = PREVIEW_DIR / f"{m.stem}.ogg"
        print(f"Rendering {m.name} -> {out_ogg.name} ...", flush=True)
        render_midi(m, out_ogg, sf2)
        print(f"  OK ({out_ogg.stat().st_size} bytes)", flush=True)


if __name__ == "__main__":
    main()
