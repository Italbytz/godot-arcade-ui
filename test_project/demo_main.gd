extends Control

## Interaktive Sandbox für godot-arcade-ui:
## Erlaubt das direkte Umschalten zwischen Couch-Multiplayer-Lobby und Singleplayer-Profil.

const ArcadeNav = preload("res://addons/arcade_ui/arcade_nav.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeLeaderboard = preload("res://addons/arcade_ui/arcade_leaderboard.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")
const ArcadeTheme = preload("res://addons/arcade_ui/arcade_theme.gd")
const ArcadeHudBar = preload("res://addons/arcade_ui/arcade_hud_bar.gd")
const ArcadeCountdownOverlay = preload("res://addons/arcade_ui/arcade_countdown_overlay.gd")
const ArcadeAnnouncement = preload("res://addons/arcade_ui/arcade_announcement.gd")
const ArcadeScorePopup = preload("res://addons/arcade_ui/arcade_score_popup.gd")
const ArcadeArenaPicker = preload("res://addons/arcade_ui/arcade_arena_picker.gd")
const ArcadeTournament = preload("res://addons/arcade_ui/arcade_tournament.gd")
const ArcadeSeriesOverlay = preload("res://addons/arcade_ui/arcade_series_overlay.gd")

var singleplayer_profile: bool = false
var selected_arena: int = 0
var selected_preset: int = 0
var player_names: Array[String] = ["ALEX", "SAM", "BOT 3", "BOT 4"]
var player_ctrls: Array[String] = ["HUMAN (WASD)", "GAMEPAD 1", "AI BOT", "OFF"]
var demo_scores: Array[int] = [0, 0, 0, 0]
var demo_elapsed: float = 0.0

var shell: ArcadeMenuShell
var cards: Array[ArcadePlayerCard] = []
var arena_picker: ArcadeArenaPicker
var profile_btn: Button
var theme_btn: Button
var test_over_btn: Button
var series_mode_btn: Button
var series_mode_idx: int = 0
var tournament: ArcadeTournament
var series_overlay: ArcadeSeriesOverlay
var lb_btn: Button
var lb_container: VBoxContainer
var lb_panel: VBoxContainer
var music_panel: VBoxContainer
var music_list_container: VBoxContainer
var music_status_lbl: Label
var music_player: AudioStreamPlayer
var music_filter: String = "all"
var music_tracks: Array[Dictionary] = []
var pause_overlay: ArcadePauseOverlay
var match_over_overlay: ArcadeMatchOverOverlay
var name_modal: ArcadeNameModal
var touch_overlay: ArcadeTouchOverlay
var hud_bar: ArcadeHudBar
var countdown_overlay: ArcadeCountdownOverlay
var announcement: ArcadeAnnouncement
var lb: ArcadeLeaderboard
var in_game_banner: Label

func _ready() -> void:
	lb = ArcadeLeaderboard.new("arcade_ui_demo")
	if (lb.data.get("profiles", {}) as Dictionary).is_empty():
		lb.record_match(["ALEX", "SAM", "KAI", "NOVA"], ["ALEX"], false, {"ALEX": 240, "SAM": 190, "KAI": 150, "NOVA": 110})
		lb.record_match(["ALEX", "SAM", "KAI", "NOVA"], ["SAM"], false, {"ALEX": 180, "SAM": 260, "KAI": 140, "NOVA": 90})

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.09, 0.16)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	in_game_banner = Label.new()
	in_game_banner.text = "SIMULIERTES SPIEL LÄUFT\n[Enter / A] +25 Punkte (100 = Sieg)  |  [ESC / Start] Pause"
	in_game_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	in_game_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	in_game_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	in_game_banner.add_theme_font_size_override("font_size", 26)
	in_game_banner.visible = false
	add_child(in_game_banner)

	hud_bar = ArcadeHudBar.new()
	hud_bar.visible = false
	add_child(hud_bar)

	countdown_overlay = ArcadeCountdownOverlay.new()
	add_child(countdown_overlay)

	announcement = ArcadeAnnouncement.new()
	add_child(announcement)

	shell = ArcadeMenuShell.new("ARCADE UI SANDBOX")
	shell.set_branding_enabled(true)
	shell.enable_extra_page("BESTENLISTE / MUSIK")
	add_child(shell)
	shell.start_requested.connect(_enter_demo_game)

	# PLAYERS
	var p_row := GridContainer.new()
	p_row.columns = 4
	p_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_theme_constant_override("h_separation", 12)
	p_row.add_theme_constant_override("v_separation", 12)
	shell.players_box.add_child(p_row)
	resized.connect(func():
		var vw := size.x if size.x > 0.0 else get_viewport_rect().size.x
		p_row.columns = 2 if vw < 860.0 else 4
	)
	var cols := [Color(0.9, 0.25, 0.25), Color(0.25, 0.55, 0.95), Color(0.95, 0.8, 0.2), Color(0.3, 0.85, 0.4)]
	for i in range(4):
		var c := ArcadePlayerCard.new(i, cols[i], false)
		c.set_player_name(player_names[i])
		c.ctrl_btn.text = player_ctrls[i]
		var idx := i
		c.control_cycled.connect(func(_s):
			var opts := ["HUMAN (WASD)", "GAMEPAD 1", "AI BOT", "OFF"]
			var cur := opts.find(player_ctrls[idx])
			player_ctrls[idx] = opts[(cur + 1) % opts.size()]
			cards[idx].ctrl_btn.text = player_ctrls[idx]
			_update_summary()
		)
		c.name_clicked.connect(func(_s): name_modal.open(idx, player_names[idx]))
		p_row.add_child(c)
		cards.append(c)
	shell.wire_players_cards(cards)

	# ARENA
	arena_picker = ArcadeArenaPicker.new()
	var demo_arenas: Array[Dictionary] = [
		{"id": "alpha", "title": "Arena Alpha", "tags": ["Standard"], "subtitle": "Klassische 4-Spieler-Arena", "enabled": true},
		{"id": "frost", "title": "Frost Peak", "tags": ["Eis"], "subtitle": "Rutschige Eisflächen", "enabled": true},
		{"id": "cyber", "title": "Cyber Grid", "tags": ["Neon"], "subtitle": "Schnelle Neon-Plattform", "enabled": true},
		{"id": "glacier", "title": "Glacier Run", "tags": ["Eis", "Retro"], "subtitle": "Kompaktes Eis-Labyrinth", "enabled": false},
		{"id": "reactor", "title": "Reactor Core", "tags": ["Neon", "Standard"], "subtitle": "Enge Korridore", "enabled": true},
		{"id": "temple", "title": "Retro Temple", "tags": ["Retro"], "subtitle": "Klassisches Pixel-Layout", "enabled": false},
	]
	arena_picker.set_arenas(demo_arenas)
	arena_picker.pool_changed.connect(func(_ids): _update_summary())
	shell.arena_box.add_child(arena_picker)
	shell.wire_arena_picker(arena_picker, ArcadeMenuShell.Page.ARENA)

	# MATCH / PROFILE TOGGLE
	profile_btn = Button.new()
	profile_btn.custom_minimum_size = Vector2(440, 48)
	profile_btn.pressed.connect(toggle_profile)
	shell.match_box.add_child(profile_btn)

	test_over_btn = Button.new()
	test_over_btn.text = "MATCH-OVER OVERLAY TESTEN"
	test_over_btn.custom_minimum_size = Vector2(440, 44)
	test_over_btn.pressed.connect(_trigger_demo_match_over)
	shell.match_box.add_child(test_over_btn)

	theme_btn = Button.new()
	theme_btn.text = "THEME: RETRO GOLD"
	theme_btn.custom_minimum_size = Vector2(440, 44)
	theme_btn.pressed.connect(func():
		selected_preset = (selected_preset + 1) % 5
		var preset := selected_preset as ArcadeTheme.Preset
		ArcadeTheme.apply_to(self, preset)
		theme_btn.text = "THEME: %s" % ArcadeTheme.preset_name(preset)
	)
	shell.match_box.add_child(theme_btn)
	series_mode_btn = Button.new()
	series_mode_btn.text = "MODUS: EINZELMATCH"
	series_mode_btn.custom_minimum_size = Vector2(440, 44)
	series_mode_btn.pressed.connect(func():
		series_mode_idx = (series_mode_idx + 1) % 3
		var labels := ["MODUS: EINZELMATCH", "MODUS: FIRST TO 2", "MODUS: 3-RUNDEN-CUP"]
		series_mode_btn.text = labels[series_mode_idx]
	)
	shell.match_box.add_child(series_mode_btn)

	shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [profile_btn, test_over_btn, theme_btn, series_mode_btn])

	# EXTRA (Leaderboard & Music Preview)
	var extra_mode_row := HBoxContainer.new()
	extra_mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	extra_mode_row.add_theme_constant_override("separation", 12)
	shell.extra_box.add_child(extra_mode_row)
	var mode_lb_btn := Button.new()
	mode_lb_btn.text = "BESTENLISTE"
	mode_lb_btn.custom_minimum_size = Vector2(200, 38)
	extra_mode_row.add_child(mode_lb_btn)
	var mode_music_btn := Button.new()
	mode_music_btn.text = "MUSIK-VORSCHAU"
	mode_music_btn.custom_minimum_size = Vector2(220, 38)
	extra_mode_row.add_child(mode_music_btn)

	lb_panel = VBoxContainer.new()
	lb_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_panel.add_theme_constant_override("separation", 8)
	shell.extra_box.add_child(lb_panel)

	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 12)
	lb_panel.add_child(lb_row)
	lb_btn = Button.new()
	lb_btn.text = "REFRESH"
	lb_btn.custom_minimum_size = Vector2(180, 40)
	lb_btn.pressed.connect(_refresh_lb)
	lb_row.add_child(lb_btn)
	var lb_reset := Button.new()
	lb_reset.text = "RESET"
	lb_reset.custom_minimum_size = Vector2(150, 40)
	lb_reset.pressed.connect(func():
		lb.reset_all()
		_refresh_lb()
	)
	lb_row.add_child(lb_reset)
	var lb_scroll := ScrollContainer.new()
	lb_scroll.custom_minimum_size = Vector2(700, 220)
	lb_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_panel.add_child(lb_scroll)
	lb_container = VBoxContainer.new()
	lb_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_container.add_theme_constant_override("separation", 6)
	lb_scroll.add_child(lb_container)

	music_panel = VBoxContainer.new()
	music_panel.visible = false
	music_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	music_panel.add_theme_constant_override("separation", 8)
	shell.extra_box.add_child(music_panel)

	_setup_music_preview()

	mode_lb_btn.pressed.connect(func():
		lb_panel.visible = true
		music_panel.visible = false
	)
	mode_music_btn.pressed.connect(func():
		lb_panel.visible = false
		music_panel.visible = true
	)

	ArcadeNav.wire_row_focus([mode_lb_btn, mode_music_btn], true)
	ArcadeNav.wire_row_focus([lb_btn, lb_reset], true)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [mode_lb_btn])

	# OVERLAYS
	pause_overlay = ArcadePauseOverlay.new()
	add_child(pause_overlay)
	pause_overlay.resumed.connect(func(): get_tree().paused = false)
	pause_overlay.restarted.connect(func():
		get_tree().paused = false
		_enter_demo_game()
	)
	pause_overlay.returned_to_lobby.connect(func():
		get_tree().paused = false
		_enter_lobby()
	)

	match_over_overlay = ArcadeMatchOverOverlay.new()
	add_child(match_over_overlay)
	match_over_overlay.rematch_pressed.connect(_enter_demo_game)
	match_over_overlay.lobby_pressed.connect(_enter_lobby)

	tournament = ArcadeTournament.new()
	series_overlay = ArcadeSeriesOverlay.new()
	add_child(series_overlay)
	series_overlay.next_round_pressed.connect(_start_next_demo_round)
	series_overlay.lobby_pressed.connect(_enter_lobby)

	name_modal = ArcadeNameModal.new()
	add_child(name_modal)
	name_modal.name_confirmed.connect(func(s_idx: int, new_name: String):
		player_names[s_idx] = new_name
		cards[s_idx].set_player_name(new_name)
		_update_summary()
	)

	touch_overlay = ArcadeTouchOverlay.new()
	add_child(touch_overlay)
	touch_overlay.set_gameplay_active(false)

	_apply_profile()
	_update_arena()
	_refresh_lb()
	_update_summary()

