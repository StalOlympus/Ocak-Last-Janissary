class_name TitleScreenView
extends Control
## Asymmetric Neo-Ottoman Cyberpunk Title Screen with key art, scrim, crest, and keyboard navigation.

signal play_pressed
signal controls_pressed
signal hover_sfx
signal confirm_sfx

const PATH_KEYART := "res://assets/textures/ui/title_keyart_kapalicarsi.png"
const PATH_FALLBACK_BG := "res://assets/textures/skyboxes/title_backdrop_storm.png"
const PATH_HERO_RING := "res://assets/textures/ui/gothic/Hero_Ring.png"
const PATH_RING_OUTER := "res://assets/textures/ui/scifi/scifi_ring_outer.png"
const PATH_RING_INNER := "res://assets/textures/ui/scifi/scifi_ring_inner.png"

var _backdrop: TextureRect
var _left_col: Control
var _footer: Label
var _crest_outer: TextureRect
var _crest_inner: TextureRect
var _buttons: Array[Button] = []
var _labels: Array[String] = []
var _callbacks: Array[Callable] = []
var _selected_idx: int = 0
var _bg_time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); clip_contents = true
	_build_layers(); _select_index(0, false)

func _process(delta: float) -> void:
	if not visible: return
	_bg_time += delta
	if _crest_outer: _crest_outer.rotation += delta * 0.25
	if _crest_inner: _crest_inner.rotation -= delta * 0.42
	if _backdrop:
		var drift := sin(_bg_time * 0.18) * 14.0
		_backdrop.offset_left = -22.0 + drift; _backdrop.offset_right = 22.0 + drift

func handle_key(keycode: int) -> bool:
	if keycode == KEY_UP or keycode == KEY_W:
		_select_index((_selected_idx - 1 + _buttons.size()) % _buttons.size(), true); return true
	if keycode == KEY_DOWN or keycode == KEY_S:
		_select_index((_selected_idx + 1) % _buttons.size(), true); return true
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE:
		confirm_sfx.emit(); _callbacks[_selected_idx].call(); return true
	return false

func _select_index(idx: int, play_sfx: bool) -> void:
	_selected_idx = clampi(idx, 0, maxi(0, _buttons.size() - 1))
	for i in range(_buttons.size()):
		var active := (i == _selected_idx)
		_buttons[i].text = ("◆   " + _labels[i] + "   ◆") if active else _labels[i]
		_buttons[i].add_theme_color_override(&"font_color", OttomanUIStyle.BRASS_BRIGHT if active else OttomanUIStyle.IVORY)
		_buttons[i].modulate = Color(1.06, 1.02, 0.94, 1.0) if active else Color(0.90, 0.90, 0.94, 0.92)
	if play_sfx: hover_sfx.emit()

func set_content_visible(show_content: bool) -> void:
	if _left_col: _left_col.visible = show_content
	if _footer: _footer.visible = show_content

func _build_layers() -> void:
	var base := ColorRect.new(); base.set_anchors_preset(Control.PRESET_FULL_RECT); base.color = Color(0.015, 0.02, 0.05, 1.0); add_child(base)
	var bg_path := PATH_KEYART if ResourceLoader.exists(PATH_KEYART) else PATH_FALLBACK_BG
	_backdrop = TextureRect.new(); _backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _backdrop.texture = load(bg_path) as Texture2D
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT); _backdrop.offset_left = -22.0; _backdrop.offset_top = -14.0
	_backdrop.offset_right = 22.0; _backdrop.offset_bottom = 14.0; _backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_backdrop)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.028, 0.07, 0.88), Color(0.02, 0.028, 0.07, 0.62), Color(0.02, 0.028, 0.07, 0.14)])
	grad.offsets = PackedFloat32Array([0.0, 0.44, 1.0])
	var gtex := GradientTexture2D.new(); gtex.gradient = grad; gtex.fill_from = Vector2(0.0, 0.5); gtex.fill_to = Vector2(1.0, 0.5)
	var scrim := TextureRect.new(); scrim.texture = gtex; scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT); scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(scrim)
	add_child(TitleAtmosphereFX.new())
	_add_hairline(Control.PRESET_TOP_WIDE, 15.0, 16.0); _add_hairline(Control.PRESET_BOTTOM_WIDE, -38.0, -37.0)
	_build_left_column(); _build_footer()

