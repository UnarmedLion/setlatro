class_name CardArt
extends RefCounted

static var _font: Font
static var _sprite_cache: Dictionary = {}

static func _get_font() -> Font:
	if _font == null:
		_font = ThemeDB.fallback_font
	return _font

static func get_sprite(cat: String, id: String) -> Texture2D:
	var key := "%s/%s" % [cat, id]
	if _sprite_cache.has(key):
		return _sprite_cache[key]
	var tex: Texture2D = null
	var path := "res://assets/sprites/%s/%s.webp" % [cat, id]
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var img := Image.new()
			if img.load_webp_from_buffer(bytes) == OK:
				tex = ImageTexture.create_from_image(img)
	_sprite_cache[key] = tex
	return tex

static func _draw_round_border(ctrl: Control, rect: Rect2, col: Color, width: float, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(int(ceil(width)))
	sb.set_corner_radius_all(int(radius))
	ctrl.draw_style_box(sb, rect)

static func _draw_round_fill(ctrl: Control, rect: Rect2, col: Color, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	ctrl.draw_style_box(sb, rect)

static func draw_rounded_box(ctrl: Control, rect: Rect2, bg: Color, border: Color, radius: float = 10.0, border_w: float = 2.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(int(border_w))
	sb.set_corner_radius_all(int(radius))
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	ctrl.draw_style_box(sb, rect)

static func _draw_deco_corners(ctrl: Control, rect: Rect2, col: Color, sz: float = 8.0) -> void:
	var p0 := rect.position + Vector2(4, 4)
	var p1 := Vector2(rect.end.x - 4, rect.position.y + 4)
	var p2 := Vector2(rect.position.x + 4, rect.end.y - 4)
	var p3 := rect.end - Vector2(4, 4)
	ctrl.draw_line(p0, p0 + Vector2(sz, 0), col, 1.5)
	ctrl.draw_line(p0, p0 + Vector2(0, sz), col, 1.5)
	ctrl.draw_line(p1, p1 + Vector2(-sz, 0), col, 1.5)
	ctrl.draw_line(p1, p1 + Vector2(0, sz), col, 1.5)
	ctrl.draw_line(p2, p2 + Vector2(sz, 0), col, 1.5)
	ctrl.draw_line(p2, p2 + Vector2(0, -sz), col, 1.5)
	ctrl.draw_line(p3, p3 + Vector2(-sz, 0), col, 1.5)
	ctrl.draw_line(p3, p3 + Vector2(0, -sz), col, 1.5)

static func _draw_star(ctrl: Control, c: Vector2, outer_r: float, inner_r: float, points: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(points * 2):
		var r := outer_r if i % 2 == 0 else inner_r
		var a := -PI * 0.5 + float(i) * PI / float(points)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	ctrl.draw_colored_polygon(pts, col)

static func draw_deck_back(ctrl: Control, rect: Rect2, deck_id: String, back_col: Color, accent_col: Color) -> void:
	var tex := get_sprite("decks", deck_id)
	if tex != null:
		ctrl.draw_texture_rect(tex, rect, false)
		_draw_round_border(ctrl, rect, accent_col * Color(1, 1, 1, 0.72), 1.8, 10.0)
		return
	draw_rounded_box(ctrl, rect, Color(0.95, 0.92, 0.85), Color(0.86, 0.72, 0.30), 10.0, 2.2)
	var inner := rect.grow(-4.0)
	var inner_sb := StyleBoxFlat.new()
	inner_sb.bg_color = back_col.darkened(0.10)
	inner_sb.border_color = accent_col
	inner_sb.set_border_width_all(2)
	inner_sb.set_corner_radius_all(7)
	ctrl.draw_style_box(inner_sb, inner)
	_draw_deco_corners(ctrl, inner, Color(0.98, 0.84, 0.36, 0.78), 7.0)

	var c := rect.get_center()
	var r := minf(inner.size.x, inner.size.y) * 0.28

	match deck_id:
		"red", "gilded":
			for k in range(8):
				var a := float(k) * TAU / 8.0
				ctrl.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 1.15, Color(1.0, 0.86, 0.40, 0.35), 1.5)
			var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.78, 0), c + Vector2(0, r), c + Vector2(-r * 0.78, 0)])
			ctrl.draw_colored_polygon(diamond, accent_col)
			_draw_star(ctrl, c, r * 0.48, r * 0.22, 4, Color(1.0, 0.94, 0.65))
		"blue", "nebula":
			_draw_star(ctrl, c, r * 1.05, r * 0.42, 8, accent_col)
			ctrl.draw_arc(c, r * 1.18, 0.0, TAU, 24, Color(0.95, 0.90, 0.58, 0.55), 1.6)
			ctrl.draw_circle(c, r * 0.28, back_col.darkened(0.35))
		"plasma", "anaglyph":
			ctrl.draw_circle(c + Vector2(-r * 0.18, 0), r * 0.68, Color(0.96, 0.28, 0.42, 0.75))
			ctrl.draw_circle(c + Vector2(r * 0.18, 0), r * 0.68, Color(0.24, 0.88, 0.96, 0.75))
			ctrl.draw_arc(c, r * 0.95, 0.0, TAU, 24, Color.WHITE, 1.5)
		"ghost":
			ctrl.draw_arc(c, r * 0.75, 0.3, PI * 1.7, 18, Color(0.76, 0.98, 1.0), 3.0)
			_draw_star(ctrl, c + Vector2(r * 0.25, -r * 0.25), r * 0.32, r * 0.14, 4, Color(1.0, 0.95, 0.70))
		"magic", "chromatic":
			for i in range(3):
				var off := Vector2((i - 1) * r * 0.48, 0)
				ctrl.draw_circle(c + off, r * 0.32, GameData.SET_INK_COLORS[i])
			ctrl.draw_arc(c, r * 1.02, 0.0, TAU, 24, accent_col, 1.8)
		_:
			var diamond2 := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
			ctrl.draw_colored_polygon(diamond2, accent_col)
			var inner_d := PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.44, 0), c + Vector2(0, r * 0.55), c + Vector2(-r * 0.44, 0)])
			ctrl.draw_colored_polygon(inner_d, back_col.darkened(0.28))

