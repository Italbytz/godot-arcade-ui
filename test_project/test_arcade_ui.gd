extends SceneTree

const ArcadeDefaults = preload("res://addons/arcade_ui/arcade_defaults.gd")
const ArcadeLeaderboard = preload("res://addons/arcade_ui/arcade_leaderboard.gd")
const ArcadeRankings = preload("res://addons/arcade_ui/arcade_rankings.gd")
const ArcadeMatchOverOverlay = preload("res://addons/arcade_ui/arcade_match_over_overlay.gd")
const ArcadeMenuShell = preload("res://addons/arcade_ui/arcade_menu_shell.gd")
const ArcadeNameModal = preload("res://addons/arcade_ui/arcade_name_modal.gd")
const ArcadePauseOverlay = preload("res://addons/arcade_ui/arcade_pause_overlay.gd")
const ArcadePlayerCard = preload("res://addons/arcade_ui/arcade_player_card.gd")
const ArcadeTouchOverlay = preload("res://addons/arcade_ui/arcade_touch_overlay.gd")
const ArcadeHudBar = preload("res://addons/arcade_ui/arcade_hud_bar.gd")
const ArcadeCountdownOverlay = preload("res://addons/arcade_ui/arcade_countdown_overlay.gd")
const ArcadeAnnouncement = preload("res://addons/arcade_ui/arcade_announcement.gd")
const ArcadeScorePopup = preload("res://addons/arcade_ui/arcade_score_popup.gd")
const ArcadeArenaPicker = preload("res://addons/arcade_ui/arcade_arena_picker.gd")
const ArcadeTournament = preload("res://addons/arcade_ui/arcade_tournament.gd")
const ArcadeSeriesOverlay = preload("res://addons/arcade_ui/arcade_series_overlay.gd")
const ArcadeLeaderboardView = preload("res://addons/arcade_ui/arcade_leaderboard_view.gd")
const ArcadeThemes = preload("res://addons/arcade_ui/arcade_themes.gd")
const ArcadeLogoIntro = preload("res://addons/arcade_ui/arcade_logo_intro.gd")

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	print("\n========================================================")
	print("  TEST SUITE: godot-arcade-ui Package Verification")
	print("========================================================\n")
	var ok := true
	ok = ok and _test_defaults()
	ok = ok and _test_menu_shell_profiles()
	ok = ok and _test_cards_and_modals()
	ok = ok and _test_overlays()
	ok = ok and _test_leaderboard()
	ok = ok and _test_rankings()
	ok = ok and _test_demo_scene()
	ok = ok and _test_hud_components()
	ok = ok and _test_arena_picker()
	ok = ok and _test_tournament_and_series_overlay()
	ok = ok and await _test_logo_intro()

	if ok:
		print("=== ALL GODOT-ARCADE-UI TESTS PASSED! ===\n")
		quit(0)
	else:
		printerr("=== SOME TESTS FAILED! ===")
		quit(1)

func _test_defaults() -> bool:
	print("[1/6] ArcadeDefaults...")
	var defs := ArcadeDefaults.detect_slot_modes(4)
	assert(defs.size() == 4)
	var saved_pad: Array[Dictionary] = [
		{"kind": "gamepad", "device": 0},
		{"kind": "bot", "device": -1},
		{"kind": "bot", "device": -1},
		{"kind": "bot", "device": -1},
	]
	var rec_no_pad := ArcadeDefaults.reconcile_slot_modes(saved_pad, [])
	assert(rec_no_pad[0]["kind"] == "keyboard", "Disconnected gamepad must fall back to keyboard on slot 0")
	var rec_with_pad := ArcadeDefaults.reconcile_slot_modes(saved_pad, [0])
	assert(rec_with_pad[0]["kind"] == "gamepad", "Connected gamepad must be preserved")
	print("  -> OK.")
	return true

