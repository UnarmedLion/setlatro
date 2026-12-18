class_name Modals
extends Control

var _backdrop: ColorRect
var _panel: PanelContainer
var _body: VBoxContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.03, 0.05, 0.78)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(980, 590)
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 16, 3, 18))
	center.add_child(_panel)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	_panel.add_child(_body)

func _clear_body() -> void:
	for c in _body.get_children():
		c.queue_free()

func close_modal() -> void:
	visible = false
	_clear_body()

func _add_header(title: String) -> void:
	var hbox := HBoxContainer.new()
	var lbl := UITheme.make_label(title, 24, UITheme.COL_GOLD)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(110, 42)
	UITheme.style_button(close_btn, UITheme.COL_MULT, 16)
	close_btn.pressed.connect(close_modal)
	hbox.add_child(close_btn)
	_body.add_child(hbox)

static func _style_touch_scroll(sc: ScrollContainer) -> void:
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	var vsb := sc.get_v_scroll_bar()
	if vsb:
		vsb.custom_minimum_size = Vector2(18, 0)

static func _pass_mouse(ctrl: Control) -> void:
	ctrl.mouse_filter = Control.MOUSE_FILTER_PASS

# =============================================================================
# RUN INFO MODAL
# =============================================================================

func show_run_info(run: RunState) -> void:
	_clear_body()
	visible = true
	_add_header("RUN INFO  (Seed: %s)" % run.seed_str)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(tabs)

	var hands_scroll := ScrollContainer.new()
	hands_scroll.name = "Set Hands"
	_style_touch_scroll(hands_scroll)
	var hands_list := VBoxContainer.new()
	hands_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hands_list.add_theme_constant_override("separation", 6)
	_pass_mouse(hands_list)
	hands_scroll.add_child(hands_list)
	tabs.add_child(hands_scroll)

	for h in GameData.HAND_TYPES:
		var hid := str(h["id"])
		var lvl := int(run.hand_levels.get(hid, 1))
		var plays := int(run.hand_plays.get(hid, 0))
		if bool(h.get("secret", false)) and plays == 0 and lvl == 1:
			continue
		var chips := int(h["base_chips"]) + (lvl - 1) * int(h["lvl_chips"])
		var mult := int(h["base_mult"]) + (lvl - 1) * int(h["lvl_mult"])

		var row_pc := PanelContainer.new()
		_pass_mouse(row_pc)
		row_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, UITheme.COL_PANEL_BORDER, 8, 1, 8))
		var row := HBoxContainer.new()
		_pass_mouse(row)
		row.add_theme_constant_override("separation", 12)
		row_pc.add_child(row)

		var l_lvl := UITheme.make_label("Lv.%d" % lvl, 16, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		l_lvl.custom_minimum_size = Vector2(54, 0)
		row.add_child(l_lvl)

		var v_name := VBoxContainer.new()
		_pass_mouse(v_name)
		v_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_name.add_child(UITheme.make_label(str(h["name"]), 18, UITheme.COL_TEXT))
		v_name.add_child(UITheme.make_label(str(h["desc"]), 13, UITheme.COL_MUTED))
		row.add_child(v_name)

		var l_score := UITheme.make_label("%d x %d" % [chips, mult], 18, UITheme.COL_CHIPS, HORIZONTAL_ALIGNMENT_RIGHT)
		l_score.custom_minimum_size = Vector2(120, 0)
		row.add_child(l_score)

		var l_plays := UITheme.make_label("#%d" % plays, 15, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		l_plays.custom_minimum_size = Vector2(44, 0)
		row.add_child(l_plays)
		hands_list.add_child(row_pc)

	var blinds_box := VBoxContainer.new()
	blinds_box.name = "Blinds"
	blinds_box.add_theme_constant_override("separation", 12)
	tabs.add_child(blinds_box)

	var base := GameData.get_ante_base_score(run.ante, run.stake_idx) * (2 if run.deck_id == "plasma" else 1)
	if run.deck_id == "gilded":
		base = int(round(float(base) * 1.15 / 10.0) * 10.0)
	var bdef := GameData.get_boss(run.current_boss_id)
	var blind_rows := [
		["Small Blind", base, "Base Blind"],
		["Big Blind", int(round(float(base) * 1.5 / 10.0) * 10.0), "1.5X Base Blind"],
		[str(bdef.get("name", "Boss")), int(round(float(base) * float(bdef.get("mult", 2.0)) / 10.0) * 10.0), str(bdef.get("desc", ""))]
	]
	for i in range(3):
		var pc := PanelContainer.new()
		var active_col := UITheme.COL_GOLD if run.blind_idx == i else UITheme.COL_PANEL_BORDER
		pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, active_col, 10, 2, 12))
		var hb := HBoxContainer.new()
		pc.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(UITheme.make_label(blind_rows[i][0], 20, UITheme.COL_TEXT))
		vb.add_child(UITheme.make_label(blind_rows[i][2], 14, UITheme.COL_MUTED))
		hb.add_child(vb)
		hb.add_child(UITheme.make_label("Target: %s" % UITheme.format_num(blind_rows[i][1]), 20, UITheme.COL_MULT, HORIZONTAL_ALIGNMENT_RIGHT))
		blinds_box.add_child(pc)

	var v_scroll := ScrollContainer.new()
	v_scroll.name = "Vouchers (%d)" % run.vouchers.size()
	_style_touch_scroll(v_scroll)
	var v_grid := VBoxContainer.new()
	_pass_mouse(v_grid)
	v_grid.add_theme_constant_override("separation", 6)
	v_scroll.add_child(v_grid)
	tabs.add_child(v_scroll)

	if run.vouchers.is_empty():
		v_grid.add_child(UITheme.make_label("No vouchers purchased yet.", 16, UITheme.COL_MUTED))
	else:
		for vid in run.vouchers:
			var vd := GameData.get_voucher(vid)
			v_grid.add_child(UITheme.make_label("%s — %s" % [vd.get("name", vid), vd.get("desc", "")], 16, UITheme.COL_GOLD))

