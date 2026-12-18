extends Control

var run: RunState = RunState.new()
var sfx: SfxEngine
var modals: Modals
var profile: Dictionary = {}
var settings: Dictionary = {
	"speed": 1,
	"sfx": true,
	"haptics": true,
	"colorblind": false,
	"set_counter": true,
}

var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _crt_rect: ColorRect
var _title_layer: Control
var _game_layer: Control
var _popup_layer: Control

# Title state
var _sel_deck_idx: int = 0
var _sel_stake_idx: int = 0
var _seed_input: LineEdit
var _title_deck_view: CardView
var _title_deck_name: Label
var _title_deck_desc: Label
var _title_stake_lbl: Label
var _title_stake_desc: Label
var _title_cont_btn: Button
var _title_wins_btn: Button

# Sidebar HUD
var _hud_blind_name: Label
var _hud_blind_target: Label
var _hud_blind_desc: Label
var _hud_round_score: Label
var _hud_progress: ProgressBar
var _hud_hand_name: Label
var _hud_chips: Label
var _hud_mult: Label
var _hud_hands: Label
var _hud_discards: Label
var _hud_money: Label
var _hud_ante: Label
var _hud_round: Label
var _hud_deck_btn: Button

# Top tray & Inspect bar
var _joker_lbl: Label
var _joker_row: HBoxContainer
var _cons_lbl: Label
var _cons_row: HBoxContainer
var _tags_row: HBoxContainer
var _inspect_bar: PanelContainer
var _inspect_rtl: RichTextLabel
var _inspect_btns: HBoxContainer

# Center stage
var _stage: Control
var _board_views: Array[CardView] = []
var _joker_views: Array[CardView] = []
var _pack_sample_views: Array[CardView] = []
var _pack_selected_sample: Array[int] = []
var _shop_reroll_btn: Button = null
var _selected_indices: Array[int] = []
var _hint_indices: Array[int] = []
var _sort_modes: Array[String] = ["color", "shape", "count", "shading"]
var _sort_idx: int = 0
var _is_animating: bool = false
var _toast_lbl: Label

