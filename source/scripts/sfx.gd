extends Node
# Tiny synthesized sound bank, played from a small round-robin player pool.

var streams: Dictionary = {}
var players: Array = []
var idx := 0

func _ready() -> void:
	for n in ["tap", "good", "perfect", "combo", "bad", "heart", "over", "best"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)

func play(sound: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if not streams.has(sound) or players.is_empty():
		return
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = streams[sound]
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.volume_db = linear_to_db(clampf(vol, 0.02, 1.0))
	p.play()

func buzz(ms: int = 18) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