func toggle_profile() -> void:
	singleplayer_profile = not singleplayer_profile
	_apply_profile()
	_update_summary()

func _apply_profile() -> void:
	if singleplayer_profile:
		shell.set_singleplayer_mode(true, "LEVEL", "OPTIONEN", "HIGHSCORES")
		profile_btn.text = "PROFIL: SINGLEPLAYER (WECHSELN)"
	else:
		shell.set_singleplayer_mode(false)
		shell.enable_extra_page("BESTENLISTE / MUSIK")
		profile_btn.text = "PROFIL: COUCH MULTIPLAYER (WECHSELN)"

func _update_arena() -> void:
	pass

func _update_summary() -> void:
	var p := "Singleplayer" if singleplayer_profile else "Multiplayer (4 Slots)"
	var pool_n := arena_picker.get_enabled_ids().size() if arena_picker else 0
	shell.set_summary("Profil: %s | Pilot: %s | Arenen: %d" % [p, player_names[0], pool_n])

func _refresh_lb() -> void:
	if lb_container and lb:
		lb.populate_view(lb_container, "Score", 8)

func _enter_lobby() -> void:
	shell.visible = true
	in_game_banner.visible = false
	hud_bar.visible = false
	match_over_overlay.visible = false
	touch_overlay.set_gameplay_active(false)
	if shell.audio and shell.auto_lobby_music:
		shell.audio.start_lobby_music()
	shell.show_page(ArcadeMenuShell.Page.MAIN)