static func draw_set_card(ctrl: Control, card: CardModel, rect: Rect2, deck_id: String, back_col: Color, accent_col: Color, colorblind: bool = false) -> void:
	if card.face_down:
		draw_deck_back(ctrl, rect, deck_id, back_col, accent_col)
		return

	var bg := Color(0.97, 0.96, 0.93)
	var border := Color(0.76, 0.74, 0.70)
	match card.enhancement:
		"bonus":
			bg = Color(0.90, 0.96, 1.0)
			border = Color(0.22, 0.58, 0.96)
		"mult":
			bg = Color(1.0, 0.92, 0.92)
			border = Color(0.92, 0.28, 0.28)
		"wild":
			bg = Color(0.96, 0.92, 1.0)
			border = Color(0.76, 0.36, 0.96)
		"glass":
			bg = Color(0.88, 0.96, 1.0, 0.90)
			border = Color(0.55, 0.86, 0.98)
		"steel":
			bg = Color(0.82, 0.85, 0.90)
			border = Color(0.45, 0.50, 0.58)
		"stone":
			bg = Color(0.54, 0.54, 0.58)
			border = Color(0.32, 0.32, 0.36)
		"gold":
			bg = Color(0.99, 0.92, 0.64)
			border = Color(0.86, 0.62, 0.12)
		"lucky":
			bg = Color(0.90, 0.98, 0.92)
			border = Color(0.24, 0.76, 0.42)

	draw_rounded_box(ctrl, rect, bg, border, 10.0, 2.6 if card.enhancement != "none" else 2.0)

	# Subtle enhancement backdrop effects BEHIND Set shapes so symbols stay 100% readable
	if card.enhancement == "glass":
		ctrl.draw_line(rect.position + Vector2(8, 18), rect.position + Vector2(rect.size.x - 16, 36), Color(1, 1, 1, 0.48), 2.0)
		ctrl.draw_line(rect.position + Vector2(16, rect.size.y - 26), rect.position + Vector2(rect.size.x - 8, rect.size.y - 44), Color(1, 1, 1, 0.38), 1.8)
	elif card.enhancement == "steel":
		for pt in [Vector2(8, 8), Vector2(rect.size.x - 8, 8), Vector2(8, rect.size.y - 8), Vector2(rect.size.x - 8, rect.size.y - 8)]:
			ctrl.draw_circle(rect.position + pt, 2.2, Color(0.36, 0.42, 0.48))
	elif card.enhancement == "gold":
		_draw_deco_corners(ctrl, rect, Color(0.86, 0.62, 0.10, 0.65), 7.0)

	var font := _get_font()
	if card.enhancement == "stone":
		var c := rect.get_center()
		ctrl.draw_line(rect.position + Vector2(14, 18), c + Vector2(-4, 4), Color(0.36, 0.36, 0.40), 2.0)
		ctrl.draw_line(c + Vector2(-4, 4), rect.position + Vector2(rect.size.x - 16, rect.size.y - 22), Color(0.36, 0.36, 0.40), 2.0)
		ctrl.draw_string(font, Vector2(rect.position.x, c.y + 6), "STONE", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, Color(0.94, 0.94, 0.96))
		ctrl.draw_string(font, Vector2(rect.position.x, c.y + 24), "+50", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color(0.55, 0.82, 1.0))
	else:
		_draw_set_symbols(ctrl, card, rect, bg)

	if colorblind and card.enhancement != "stone":
		var letters := ["R", "G", "P"]
		var badge_pos := rect.position + Vector2(7, 6)
		ctrl.draw_circle(badge_pos + Vector2(8, 8), 8.5, GameData.SET_INK_COLORS[card.color])
		ctrl.draw_string(font, badge_pos + Vector2(0, 13), letters[card.color], HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color.WHITE)

	if card.enhancement != "none" and card.enhancement != "stone":
		var tag := card.enhancement.to_upper()
		ctrl.draw_string(font, Vector2(rect.position.x + 6, rect.end.y - 6), tag, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 12, 10, border.darkened(0.25))

	if card.bonus_chips > 0:
		ctrl.draw_string(font, Vector2(rect.position.x, rect.end.y - 6), "+%d" % card.bonus_chips, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 6, 11, UITheme.COL_CHIPS.darkened(0.15))

	if card.seal != "none":
		var scol: Color = GameData.SEALS[card.seal]["color"]
		var sp := Vector2(rect.end.x - 14, rect.position.y + 14)
		ctrl.draw_circle(sp, 8.0, scol)
		ctrl.draw_arc(sp, 8.0, 0.0, TAU, 16, Color.WHITE, 1.5)

	if card.debuffed:
		ctrl.draw_rect(rect, Color(0.15, 0.05, 0.05, 0.45))
		ctrl.draw_line(rect.position + Vector2(10, 10), rect.end - Vector2(10, 10), Color(0.95, 0.22, 0.22, 0.90), 4.0)
		ctrl.draw_line(Vector2(rect.end.x - 10, rect.position.y + 10), Vector2(rect.position.x + 10, rect.end.y - 10), Color(0.95, 0.22, 0.22, 0.90), 4.0)

