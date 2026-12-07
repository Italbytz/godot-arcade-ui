#!/usr/bin/env python3
"""Offline multi-track MIDI -> OGG renderer using FluidSynth + Surge XT (VST3) + SoX."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import mido
import numpy as np
import pedalboard

MUSIC_DIR = Path(__file__).resolve().parent
MIDI_DIR = MUSIC_DIR / "midi"
PREVIEW_DIR = MUSIC_DIR / "previews"
SOUNDFONT = Path.home() / ".gervill" / "soundbank-emg.sf2"
SURGE_VST3 = "/Library/Audio/Plug-Ins/VST3/Surge XT.vst3"
SAMPLE_RATE = 44100


def _track_info(track: mido.MidiTrack) -> tuple[int | None, int | None, int]:
    channel = None
    program = None
    note_count = 0
    for msg in track:
        if hasattr(msg, "channel") and channel is None:
            channel = msg.channel
        if msg.type == "program_change" and program is None:
            program = msg.program
        if msg.type == "note_on" and msg.velocity > 0:
            note_count += 1
    return channel, program, note_count


def _surge_role(track_name: str, program: int | None) -> str:
    low = track_name.lower()
    if "bass" in low or program in (38, 39):
        return "synth_bass"
    if "pad" in low or "chord" in low or (program is not None and 88 <= program <= 95):
        return "pad"
    if "counter" in low or "arp" in low or "pluck" in low:
        return "counter"
    return "lead"


def _configure_surge(synth: pedalboard.VST3Plugin, role: str) -> tuple[float, float]:
    """Configure Surge XT parameters per track role; return (gain, pan -1..1)."""
    params = synth.parameters

    def set_if(key: str, val: float) -> None:
        if key in params:
            try:
                params[key].raw_value = val
            except Exception:
                pass

    if role == "synth_bass":
        set_if("a_osc_1_type", 0.0)
        set_if("a_osc_1_sub_mix", 0.65)
        set_if("a_osc_1_unison_voices", 0.25)
        set_if("a_osc_1_unison_detune", 0.15)
        set_if("a_filter_1_cutoff", 0.34)
        set_if("a_filter_1_resonance", 0.22)
        set_if("a_amp_eg_decay", 0.35)
        set_if("a_amp_eg_sustain", 0.55)
        set_if("a_amp_eg_release", 0.18)
        return (0.72, 0.0)
    if role == "pad":
        set_if("a_osc_1_unison_voices", 0.5)
        set_if("a_osc_1_unison_detune", 0.35)
        set_if("a_filter_1_cutoff", 0.45)
        set_if("a_amp_eg_attack", 0.28)
        set_if("a_amp_eg_release", 0.42)
        return (0.45, 0.0)
    if role == "counter":
        set_if("a_osc_1_shape", 0.65)
        set_if("a_osc_1_unison_voices", 0.25)
        set_if("a_filter_1_cutoff", 0.58)
        set_if("a_filter_1_resonance", 0.18)
        set_if("a_amp_eg_decay", 0.32)
        set_if("a_amp_eg_sustain", 0.30)
        set_if("a_amp_eg_release", 0.15)
        return (0.55, 0.20)
    # lead
    set_if("a_osc_1_unison_voices", 0.35)
    set_if("a_osc_1_unison_detune", 0.24)
    set_if("a_osc_1_sub_mix", 0.25)
    set_if("a_filter_1_cutoff", 0.68)
    set_if("a_filter_1_resonance", 0.20)
    set_if("a_amp_eg_release", 0.22)
    return (0.65, -0.15)


def _pan_stereo(audio: np.ndarray, pan: float) -> np.ndarray:
    if audio.shape[0] == 1:
        audio = np.vstack([audio, audio])
    left_g = float(np.cos((pan + 1.0) * np.pi / 4.0)) * np.sqrt(2.0)
    right_g = float(np.sin((pan + 1.0) * np.pi / 4.0)) * np.sqrt(2.0)
    out = audio.copy()
    out[0] *= left_g
    out[1] *= right_g
    return out


def _render_fluidsynth_tracks(mid: mido.MidiFile, track_indices: list[int], total_samples: int) -> np.ndarray:
    if not track_indices or not SOUNDFONT.exists():
        return np.zeros((2, total_samples), dtype=np.float32)

    sub = mido.MidiFile(type=1, ticks_per_beat=mid.ticks_per_beat)
    sub.tracks.append(mid.tracks[0])
    for idx in track_indices:
        sub.tracks.append(mid.tracks[idx])

    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        sub_mid = td_path / "sub.mid"
        sub_wav = td_path / "sub.wav"
        sub.save(sub_mid)
        subprocess.run(
            ["fluidsynth", "-ni", "-g", "0.85", "-F", str(sub_wav), "-r", str(SAMPLE_RATE), str(SOUNDFONT), str(sub_mid)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        with wave.open(str(sub_wav), "rb") as wf:
            frames = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
            ch = wf.getnchannels()
            arr = frames.reshape(-1, ch).T
            if arr.shape[0] == 1:
                arr = np.vstack([arr, arr])
    out = np.zeros((2, total_samples), dtype=np.float32)
    n = min(total_samples, arr.shape[1])
    out[:, :n] = arr[:, :n]
    return out


def _render_surge_track(mid: mido.MidiFile, track_idx: int, duration_sec: float, total_samples: int, role: str) -> np.ndarray:
    sub = mido.MidiFile(type=1, ticks_per_beat=mid.ticks_per_beat)
    sub.tracks.append(mid.tracks[0])
    sub.tracks.append(mid.tracks[track_idx])

    events: list[tuple[float, bytes]] = []
    t_sec = 0.0
    for msg in sub:
        t_sec += msg.time
        if not msg.is_meta and msg.type in ("note_on", "note_off", "control_change", "pitchwheel"):
            events.append((t_sec, bytes(msg.bytes())))

    synth = pedalboard.load_plugin(SURGE_VST3)
    gain, pan = _configure_surge(synth, role)
    audio = synth([(b, ts) for ts, b in events], duration=duration_sec, sample_rate=SAMPLE_RATE)
    audio = _pan_stereo(audio.astype(np.float32) * gain, pan)

    out = np.zeros((2, total_samples), dtype=np.float32)
    n = min(total_samples, audio.shape[1])
    out[:, :n] = audio[:, :n]
    return out


def render_midi(midi_path: Path, out_ogg: Path) -> None:
    mid = mido.MidiFile(midi_path)
    total_sec = max(mid.length, 1.0)
    render_sec = total_sec + 0.5
    total_samples = int(render_sec * SAMPLE_RATE)

    fs_tracks: list[int] = []
    surge_tracks: list[tuple[int, str]] = []

    for i in range(1, len(mid.tracks)):
        tr = mid.tracks[i]
        ch, prog, n_notes = _track_info(tr)
        if n_notes == 0:
            continue
        if ch == 9:
            fs_tracks.append(i)
        elif prog is not None and prog < 80 and prog not in (38, 39):
            fs_tracks.append(i)
        else:
            surge_tracks.append((i, _surge_role(tr.name, prog)))

    mix = _render_fluidsynth_tracks(mid, fs_tracks, total_samples)
    for idx, role in surge_tracks:
        mix += _render_surge_track(mid, idx, render_sec, total_samples, role)

    # Extract 2nd half (seamless loop)
    half_start = int((total_sec * 0.5) * SAMPLE_RATE)
    loop_end = int(total_sec * SAMPLE_RATE)
    if half_start > SAMPLE_RATE and mix.shape[1] >= loop_end:
        loop_audio = mix[:, half_start:loop_end]
    else:
        loop_audio = mix[:, : int(total_sec * SAMPLE_RATE)]

    peak = float(np.max(np.abs(loop_audio))) if loop_audio.size else 1.0
    if peak > 0.0:
        loop_audio = loop_audio * (0.84 / peak)

    with tempfile.TemporaryDirectory() as td:
        tmp_wav = Path(td) / "mix.wav"
        pcm = np.clip(loop_audio.T * 32767.0, -32768, 32767).astype(np.int16)
        with wave.open(str(tmp_wav), "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(2)
            wf.setframerate(SAMPLE_RATE)
            wf.writeframes(pcm.tobytes())
        subprocess.run(["sox", str(tmp_wav), "-C", "5", str(out_ogg)], check=True)


def main() -> None:
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    (PREVIEW_DIR / ".gdignore").touch()

    filter_names = set(sys.argv[1:])
    midis = sorted(MIDI_DIR.glob("*.mid"))
    if filter_names:
        midis = [m for m in midis if m.name in filter_names or m.stem in filter_names]

    for m in midis:
        out_ogg = PREVIEW_DIR / f"{m.stem}.ogg"
        print(f"Rendering {m.name} -> {out_ogg.name} ...", flush=True)
        render_midi(m, out_ogg)
        print(f"  OK ({out_ogg.stat().st_size} bytes)", flush=True)


if __name__ == "__main__":
    main()
