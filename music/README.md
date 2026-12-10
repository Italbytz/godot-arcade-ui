# Arcade & Classical MIDI Collection (`arcade-ui`)

Dieser Ordner stellt eine kuratierte Sammlung aus **KI-komponierten Arcade-Loops** und **klassischen Public-Domain-/CC-Arrangements** im Multi-Track-MIDI-Format (`Format 1`) zur **freien Verwendung in eigenen Spielen** bereit.

- **`midi/`** — Alle 32 MIDI-Quelldateien (mit `.gdignore`, damit Godot-Projekte sie nicht automatisch importieren).
- **`previews/`** — Direkt anhörbare, nahtlos geschnittene `.ogg`-Vorschauen zu jeder MIDI-Datei (ebenfalls mit `.gdignore`).

Alle Dateien sind **`2×` gedoppelt**, sodass Hall- und Ausklingfahnen aus der ersten Hälfte nahtlos in den Loop der zweiten Hälfte übergehen.

---

## 1. Empfohlene Offline-Pipeline (plattformübergreifend: macOS, Linux, Windows)

Für ein reproduzierbares Ergebnis **ohne DAW (ohne Logic Pro)** nutzt [`render_offline.py`](render_offline.py) **`agentic_asset_pipeline.midi_master`** (4-Spur-Stem-Split + `FluidSynth` + NumPy-DSP mit Sidechain, Ping-Pong-Delay, Faltungshall & `tanh`-Mastering, sofern `agentic-asset-pipeline` daneben liegt; sonst direkter `FluidSynth`-Fallback):

1. **Voraussetzungen installieren:**
   - **macOS:** `brew install fluid-synth ffmpeg` und `uv` (`brew install uv`)
   - **Linux (Debian/Ubuntu):** `sudo apt install fluidsynth ffmpeg`
   - **Windows:** `winget install FluidSynth.FluidSynth Gyan.FFmpeg astral-sh.uv`
2. **SoundFont ablegen (nicht eingecheckt):**
   - `GeneralUser-GS.sf2` (~31 MB, kostenlose Nutzung für Musik-/Spieleproduktion laut GeneralUser-GS-Lizenz) nach `music/sf2/GeneralUser-GS.sf2` legen (wird über `.gitignore` ignoriert) oder über `ARCADE_SF2=/pfad/zur/datei.sf2` angeben.
3. **Alle oder einzelne MIDIs nach `previews/*.ogg` rendern:**
   ```bash
   cd artifacts/packages/godot/godot-arcade-ui
   uv run --with mido --with numpy python3 music/render_offline.py
   # Einzelne Datei:
   uv run --with mido --with numpy python3 music/render_offline.py bach_bwv565_toccata.mid
   ```

Das Skript rendert automatisch über `fluidsynth -ni -R 1 -C 1 -g 1.0`, schneidet exakt die **zweite Hälfte** als nahtlosen Loop aus, normalisiert auf `-1.1 dBFS` und encodiert per `ffmpeg` als `192 kbps` Ogg Vorbis.

---

## 2. Optionaler DAW-Workflow (z. B. Logic Pro)

Wer eigene Synthesizer/Orchester-Plugins verwenden möchte:
1. Gewünschte `.mid`-Datei aus [`midi/`](midi/) in der DAW öffnen und Spuren nach Belieben neu besetzen.
2. **Cycle (`C`) exakt auf die zweite Hälfte** setzen (siehe Spalte *Cycle (2. Hälfte)* in den Tabellen unten).
3. **Bounce:** PCM Wave, `16-bit`, `44.1 kHz`, *Audio-Ende einbeziehen* **Aus**, *Tempoinformationen einbeziehen* **Aus**, *Normalisieren* **Übersteuerungsschutz**.
4. Konvertierung nach `.ogg`: `ffmpeg -y -i bounce.wav -ac 2 -c:a vorbis -strict -2 -b:a 192k output.ogg` (oder `sox bounce.wav -C 5 output.ogg`).

---

## 3. KI-Kompositionen (`midi/arcade_*.mid`)

Alle 16 Tracks sind **4-Takt-Loops (`4/4`, `2×` gedoppelt = 8 Takte, Cycle `5 1 1 1` – `9 1 1 1`)** mit den Spuren `Lead`, `Bass`, `Chords / Pad`, `Drums` (Kanal 10):