func _build_left_column() -> void:
	var margin := MarginContainer.new(); _left_col = margin; margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 48); margin.add_theme_constant_override(&"margin_bottom", 24); add_child(margin)
	var col := VBoxContainer.new(); col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; col.add_theme_constant_override(&"separation", 12); margin.add_child(col)
	var brand := HBoxContainer.new(); brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override(&"separation", 14); col.add_child(brand)
	var crest := Control.new(); crest.custom_minimum_size = Vector2(88.0, 88.0)
	_crest_outer = _make_crest(PATH_RING_OUTER, OttomanUIStyle.TURQUOISE, 88.0)
	_crest_inner = _make_crest(PATH_RING_INNER, Color(0.094, 0.839, 0.816, 0.72), 74.0)
	crest.add_child(_crest_outer); crest.add_child(_crest_inner); crest.add_child(_make_crest(PATH_HERO_RING, OttomanUIStyle.BRASS, 64.0))
	brand.add_child(crest)
	var titles := VBoxContainer.new(); titles.alignment = BoxContainer.ALIGNMENT_CENTER; titles.add_theme_constant_override(&"separation", -4)
	var h1 := Label.new(); OttomanUIStyle.style_label(h1, 58, OttomanUIStyle.IVORY, &"black", 4); h1.text = "OCAK"
	var h2 := Label.new(); OttomanUIStyle.style_label(h2, 15, OttomanUIStyle.BRASS_BRIGHT, &"bold", 2); h2.text = "LAST JANISSARY"
	titles.add_child(h1); titles.add_child(h2); brand.add_child(titles)
	col.add_child(OttomanUIStyle.make_divider(320.0, 2.0, OttomanUIStyle.BRASS))
	var tag := Label.new(); tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(tag, 12, OttomanUIStyle.MUTED, &"semibold", 1); tag.text = "The Hearth was extinguished. One blade remains."
	col.add_child(tag)
	var btns := VBoxContainer.new(); btns.add_theme_constant_override(&"separation", 7); col.add_child(btns)
	_add_btn(btns, "PLAY CHAPTER I", 40.0, func() -> void: play_pressed.emit())
	_add_btn(btns, "CONTROLS", 36.0, func() -> void: controls_pressed.emit())

func _add_btn(parent: VBoxContainer, label: String, h: float, cb: Callable) -> void:
	var idx := _buttons.size()
	var btn := Button.new(); btn.custom_minimum_size = Vector2(320.0, h); btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_button(btn, 12)
	btn.mouse_entered.connect(func() -> void: _select_index(idx, true))
	btn.pressed.connect(func() -> void: confirm_sfx.emit(); cb.call())
	parent.add_child(btn); _buttons.append(btn); _labels.append(label); _callbacks.append(cb)

func _build_footer() -> void:
	_footer = Label.new(); _footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.offset_top = -31.0; _footer.offset_bottom = -8.0; _footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_footer, 10, OttomanUIStyle.MUTED, &"medium", 1)
	_footer.text = "↑/↓ Navigate   •   ENTER Select   •   ESC / P Pause"; add_child(_footer)


func _add_hairline(preset: Control.LayoutPreset, top_y: float, bot_y: float) -> void:
	var bar := ColorRect.new(); bar.set_anchors_preset(preset)
	bar.offset_top = top_y; bar.offset_bottom = bot_y; bar.color = Color(0.851, 0.690, 0.384, 0.45)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bar)


func _make_crest(path: String, tint: Color, sz: float) -> TextureRect:
	var tex_rect := TextureRect.new(); tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture = load(path) as Texture2D; tex_rect.custom_minimum_size = Vector2(sz, sz); tex_rect.size = Vector2(sz, sz)
	tex_rect.position = Vector2((88.0 - sz) * 0.5, (88.0 - sz) * 0.5); tex_rect.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
	tex_rect.modulate = tint; tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect
