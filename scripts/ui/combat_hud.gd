class_name CombatHUD
extends CanvasLayer
## Root combat HUD layer hosting PlayerHUDWidget, BossHUDWidget, zone banners, and advance cue.

@export var player_path: NodePath

var _hud_root: Control
var _player_widget: PlayerHUDWidget
var _boss_widget: BossHUDWidget
var _banner_box: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween
var _whisper_bar: StoryWhisperBar
var _hud_enabled_by_user: bool = true
var _menu_hidden: bool = false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	_hud_root = Control.new()
	_hud_root.name = "HudRoot"
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	_player_widget = PlayerHUDWidget.new()
	_player_widget.name = "PlayerHUDWidget"
	_hud_root.add_child(_player_widget)

	_boss_widget = BossHUDWidget.new()
	_boss_widget.name = "BossHUDWidget"
	_hud_root.add_child(_boss_widget)

	_build_banner()
	_whisper_bar = StoryWhisperBar.new()
	_hud_root.add_child(_whisper_bar)

	var player := get_node_or_null(player_path) as PlayerController
	if player:
		_player_widget.bind_player(player)
	_sync_visibility()


func bind_stage(stage_root: Node) -> void:
	if stage_root == null:
		return
	var player := get_node_or_null(player_path) as PlayerController
	if player == null:
		player = stage_root.find_child("Player", true, false) as PlayerController
	if player and _player_widget:
		_player_widget.bind_player(player)
	var chapter := stage_root.find_child("CombatRoomController", true, false) as ChapterController
	if chapter:
		if not chapter.banner_requested.is_connected(show_banner):
			chapter.banner_requested.connect(show_banner)
		if not chapter.advance_hint_changed.is_connected(set_advance_hint):
			chapter.advance_hint_changed.connect(set_advance_hint)
		if not chapter.whisper_requested.is_connected(show_whisper):
			chapter.whisper_requested.connect(show_whisper)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"toggle_hud"):
		_hud_enabled_by_user = not _hud_enabled_by_user
		_sync_visibility()


func show_banner(title: String, subtitle: String, accent: Color = Color("D4A24C"), duration: float = 2.6) -> void:
	if _banner_box == null:
		return
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_title.text = title
	_banner_title.add_theme_color_override(&"font_color", accent)
	_banner_sub.text = subtitle
	_banner_sub.visible = not subtitle.is_empty()
	_banner_box.visible = true
	_banner_box.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_box, "modulate:a", 1.0, 0.25).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(duration)
	_banner_tween.tween_property(_banner_box, "modulate:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	_banner_tween.tween_callback(func() -> void: _banner_box.visible = false)


func show_whisper(speaker: String, text: String, accent: Color = Color("D9B062"), duration: float = 3.6) -> void:
	if _whisper_bar:
		_whisper_bar.show_whisper(speaker, text, accent, duration)


func set_advance_hint(_show_hint: bool) -> void:
	pass


func set_menu_hidden(hidden: bool) -> void:
	_menu_hidden = hidden
	_sync_visibility()


func _build_banner() -> void:
	_banner_box = PanelContainer.new()
	_banner_box.anchor_left = 0.5
	_banner_box.anchor_right = 0.5
	_banner_box.offset_left = -168.0; _banner_box.offset_right = 168.0
	_banner_box.offset_top = 12.0; _banner_box.offset_bottom = 58.0
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_flat_box(Color(0.03, 0.04, 0.09, 0.84), OttomanUIStyle.BRASS, 1, 14.0, 5.0))
	_banner_box.visible = false
	var vb := VBoxContainer.new(); vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override(&"separation", 1); vb.mouse_filter = Control.MOUSE_FILTER_IGNORE; _banner_box.add_child(vb)
	_banner_title = Label.new(); _banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_banner_title, 15, OttomanUIStyle.BRASS_BRIGHT, &"black", 2); vb.add_child(_banner_title)
	_banner_sub = Label.new(); _banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_banner_sub, 10, OttomanUIStyle.IVORY, &"semibold", 1); vb.add_child(_banner_sub)
	_hud_root.add_child(_banner_box)


func _sync_visibility() -> void:
	if _hud_root:
		_hud_root.visible = _hud_enabled_by_user and not _menu_hidden
