class_name StoryOverlayView
extends Control
## Skippable typewriter Opening Prologue overlay driven by Chapter01Story.PROLOGUE_SLIDES.

signal story_finished(launch_game: bool)
signal confirm_sfx

const CHARS_PER_SEC: float = 52.0
const PATH_KEYART := "res://assets/textures/ui/title_keyart_kapalicarsi.png"
const PATH_FALLBACK_BG := "res://assets/textures/skyboxes/title_backdrop_storm.png"

var _slide_idx: int = 0
var _launch_after: bool = false
var _full_text: String = ""
var _shown_chars: float = 0.0
var _tag_lbl: Label
var _title_lbl: Label
var _body_lbl: Label
var _accent_bar: ColorRect
var _dots_lbl: Label
var _continue_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _process(delta: float) -> void:
	if not visible:
		return
	if _shown_chars < float(_full_text.length()):
		_shown_chars = minf(float(_full_text.length()), _shown_chars + CHARS_PER_SEC * delta)
		_body_lbl.visible_characters = int(_shown_chars)


func open(launch_after: bool) -> void:
	_launch_after = launch_after
	_slide_idx = 0
	visible = true
	_show_slide(0)


func finish_or_skip() -> void:
	if not visible:
		return
	confirm_sfx.emit()
	visible = false
	story_finished.emit(_launch_after)


func advance() -> void:
	if not visible:
		return
	if _shown_chars < float(_full_text.length()):
		_shown_chars = float(_full_text.length())
		_body_lbl.visible_characters = -1
		return
	confirm_sfx.emit()
	if _slide_idx + 1 < Chapter01Story.PROLOGUE_SLIDES.size():
		_slide_idx += 1
		_show_slide(_slide_idx)
	else:
		visible = false
		story_finished.emit(_launch_after)


func reveal_current_instantly() -> void:
	_shown_chars = float(_full_text.length())
	if _body_lbl:
		_body_lbl.visible_characters = -1


func handle_key(keycode: int) -> bool:
	if keycode == KEY_ESCAPE:
		finish_or_skip()
		return true
	if keycode == KEY_SPACE or keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
		advance()
		return true
	return false


func _show_slide(idx: int) -> void:
	var s: Dictionary = Chapter01Story.PROLOGUE_SLIDES[idx]
	var accent: Color = s["accent"] as Color
	_tag_lbl.text = String(s["tag"])
	_tag_lbl.add_theme_color_override(&"font_color", accent)
	_accent_bar.color = accent
	_title_lbl.text = String(s["title"])
	_full_text = String(s["body"])
	_body_lbl.text = _full_text
	_shown_chars = 0.0
	_body_lbl.visible_characters = 0
	var dots := ""
	for i in range(Chapter01Story.PROLOGUE_SLIDES.size()):
		dots += ("◆  " if i == idx else "◇  ")
	_dots_lbl.text = dots.strip_edges()
	var is_last := (idx + 1 >= Chapter01Story.PROLOGUE_SLIDES.size())
	_continue_btn.text = ("ENTER THE VAULTS" if _launch_after else "CLOSE") if is_last else "CONTINUE  ▸"


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = load(PATH_KEYART if ResourceLoader.exists(PATH_KEYART) else PATH_FALLBACK_BG) as Texture2D
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.28, 0.30, 0.38, 1.0)
	add_child(bg)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.015, 0.02, 0.055, 0.78)
	veil.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			advance()
	)
	add_child(veil)
	add_child(TitleAtmosphereFX.new())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(580.0, 240.0)
	card.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_window_style())
	center.add_child(card)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override(&"separation", 10); card.add_child(vb)

	_tag_lbl = Label.new(); OttomanUIStyle.style_label(_tag_lbl, 11, OttomanUIStyle.BRASS, &"bold", 1); vb.add_child(_tag_lbl)
	_title_lbl = Label.new(); OttomanUIStyle.style_label(_title_lbl, 26, OttomanUIStyle.IVORY, &"black", 2); vb.add_child(_title_lbl)
	_accent_bar = ColorRect.new(); _accent_bar.custom_minimum_size = Vector2(180.0, 2.0); vb.add_child(_accent_bar)
	_body_lbl = Label.new(); _body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(520.0, 96.0)
	OttomanUIStyle.style_label(_body_lbl, 13, OttomanUIStyle.IVORY, &"medium", 1); vb.add_child(_body_lbl)

	var footer := HBoxContainer.new(); footer.add_theme_constant_override(&"separation", 12); vb.add_child(footer)
	_dots_lbl = Label.new(); _dots_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_dots_lbl, 12, OttomanUIStyle.BRASS, &"bold", 1); footer.add_child(_dots_lbl)
	var skip_btn := Button.new(); skip_btn.text = "SKIP [ESC]"; skip_btn.custom_minimum_size = Vector2(118.0, 32.0)
	OttomanUIStyle.style_button(skip_btn, 10); skip_btn.pressed.connect(finish_or_skip); footer.add_child(skip_btn)
	_continue_btn = Button.new(); _continue_btn.text = "CONTINUE  ▸"; _continue_btn.custom_minimum_size = Vector2(168.0, 32.0)
	OttomanUIStyle.style_button(_continue_btn, 11); _continue_btn.pressed.connect(advance); footer.add_child(_continue_btn)
