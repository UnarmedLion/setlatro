class_name CardView
extends Control

signal card_pressed(view: CardView)

var mode: String = "playing" # playing, joker, consumable, pack, voucher, deck_back
var payload: Variant = null
var deck_id_style: String = "red"
var deck_back_color: Color = Color(0.84, 0.22, 0.24)
var deck_accent_color: Color = Color(1.0, 0.48, 0.42)
var deck_stake_sticker: int = -1
var deck_wins_badge: String = ""
var colorblind_mode: bool = false
var selected: bool = false
var hint_glow: bool = false
var disabled_mark: bool = false
var locked_badge: bool = false
var compat_badge: String = "" # "COMPAT" or "INCOMP"
var price_tag: int = -1
var sub_badge: String = ""

var _bob_phase: float = 0.0
var _pulse_scale: float = 1.0
var _pulse_rot: float = 0.0
var _edition: String = "none"

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bob_phase = randf() * TAU

func setup_playing(card: CardModel, back_col: Color = Color(0.84, 0.22, 0.24), accent_col: Color = Color(1.0, 0.48, 0.42), card_size: Vector2 = Vector2(96, 134), p_deck_id: String = "red", p_colorblind: bool = false) -> void:
	mode = "playing"
	payload = card
	deck_id_style = p_deck_id
	deck_back_color = back_col
	deck_accent_color = accent_col
	colorblind_mode = p_colorblind
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	_edition = "none" if card.face_down else card.edition
	material = Shaders.make_edition_material(_edition, _bob_phase)
	queue_redraw()

func setup_deck_back(deck_def: Dictionary, card_size: Vector2 = Vector2(96, 134), highest_stake: int = -1, wins_badge: String = "") -> void:
	mode = "deck_back"
	payload = deck_def
	deck_id_style = str(deck_def.get("id", "red"))
	deck_back_color = deck_def.get("color", Color(0.84, 0.22, 0.24))
	deck_accent_color = deck_def.get("accent", Color(1.0, 0.48, 0.42))
	deck_stake_sticker = highest_stake
	deck_wins_badge = wins_badge
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	material = null
	queue_redraw()

func setup_joker(joker_dict: Dictionary, is_disabled: bool = false, card_size: Vector2 = Vector2(88, 120), cost: int = -1) -> void:
	mode = "joker"
	payload = joker_dict
	disabled_mark = is_disabled
	price_tag = cost
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	_edition = str(joker_dict.get("edition", "none"))
	material = Shaders.make_edition_material(_edition, _bob_phase)
	sub_badge = _compute_joker_live_badge(joker_dict)
	queue_redraw()

func setup_consumable(cons_dict: Dictionary, card_size: Vector2 = Vector2(80, 112), cost: int = -1) -> void:
	mode = "consumable"
	payload = cons_dict
	price_tag = cost
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	_edition = str(cons_dict.get("edition", "none"))
	material = Shaders.make_edition_material(_edition, _bob_phase)
	queue_redraw()

func setup_pack(pack_def: Dictionary, cost: int = -1, card_size: Vector2 = Vector2(102, 132)) -> void:
	mode = "pack"
	payload = pack_def
	price_tag = cost
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	material = null
	queue_redraw()

func setup_voucher(voucher_def: Dictionary, cost: int = -1, card_size: Vector2 = Vector2(102, 132)) -> void:
	mode = "voucher"
	payload = voucher_def
	price_tag = cost
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	material = null
	queue_redraw()

func set_selected_state(v: bool) -> void:
	selected = v
	queue_redraw()

func trigger_pop(rot_dir: float = 1.0) -> void:
	_pulse_scale = 1.18
	_pulse_rot = 0.08 * rot_dir

