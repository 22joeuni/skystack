extends Node2D
# SKYSTACK - one tight loop: time the drop, land clean, build the combo, don't topple.

const Palette = preload("res://scripts/palette.gd")

const BLOCK_H := 46.0
const BASE_W := 300.0
const MIN_W := 34.0
const GRAVITY := 4600.0
const HOVER := 3.6          # blocks of air between the mover and the landing line

enum State { TITLE, READY, FALLING, OVER }

var state: int = State.TITLE

var blocks: Array = []          # {x, y, w, lv}
var mover: Dictionary = {}
var faller: Dictionary = {}
var level := 0
var score := 0
var best := 0
var combo := 0
var best_combo := 0
var hearts := 3
var time_left := 0.0
var time_max := 3.0
var world_y := 0.0
var world_target := 0.0
var topple := 0.0
var topple_dir := 1.0
var over_delay := 0.0
var shake := 0.0
var flash := 0.0
var pop := 0.0
var new_best := false
var t := 0.0
var last_tap := -100.0
var ground_y := 1100.0
var bg: GradientTexture2D
var dots: Array = []
var particles: Array = []
var floats: Array = []
var sb_cache: StyleBoxFlat
var f_head: Font
var glow_tex: GradientTexture2D
var last_landing := Vector2.ZERO
var demo := false
var debug := false

func _ready() -> void:
	sb_cache = StyleBoxFlat.new()
	f_head = load("res://assets/fonts/Baloo2-800.ttf")
	_build_background()
	_build_glow()
	_load_best()
	_reset_title()
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("window.location.search", true)
		if q is String and (q as String).find("debug") != -1:
			debug = true
		if q is String and (q as String).find("demo") != -1:
			demo = true
			print("SKYSTACK demo mode on")
			_start_run()
	set_process(true)

func _build_background() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Palette.BG_TOP, Palette.BG_MID, Palette.BG_BOTTOM])
	bg = GradientTexture2D.new()
	bg.gradient = g
	bg.fill_from = Vector2(0, 0)
	bg.fill_to = Vector2(0, 1)
	bg.width = 8
	bg.height = 512
	dots.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for i in 46:
		dots.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(0.8, 2.2),
			"a": rng.randf_range(0.05, 0.22),
			"p": rng.randf_range(0.0, TAU),
		})

func _build_glow() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(Palette.BLUE_LIGHT, 0.20), Color(Palette.BLUE, 0.07), Color(Palette.BLUE, 0.0)])
	glow_tex = GradientTexture2D.new()
	glow_tex.gradient = g
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	glow_tex.width = 256
	glow_tex.height = 256

func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://skystack.cfg") == OK:
		best = int(cfg.get_value("score", "best", 0))
		best_combo = int(cfg.get_value("score", "best_combo", 0))

func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("score", "best", best)
	cfg.set_value("score", "best_combo", best_combo)
	cfg.save("user://skystack.cfg")

func _reset_title() -> void:
	var vs := get_viewport_rect().size
	ground_y = vs.y - 84.0
	blocks.clear()
	mover.clear()
	faller.clear()
	particles.clear()
	floats.clear()
	score = 0
	combo = 0
	level = 0
	hearts = 3
	world_y = 0.0
	world_target = 0.0
	topple = 0.0
	over_delay = 0.0
	new_best = false
	state = State.TITLE

func _start_run() -> void:
	var vs := get_viewport_rect().size
	ground_y = vs.y - 84.0
	blocks.clear()
	particles.clear()
	floats.clear()
	score = 0
	combo = 0
	level = 0
	hearts = 3
	world_y = 0.0
	world_target = 0.0
	topple = 0.0
	over_delay = 0.0
	shake = 0.0
	new_best = false
	blocks.append({"x": vs.x * 0.5, "y": ground_y, "w": BASE_W, "lv": 0})
	_spawn_mover()
	state = State.READY

func _spawn_mover() -> void:
	var vs := get_viewport_rect().size
	var top: Dictionary = blocks[blocks.size() - 1]
	var w: float = top["w"]
	var from_left := (level % 2) == 0
	var speed: float = minf(300.0 + level * 17.0, 690.0)
	var start_x: float = 40.0 + w * 0.5 if from_left else vs.x - 40.0 - w * 0.5
	mover = {
		"x": start_x,
		"y": top["y"] - BLOCK_H * HOVER,
		"w": w,
		"dir": 1.0 if from_left else -1.0,
		"speed": speed,
	}
	time_max = maxf(1.45, 3.0 - level * 0.045)
	time_left = time_max

