class_name UIThemeHelper
extends RefCounted

## Dark-Fantasy RPG UI Palette, StyleBox Builders, and Crisp Procedural Vector Icons
## Cached per key so textures and styles are allocated once (mobile-friendly).

const COL_OBSIDIAN := Color(0.042, 0.042, 0.055, 0.95)
const COL_CHARCOAL := Color(0.080, 0.082, 0.102, 0.93)
const COL_SLATE := Color(0.125, 0.130, 0.160, 0.96)
const COL_GOLD := Color(0.88, 0.68, 0.28, 1.0)
const COL_GOLD_BRIGHT := Color(0.98, 0.84, 0.44, 1.0)
const COL_SILVER := Color(0.78, 0.80, 0.85, 1.0)
const COL_CRIMSON := Color(0.78, 0.14, 0.15, 1.0)
const COL_CRIMSON_BRIGHT := Color(0.95, 0.24, 0.22, 1.0)
const COL_MUTED_BORDER := Color(0.30, 0.30, 0.36, 0.88)
const COL_TEXT_LIGHT := Color(0.95, 0.93, 0.89, 1.0)
const COL_TEXT_DIM := Color(0.66, 0.66, 0.70, 1.0)

static var _icon_cache: Dictionary = {}


static func make_panel_style(bg: Color = COL_OBSIDIAN, border: Color = COL_GOLD,
		border_w: int = 2, radius: int = 12, shadow: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.65)
		sb.shadow_size = shadow
	return sb


static func make_button_style(bg: Color, border: Color, border_w: int = 2,
		radius: int = 10, pad_x: float = 16.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	return sb


static func apply_button_theme(btn: Button, variant: String = "secondary") -> void:
	if btn == null:
		return
	var normal_bg := COL_CHARCOAL
	var hover_bg := COL_SLATE
	var press_bg := Color(0.06, 0.065, 0.085, 0.98)
	var border := COL_MUTED_BORDER
	var hover_border := COL_SILVER
	var text_col := COL_TEXT_LIGHT

	match variant:
		"primary":
			normal_bg = Color(0.42, 0.11, 0.13, 0.96)
			hover_bg = Color(0.55, 0.15, 0.17, 1.0)
			press_bg = Color(0.28, 0.08, 0.09, 1.0)
			border = COL_GOLD
			hover_border = COL_GOLD_BRIGHT
			text_col = Color(1.0, 0.97, 0.90, 1.0)
		"gold":
			normal_bg = Color(0.16, 0.14, 0.10, 0.96)
			hover_bg = Color(0.23, 0.19, 0.12, 1.0)
			press_bg = Color(0.11, 0.09, 0.06, 1.0)
			border = COL_GOLD
			hover_border = COL_GOLD_BRIGHT
			text_col = COL_GOLD_BRIGHT
		"danger":
			normal_bg = Color(0.38, 0.09, 0.10, 0.96)
			hover_bg = Color(0.52, 0.13, 0.14, 1.0)
			press_bg = Color(0.25, 0.06, 0.07, 1.0)
			border = COL_CRIMSON_BRIGHT
			hover_border = Color(1.0, 0.5, 0.5, 1.0)
		"ghost":
			normal_bg = Color(0.08, 0.085, 0.105, 0.72)
			hover_bg = Color(0.14, 0.15, 0.18, 0.92)
			border = Color(0.45, 0.47, 0.54, 0.6)
			hover_border = COL_GOLD

	btn.add_theme_stylebox_override("normal", make_button_style(normal_bg, border))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_bg, hover_border))
	btn.add_theme_stylebox_override("pressed", make_button_style(press_bg, border))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_bg, hover_border))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.07, 0.075, 0.09, 0.55), Color(0.22, 0.23, 0.27, 0.45)))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.46, 0.52, 0.65))