static func _draw_set_symbols(ctrl: Control, card: CardModel, rect: Rect2, card_bg: Color) -> void:
	var ink: Color = GameData.SET_INK_COLORS[card.color]
	if card.enhancement == "wild":
		ink = Color(0.56, 0.24, 0.86)
	var cnt := card.count
	var cx := rect.get_center().x
	var cy := rect.get_center().y
	var sym_w := rect.size.x * 0.56
	var sym_h := rect.size.y * 0.19
	var spacing := sym_h * 1.32

	var start_y := cy - (float(cnt - 1) * spacing) * 0.5
	for i in range(cnt):
		var center := Vector2(cx, start_y + float(i) * spacing)
		var poly := _make_shape_poly(card.shape, center, sym_w * 0.5, sym_h * 0.5)
		match card.shading:
			0:
				ctrl.draw_colored_polygon(poly, ink)
			1:
				ctrl.draw_colored_polygon(poly, card_bg)
				_draw_striped_poly(ctrl, poly, ink, 2.0, 4.5)
			2:
				ctrl.draw_colored_polygon(poly, card_bg)
		var closed := poly.duplicate()
		closed.append(poly[0])
		ctrl.draw_polyline(closed, ink, 2.4, true)

static func _make_shape_poly(shape: int, c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if shape == 0:
		pts.append(c + Vector2(0, -ry))
		pts.append(c + Vector2(rx, 0))
		pts.append(c + Vector2(0, ry))
		pts.append(c + Vector2(-rx, 0))
		return pts
	elif shape == 1:
		var flat := rx * 0.42
		var segs := 10
		for i in range(segs + 1):
			var a := -PI * 0.5 + PI * float(i) / float(segs)
			pts.append(c + Vector2(flat + cos(a) * (rx - flat), sin(a) * ry))
		for i in range(segs + 1):
			var a := PI * 0.5 + PI * float(i) / float(segs)
			pts.append(c + Vector2(-flat + cos(a) * (rx - flat), sin(a) * ry))
		return pts
	else:
		var top_pts := [
			Vector2(-0.92, 0.25), Vector2(-0.85, -0.55), Vector2(-0.45, -0.95),
			Vector2(0.05, -0.65), Vector2(0.45, -0.45), Vector2(0.88, -0.85),
			Vector2(0.95, -0.20)
		]
		var bot_pts := [
			Vector2(0.85, 0.55), Vector2(0.45, 0.95), Vector2(-0.05, 0.65),
			Vector2(-0.45, 0.45), Vector2(-0.88, 0.85)
		]
		for p in top_pts:
			pts.append(c + Vector2(p.x * rx, p.y * ry))
		for p in bot_pts:
			pts.append(c + Vector2(p.x * rx, p.y * ry))
		return pts

static func _draw_striped_poly(ctrl: Control, poly: PackedVector2Array, col: Color, line_w: float, step: float) -> void:
	var min_x := 1e9
	var max_x := -1e9
	for p in poly:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
	var x := min_x + step * 0.6
	while x < max_x:
		var ys: Array[float] = []
		var n := poly.size()
		for i in range(n):
			var a := poly[i]
			var b := poly[(i + 1) % n]
			if (a.x <= x and b.x > x) or (b.x <= x and a.x > x):
				var t := (x - a.x) / (b.x - a.x)
				ys.append(lerpf(a.y, b.y, t))
		ys.sort()
		var idx := 0
		while idx + 1 < ys.size():
			ctrl.draw_line(Vector2(x, ys[idx]), Vector2(x, ys[idx + 1]), col, line_w)
			idx += 2
		x += step

static func draw_joker_art(ctrl: Control, rect: Rect2, jdef: Dictionary, jdata: Dictionary) -> void:
	if bool(jdata.get("face_down", false)):
		draw_deck_back(ctrl, rect, "red", Color(0.24, 0.16, 0.34), Color(0.76, 0.50, 0.98))
		return
	var rar := str(jdef.get("rarity", "Common"))
	var rcol: Color = GameData.RARITY_COLORS.get(rar, Color(0.18, 0.56, 0.96))
	var jid := str(jdef.get("id", "joker"))
	var font := _get_font()
	var jname := str(jdef.get("name", "Joker"))
	if jname.length() > 13:
		jname = jname.substr(0, 12) + "."

	# Cohesive 1920s Art Deco Ivory-Parchment + Gold-Pinstripe Joker Frame
	_draw_round_fill(ctrl, rect, Color(0.95, 0.92, 0.84), 10.0)
	_draw_round_border(ctrl, rect, rcol, 3.0, 10.0)
	_draw_round_border(ctrl, rect.grow(-3.0), Color(0.84, 0.68, 0.30, 0.55), 1.0, 8.0)

	var is_mini := rect.size.y < 88.0
	var art := Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 20)) if is_mini else Rect2(rect.position + Vector2(6, 18), rect.size - Vector2(12, 40))

	var tex := get_sprite("jokers", jid)
	if tex != null:
		ctrl.draw_texture_rect(tex, art, false)
		_draw_round_border(ctrl, art, Color(0.84, 0.68, 0.30, 0.78), 1.3, 6.0)
		if not is_mini:
			ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.position.y + 14), rar.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 9, rcol.darkened(0.15))
		ctrl.draw_string(font, Vector2(rect.position.x + 3, rect.end.y - (5 if is_mini else 8)), jname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6, 9 if is_mini else 11, Color(0.10, 0.12, 0.16))
		return

	draw_rounded_box(ctrl, art, Color(0.11, 0.13, 0.18), Color(0.88, 0.72, 0.28), 7.0, 1.6)
	_draw_deco_corners(ctrl, art, Color(0.96, 0.82, 0.36, 0.80), 6.0)

	var c := art.get_center()
	var r := minf(art.size.x, art.size.y) * 0.30

	# Art Deco sunburst rays behind emblem
	for k in range(8):
		var a := float(k) * TAU / 8.0
		ctrl.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 1.15, rcol * Color(1, 1, 1, 0.26), 1.4)

	# Thematic Art Deco emblem based on Joker archetype
	if jid in ["blueprint", "brainstorm"]:
		var col_b := Color(0.20, 0.58, 0.98) if jid == "blueprint" else Color(0.94, 0.32, 0.42)
		ctrl.draw_rect(Rect2(c - Vector2(r * 0.7, r * 0.8), Vector2(r * 1.4, r * 1.6)), col_b)
		ctrl.draw_rect(Rect2(c - Vector2(r * 0.45, r * 0.55), Vector2(r * 0.9, r * 1.1)), Color(0.96, 0.94, 0.88), false, 1.6)
	elif jid in ["crimson_joker", "emerald_joker", "violet_joker"]:
		var idx := 0 if jid == "crimson_joker" else (1 if jid == "emerald_joker" else 2)
		ctrl.draw_circle(c, r * 0.72, GameData.SET_INK_COLORS[idx])
		ctrl.draw_arc(c, r * 0.95, 0.0, TAU, 20, Color(0.98, 0.84, 0.34), 1.8)
	elif jid in ["golden_joker", "egg", "rocket", "to_the_moon", "credit_card", "fortuna"]:
		ctrl.draw_circle(c, r * 0.75, Color(0.98, 0.78, 0.20))
		ctrl.draw_arc(c, r * 0.52, 0.0, TAU, 18, Color(0.45, 0.30, 0.05), 1.8)
		_draw_star(ctrl, c, r * 0.36, r * 0.16, 4, Color(1.0, 0.96, 0.75))
	elif rar == "Legendary":
		_draw_star(ctrl, c, r * 1.0, r * 0.45, 6, Color(0.84, 0.48, 1.0))
		ctrl.draw_circle(c, r * 0.38, Color(0.98, 0.84, 0.32))
	else:
		# Classic 3-attribute Set crown
		ctrl.draw_circle(c + Vector2(-r * 0.55, r * 0.25), r * 0.34, GameData.SET_INK_COLORS[0])
		ctrl.draw_circle(c + Vector2(0, -r * 0.38), r * 0.34, GameData.SET_INK_COLORS[1])
		ctrl.draw_circle(c + Vector2(r * 0.55, r * 0.25), r * 0.34, GameData.SET_INK_COLORS[2])

	if not is_mini:
		ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.position.y + 14), rar.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 9, rcol.darkened(0.15))
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 7), jname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11, Color(0.10, 0.10, 0.14))

