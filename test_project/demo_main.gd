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
var lb_btn: Button
var lb_container: VBoxContainer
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
	shell.enable_extra_page("BESTENLISTE")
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
	shell.wire_subpage_focus(ArcadeMenuShell.Page.ARENA, arena_picker.get_focus_controls())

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
	shell.wire_subpage_focus(ArcadeMenuShell.Page.MATCH, [profile_btn, test_over_btn, theme_btn])

	# EXTRA (Leaderboard)
	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 12)
	shell.extra_box.add_child(lb_row)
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
	lb_scroll.custom_minimum_size = Vector2(700, 250)
	lb_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.extra_box.add_child(lb_scroll)
	lb_container = VBoxContainer.new()
	lb_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_container.add_theme_constant_override("separation", 6)
	lb_scroll.add_child(lb_container)
	ArcadeNav.wire_row_focus([lb_btn, lb_reset], true)
	shell.wire_subpage_focus(ArcadeMenuShell.Page.EXTRA, [lb_btn])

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
		shell.enable_extra_page("BESTENLISTE")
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
	shell.visible = false
	match_over_overlay.visible = false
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
	lb.record_match([player_names[0]], [player_names[0]], false, {player_names[0]: maxi(100, demo_scores[0])})
	_refresh_lb()
	shell.visible = false
	in_game_banner.visible = false
	hud_bar.visible = false
	if shell.audio:
		shell.audio.stop_lobby_music()
		shell.audio.play_sfx("victory")
	match_over_overlay.open("DEMO SIEG", "%s — %d Punkte" % [player_names[0], maxi(100, demo_scores[0])])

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