static func attach_button_juice(btn: Button, hover_scale: float = 1.03, press_scale: float = 0.94) -> void:
	if btn == null or btn.has_meta("_ui_juiced"):
		return
	btn.set_meta("_ui_juiced", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		if SoundManager != null:
			SoundManager.play_ui_hover()
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(hover_scale, hover_scale), 0.10)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
	)
	btn.button_down.connect(func():
		if btn.disabled:
			return
		if SoundManager != null:
			SoundManager.play_ui_click()
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(press_scale, press_scale), 0.06)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12)
	)


## Generates and caches crisp 48x48 dark-fantasy vector icons drawn on Image.
static func get_icon(icon_name: String, tint: Color = Color.WHITE) -> ImageTexture:
	var key := "%s_%s" % [icon_name, tint.to_html()]
	if _icon_cache.has(key):
		return _icon_cache[key]

	var sz := 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match icon_name:
		"sword":
			# Diagonal fantasy greatsword with crossguard and pommel
			_draw_thick_line(img, Vector2(10, 38), Vector2(38, 10), 4.0, tint)
			_draw_thick_line(img, Vector2(13, 25), Vector2(23, 35), 3.2, COL_GOLD_BRIGHT)
			_draw_disc(img, Vector2(9, 39), 3.2, COL_GOLD_BRIGHT)
		"crest":
			# Crossed swords + shield emblem for SwordStrike header
			_draw_thick_line(img, Vector2(10, 38), Vector2(38, 10), 3.2, COL_SILVER)
			_draw_thick_line(img, Vector2(38, 38), Vector2(10, 10), 3.2, COL_SILVER)
			_draw_disc(img, Vector2(24, 24), 9.0, COL_CRIMSON)
			_draw_ring(img, Vector2(24, 24), 9.0, 2.0, COL_GOLD_BRIGHT)
			_draw_disc(img, Vector2(24, 24), 3.2, COL_GOLD_BRIGHT)
		"shield":
			_draw_shield(img, tint)
		"settings":
			_draw_gear(img, Vector2(24, 24), 14.0, 8.0, tint)
		"pause":
			_draw_rect(img, Rect2(14, 11, 7, 26), tint)
			_draw_rect(img, Rect2(27, 11, 7, 26), tint)
		"play":
			_draw_triangle(img, Vector2(15, 11), Vector2(15, 37), Vector2(38, 24), tint)
		"jump":
			_draw_thick_line(img, Vector2(12, 26), Vector2(24, 13), 4.0, tint)
			_draw_thick_line(img, Vector2(36, 26), Vector2(24, 13), 4.0, tint)
			_draw_thick_line(img, Vector2(15, 36), Vector2(24, 25), 3.0, tint)
			_draw_thick_line(img, Vector2(33, 36), Vector2(24, 25), 3.0, tint)
		"fire":
			_draw_flame(img, tint)
		"dash":
			_draw_thick_line(img, Vector2(11, 14), Vector2(26, 24), 3.8, tint)
			_draw_thick_line(img, Vector2(11, 34), Vector2(26, 24), 3.8, tint)
			_draw_thick_line(img, Vector2(23, 14), Vector2(38, 24), 3.8, tint)
			_draw_thick_line(img, Vector2(23, 34), Vector2(38, 24), 3.8, tint)
		"power":
			_draw_star(img, Vector2(24, 24), 17.0, 6.5, tint)
		"potion":
			_draw_rect(img, Rect2(20, 8, 8, 6), COL_GOLD_BRIGHT)
			_draw_rect(img, Rect2(19, 13, 10, 6), COL_SILVER)
			_draw_disc(img, Vector2(24, 30), 11.5, tint)
			_draw_ring(img, Vector2(24, 30), 11.5, 1.8, COL_SILVER)
		"interact":
			_draw_ring(img, Vector2(24, 22), 13.0, 2.5, tint)
			_draw_disc(img, Vector2(24, 22), 4.0, COL_GOLD_BRIGHT)
			_draw_triangle(img, Vector2(19, 34), Vector2(29, 34), Vector2(24, 42), tint)
		"lock":
			_draw_ring(img, Vector2(24, 18), 7.5, 2.5, tint)
			_draw_rect(img, Rect2(14, 21, 20, 17), tint)
			_draw_disc(img, Vector2(24, 29), 2.5, COL_OBSIDIAN)
		"coin":
			_draw_disc(img, Vector2(24, 24), 14.0, COL_GOLD)
			_draw_ring(img, Vector2(24, 24), 14.0, 2.2, COL_GOLD_BRIGHT)
			_draw_disc(img, Vector2(24, 24), 5.0, COL_GOLD_BRIGHT)
		"joystick":
			_draw_ring(img, Vector2(24, 24), 16.0, 2.4, tint)
			_draw_disc(img, Vector2(24, 24), 7.0, COL_GOLD_BRIGHT)
		"exit":
			_draw_ring(img, Vector2(24, 24), 13.0, 2.5, tint)
			_draw_thick_line(img, Vector2(18, 18), Vector2(30, 30), 3.0, tint)
			_draw_thick_line(img, Vector2(30, 18), Vector2(18, 30), 3.0, tint)
		"credits":
			_draw_rect(img, Rect2(13, 10, 22, 28), tint)
			_draw_rect(img, Rect2(17, 16, 14, 3), COL_OBSIDIAN)
			_draw_rect(img, Rect2(17, 23, 14, 3), COL_OBSIDIAN)
			_draw_rect(img, Rect2(17, 30, 10, 3), COL_OBSIDIAN)
		"home":
			_draw_triangle(img, Vector2(10, 24), Vector2(38, 24), Vector2(24, 10), tint)
			_draw_rect(img, Rect2(15, 24, 18, 14), tint)
			_draw_rect(img, Rect2(21, 29, 6, 9), COL_OBSIDIAN)
		"map":
			_draw_rect(img, Rect2(11, 13, 26, 22), tint)
			_draw_thick_line(img, Vector2(19, 13), Vector2(19, 35), 2.5, COL_OBSIDIAN)
			_draw_thick_line(img, Vector2(29, 13), Vector2(29, 35), 2.5, COL_OBSIDIAN)
			_draw_disc(img, Vector2(24, 24), 3.0, COL_GOLD_BRIGHT)
		"hero":
			_draw_disc(img, Vector2(24, 16), 6.5, tint)
			_draw_triangle(img, Vector2(12, 38), Vector2(36, 38), Vector2(24, 22), tint)
		"bag":
			_draw_ring(img, Vector2(24, 15), 5.0, 2.2, tint)
			_draw_rect(img, Rect2(13, 18, 22, 20), tint)
			_draw_rect(img, Rect2(21, 23, 6, 5), COL_GOLD_BRIGHT)
		"skull":
			_draw_disc(img, Vector2(24, 21), 11.0, tint)
			_draw_rect(img, Rect2(18, 28, 12, 8), tint)
			_draw_disc(img, Vector2(20, 21), 2.8, COL_OBSIDIAN)
			_draw_disc(img, Vector2(28, 21), 2.8, COL_OBSIDIAN)
		"back":
			_draw_thick_line(img, Vector2(34, 24), Vector2(14, 24), 4.0, tint)
			_draw_thick_line(img, Vector2(23, 14), Vector2(13, 24), 4.0, tint)
			_draw_thick_line(img, Vector2(23, 34), Vector2(13, 24), 4.0, tint)

	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func _blend_pixel(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.blend(col))


