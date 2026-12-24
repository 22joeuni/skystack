extends Control
# All the on-screen text and chrome. Drawn by hand so it stays crisp at any phone size.

const Palette = preload("res://scripts/palette.gd")

var game: Node2D
var f_head: Font
var f_body: Font
var shown_score := 0
var score_pop := 0.0
var hearts_shake := 0.0
var shown_hearts := 3

func _ready() -> void:
	game = get_tree().current_scene
	f_head = load("res://assets/fonts/Baloo2-800.ttf")
	f_body = load("res://assets/fonts/Nunito-700.ttf")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if game == null:
		game = get_tree().current_scene
	score_pop = maxf(0.0, score_pop - delta * 4.0)
	hearts_shake = maxf(0.0, hearts_shake - delta * 3.5)
	if game != null:
		if game.score > shown_score:
			score_pop = 1.0
		shown_score = game.score
		if game.hearts < shown_hearts:
			hearts_shake = 1.0
		shown_hearts = game.hearts
	queue_redraw()

func _draw() -> void:
	if game == null:
		return
	var vs := get_viewport_rect().size
	var w := vs.x

	if game.state == 0:  # TITLE
		_draw_title(vs)
		return

	var card_up: bool = game.state == 3 and game.over_delay > 0.45
	if card_up:
		_draw_over(vs)
		return

	_draw_hearts(Vector2(40.0, 62.0), game.hearts, 3)

	# best, top right
	_right_text("BEST %d" % game.best, 64.0, 22, Palette.CREAM, 0.55, f_body)

	# score, big and centered
	var pop_scale := 1.0 + 0.16 * score_pop
	var score_size := int(94 * pop_scale)
	var sy := 158.0
	_center_text(str(game.score), sy, score_size, Color(Palette.INK, 0.35), 1.0, f_head, 0.0, 5.0)
	_center_text(str(game.score), sy, score_size, Palette.CREAM, 1.0, f_head)

	# combo pill
	if game.combo >= 2:
		var pulse := 1.0 + 0.05 * sin(game.t * 9.0)
		var label := "COMBO x%d" % game.combo
		var size := 22
		var tw := f_body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pill_w := tw + 40.0 * pulse
		var pill_h := 36.0
		var y := 186.0
		sb(pill_w, pill_h, 18, Color(Palette.ORANGE, 0.22), Rect2(w * 0.5 - pill_w * 0.5, y, pill_w, pill_h))
		_center_text(label, y + 25.0, size, Color("#ffc46b"), 1.0, f_body)
	elif game.state == 1 and game.level == 0:
		_center_text("tap to drop", 196.0, 24, Palette.CREAM, 0.4 + 0.2 * sin(game.t * 3.0), f_body)



func _draw_title(vs: Vector2) -> void:
	var w := vs.x
	var h := vs.y
	var t: float = game.t
	draw_rect(Rect2(Vector2.ZERO, vs), Color(Palette.INK, 0.35))

	# a small idle stack above the wordmark
	var base_y := h * 0.30
	for i in 4:
		var ww := 190.0 - i * 34.0
		var yy := base_y - i * 30.0 + sin(t * 0.9 + i * 0.7) * 3.0
		var tints := [Palette.BLUE, Palette.BLUE_LIGHT, Palette.MINT, Palette.ORANGE]
		var tint: Color = tints[i]
		sb(ww, 24.0, 8, Color(tint, 0.85), Rect2(w * 0.5 - ww * 0.5, yy, ww, 24.0))

	var title_y := h * 0.47
	_center_text("SKYSTACK", title_y, 96, Color(Palette.INK, 0.5), 1.0, f_head, 0.0, 6.0)
	_center_text("SKYSTACK", title_y, 96, Palette.CREAM, 1.0, f_head)
	_center_text("stack clean  ·  build combos  ·  don't topple", title_y + 46.0, 22, Palette.ORANGE, 0.95, f_body)

	var rules_y := h * 0.62
	_center_text("TAP  to drop the block", rules_y, 24, Palette.CREAM, 0.8, f_body)
	_center_text("PERFECT  landing = combo + a wider block", rules_y + 36.0, 24, Palette.CREAM, 0.8, f_body)
	_center_text("3 HEARTS  ·  sloppy drops cost one", rules_y + 72.0, 24, Palette.CREAM, 0.8, f_body)

	var pulse := 0.55 + 0.45 * sin(t * 3.2)
	var play_y := h - 210.0
	var pw := 330.0
	sb(pw, 78.0, 26, Color(Palette.ORANGE, 0.22 * pulse), Rect2(w * 0.5 - pw * 0.5 - 3.0, play_y - 47.0, pw + 6.0, 84.0))
	sb(pw, 78.0, 26, Palette.ORANGE, Rect2(w * 0.5 - pw * 0.5, play_y - 44.0, pw, 78.0))
	_center_text("TAP TO START", play_y, 36, Palette.INK, 1.0, f_head)

	if game.best > 0:
		_center_text("best %d" % game.best, h - 96.0, 24, Palette.CREAM, 0.5, f_body)