func _process(delta: float) -> void:
	t += delta
	shake = maxf(0.0, shake - delta * 3.2)
	flash = maxf(0.0, flash - delta * 3.6)
	pop = maxf(0.0, pop - delta * 3.0)
	world_y = lerpf(world_y, world_target, 1.0 - exp(-delta * 9.0))

	if state == State.READY:
		var vs := get_viewport_rect().size
		var half: float = mover["w"] * 0.5
		mover["x"] += mover["dir"] * mover["speed"] * delta
		if mover["x"] > vs.x - 32.0 - half:
			mover["x"] = vs.x - 32.0 - half
			mover["dir"] = -1.0
		elif mover["x"] < 32.0 + half:
			mover["x"] = 32.0 + half
			mover["dir"] = 1.0
		time_left -= delta
		if demo and absf(mover["x"] - blocks[blocks.size() - 1]["x"]) < maxf(7.0, mover["speed"] * delta * 1.2):
			_drop()
		elif time_left <= 0.0:
			_drop()
	elif state == State.FALLING:
		faller["vy"] += GRAVITY * delta
		faller["y"] += faller["vy"] * delta
		var top: Dictionary = blocks[blocks.size() - 1]
		var land_y: float = top["y"] - BLOCK_H
		if faller["y"] >= land_y:
			faller["y"] = land_y
			_resolve_landing()
	elif state == State.OVER:
		over_delay += delta
		topple = minf(1.0, topple + delta * 1.9)
		if topple > 0.15:
			world_y += delta * 120.0 * topple

	_update_particles(delta)
	if debug and int(t * 2.0) != int((t - delta) * 2.0):
		print("DBG state=%d lvl=%d mover=%s top=%s world=%.1f" % [state, level, str(mover.get("x", -1)) + "," + str(mover.get("y", -1)), str(blocks[blocks.size() - 1]["x"]) + "," + str(blocks[blocks.size() - 1]["y"]) if blocks.size() > 0 else "none", world_y])
	queue_redraw()

func _update_particles(delta: float) -> void:
	var keep: Array = []
	for p in particles:
		p["life"] -= delta
		if p["life"] > 0.0:
			p["pos"] += p["vel"] * delta
			p["vel"].y += 1100.0 * delta
			p["vel"] *= 0.99
			keep.append(p)
	particles = keep
	var keepf: Array = []
	for f in floats:
		f["life"] -= delta
		f["y"] -= 46.0 * delta
		if f["life"] > 0.0:
			keepf.append(f)
	floats = keepf

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_tap()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_tap()

func _tap() -> void:
	if t - last_tap < 0.09:
		return
	last_tap = t
	if state == State.TITLE:
		_start_run()
		Sfx.play("tap")
	elif state == State.READY:
		_drop()
	elif state == State.OVER and over_delay > 0.75:
		_start_run()
		Sfx.play("tap")

func _drop() -> void:
	if state != State.READY:
		return
	if demo:
		mover["x"] = blocks[blocks.size() - 1]["x"]
	state = State.FALLING
	faller = {"x": mover["x"], "y": mover["y"], "w": mover["w"], "vy": 120.0}
	Sfx.play("tap", randf_range(0.96, 1.05), 0.7)
	Sfx.buzz(8)