# =============================================================================
# DECK VIEWER MODAL
# =============================================================================

func show_deck_viewer(run: RunState, colorblind: bool) -> void:
	_clear_body()
	visible = true
	_add_header("FULL DECK (%d Cards | %d in Draw Pile)" % [run.full_deck.size(), run.draw_pile.size()])

	var c_counts := [0, 0, 0]
	var s_counts := [0, 0, 0]
	var n_counts := [0, 0, 0]
	for c in run.full_deck:
		c_counts[c.color] += 1
		s_counts[c.shape] += 1
		n_counts[c.count - 1] += 1

	var summary := "Colors: Red %d / Green %d / Purple %d   |   Shapes: Diamond %d / Oval %d / Squiggle %d   |   Counts: 1s %d / 2s %d / 3s %d" % [
		c_counts[0], c_counts[1], c_counts[2],
		s_counts[0], s_counts[1], s_counts[2],
		n_counts[0], n_counts[1], n_counts[2]
	]
	_body.add_child(UITheme.make_label(summary, 14, UITheme.COL_MUTED))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_touch_scroll(scroll)
	_body.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 9
	_pass_mouse(grid)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	var ddef := GameData.get_deck(run.deck_id)
	for c in run.full_deck:
		var cv := CardView.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.setup_playing(c, ddef["color"], ddef["accent"], Vector2(88, 120), run.deck_id, colorblind)
		grid.add_child(cv)

# =============================================================================
# COLLECTION MODAL (Touch-scrollable + Mini CardView Previews)
# =============================================================================

func show_collection(profile: Dictionary) -> void:
	_clear_body()
	visible = true
	_add_header("COLLECTION  (%d Jokers | %d Tarots | %d Planets | %d Spectrals | %d Vouchers)" % [
		GameData.JOKERS.size(), GameData.TAROTS.size(), GameData.PLANETS.size(), GameData.SPECTRALS.size(), GameData.VOUCHERS.size()
	])

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(tabs)

	var cats := [
		["Jokers (%d)" % GameData.JOKERS.size(), GameData.JOKERS, "joker"],
		["Tarots (%d)" % GameData.TAROTS.size(), GameData.TAROTS, "consumable"],
		["Planets (%d)" % GameData.PLANETS.size(), GameData.PLANETS, "consumable"],
		["Spectrals (%d)" % GameData.SPECTRALS.size(), GameData.SPECTRALS, "consumable"],
		["Vouchers (%d)" % GameData.VOUCHERS.size(), GameData.VOUCHERS, "voucher"],
	]
	for cat in cats:
		var sc := ScrollContainer.new()
		sc.name = cat[0]
		_style_touch_scroll(sc)
		var grid := GridContainer.new()
		grid.columns = 2
		_pass_mouse(grid)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		sc.add_child(grid)
		tabs.add_child(sc)

		var kind := str(cat[2])
		for item in cat[1]:
			var pc := PanelContainer.new()
			_pass_mouse(pc)
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, UITheme.COL_PANEL_BORDER, 8, 1, 8))
			var hb := HBoxContainer.new()
			_pass_mouse(hb)
			hb.add_theme_constant_override("separation", 10)
			pc.add_child(hb)

			var mini := CardView.new()
			mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if kind == "joker":
				mini.setup_joker({"id": item["id"], "edition": "none"}, false, Vector2(56, 76))
			elif kind == "consumable":
				mini.setup_consumable({"id": item["id"], "edition": "none"}, Vector2(56, 76))
			else:
				mini.setup_voucher(item, -1, Vector2(56, 76))
			hb.add_child(mini)

			var vb := VBoxContainer.new()
			_pass_mouse(vb)
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 2)
			hb.add_child(vb)

			var title := UITheme.make_label(str(item["name"]), 16, UITheme.COL_GOLD)
			title.mouse_filter = Control.MOUSE_FILTER_PASS
			vb.add_child(title)

			var rtl := RichTextLabel.new()
			rtl.mouse_filter = Control.MOUSE_FILTER_PASS
			rtl.bbcode_enabled = true
			rtl.fit_content = true
			rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rtl.text = UITheme.highlight_desc(str(item["desc"]))
			vb.add_child(rtl)
			grid.add_child(pc)