| Datei | Stil / Titel | Tempo | Loop-Dauer | Instrumente (GM-Vorbelegung) | Geeignet für |
|---|---|---|---|---|---|
| `arcade_chiptune_rush.mid` | 8-Bit Chiptune Rush | 152 BPM | `6.32 s` | Square Lead (`80`), Synth Bass (`38`), Saw (`81`), 16tel-Drums | Action / Arcade / Hurry |
| `arcade_industrial_techno.mid` | Dark Industrial Techno | 138 BPM | `6.96 s` | Saw Lead (`81`), Synth Bass 2 (`39`), Synth Brass (`62`), 4-on-the-Floor | Action / Arena / Boss |
| `arcade_spy_funk.mid` | Funky Spy-Action | 132 BPM | `7.27 s` | Brass Section (`61`), Slap Bass (`36`), Rock Organ (`18`), 8tel-Drums | Stealth / Action / Party |
| `arcade_stadium_rock.mid` | Stadium Rock Anthem | 136 BPM | `7.06 s` | Distortion Guitar (`30`), Pick Bass (`34`), Rock Organ (`18`), Power Drums | Sports / Arena / Match |
| `arcade_electro_funk.mid` | Electro-Funk Neon | 128 BPM | `7.50 s` | Synth Brass (`62`), Slap Bass (`36`), Square Arp (`80`), 16tel-Drums | Sports / Cyber / Menü |
| `arcade_carnival_samba.mid` | Carnival Samba Arcade | 130 BPM | `7.38 s` | Steel Drums (`114`), Finger Bass (`33`), Brass (`61`), 16tel-Drums | Party / Summer / Fun |
| `arcade_toybox_marimba.mid` | Bouncy Toy-Box Marimba | 126 BPM | `7.62 s` | Marimba (`12`), Finger Bass (`33`), Glockenspiel (`9`), 8tel-Drums | Party / Minigames / Menü |
| `arcade_lounge_jazzfunk.mid` | Lounge Jazz-Funk | 118 BPM | `8.14 s` | Vibraphone (`11`), Finger Bass (`33`), Electric Piano (`4`), 8tel-Drums | Lobby / Shop / Menü |
| `arcade_eurobeat.mid` | High-Energy Eurobeat | 150 BPM | `6.40 s` | Saw Lead (`81`), Synth Bass (`38`), Synth Brass (`62`), 16tel-Drums | Racing / Speed / Arcade |
| `arcade_outrun_synthwave.mid` | Outrun Synthwave | 134 BPM | `7.16 s` | Square Lead (`80`), Synth Bass (`38`), Synth Brass (`62`), 16tel-Drums | Racing / Night / Retro |
| `arcade_dirt_rock.mid` | Dirt-Track Hard Rock | 144 BPM | `6.67 s` | Overdriven Guitar (`29`), Pick Bass (`34`), Rock Organ (`18`), 8tel-Drums | Offroad / Racing / Action |
| `arcade_turbo_dnb.mid` | Turbo Breakbeat / DnB | 164 BPM | `5.85 s` | Saw Lead (`81`), Synth Bass 2 (`39`), Warm Pad (`89`), 16tel-Breakbeat | Racing / Turbo / Hurry |
| `arcade_dojo_taiko.mid` | Dojo Taiko & Koto | 136 BPM | `7.06 s` | Koto (`107`), Finger Bass (`33`), Shakuhachi (`77`), Taiko/8tel-Drums | Martial Arts / Arena / Duel |
| `arcade_arena_brass.mid` | Heavy Arena Brass | 124 BPM | `7.74 s` | Brass Section (`61`), Finger Bass (`33`), Choir Pad (`52`), 8tel-Drums | Arena / Boss / Intro |
| `arcade_cyber_bumper.mid` | Neon Cyber-Bumper | 145 BPM | `6.62 s` | Saw Lead (`81`), Synth Bass (`38`), Synth Brass (`62`), 16tel-Drums | Arena / Neon / Arcade |
| `arcade_dancehall_soundsystem.mid` | Dancehall Soundsystem | 104 BPM | `9.23 s` | Synth Brass (`62`), Synth Bass (`38`), Drawbar Organ (`16`), Dem-Bow Drums | Urban / Dub / Groovy |

---

## 4. Klassische Arrangements (Mutopia / Public Domain)

