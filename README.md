# godot-arcade-ui

Einheitliches, **code-first UI- & Menü-Addon** für Godot 4 (Couch-Multiplayer & Singleplayer) mit vollständiger Gamepad-, Tastatur-, Maus- und Touch-Unterstützung.

## Enthaltene Komponenten (`addons/arcade_ui/`)

- `ArcadeMenuShell`: Hauptmenü mit konfigurierbaren Unterseiten (`PLAYERS`, `ARENA`, `MATCH`, `SETTINGS`, `EXTRA`), Audio-/Vollbild-Optionen und Fokus-Ring-Navigation.
- `ArcadePlayerCard`: 1–4 Spieler-Slots mit Name, Team-Toggle und Steuerungszyklus.
- `ArcadeNameModal`: Couch-taugliche Bildschirmtastatur für Namenseingaben per Gamepad/Touch/Tastatur.
- `ArcadePauseOverlay`: Einheitliches Pause-Menü (`ESC` / `Start`) inkl. Lautstärke-Regler und Lobby-Rückkehr.
- `ArcadeMatchOverOverlay`: Sieger-/Game-Over-Overlay mit Rematch- und Lobby-Option.
- `ArcadeLeaderboard`: Lokale JSON-Bestenliste (`user://arcade_leaderboard_<game_id>.json`).
- `ArcadeRankings`: getrennte Einzel-Highscores und kumulierte Rangliste mit frei definierbaren Statistiken; bestehende Bestenlisten bleiben unverändert.
- `ArcadeTouchOverlay`: Virtueller Stick & Action-Buttons (auf Touch-Geräten aktiv).
- `ArcadeNav`, `ArcadeTheme`, `ArcadeDefaults`: Gamepad-Fokus-Verdrahtung, einheitliches Dark-Arcade-Theme und Controller-Auto-Erkennung.

### Theme und Branding anpassen

Ein Preset kann auf alle Arcade-UI-Komponenten einer Szene angewendet werden:

```gdscript
ArcadeTheme.apply_to(self, ArcadeTheme.Preset.CYBER_CYAN)
```

Komponenten mit `set_arcade_accent()` aktualisieren dabei ihre Akzentflächen mit. Eigene Logos können mit `shell.set_branding_texture(texture)` gesetzt werden; `shell.set_branding_enabled(false)` blendet das Branding aus. Ohne explizite Anpassung bleiben Retro Gold und das bisherige HSHL-Branding erhalten.

---

## Einbindung in eigene Godot-4-Projekte (z. B. Semesterprojekte)

### Option 1: Per `git subtree` (empfohlen für Git-Projekte & GitHub Actions)

```bash
git subtree add --prefix=addons/arcade_ui \
  https://github.com/Italbytz/godot-arcade-ui.git main --squash
```

Spätere Updates ziehen:

```bash
git subtree pull --prefix=addons/arcade_ui \
  https://github.com/Italbytz/godot-arcade-ui.git main --squash
```

> **Vorteil für CI/CD:** Die Dateien liegen direkt im Projekt-Repo — `actions/checkout@v4` funktioniert ohne `submodules: recursive`.

### Option 2: Per Release-ZIP

1. `godot-arcade-ui.zip` aus den GitHub Releases herunterladen.
2. Nach `<dein-projekt>/addons/arcade_ui/` entpacken.

---

## 5-Minuten-Schnellstart (Singleplayer-Profil)

```gdscript
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeLeaderboard = preload("res://addons/arcade_ui/arcade_leaderboard.gd")

func _ready() -> void:
	var shell := ArcadeMenuShell.new("MEIN SPIEL", "Untertitel")
	shell.set_singleplayer_mode(true, "🌍 LEVEL", "⚙️ OPTIONEN", "📊 HIGHSCORES")
	add_child(shell)
	shell.start_requested.connect(_start_game)
```

Für **Couch-Multiplayer (1–4 Spieler)** einfach `set_singleplayer_mode(false)` (Standard) verwenden und bis zu 4 `ArcadePlayerCard`s in `shell.players_box` einhängen.

### Einzel- und ewige Ranglisten

`ArcadeRankings` speichert neue Ergebnisse separat unter `user://arcade_rankings_<game_id>.json`. Frühere Ergebnisse werden nicht importiert. Namen werden nach Entfernen äußerer Leerzeichen ohne Beachtung der Groß-/Kleinschreibung zusammengefasst. Das Spiel liefert die Statistiken und wählt die Sortierspalte:

```gdscript
var rankings := ArcadeRankings.new("mein_spiel")
rankings.record_result("Alex", {"score": 100, "kills": 4})
rankings.populate_view(list_container, "score", {"score": "PUNKTE", "kills": "KILLS"}, false) # Einzel-Highscores
rankings.populate_view(list_container, "score", {"score": "PUNKTE", "kills": "KILLS"}, true) # Ewige Rangliste
```

In der ewigen Rangliste wird `matches` automatisch gezählt und darf nicht als Statistik übergeben werden. Optional legt `tie_breaker` bei Gleichstand eine zweite absteigend sortierte Statistik fest; `limit = -1` zeigt alle Einträge. `record_result` und `reset_all` liefern bei Speicherfehlern einen Godot-Fehlercode.

---

## Sandbox & Automatisierte Tests

Im Ordner `test_project/` liegt eine vollständige Demo-Szene (`demo_main.tscn`) mit Live-Umschalter zwischen **Couch-Multiplayer** und **Singleplayer** sowie eine Headless-Testsuite:

```bash
cd test_project
godot --headless --import --quit
godot --headless -s test_arcade_ui.gd
```

## Monorepo-Sync (`work`)

Im übergeordneten Ordner existiert das zentrale Sync-Skript `../sync_addons.py`:

```bash
python3 artifacts/packages/godot/sync_addons.py --check
python3 artifacts/packages/godot/sync_addons.py
```
