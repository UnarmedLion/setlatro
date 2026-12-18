class_name UITheme
extends RefCounted

# Balatro-inspired high-contrast casino arcade color palette & StyleBox builders
const COL_PANEL_DARK = Color(0.11, 0.13, 0.18, 0.95)
const COL_PANEL_MID = Color(0.16, 0.19, 0.25, 0.96)
const COL_PANEL_BORDER = Color(0.32, 0.38, 0.48, 0.90)
const COL_CHIPS = Color(0.14, 0.56, 0.98)
const COL_MULT = Color(0.95, 0.26, 0.28)
const COL_GOLD = Color(0.98, 0.76, 0.16)
const COL_GREEN = Color(0.20, 0.76, 0.44)
const COL_ORANGE = Color(0.96, 0.54, 0.14)
const COL_PURPLE = Color(0.64, 0.34, 0.96)
const COL_TEXT = Color(0.97, 0.97, 0.95)
const COL_MUTED = Color(0.68, 0.74, 0.80)

static func panel_box(bg: Color = COL_PANEL_DARK, border: Color = COL_PANEL_BORDER, radius: int = 12, border_w: int = 2, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func style_button(btn: Button, bg: Color, font_size: int = 18, radius: int = 10) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = bg
	norm.border_width_top = 2
	norm.border_width_left = 2
	norm.border_width_right = 2
	norm.border_width_bottom = 5
	norm.border_color = bg.darkened(0.35)
	norm.set_corner_radius_all(radius)
	norm.content_margin_left = 12
	norm.content_margin_right = 12
	norm.content_margin_top = 6
	norm.content_margin_bottom = 8
	norm.shadow_color = Color(0, 0, 0, 0.40)
	norm.shadow_size = 4
	norm.shadow_offset = Vector2(0, 3)

	var hov := norm.duplicate()
	hov.bg_color = bg.lightened(0.12)

	var prs := norm.duplicate()
	prs.bg_color = bg.darkened(0.14)
	prs.border_width_bottom = 2
	prs.content_margin_top = 8
	prs.content_margin_bottom = 6

	var dis := norm.duplicate()
	dis.bg_color = Color(0.22, 0.25, 0.28, 0.72)
	dis.border_color = Color(0.15, 0.17, 0.20, 0.8)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.95, 0.95))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.62))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.08, 0.9))
	btn.add_theme_constant_override("outline_size", 3)

static func make_label(text: String, size: int = 18, color: Color = COL_TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 3) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = Color(0.04, 0.05, 0.07, 0.92)
	ls.shadow_size = 2
	ls.shadow_color = Color(0, 0, 0, 0.45)
	ls.shadow_offset = Vector2(0, 2)
	l.label_settings = ls
	return l

static func format_num(n: float) -> String:
	var val := int(round(n))
	if absf(n) >= 1000000000.0:
		var exp := int(floor(log(absf(n)) / log(10.0)))
		var mant := n / pow(10.0, float(exp))
		return "%.2fe%d" % [mant, exp]
	var neg := val < 0
	var s := str(absi(val))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[i] + out
		cnt += 1
	return ("-" + out) if neg else out

static func highlight_desc(raw: String) -> String:
	var s := raw
	var rx_xmult := RegEx.new()
	rx_xmult.compile("(X[0-9]+\\.?[0-9]*\\s*Mult|X[0-9]+\\.?[0-9]*)")
	s = rx_xmult.sub(s, "[color=#ff5252][b]$1[/b][/color]", true)

	var rx_mult := RegEx.new()
	rx_mult.compile("(\\+[0-9]+\\s*Mult)")
	s = rx_mult.sub(s, "[color=#ff6b6b][b]$1[/b][/color]", true)

	var rx_chips := RegEx.new()
	rx_chips.compile("(\\+[0-9]+\\s*(?:extra\\s+)?Chips)")
	s = rx_chips.sub(s, "[color=#4cb4ff][b]$1[/b][/color]", true)

	var rx_money := RegEx.new()
	rx_money.compile("(\\+?\\$[0-9]+)")
	s = rx_money.sub(s, "[color=#ffd43b][b]$1[/b][/color]", true)

	return s
