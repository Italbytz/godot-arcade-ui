# Classical MIDI Collection & Recommendations (`arcade-ui`)

Sammlung lizenzsauberer, für **Logic Pro** und **Godot Arcade-Loops** aufbereiteter Multi-Track-MIDI-Dateien (Format 1) auf Basis von **Mutopia Project** (LilyPond-Quellen).

Alle `.mid`-Dateien liegen in [`music/midi/`](midi/) (inkl. `.gdignore`, damit sie Godot-Projekte nicht ungefragt importieren).

---

## Workflow für Logic Pro → Godot `.ogg`

1. Gewünschte `.mid`-Datei aus [`music/midi/`](midi/) in **Logic Pro** öffnen.
2. Spuren bei Bedarf über die Sound Library (`Y`) mit Logic-Instrumenten belegen (z. B. *Studio Horns*, *Studio Strings*, *Studio Bass*, *Retro Synth / Alchemy*, *Drum Machine Designer*).
3. **Cycle (`C`) exakt auf die zweite Hälfte** setzen (siehe Spalte *Logic Cycle* in der Tabelle unten) – alle Dateien sind 2x gedoppelt, damit Hall- und Delay-Fahnen aus der ersten Hälfte nahtlos in den Loop hineinragen.
4. **Bounce (`Cmd + B`):** PCM Wave, `16-bit`, `44.1 kHz` (oder `48 kHz`), Interleaved, *Audio-Ende einbeziehen* **Aus**, *Tempoinformationen einbeziehen* **Aus**, *Normalisieren* **Übersteuerungsschutz** (oder *Aus* bei aktivem Limiter).
5. **`.wav` → `.ogg` konvertieren:**
   ```bash
   sox input.wav -C 5 output.ogg
   ```

---

## Empfehlungen nach Spiel & Einsatzbereich

| Einsatzbereich / Spiel | Empfohlene Tracks | Warum? |
|---|---|---|
| **Yard Bomber** (In-Game / Action) | `bach_bwv847_prelude_arcade.mid`, `bach_bwv784_invention13_arcade.mid` | Durchgehende 16tel-Patterns auf festem 4/4-Puls; wirken mit Synth/Bass/Drums sofort treibend. |
| **Yard Bomber / Rally** (Hurry / Endspurt / Boss) | `grieg_op46_mountain_king_hurry.mid`, `bach_bwv565_toccata_boss.mid` | Hohe Dringlichkeit und sofort wiedererkennbare Dramatik. |
| **Yard Football / Sumo** (Stadion / Match) | `bizet_carmen_torero_stadium.mid`, `beethoven_op67_sym5_stadium.mid` | Klassische Marsch-/Stadion-Rhythmik; ideal für *Studio Horns* und kräftige Drums. |
| **Yard Party** (Mini-Games / Spaß) | `mozart_kv525_nachtmusik_party.mid`, `tchaikovsky_danse_napolitaine_party.mid` | Lebendig, verspielt, klar strukturierte Melodielinien. |
| **Menü / Lobby** | `bach_bwv772_invention01_menu.mid`, `bach_bwvanh114_menuet_lobby.mid`, `satie_gymnopedie_1_menu.mid` | Unaufdringlich, luftig, ohne schwere Drums. |
| **Siegerehrung / Credits** | `beethoven_ode_to_joy_victory.mid`, `bach_bwv1068_air_chill.mid` | Festliche Hymne (`Ode`) bzw. ruhiger Ausklang (`Air`). |

---

## Track-Katalog (`music/midi/`)

