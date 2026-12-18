class_name Shaders
extends RefCounted

# Psychedelic Balatro-style fluid swirl background shader (OpenGL ES 3 / gl_compatibility safe)
const BG_SWIRL_CODE := """
shader_type canvas_item;

uniform vec4 colour_1 : source_color = vec4(0.14, 0.19, 0.34, 1.0);
uniform vec4 colour_2 : source_color = vec4(0.08, 0.12, 0.23, 1.0);
uniform vec4 colour_3 : source_color = vec4(0.04, 0.06, 0.12, 1.0);
uniform float spin_speed = 0.35;
uniform float contrast = 1.65;
uniform float pixel_filter = 520.0;

void fragment() {
	vec2 uv = floor(UV * pixel_filter) / pixel_filter;
	vec2 centered = (uv - 0.5) * vec2(1.78, 1.0);
	float len = length(centered);
	float angle = atan(centered.y, centered.x);
	float t = TIME * spin_speed;
	float swirl = angle + len * 3.8 - t * 0.7;

	vec2 p = vec2(cos(swirl), sin(swirl)) * len * 2.4;
	vec2 p2 = p;
	for (int i = 0; i < 4; i++) {
		p2 += sin(max(p.x, p.y)) + p;
		p += 0.48 * vec2(cos(5.11 + 0.35 * p2.y + t * 0.25), sin(p2.x - t * 0.22));
		p -= 1.0 * cos(p.x + p.y) - 1.0 * sin(p.x * 0.71 - p.y);
	}

	float contrast_mod = (0.25 * contrast + 0.5 + 1.2);
	float paint = min(2.0, max(0.0, length(p) * 0.036 * contrast_mod));
	float c1p = max(0.0, 1.0 - contrast_mod * abs(1.0 - paint));
	float c2p = max(0.0, 1.0 - contrast_mod * abs(paint));
	float c3p = 1.0 - min(1.0, c1p + c2p);

	vec4 col = (0.32 / contrast) * colour_1 + (1.0 - 0.32 / contrast) * (colour_1 * c1p + colour_2 * c2p + vec4(c3p * colour_3.rgb, 1.0));
	float vig = smoothstep(1.35, 0.35, len);
	col.rgb *= mix(0.68, 1.05, vig);
	COLOR = vec4(col.rgb, 1.0);
}
"""

# Subtle CRT scanline + warm phosphor vignette overlay (non-blocking mouse!)
const CRT_OVERLAY_CODE := """
shader_type canvas_item;

uniform float scanline_strength : hint_range(0.0, 0.35) = 0.08;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.24;

void fragment() {
	vec2 uv = UV;
	float scan = sin(uv.y * 540.0 * 3.14159) * 0.5 + 0.5;
	float line_alpha = scan * scanline_strength;
	vec2 d = (uv - 0.5) * 2.0;
	float vig = clamp(dot(d, d) * vignette_strength, 0.0, 0.65);
	COLOR = vec4(0.0, 0.0, 0.0, clamp(line_alpha + vig, 0.0, 0.72));
}
"""

# Card Edition overlay shader: Foil (1), Holographic (2), Polychrome (3), Negative (4)
const CARD_EDITION_CODE := """
shader_type canvas_item;

uniform int edition_type = 0;
uniform float phase = 0.0;

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}
	float t = TIME * 1.4 + phase;
	if (edition_type == 1) {
		float band = sin((UV.x * 2.6 + UV.y * 1.8) * 6.0 - t * 2.2);
		float glint = smoothstep(0.68, 1.0, band);
		vec3 foil = mix(vec3(0.72, 0.90, 1.0), vec3(1.0, 1.0, 1.0), glint);
		base.rgb = mix(base.rgb, foil, 0.16 + glint * 0.28);
	} else if (edition_type == 2) {
		float wave = sin(UV.y * 42.0 + t * 3.0) * 0.5 + 0.5;
		float hue = fract(UV.x * 0.6 + UV.y * 0.5 + t * 0.22);
		vec3 holo = hsv2rgb(vec3(hue, 0.72, 1.0));
		base.rgb = mix(base.rgb, holo, 0.20 + wave * 0.12);
	} else if (edition_type == 3) {
		float hue = fract(UV.x * 0.85 - UV.y * 0.65 + t * 0.35 + sin(UV.y * 6.0 + t) * 0.08);
		vec3 poly = hsv2rgb(vec3(hue, 0.84, 1.0));
		base.rgb = mix(base.rgb, poly, 0.28);
	} else if (edition_type == 4) {
		vec3 inv = vec3(1.0) - base.rgb;
		inv = mix(inv, vec3(0.42, 0.20, 0.72), 0.24);
		float shimmer = smoothstep(0.7, 1.0, sin((UV.x - UV.y) * 10.0 + t * 2.0));
		base.rgb = inv + vec3(0.18, 0.12, 0.28) * shimmer;
	}
	COLOR = base;
}
"""

static var _bg_shader: Shader
static var _crt_shader: Shader
static var _ed_shader: Shader

static func make_bg_material() -> ShaderMaterial:
	if _bg_shader == null:
		_bg_shader = Shader.new()
		_bg_shader.code = BG_SWIRL_CODE
	var m := ShaderMaterial.new()
	m.shader = _bg_shader
	return m

static func make_crt_material() -> ShaderMaterial:
	if _crt_shader == null:
		_crt_shader = Shader.new()
		_crt_shader.code = CRT_OVERLAY_CODE
	var m := ShaderMaterial.new()
	m.shader = _crt_shader
	return m

static func make_edition_material(edition: String, phase: float = 0.0) -> ShaderMaterial:
	if edition == "none" or edition == "":
		return null
	if _ed_shader == null:
		_ed_shader = Shader.new()
		_ed_shader.code = CARD_EDITION_CODE
	var m := ShaderMaterial.new()
	m.shader = _ed_shader
	var code := 0
	match edition:
		"foil": code = 1
		"holo": code = 2
		"poly": code = 3
		"negative": code = 4
	m.set_shader_parameter("edition_type", code)
	m.set_shader_parameter("phase", phase)
	return m