func _test_menu_shell_profiles() -> bool:
	print("[2/6] ArcadeMenuShell Multiplayer & Singleplayer Profiles + Sync Focus...")
	var shell := ArcadeMenuShell.new("TEST", "SUB")
	root.add_child(shell)
	assert(shell._players_btn.visible)
	assert(shell._quit_btn != null)
	assert(shell._quit_btn.visible == (not OS.has_feature("web")))
	shell.auto_quit = false
	var quit_emitted := [false]
	shell.quit_requested.connect(func() -> void: quit_emitted[0] = true)
	shell._quit_btn.pressed.emit()
	assert(quit_emitted[0], "Quit button must emit quit_requested")
	# Sauberer Quit-Pfad: Shell übernimmt das Fenster-Schließen nur mit auto_quit und gibt es wieder ab
	assert(auto_accept_quit == false, "shell routes window close through quit_cleanly")
	var closer := ArcadeMenuShell.new("CLOSE TEST")
	root.add_child(closer)
	closer.free()
	assert(auto_accept_quit == false, "still owned by the first shell")
	var shell_parent := shell.get_parent()
	shell_parent.remove_child(shell)
	assert(auto_accept_quit == true, "auto_accept_quit restored when the last shell leaves the tree")
	shell_parent.add_child(shell)
	assert(auto_accept_quit == true, "shell with auto_quit=false does not take over window close")
	shell_parent.remove_child(shell)
	shell.auto_quit = true
	shell_parent.add_child(shell)
	assert(auto_accept_quit == false)
	shell.auto_quit = false
	var player := AudioStreamPlayer.new()
	root.add_child(player)
	assert(ArcadeDefaults.stop_all_audio(root) >= 0 and not player.playing)
	player.free()
	assert(not str(shell._start_btn.focus_neighbor_top).is_empty(), "Start button must have synchronous top neighbor")
	assert(not str(shell._start_btn.focus_neighbor_bottom).is_empty(), "Start button must have synchronous bottom neighbor")
	ArcadeTheme.apply_to(shell, ArcadeTheme.Preset.CYBER_CYAN)
	assert(shell.theme.get_color("accent_color", "ArcadeUI").is_equal_approx(Color(0.18, 0.90, 1.0)))
	var logo := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	shell.set_branding_texture(logo)
	assert(shell._branding_logo.texture == logo)
	shell.set_branding_texture(null)
	assert(shell._branding_logo.texture == null)
	assert(not shell._help_btn.visible)
	shell.enable_help_page("HILFE")
	assert(shell._help_btn.visible and shell._help_btn.text == "HILFE")
	shell.show_page(ArcadeMenuShell.Page.HELP)
	assert(shell.current_page == ArcadeMenuShell.Page.HELP)
	shell.show_page(ArcadeMenuShell.Page.MAIN)

	var sub_btn := Button.new()
	shell.arena_box.add_child(sub_btn)
	assert((shell.arena_box.get_parent() as ScrollContainer).follow_focus, "ArcadeMenuShell subpage ScrollContainer must have follow_focus = true")
	shell.wire_subpage_focus(ArcadeMenuShell.Page.ARENA, [sub_btn])
	assert(not str(sub_btn.focus_neighbor_bottom).is_empty(), "Subpage button must route synchronously to Back")

	shell.set_singleplayer_mode(true, "🌍 LEVEL", "⚙️ OPT", "📊 SCORES")
	assert(not shell._players_btn.visible, "PLAYERS tab must be hidden in singleplayer mode")
	assert(shell._extra_btn.visible, "EXTRA tab must be visible in singleplayer mode")
	assert(shell._arena_btn.text == "🌍 LEVEL")
	assert(not str(shell._start_btn.focus_neighbor_bottom).is_empty())

	shell.free()
	print("  -> OK.")
	return true

func _test_cards_and_modals() -> bool:
	print("[3/6] ArcadePlayerCard & ArcadeNameModal...")
	var card := ArcadePlayerCard.new(0, Color.RED, false)
	root.add_child(card)
	card.set_player_name("TESTER")
	assert("TESTER" in card.name_btn.text)

	var modal := ArcadeNameModal.new()
	root.add_child(modal)
	modal.open(0, "OLD")
	assert(modal.visible)
	card.free()
	modal.free()
	print("  -> OK.")
	return true

