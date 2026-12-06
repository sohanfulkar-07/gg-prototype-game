class_name ModeArtworkGenerator
extends RefCounted

## Generates and caches stylized dark-fantasy & zombie-survival key-art textures
## for the Game Mode Hub cards and featured showcase panels (GL Compatibility safe).

static var _art_cache: Dictionary = {}


static func get_artwork(art_key: String) -> ImageTexture:
	if _art_cache.has(art_key):
		return _art_cache[art_key]

	var w := 480
	var h := 270
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	match art_key:
		"adventure":
			_paint_adventure_art(img, w, h)
		"zombie":
			_paint_zombie_art(img, w, h)
		"future_01":
			_paint_future_01_art(img, w, h)
		_:
			_paint_future_02_art(img, w, h)

	_apply_cinematic_vignette(img, w, h)
	var tex := ImageTexture.create_from_image(img)
	_art_cache[art_key] = tex
	return tex


static func _paint_adventure_art(img: Image, w: int, h: int) -> void:
	# Epic golden-amber & crimson twilight sky behind distant mountain silhouettes and sword hero
	var sun_c := Vector2(w * 0.66, h * 0.44)
	for y in range(h):
		var v := float(y) / float(h)
		var base := Color(0.08, 0.09, 0.16).lerp(Color(0.56, 0.25, 0.16), pow(clampf(v * 1.35, 0.0, 1.0), 1.4))
		if v > 0.62:
			base = base.lerp(Color(0.06, 0.05, 0.08), (v - 0.62) / 0.38)
		for x in range(w):
			var d := Vector2(x, y).distance_to(sun_c)
			var sun_glow := exp(-d * 0.015) * 0.65
			var col := base + Color(0.95, 0.68, 0.25) * sun_glow
			col.a = 1.0
			img.set_pixel(x, y, col)

	# Far & mid mountain ridges
	_fill_ridge(img, w, h, 0.56, 0.13, 0.022, 1.1, Color(0.14, 0.11, 0.16))
	_fill_ridge(img, w, h, 0.64, 0.10, 0.031, 3.4, Color(0.09, 0.07, 0.11))

	# Fantasy Fortress keep & warm glowing gate on left-mid ridge
	_draw_solid_rect(img, Rect2(w * 0.18, h * 0.38, 28, h * 0.35), Color(0.08, 0.06, 0.09))
	_draw_solid_rect(img, Rect2(w * 0.25, h * 0.44, 42, h * 0.28), Color(0.07, 0.05, 0.08))
	_draw_solid_rect(img, Rect2(w * 0.34, h * 0.40, 24, h * 0.32), Color(0.08, 0.06, 0.09))
	_draw_glow_orb(img, Vector2(w * 0.295, h * 0.56), 24.0, Color(0.98, 0.66, 0.22, 0.45))

	# Foreground cliff bluff & warrior silhouette holding raised broadsword on right
	_fill_ridge(img, w, h, 0.74, 0.06, 0.018, 0.5, Color(0.04, 0.035, 0.05))
	var hx := w * 0.64
	var hy := h * 0.72
	# Cape + armored torso + pauldrons + head
	_fill_poly_tri(img, Vector2(hx - 14, hy + 28), Vector2(hx + 8, hy + 28), Vector2(hx - 2, hy - 38), Color(0.24, 0.05, 0.06))
	_draw_solid_rect(img, Rect2(hx - 12, hy - 42, 24, 46), Color(0.05, 0.04, 0.06))
	_draw_glow_orb(img, Vector2(hx, hy - 56), 11.0, Color(0.05, 0.04, 0.06, 1.0))
	# Radiant fantasy sword angled upward catching sunset gleam
	_draw_line_px(img, Vector2(hx + 12, hy - 18), Vector2(hx + 54, hy - 86), 5.0, Color(0.88, 0.82, 0.65))
	_draw_line_px(img, Vector2(hx + 14, hy - 18), Vector2(hx + 53, hy - 84), 2.0, Color(1.0, 0.96, 0.85))
	_draw_line_px(img, Vector2(hx + 4, hy - 25), Vector2(hx + 22, hy - 12), 4.0, Color(0.85, 0.62, 0.20))

	# Embers drifting in air
	for i in range(18):
		var ex := fmod(float(i * 97 + 41), float(w))
		var ey := fmod(float(i * 61 + 25), float(h * 0.75))
		_draw_glow_orb(img, Vector2(ex, ey), 3.0, Color(1.0, 0.75, 0.3, 0.55))


static func _paint_zombie_art(img: Image, w: int, h: int) -> void:
	# Desert wasteland dusk + infected amber/emerald sky + canyon bluffs + sniper reticle silhouette
	var sun_c := Vector2(w * 0.68, h * 0.30)
	for y in range(h):
		var v := float(y) / float(h)
		var base := Color(0.11, 0.08, 0.06).lerp(Color(0.42, 0.24, 0.12), clampf(v * 1.2, 0.0, 1.0))
		if v > 0.64:
			base = base.lerp(Color(0.08, 0.06, 0.04), (v - 0.64) / 0.36)
		for x in range(w):
			var d := Vector2(x, y).distance_to(sun_c)
			var sun_halo := exp(-d * 0.016) * 0.58
			var mist_band := exp(-pow((v - 0.66) * 7.0, 2.0)) * 0.22 * (0.6 + 0.4 * sin(float(x) * 0.032))
			var col := base + Color(0.95, 0.58, 0.22) * (sun_halo * 0.55) + Color(0.32, 0.85, 0.46) * mist_band
			if d < 24.0:
				col = col.lerp(Color(0.98, 0.84, 0.58), clampf((24.0 - d) / 6.0, 0.0, 1.0))
			col.a = 1.0
			img.set_pixel(x, y, col)

	# Wasteland canyon mesa ridges & rusted watchtower silhouette
	_fill_ridge(img, w, h, 0.58, 0.11, 0.022, 1.6, Color(0.14, 0.10, 0.07))
	_draw_solid_rect(img, Rect2(w * 0.12, h * 0.34, 40, h * 0.42), Color(0.07, 0.05, 0.04))
	_draw_solid_rect(img, Rect2(w * 0.08, h * 0.33, 56, 12), Color(0.07, 0.05, 0.04))
	_draw_line_px(img, Vector2(w * 0.12, h * 0.42), Vector2(w * 0.20, h * 0.58), 3.0, Color(0.05, 0.04, 0.03))
	_draw_line_px(img, Vector2(w * 0.20, h * 0.42), Vector2(w * 0.12, h * 0.58), 3.0, Color(0.05, 0.04, 0.03))

	# Explosive canyon fuel barrel glow & desert scrub
	_draw_solid_rect(img, Rect2(w * 0.35, h * 0.67, 16, 22), Color(0.42, 0.08, 0.06))
	_draw_glow_orb(img, Vector2(w * 0.365, h * 0.71), 16.0, Color(0.95, 0.40, 0.15, 0.35))
	_fill_ridge(img, w, h, 0.76, 0.04, 0.02, 0.9, Color(0.05, 0.04, 0.03))

	# Three encroaching wasteland zombies with glowing infection eyes
	var zombies := [
		{"x": 0.48, "y": 0.74, "s": 0.86},
		{"x": 0.62, "y": 0.77, "s": 1.12},
		{"x": 0.76, "y": 0.75, "s": 0.94}
	]
	for z in zombies:
		var zx: float = w * z["x"]
		var zy: float = h * z["y"]
		var s: float = z["s"]
		_draw_solid_rect(img, Rect2(zx - 11 * s, zy - 44 * s, 22 * s, 48 * s), Color(0.04, 0.03, 0.028))
		_draw_glow_orb(img, Vector2(zx - 2 * s, zy - 53 * s), 10.5 * s, Color(0.04, 0.03, 0.028, 1.0))
		_draw_line_px(img, Vector2(zx - 8 * s, zy - 36 * s), Vector2(zx - 28 * s, zy - 24 * s), 5.0 * s, Color(0.04, 0.03, 0.028))
		_draw_line_px(img, Vector2(zx + 8 * s, zy - 34 * s), Vector2(zx - 22 * s, zy - 16 * s), 4.5 * s, Color(0.04, 0.03, 0.028))
		_draw_glow_orb(img, Vector2(zx - 5 * s, zy - 55 * s), 3.2 * s, Color(0.45, 0.98, 0.52, 0.92))
		_draw_glow_orb(img, Vector2(zx + 2 * s, zy - 55 * s), 3.2 * s, Color(0.45, 0.98, 0.52, 0.92))

	# Tactical Sniper Crosshair targeting center zombie head
	var rx := w * 0.61
	var ry := h * 0.56
	_draw_line_px(img, Vector2(rx - 44, ry), Vector2(rx - 10, ry), 2.0, Color(0.98, 0.32, 0.22, 0.85))
	_draw_line_px(img, Vector2(rx + 10, ry), Vector2(rx + 44, ry), 2.0, Color(0.98, 0.32, 0.22, 0.85))
	_draw_line_px(img, Vector2(rx, ry - 44), Vector2(rx, ry - 10), 2.0, Color(0.98, 0.32, 0.22, 0.85))
	_draw_line_px(img, Vector2(rx, ry + 10), Vector2(rx, ry + 44), 2.0, Color(0.98, 0.32, 0.22, 0.85))
	_draw_glow_orb(img, Vector2(rx, ry), 4.0, Color(1.0, 0.25, 0.20, 0.95))