static func draw_consumable_art(ctrl: Control, rect: Rect2, cdef: Dictionary) -> void:
	var ctype := str(cdef.get("type", "tarot"))
	var cid := str(cdef.get("id", ""))
	var bg := Color(0.20, 0.13, 0.30)
	var bd := Color(0.86, 0.66, 0.32)
	if ctype == "planet":
		bg = Color(0.10, 0.18, 0.34)
		bd = Color(0.42, 0.78, 1.0)
	elif ctype == "spectral":
		bg = Color(0.09, 0.24, 0.28)
		bd = Color(0.42, 0.94, 0.98)

	var font := _get_font()
	var cname := str(cdef.get("name", "Card"))
	if cname.length() > 12:
		cname = cname.substr(0, 11) + "."
	var is_mini := rect.size.y < 88.0

	var tex := get_sprite(ctype, cid)
	if tex != null:
		ctrl.draw_texture_rect(tex, rect, false)
		_draw_round_border(ctrl, rect, bd, 2.2, 10.0)
		if not is_mini:
			var pill := Rect2(rect.position + Vector2(rect.size.x * 0.5 - 26, 4), Vector2(52, 13))
			_draw_round_fill(ctrl, pill, Color(0.06, 0.07, 0.11, 0.86), 4.0)
			ctrl.draw_string(font, pill.position + Vector2(0, 10), ctype.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 8, bd)
		var rib_h := 16.0 if is_mini else 18.0
		var rib := Rect2(rect.position + Vector2(4, rect.size.y - rib_h - 4), Vector2(rect.size.x - 8, rib_h))
		_draw_round_fill(ctrl, rib, Color(0.06, 0.07, 0.11, 0.88), 5.0)
		_draw_round_border(ctrl, rib, bd * Color(1, 1, 1, 0.65), 1.0, 5.0)
		ctrl.draw_string(font, Vector2(rect.position.x + 3, rect.end.y - (7 if is_mini else 9)), cname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6, 9 if is_mini else 10, Color.WHITE)
		return

	draw_rounded_box(ctrl, rect, bg, bd, 10.0, 2.2)
	_draw_deco_corners(ctrl, rect, Color(0.96, 0.82, 0.36, 0.65), 6.0)

	var c := rect.get_center() - Vector2(0, 8)
	var r := minf(rect.size.x, rect.size.y) * 0.25
	if ctype == "planet":
		ctrl.draw_circle(c, r, bd)
		ctrl.draw_arc(c, r * 1.45, -0.4, PI + 0.4, 20, Color(0.98, 0.88, 0.56), 2.0)
	elif ctype == "spectral":
		_draw_star(ctrl, c, r * 1.25, r * 0.45, 6, Color(0.45, 0.96, 1.0, 0.85))
		ctrl.draw_arc(c, r * 1.20, 0.0, TAU, 20, Color.WHITE, 1.5)
	else:
		var pts := PackedVector2Array([
			c + Vector2(0, -r * 1.2), c + Vector2(r * 0.85, 0),
			c + Vector2(0, r * 1.2), c + Vector2(-r * 0.85, 0)
		])
		ctrl.draw_colored_polygon(pts, Color(0.76, 0.48, 0.98))
		_draw_star(ctrl, c, r * 0.55, r * 0.22, 4, Color(1.0, 0.88, 0.44))

	ctrl.draw_string(font, Vector2(rect.position.x + 3, rect.end.y - 8), cname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6, 11, Color.WHITE)

