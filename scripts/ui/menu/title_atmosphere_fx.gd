class_name TitleAtmosphereFX
extends Control
## Procedural diagonal storm rain streaks, rising Ocak embers, and subtle edge framing.

const RAIN_COUNT: int = 34
const EMBER_COUNT: int = 26

var _rain: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	for i in range(RAIN_COUNT):
		_rain.append({
			"x": _rng.randf(),
			"y": _rng.randf(),
			"len": _rng.randf_range(26.0, 58.0),
			"spd": _rng.randf_range(0.65, 1.35),
			"a": _rng.randf_range(0.10, 0.28),
		})
	for i in range(EMBER_COUNT):
		_embers.append({
			"x": _rng.randf_range(0.12, 0.98),
			"y": _rng.randf(),
			"spd": _rng.randf_range(0.035, 0.095),
			"sz": _rng.randf_range(1.6, 3.2),
			"phase": _rng.randf() * TAU,
			"teal": i % 3 == 0,
		})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for r in _rain:
		r["y"] = float(r["y"]) + float(r["spd"]) * delta
		r["x"] = float(r["x"]) - float(r["spd"]) * 0.19 * delta
		if float(r["y"]) > 1.08 or float(r["x"]) < -0.06:
			r["x"] = _rng.randf_range(0.05, 1.18)
			r["y"] = _rng.randf_range(-0.14, -0.02)
	for e in _embers:
		e["y"] = float(e["y"]) - float(e["spd"]) * delta
		if float(e["y"]) < -0.04:
			e["y"] = _rng.randf_range(1.01, 1.12)
			e["x"] = _rng.randf_range(0.12, 0.98)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	for r in _rain:
		var px := float(r["x"]) * w
		var py := float(r["y"]) * h
		var ln := float(r["len"])
		draw_line(Vector2(px, py), Vector2(px - ln * 0.19, py + ln), Color(0.58, 0.80, 0.94, float(r["a"])), 1.0)
	for e in _embers:
		var ex := float(e["x"]) * w + sin(_time * 1.9 + float(e["phase"])) * 10.0
		var ey := float(e["y"]) * h
		var alpha := clampf(sin(clampf(float(e["y"]), 0.0, 1.0) * PI), 0.0, 1.0) * 0.78
		var col := Color(0.094, 0.839, 0.816, alpha) if bool(e["teal"]) else Color(1.0, 0.698, 0.141, alpha)
		var sz := float(e["sz"])
		draw_rect(Rect2(ex - sz * 0.5, ey - sz * 0.5, sz, sz), col)
	draw_rect(Rect2(0.0, 0.0, w, 16.0), Color(0.01, 0.015, 0.04, 0.72))
	draw_rect(Rect2(0.0, h - 38.0, w, 38.0), Color(0.01, 0.015, 0.04, 0.78))