func _resolve_landing() -> void:
	var below: Dictionary = blocks[blocks.size() - 1]
	var bx: float = below["x"]
	var bw: float = below["w"]
	var fx: float = faller["x"]
	var fw: float = faller["w"]
	var left: float = maxf(fx - fw * 0.5, bx - bw * 0.5)
	var right: float = minf(fx + fw * 0.5, bx + bw * 0.5)
	var overlap: float = right - left
	var err: float = absf(fx - bx)
	var land_y: float = below["y"] - BLOCK_H
	last_landing = Vector2(fx, land_y)

	if overlap < 6.0:
		_topple(signf(fx - bx))
		return

	var ratio: float = overlap / bw
	var perfect: bool = err <= maxf(5.0, bw * 0.07)

	if perfect:
		combo += 1
		best_combo = maxi(best_combo, combo)
		var regrow: float = minf(BASE_W, bw + 9.0)
		blocks.append({"x": bx, "y": land_y, "w": regrow, "lv": level + 1})
		score += 15 + combo * 8
		pop = 1.0
		flash = 1.0
		_burst(last_landing, Palette.MINT if combo < 2 else Palette.ORANGE, 16 + mini(combo, 6) * 2)
		if combo >= 2:
			Sfx.play("combo", clampf(1.0 + combo * 0.06, 1.0, 1.9), 0.9)
			_float("x%d" % combo, last_landing + Vector2(0, -86), Palette.ORANGE, 30)
		else:
			Sfx.play("perfect", 1.0, 0.9)
		_float("PERFECT", last_landing + Vector2(0, -124), Palette.MINT, 26)
		Sfx.buzz(12)
	else:
		combo = 0
		blocks.append({"x": (left + right) * 0.5, "y": land_y, "w": overlap, "lv": level + 1})
		score += 10
		if ratio < 0.62:
			hearts -= 1
			shake = 1.0
			_burst(last_landing, Palette.RED, 12)
			_float("-1", last_landing + Vector2(0, -104), Palette.RED, 30)
			Sfx.play("bad", 1.0, 0.85)
			Sfx.play("heart", 1.0, 0.8)
			Sfx.buzz(30)
		else:
			Sfx.play("good", 1.0, 0.7)

	if hearts <= 0:
		_topple(signf(fx - bx))
		return
	if blocks[blocks.size() - 1]["w"] < MIN_W:
		_topple(signf(fx - bx))
		return

	level += 1
	var top: Dictionary = blocks[blocks.size() - 1]
	var screen_top: float = top["y"] + world_y
	if screen_top < 620.0:
		world_target = world_y + (620.0 - screen_top)
	_spawn_mover()
	state = State.READY

func _topple(dir: float) -> void:
	state = State.OVER
	topple = 0.0
	topple_dir = 1.0 if dir >= 0.0 else -1.0
	over_delay = 0.0
	shake = 1.4
	Sfx.play("heart", 1.0, 0.9)
	Sfx.play("over", 1.0, 0.9)
	Sfx.buzz(90)
	if score > best:
		best = score
		new_best = true
		Sfx.play("best", 1.0, 0.8)
	_save_best()
	_burst(Vector2(get_viewport_rect().size.x * 0.5, 700.0), Palette.ORANGE, 26)

func _burst(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(120.0, 520.0)
		particles.append({
			"pos": pos + Vector2(randf_range(-10, 10), randf_range(-8, 8)),
			"vel": Vector2(cos(a) * s, sin(a) * s - 120.0),
			"life": randf_range(0.35, 0.75),
			"max": 0.75,
			"color": color,
			"r": randf_range(2.0, 5.0),
		})

func _float(text: String, pos: Vector2, color: Color, size: int) -> void:
	var kept: Array = []
	for f in floats:
		if f["text"] != text:
			kept.append(f)
	floats = kept
	floats.append({"text": text, "x": pos.x, "y": pos.y, "life": 0.85, "max": 0.85, "color": color, "size": size})

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var vs := get_viewport_rect().size
	var shake_off := Vector2.ZERO
	if shake > 0.0:
		shake_off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 10.0

	draw_texture_rect(bg, Rect2(Vector2.ZERO, vs), false)

	for d in dots:
		var a: float = d["a"] * (0.65 + 0.35 * sin(t * 0.9 + d["p"]))
		draw_circle(Vector2(d["x"] * vs.x, d["y"] * vs.y), d["r"], Color(1, 1, 1, a))

	if glow_tex != null:
		var gw: float = vs.x * 1.7
		draw_texture_rect(glow_tex, Rect2(vs.x * 0.5 - gw * 0.5, vs.y * 0.52 - gw * 0.5, gw, gw), false, Color(1, 1, 1, 0.5))

	if state != State.TITLE:
		draw_rect(Rect2(0, vs.y - 84.0, vs.x, 84.0), Color(Palette.INK, 0.55))
		draw_rect(Rect2(0, vs.y - 86.0, vs.x, 2.0), Color(Palette.ORANGE, 0.35))

	var pivot := Vector2(vs.x * 0.5, ground_y + world_y)
	_draw_tower(vs, shake_off, pivot)

	if state == State.READY:
		_draw_mover(vs, shake_off)
	elif state == State.FALLING:
		_draw_block(faller["x"] + shake_off.x, faller["y"] + world_y + shake_off.y, faller["w"], level + 1, true, true)

	_draw_particles(shake_off)
	_draw_floats()

	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(1, 1, 1, 0.06 * flash))

