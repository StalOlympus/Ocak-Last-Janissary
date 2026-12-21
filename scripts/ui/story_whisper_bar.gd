class_name StoryWhisperBar
extends PanelContainer
## Non-blocking top-center whisper bar for brief in-level character lines.

var _accent_bar: ColorRect
var _speaker_lbl: Label
var _line_lbl: Label
var _tween: Tween


func _init() -> void:
	name = "StoryWhisperBar"
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -260.0
	offset_right = 260.0
	offset_top = 102.0
	offset_bottom = 136.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override(&"panel", OttomanUIStyle.make_flat_box(Color(0.025, 0.035, 0.08, 0.86), Color(0.85, 0.69, 0.38, 0.42), 1, 10.0, 5.0))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 9)
	add_child(row)

	_accent_bar = ColorRect.new()
	_accent_bar.custom_minimum_size = Vector2(3.0, 20.0)
	_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_accent_bar)

	var text_box := HBoxContainer.new()
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override(&"separation", 8)
	row.add_child(text_box)

	_speaker_lbl = Label.new()
	_speaker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_speaker_lbl, 10, OttomanUIStyle.BRASS_BRIGHT, &"black", 1)
	text_box.add_child(_speaker_lbl)

	_line_lbl = Label.new()
	_line_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	OttomanUIStyle.style_label(_line_lbl, 11, OttomanUIStyle.IVORY, &"semibold", 1)
	text_box.add_child(_line_lbl)


func show_whisper(speaker: String, text: String, accent: Color, duration: float = 3.6) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_accent_bar.color = accent
	_speaker_lbl.text = speaker + "  ›"
	_speaker_lbl.add_theme_color_override(&"font_color", accent)
	_line_lbl.text = text
	visible = true
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(duration)
	_tween.tween_property(self, "modulate:a", 0.0, 0.50).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)