static func _draw_disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	var min_x := maxi(0, int(c.x - r - 2))
	var max_x := mini(img.get_width() - 1, int(c.x + r + 2))
	var min_y := maxi(0, int(c.y - r - 2))
	var max_y := mini(img.get_height() - 1, int(c.y + r + 2))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= r + 0.8:
				var a := clampf(1.0 - (d - (r - 0.8)) / 1.6, 0.0, 1.0)
				_blend_pixel(img, x, y, Color(col.r, col.g, col.b, col.a * a))


static func _draw_ring(img: Image, c: Vector2, r: float, thickness: float, col: Color) -> void:
	var outer := r + thickness * 0.5
	var min_x := maxi(0, int(c.x - outer - 2))
	var max_x := mini(img.get_width() - 1, int(c.x + outer + 2))
	var min_y := maxi(0, int(c.y - outer - 2))
	var max_y := mini(img.get_height() - 1, int(c.y + outer + 2))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var d := absf(Vector2(x + 0.5, y + 0.5).distance_to(c) - r)
			if d <= thickness * 0.5 + 0.8:
				var a := clampf(1.0 - (d - (thickness * 0.5 - 0.6)) / 1.4, 0.0, 1.0)
				_blend_pixel(img, x, y, Color(col.r, col.g, col.b, col.a * a))