# =============================================================================
# DECK x STAKE WINS MATRIX MODAL
# =============================================================================

func show_wins_matrix(profile: Dictionary) -> void:
	_clear_body()
	visible = true
	var tot := RunState.get_total_deck_stake_wins(profile)
	var max_tot := GameData.DECKS.size() * GameData.STAKES.size()
	_add_header("DECK & STAKE VICTORIES  (%d / %d)" % [tot, max_tot])

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_touch_scroll(sc)
	_body.add_child(sc)

	var vb := VBoxContainer.new()
	_pass_mouse(vb)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	sc.add_child(vb)

	# Header Row
	var hdr := HBoxContainer.new()
	_pass_mouse(hdr)
	hdr.add_theme_constant_override("separation", 6)
	var d_hdr := UITheme.make_label("DECK", 14, UITheme.COL_MUTED)
	d_hdr.custom_minimum_size = Vector2(180, 0)
	hdr.add_child(d_hdr)
	for st in GameData.STAKES:
		var sl := UITheme.make_label(str(st["name"]).replace(" Stake", ""), 13, st["color"], HORIZONTAL_ALIGNMENT_CENTER)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(sl)
	vb.add_child(hdr)

	for dd in GameData.DECKS:
		var did := str(dd["id"])
		var row := HBoxContainer.new()
		_pass_mouse(row)
		row.add_theme_constant_override("separation", 6)
		var dl := UITheme.make_label(str(dd["name"]), 15, dd["accent"])
		dl.custom_minimum_size = Vector2(180, 32)
		row.add_child(dl)

		for si in range(GameData.STAKES.size()):
			var st: Dictionary = GameData.STAKES[si]
			var won := RunState.is_deck_stake_won(profile, did, si)
			var cell := PanelContainer.new()
			_pass_mouse(cell)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bg: Color = st["color"].darkened(0.20) if won else Color(0.08, 0.10, 0.14, 0.85)
			var brd: Color = UITheme.COL_GOLD if won else Color(0.22, 0.26, 0.32, 0.65)
			cell.add_theme_stylebox_override("panel", UITheme.panel_box(bg, brd, 6, 2 if won else 1, 2))
			var txt_col := Color(0.08, 0.10, 0.12) if (won and str(st["id"]) in ["white", "gold"]) else (Color.WHITE if won else Color(0.35, 0.40, 0.46))
			var cl := UITheme.make_label("WIN" if won else "-", 13, txt_col, HORIZONTAL_ALIGNMENT_CENTER, 0 if (won and str(st["id"]) in ["white", "gold"]) else 2)
			cell.add_child(cl)
			row.add_child(cell)
		vb.add_child(row)

# =============================================================================
# SETTINGS MODAL
# =============================================================================