func _test_overlays() -> bool:
	print("[4/6] Pause, MatchOver & Touch Overlays...")
	var pause := ArcadePauseOverlay.new()
	var over := ArcadeMatchOverOverlay.new()
	var touch := ArcadeTouchOverlay.new()
	root.add_child(pause)
	root.add_child(over)
	root.add_child(touch)
	over.open("WIN", "100 Pts")
	assert(over.visible)
	touch.set_gameplay_active(true)
	assert(not touch.is_touch_active, "Desktop defaults to non-touch")
	pause.free()
	over.free()
	touch.free()
	print("  -> OK.")
	return true

func _test_leaderboard() -> bool:
	print("[5/6] ArcadeLeaderboard...")
	var lb := ArcadeLeaderboard.new("unit_test_arcade_ui")
	lb.reset_all()
	lb.record_match(["A", "B"], ["A"], false, {"A": 50, "B": 20})
	var txt := lb.format_table("Pts", 5)
	assert("A" in txt and "50" in txt)
	lb.reset_all()
	print("  -> OK.")
	return true

func _test_rankings() -> bool:
	print("ArcadeRankings...")
	var id := "test_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	var rankings := ArcadeRankings.new(id)
	assert(rankings.record_result(" Alice ", {"score": 5, "kills": 2, "wins": 1}) == OK)
	assert(rankings.record_result("alice", {"score": 7, "kills": 1, "wins": 0}) == OK)
	assert(rankings.record_result("Bob", {"score": 9, "kills": 4, "wins": 1}) == OK)
	var reloaded := ArcadeRankings.new(id)
	var high := reloaded.get_entries("score", false)
	assert(high.size() == 3 and high[0]["name"] == "Bob")
	assert(high[1]["stats"]["kills"] == 1)
	var eternal := reloaded.get_entries("score", true)
	assert(eternal.size() == 2 and eternal[0]["name"] == "Alice")
	assert(eternal[0]["stats"]["score"] == 12 and eternal[0]["stats"]["kills"] == 3)
	assert(eternal[0]["stats"]["matches"] == 2)
	assert(reloaded.get_entries("wins", true, 1).size() == 1)
	var tied := reloaded.get_entries("wins", false, -1, "kills")
	assert(tied[0]["name"] == "Bob" and tied[1]["name"] == "Alice")
	var view := VBoxContainer.new()
	root.add_child(view)
	reloaded.populate_view(view, "score", {"score": "PUNKTE", "kills": "KILLS"}, true)
	assert(view.get_child_count() == 3)
	var row := view.get_child(1)
	assert((row.get_child(1) as Label).text == "Alice")
	assert((row.get_child(2) as Label).text == "12")
	# Relative Highscores (min_wins + kill_rate) and damped_win_rate
	var rel_id := "test_rel_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	var rel := ArcadeRankings.new(rel_id)
	assert(rel.record_result("OneWin", {"wins": 1, "kills": 2, "rounds": 2, "opponents": 3}) == OK) # 1/1 = 100% (damped 2/3 = 0.667), kill_rate = 2/6 = 0.333
	for _i in range(4):
		assert(rel.record_result("Pro", {"wins": 1, "kills": 5, "rounds": 2, "opponents": 3}) == OK) # 5/5 -> damped 6/7 = 0.857, kill_rate = 5/6 = 0.833
	assert(rel.record_result("Pro", {"wins": 0, "kills": 6, "rounds": 2, "opponents": 3}) == OK) # 5/6 = 83% (damped 6/8 = 0.75 > 0.667)
	var rel_high := rel.get_entries("kill_rate", false, -1, "", {"min_wins": 1})
	assert(rel_high.size() == 5) # Loser entry excluded
	assert(rel_high[0]["name"] == "Pro")
	var rel_eternal := rel.get_entries("damped_win_rate", true, -1, "wins")
	assert(rel_eternal[0]["name"] == "Pro")
	var lb_view := ArcadeLeaderboardView.new()
	root.add_child(lb_view)
	lb_view.setup(rel, {}, "kill_rate", "", null, true, {
		"highscores": {"metric": "kill_rate", "columns": {"kill_rate": "K/R·G"}, "options": {"min_wins": 1}},
		"eternal": {"metric": "damped_win_rate", "tie_breaker": "wins", "columns": {"win_rate": "SIEG-%", "wins": "SIEGE"}}
	})
	assert(lb_view.list_box.get_child_count() == 6)
	lb_view.toggle_btn.pressed.emit()
	assert(lb_view.list_box.get_child_count() == 3)
	assert((lb_view.list_box.get_child(1).get_child(1) as Label).text == "Pro")
	assert((lb_view.list_box.get_child(1).get_child(2) as Label).text == "80 %")
	lb_view.free()
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(rel.save_path)) == OK)
	view.free()
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(reloaded.save_path)) == OK)
	print("  -> OK.")
	return true

