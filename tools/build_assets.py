#!/usr/bin/env python3
"""Generate standard UI SFX and lobby music for godot-arcade-ui via agentic_asset_pipeline."""

from __future__ import annotations

import math
import shutil
import struct
import sys
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "addons" / "arcade_ui" / "assets" / "audio"
AUDIO_DIR.mkdir(parents=True, exist_ok=True)

_PKG_ROOT = ROOT.parents[1] / "python" / "pypi-agentic-asset-pipeline"
if _PKG_ROOT.is_dir() and str(_PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(_PKG_ROOT))

from agentic_asset_pipeline import (  # noqa: E402
    add_midi_note,
    find_soundfont,
    render_midi_loop,
    save_dsp_ogg,
)


def generate_ui_sfx() -> None:
    sr = 44100

    # 1. Focus move tick
    t_m = np.linspace(0, 0.055, int(sr * 0.055), endpoint=False)
    f_m = 680.0 + 260.0 * np.exp(-35.0 * t_m)
    ph_m = np.cumsum(2.0 * math.pi * f_m / sr)
    sig_m = np.sin(ph_m) * np.exp(-42.0 * t_m) * 0.45
    save_dsp_ogg(AUDIO_DIR / "ui_move.ogg", sig_m, None, sr)

    # 2. Confirm chime (two-note crisp fifth)
    t_c1 = np.linspace(0, 0.07, int(sr * 0.07), endpoint=False)
    t_c2 = np.linspace(0, 0.14, int(sr * 0.14), endpoint=False)
    s_c1 = np.sin(2.0 * math.pi * 660.0 * t_c1) * np.exp(-22.0 * t_c1) * 0.50
    s_c2 = np.sin(2.0 * math.pi * 990.0 * t_c2) * np.exp(-15.0 * t_c2) * 0.55
    save_dsp_ogg(AUDIO_DIR / "ui_confirm.ogg", np.concatenate([s_c1, s_c2]), ["reverb", "12"], sr)

    # 3. Back blip (short downward sweep)
    t_b = np.linspace(0, 0.12, int(sr * 0.12), endpoint=False)
    f_b = 520.0 * np.exp(-10.0 * t_b) + 210.0
    ph_b = np.cumsum(2.0 * math.pi * f_b / sr)
    sig_b = np.sin(ph_b) * np.exp(-20.0 * t_b) * 0.50
    save_dsp_ogg(AUDIO_DIR / "ui_back.ogg", sig_b, ["reverb", "10"], sr)

    # 4. Pause chime (clean dual pulse)
    t_p = np.linspace(0, 0.16, int(sr * 0.16), endpoint=False)
    sig_p = (
        np.sin(2.0 * math.pi * 523.25 * t_p) * 0.45
        + np.sin(2.0 * math.pi * 783.99 * t_p) * 0.35
    ) * np.exp(-14.0 * t_p)
    save_dsp_ogg(AUDIO_DIR / "ui_pause.ogg", sig_p, ["reverb", "18"], sr)

    # 5. Victory / Match-Over arpeggio (C5 - E5 - G5 - C6)
    notes = [523.25, 659.25, 783.99, 1046.50]
    parts = []
    for idx, freq in enumerate(notes):
        dur = 0.28 if idx == len(notes) - 1 else 0.09
        t_v = np.linspace(0, dur, int(sr * dur), endpoint=False)
        env = np.exp((-7.5 if idx == len(notes) - 1 else -14.0) * t_v)
        tone = (np.sin(2.0 * math.pi * freq * t_v) * 0.65 + np.sin(4.0 * math.pi * freq * t_v) * 0.2) * env
        parts.append(tone * 0.65)
    save_dsp_ogg(AUDIO_DIR / "ui_victory.ogg", np.concatenate(parts), ["reverb", "24"], sr)
    print("  -> UI SFX: ui_move, ui_confirm, ui_back, ui_pause, ui_victory")


def generate_lobby_music() -> None:
    sf2 = find_soundfont()
    if not (shutil.which("fluidsynth") and shutil.which("ffmpeg") and sf2):
        print("  -> Skipping ui_lobby.ogg (fluidsynth/ffmpeg/soundfont missing)")
        return

    bpm = 112
    tpq = 480
    bar_len = tpq * 4
    s16 = tpq // 4

    events: list[tuple[int, bytes]] = [
        (0, b"\xFF\x51\x03" + struct.pack(">I", int(60_000_000 / bpm))[1:]),
        (0, bytes([0xC0, 4])),   # Electric Piano 1
        (0, bytes([0xC1, 33])),  # Fingered Bass
        (0, bytes([0xC2, 89])),  # Warm Pad
        (0, bytes([0xB0, 91, 70])),
        (0, bytes([0xB2, 91, 90])),
        (0, bytes([0xB9, 91, 45])),
    ]
    bars = [
        (36, [48, 52, 55, 59]),  # Cmaj7
        (33, [45, 48, 52, 55]),  # Am7
        (29, [41, 45, 48, 52]),  # Fmaj7
        (31, [43, 47, 50, 53]),  # G7
    ]
    arp = [0, 1, 2, 3, 2, 1, 2, 3]
    for lp in range(2):
        off = lp * 4 * bar_len
        for bi, (root, chd) in enumerate(bars):
            t0 = off + bi * bar_len
            for p in chd:
                add_midi_note(events, 2, p + 12, 58, t0, bar_len - 20)
            for s in [0, 6, 8, 14]:
                add_midi_note(events, 1, root, 92, t0 + s * s16, s16 * 2 - 15)
            for step_i, idx in enumerate(arp):
                add_midi_note(events, 0, chd[idx] + 12, 80, t0 + step_i * (s16 * 2), s16 * 2 - 20)
            for s in range(16):
                st = t0 + s * s16
                if s in (0, 8):
                    add_midi_note(events, 9, 36, 86, st, s16 * 2)
                if s in (4, 12):
                    add_midi_note(events, 9, 38, 72, st, s16 * 2)
                if s % 2 == 0:
                    add_midi_note(events, 9, 42, 52, st, s16 // 2)

    render_midi_loop(AUDIO_DIR / "ui_lobby.ogg", bpm, 4, events, sf2, tpq)
    print("  -> Lobby Music: ui_lobby.ogg")


if __name__ == "__main__":
    print("Generating godot-arcade-ui standard audio set...")
    generate_ui_sfx()
    generate_lobby_music()