static func _paint_future_01_art(img: Image, w: int, h: int) -> void:
	# Sealed Obsidian Abyssal Monolith & Violet/Crimson Void Rift (Future Mode 01)
	var rift_c := Vector2(w * 0.56, h * 0.44)
	for y in range(h):
		var v := float(y) / float(h)
		var base := Color(0.08, 0.04, 0.14).lerp(Color(0.26, 0.10, 0.36), clampf(v * 1.15, 0.0, 1.0))
		for x in range(w):
			var p := Vector2((float(x) - rift_c.x) * 1.3, float(y) - rift_c.y)
			var d := p.length()
			var rift_glow := exp(-d * 0.016) * 0.72
			var col := base + Color(0.78, 0.38, 0.98) * rift_glow
			col.a = 1.0
			img.set_pixel(x, y, col)

	# Obsidian monolith pillars flanking portal
	_draw_solid_rect(img, Rect2(w * 0.36, h * 0.22, 24, h * 0.56), Color(0.04, 0.025, 0.07))
	_draw_solid_rect(img, Rect2(w * 0.72, h * 0.22, 24, h * 0.56), Color(0.04, 0.025, 0.07))
	_draw_solid_rect(img, Rect2(w * 0.34, h * 0.20, w * 0.42, 16), Color(0.04, 0.025, 0.07))
	_fill_ridge(img, w, h, 0.75, 0.05, 0.022, 1.8, Color(0.03, 0.02, 0.05))

	# Chained seal lines across monolith
	_draw_line_px(img, Vector2(w * 0.34, h * 0.32), Vector2(w * 0.78, h * 0.62), 3.5, Color(0.86, 0.48, 1.0, 0.75))
	_draw_line_px(img, Vector2(w * 0.78, h * 0.32), Vector2(w * 0.34, h * 0.62), 3.5, Color(0.86, 0.48, 1.0, 0.75))
	_draw_glow_orb(img, rift_c, 28.0, Color(0.92, 0.60, 1.0, 0.65))