static func draw_pack_art(ctrl: Control, rect: Rect2, pdef: Dictionary) -> void:
	var kind := str(pdef.get("kind", "arcana"))
	var col := Color(0.58, 0.24, 0.86)
	match kind:
		"celestial": col = Color(0.18, 0.52, 0.92)
		"standard": col = Color(0.84, 0.26, 0.28)
		"buffoon": col = Color(0.92, 0.56, 0.16)
		"spectral": col = Color(0.20, 0.72, 0.78)
	var font := _get_font()
	var nm := str(pdef.get("name", "Pack")).replace(" Pack", "")
	var pick_n := int(pdef.get("pick", 1))
	var cnt_n := int(pdef.get("count", 3))
	var tex := get_sprite("packs", kind)
	if tex != null:
		ctrl.draw_texture_rect(tex, rect, false)
		_draw_round_border(ctrl, rect, col.lightened(0.35), 2.2, 11.0)
		var rib := Rect2(rect.position + Vector2(5, rect.size.y - 34), Vector2(rect.size.x - 10, 29))
		_draw_round_fill(ctrl, rib, Color(0.05, 0.06, 0.09, 0.86), 7.0)
		_draw_round_border(ctrl, rib, col.lightened(0.28) * Color(1, 1, 1, 0.70), 1.2, 7.0)
		ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 19), nm.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11, Color.WHITE)
		ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 8), "PICK %d OF %d" % [pick_n, cnt_n], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 8, Color(1.0, 0.90, 0.50))
		return
	draw_rounded_box(ctrl, rect, col.darkened(0.28), Color(0.96, 0.82, 0.36), 11.0, 2.5)
	_draw_deco_corners(ctrl, rect, Color(1.0, 0.90, 0.55, 0.75), 7.0)
	var c := rect.get_center() - Vector2(0, 8)
	_draw_star(ctrl, c, minf(rect.size.x, rect.size.y) * 0.24, minf(rect.size.x, rect.size.y) * 0.11, 5, col.lightened(0.30))
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 10), str(pdef.get("name", "Pack")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 12, Color.WHITE)