func _enter_demo_game() -> void:
	_stop_music_preview()
	var t_mode := ArcadeTournament.Mode.SINGLE
	var t_target := 1
	if series_mode_idx == 1:
		t_mode = ArcadeTournament.Mode.FIRST_TO
		t_target = 2
	elif series_mode_idx == 2:
		t_mode = ArcadeTournament.Mode.FIXED_ROUNDS
		t_target = 3
	tournament.start(player_names.slice(0, 3), arena_picker.get_enabled_ids(), t_mode, t_target, true)
	_start_next_demo_round(false)

func _start_next_demo_round(advance: bool = true) -> void:
	if advance:
		tournament.advance_round()
	shell.visible = false
	match_over_overlay.visible = false
	series_overlay.visible = false
	in_game_banner.visible = true
	demo_scores = [0, 0, 0, 0]
	demo_elapsed = 0.0
	var cols: Array[Color] = [Color(0.9, 0.25, 0.25), Color(0.25, 0.55, 0.95), Color(0.95, 0.8, 0.2), Color(0.3, 0.85, 0.4)]
	if singleplayer_profile:
		hud_bar.setup_singleplayer(player_names[0], cols[0])
	else:
		hud_bar.setup_slots(player_names, cols, 4)
	hud_bar.set_meter(0, 1.0, true)
	hud_bar.set_timer(0.0)
	hud_bar.visible = true
	touch_overlay.set_gameplay_active(true)
	countdown_overlay.start(["3", "2", "1", "GO!"], 0.55, shell.audio)
	announcement.show_banner("LOS GEHT'S!", "Drücke A / Enter für Punkte", ArcadeTheme.preset_accent(selected_preset as ArcadeTheme.Preset), 1.4)

