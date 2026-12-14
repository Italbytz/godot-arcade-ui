# Arcade Music Assets (`arcade-ui`)

Dieser Ordner enthält **16 direkt einsatzbereite, nahtlos geschnittene Arcade-Musik-Loops** im `.ogg`-Format (`previews/arcade_*.ogg`, mit `.gdignore`, damit Godot ungenutzte Tracks nicht automatisch mitimportiert).

Zum Verwenden in deinem Spiel kopiere einfach die gewünschten `.ogg`-Dateien in den Asset-Ordner deines Godot-Projekts.

---

## Enthaltene Tracks (`previews/`)

Alle 16 Tracks sind **4-Takt-Loops (`4/4`)**:

| Datei | Stil / Titel | Tempo | Loop-Dauer | Geeignet für |
|---|---|---|---|---|
| `arcade_chiptune_rush.ogg` | 8-Bit Chiptune Rush | 152 BPM | `6.32 s` | Action / Arcade / Hurry |
| `arcade_industrial_techno.ogg` | Dark Industrial Techno | 138 BPM | `6.96 s` | Action / Arena / Boss |
| `arcade_spy_funk.ogg` | Funky Spy-Action | 132 BPM | `7.27 s` | Stealth / Action / Party |
| `arcade_stadium_rock.ogg` | Stadium Rock Anthem | 136 BPM | `7.06 s` | Sports / Arena / Match |
| `arcade_electro_funk.ogg` | Electro-Funk Neon | 128 BPM | `7.50 s` | Sports / Cyber / Menü |
| `arcade_carnival_samba.ogg` | Carnival Samba Arcade | 130 BPM | `7.38 s` | Party / Summer / Fun |
| `arcade_toybox_marimba.ogg` | Bouncy Toy-Box Marimba | 126 BPM | `7.62 s` | Party / Minigames / Menü |
| `arcade_lounge_jazzfunk.ogg` | Lounge Jazz-Funk | 118 BPM | `8.14 s` | Lobby / Shop / Menü |
| `arcade_eurobeat.ogg` | High-Energy Eurobeat | 150 BPM | `6.40 s` | Racing / Speed / Arcade |
| `arcade_outrun_synthwave.ogg` | Outrun Synthwave | 134 BPM | `7.16 s` | Racing / Night / Retro |
| `arcade_dirt_rock.ogg` | Dirt-Track Hard Rock | 144 BPM | `6.67 s` | Offroad / Racing / Action |
| `arcade_turbo_dnb.ogg` | Turbo Breakbeat / DnB | 164 BPM | `5.85 s` | Racing / Turbo / Hurry |
| `arcade_dojo_taiko.ogg` | Dojo Taiko & Koto | 136 BPM | `7.06 s` | Martial Arts / Arena / Duel |
| `arcade_arena_brass.ogg` | Heavy Arena Brass | 124 BPM | `7.74 s` | Arena / Boss / Intro |
| `arcade_cyber_bumper.ogg` | Neon Cyber-Bumper | 145 BPM | `6.62 s` | Arena / Neon / Arcade |
| `arcade_dancehall_soundsystem.ogg` | Dancehall Soundsystem | 104 BPM | `9.23 s` | Urban / Dub / Groovy |

---

## Eigene Tracks erstellen & anpassen

Die Kompositions-Quellen (`*.track.json`, klassische MIDI-Arrangements und Offline-Mastering-Workflows) liegen im eigenständigen Tooling-Paket **[agentic-asset-pipeline](https://github.com/Italbytz/agentic-asset-pipeline)**:

```bash
pip install agentic-asset-pipeline
# oder direkt mit uv:
uvx --from agentic-asset-pipeline render-track my_track.track.json --ogg
```
