class_name CardArt
extends RefCounted

static var _font: Font

static func _get_font() -> Font:
	if _font == null:
		_font = ThemeDB.fallback_font
	return _font

static func draw_rounded_box(ctrl: Control, rect: Rect2, bg: Color, border: Color, radius: float = 10.0, border_w: float = 2.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(int(border_w))
	sb.set_corner_radius_all(int(radius))
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	ctrl.draw_style_box(sb, rect)

static func draw_deck_back(ctrl: Control, rect: Rect2, deck_id: String, back_col: Color, accent_col: Color) -> void:
	draw_rounded_box(ctrl, rect, back_col, Color(0.95, 0.94, 0.90), 10.0, 2.5)
	var inner := rect.grow(-6.0)
	var inner_sb := StyleBoxFlat.new()
	inner_sb.bg_color = back_col.darkened(0.18)
	inner_sb.border_color = accent_col
	inner_sb.set_border_width_all(2)
	inner_sb.set_corner_radius_all(7)
	ctrl.draw_style_box(inner_sb, inner)

	var c := rect.get_center()
	var r := minf(rect.size.x, rect.size.y) * 0.24
	var diamond := PackedVector2Array([
		c + Vector2(0, -r),
		c + Vector2(r * 0.8, 0),
		c + Vector2(0, r),
		c + Vector2(-r * 0.8, 0),
	])
	ctrl.draw_colored_polygon(diamond, accent_col)
	var inner_d := PackedVector2Array([
		c + Vector2(0, -r * 0.55),
		c + Vector2(r * 0.44, 0),
		c + Vector2(0, r * 0.55),
		c + Vector2(-r * 0.44, 0),
	])
	ctrl.draw_colored_polygon(inner_d, back_col.darkened(0.28))

	if deck_id == "plasma":
		ctrl.draw_arc(c, r * 1.15, 0.0, TAU, 24, Color(1, 1, 1, 0.45), 1.8)

static func draw_set_card(ctrl: Control, card: CardModel, rect: Rect2, deck_id: String, back_col: Color, accent_col: Color, colorblind: bool = false) -> void:
	if card.face_down:
		draw_deck_back(ctrl, rect, deck_id, back_col, accent_col)
		return

	var bg := Color(0.97, 0.96, 0.93)
	var border := Color(0.76, 0.74, 0.70)
	match card.enhancement:
		"bonus":
			bg = Color(0.88, 0.95, 1.0)
			border = Color(0.22, 0.58, 0.96)
		"mult":
			bg = Color(1.0, 0.90, 0.90)
			border = Color(0.92, 0.28, 0.28)
		"wild":
			bg = Color(0.96, 0.91, 1.0)
			border = Color(0.76, 0.36, 0.96)
		"glass":
			bg = Color(0.84, 0.95, 0.99, 0.88)
			border = Color(0.55, 0.86, 0.98)
		"steel":
			bg = Color(0.78, 0.82, 0.87)
			border = Color(0.45, 0.50, 0.58)
		"stone":
			bg = Color(0.54, 0.54, 0.58)
			border = Color(0.32, 0.32, 0.36)
		"gold":
			bg = Color(0.99, 0.91, 0.60)
			border = Color(0.86, 0.62, 0.12)
		"lucky":
			bg = Color(0.89, 0.98, 0.91)
			border = Color(0.24, 0.76, 0.42)

	draw_rounded_box(ctrl, rect, bg, border, 10.0, 2.2)

	var font := _get_font()
	if card.enhancement == "stone":
		# Stone slab cracks + +50
		var c := rect.get_center()
		ctrl.draw_line(rect.position + Vector2(14, 18), c + Vector2(-4, 4), Color(0.36, 0.36, 0.40), 2.0)
		ctrl.draw_line(c + Vector2(-4, 4), rect.position + Vector2(rect.size.x - 16, rect.size.y - 22), Color(0.36, 0.36, 0.40), 2.0)
		ctrl.draw_string(font, Vector2(rect.position.x, c.y + 6), "STONE", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, Color(0.94, 0.94, 0.96))
		ctrl.draw_string(font, Vector2(rect.position.x, c.y + 24), "+50", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, Color(0.55, 0.82, 1.0))
	else:
		_draw_set_symbols(ctrl, card, rect, bg)

	# Colorblind badge (top-left)
	if colorblind and card.enhancement != "stone":
		var letters := ["R", "G", "P"]
		var badge_pos := rect.position + Vector2(7, 6)
		ctrl.draw_circle(badge_pos + Vector2(8, 8), 8.5, GameData.SET_INK_COLORS[card.color])
		ctrl.draw_string(font, badge_pos + Vector2(0, 13), letters[card.color], HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color.WHITE)

	# Enhancement mini tag (bottom-left)
	if card.enhancement != "none" and card.enhancement != "stone":
		var tag := card.enhancement.to_upper()
		ctrl.draw_string(font, Vector2(rect.position.x + 6, rect.end.y - 6), tag, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 12, 10, border.darkened(0.25))

	# Bonus chips badge (bottom-right)
	if card.bonus_chips > 0:
		ctrl.draw_string(font, Vector2(rect.position.x, rect.end.y - 6), "+%d" % card.bonus_chips, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 6, 11, UITheme.COL_CHIPS.darkened(0.15))

	# Seal (top-right)
	if card.seal != "none":
		var scol: Color = GameData.SEALS[card.seal]["color"]
		var sp := Vector2(rect.end.x - 14, rect.position.y + 14)
		ctrl.draw_circle(sp, 8.0, scol)
		ctrl.draw_arc(sp, 8.0, 0.0, TAU, 16, Color.WHITE, 1.5)

	# Debuffed red X overlay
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
			0: # Solid
				ctrl.draw_colored_polygon(poly, ink)
			1: # Striped
				ctrl.draw_colored_polygon(poly, card_bg)
				_draw_striped_poly(ctrl, poly, ink, 2.0, 4.5)
			2: # Open
				ctrl.draw_colored_polygon(poly, card_bg)
		var closed := poly.duplicate()
		closed.append(poly[0])
		ctrl.draw_polyline(closed, ink, 2.4, true)

static func _make_shape_poly(shape: int, c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if shape == 0:
		# Diamond
		pts.append(c + Vector2(0, -ry))
		pts.append(c + Vector2(rx, 0))
		pts.append(c + Vector2(0, ry))
		pts.append(c + Vector2(-rx, 0))
		return pts
	elif shape == 1:
		# Oval (Stadium/Pill)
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
		# Squiggle (authentic S-curve bean)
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
	draw_rounded_box(ctrl, rect, Color(0.16, 0.18, 0.24), rcol, 10.0, 2.5)

	var inner := Rect2(rect.position + Vector2(6, 6), rect.size - Vector2(12, 34))
	draw_rounded_box(ctrl, inner, rcol.darkened(0.65), rcol.lightened(0.2), 7.0, 1.5)

	# Stylized Joker / Set crown emblem
	var c := inner.get_center()
	var r := minf(inner.size.x, inner.size.y) * 0.28
	ctrl.draw_circle(c + Vector2(-r * 0.55, r * 0.25), r * 0.36, GameData.SET_INK_COLORS[0])
	ctrl.draw_circle(c + Vector2(0, -r * 0.35), r * 0.36, GameData.SET_INK_COLORS[1])
	ctrl.draw_circle(c + Vector2(r * 0.55, r * 0.25), r * 0.36, GameData.SET_INK_COLORS[2])

	var font := _get_font()
	var jname := str(jdef.get("name", "Joker"))
	if jname.length() > 11:
		jname = jname.substr(0, 10) + "."
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 10), jname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 12, Color.WHITE)