func _process(delta: float) -> void:
	if in_game_banner.visible and not get_tree().paused:
		demo_elapsed += delta
		hud_bar.set_timer(demo_elapsed)

func _trigger_demo_match_over() -> void:
	if tournament.participants.is_empty():
		tournament.start(player_names.slice(0, 3), arena_picker.get_enabled_ids(), ArcadeTournament.Mode.SINGLE, 1)
	var res := tournament.record_round_winner(player_names[0], 1)
	shell.visible = false
	in_game_banner.visible = false
	hud_bar.visible = false
	if not bool(res["is_series_over"]):
		if shell.audio:
			shell.audio.play_sfx("confirm")
		series_overlay.open(int(res["round"]), res["standings"], tournament.progress_label())
		return
	tournament.apply_to_leaderboard(lb)
	_refresh_lb()
	if shell.audio:
		shell.audio.stop_lobby_music()
		shell.audio.play_sfx("victory")
	match_over_overlay.open("DEMO SIEG", "%s — %s" % [tournament.champion(), tournament.progress_label()])

func _unhandled_input(event: InputEvent) -> void:
	if in_game_banner.visible:
		if ArcadeNav.is_start(event) or event.is_action_pressed("ui_cancel"):
			if shell.audio:
				shell.audio.play_sfx("pause")
			get_tree().paused = true
			pause_overlay.open()
		elif ArcadeNav.is_confirm(event):
			demo_scores[0] += 25
			hud_bar.set_score(0, demo_scores[0])
			hud_bar.set_meter(0, clampf(1.0 - float(demo_scores[0]) / 100.0, 0.0, 1.0), true)
			ArcadeScorePopup.spawn(self, get_viewport_rect().size * 0.5 + Vector2(-30, -40), "+25")
			if shell.audio:
				shell.audio.play_sfx("confirm")
			if demo_scores[0] >= 100:
				_trigger_demo_match_over()