func _test_demo_scene() -> bool:
	print("[6/6] Demo Sandbox Scene...")
	var scn := load("res://demo_main.tscn") as PackedScene
	assert(scn != null)
	var inst := scn.instantiate()
	root.add_child(inst)
	var shell_count := 0
	for child in inst.get_children():
		if child.name == "ArcadeMenuShell":
			shell_count += 1
	assert(shell_count == 1, "The demo scene should initialize its menu exactly once")
	ArcadeTheme.apply_to(inst, ArcadeTheme.Preset.SPORTS_BLUE)
	var accent := ArcadeTheme.preset_accent(ArcadeTheme.Preset.SPORTS_BLUE)
	assert(inst.shell.theme.get_color("accent_color", "ArcadeUI").is_equal_approx(accent))
	assert(inst.pause_overlay.theme.get_color("accent_color", "ArcadeUI").is_equal_approx(accent))
	assert(inst.touch_overlay._accent_color.is_equal_approx(accent))
	assert(not inst.singleplayer_profile)
	inst.toggle_profile()
	assert(inst.singleplayer_profile)
	assert(not inst.shell._players_btn.visible)
	inst.free()
	print("  -> OK.")
	return true

func _test_hud_components() -> bool:
	print("[7/7] ArcadeHudBar, Countdown, Announcement & ScorePopup...")
	var hud := ArcadeHudBar.new()
	root.add_child(hud)
	var names: Array[String] = ["P1", "P2", "P3", "P4"]
	var cols: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]
	hud.setup_slots(names, cols, 4)
	hud.set_arcade_accent(ArcadeTheme.preset_accent(ArcadeTheme.Preset.CYBER_CYAN))
	assert(hud._center_style.border_color.is_equal_approx(Color(0.18, 0.90, 1.0, 0.85)))
	hud.set_score(0, 125)
	hud.set_meter(0, 0.5, true)
	hud.set_timer(65.0)
	assert(hud._slots.size() == 4)
	assert(hud._slots[0]["score"].text == "125")
	assert(hud._center_lbl.text == "01:05")
	hud.set_compact(true)
	hud.set_center_subtitle("YARD CLASSIC")
	assert(hud._compact)
	assert(hud.offset_bottom - hud.offset_top == 40)
	assert(not hud._slots[0]["bar"].visible)
	assert(hud._center_sub_lbl.visible)
	assert(hud._center_sub_lbl.text == "YARD CLASSIC")
	hud.set_status(0, "💣2/9 🔥3/12 ⚡1/5")
	assert(hud._slots[0]["status"].visible)
	assert(hud.offset_bottom - hud.offset_top == 46)

	var cd := ArcadeCountdownOverlay.new()
	root.add_child(cd)
	var done := [false]
	cd.countdown_finished.connect(func() -> void: done[0] = true)
	cd.start(["3", "2", "1", "GO!"])
	assert(done[0])

	var ann := ArcadeAnnouncement.new()
	root.add_child(ann)
	ann.show_banner("TOR!", "Spieler 1 trifft")
	assert(ann.visible)
	assert(ann._title_lbl.text == "TOR!")

	var touch_layout := ArcadeTouchOverlay.new()
	root.add_child(touch_layout)
	touch_layout._layout_controls_for_size(Vector2(360, 640))
	assert(touch_layout.primary_btn.position.x >= touch_layout.stick_base.position.x + touch_layout.stick_base.size.x)
	assert(touch_layout.secondary_btn.position.y + touch_layout.secondary_btn.size.y < touch_layout.primary_btn.position.y)
	assert(touch_layout.secondary_btn.position.y > touch_layout.pause_btn.position.y + touch_layout.pause_btn.size.y)

	var pop := ArcadeScorePopup.spawn(root, Vector2(100, 100), "+50")
	assert(pop.text == "+50")

	pop.free()
	ann.free()
	cd.free()
	hud.free()
	touch_layout.free()
	print("  -> OK.")
	return true