func _process(delta: float) -> void:
	_bob_phase += delta * 2.2
	var target_scale := 1.08 if selected else 1.0
	_pulse_scale = lerpf(_pulse_scale, target_scale, clampf(delta * 12.0, 0.0, 1.0))
	_pulse_rot = lerpf(_pulse_rot, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	scale = Vector2(_pulse_scale, _pulse_scale)
	rotation = _pulse_rot + sin(_bob_phase) * 0.008

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		emit_signal("card_pressed", self)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	match mode:
		"playing":
			if payload is CardModel:
				CardArt.draw_set_card(self, payload, rect, deck_id_style, deck_back_color, deck_accent_color, colorblind_mode)
		"deck_back":
			CardArt.draw_deck_back(self, rect, deck_id_style, deck_back_color, deck_accent_color)
		"joker":
			if payload is Dictionary:
				var jdef := GameData.get_joker(str(payload.get("id", "joker")))
				CardArt.draw_joker_art(self, rect, jdef, payload)
		"consumable":
			if payload is Dictionary:
				var cdef := GameData.get_consumable(str(payload.get("id", "")))
				CardArt.draw_consumable_art(self, rect, cdef)
		"pack":
			if payload is Dictionary:
				CardArt.draw_pack_art(self, rect, payload)
		"voucher":
			if payload is Dictionary:
				CardArt.draw_voucher_art(self, rect, payload)

	if selected:
		draw_rect(rect.grow(2.0), Color(1.0, 0.84, 0.22), false, 3.5)
	elif hint_glow:
		draw_rect(rect.grow(2.0), Color(0.28, 0.94, 0.62), false, 3.5)
	elif locked_badge:
		draw_rect(rect.grow(2.0), Color(0.32, 0.90, 1.0), false, 3.0)

	if disabled_mark:
		draw_rect(rect, Color(0.1, 0.05, 0.05, 0.55))
		draw_line(rect.position + Vector2(8, 8), rect.end - Vector2(8, 8), Color(0.95, 0.22, 0.22), 3.5)
		draw_line(Vector2(rect.end.x - 8, rect.position.y + 8), Vector2(rect.position.x + 8, rect.end.y - 8), Color(0.95, 0.22, 0.22), 3.5)

	var font := ThemeDB.fallback_font
	if mode == "deck_back":
		if deck_stake_sticker >= 0:
			var scol: Color = GameData.get_stake_def(deck_stake_sticker)["color"]
			var sp := Vector2(size.x - 14, 14)
			draw_circle(sp, 9.0, scol)
			draw_arc(sp, 9.0, 0.0, TAU, 16, UITheme.COL_GOLD, 2.0)
		if deck_wins_badge != "":
			var w_rect := Rect2(4, size.y - 20, 36, 16)
			draw_rect(w_rect, Color(0.06, 0.08, 0.12, 0.88))
			draw_string(font, Vector2(w_rect.position.x, w_rect.position.y + 12), deck_wins_badge, HORIZONTAL_ALIGNMENT_CENTER, w_rect.size.x, 10, UITheme.COL_GOLD)

	if compat_badge != "":
		var is_c := (compat_badge == "COMPAT")
		var ccol := Color(0.36, 0.96, 0.56) if is_c else Color(1.0, 0.42, 0.42)
		var c_rect := Rect2(size.x * 0.5 - 29.0, size.y - 40.0, 58.0, 16.0)
		draw_rect(c_rect, Color(0.06, 0.08, 0.12, 0.92))
		draw_rect(c_rect, ccol, false, 1.4)
		draw_string(font, Vector2(c_rect.position.x, c_rect.position.y + 12), compat_badge, HORIZONTAL_ALIGNMENT_CENTER, c_rect.size.x, 9, ccol)

	if locked_badge:
		var l_rect := Rect2(size.x * 0.5 - 31.0, size.y - 18.0, 62.0, 16.0)
		draw_rect(l_rect, Color(0.05, 0.14, 0.22, 0.96))
		draw_rect(l_rect, Color(0.28, 0.90, 1.0), false, 1.5)
		draw_string(font, Vector2(l_rect.position.x, l_rect.position.y + 12), "LOCKED", HORIZONTAL_ALIGNMENT_CENTER, l_rect.size.x, 9, Color(0.55, 0.96, 1.0))

	if sub_badge != "":
		var b_rect := Rect2(size.x * 0.5 - 28.0, size.y - 40.0, 56.0, 16.0)
		draw_rect(b_rect, Color(0.08, 0.10, 0.14, 0.92))
		draw_string(font, Vector2(b_rect.position.x, b_rect.position.y + 12), sub_badge, HORIZONTAL_ALIGNMENT_CENTER, b_rect.size.x, 10, UITheme.COL_GOLD)

	if price_tag >= 0:
		var p_rect := Rect2(size.x * 0.5 - 22, -18, 44, 20)
		draw_rect(p_rect, Color(0.12, 0.14, 0.18, 0.95))
		draw_rect(p_rect, UITheme.COL_GOLD, false, 1.8)
		draw_string(font, Vector2(p_rect.position.x, p_rect.position.y + 15), "$%d" % price_tag, HORIZONTAL_ALIGNMENT_CENTER, p_rect.size.x, 12, UITheme.COL_GOLD)

static func _compute_joker_live_badge(j: Dictionary) -> String:
	var jid := str(j.get("id", ""))
	var st: Dictionary = j.get("state", {})
	if bool(j.get("perishable", false)):
		return "%d rd" % int(j.get("perishable_left", 0))
	match jid:
		"green_joker", "red_card", "flash_card", "popcorn":
			var m := int(st.get("mult", 20 if jid == "popcorn" else 0))
			return "+%dM" % m if m > 0 else ""
		"wee_joker", "runner":
			var c := int(st.get("chips", 0))
			return "+%dC" % c if c > 0 else ""
		"constellation", "hologram", "lucky_cat", "glass_joker", "vampire", "canio", "yorick", "ramen", "campfire", "fortuna":
			var xm := float(st.get("xmult", 2.0 if jid == "ramen" else 1.0))
			return "X%.2f" % xm if xm > 1.0 else ""
		"loyalty_card":
			var rem := int(st.get("rem", 5))
			return "X4!" if rem <= 1 else "%d left" % rem
		"invisible_joker":
			var rd := int(st.get("rounds", 0))
			return "READY!" if rd >= 2 else "%d/2 rd" % rd
		"rocket":
			return "$%d" % int(st.get("payout", 1))
	return ""