func _setup_music_preview() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	music_player.finished.connect(func():
		if music_player.stream != null:
			music_player.play()
	)
	add_child(music_player)

	var filter_row := HBoxContainer.new()
	filter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	filter_row.add_theme_constant_override("separation", 8)
	music_panel.add_child(filter_row)

	for pair in [["ALLE", "all"], ["KLASSIK", "classical"], ["ARCADE", "arcade"]]:
		var btn := Button.new()
		btn.text = pair[0]
		btn.custom_minimum_size = Vector2(120, 34)
		var f_key: String = pair[1]
		btn.pressed.connect(func():
			music_filter = f_key
			_populate_music_list()
		)
		filter_row.add_child(btn)

	var stop_btn := Button.new()
	stop_btn.text = "STOP"
	stop_btn.custom_minimum_size = Vector2(110, 34)
	stop_btn.pressed.connect(_stop_music_preview)
	filter_row.add_child(stop_btn)

	music_status_lbl = Label.new()
	music_status_lbl.text = "Track auswählen zum Anhören (Loop)"
	music_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	music_status_lbl.add_theme_font_size_override("font_size", 13)
	music_panel.add_child(music_status_lbl)

	var m_scroll := ScrollContainer.new()
	m_scroll.custom_minimum_size = Vector2(740, 210)
	m_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	music_panel.add_child(m_scroll)
	music_list_container = VBoxContainer.new()
	music_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_list_container.add_theme_constant_override("separation", 5)
	m_scroll.add_child(music_list_container)

	_scan_music_tracks()
	_populate_music_list()

func _scan_music_tracks() -> void:
	music_tracks.clear()
	var dir := DirAccess.open("res://assets/audio/music")
	if dir == null:
		return
	var files: Array[String] = []
	dir.list_dir_begin()
	var fn := dir.get_next()
	while fn != "":
		if not dir.current_is_dir() and fn.ends_with(".ogg"):
			files.append(fn)
		fn = dir.get_next()
	dir.list_dir_end()
	files.sort()
	for f in files:
		var cat := "arcade" if f.begins_with("arcade_") else "classical"
		var label := f.trim_suffix(".ogg").replace("_", " ").capitalize()
		music_tracks.append({
			"file": f,
			"path": "res://assets/audio/music/" + f,
			"cat": cat,
			"label": label,
		})

func _populate_music_list() -> void:
	if not music_list_container:
		return
	for ch in music_list_container.get_children():
		ch.queue_free()
	for t in music_tracks:
		if music_filter != "all" and String(t["cat"]) != music_filter:
			continue
		var btn := Button.new()
		var prefix := "[KLASSIK] " if String(t["cat"]) == "classical" else "[ARCADE]  "
		btn.text = prefix + String(t["label"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(700, 34)
		var p: String = t["path"]
		var lbl: String = t["label"]
		btn.pressed.connect(func(): _play_music_preview(p, lbl))
		music_list_container.add_child(btn)

func _play_music_preview(path: String, label: String) -> void:
	if shell and shell.audio:
		shell.audio.stop_lobby_music()
	var stream := load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	music_player.stream = stream
	music_player.play()
	if music_status_lbl:
		music_status_lbl.text = "PLAYING: " + label

func _stop_music_preview() -> void:
	if music_player and music_player.playing:
		music_player.stop()
	if music_status_lbl:
		music_status_lbl.text = "Gestoppt — Track auswählen zum Anhören"