func _test_arena_picker() -> bool:
	print("[8/8] ArcadeArenaPicker...")
	var picker := ArcadeArenaPicker.new()
	root.add_child(picker)
	var items: Array[Dictionary] = [
		{"id": "a1", "title": "Alpha", "tags": ["Standard"], "enabled": true},
		{"id": "a2", "title": "Frost", "tags": ["Eis"], "enabled": true},
		{"id": "a3", "title": "Glacier", "tags": ["Eis"], "enabled": false},
	]
	picker.set_arenas(items)
	assert(picker.get_enabled_ids().size() == 2)
	picker.set_filter("Eis")
	assert(picker.get_filtered_arenas().size() == 2)
	picker.set_filtered_enabled(true)
	assert(picker.get_enabled_ids().size() == 3)
	picker.select_only("a2")
	assert(picker.get_enabled_ids() == ["a2"])
	picker.toggle_arena("a2")
	assert(picker.get_enabled_ids() == ["a2"])
	picker.min_enabled = 0
	picker.set_filtered_enabled(false)
	assert(picker.get_enabled_ids().is_empty())
	picker.min_enabled = 1
	picker.enable_all()
	assert(picker.get_enabled_ids().size() == 3)
	var focus_target := picker.get_primary_focus_control()
	assert(is_instance_valid(focus_target))
	focus_target.grab_focus()
	assert(root.gui_get_focus_owner() == focus_target)
	picker.toggle_arena("a1")
	assert(is_instance_valid(root.gui_get_focus_owner()), "Focus must stay valid after toggle_arena()")
	assert(picker.is_ancestor_of(root.gui_get_focus_owner()), "Focus must stay inside ArcadeArenaPicker after toggle_arena()")
	picker.set_filter("AKTIV")
	assert(is_instance_valid(root.gui_get_focus_owner()), "Focus must stay valid after set_filter()")
	assert(picker._list_scroll.follow_focus, "ArcadeArenaPicker list ScrollContainer must have follow_focus = true")
	picker.open_filter_menu()
	assert(picker.is_filter_menu_open(), "Filter submenu must open")
	picker.close_filter_menu()
	assert(not picker.is_filter_menu_open(), "Filter submenu must close")
	picker.free()
	print("  -> OK.")
	return true

