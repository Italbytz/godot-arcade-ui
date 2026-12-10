#!/usr/bin/env python3
"""Cross-platform offline MIDI -> OGG loop renderer.

Uses `agentic_asset_pipeline.midi_master` (4-stem split + FluidSynth + NumPy DSP mastering)
when `agentic-asset-pipeline` is available alongside `godot-arcade-ui`, falling back to
direct FluidSynth + FFmpeg/SoX otherwise.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

MUSIC_DIR = Path(__file__).resolve().parent
MIDI_DIR = MUSIC_DIR / "midi"
PREVIEW_DIR = MUSIC_DIR / "previews"
SAMPLE_RATE = 44100

_PIPELINE_ROOT = MUSIC_DIR.parents[2] / "python" / "pypi-agentic-asset-pipeline"
if _PIPELINE_ROOT.is_dir() and str(_PIPELINE_ROOT) not in sys.path:
    sys.path.insert(0, str(_PIPELINE_ROOT))

try:
    from agentic_asset_pipeline import dsp_mastering as _dsp
    from agentic_asset_pipeline import midi_master as _midi_master
except ImportError:
    _dsp = None
    _midi_master = None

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


def _encode_ogg(wav_path: Path, out_ogg: Path) -> None:
    if shutil.which("sox"):
        subprocess.run(
            ["sox", str(wav_path), "-C", "6", str(out_ogg)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        return
    subprocess.run(
        ["ffmpeg", "-y", "-i", str(wav_path), "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-b:a", "192k", str(out_ogg)],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def render_midi(midi_path: Path, out_ogg: Path, sf2: Path) -> None:
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        trim_wav = td_path / "trim.wav"

        if _midi_master is not None and _dsp is not None:
            # Source MIDIs in arcade-ui/music/midi/ are already 2x doubled:
            # render stems once (loop_2x=False) and slice the 2nd half for seamless tails.
            res = _midi_master.master_midi(str(midi_path), str(td_path), sf2_path=str(sf2), loop_2x=False)
            with wave.open(res["wav"], "rb") as wf:
                sr = wf.getframerate()
                raw = wf.readframes(wf.getnframes())
            stereo_2x = (np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0).reshape(-1, 2).T
            half = stereo_2x[:, stereo_2x.shape[1] // 2 :]
            final = _dsp.master_limit(half, drive=1.18, peak=0.90)
            _dsp.export_audio(final, sr, str(trim_wav), None)
            _encode_ogg(trim_wav, out_ogg)
            return

        import mido

        mid = mido.MidiFile(midi_path)
        total_sec = max(mid.length, 1.0)
        half_start = int((total_sec * 0.5) * SAMPLE_RATE)
        loop_end = int(total_sec * SAMPLE_RATE)
        raw_wav = td_path / "raw.wav"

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

        _encode_ogg(trim_wav, out_ogg)


def main() -> None:
    if not shutil.which("fluidsynth") or not shutil.which("ffmpeg"):
        raise RuntimeError("Both 'fluidsynth' and 'ffmpeg' must be installed on PATH.")

    args = [a for a in sys.argv[1:] if not a.startswith("--sf2=")]
    sf2_arg = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--sf2=")), None)
    sf2 = find_soundfont(sf2_arg)
    print(f"Using SoundFont: {sf2}")

    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    (PREVIEW_DIR / ".gdignore").touch()

    midis = sorted(m for m in MIDI_DIR.glob("*.mid") if not m.stem.endswith("_logic"))
    if args:
        wanted = set(args)
        midis = [m for m in midis if m.name in wanted or m.stem in wanted]

    use_logic_variants = _midi_master is not None and _dsp is not None
    for m in midis:
        out_ogg = PREVIEW_DIR / f"{m.stem}.ogg"
        logic_m = MIDI_DIR / f"{m.stem}_logic.mid"
        src_mid = logic_m if (use_logic_variants and logic_m.is_file()) else m
        print(f"Rendering {src_mid.name} -> {out_ogg.name} ...", flush=True)
        render_midi(src_mid, out_ogg, sf2)
        print(f"  OK ({out_ogg.stat().st_size} bytes)", flush=True)


if __name__ == "__main__":
    main()
