class_name PlayerHUDWidget
extends Control
## Top-left Neo-Ottoman player vitals, Kazan cauldron medallion, and tactical strip.

const PATH_ICON_BACK := "res://assets/textures/ui/gothic/G_Icon_back.png"
const PATH_HERO_RING := "res://assets/textures/ui/gothic/Hero_Ring.png"
const PATH_BAR_FRAME := "res://assets/textures/ui/gothic/Loading_frame.png"
const PATH_LINE_DARK := "res://assets/textures/ui/gothic/G_Line_Dark.png"
const PATH_LINE_BLUE := "res://assets/textures/ui/gothic/G_Line_blue.png"
const PATH_LINE_YELLOW := "res://assets/textures/ui/gothic/G_Line_yellow.png"
const PATH_BOTTLE := "res://assets/textures/ui/gothic/bottle_icon.png"
const PATH_RING_OUTER := "res://assets/textures/ui/scifi/scifi_ring_outer.png"
const PATH_RING_INNER := "res://assets/textures/ui/scifi/scifi_ring_inner.png"
const PATH_GLOW_RING := "res://assets/textures/ui/scifi/scifi_glow_ring.png"
const PATH_HEART := "res://assets/textures/ui/flat_dark/icon_heart.png"
const PATH_FIRE := "res://assets/textures/ui/flat_dark/icon_fire.png"
const PATH_CIRCLE_FILL := "res://assets/textures/ui/flat_dark/circle_fill.png"

var _player: PlayerController
var _orb_fill: TextureProgressBar
var _ring_outer: TextureRect
var _ring_inner: TextureRect
var _glow_halo: TextureRect
var _pct_label: Label
var _fire_icon: TextureRect
var _hp_sockets: Array[Control] = []
var _hp_hearts: Array[TextureRect] = []
var _kazan_bar: TextureProgressBar
var _tier_label: Label
var _pill_flask: PanelContainer
var _flask_label: Label
var _pill_tufek: PanelContainer
var _tufek_label: Label
var _last_hp: int = -1
var _pulse_time: float = 0.0
var _tex_line_blue: Texture2D
var _tex_line_yellow: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(14.0, 12.0)
	size = Vector2(310.0, 92.0)
	_tex_line_blue = load(PATH_LINE_BLUE) as Texture2D
	_tex_line_yellow = load(PATH_LINE_YELLOW) as Texture2D
	_build_medallion()
	_build_right_column()


func bind_player(player: PlayerController) -> void:
	_player = player
	if _player == null:
		return
	if _player.health and not _player.health.health_changed.is_connected(_on_health_changed):
		_player.health.health_changed.connect(_on_health_changed)
		_last_hp = _player.health.current_hp
	if _player.health and _hp_hearts.size() != _player.health.max_hp:
		_rebuild_hearts(_player.health.max_hp)
	if _player.musket_cap:
		if not _player.musket_cap.pips_changed.is_connected(_on_kazan_changed):
			_player.musket_cap.pips_changed.connect(_on_kazan_changed)
		if not _player.musket_cap.tier_changed.is_connected(_on_tier_changed):
			_player.musket_cap.tier_changed.connect(_on_tier_changed)
	if not _player.flask_changed.is_connected(_on_flask_changed):
		_player.flask_changed.connect(_on_flask_changed)
	_refresh_hp(false)
	_refresh_kazan()
	_refresh_flask()


func _process(delta: float) -> void:
	_pulse_time += delta
	var tier := _player.musket_cap.get_tier() if (_player and _player.musket_cap) else 0
	var is_overdrive := _player.musket_cap.can_fire() if (_player and _player.musket_cap) else false
	var speed := 0.35 + float(tier) * 0.42
	if _ring_outer:
		_ring_outer.rotation += delta * speed
	if _ring_inner:
		_ring_inner.rotation -= delta * speed * 1.45
	if _glow_halo:
		_glow_halo.visible = is_overdrive
		if is_overdrive:
			_glow_halo.modulate.a = 0.48 + 0.34 * sin(_pulse_time * 6.5)
	if _pill_tufek:
		var can_quick := _player.musket_cap.can_quick_fire() if (_player and _player.musket_cap) else false
		_pill_tufek.visible = can_quick
		if is_overdrive:
			_pill_tufek.modulate.a = 0.72 + 0.28 * sin(_pulse_time * 7.5)
		elif can_quick:
			_pill_tufek.modulate.a = 0.94