func _ready() -> void:
	profile = RunState.load_profile()
	_load_settings()

	sfx = SfxEngine.new()
	add_child(sfx)
	_apply_settings()

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_mat = Shaders.make_bg_material()
	_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	_title_layer = Control.new()
	_title_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_layer)

	_game_layer = Control.new()
	_game_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_layer.visible = false
	add_child(_game_layer)

	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)

	_crt_rect = ColorRect.new()
	_crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt_rect.material = Shaders.make_crt_material()
	add_child(_crt_rect)

	modals = Modals.new()
	add_child(modals)

	_toast_lbl = UITheme.make_label("", 20, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.position.y = 14
	_toast_lbl.visible = false
	add_child(_toast_lbl)

	_build_title_ui()
	_build_game_ui()
	_show_title()

func _load_settings() -> void:
	if FileAccess.file_exists("user://setlatro_settings.json"):
		var f := FileAccess.open("user://setlatro_settings.json", FileAccess.READ)
		if f:
			var p = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(p) == TYPE_DICTIONARY:
				for k in p.keys():
					settings[k] = p[k]

func _save_settings() -> void:
	var f := FileAccess.open("user://setlatro_settings.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))
		f.close()

func _apply_settings() -> void:
	if sfx:
		sfx.enabled = bool(settings.get("sfx", true))
		sfx.haptics_enabled = bool(settings.get("haptics", true))
	_save_settings()

func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	var t := create_tween()
	_toast_lbl.modulate.a = 1.0
	t.tween_interval(1.4)
	t.tween_property(_toast_lbl, "modulate:a", 0.0, 0.4)
	t.tween_callback(func(): _toast_lbl.visible = false)

func _set_bg_theme(mode: String) -> void:
	match mode:
		"title":
			_bg_mat.set_shader_parameter("colour_1", Color(0.14, 0.19, 0.34, 1.0))
			_bg_mat.set_shader_parameter("colour_2", Color(0.08, 0.12, 0.23, 1.0))
			_bg_mat.set_shader_parameter("colour_3", Color(0.04, 0.06, 0.12, 1.0))
		"boss":
			_bg_mat.set_shader_parameter("colour_1", Color(0.36, 0.11, 0.16, 1.0))
			_bg_mat.set_shader_parameter("colour_2", Color(0.20, 0.06, 0.10, 1.0))
			_bg_mat.set_shader_parameter("colour_3", Color(0.09, 0.03, 0.05, 1.0))
		"shop":
			_bg_mat.set_shader_parameter("colour_1", Color(0.22, 0.14, 0.36, 1.0))
			_bg_mat.set_shader_parameter("colour_2", Color(0.12, 0.08, 0.22, 1.0))
			_bg_mat.set_shader_parameter("colour_3", Color(0.05, 0.04, 0.10, 1.0))
		_:
			_bg_mat.set_shader_parameter("colour_1", Color(0.10, 0.34, 0.24, 1.0))
			_bg_mat.set_shader_parameter("colour_2", Color(0.05, 0.20, 0.15, 1.0))
			_bg_mat.set_shader_parameter("colour_3", Color(0.03, 0.09, 0.07, 1.0))

# =============================================================================
# TITLE SCREEN
# =============================================================================

func _build_title_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 14)
	_title_layer.add_child(root)

	# Showcase 3 Set cards forming a Pure Chaos Set!
	var logo_row := HBoxContainer.new()
	logo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_row.add_theme_constant_override("separation", 16)
	root.add_child(logo_row)

	var sample_cards := [
		CardModel.new(1, 1, 0, 0, 0),
		CardModel.new(2, 2, 1, 1, 1),
		CardModel.new(3, 3, 2, 2, 2),
	]
	for sc in sample_cards:
		var cv := CardView.new()
		cv.setup_playing(sc, Color(0.84, 0.22, 0.24), Color(1, 0.5, 0.4), Vector2(82, 114))
		logo_row.add_child(cv)

	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	var t_lbl := UITheme.make_label("SETLATRO", 58, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var sub_lbl := UITheme.make_label("ROGUELIKE SET DECKBUILDER  -  %d JOKERS  |  %d DECKS  |  %d STAKES" % [GameData.JOKERS.size(), GameData.DECKS.size(), GameData.STAKES.size()], 15, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title_box.add_child(t_lbl)
	title_box.add_child(sub_lbl)
	logo_row.add_child(title_box)

	# Setup Panel
	var setup_pc := PanelContainer.new()
	setup_pc.custom_minimum_size = Vector2(780, 290)
	setup_pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	setup_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 16, 3, 16))
	root.add_child(setup_pc)

	var setup_hb := HBoxContainer.new()
	setup_hb.add_theme_constant_override("separation", 20)
	setup_pc.add_child(setup_hb)

	# Deck selector
	var deck_col := VBoxContainer.new()
	deck_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_col.add_theme_constant_override("separation", 8)
	setup_hb.add_child(deck_col)

	var deck_nav := HBoxContainer.new()
	deck_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	deck_nav.add_theme_constant_override("separation", 12)
	var b_dp := Button.new()
	b_dp.text = "<"
	b_dp.custom_minimum_size = Vector2(46, 46)
	UITheme.style_button(b_dp, UITheme.COL_PANEL_MID, 20)
	b_dp.pressed.connect(func():
		sfx.play("click")
		_sel_deck_idx = (_sel_deck_idx - 1 + GameData.DECKS.size()) % GameData.DECKS.size()
		_refresh_title_selectors()
	)
	_title_deck_view = CardView.new()
	var b_dn := Button.new()
	b_dn.text = ">"
	b_dn.custom_minimum_size = Vector2(46, 46)
	UITheme.style_button(b_dn, UITheme.COL_PANEL_MID, 20)
	b_dn.pressed.connect(func():
		sfx.play("click")
		_sel_deck_idx = (_sel_deck_idx + 1) % GameData.DECKS.size()
		_refresh_title_selectors()
	)
	deck_nav.add_child(b_dp)
	deck_nav.add_child(_title_deck_view)
	deck_nav.add_child(b_dn)
	deck_col.add_child(deck_nav)

	_title_deck_name = UITheme.make_label("", 22, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_title_deck_desc = UITheme.make_label("", 14, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_title_deck_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deck_col.add_child(_title_deck_name)
	deck_col.add_child(_title_deck_desc)

	# Stake & Seed selector
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 10)
	setup_hb.add_child(right_col)

	var stake_nav := HBoxContainer.new()
	stake_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	stake_nav.add_theme_constant_override("separation", 10)
	var b_sp := Button.new()
	b_sp.text = "<"
	b_sp.custom_minimum_size = Vector2(42, 42)
	UITheme.style_button(b_sp, UITheme.COL_PANEL_MID, 18)
	b_sp.pressed.connect(func():
		sfx.play("click")
		_sel_stake_idx = (_sel_stake_idx - 1 + GameData.STAKES.size()) % GameData.STAKES.size()
		_refresh_title_selectors()
	)
	_title_stake_lbl = UITheme.make_label("", 20, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_title_stake_lbl.custom_minimum_size = Vector2(180, 0)
	var b_sn := Button.new()
	b_sn.text = ">"
	b_sn.custom_minimum_size = Vector2(42, 42)
	UITheme.style_button(b_sn, UITheme.COL_PANEL_MID, 18)
	b_sn.pressed.connect(func():
		sfx.play("click")
		_sel_stake_idx = (_sel_stake_idx + 1) % GameData.STAKES.size()
		_refresh_title_selectors()
	)
	stake_nav.add_child(b_sp)
	stake_nav.add_child(_title_stake_lbl)
	stake_nav.add_child(b_sn)
	right_col.add_child(stake_nav)

	_title_stake_desc = UITheme.make_label("", 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_title_stake_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(_title_stake_desc)

	var seed_hb := HBoxContainer.new()
	seed_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	seed_hb.add_theme_constant_override("separation", 8)
	seed_hb.add_child(UITheme.make_label("Seed:", 16, UITheme.COL_MUTED))
	_seed_input = LineEdit.new()
	_seed_input.placeholder_text = "Random"
	_seed_input.custom_minimum_size = Vector2(160, 38)
	seed_hb.add_child(_seed_input)
	right_col.add_child(seed_hb)

	# Action buttons
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	root.add_child(btn_row)

	var b_play := Button.new()
	b_play.text = "PLAY"
	b_play.custom_minimum_size = Vector2(180, 56)
	UITheme.style_button(b_play, UITheme.COL_CHIPS, 22)
	b_play.pressed.connect(_on_start_new_run)
	btn_row.add_child(b_play)

	_title_cont_btn = Button.new()
	_title_cont_btn.text = "CONTINUE"
	_title_cont_btn.custom_minimum_size = Vector2(170, 56)
	UITheme.style_button(_title_cont_btn, UITheme.COL_GREEN, 20)
	_title_cont_btn.pressed.connect(_on_continue_run)
	btn_row.add_child(_title_cont_btn)

	var b_col := Button.new()
	b_col.text = "COLLECTION"
	b_col.custom_minimum_size = Vector2(150, 56)
	UITheme.style_button(b_col, UITheme.COL_ORANGE, 17)
	b_col.pressed.connect(func():
		sfx.play("click")
		modals.show_collection(profile)
	)
	btn_row.add_child(b_col)

	_title_wins_btn = Button.new()
	_title_wins_btn.text = "WINS 0/%d" % (GameData.DECKS.size() * GameData.STAKES.size())
	_title_wins_btn.custom_minimum_size = Vector2(145, 56)
	UITheme.style_button(_title_wins_btn, UITheme.COL_PURPLE, 17)
	_title_wins_btn.pressed.connect(func():
		sfx.play("click")
		modals.show_wins_matrix(profile)
	)
	btn_row.add_child(_title_wins_btn)

	var b_opt := Button.new()
	b_opt.text = "OPTIONS"
	b_opt.custom_minimum_size = Vector2(130, 56)
	UITheme.style_button(b_opt, UITheme.COL_PANEL_MID, 17)
	b_opt.pressed.connect(func():
		sfx.play("click")
		modals.show_settings(sfx, settings, _apply_settings)
	)
	btn_row.add_child(b_opt)

func _show_title() -> void:
	_set_bg_theme("title")
	_title_layer.visible = true
	_game_layer.visible = false
	_title_cont_btn.visible = run.has_saved_run()
	if _title_wins_btn:
		var tot := RunState.get_total_deck_stake_wins(profile)
		_title_wins_btn.text = "WINS %d/%d" % [tot, GameData.DECKS.size() * GameData.STAKES.size()]
	_refresh_title_selectors()

func _refresh_title_selectors() -> void:
	var ddef: Dictionary = GameData.DECKS[_sel_deck_idx]
	var did := str(ddef["id"])
	var dw: Dictionary = profile.get("deck_wins", {})
	var best_st := GameData.get_highest_beaten_stake(dw, did)
	var w_cnt: int = dw.get(did, []).size()
	var w_badge := "%d/8" % w_cnt if w_cnt > 0 else ""
	_title_deck_view.setup_deck_back(ddef, Vector2(84, 118), best_st, w_badge)
	_title_deck_name.text = "%s (%d/8)" % [str(ddef["name"]), w_cnt]
	_title_deck_desc.text = str(ddef["desc"])
	var sdef: Dictionary = GameData.STAKES[_sel_stake_idx]
	var won_tag := "  [WON!]" if RunState.is_deck_stake_won(profile, did, _sel_stake_idx) else ""
	_title_stake_lbl.text = str(sdef["name"]) + won_tag
	_title_stake_lbl.label_settings.font_color = sdef["color"]
	_title_stake_desc.text = str(sdef["desc"])

func _on_start_new_run() -> void:
	sfx.play("special", 1.0, 20)
	var did := str(GameData.DECKS[_sel_deck_idx]["id"])
	run.start_new_run(did, _sel_stake_idx, _seed_input.text)
	_enter_game_ui()

func _on_continue_run() -> void:
	if run.load_run():
		sfx.play("click")
		_enter_game_ui()
	else:
		_show_toast("No saved run found.")

# =============================================================================
# MAIN GAME LAYOUT
# =============================================================================

func _build_game_ui() -> void:
	var main_hb := HBoxContainer.new()
	main_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_hb.add_theme_constant_override("separation", 10)
	_game_layer.add_child(main_hb)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_game_layer.add_child(margin)
	main_hb.reparent(margin)

	# --- LEFT SIDEBAR ---
	var side_pc := PanelContainer.new()
	side_pc.custom_minimum_size = Vector2(262, 0)
	side_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 10))
	main_hb.add_child(side_pc)

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side_pc.add_child(side)

	# Blind box
	var blind_pc := PanelContainer.new()
	blind_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, UITheme.COL_ORANGE, 10, 2, 8))
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 2)
	_hud_blind_name = UITheme.make_label("Small Blind", 20, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_blind_target = UITheme.make_label("Score: 300", 19, UITheme.COL_MULT, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_blind_desc = UITheme.make_label("", 12, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_blind_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bvb.add_child(_hud_blind_name)
	bvb.add_child(_hud_blind_target)
	bvb.add_child(_hud_blind_desc)
	blind_pc.add_child(bvb)
	side.add_child(blind_pc)

	# Round Score box
	var sc_pc := PanelContainer.new()
	sc_pc.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.10, 0.14), UITheme.COL_PANEL_BORDER, 10, 2, 8))
	var sc_vb := VBoxContainer.new()
	sc_vb.add_theme_constant_override("separation", 4)
	sc_vb.add_child(UITheme.make_label("ROUND SCORE", 12, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_hud_round_score = UITheme.make_label("0", 26, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_progress = ProgressBar.new()
	_hud_progress.show_percentage = false
	_hud_progress.custom_minimum_size = Vector2(0, 10)
	sc_vb.add_child(_hud_round_score)
	sc_vb.add_child(_hud_progress)
	sc_pc.add_child(sc_vb)
	side.add_child(sc_pc)

	# Live Set Preview box
	var hand_pc := PanelContainer.new()
	hand_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, UITheme.COL_CHIPS, 10, 2, 8))
	var h_vb := VBoxContainer.new()
	h_vb.add_theme_constant_override("separation", 4)
	_hud_hand_name = UITheme.make_label("Select 3 Cards", 17, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_hand_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_vb.add_child(_hud_hand_name)

	var cm_hb := HBoxContainer.new()
	cm_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cm_hb.add_theme_constant_override("separation", 6)
	var chips_pc := PanelContainer.new()
	chips_pc.custom_minimum_size = Vector2(96, 40)
	chips_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_CHIPS, UITheme.COL_CHIPS.lightened(0.3), 8, 2, 4))
	_hud_chips = UITheme.make_label("0", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	chips_pc.add_child(_hud_chips)

	var x_lbl := UITheme.make_label("X", 18, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)

	var mult_pc := PanelContainer.new()
	mult_pc.custom_minimum_size = Vector2(96, 40)
	mult_pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_MULT, UITheme.COL_MULT.lightened(0.3), 8, 2, 4))
	_hud_mult = UITheme.make_label("0", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	mult_pc.add_child(_hud_mult)

	cm_hb.add_child(chips_pc)
	cm_hb.add_child(x_lbl)
	cm_hb.add_child(mult_pc)
	h_vb.add_child(cm_hb)
	hand_pc.add_child(h_vb)
	side.add_child(hand_pc)

	# Counters Grid
	var cnt_grid := GridContainer.new()
	cnt_grid.columns = 2
	cnt_grid.add_theme_constant_override("h_separation", 8)
	cnt_grid.add_theme_constant_override("v_separation", 8)
	side.add_child(cnt_grid)

	_hud_hands = _make_stat_box(cnt_grid, "HANDS", UITheme.COL_CHIPS)
	_hud_discards = _make_stat_box(cnt_grid, "DISCARDS", UITheme.COL_MULT)
	_hud_money = _make_stat_box(cnt_grid, "MONEY", UITheme.COL_GOLD)
	_hud_ante = _make_stat_box(cnt_grid, "ANTE", UITheme.COL_ORANGE)
	_hud_round = _make_stat_box(cnt_grid, "ROUND", UITheme.COL_GREEN)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)

	# Sidebar buttons
	var b_info := Button.new()
	b_info.text = "Run Info"
	b_info.custom_minimum_size = Vector2(0, 38)
	UITheme.style_button(b_info, UITheme.COL_MULT, 16)
	b_info.pressed.connect(func():
		sfx.play("click")
		modals.show_run_info(run)
	)
	side.add_child(b_info)

	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override("separation", 6)
	_hud_deck_btn = Button.new()
	_hud_deck_btn.text = "Deck"
	_hud_deck_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_deck_btn.custom_minimum_size = Vector2(0, 38)
	UITheme.style_button(_hud_deck_btn, UITheme.COL_CHIPS, 15)
	_hud_deck_btn.pressed.connect(func():
		sfx.play("click")
		modals.show_deck_viewer(run, bool(settings.get("colorblind", false)))
	)
	var b_opt := Button.new()
	b_opt.text = "Options"
	b_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_opt.custom_minimum_size = Vector2(0, 38)
	UITheme.style_button(b_opt, UITheme.COL_PANEL_MID, 15)
	b_opt.pressed.connect(func():
		sfx.play("click")
		var on_new_run := func():
			sfx.play("special", 1.0, 20)
			_is_animating = false
			_selected_indices.clear()
			_hint_indices.clear()
			_inspect_bar.visible = false
			run.start_new_run(run.deck_id, run.stake, "")
			_refresh_all()
			_show_toast("New Run Started!")
		var on_main_menu := func():
			sfx.play("click")
			_is_animating = false
			_selected_indices.clear()
			_hint_indices.clear()
			_inspect_bar.visible = false
			run.save_run()
			_show_title()
		modals.show_settings(sfx, settings, func():
			_apply_settings()
			_refresh_all()
		, on_new_run, on_main_menu)
	)
	bot_hb.add_child(_hud_deck_btn)
	bot_hb.add_child(b_opt)
	side.add_child(bot_hb)

	# --- RIGHT COLUMN ---
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	main_hb.add_child(right_vb)

	# Top Tray: Jokers + Consumables
	var tray_hb := HBoxContainer.new()
	tray_hb.custom_minimum_size = Vector2(0, 136)
	tray_hb.add_theme_constant_override("separation", 10)
	right_vb.add_child(tray_hb)

	var j_pc := PanelContainer.new()
	j_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_pc.size_flags_stretch_ratio = 2.1
	j_pc.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.10, 0.14, 0.85), UITheme.COL_PANEL_BORDER, 12, 2, 6))
	tray_hb.add_child(j_pc)
	var j_vb := VBoxContainer.new()
	j_vb.add_theme_constant_override("separation", 2)
	j_pc.add_child(j_vb)
	_joker_lbl = UITheme.make_label("Jokers 0/5", 13, UITheme.COL_MUTED)
	_joker_row = HBoxContainer.new()
	_joker_row.add_theme_constant_override("separation", 6)
	j_vb.add_child(_joker_lbl)
	j_vb.add_child(_joker_row)

	var c_pc := PanelContainer.new()
	c_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_pc.size_flags_stretch_ratio = 1.0
	c_pc.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.10, 0.14, 0.85), UITheme.COL_PANEL_BORDER, 12, 2, 6))
	tray_hb.add_child(c_pc)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override("separation", 2)
	c_pc.add_child(c_vb)
	_cons_lbl = UITheme.make_label("Consumables 0/2", 13, UITheme.COL_MUTED)
	_cons_row = HBoxContainer.new()
	_cons_row.add_theme_constant_override("separation", 6)
	c_vb.add_child(_cons_lbl)
	c_vb.add_child(_cons_row)

	# Active Skip Tags Strip
	_tags_row = HBoxContainer.new()
	_tags_row.visible = false
	_tags_row.add_theme_constant_override("separation", 6)
	right_vb.add_child(_tags_row)

	# Inline Inspect Bar
	_inspect_bar = PanelContainer.new()
	_inspect_bar.visible = false
	_inspect_bar.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD, 10, 2, 8))
	right_vb.add_child(_inspect_bar)
	var ib_hb := HBoxContainer.new()
	ib_hb.add_theme_constant_override("separation", 10)
	_inspect_bar.add_child(ib_hb)
	_inspect_rtl = RichTextLabel.new()
	_inspect_rtl.bbcode_enabled = true
	_inspect_rtl.fit_content = true
	_inspect_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ib_hb.add_child(_inspect_rtl)
	_inspect_btns = HBoxContainer.new()
	_inspect_btns.add_theme_constant_override("separation", 6)
	ib_hb.add_child(_inspect_btns)

	# Center Stage
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_stage)