func _draw_over(vs: Vector2) -> void:
	var a: float = clampf((game.over_delay - 0.45) / 0.35, 0.0, 1.0)
	if a <= 0.0:
		return
	var w := vs.x
	var h := vs.y
	draw_rect(Rect2(Vector2.ZERO, vs), Color(Palette.INK, 0.66 * a))

	var card_w := minf(w - 68.0, 540.0)
	var card_h := 430.0
	var card := Rect2(w * 0.5 - card_w * 0.5, h * 0.5 - card_h * 0.5 - 10.0, card_w, card_h)
	sb(card_w, card_h, 32, Color(Palette.BG_MID, 0.99 * a), card)
	sb(card_w * 0.42, 8.0, 4, Color(Palette.ORANGE, 0.9 * a), Rect2(card.position.x + card_w * 0.29, card.position.y, card_w * 0.42, 8.0))

	var y := card.position.y
	_center_text("TOWER DOWN", y + 78.0, 50, Palette.CREAM, a, f_head)
	_center_text("SCORE", y + 112.0, 18, Palette.CREAM, 0.45 * a, f_body)
	_center_text(str(game.score), y + 204.0, 96, Palette.ORANGE, a, f_head)

	if game.new_best:
		var bw := 200.0
		var by := y + 228.0
		sb(bw, 38.0, 19, Color(Palette.MINT, 0.18 * a), Rect2(w * 0.5 - bw * 0.5, by, bw, 38.0))
		_center_text("NEW BEST", by + 26.0, 20, Palette.MINT, a, f_body)
		_center_text("best %d   ·   best combo x%d" % [game.best, game.best_combo], y + 300.0, 22, Palette.CREAM, 0.55 * a, f_body)
	else:
		_center_text("best %d   ·   best combo x%d" % [game.best, game.best_combo], y + 258.0, 22, Palette.CREAM, 0.55 * a, f_body)

	var pulse := 0.6 + 0.4 * sin(game.t * 3.4)
	_center_text("TAP TO PLAY AGAIN", y + card_h - 56.0, 30, Palette.CREAM, (0.5 + 0.5 * pulse) * a, f_head)

func _draw_hearts(pos: Vector2, hearts: int, max_hearts: int) -> void:
	for i in max_hearts:
		var off := Vector2(i * 44.0, 0.0)
		if hearts_shake > 0.0:
			off += Vector2(randf_range(-2, 2), randf_range(-2, 2)) * hearts_shake
		var filled: bool = i < hearts
		var col: Color = Palette.RED if filled else Color(1, 1, 1, 0.14)
		_heart(pos + off, 13.0, col)

func _heart(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var ang := TAU * i / 24.0
		var x := 16.0 * pow(sin(ang), 3.0)
		var y := 13.0 * cos(ang) - 5.0 * cos(2.0 * ang) - 2.0 * cos(3.0 * ang) - cos(4.0 * ang)
		pts.append(c + Vector2(x, -y) * (s / 16.0))
	draw_colored_polygon(pts, col)

func sb(width: float, height: float, radius: int, color: Color, rect: Rect2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

func _center_text(text: String, y: float, size: int, color: Color, alpha: float, font: Font, dx: float = 0.0, dy: float = 0.0) -> void:
	var w := get_viewport_rect().size.x
	draw_string(font, Vector2(dx, y + dy), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(color, alpha))

func _right_text(text: String, y: float, size: int, color: Color, alpha: float, font: Font) -> void:
	var w := get_viewport_rect().size.x
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_RIGHT, w - 36.0, size, Color(color, alpha))