func _draw_tower(vs: Vector2, shake_off: Vector2, pivot: Vector2) -> void:
	var rot: float = topple_dir * topple * topple * 1.15
	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var pos := Vector2(b["x"], b["y"] + world_y) + shake_off
		if topple > 0.0:
			var rel := pos - pivot
			pos = pivot + rel.rotated(rot)
		_draw_block(pos.x, pos.y, b["w"], b["lv"], i == blocks.size() - 1)

func _draw_block(cx: float, cy: float, w: float, lv: int, top_glow: bool, active: bool = false) -> void:
	var body: Color = Palette.BLUE.lerp(Palette.BLUE_LIGHT, 0.18 + 0.22 * float(lv % 3))
	if lv % 5 == 0:
		body = Palette.ORANGE.lerp(Palette.ORANGE_DEEP, 0.35)
	if active:
		body = Palette.ORANGE.lerp(Color("#ffc46b"), 0.35)
	var rect := Rect2(cx - w * 0.5, cy - BLOCK_H * 0.5, w, BLOCK_H)

	if top_glow:
		sb_cache.bg_color = Color(body.lightened(0.25), 0.30)
		sb_cache.set_corner_radius_all(14)
		draw_style_box(sb_cache, Rect2(rect.position - Vector2(6, 6), rect.size + Vector2(12, 12)))

	sb_cache.bg_color = Palette.INK.lerp(body.darkened(0.45), 0.35)
	sb_cache.set_corner_radius_all(10)
	draw_style_box(sb_cache, Rect2(rect.position + Vector2(0, 4), rect.size))

	sb_cache.bg_color = body
	sb_cache.set_corner_radius_all(10)
	draw_style_box(sb_cache, rect)

	sb_cache.bg_color = body.lightened(0.28)
	sb_cache.set_corner_radius_all(9)
	draw_style_box(sb_cache, Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x - 6, 7)))

	draw_rect(Rect2(rect.position + Vector2(10, rect.size.y - 8), Vector2(maxf(4.0, rect.size.x - 20), 3)), Color(Palette.INK, 0.18))

func _draw_mover(vs: Vector2, shake_off: Vector2) -> void:
	var mx: float = mover["x"] + shake_off.x
	var my: float = mover["y"] + world_y + shake_off.y
	var mw: float = mover["w"]
	var top: Dictionary = blocks[blocks.size() - 1]
	var land_y: float = top["y"] + world_y - BLOCK_H + shake_off.y

	var y: float = my + BLOCK_H * 0.5 + 6.0
	while y < land_y - 12.0:
		draw_line(Vector2(mx, y), Vector2(mx, minf(y + 10.0, land_y - 12.0)), Color(1, 1, 1, 0.10), 2.0)
		y += 20.0

	var tx: float = top["x"] + shake_off.x
	var tw: float = top["w"]
	draw_line(Vector2(tx - tw * 0.5, land_y), Vector2(tx + tw * 0.5, land_y), Color(Palette.ORANGE, 0.35), 2.0)

	_draw_block(mx, my, mw, level + 1, true, true)

	var frac: float = clampf(time_left / time_max, 0.0, 1.0)
	var col: Color = Palette.MINT.lerp(Palette.ORANGE, 1.0 - frac)
	if frac < 0.3:
		col = col.lerp(Palette.RED, (0.3 - frac) / 0.3)
	var bar_w: float = maxf(40.0, mw)
	sb_cache.bg_color = Color(Palette.INK, 0.55)
	sb_cache.set_corner_radius_all(4)
	draw_style_box(sb_cache, Rect2(mx - bar_w * 0.5, my + BLOCK_H * 0.5 + 10.0, bar_w, 7.0))
	sb_cache.bg_color = col
	sb_cache.set_corner_radius_all(4)
	draw_style_box(sb_cache, Rect2(mx - bar_w * 0.5, my + BLOCK_H * 0.5 + 10.0, maxf(6.0, bar_w * frac), 7.0))

func _draw_particles(shake_off: Vector2) -> void:
	for p in particles:
		var a: float = clampf(p["life"] / p["max"], 0.0, 1.0)
		draw_circle(p["pos"] + shake_off + Vector2(0, world_y), p["r"] * (0.4 + a), Color(p["color"], a))

func _draw_floats() -> void:
	for f in floats:
		var a: float = clampf(f["life"] / f["max"], 0.0, 1.0)
		var w := 400.0
		draw_string(f_head, Vector2(f["x"] - w * 0.5, f["y"] + world_y), f["text"], HORIZONTAL_ALIGNMENT_CENTER, w, f["size"], Color(f["color"], a))