static func _paint_future_02_art(img: Image, w: int, h: int) -> void:
	# Celestial Glacial Citadel & Starlight Aurora Peaks (Future Mode 02 - Distinct from Mode 01)
	var star_c := Vector2(w * 0.52, h * 0.32)
	for y in range(h):
		var v := float(y) / float(h)
		var base := Color(0.025, 0.045, 0.095).lerp(Color(0.08, 0.20, 0.34), clampf(v * 1.15, 0.0, 1.0))
		for x in range(w):
			var aurora := exp(-pow((v - 0.32 - 0.06 * sin(float(x) * 0.025)) * 7.0, 2.0)) * 0.28
			var d := Vector2(x, y).distance_to(star_c)
			var col := base + Color(0.32, 0.74, 0.98) * (aurora + exp(-d * 0.022) * 0.45)
			col.a = 1.0
			img.set_pixel(x, y, col)

	# Jagged alpine spires + floating citadel silhouette
	_fill_ridge(img, w, h, 0.58, 0.18, 0.032, 0.4, Color(0.05, 0.10, 0.17))
	_fill_ridge(img, w, h, 0.72, 0.08, 0.020, 2.7, Color(0.025, 0.05, 0.09))
	_draw_solid_rect(img, Rect2(w * 0.48, h * 0.26, 20, 62), Color(0.035, 0.07, 0.13))
	_fill_poly_tri(img, Vector2(w * 0.46, h * 0.26), Vector2(w * 0.54, h * 0.26), Vector2(w * 0.50, h * 0.14), Color(0.035, 0.07, 0.13))
	for i in range(22):
		var sx := fmod(float(i * 89 + 19), float(w))
		var sy := fmod(float(i * 47 + 11), float(h * 0.55))
		_draw_glow_orb(img, Vector2(sx, sy), 2.5, Color(0.72, 0.92, 1.0, 0.7))


static func _fill_ridge(img: Image, w: int, h: int, base_y_norm: float, amp: float, freq: float, phase: float, col: Color) -> void:
	for x in range(w):
		var y_top := int((base_y_norm - amp * absf(sin(float(x) * freq + phase)) - amp * 0.45 * cos(float(x) * freq * 2.3)) * h)
		y_top = clampi(y_top, 0, h - 1)
		for y in range(y_top, h):
			img.set_pixel(x, y, col)


static func _draw_solid_rect(img: Image, rect: Rect2, col: Color) -> void:
	var x0 := maxi(0, int(rect.position.x))
	var y0 := maxi(0, int(rect.position.y))
	var x1 := mini(img.get_width(), int(rect.end.x))
	var y1 := mini(img.get_height(), int(rect.end.y))
	for y in range(y0, y1):
		for x in range(x0, x1):
			img.set_pixel(x, y, col)


static func _draw_glow_orb(img: Image, c: Vector2, r: float, col: Color) -> void:
	var min_x := maxi(0, int(c.x - r - 1))
	var max_x := mini(img.get_width() - 1, int(c.x + r + 1))
	var min_y := maxi(0, int(c.y - r - 1))
	var max_y := mini(img.get_height() - 1, int(c.y + r + 1))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= r:
				var falloff := 1.0 - (d / r)
				var a := col.a * (falloff * falloff if col.a < 0.99 else 1.0)
				var dst := img.get_pixel(x, y)
				img.set_pixel(x, y, dst.blend(Color(col.r, col.g, col.b, a)))


static func _draw_line_px(img: Image, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.001:
		return
	var r := width * 0.5
	var min_x := maxi(0, int(minf(a.x, b.x) - r - 1))
	var max_x := mini(img.get_width() - 1, int(maxf(a.x, b.x) + r + 1))
	var min_y := maxi(0, int(minf(a.y, b.y) - r - 1))
	var max_y := mini(img.get_height() - 1, int(maxf(a.y, b.y) + r + 1))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			if p.distance_to(a + ab * t) <= r:
				var dst := img.get_pixel(x, y)
				img.set_pixel(x, y, dst.blend(col))


static func _fill_poly_tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var min_x := maxi(0, int(minf(a.x, minf(b.x, c.x))))
	var max_x := mini(img.get_width() - 1, int(maxf(a.x, maxf(b.x, c.x))))
	var min_y := maxi(0, int(minf(a.y, minf(b.y, c.y))))
	var max_y := mini(img.get_height() - 1, int(maxf(a.y, maxf(b.y, c.y))))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), a, b, c):
				img.set_pixel(x, y, col)


static func _apply_cinematic_vignette(img: Image, w: int, h: int) -> void:
	var cx := float(w) * 0.5
	var cy := float(h) * 0.5
	var max_d := Vector2(cx, cy).length()
	for y in range(h):
		for x in range(w):
			var d := Vector2(float(x) - cx, float(y) - cy).length() / max_d
			if d > 0.52:
				var dark := clampf((d - 0.52) / 0.48, 0.0, 1.0) * 0.72
				var col := img.get_pixel(x, y)
				img.set_pixel(x, y, col.lerp(Color(0.02, 0.022, 0.035), dark))