func _make_stat_box(parent: GridContainer, title: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, col.darkened(0.2), 8, 2, 5))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.add_child(UITheme.make_label(title, 11, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var val := UITheme.make_label("0", 19, col, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(val)
	pc.add_child(vb)
	parent.add_child(pc)
	return val

func _enter_game_ui() -> void:
	_title_layer.visible = false
	_game_layer.visible = true
	_selected_indices.clear()
	_hint_indices.clear()
	_inspect_bar.visible = false
	_refresh_all()

func _refresh_all() -> void:
	_refresh_hud()
	_refresh_top_tray()
	_refresh_stage()

func _refresh_hud() -> void:
	if run.blind_idx == 0:
		_hud_blind_name.text = "Small Blind"
		_hud_blind_desc.text = "Base Blind"
		_set_bg_theme("normal")
	elif run.blind_idx == 1:
		_hud_blind_name.text = "Big Blind"
		_hud_blind_desc.text = "1.5X Base Blind"
		_set_bg_theme("normal")
	else:
		var bdef := GameData.get_boss(run.current_boss_id)
		_hud_blind_name.text = str(bdef.get("name", "Boss Blind"))
		_hud_blind_desc.text = ("DISABLED! " if run.boss_disabled else "") + str(bdef.get("desc", ""))
		_set_bg_theme("boss")
	if run.phase == "shop" or run.phase == "pack":
		_set_bg_theme("shop")

	_hud_blind_target.text = "Target: %s" % UITheme.format_num(run.blind_target)
	_hud_round_score.text = UITheme.format_num(run.round_score)
	_hud_progress.max_value = maxf(1.0, run.blind_target)
	_hud_progress.value = minf(run.round_score, run.blind_target)

	_hud_hands.text = str(run.hands_left)
	_hud_discards.text = str(run.discards_left)
	_hud_money.text = "$%d" % run.money if run.money >= 0 else "-$%d" % absi(run.money)
	_hud_money.label_settings.font_color = UITheme.COL_GOLD if run.money >= 0 else UITheme.COL_MULT
	_hud_ante.text = "%d/8" % run.ante if not run.endless_mode else "E-%d" % run.ante
	_hud_round.text = str(run.round_num)
	_hud_deck_btn.text = "Deck (%d)" % run.draw_pile.size()
	if run.phase == "shop" and is_instance_valid(_shop_reroll_btn):
		var rr_c := 0 if run.free_rerolls_left > 0 else run.reroll_cost
		_shop_reroll_btn.text = "Reroll ($%d)" % rr_c
		_shop_reroll_btn.disabled = not run.can_afford(rr_c)
	_refresh_live_hand_preview()

func _refresh_live_hand_preview() -> void:
	if run.phase != "playing" or _selected_indices.is_empty():
		_hud_hand_name.text = "Select 3 Set Cards"
		_hud_chips.text = "0"
		_hud_mult.text = "0"
		return
	var res := run.preview_selection(_selected_indices)
	if bool(res["valid"]):
		_hud_hand_name.text = "%s (Lv.%d)" % [res["hand_name"], int(res["level"])]
		_hud_chips.text = UITheme.format_num(float(res["chips"]))
		_hud_mult.text = UITheme.format_num(float(res["mult"]))
	else:
		var mm: Array = res.get("mismatches", [])
		_hud_hand_name.text = "Not a Set: %s" % (", ".join(mm) if not mm.is_empty() else "...")
		_hud_chips.text = "0"
		_hud_mult.text = "0"

func _refresh_top_tray() -> void:
	for c in _joker_row.get_children(): c.queue_free()
	for c in _cons_row.get_children(): c.queue_free()
	_joker_views.clear()

	_joker_lbl.text = "Jokers %d/%d" % [run.jokers.size(), run.max_joker_slots()]
	for i in range(run.jokers.size()):
		var j := run.jokers[i]
		var cv := CardView.new()
		if str(j["id"]) in ["blueprint", "brainstorm"]:
			var st := run.get_copy_target_status(i)
			cv.compat_badge = "COMPAT" if bool(st.get("compatible", false)) else "INCOMP"
		cv.setup_joker(j, not run.is_joker_active(i), Vector2(82, 110))
		var idx := i
		cv.card_pressed.connect(func(_v): _inspect_joker(idx))
		_joker_row.add_child(cv)
		_joker_views.append(cv)

	_cons_lbl.text = "Consumables %d/%d" % [run.consumables.size(), run.max_consumable_slots()]
	for i in range(run.consumables.size()):
		var cs := run.consumables[i]
		var cv := CardView.new()
		cv.setup_consumable(cs, Vector2(76, 104))
		var idx := i
		cv.card_pressed.connect(func(_v): _inspect_consumable(idx))
		_cons_row.add_child(cv)

	if _tags_row:
		for c in _tags_row.get_children(): c.queue_free()
		_tags_row.visible = not run.active_tags.is_empty()
		if _tags_row.visible:
			_tags_row.add_child(UITheme.make_label("ACTIVE TAGS:", 12, UITheme.COL_MUTED))
			for tid in run.active_tags:
				var tg := GameData.get_tag(tid)
				var tcol: Color = tg.get("color", UITheme.COL_GOLD)
				var tpc := PanelContainer.new()
				tpc.add_theme_stylebox_override("panel", UITheme.panel_box(tcol.darkened(0.55), tcol, 6, 1, 4))
				tpc.add_child(UITheme.make_label(str(tg.get("name", tid)), 12, tcol.lightened(0.25)))
				_tags_row.add_child(tpc)

func _show_inspect(bbcode: String, buttons: Array) -> void:
	_inspect_bar.visible = true
	_inspect_rtl.text = bbcode
	for c in _inspect_btns.get_children(): c.queue_free()
	for b_def in buttons:
		if b_def.has("spacer"):
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(int(b_def["spacer"]), 1)
			_inspect_btns.add_child(gap)
			continue
		var b := Button.new()
		b.text = str(b_def["label"])
		b.custom_minimum_size = Vector2(int(b_def.get("w", 88)), 36)
		UITheme.style_button(b, b_def["color"], 14)
		b.pressed.connect(b_def["cb"])
		_inspect_btns.add_child(b)
	var b_x := Button.new()
	b_x.text = "X"
	b_x.custom_minimum_size = Vector2(36, 36)
	UITheme.style_button(b_x, UITheme.COL_PANEL_MID, 14)
	b_x.pressed.connect(func(): _inspect_bar.visible = false)
	_inspect_btns.add_child(b_x)

func _inspect_joker(idx: int) -> void:
	sfx.play("click")
	var j := run.jokers[idx]
	var jdef := GameData.get_joker(str(j["id"]))
	var tags: Array[String] = []
	if str(j.get("edition", "none")) != "none": tags.append(str(j["edition"]).capitalize())
	if bool(j.get("eternal", false)): tags.append("Eternal")
	if bool(j.get("perishable", false)): tags.append("Perishable (%d rd)" % int(j.get("perishable_left", 0)))
	if bool(j.get("rental", false)): tags.append("Rental")
	var tag_str := (" [" + ", ".join(tags) + "]") if not tags.is_empty() else ""
	var compat_str := ""
	if str(j["id"]) in ["blueprint", "brainstorm"]:
		compat_str = str(run.get_copy_target_status(idx).get("bbcode", ""))
	var txt := "[b][color=#ffd43b]%s[/color][/b]%s — %s%s" % [jdef["name"], tag_str, UITheme.highlight_desc(str(jdef["desc"])), compat_str]

	var btns: Array = []
	if idx > 0:
		var cb_left := func():
			run.move_joker(idx, -1)
			_refresh_top_tray()
			_inspect_joker(idx - 1)
		btns.append({"label": "<", "w": 42, "color": UITheme.COL_PANEL_MID, "cb": cb_left})
	if idx < run.jokers.size() - 1:
		var cb_right := func():
			run.move_joker(idx, 1)
			_refresh_top_tray()
			_inspect_joker(idx + 1)
		btns.append({"label": ">", "w": 42, "color": UITheme.COL_PANEL_MID, "cb": cb_right})
	if not bool(j.get("eternal", false)):
		if not btns.is_empty():
			btns.append({"spacer": 54})
		var sv := run.get_joker_sell_value(j)
		var cb_sell_j := func():
			var res := run.sell_joker(idx)
			if bool(res["ok"]):
				sfx.play("coin")
				_inspect_bar.visible = false
				_show_toast(str(res.get("msg", "Sold!")))
				_refresh_all()
		btns.append({"label": "Sell $%d" % sv, "color": UITheme.COL_GOLD, "cb": cb_sell_j})
	_show_inspect(txt, btns)

func _fool_desc(cid: String, raw_desc: String) -> String:
	var out := UITheme.highlight_desc(raw_desc)
	if cid == "fool":
		var last_n := "None yet" if run.last_consumable_id == "" else str(GameData.get_consumable(run.last_consumable_id).get("name", ""))
		out += " [color=#ffd43b](Last used: %s)[/color]" % last_n
	return out

func _inspect_consumable(idx: int) -> void:
	sfx.play("click")
	var c := run.consumables[idx]
	var cid := str(c["id"])
	var cdef := GameData.get_consumable(cid)
	var txt := "[b][color=#b197fc]%s[/color][/b] — %s" % [cdef["name"], _fool_desc(cid, str(cdef["desc"]))]
	var sv := run.get_consumable_sell_value(c)
	var cb_use := func():
		var target_pool_idx := _pack_selected_sample if run.phase == "pack" and not run.pack_sample_cards.is_empty() else _selected_indices
		var res := run._apply_consumable_effect(cid, target_pool_idx, run.pack_sample_cards if (run.phase == "pack" and not run.pack_sample_cards.is_empty()) else [])
		if bool(res["ok"]):
			run.consumables.remove_at(idx)
			run.save_run()
			sfx.play("special", 1.0, 15)
			_selected_indices.clear()
			_pack_selected_sample.clear()
			_inspect_bar.visible = false
			_show_toast(str(res["msg"]))
			_refresh_all()
		else:
			sfx.play("nope")
			_show_toast(str(res["msg"]))
	var cb_sell_c := func():
		var res := run.sell_consumable(idx)
		if bool(res["ok"]):
			sfx.play("coin")
			_inspect_bar.visible = false
			_refresh_all()
	var btns := [
		{"label": "Use", "color": UITheme.COL_GREEN, "cb": cb_use},
		{"spacer": 28},
		{"label": "Sell $%d" % sv, "color": UITheme.COL_GOLD, "cb": cb_sell_c}
	]
	_show_inspect(txt, btns)

# =============================================================================
# STAGE VIEWS
# =============================================================================

func _clear_stage() -> void:
	for c in _stage.get_children():
		c.queue_free()
	_board_views.clear()

func _refresh_stage() -> void:
	_clear_stage()
	match run.phase:
		"blind_select": _build_blind_select_stage()
		"playing": _build_playing_stage()
		"cashout": _build_cashout_stage()
		"shop": _build_shop_stage()
		"pack": _build_pack_stage()
		"gameover": _show_end_modal(false)
		"victory": _show_end_modal(true)

func _build_blind_select_stage() -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	_stage.add_child(vb)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var base := GameData.get_ante_base_score(run.ante, run.stake_idx) * (2 if run.deck_id == "plasma" else 1)
	if run.deck_id == "gilded":
		base = int(round(float(base) * 1.15 / 10.0) * 10.0)
	var bdef := GameData.get_boss(run.current_boss_id)
	var infos := [
		{"name": "Small Blind", "target": base, "desc": "Reward: $%d" % (0 if run.stake_idx >= 1 else 3), "tag": run.small_tag_id, "col": UITheme.COL_CHIPS},
		{"name": "Big Blind", "target": int(round(float(base) * 1.5 / 10.0) * 10.0), "desc": "Reward: $4", "tag": run.big_tag_id, "col": UITheme.COL_ORANGE},
		{"name": str(bdef.get("name", "Boss")), "target": int(round(float(base) * float(bdef.get("mult", 2.0)) / 10.0) * 10.0), "desc": str(bdef.get("desc", "")), "tag": "", "col": UITheme.COL_MULT},
	]

	for i in range(3):
		var info: Dictionary = infos[i]
		var is_cur := (i == run.blind_idx)
		var is_past := (i < run.blind_idx)
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(280, 320)
		pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, info["col"] if is_cur else UITheme.COL_PANEL_BORDER, 14, 3 if is_cur else 1, 14))
		hb.add_child(pc)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 10)
		pc.add_child(cvb)

		cvb.add_child(UITheme.make_label(str(info["name"]), 24, info["col"], HORIZONTAL_ALIGNMENT_CENTER))
		cvb.add_child(UITheme.make_label("Score at least", 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		cvb.add_child(UITheme.make_label(UITheme.format_num(float(info["target"])), 28, UITheme.COL_MULT, HORIZONTAL_ALIGNMENT_CENTER))

		var dlbl := UITheme.make_label(str(info["desc"]), 14, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(dlbl)

		if is_past:
			cvb.add_child(UITheme.make_label("DEFEATED", 18, UITheme.COL_GREEN, HORIZONTAL_ALIGNMENT_CENTER))
		elif is_cur:
			var b_play := Button.new()
			b_play.text = "SELECT"
			b_play.custom_minimum_size = Vector2(0, 46)
			UITheme.style_button(b_play, UITheme.COL_GREEN, 18)
			b_play.pressed.connect(func():
				sfx.play("card", 1.0, 15)
				run.start_blind()
				_selected_indices.clear()
				_hint_indices.clear()
				_refresh_all()
			)
			cvb.add_child(b_play)

			if i < 2:
				var tg := GameData.get_tag(str(info["tag"]))
				var tcol: Color = tg.get("color", UITheme.COL_PANEL_MID)
				var b_skip := Button.new()
				b_skip.text = "Skip: %s" % str(tg.get("name", "Tag"))
				b_skip.custom_minimum_size = Vector2(0, 40)
				UITheme.style_button(b_skip, tcol.darkened(0.18), 14)
				b_skip.pressed.connect(func():
					sfx.play("special")
					var res := run.skip_blind()
					_show_toast(str(res.get("msg", "")))
					_refresh_all()
				)
				cvb.add_child(b_skip)
				var tdesc := UITheme.make_label(str(tg.get("desc", "")), 12, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
				tdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cvb.add_child(tdesc)
			elif run.has_voucher("directors_cut") or run.has_voucher("retcon"):
				var b_rr := Button.new()
				b_rr.text = "Reroll Boss ($10)"
				b_rr.custom_minimum_size = Vector2(0, 40)
				UITheme.style_button(b_rr, UITheme.COL_PURPLE, 14)
				b_rr.pressed.connect(func():
					if run.reroll_boss_blind():
						sfx.play("pack")
						_refresh_all()
					else:
						sfx.play("nope")
				)
				cvb.add_child(b_rr)

func _build_playing_stage() -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	_stage.add_child(vb)

	var sets_on_board := run.find_board_sets()
	if bool(settings.get("set_counter", true)):
		var cnt_col := UITheme.COL_GREEN if not sets_on_board.is_empty() else UITheme.COL_ORANGE
		var cnt_txt := "Valid Sets on Board: %d" % sets_on_board.size() if not sets_on_board.is_empty() else "No Sets on Board — Tap +3 Cards!"
		vb.add_child(UITheme.make_label(cnt_txt, 15, cnt_col, HORIZONTAL_ALIGNMENT_CENTER))

	var grid := GridContainer.new()
	var cols := 4 if run.board.size() <= 12 else 5
	if run.board.size() > 15:
		cols = 6
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	var card_sz := Vector2(102, 136) if cols <= 4 else (Vector2(90, 122) if cols == 5 else Vector2(82, 112))
	var ddef := GameData.get_deck(run.deck_id)
	var cb := bool(settings.get("colorblind", false))

	for i in range(run.board.size()):
		var card: CardModel = run.board[i]
		var cv := CardView.new()
		cv.setup_playing(card, ddef["color"], ddef["accent"], card_sz, run.deck_id, cb)
		cv.set_selected_state(_selected_indices.has(i))
		cv.hint_glow = _hint_indices.has(i)
		var idx := i
		cv.card_pressed.connect(func(_v): _on_board_card_tapped(idx))
		grid.add_child(cv)
		_board_views.append(cv)

	# Action bar
	var act_hb := HBoxContainer.new()
	act_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	act_hb.add_theme_constant_override("separation", 10)
	vb.add_child(act_hb)

	var eval := run.preview_selection(_selected_indices)
	var b_play := Button.new()
	b_play.text = "Play Set"
	b_play.custom_minimum_size = Vector2(150, 48)
	b_play.disabled = _is_animating or not bool(eval["valid"]) or run.hands_left <= 0
	UITheme.style_button(b_play, UITheme.COL_CHIPS, 19)
	b_play.pressed.connect(_on_play_set_pressed)
	act_hb.add_child(b_play)

	var b_disc := Button.new()
	b_disc.text = "Discard (%d)" % _selected_indices.size()
	b_disc.custom_minimum_size = Vector2(140, 48)
	b_disc.disabled = _is_animating or _selected_indices.is_empty() or _selected_indices.size() > 5 or run.discards_left <= 0
	UITheme.style_button(b_disc, UITheme.COL_MULT, 17)
	b_disc.pressed.connect(_on_discard_pressed)
	act_hb.add_child(b_disc)

	var b_sort := Button.new()
	b_sort.text = "Sort: %s" % _sort_modes[_sort_idx].capitalize()
	b_sort.custom_minimum_size = Vector2(130, 48)
	UITheme.style_button(b_sort, UITheme.COL_ORANGE, 16)
	b_sort.pressed.connect(func():
		if _is_animating: return
		sfx.play("click")
		_sort_idx = (_sort_idx + 1) % _sort_modes.size()
		run.sort_board(_sort_modes[_sort_idx])
		_selected_indices.clear()
		_hint_indices.clear()
		_refresh_all()
	)
	act_hb.add_child(b_sort)

	var b_plus3 := Button.new()
	b_plus3.text = "+3 Cards"
	b_plus3.custom_minimum_size = Vector2(120, 48)
	b_plus3.disabled = _is_animating or not sets_on_board.is_empty()
	UITheme.style_button(b_plus3, UITheme.COL_GREEN if sets_on_board.is_empty() else UITheme.COL_PANEL_MID, 16)
	b_plus3.pressed.connect(func():
		var res := run.deal_extra_three()
		if bool(res["ok"]):
			sfx.play("card")
			_refresh_all()
		else:
			sfx.play("nope")
			_show_toast(str(res["msg"]))
	)
	act_hb.add_child(b_plus3)

	var b_hint := Button.new()
	b_hint.text = "Hint"
	b_hint.custom_minimum_size = Vector2(90, 48)
	b_hint.disabled = _is_animating or sets_on_board.is_empty()
	UITheme.style_button(b_hint, UITheme.COL_PURPLE, 16)
	b_hint.pressed.connect(func():
		sfx.play("click")
		if not sets_on_board.is_empty():
			_hint_indices = [sets_on_board[0][0], sets_on_board[0][1]]
			_refresh_stage()
	)
	act_hb.add_child(b_hint)

func _on_board_card_tapped(idx: int) -> void:
	if _is_animating:
		return
	sfx.play("card", 1.05, 8)
	_hint_indices.clear()
	if _selected_indices.has(idx):
		_selected_indices.erase(idx)
	else:
		if _selected_indices.size() >= 5:
			_selected_indices.pop_front()
		_selected_indices.append(idx)
	for i in range(_board_views.size()):
		_board_views[i].set_selected_state(_selected_indices.has(i))
	_refresh_live_hand_preview()
	_refresh_stage()

func _on_discard_pressed() -> void:
	if _is_animating:
		return
	var res := run.discard_selected(_selected_indices)
	if bool(res["ok"]):
		sfx.play("discard", 1.0, 12)
		_selected_indices.clear()
		_hint_indices.clear()
		if int(res.get("purple_tarots", 0)) > 0:
			_show_toast("Purple Seal: +Tarot!")
		_refresh_all()
	else:
		sfx.play("nope")
		_show_toast(str(res["msg"]))

func _on_play_set_pressed() -> void:
	if _is_animating:
		return
	var res := run.play_selected(_selected_indices)
	if not bool(res["ok"]):
		sfx.play("nope")
		_show_toast(str(res["msg"]))
		return

	_is_animating = true
	var spd := float(settings.get("speed", 1))
	var step_dt := 0.30 / spd
	var events: Array = res.get("events", [])

	for ev in events:
		var etype := str(ev.get("type", ""))
		match etype:
			"base":
				_hud_hand_name.text = "%s (Lv.%d)" % [ev["hand_name"], int(ev["level"])]
				_hud_chips.text = UITheme.format_num(float(ev["chips"]))
				_hud_mult.text = UITheme.format_num(float(ev["mult"]))
				sfx.play("set_hit", 1.0, 18)
			"card":
				var bi := int(ev.get("board_idx", -1))
				if bi >= 0 and bi < _board_views.size():
					_board_views[bi].trigger_pop(1.0)
					_spawn_popup(_board_views[bi].global_position + Vector2(36, -12), str(ev["text"]), UITheme.COL_CHIPS)
				_hud_chips.text = UITheme.format_num(float(ev["chips"]))
				_hud_mult.text = UITheme.format_num(float(ev["mult"]))
				sfx.play("chip", 1.15 if bool(ev.get("is_retrigger", false)) else 1.0, 10)
			"held_card":
				var bi2 := int(ev.get("board_idx", -1))
				if bi2 >= 0 and bi2 < _board_views.size():
					_board_views[bi2].trigger_pop(-1.0)
					_spawn_popup(_board_views[bi2].global_position + Vector2(36, -12), str(ev["text"]), UITheme.COL_MULT)
				_hud_mult.text = UITheme.format_num(float(ev["mult"]))
				sfx.play("xmult", 1.0, 15)
			"joker":
				var ji := int(ev.get("joker_idx", -1))
				if ji >= 0 and ji < _joker_views.size():
					_joker_views[ji].trigger_pop(1.0)
					_spawn_popup(_joker_views[ji].global_position + Vector2(36, 40), str(ev["text"]), UITheme.COL_MULT)
				_hud_chips.text = UITheme.format_num(float(ev["chips"]))
				_hud_mult.text = UITheme.format_num(float(ev["mult"]))
				sfx.play("mult" if not str(ev["text"]).contains("X") else "xmult", 1.05, 14)
			"plasma_balance":
				_hud_chips.text = UITheme.format_num(float(ev["chips"]))
				_hud_mult.text = UITheme.format_num(float(ev["mult"]))
				sfx.play("special", 1.2, 20)
				_show_toast("PLASMA BALANCED!")
			"shatter":
				var bi3 := int(ev.get("board_idx", -1))
				if bi3 >= 0 and bi3 < _board_views.size():
					_spawn_popup(_board_views[bi3].global_position + Vector2(20, 10), "SHATTER!", UITheme.COL_MULT)
				sfx.play("shatter", 1.0, 25)
			"boss", "joker_note":
				_show_toast(str(ev.get("text", "")))
		await get_tree().create_timer(step_dt).timeout

	_hud_round_score.text = UITheme.format_num(run.round_score)
	_hud_progress.value = minf(run.round_score, run.blind_target)
	if bool(res.get("won", false)):
		sfx.play("win", 1.0, 35)
		await get_tree().create_timer(0.45 / spd).timeout

	_is_animating = false
	_selected_indices.clear()
	_hint_indices.clear()
	_refresh_all()

func _spawn_popup(pos: Vector2, txt: String, col: Color) -> void:
	var lbl := UITheme.make_label(txt, 17, col, HORIZONTAL_ALIGNMENT_CENTER)
	lbl.position = pos
	_popup_layer.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 38.0, 0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(lbl.queue_free)

func _build_cashout_stage() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(center)

	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(480, 360)
	pc.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD, 16, 3, 18))
	center.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)

	vb.add_child(UITheme.make_label("BLIND DEFEATED!", 28, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var items: Array = run.pending_cashout.get("items", [])
	for it in items:
		var hb := HBoxContainer.new()
		var l1 := UITheme.make_label(str(it["label"]), 18, UITheme.COL_TEXT)
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l2 := UITheme.make_label("+$%d" % int(it["amount"]), 18, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		hb.add_child(l1)
		hb.add_child(l2)
		vb.add_child(hb)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	var tot := int(run.pending_cashout.get("total", 0))
	var b_cash := Button.new()
	b_cash.text = "CASH OUT: $%d" % tot
	b_cash.custom_minimum_size = Vector2(0, 54)
	UITheme.style_button(b_cash, UITheme.COL_GOLD, 22)
	b_cash.pressed.connect(func():
		sfx.play("coin", 1.0, 20)
		run.collect_cashout()
		_refresh_all()
	)
	vb.add_child(b_cash)

func _build_shop_stage() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_stage.add_child(margin)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	margin.add_child(vb)

	# Top Shop Row: Controls + Framed Shop Cards Shelf
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_theme_constant_override("separation", 24)
	vb.add_child(top_hb)

	var ctrl_vb := VBoxContainer.new()
	ctrl_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_vb.add_theme_constant_override("separation", 14)
	top_hb.add_child(ctrl_vb)

	var b_next := Button.new()
	b_next.text = "Next Round"
	b_next.custom_minimum_size = Vector2(196, 66)
	UITheme.style_button(b_next, UITheme.COL_MULT, 20)
	b_next.pressed.connect(func():
		sfx.play("click")
		run.leave_shop()
		_inspect_bar.visible = false
		_refresh_all()
	)
	ctrl_vb.add_child(b_next)

	var rr_cost := 0 if run.free_rerolls_left > 0 else run.reroll_cost
	_shop_reroll_btn = Button.new()
	_shop_reroll_btn.text = "Reroll ($%d)" % rr_cost
	_shop_reroll_btn.custom_minimum_size = Vector2(196, 56)
	_shop_reroll_btn.disabled = not run.can_afford(rr_cost)
	UITheme.style_button(_shop_reroll_btn, UITheme.COL_GREEN, 18)
	_shop_reroll_btn.pressed.connect(func():
		var res := run.reroll_shop()
		if bool(res["ok"]):
			sfx.play("pack")
			_refresh_all()
		else:
			sfx.play("nope")
			_show_toast(str(res["msg"]))
	)
	ctrl_vb.add_child(_shop_reroll_btn)

	var cards_panel := PanelContainer.new()
	cards_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.09, 0.14, 0.62), Color(0.32, 0.36, 0.48, 0.75), 14, 2, 14))
	top_hb.add_child(cards_panel)

	var cards_vb := VBoxContainer.new()
	cards_vb.add_theme_constant_override("separation", 18)
	cards_panel.add_child(cards_vb)
	cards_vb.add_child(UITheme.make_label("SHOP CARDS", 11, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var items_hb := HBoxContainer.new()
	items_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	items_hb.add_theme_constant_override("separation", 26)
	cards_vb.add_child(items_hb)

	for i in range(run.shop_items.size()):
		var item := run.shop_items[i]
		if bool(item.get("sold", false)):
			var sold_lbl := UITheme.make_label("SOLD", 16, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
			sold_lbl.custom_minimum_size = Vector2(112, 152)
			items_hb.add_child(sold_lbl)
			continue
		var cv := CardView.new()
		cv.locked_badge = bool(item.get("locked", false))
		if item["kind"] == "joker":
			cv.setup_joker(item, false, Vector2(112, 152), int(item["cost"]))
		else:
			cv.setup_consumable(item, Vector2(112, 152), int(item["cost"]))
		var idx := i
		cv.card_pressed.connect(func(_v): _inspect_shop_item(idx))
		items_hb.add_child(cv)

	# Bottom Shop Row: Framed Voucher Shelf + Framed Booster Packs Shelf
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override("separation", 24)
	vb.add_child(bot_hb)

	var v_panel := PanelContainer.new()
	v_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_panel.size_flags_stretch_ratio = 1.0
	v_panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.09, 0.14, 0.62), Color(0.68, 0.56, 0.24, 0.72), 14, 2, 14))
	bot_hb.add_child(v_panel)

	var v_vb := VBoxContainer.new()
	v_vb.add_theme_constant_override("separation", 18)
	v_panel.add_child(v_vb)
	v_vb.add_child(UITheme.make_label("ANTE VOUCHER", 11, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var v_hb := HBoxContainer.new()
	v_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	v_vb.add_child(v_hb)

	if run.shop_voucher_id != "":
		var vdef := GameData.get_voucher(run.shop_voucher_id)
		var vcost := run._apply_discount(int(vdef["cost"]))
		var vcv := CardView.new()
		vcv.setup_voucher(vdef, vcost, Vector2(122, 156))
		vcv.card_pressed.connect(func(_v):
			sfx.play("click")
			var txt := "[b][color=#ffd43b]%s[/color][/b] — %s" % [vdef["name"], str(vdef["desc"])]
			var cb_v := func():
				var res := run.buy_voucher()
				if bool(res["ok"]):
					sfx.play("win", 1.1, 20)
					_inspect_bar.visible = false
					_refresh_all()
				else:
					sfx.play("nope")
					_show_toast(str(res["msg"]))
			_show_inspect(txt, [{"label": "Buy $%d" % vcost, "color": UITheme.COL_GOLD, "cb": cb_v}])
		)
		v_hb.add_child(vcv)
	else:
		var red_lbl := UITheme.make_label("REDEEMED", 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		red_lbl.custom_minimum_size = Vector2(122, 156)
		v_hb.add_child(red_lbl)

	var p_panel := PanelContainer.new()
	p_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_panel.size_flags_stretch_ratio = 1.6
	p_panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.09, 0.14, 0.62), Color(0.30, 0.52, 0.78, 0.72), 14, 2, 14))
	bot_hb.add_child(p_panel)

	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 18)
	p_panel.add_child(p_vb)
	p_vb.add_child(UITheme.make_label("BOOSTER PACKS", 11, Color(0.55, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER))

	var packs_hb := HBoxContainer.new()
	packs_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	packs_hb.add_theme_constant_override("separation", 32)
	p_vb.add_child(packs_hb)

	for i in range(run.shop_packs.size()):
		var pk := run.shop_packs[i]
		if bool(pk.get("opened", false)):
			continue
		var pdef := GameData.get_pack(str(pk["id"]))
		var pcv := CardView.new()
		pcv.setup_pack(pdef, int(pk["cost"]), Vector2(122, 156))
		var idx := i
		pcv.card_pressed.connect(func(_v):
			sfx.play("click")
			var txt := "[b][color=#4cb4ff]%s[/color][/b] — %s" % [pdef["name"], str(pdef["desc"])]
			var cb_pk := func():
				var res := run.buy_pack(idx)
				if bool(res["ok"]):
					sfx.play("pack", 1.0, 20)
					_inspect_bar.visible = false
					_refresh_all()
				else:
					sfx.play("nope")
					_show_toast(str(res["msg"]))
			_show_inspect(txt, [{"label": "Open $%d" % int(pk["cost"]), "color": UITheme.COL_CHIPS, "cb": cb_pk}])
		)
		packs_hb.add_child(pcv)

func _inspect_shop_item(idx: int) -> void:
	sfx.play("click")
	var item := run.shop_items[idx]
	var cost := int(item["cost"])
	var is_locked := bool(item.get("locked", false))
	var name_s := ""
	var desc_s := ""
	if item["kind"] == "joker":
		var jdef := GameData.get_joker(str(item["id"]))
		name_s = str(jdef["name"])
		desc_s = UITheme.highlight_desc(str(jdef["desc"]))
	else:
		var cid := str(item["id"])
		var cdef := GameData.get_consumable(cid)
		name_s = str(cdef["name"])
		desc_s = _fool_desc(cid, str(cdef["desc"]))
	var txt := "[b][color=#ffd43b]%s[/color][/b] — %s" % [name_s, desc_s]
	var btns: Array = []
	var cb_buy := func():
		var res := run.buy_shop_item(idx)
		if bool(res["ok"]):
			sfx.play("coin", 1.0, 15)
			_inspect_bar.visible = false
			_refresh_all()
		else:
			sfx.play("nope")
			_show_toast(str(res["msg"]))
	btns.append({"label": "Buy $%d" % cost, "color": UITheme.COL_GREEN, "cb": cb_buy})
	if run.can_buy_and_use(item):
		var cb_bu := func():
			var res := run.buy_and_use_shop_item(idx)
			if bool(res.get("ok", false)):
				sfx.play("special", 1.1, 20)
				_inspect_bar.visible = false
				_show_toast(str(res["msg"]))
				_refresh_all()
			else:
				sfx.play("nope")
				_show_toast(str(res["msg"]))
		btns.append({"label": "Buy & Use", "w": 100, "color": UITheme.COL_CHIPS, "cb": cb_bu})
	var cb_lock := func():
		var lres := run.toggle_lock_shop_item(idx)
		if bool(lres.get("ok", false)):
			sfx.play("chip", 1.15 if bool(lres.get("locked", false)) else 0.85, 14)
			_show_toast(str(lres["msg"]))
			_refresh_stage()
			_inspect_shop_item(idx)
	btns.append({"label": "Unlock" if is_locked else "Lock", "w": 84, "color": UITheme.COL_ORANGE if is_locked else Color(0.16, 0.56, 0.76), "cb": cb_lock})
	_show_inspect(txt, btns)

func _build_pack_stage() -> void:
	_pack_sample_views.clear()
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	_stage.add_child(vb)

	vb.add_child(UITheme.make_label("%s — Pick %d" % [run.active_pack.get("name", "Booster Pack"), run.pack_picks_left], 24, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var ddef := GameData.get_deck(run.deck_id)
	var cb := bool(settings.get("colorblind", false))

	if not run.pack_sample_cards.is_empty():
		vb.add_child(UITheme.make_label("Drawn Deck Cards (tap to select / reorder for Death):", 13, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		var shb := HBoxContainer.new()
		shb.alignment = BoxContainer.ALIGNMENT_CENTER
		shb.add_theme_constant_override("separation", 10)
		vb.add_child(shb)
		for i in range(run.pack_sample_cards.size()):
			var sc: CardModel = run.pack_sample_cards[i]
			var scv := CardView.new()
			scv.setup_playing(sc, ddef["color"], ddef["accent"], Vector2(80, 110), run.deck_id, cb)
			scv.set_selected_state(_pack_selected_sample.has(i))
			var sidx := i
			scv.card_pressed.connect(func(_v): _on_pack_sample_tapped(sidx))
			shb.add_child(scv)
			_pack_sample_views.append(scv)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	for i in range(run.pack_choices.size()):
		var ch := run.pack_choices[i]
		if bool(ch.get("picked", false)):
			continue
		var cv := CardView.new()
		if ch["kind"] == "joker":
			cv.setup_joker(ch, false, Vector2(96, 130))
		elif ch["kind"] == "playing":
			cv.setup_playing(ch["card"], ddef["color"], ddef["accent"], Vector2(96, 130), run.deck_id, cb)
		else:
			cv.setup_consumable(ch, Vector2(96, 130))
		var idx := i
		cv.card_pressed.connect(func(_v): _inspect_pack_choice(idx))
		hb.add_child(cv)

	var b_skip := Button.new()
	b_skip.text = "Skip Pack"
	b_skip.custom_minimum_size = Vector2(160, 44)
	b_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(b_skip, UITheme.COL_MULT, 17)
	b_skip.pressed.connect(func():
		sfx.play("click")
		_pack_selected_sample.clear()
		run.skip_pack()
		_inspect_bar.visible = false
		_refresh_all()
	)
	vb.add_child(b_skip)

func _on_pack_sample_tapped(idx: int) -> void:
	sfx.play("card", 1.1, 8)
	if _pack_selected_sample.has(idx):
		_pack_selected_sample.erase(idx)
	else:
		if _pack_selected_sample.size() >= 3:
			_pack_selected_sample.pop_front()
		_pack_selected_sample.append(idx)
	for i in range(_pack_sample_views.size()):
		_pack_sample_views[i].set_selected_state(_pack_selected_sample.has(i))
	if _pack_selected_sample.has(idx):
		var c: CardModel = run.pack_sample_cards[idx]
		var btns: Array = []
		if idx > 0:
			var cb_l := func():
				run.move_pack_sample_card(idx, -1)
				_pack_selected_sample = [idx - 1]
				_refresh_stage()
				_on_pack_sample_tapped(idx - 1)
			btns.append({"label": "<", "w": 42, "color": UITheme.COL_PANEL_MID, "cb": cb_l})
		if idx < run.pack_sample_cards.size() - 1:
			var cb_r := func():
				run.move_pack_sample_card(idx, 1)
				_pack_selected_sample = [idx + 1]
				_refresh_stage()
				_on_pack_sample_tapped(idx + 1)
			btns.append({"label": ">", "w": 42, "color": UITheme.COL_PANEL_MID, "cb": cb_r})
		_show_inspect("[b]%s[/b]" % c.short_name(), btns)

func _inspect_pack_choice(idx: int) -> void:
	sfx.play("click")
	var ch := run.pack_choices[idx]
	var txt := ""
	var btns: Array = []
	if ch["kind"] == "joker":
		var jd := GameData.get_joker(str(ch["id"]))
		txt = "[b][color=#ffd43b]%s[/color][/b] — %s" % [jd["name"], UITheme.highlight_desc(str(jd["desc"]))]
		var cb_pick := func():
			var res := run.pick_pack_choice(idx)
			if bool(res["ok"]):
				sfx.play("special", 1.0, 18)
				_inspect_bar.visible = false
				_show_toast(str(res["msg"]))
				_refresh_all()
			else:
				sfx.play("nope")
				_show_toast(str(res["msg"]))
		btns.append({"label": "Select", "color": UITheme.COL_GREEN, "cb": cb_pick})
	elif ch["kind"] == "playing":
		var c: CardModel = ch["card"]
		txt = "[b]%s[/b] (%s)" % [c.short_name(), GameData.ENHANCEMENTS[c.enhancement]["name"]]
		var cb_pick2 := func():
			var res := run.pick_pack_choice(idx)
			if bool(res["ok"]):
				sfx.play("special", 1.0, 18)
				_inspect_bar.visible = false
				_show_toast(str(res["msg"]))
				_refresh_all()
			else:
				sfx.play("nope")
				_show_toast(str(res["msg"]))
		btns.append({"label": "Add to Deck", "w": 115, "color": UITheme.COL_GREEN, "cb": cb_pick2})
	else:
		var cid := str(ch["id"])
		var cd := GameData.get_consumable(cid)
		txt = "[b][color=#b197fc]%s[/color][/b] — %s" % [cd["name"], _fool_desc(cid, str(cd["desc"]))]
		var cb_use_now := func():
			var res := run.use_pack_consumable_now(idx, _pack_selected_sample)
			if bool(res["ok"]):
				sfx.play("special", 1.1, 20)
				_pack_selected_sample.clear()
				_inspect_bar.visible = false
				_show_toast(str(res["msg"]))
				_refresh_all()
			else:
				sfx.play("nope")
				_show_toast(str(res["msg"]))
		btns.append({"label": "Use Now", "w": 96, "color": UITheme.COL_CHIPS, "cb": cb_use_now})
		if int(cd.get("min_sel", 0)) > 0:
			var cb_keep := func():
				var res := run.pick_pack_choice(idx)
				if bool(res["ok"]):
					sfx.play("coin", 1.0, 12)
					_inspect_bar.visible = false
					_show_toast(str(res["msg"]))
					_refresh_all()
				else:
					sfx.play("nope")
					_show_toast(str(res["msg"]))
			btns.append({"label": "Keep", "w": 78, "color": UITheme.COL_GREEN, "cb": cb_keep})
	_show_inspect(txt, btns)

func _show_end_modal(is_victory: bool) -> void:
	if run.best_hand_score > float(profile.get("best_score", 0.0)):
		profile["best_score"] = run.best_hand_score
	if run.ante > int(profile.get("best_ante", 1)):
		profile["best_ante"] = run.ante
	if is_victory:
		RunState.record_deck_stake_win(profile, run.deck_id, run.stake_idx)
	RunState.save_profile(profile)
	modals.show_end_screen(
		run,
		is_victory,
		func():
			run.continue_endless()
			_refresh_all(),
		func():
			_on_start_new_run(),
		func():
			_show_title()
	)