func _test_tournament_and_series_overlay() -> bool:
	print("[9/9] ArcadeTournament & ArcadeSeriesOverlay...")
	var t := ArcadeTournament.new()
	# 1. FIRST_TO 2 wins
	t.start(["ALEX", "SAM"], ["a1", "a2"], ArcadeTournament.Mode.FIRST_TO, 2, false)
	assert(t.current_arena() == "a1")
	var r1 := t.record_round_winner("ALEX")
	assert(not r1["is_series_over"])
	assert(t.advance_round() == "a2")
	var r2 := t.record_round_winner("ALEX")
	assert(r2["is_series_over"])
	assert(t.champion() == "ALEX")

	# 2. FIXED_ROUNDS 2 with placements
	t.start(["ALEX", "SAM", "KAI"], ["a1", "a2"], ArcadeTournament.Mode.FIXED_ROUNDS, 2, false)
	var p1 := t.record_round_placements(["SAM", "ALEX", "KAI"])
	assert(not p1["is_series_over"])
	t.advance_round()
	var p2 := t.record_round_placements(["ALEX", "SAM", "KAI"])
	assert(p2["is_series_over"])
	assert(t.standings()[0]["score"] == 16)

	# 3. ArcadeSeriesOverlay UI
	var ov := ArcadeSeriesOverlay.new()
	root.add_child(ov)
	ov.open(1, t.standings(), "NEXT ARENA: A2")
	assert(ov.visible)
	assert(ov.standings_box.get_child_count() == 3)
	var detail_box := VBoxContainer.new()
	ArcadeSeriesOverlay.populate_standings(detail_box, [{"name": "ALEX", "score": 2, "detail": "5 Kills"}], Color.GOLD)
	assert((detail_box.get_child(0) as Label).text.contains("5 Kills"))
	detail_box.free()
	ov.free()

	# 4. Editable 2-row series controls
	var box := VBoxContainer.new()
	root.add_child(box)
	var ctrl := ArcadeTournament.build_match_controls(box, ArcadeTournament.Mode.SINGLE, 3, 2, 7)
	assert((ctrl["get_mode"] as Callable).call() == ArcadeTournament.Mode.SINGLE)
	assert((ctrl["get_target"] as Callable).call() == 1)
	assert(not (ctrl["target_btn"] as Button).visible)
	(ctrl["mode_btn"] as Button).emit_signal("pressed")
	assert((ctrl["get_mode"] as Callable).call() == ArcadeTournament.Mode.FIRST_TO)
	assert((ctrl["target_btn"] as Button).visible)
	(ctrl["target_btn"] as Button).emit_signal("pressed")
	assert((ctrl["get_target"] as Callable).call() == 4)
	box.free()

	# 5. MatchOverOverlay shows final standings table when passed
	var mo := ArcadeMatchOverOverlay.new()
	root.add_child(mo)
	mo.open("SIEG", "ALEX — RUNDE 2 / 2", "▶ REMATCH", t.standings())
	assert(mo.custom_box.get_child_count() == 3)
	mo.free()

	# 6. ArcadeLeaderboardView + ArcadePlayerCard CtrlMode helper
	var lbv := ArcadeLeaderboardView.new()
	root.add_child(lbv)
	var tmp_lb := ArcadeLeaderboard.new("test_lb_view")
	tmp_lb.reset_all()
	tmp_lb.record_match(["ALEX", "SAM"], ["ALEX"], false, {"ALEX": 100, "SAM": 50})
	lbv.setup(null, {}, "wins", "", tmp_lb, true)
	assert(lbv.list_box.get_child_count() >= 2)
	lbv.free()

	var pcard := ArcadePlayerCard.new(0, Color.WHITE, false)
	pcard.set_ctrl_mode(ArcadePlayerCard.CtrlMode.KB_ARROWS)
	assert(pcard.ctrl_btn.text == "HUMAN (PFEILE)")
	pcard.free()

	assert(ArcadeThemes.all_ids().size() == 4)
	assert(ArcadeThemes.display_name(ArcadeThemes.ID_SOUNDSYSTEM) != "")
	assert(ArcadeThemes.accent_color(ArcadeThemes.ID_CYBER) == Color(0.0, 0.92, 1.0))
	print("  -> OK.")
	return true