func _build_medallion() -> void:
	_glow_halo = _make_tex(PATH_GLOW_RING, Vector2(-5.0, -5.0), Vector2(78.0, 78.0), OttomanUIStyle.AMBER)
	_glow_halo.visible = false
	add_child(_glow_halo)
	var backing := _make_tex(PATH_CIRCLE_FILL, Vector2(6.0, 6.0), Vector2(56.0, 56.0), Color(0.05, 0.07, 0.13, 0.94))
	add_child(backing)
	_orb_fill = TextureProgressBar.new()
	_orb_fill.nine_patch_stretch = true
	_orb_fill.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	_orb_fill.max_value = 100.0
	_orb_fill.texture_progress = load(PATH_CIRCLE_FILL) as Texture2D
	_orb_fill.tint_progress = OttomanUIStyle.TURQUOISE
	_orb_fill.position = Vector2(9.0, 9.0)
	_orb_fill.custom_minimum_size = Vector2(50.0, 50.0)
	_orb_fill.size = Vector2(50.0, 50.0)
	_orb_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_orb_fill)
	_ring_outer = _make_rot_ring(PATH_RING_OUTER, OttomanUIStyle.TURQUOISE)
	_ring_inner = _make_rot_ring(PATH_RING_INNER, Color(0.094, 0.839, 0.816, 0.78))
	add_child(_ring_outer)
	add_child(_ring_inner)
	add_child(_make_tex(PATH_HERO_RING, Vector2.ZERO, Vector2(68.0, 68.0), OttomanUIStyle.BRASS))
	_fire_icon = _make_tex(PATH_FIRE, Vector2(22.0, 22.0), Vector2(24.0, 24.0), Color("FFF3CC"))
	_fire_icon.visible = false
	add_child(_fire_icon)
	_pct_label = Label.new()
	_pct_label.position = Vector2(6.0, 22.0)
	_pct_label.size = Vector2(56.0, 24.0)
	_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_pct_label, 12, OttomanUIStyle.IVORY, &"bold", 2)
	_pct_label.text = "0%"
	add_child(_pct_label)


func _build_right_column() -> void:
	_rebuild_hearts(6)
	var track := _make_tex(PATH_LINE_DARK, Vector2(80.0, 38.0), Vector2(206.0, 12.0), Color(0.75, 0.78, 0.85, 0.95))
	add_child(track)
	_kazan_bar = TextureProgressBar.new()
	_kazan_bar.nine_patch_stretch = true
	_kazan_bar.max_value = 100.0
	_kazan_bar.texture_progress = load(PATH_LINE_BLUE) as Texture2D
	_kazan_bar.tint_progress = OttomanUIStyle.TURQUOISE
	_kazan_bar.position = Vector2(80.0, 38.0)
	_kazan_bar.custom_minimum_size = Vector2(206.0, 12.0)
	_kazan_bar.size = Vector2(206.0, 12.0)
	_kazan_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kazan_bar)
	add_child(_make_tex(PATH_BAR_FRAME, Vector2(76.0, 35.0), Vector2(214.0, 18.0), OttomanUIStyle.BRASS))
	_tier_label = Label.new()
	_tier_label.position = Vector2(77.0, 54.0)
	_tier_label.size = Vector2(230.0, 16.0)
	OttomanUIStyle.style_label(_tier_label, 10, OttomanUIStyle.TURQUOISE_BRIGHT, &"bold", 2)
	_tier_label.text = "SESSİZLİK"
	add_child(_tier_label)
	var strip := HBoxContainer.new()
	strip.position = Vector2(76.0, 71.0)
	strip.add_theme_constant_override(&"separation", 4)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	_pill_flask = _make_pill("Q ×2", Color(0.18, 0.22, 0.34, 0.88), OttomanUIStyle.BRASS_DIM, PATH_BOTTLE)
	_flask_label = _pill_flask.find_child("*", true, false) as Label
	if _flask_label == null:
		for c in _pill_flask.get_child(0).get_children():
			if c is Label:
				_flask_label = c as Label
				break
	_pill_tufek = _make_pill("[E] QUICK SHOT", Color(0.08, 0.30, 0.30, 0.96), OttomanUIStyle.TURQUOISE)
	for c in _pill_tufek.get_child(0).get_children():
		if c is Label:
			_tufek_label = c as Label
			break
	_pill_tufek.visible = false
	for p in [_pill_flask, _pill_tufek]:
		strip.add_child(p)


func _make_tex(path: String, pos: Vector2, sz: Vector2, tint: Color) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.texture = load(path) as Texture2D
	tex_rect.custom_minimum_size = sz
	tex_rect.position = pos
	tex_rect.size = sz
	tex_rect.modulate = tint
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect


func _make_rot_ring(path: String, tint: Color) -> TextureRect:
	var tex_rect := _make_tex(path, Vector2(4.0, 4.0), Vector2(60.0, 60.0), tint)
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.pivot_offset = Vector2(30.0, 30.0)
	return tex_rect


func _make_pill(text: String, bg: Color, border: Color, icon_path: String = "") -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_flat_box(bg, border, 1, 5.0, 1.0))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 3)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(hb)
	if icon_path != "":
		var ic := _make_tex(icon_path, Vector2.ZERO, Vector2(12.0, 12.0), OttomanUIStyle.IVORY)
		ic.custom_minimum_size = Vector2(12.0, 12.0)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)
	var lbl := Label.new()
	OttomanUIStyle.style_label(lbl, 9, OttomanUIStyle.IVORY, &"semibold", 1)
	lbl.text = text
	hb.add_child(lbl)
	return pc