static func _draw_rect(img: Image, rect: Rect2, col: Color) -> void:
	var x0 := maxi(0, int(rect.position.x))
	var y0 := maxi(0, int(rect.position.y))
	var x1 := mini(img.get_width(), int(rect.end.x))
	var y1 := mini(img.get_height(), int(rect.end.y))
	for y in range(y0, y1):
		for x in range(x0, x1):
			_blend_pixel(img, x, y, col)


static func _draw_thick_line(img: Image, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.001:
		return
	var r := width * 0.5
	var min_x := maxi(0, int(minf(a.x, b.x) - r - 2))
	var max_x := mini(img.get_width() - 1, int(maxf(a.x, b.x) + r + 2))
	var min_y := maxi(0, int(minf(a.y, b.y) - r - 2))
	var max_y := mini(img.get_height() - 1, int(maxf(a.y, b.y) + r + 2))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			if d <= r + 0.8:
				var alpha := clampf(1.0 - (d - (r - 0.6)) / 1.4, 0.0, 1.0)
				_blend_pixel(img, x, y, Color(col.r, col.g, col.b, col.a * alpha))


static func _draw_triangle(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var min_x := maxi(0, int(minf(a.x, minf(b.x, c.x)) - 1))
	var max_x := mini(img.get_width() - 1, int(maxf(a.x, maxf(b.x, c.x)) + 1))
	var min_y := maxi(0, int(minf(a.y, minf(b.y, c.y)) - 1))
	var max_y := mini(img.get_height() - 1, int(maxf(a.y, maxf(b.y, c.y)) + 1))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.point_is_inside_triangle(p, a, b, c):
				_blend_pixel(img, x, y, col)


static func _draw_shield(img: Image, col: Color) -> void:
	_draw_rect(img, Rect2(12, 10, 24, 17), col)
	_draw_triangle(img, Vector2(12, 27), Vector2(36, 27), Vector2(24, 41), col)
	_draw_rect(img, Rect2(22, 13, 4, 22), COL_GOLD_BRIGHT)
	_draw_rect(img, Rect2(15, 19, 18, 4), COL_GOLD_BRIGHT)


static func _draw_gear(img: Image, c: Vector2, outer_r: float, inner_r: float, col: Color) -> void:
	_draw_ring(img, c, (outer_r + inner_r) * 0.48, 5.2, col)
	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		var p0 := c + Vector2(cos(a), sin(a)) * (outer_r - 3.0)
		var p1 := c + Vector2(cos(a), sin(a)) * (outer_r + 3.0)
		_draw_thick_line(img, p0, p1, 4.5, col)


static func _draw_flame(img: Image, col: Color) -> void:
	_draw_disc(img, Vector2(24, 31), 10.5, col)
	_draw_triangle(img, Vector2(14, 30), Vector2(34, 30), Vector2(24, 8), col)
	_draw_disc(img, Vector2(24, 32), 5.0, COL_GOLD_BRIGHT)


static func _draw_star(img: Image, c: Vector2, outer_r: float, inner_r: float, col: Color) -> void:
	for i in range(8):
		var a0 := float(i) * (TAU / 8.0)
		var a1 := a0 + (TAU / 16.0)
		var p_out := c + Vector2(cos(a0), sin(a0)) * outer_r
		var p_in1 := c + Vector2(cos(a1), sin(a1)) * inner_r
		var p_in2 := c + Vector2(cos(a0 - TAU / 16.0), sin(a0 - TAU / 16.0)) * inner_r
		_draw_triangle(img, c, p_in2, p_out, col)
		_draw_triangle(img, c, p_out, p_in1, col)