func _test_logo_intro() -> bool:
	print("[+] ArcadeLogoIntro (particle splash)...")
	# 1. Timeline is a pure function with the expected phases
	var s0: Dictionary = ArcadeLogoIntro.state_at(0.0)
	var s_mid: Dictionary = ArcadeLogoIntro.state_at(1.0)
	var s_hit: Dictionary = ArcadeLogoIntro.state_at(2.2)
	var s_out: Dictionary = ArcadeLogoIntro.state_at(3.2)
	var s_end: Dictionary = ArcadeLogoIntro.state_at(3.5)
	assert(float(s0["gather"]) == 0.0 and float(s0["logo_alpha"]) == 0.0 and float(s0["bg_alpha"]) == 1.0)
	assert(float(s0["bg_tint"]) == 0.0 and float(s0["particle_alpha"]) == 0.0, "starts on pure black, seamless after a black boot splash")
	assert(float(ArcadeLogoIntro.state_at(0.8)["particle_alpha"]) == 1.0, "sparks fully visible while gathering")
	assert(float(s_hit["bg_tint"]) == 1.0, "backdrop reaches the splash colour by the impact")
	assert(float(s_mid["gather"]) > 0.4 and float(s_mid["gather"]) < 0.8, "particles converge before the impact")
	assert(float(s0["cutoff_hz"]) < 400.0 and float(s_hit["cutoff_hz"]) > 19000.0, "music low-pass opens towards the downbeat")
	assert(float(s_hit["logo_alpha"]) == 1.0 and float(s_hit["particle_alpha"]) == 0.0, "crisp splash after the impact")
	assert(float(s_out["scatter"]) > 0.0 and float(s_out["bg_alpha"]) < 1.0, "outro scatters and reveals the menu")
	assert(bool(s_end["done"]) and not bool(s_out["done"]))
	assert(ArcadeLogoIntro.state_at(1.234) == ArcadeLogoIntro.state_at(1.234), "deterministic")

	# 2. Image sampling: only non-background pixels, colours preserved, deterministic
	var bg := Color(0.0431373, 0.054902, 0.117647)
	var img := Image.create(160, 90, false, Image.FORMAT_RGBA8)
	img.fill(bg)
	img.fill_rect(Rect2i(40, 20, 80, 50), Color(1.0, 0.5, 0.0))
	var mm: MultiMesh = ArcadeLogoIntro.build_multimesh(img, bg, 800)
	assert(mm.instance_count == 800, "requested particle count reached (%d)" % mm.instance_count)
	var cov := float(mm.get_meta("coverage"))
	assert(cov > 0.2 and cov < 0.4, "coverage matches the orange rectangle (%.2f)" % cov)
	var targets: PackedVector2Array = mm.get_meta("targets")
	var colors: PackedColorArray = mm.get_meta("colors")
	assert(targets.size() == 800 and colors.size() == 800)
	var orange := 0
	for i in range(targets.size()):
		var uv := targets[i]
		assert(uv.x >= 0.2 and uv.x <= 0.8 and uv.y >= 0.17 and uv.y <= 0.83, "particle targets lie inside the logo (%s)" % str(uv))
		var dc := colors[i]
		if absf(dc.r - 1.0) + absf(dc.g - 0.5) + absf(dc.b) < 0.03:
			orange += 1
	assert(orange > 600, "particle colours sampled from the image (%d)" % orange)
	var mm2: MultiMesh = ArcadeLogoIntro.build_multimesh(img, bg, 800)
	assert((mm2.get_meta("targets") as PackedVector2Array)[123] == targets[123], "sampling is deterministic")

	# 3. Node lifecycle: build, skip to outro, finish
	var intro := ArcadeLogoIntro.new("res://addons/arcade_ui/assets/branding/hshl_logo.png")
	intro.run_in_headless = true
	intro.music_reveal = false
	intro.auto_advance = false
	intro.particle_count = 1500
	var flags := {"revealing": false, "finished": false}
	intro.revealing.connect(func() -> void: flags["revealing"] = true)
	intro.finished.connect(func() -> void: flags["finished"] = true)
	root.add_child(intro)
	var sparks: MultiMeshInstance2D = intro.get_node("IntroRoot/Sparks")
	assert(sparks.multimesh.instance_count > 0, "sparks built from the logo image")
	intro.apply(0.9)
	assert(sparks.visible and not flags["revealing"])
	intro.skip()
	assert(is_equal_approx(intro.intro_time, intro.t_outro) and flags["revealing"], "skip jumps to the outro")
	intro.apply(intro.t_end + 0.01)
	assert(flags["finished"], "finished emitted at the end")
	await process_frame
	assert(not is_instance_valid(intro), "intro frees itself")

	# 4. Headless default: removes itself without blocking
	var headless := ArcadeLogoIntro.new("res://addons/arcade_ui/assets/branding/hshl_logo.png")
	root.add_child(headless)
	await process_frame
	await process_frame
	assert(not is_instance_valid(headless), "headless intro removes itself")
	print("  -> OK.")
	return true