func _on_health_changed(_hp: int, _max_hp: int) -> void:
	_refresh_hp(true)


func _on_kazan_changed(_cur: float, _max_val: float) -> void:
	_refresh_kazan()


func _on_tier_changed(tier: int, _tier_name: String) -> void:
	_refresh_kazan()
	if tier == 3:
		CombatQuery.play_sfx(self, &"scifi_overdrive_burst", -8.0, 0.04, 1.1)


func _rebuild_hearts(count: int) -> void:
	for s in _hp_sockets:
		if is_instance_valid(s):
			s.queue_free()
	_hp_sockets.clear()
	_hp_hearts.clear()
	for i in range(maxi(1, count)):
		var sock := Control.new()
		sock.position = Vector2(76.0 + float(i) * 33.0, 3.0)
		sock.size = Vector2(28.0, 28.0)
		sock.pivot_offset = Vector2(14.0, 14.0)
		sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sock.add_child(_make_tex(PATH_ICON_BACK, Vector2.ZERO, Vector2(28.0, 28.0), Color(0.24, 0.21, 0.18, 0.94)))
		var heart := _make_tex(PATH_HEART, Vector2(6.0, 6.0), Vector2(16.0, 16.0), Color("EE3050"))
		sock.add_child(heart)
		add_child(sock)
		_hp_sockets.append(sock)
		_hp_hearts.append(heart)


func _refresh_hp(animate: bool) -> void:
	var max_hp := _player.health.max_hp if (_player and _player.health) else 6
	if _hp_hearts.size() != max_hp:
		_rebuild_hearts(max_hp)
	var cur := _player.health.current_hp if (_player and _player.health) else max_hp
	for i in range(_hp_hearts.size()):
		var alive := i < cur
		_hp_hearts[i].modulate = Color("EE3050") if alive else Color(0.24, 0.27, 0.36, 0.55)
		var flipped := (cur < _last_hp and i >= cur and i < _last_hp) or (cur > _last_hp and i >= _last_hp and i < cur)
		if animate and _last_hp >= 0 and flipped:
			var sock := _hp_sockets[i]
			sock.scale = Vector2(1.28, 1.28)
			create_tween().tween_property(sock, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	_last_hp = cur
	_refresh_flask()


func _on_flask_changed(_charges: int, _max_charges: int) -> void:
	_refresh_flask()


func _refresh_flask() -> void:
	if _pill_flask == null or _player == null:
		return
	var charges := _player.flask_charges
	if _flask_label:
		_flask_label.text = "Q ×%d" % charges
		var wounded := _player.health != null and _player.health.current_hp < _player.health.max_hp
		_flask_label.add_theme_color_override(&"font_color", OttomanUIStyle.AMBER if (wounded and charges > 0) else OttomanUIStyle.IVORY)
	_pill_flask.modulate.a = 0.42 if charges <= 0 else 1.0


func _refresh_kazan() -> void:
	if _player == null or _player.musket_cap == null:
		return
	var cap := _player.musket_cap
	var ratio := clampf(cap.current_pips / maxf(0.01, cap.max_pips), 0.0, 1.0)
	var is_overdrive := cap.can_fire()
	var col := OttomanUIStyle.AMBER if is_overdrive else OttomanUIStyle.TURQUOISE.lerp(OttomanUIStyle.AMBER, ratio * 0.35)
	_orb_fill.value = ratio * 100.0
	_orb_fill.tint_progress = col
	_kazan_bar.value = ratio * 100.0
	_kazan_bar.texture_progress = _tex_line_yellow if is_overdrive else _tex_line_blue
	_kazan_bar.tint_progress = Color(1.15, 1.0, 0.72, 1.0) if is_overdrive else Color(0.65, 1.15, 1.12, 1.0)
	_ring_outer.modulate = col
	_fire_icon.visible = is_overdrive
	_pct_label.visible = not is_overdrive
	_pct_label.text = "%d%%" % int(round(ratio * 100.0))
	if is_overdrive:
		if _tufek_label:
			_tufek_label.text = "[E] OVERDRIVE"
			_tufek_label.add_theme_color_override(&"font_color", OttomanUIStyle.AMBER)
		_tier_label.text = "KAZAN OVERDRIVE ◆ TÜFEK [E]"
		_tier_label.add_theme_color_override(&"font_color", OttomanUIStyle.AMBER)
	else:
		if _tufek_label:
			_tufek_label.text = "[E] QUICK SHOT"
			_tufek_label.add_theme_color_override(&"font_color", OttomanUIStyle.TURQUOISE_BRIGHT)
		_tier_label.text = cap.get_tier_name()
		_tier_label.add_theme_color_override(&"font_color", OttomanUIStyle.TURQUOISE_BRIGHT)
