class_name TechTestHUD
extends CanvasLayer

@export var player_path: NodePath

@onready var margin_container: MarginContainer = $MarginContainer
@onready var panel: PanelContainer = $MarginContainer/PanelContainer
@onready var status_label: Label = $MarginContainer/PanelContainer/VBoxContainer/StatusLabel
@onready var controls_label: Label = $MarginContainer/PanelContainer/VBoxContainer/ControlsLabel

var _player: PlayerController
var _artistic_stack: ArtisticPostProcessStack
var _picker_panel: PanelContainer
var _tm_buttons: Array[Button] = []
var _px_buttons: Array[Button] = []
var _ob_buttons: Array[Button] = []
var _exec_buttons: Array[Button] = []
var _style_normal: StyleBoxFlat
var _style_hover: StyleBoxFlat
var _style_active: StyleBoxFlat


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = get_node_or_null(player_path) as PlayerController
	_artistic_stack = get_parent().find_child("ArtisticPostProcess", true, false) as ArtisticPostProcessStack
	if margin_container:
		margin_container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if panel:
		panel.visible = false
	if status_label:
		OttomanUIStyle.style_label(status_label, 12, OttomanUIStyle.IVORY, &"semibold", 1)
	if controls_label:
		OttomanUIStyle.style_label(controls_label, 10, OttomanUIStyle.TURQUOISE, &"medium", 1)
		controls_label.text = "A/D Move | Space Jump | S+Space Drop | Shift Dash | LMB/J Slash/Exec | Hold Guard-Break | RMB/K Parry | E/L Tüfek | F1 HUD | F6 Debug | F4 Presets"

	if _artistic_stack:
		if not _artistic_stack.presets_changed.is_connected(_refresh_picker_highlights):
			_artistic_stack.presets_changed.connect(_refresh_picker_highlights)
		_build_preset_picker()
		_refresh_picker_highlights()


func _process(_delta: float) -> void:
	if panel and panel.visible and status_label:
		var hp_str := _player.get_hp_display() if _player else "♥♥♥"
		var state_str := _player.get_state_name() if _player else "N/A"
		var pips_str: String = _player.get_musket_pips_display() if _player else "[SESSİZLİK 0%]"
		var cd_parts: PackedStringArray = []
		if _player and _player.parry_cooldown_timer > 0.0:
			cd_parts.append("[Parry CD]")
		if _player and _player.movement and _player.movement.dash_cooldown_timer > 0.0:
			cd_parts.append("[Dash CD]")
		var cd_str := ("  |  " + " ".join(cd_parts)) if not cd_parts.is_empty() else ""
		var fx_str := ("  |  " + _artistic_stack.get_status_summary()) if _artistic_stack else ""
		status_label.text = "OCAK | %d FPS | HP: %s | %s | %s%s%s" % [
			Engine.get_frames_per_second(),
			hp_str,
			state_str,
			pips_str,
			cd_str,
			fx_str,
		]


func toggle_debug_bar() -> void:
	if panel:
		panel.visible = not panel.visible


func toggle_preset_picker() -> void:
	if _picker_panel == null:
		return
	_picker_panel.visible = not _picker_panel.visible
	if _picker_panel.visible:
		_refresh_picker_highlights()


func is_preset_picker_visible() -> bool:
	return _picker_panel != null and _picker_panel.visible