| Datei | Werk & Komponist | Lizenz | Tempo / Takt | Loop (Takte / Dauer) | Cycle (2. Hälfte) | Spuren |
|---|---|---|---|---|---|---|
| `bach_bwv847_prelude.mid` | J. S. Bach – *Präludium II c-Moll* (BWV 847) | **Public Domain** | 136 BPM · 4/4 | 24 Takte (`42.35 s`) | `25 1 1 1` – `49 1 1 1` | Lead, Arp, Bass, Drums |
| `bach_bwv565_toccata.mid` | J. S. Bach – *Toccata & Fuge d-Moll* (BWV 565) | **Public Domain** | 128 BPM · 4/4 | 16 Takte (`30.00 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Counter, Bass, Drums |
| `bach_bwv772_invention01.mid` | J. S. Bach – *Invention Nr. 1 C-Dur* (BWV 772) | **CC BY-SA 3.0** | 104 BPM · 4/4 | 16 Takte (`36.92 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Counter, Bass |
| `bach_bwv784_invention13.mid` | J. S. Bach – *Invention Nr. 13 a-Moll* (BWV 784) | **Public Domain** | 132 BPM · 4/4 | 16 Takte (`29.09 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Counter, Bass, Drums |
| `bach_bwv1068_air.mid` | J. S. Bach – *Air* (BWV 1068) | **Public Domain** | 76 BPM · 4/4 | 16 Takte (`50.53 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Continuo |
| `bach_bwvanh114_menuet.mid` | J. S. Bach – *Menuett G-Dur* (BWV Anh. 114) | **Public Domain** | 124 BPM · 3/4 | 16 Takte (`23.23 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Harmony |
| `beethoven_op67_sym5.mid` | L. van Beethoven – *5. Sinfonie, 1. Satz* (Op. 67) | **Public Domain** | 132 BPM · 2/4 | 24 Takte (`21.82 s`) | `25 1 1 1` – `49 1 1 1` | Brass, Strings, Bass, Drums |
| `beethoven_ode_to_joy.mid` | L. van Beethoven – *Ode an die Freude* (Op. 125) | **Public Domain** | 120 BPM · 4/4 | 16 Takte (`32.00 s`) | `17 1 1 1` – `33 1 1 1` | Brass, Strings, Bass, Drums |
| `bizet_carmen_torero.mid` | G. Bizet – *Carmen: Les Toréadors* | **CC BY-SA 2.5** | 124 BPM · 2/4 | 32 Takte (`30.97 s`) | `33 1 1 1` – `65 1 1 1` | Brass, Strings, Bass, Drums |
| `grieg_op46_mountain_king.mid` | E. Grieg – *In der Halle des Bergkönigs* (Op. 46) | **Public Domain** | 144 BPM · 4/4 | 24 Takte (`40.00 s`) | `25 1 1 1` – `49 1 1 1` | Lead, Pizzicato, Bass, Drums |
| `mozart_kv525_nachtmusik.mid` | W. A. Mozart – *Eine kleine Nachtmusik, 1. Satz* (KV 525) | **Public Domain** | 140 BPM · 4/4 | 16 Takte (`27.43 s`) | `17 1 1 1` – `33 1 1 1` | Strings, Drums |
| `mussorgsky_bald_mountain.mid` | M. Mussorgsky – *Eine Nacht auf dem kahlen Berge* | **Public Domain** | 136 BPM · 4/4 | 16 Takte (`28.24 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Bass |
| `mussorgsky_bald_mountain_drums.mid` | M. Mussorgsky – *Eine Nacht auf dem kahlen Berge* (mit Drums) | **Public Domain** | 136 BPM · 4/4 | 16 Takte (`28.24 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Brass), Bass (Synth), Drums |
| `saint_saens_op40_danse_macabre.mid` | C. Saint-Saëns – *Danse Macabre* (Op. 40) | **Public Domain** | 138 BPM · 3/4 | 16 Takte (`20.87 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Bass |
| `satie_gymnopedie_1.mid` | E. Satie – *Gymnopédie Nr. 1* | **Public Domain** | 72 BPM · 3/4 | 16 Takte (`40.00 s`) | `17 1 1 1` – `33 1 1 1` | Piano, Warm Pad |
| `tchaikovsky_danse_napolitaine.mid` | P. Tschaikowsky – *Danse Napolitaine* | **Public Domain** | 116 BPM · 2/4 | 24 Takte (`24.83 s`) | `25 1 1 1` – `49 1 1 1` | Trumpet, Strings, Bass, Drums |

> **Lizenz-Hinweis:** Alle `arcade_*.mid`-Dateien sowie 14 der 16 klassischen Arrangements stehen unter **Public Domain / CC0** und dürfen frei in eigenen Spielen eingesetzt werden. Bei `bach_bwv772_invention01.mid` (**CC BY-SA 3.0**) und `bizet_carmen_torero.mid` (**CC BY-SA 2.5**) gelten Namensnennung und ShareAlike bei unveränderter oder abgeleiteter Veröffentlichung.