static func draw_consumable_art(ctrl: Control, rect: Rect2, cdef: Dictionary) -> void:
	var ctype := str(cdef.get("type", "tarot"))
	var bg := Color(0.26, 0.17, 0.36)
	var bd := Color(0.76, 0.50, 0.98)
	if ctype == "planet":
		bg = Color(0.12, 0.24, 0.40)
		bd = Color(0.32, 0.72, 1.0)
	elif ctype == "spectral":
		bg = Color(0.12, 0.32, 0.36)
		bd = Color(0.38, 0.94, 0.98)
	draw_rounded_box(ctrl, rect, bg, bd, 10.0, 2.2)

	var c := rect.get_center() - Vector2(0, 8)
	var r := minf(rect.size.x, rect.size.y) * 0.24
	if ctype == "planet":
		ctrl.draw_circle(c, r, bd)
		ctrl.draw_arc(c, r * 1.45, -0.4, PI + 0.4, 20, Color(0.95, 0.90, 0.65), 2.0)
	elif ctype == "spectral":
		ctrl.draw_circle(c, r * 0.95, Color(0.55, 0.98, 1.0, 0.75))
		ctrl.draw_arc(c, r * 1.25, 0.0, TAU, 20, Color.WHITE, 1.8)
	else:
		var pts := PackedVector2Array([
			c + Vector2(0, -r * 1.2), c + Vector2(r * 0.85, 0),
			c + Vector2(0, r * 1.2), c + Vector2(-r * 0.85, 0)
		])
		ctrl.draw_colored_polygon(pts, bd)

	var font := _get_font()
	var cname := str(cdef.get("name", "Card"))
	if cname.length() > 11:
		cname = cname.substr(0, 10) + "."
	ctrl.draw_string(font, Vector2(rect.position.x + 3, rect.end.y - 9), cname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6, 11, Color.WHITE)

static func draw_pack_art(ctrl: Control, rect: Rect2, pdef: Dictionary) -> void:
	var kind := str(pdef.get("kind", "arcana"))
	var col := Color(0.58, 0.24, 0.86)
	match kind:
		"celestial": col = Color(0.18, 0.52, 0.92)
		"standard": col = Color(0.84, 0.26, 0.28)
		"buffoon": col = Color(0.92, 0.56, 0.16)
		"spectral": col = Color(0.20, 0.72, 0.78)
	draw_rounded_box(ctrl, rect, col.darkened(0.25), col.lightened(0.35), 11.0, 2.5)
	var c := rect.get_center()
	ctrl.draw_circle(c - Vector2(0, 8), minf(rect.size.x, rect.size.y) * 0.24, col.lightened(0.25))
	var font := _get_font()
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 12), str(pdef.get("name", "Pack")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 12, Color.WHITE)

static func draw_voucher_art(ctrl: Control, rect: Rect2, vdef: Dictionary) -> void:
	draw_rounded_box(ctrl, rect, Color(0.76, 0.54, 0.14), Color(1.0, 0.86, 0.36), 10.0, 2.5)
	var c := rect.get_center()
	ctrl.draw_rect(Rect2(c - Vector2(18, 22), Vector2(36, 28)), Color(0.98, 0.88, 0.56))
	var font := _get_font()
	ctrl.draw_string(font, Vector2(rect.position.x + 4, rect.end.y - 10), str(vdef.get("name", "Voucher")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11, Color(0.12, 0.08, 0.02))