| Datei | Werk & Komponist | Lizenz (Mutopia) | Tempo / Takt | Loop (Takte / Dauer) | Logic Cycle (2. Hälfte) | Spuren |
|---|---|---|---|---|---|---|
| `bach_bwv847_prelude_arcade.mid` | J. S. Bach – *Präludium II c-Moll* (BWV 847) | **Public Domain** | 136 BPM · 4/4 | 24 Takte (`42.35 s`) | `25 1 1 1` – `49 1 1 1` | Lead (RH), Arp (LH), Bass (Root), Drums |
| `bach_bwv565_toccata_boss.mid` | J. S. Bach – *Toccata & Fuge d-Moll* (BWV 565, Fugen-Einsatz) | **Public Domain** | 128 BPM · 4/4 | 16 Takte (`30.00 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Upper), Counter (Mid), Bass (Pedal), Drums |
| `bach_bwv772_invention01_menu.mid` | J. S. Bach – *Invention Nr. 1 C-Dur* (BWV 772) | **CC BY-SA 3.0** | 104 BPM · 4/4 | 16 Takte (`36.92 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Mallet), Counter (E-Piano), Bass (Soft) |
| `bach_bwv784_invention13_arcade.mid` | J. S. Bach – *Invention Nr. 13 a-Moll* (BWV 784) | **Public Domain** | 132 BPM · 4/4 | 16 Takte (`29.09 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Square), Counter (Saw), Bass (Synth), Drums |
| `bach_bwv1068_air_chill.mid` | J. S. Bach – *Air* (BWV 1068) | **Public Domain** | 76 BPM · 4/4 | 16 Takte (`50.53 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Strings), Continuo (Harp/Gtr) |
| `bach_bwvanh114_menuet_lobby.mid` | J. S. Bach – *Menuett G-Dur* (BWV Anh. 114) | **Public Domain** | 124 BPM · 3/4 | 16 Takte (`23.23 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Marimba), Harmony (E-Piano) |
| `beethoven_op67_sym5_stadium.mid` | L. van Beethoven – *5. Sinfonie, 1. Satz* (Op. 67) | **Public Domain** | 132 BPM · 2/4 | 24 Takte (`21.82 s`) | `25 1 1 1` – `49 1 1 1` | Brass/High, Strings/Mid, Bass/Low, Drums |
| `beethoven_ode_to_joy_victory.mid` | L. van Beethoven – *Ode an die Freude* (Op. 125) | **Public Domain** | 120 BPM · 4/4 | 16 Takte (`32.00 s`) | `17 1 1 1` – `33 1 1 1` | Brass (Melody), Strings (Harmony), Bass, Drums |
| `bizet_carmen_torero_stadium.mid` | G. Bizet – *Carmen: Prelude / Les Toréadors* | **CC BY-SA 2.5** | 124 BPM · 2/4 | 32 Takte (`30.97 s`) | `33 1 1 1` – `65 1 1 1` | Brass (Lead), Strings (Accomp), Bass, Drums |
| `grieg_op46_mountain_king_hurry.mid` | E. Grieg – *In der Halle des Bergkönigs* (Op. 46) | **Public Domain** | 144 BPM · 4/4 | 24 Takte (`40.00 s`) | `25 1 1 1` – `49 1 1 1` | Lead (Synth/Reeds), Pizzicato (LH), Bass, Drums |
| `mozart_kv525_nachtmusik_party.mid` | W. A. Mozart – *Eine kleine Nachtmusik, 1. Satz* (KV 525) | **Public Domain** | 140 BPM · 4/4 | 16 Takte (`27.43 s`) | `17 1 1 1` – `33 1 1 1` | Violin I, Violin II, Viola, Cello/Bass, Drums (Light) |
| `satie_gymnopedie_1_menu.mid` | E. Satie – *Gymnopédie Nr. 1* | **Public Domain** | 72 BPM · 3/4 | 16 Takte (`40.00 s`) | `17 1 1 1` – `33 1 1 1` | Piano (Melody), Warm Pad (Chords) |
| `tchaikovsky_danse_napolitaine_party.mid` | P. Tschaikowsky – *Danse Napolitaine* (Schwanensee) | **Public Domain** | 116 BPM · 2/4 | 24 Takte (`24.83 s`) | `25 1 1 1` – `49 1 1 1` | Trumpet (Lead), Strings (Pizz), Bass, Drums |
| `saint_saens_op40_danse_macabre_blackout.mid` | C. Saint-Saëns – *Danse Macabre* (Op. 40) | **Public Domain** | 138 BPM · 3/4 | 16 Takte (`20.87 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Bass |
| `mussorgsky_bald_mountain_blackout.mid` | M. Mussorgsky – *Eine Nacht auf dem kahlen Berge* | **Public Domain** | 136 BPM · 4/4 | 16 Takte (`28.24 s`) | `17 1 1 1` – `33 1 1 1` | Lead, Bass |
| `mussorgsky_bald_mountain_blackout_drums.mid` | M. Mussorgsky – *Eine Nacht auf dem kahlen Berge* (mit Drums) | **Public Domain** | 136 BPM · 4/4 | 16 Takte (`28.24 s`) | `17 1 1 1` – `33 1 1 1` | Lead (Brass), Bass (Synth), Drums |

> **Lizenz-Hinweis:** 11 der 13 Stücke stehen unter **Public Domain** (ohne Einschränkungen nutzbar). Bei `bach_bwv772_invention01_menu.mid` (**CC BY-SA 3.0**) und `bizet_carmen_torero_stadium.mid` (**CC BY-SA 2.5**) gelten Namensnennung und ShareAlike, falls sie unverändert oder abgeleitet veröffentlicht werden.
