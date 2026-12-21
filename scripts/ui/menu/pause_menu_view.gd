class_name PauseMenuView
extends Control
## Pause card and reusable Controls reference panel (also openable standalone from Title Screen).

signal resume_pressed
signal restart_pressed
signal title_pressed
signal controls_closed
signal hover_sfx
signal confirm_sfx

const CONTROL_PAIRS: Array[Array] = [
	["Move", "A / D"],
	["Jump / Drop", "Space / S+Space"],
	["Dash", "Shift"],
	["Slash / Execute", "LMB / J"],
	["Guard-Break", "Hold LMB / F / MMB"],
	["Air Pogo", "S + LMB (Air)"],
	["Siper Parry", "RMB / K"],
	["Cyber-Musket", "E / L (50%+)"],
	["Flask (×2)", "Q"],
	["HUD / Pause", "F1 / ESC / P"],
]

var _hdr_lbl: Label
var _pause_buttons: VBoxContainer
var _controls_box: VBoxContainer
var _standalone_controls: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func open_pause() -> void:
	_standalone_controls = false
	_hdr_lbl.text = "PAUSED"
	_pause_buttons.visible = true
	_controls_box.visible = false
	visible = true


func open_controls_standalone() -> void:
	_standalone_controls = true
	_hdr_lbl.text = "CONTROLS"
	_pause_buttons.visible = false
	_controls_box.visible = true
	visible = true


func is_standalone_controls() -> bool:
	return visible and _standalone_controls


func close_controls_or_resume() -> void:
	if _standalone_controls:
		visible = false
		_standalone_controls = false
		controls_closed.emit()
	elif _controls_box.visible:
		_controls_box.visible = false
		_pause_buttons.visible = true
		_hdr_lbl.text = "PAUSED"
	else:
		resume_pressed.emit()


func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.015, 0.02, 0.055, 0.72)
	add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(348.0, 0.0)
	card.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_window_style())
	center.add_child(card)
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override(&"separation", 8)
	card.add_child(root_v)

	_hdr_lbl = Label.new()
	_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_hdr_lbl, 22, OttomanUIStyle.BRASS_BRIGHT, &"black", 2)
	_hdr_lbl.text = "PAUSED"
	root_v.add_child(_hdr_lbl)
	root_v.add_child(OttomanUIStyle.make_divider(268.0, 2.0, OttomanUIStyle.BRASS))

	_pause_buttons = VBoxContainer.new()
	_pause_buttons.add_theme_constant_override(&"separation", 5)
	_pause_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root_v.add_child(_pause_buttons)
	_pause_buttons.add_child(_make_btn("RESUME", 34.0, func() -> void: resume_pressed.emit()))
	_pause_buttons.add_child(_make_btn("RESTART CHAPTER", 34.0, func() -> void: restart_pressed.emit()))
	_pause_buttons.add_child(_make_btn("CONTROLS", 34.0, func() -> void: _hdr_lbl.text = "CONTROLS"; _pause_buttons.visible = false; _controls_box.visible = true))
	_pause_buttons.add_child(_make_btn("TITLE SCREEN", 34.0, func() -> void: title_pressed.emit()))

	_controls_box = VBoxContainer.new()
	_controls_box.visible = false
	_controls_box.add_theme_constant_override(&"separation", 7)
	root_v.add_child(_controls_box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 4)
	_controls_box.add_child(grid)
	for pair in CONTROL_PAIRS:
		var k_lbl := Label.new(); OttomanUIStyle.style_label(k_lbl, 11, OttomanUIStyle.BRASS, &"semibold", 1); k_lbl.text = String(pair[0])
		var v_lbl := Label.new(); OttomanUIStyle.style_label(v_lbl, 11, OttomanUIStyle.IVORY, &"medium", 1); v_lbl.text = String(pair[1])
		grid.add_child(k_lbl); grid.add_child(v_lbl)
	var back_btn := _make_btn("BACK", 34.0, close_controls_or_resume)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_controls_box.add_child(back_btn)


func _make_btn(text: String, h: float, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = text; btn.custom_minimum_size = Vector2(268.0, h)
	OttomanUIStyle.style_button(btn, 12)
	btn.mouse_entered.connect(func() -> void: hover_sfx.emit())
	btn.pressed.connect(func() -> void: confirm_sfx.emit(); cb.call())
	return btn