func show_settings(sfx: SfxEngine, settings: Dictionary, on_change: Callable, on_new_run: Callable = Callable(), on_main_menu: Callable = Callable()) -> void:
	_clear_body()
	visible = true
	_add_header("OPTIONS")

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_body.add_child(vb)

	var sp_row := HBoxContainer.new()
	sp_row.add_child(UITheme.make_label("Game Speed:", 20, UITheme.COL_TEXT))
	for spd in [1, 2, 4]:
		var b := Button.new()
		b.text = "%dX" % spd
		b.custom_minimum_size = Vector2(90, 44)
		UITheme.style_button(b, UITheme.COL_CHIPS if int(settings.get("speed", 1)) == spd else UITheme.COL_PANEL_MID, 18)
		b.pressed.connect(func():
			sfx.play("click")
			settings["speed"] = spd
			on_change.call()
			show_settings(sfx, settings, on_change, on_new_run, on_main_menu)
		)
		sp_row.add_child(b)
	vb.add_child(sp_row)

	var toggles := [
		["sfx", "Sound Effects"],
		["haptics", "Haptic Vibration"],
		["colorblind", "Colorblind Badges (R / G / P)"],
		["set_counter", "Show Live Set Counter on Board"],
	]
	for t in toggles:
		var key := str(t[0])
		var row := HBoxContainer.new()
		var lbl := UITheme.make_label(str(t[1]), 20, UITheme.COL_TEXT)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var on := bool(settings.get(key, true))
		var b := Button.new()
		b.text = "ON" if on else "OFF"
		b.custom_minimum_size = Vector2(110, 44)
		UITheme.style_button(b, UITheme.COL_GREEN if on else UITheme.COL_MULT, 18)
		b.pressed.connect(func():
			sfx.play("click")
			settings[key] = not on
			on_change.call()
			show_settings(sfx, settings, on_change, on_new_run, on_main_menu)
		)
		row.add_child(b)
		vb.add_child(row)

	if on_new_run.is_valid() or on_main_menu.is_valid():
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 10)
		vb.add_child(sp)
		vb.add_child(HSeparator.new())
		var nav_hb := HBoxContainer.new()
		nav_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		nav_hb.add_theme_constant_override("separation", 16)
		vb.add_child(nav_hb)

		if on_new_run.is_valid():
			var b_new := Button.new()
			b_new.text = "New Run"
			b_new.custom_minimum_size = Vector2(210, 52)
			UITheme.style_button(b_new, UITheme.COL_GOLD, 19)
			b_new.pressed.connect(func():
				visible = false
				on_new_run.call()
			)
			nav_hb.add_child(b_new)

		if on_main_menu.is_valid():
			var b_menu := Button.new()
			b_menu.text = "Main Menu"
			b_menu.custom_minimum_size = Vector2(210, 52)
			UITheme.style_button(b_menu, UITheme.COL_MULT, 19)
			b_menu.pressed.connect(func():
				visible = false
				on_main_menu.call()
			)
			nav_hb.add_child(b_menu)

# =============================================================================
# GAME OVER / VICTORY MODAL
# =============================================================================

func show_end_screen(run: RunState, is_victory: bool, on_endless: Callable, on_new_run: Callable, on_title: Callable) -> void:
	_clear_body()
	visible = true

	var title := "VICTORY! ANTE 8 CLEARED!" if is_victory else "GAME OVER"
	var col := UITheme.COL_GOLD if is_victory else UITheme.COL_MULT
	_body.add_child(UITheme.make_label(title, 34, col, HORIZONTAL_ALIGNMENT_CENTER))

	var stats := [
		"Ante Reached: %d" % run.ante,
		"Round Reached: %d" % run.round_num,
		"Best Hand Score: %s" % UITheme.format_num(run.best_hand_score),
		"Total Sets Played: %d" % run.total_sets_played,
		"Total Money Earned: $%d" % run.total_money_earned,
		"Seed: %s" % run.seed_str,
	]
	for s in stats:
		_body.add_child(UITheme.make_label(s, 20, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	_body.add_child(btns)

	if is_victory:
		var b_end := Button.new()
		b_end.text = "ENDLESS MODE"
		b_end.custom_minimum_size = Vector2(200, 52)
		UITheme.style_button(b_end, UITheme.COL_PURPLE, 18)
		b_end.pressed.connect(func():
			close_modal()
			on_endless.call()
		)
		btns.add_child(b_end)

	var b_new := Button.new()
	b_new.text = "NEW RUN"
	b_new.custom_minimum_size = Vector2(180, 52)
	UITheme.style_button(b_new, UITheme.COL_GREEN, 18)
	b_new.pressed.connect(func():
		close_modal()
		on_new_run.call()
	)
	btns.add_child(b_new)

	var b_tit := Button.new()
	b_tit.text = "MAIN MENU"
	b_tit.custom_minimum_size = Vector2(180, 52)
	UITheme.style_button(b_tit, UITheme.COL_CHIPS, 18)
	b_tit.pressed.connect(func():
		close_modal()
		on_title.call()
	)
	btns.add_child(b_tit)
