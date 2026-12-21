class_name VictoryOverlayView
extends Control
## Chapter I completion & epilogue card with clear time and Chapter II tease.

signal replay_pressed
signal title_pressed
signal hover_sfx
signal confirm_sfx

var _title_lbl: Label
var _time_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func open(chapter_title_text: String, elapsed_sec: float) -> void:
	_title_lbl.text = Chapter01Story.EPILOGUE_SUBTITLE if chapter_title_text.is_empty() else chapter_title_text
	var total := maxi(0, int(round(elapsed_sec)))
	_time_lbl.text = "CLEAR TIME   %02d:%02d" % [int(total / 60.0), total % 60]
	visible = true


func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.02, 0.055, 0.78)
	add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 0.0)
	card.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_window_style())
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	card.add_child(vb)

	var hdr := Label.new(); hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(hdr, 24, OttomanUIStyle.BRASS_BRIGHT, &"black", 2)
	hdr.text = Chapter01Story.EPILOGUE_HEADER; vb.add_child(hdr)

	_title_lbl = Label.new(); _title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_title_lbl, 11, OttomanUIStyle.TURQUOISE_BRIGHT, &"semibold", 1)
	_title_lbl.text = Chapter01Story.EPILOGUE_SUBTITLE; vb.add_child(_title_lbl)

	_time_lbl = Label.new(); _time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_time_lbl, 13, OttomanUIStyle.IVORY, &"bold", 1)
	_time_lbl.text = "CLEAR TIME   00:00"; vb.add_child(_time_lbl)

	var div := OttomanUIStyle.make_divider(340.0, 2.0, OttomanUIStyle.BRASS)
	div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; vb.add_child(div)

	var body := Label.new(); body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.custom_minimum_size = Vector2(400.0, 0.0)
	OttomanUIStyle.style_label(body, 11, OttomanUIStyle.IVORY, &"medium", 1)
	body.text = Chapter01Story.EPILOGUE_BODY; vb.add_child(body)

	var next_pill := PanelContainer.new()
	next_pill.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_flat_box(Color(0.03, 0.12, 0.16, 0.90), OttomanUIStyle.TURQUOISE, 1, 10.0, 4.0))
	var next_lbl := Label.new(); next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(next_lbl, 10, OttomanUIStyle.TURQUOISE_BRIGHT, &"bold", 1)
	next_lbl.text = Chapter01Story.EPILOGUE_NEXT_TEASE; next_pill.add_child(next_lbl); vb.add_child(next_pill)

	var thanks := Label.new(); thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(thanks, 10, OttomanUIStyle.MUTED, &"semibold", 1)
	thanks.text = "v0.1 DEMO COMPLETE  —  THANK YOU FOR PLAYING"; vb.add_child(thanks)

	var btns := VBoxContainer.new(); btns.add_theme_constant_override(&"separation", 5)
	btns.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; vb.add_child(btns)
	btns.add_child(_make_btn("REPLAY CHAPTER", 36.0, func() -> void: replay_pressed.emit()))
	btns.add_child(_make_btn("TITLE SCREEN", 34.0, func() -> void: title_pressed.emit()))


func _make_btn(text: String, h: float, cb: Callable) -> Button:
	var btn := Button.new(); btn.text = text; btn.custom_minimum_size = Vector2(264.0, h)
	OttomanUIStyle.style_button(btn, 12)
	btn.mouse_entered.connect(func() -> void: hover_sfx.emit())
	btn.pressed.connect(func() -> void: confirm_sfx.emit(); cb.call())
	return btn
