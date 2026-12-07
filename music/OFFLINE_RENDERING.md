# Offline-Rendering ohne Logic Pro (`FluidSynth` + `Surge XT`)

Dieser Leitfaden beschreibt den besten lokal verfügbaren Weg, alle MIDI-Dateien aus [`midi/`](midi/) **ohne Logic Pro** in nahtlose `.ogg`-Loops für Godot zu rendern.

---

## Warum nicht „alles durch ein einzelnes Surge XT“?

Ein einzelnes VST3-Plugin (`Surge XT`) besitzt immer nur **einen aktiven Klang (Patch)** gleichzeitig und kennt kein General-MIDI-Drumkit auf Kanal 10 (`channel 9`). Schickt man alle MIDI-Spuren zusammen in eine Instanz, werden auch Kick, Snare und Hi-Hat als Sägezahn-Noten gespielt.

Die beste Offline-Qualität ohne DAW entsteht daher durch ein **Hybrid-Verfahren pro Spur**:

1. **Drums (`channel == 9`) & akustische GM-Instrumente** (Piano, Orgel, Brass, Streicher, Gitarre, E-Bass — GM-Programm `< 80`, außer Synth-Bass `38/39`) → **FluidSynth** mit SoundFont (`/Users/nunkesser/.gervill/soundbank-emg.sf2`).
2. **Synthesizer-Spuren** (Lead, Arp/Counter, Pad, Synth-Bass — GM-Programm `>= 80` oder `38/39`) → **eigene `Surge XT.vst3`-Instanz pro Spur** via `pedalboard`, jeweils mit angepasstem Klangprofil (`lead`, `counter`, `synth_bass`, `pad`), leichtem Stereo-Panorama und sauberem Gain-Staging.
3. **Nahtloser Loop-Schnitt:** Alle `.mid`-Dateien in [`midi/`](midi/) sind `2×` gedoppelt. Beim Rendern wird immer die **volle `2×`-Dauer** berechnet und anschließend exakt die **zweite Hälfte** ausgeschnitten, sodass Hall- und Ausklingfahnen nahtlos über die Loop-Grenze laufen.
4. **Ogg-Encoding:** Normalisierung auf `-1.5 dBFS` und Konvertierung per `sox -C 5` nach [`previews/`](previews/).

---

## Voraussetzungen (bereits auf macOS eingerichtet)

- `uv` (`/opt/homebrew/bin/uv`) für Python-Abhängigkeiten (`pedalboard`, `mido`, `numpy`)
- `fluidsynth` (`/opt/homebrew/bin/fluidsynth`) + SoundFont (`~/.gervill/soundbank-emg.sf2`)
- `Surge XT` (`/Library/Audio/Plug-Ins/VST3/Surge XT.vst3`)
- `sox` (`/opt/homebrew/bin/sox`)

---

## Ausführung

Alle `.mid`-Dateien in `midi/` nach `previews/*.ogg` rendern:

```bash
cd artifacts/packages/godot/godot-arcade-ui
uv run --with pedalboard --with mido --with numpy python3 music/render_offline.py
```

Einzelne Datei gezielt rendern:

```bash
uv run --with pedalboard --with mido --with numpy python3 music/render_offline.py bach_bwv565_toccata_boss.mid
```