static func draw_voucher_art(ctrl: Control, rect: Rect2, vdef: Dictionary) -> void:
	var vid := str(vdef.get("id", ""))
	var font := _get_font()
	var vnm := str(vdef.get("name", "Voucher"))
	if vnm.length() > 13:
		vnm = vnm.substr(0, 12) + "."
	var is_mini := rect.size.y < 88.0
	var tex := get_sprite("vouchers", vid)
	if tex != null:
		ctrl.draw_texture_rect(tex, rect, false)
		_draw_round_border(ctrl, rect, Color(1.0, 0.84, 0.36), 2.4, 10.0)
		ctrl.draw_circle(rect.position + Vector2(0, rect.size.y * 0.5), 6.0, Color(0.11, 0.14, 0.17))
		ctrl.draw_circle(rect.position + Vector2(rect.size.x, rect.size.y * 0.5), 6.0, Color(0.11, 0.14, 0.17))
		if not is_mini:
			var vp := Rect2(rect.position + Vector2(rect.size.x * 0.5 - 30, 5), Vector2(60, 14))
			_draw_round_fill(ctrl, vp, Color(0.06, 0.07, 0.11, 0.88), 4.0)
			ctrl.draw_string(font, vp.position + Vector2(0, 11), "VOUCHER", HORIZONTAL_ALIGNMENT_CENTER, vp.size.x, 9, Color(1.0, 0.86, 0.36))
			var vrib := Rect2(rect.position + Vector2(5, rect.size.y - 32), Vector2(rect.size.x - 10, 27))
			_draw_round_fill(ctrl, vrib, Color(0.06, 0.07, 0.11, 0.88), 6.0)
			ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 18), vnm, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11, Color.WHITE)
			ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 7), "PERMANENT", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 8, Color(0.82, 0.92, 1.0))
		else:
			var vrib := Rect2(rect.position + Vector2(3, rect.size.y - 18), Vector2(rect.size.x - 6, 15))
			_draw_round_fill(ctrl, vrib, Color(0.06, 0.07, 0.11, 0.88), 4.0)
			ctrl.draw_string(font, Vector2(rect.position.x + 2, rect.end.y - 6), vnm, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 8, Color.WHITE)
		return
	draw_rounded_box(ctrl, rect, Color(0.76, 0.54, 0.14), Color(1.0, 0.86, 0.36), 10.0, 2.5)
	_draw_deco_corners(ctrl, rect, Color(0.25, 0.16, 0.02, 0.65), 6.0)
	var c := rect.get_center() - Vector2(0, 8)
	ctrl.draw_rect(Rect2(c - Vector2(18, 14), Vector2(36, 26)), Color(0.98, 0.90, 0.62))
	ctrl.draw_rect(Rect2(c - Vector2(14, 10), Vector2(28, 18)), Color(0.45, 0.28, 0.04), false, 1.5)
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 10), str(vdef.get("name", "Voucher")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11, Color(0.12, 0.08, 0.02))