func _build_preset_picker() -> void:
	_style_normal = _make_button_style(Color(0.06, 0.08, 0.16, 0.90), Color(0.28, 0.34, 0.52, 0.85))
	_style_hover = _make_button_style(Color(0.10, 0.16, 0.28, 0.95), Color(0.831, 0.635, 0.298, 0.90))
	_style_active = _make_button_style(Color(0.07, 0.28, 0.32, 0.98), Color(0.094, 0.839, 0.816, 1.0))

	var panel_style := StyleBoxFlat.new()
	panel_style.content_margin_left = 10.0
	panel_style.content_margin_top = 8.0
	panel_style.content_margin_right = 10.0
	panel_style.content_margin_bottom = 8.0
	panel_style.bg_color = Color(0.045, 0.058, 0.125, 0.90)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.831373, 0.635294, 0.298039, 0.90)

	_picker_panel = PanelContainer.new()
	_picker_panel.name = "PresetPickerPanel"
	_picker_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picker_panel.visible = false
	_picker_panel.anchor_left = 1.0
	_picker_panel.anchor_right = 1.0
	_picker_panel.anchor_top = 0.0
	_picker_panel.anchor_bottom = 0.0
	_picker_panel.offset_left = -456.0
	_picker_panel.offset_top = 86.0
	_picker_panel.offset_right = -12.0
	_picker_panel.offset_bottom = 526.0
	_picker_panel.add_theme_stylebox_override(&"panel", panel_style)
	add_child(_picker_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override(&"separation", 4)
	_picker_panel.add_child(root_vbox)

	var title := Label.new()
	title.text = "VISUAL PRESETS  (Click or F2 / F3 / F5  |  F4 / ESC Close)"
	OttomanUIStyle.style_label(title, 11, OttomanUIStyle.BRASS_BRIGHT, &"bold", 1)
	root_vbox.add_child(title)

	_tm_buttons = _add_preset_section(
		root_vbox,
		"Tonemapper (F2)",
		_artistic_stack.get_tonemapper_preset_names(),
		func(idx: int) -> void: _artistic_stack.select_tonemapper_preset(idx)
	)
	_px_buttons = _add_preset_section(
		root_vbox,
		"ProPixelizer (F5)",
		_artistic_stack.get_propixelizer_preset_names(),
		func(idx: int) -> void: _artistic_stack.select_propixelizer_preset(idx)
	)
	_ob_buttons = _add_preset_section(
		root_vbox,
		"OneBit Mode (F3)",
		_artistic_stack.get_onebit_preset_names(),
		func(idx: int) -> void: _artistic_stack.select_onebit_preset(idx)
	)
	_exec_buttons = _add_preset_section(
		root_vbox,
		"Execution Slow-Mo 1-Bit",
		_artistic_stack.get_execution_style_names(),
		func(idx: int) -> void: _artistic_stack.select_execution_onebit_style(idx)
	)


func _add_preset_section(
	parent: VBoxContainer,
	header_text: String,
	names: PackedStringArray,
	on_select: Callable
) -> Array[Button]:
	var header := Label.new()
	header.text = header_text
	OttomanUIStyle.style_label(header, 10, OttomanUIStyle.TURQUOISE, &"semibold", 1)
	parent.add_child(header)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 3)
	parent.add_child(grid)

	var buttons: Array[Button] = []
	for i in range(names.size()):
		var btn := Button.new()
		btn.text = names[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override(&"font", OttomanUIStyle.get_font_semibold())
		btn.add_theme_font_size_override(&"font_size", 10)
		btn.add_theme_color_override(&"font_color", OttomanUIStyle.IVORY)
		btn.pressed.connect(on_select.bind(i))
		grid.add_child(btn)
		buttons.append(btn)
	return buttons


func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 5.0
	sb.content_margin_top = 2.0
	sb.content_margin_right = 5.0
	sb.content_margin_bottom = 2.0
	sb.bg_color = bg
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = border
	return sb


func _refresh_picker_highlights() -> void:
	if _artistic_stack == null:
		return
	_apply_button_group_style(_tm_buttons, _artistic_stack.get_tonemapper_index())
	_apply_button_group_style(_px_buttons, _artistic_stack.get_propixelizer_index())
	_apply_button_group_style(_ob_buttons, _artistic_stack.get_onebit_index())
	_apply_button_group_style(_exec_buttons, _artistic_stack.get_execution_style_index())


func _apply_button_group_style(buttons: Array[Button], active_idx: int) -> void:
	for i in range(buttons.size()):
		var btn := buttons[i]
		var is_active := (i == active_idx)
		var normal_sb := _style_active if is_active else _style_normal
		btn.add_theme_stylebox_override(&"normal", normal_sb)
		btn.add_theme_stylebox_override(&"hover", _style_active if is_active else _style_hover)
		btn.add_theme_stylebox_override(&"pressed", _style_active)
		btn.add_theme_color_override(&"font_color", Color("FFFDF5") if is_active else Color("CFCBBF"))
