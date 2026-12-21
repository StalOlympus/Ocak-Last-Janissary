class_name GameMenuOverlay
extends CanvasLayer
## Thin coordinator composing TitleScreenView, PauseMenuView, StoryOverlayView, and VictoryOverlayView.

signal game_started
signal title_shown
signal pause_changed(is_paused: bool)
signal restart_requested
@warning_ignore("unused_signal")
signal presets_requested
@warning_ignore("unused_signal")
signal quit_requested
signal ui_sfx_requested(sfx_id: StringName)

@export var show_title_on_start: bool = true

var _menu_root: Control
var _title_view: TitleScreenView
var _pause_view: PauseMenuView
var _story_view: StoryOverlayView
var _victory_view: VictoryOverlayView
var _prologue_seen: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu_root = Control.new()
	_menu_root.name = "MenuRoot"
	_menu_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_menu_root)
	_menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_views()
	if show_title_on_start:
		show_title()
	else:
		start_game()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k := (event as InputEventKey).keycode
	if _story_view and _story_view.visible:
		if _story_view.handle_key(k):
			get_viewport().set_input_as_handled()
	elif _pause_view and _pause_view.is_standalone_controls() and k == KEY_ESCAPE:
		_pause_view.close_controls_or_resume()
		get_viewport().set_input_as_handled()
	elif _title_view and _title_view.visible and not (_pause_view and _pause_view.is_standalone_controls()):
		if _title_view.handle_key(k):
			get_viewport().set_input_as_handled()


func show_title() -> void:
	_hide_all(); _title_view.visible = true; _title_view.set_content_visible(true); get_tree().paused = true
	title_shown.emit(); pause_changed.emit(false)

func start_game() -> void:
	_hide_all(); get_tree().paused = false
	game_started.emit(); pause_changed.emit(false)

func toggle_pause() -> void:
	if _title_view.visible or _victory_view.visible or _story_view.visible: return
	if _pause_view.is_standalone_controls(): _pause_view.close_controls_or_resume(); return
	ui_sfx_requested.emit(&"pause")
	if _pause_view.visible: resume_game()
	else: _pause_view.open_pause(); get_tree().paused = true; pause_changed.emit(true)

func resume_game() -> void:
	_pause_view.visible = false; _victory_view.visible = false
	get_tree().paused = false; pause_changed.emit(false)

func show_victory(chapter_title_text: String, elapsed_sec: float) -> void:
	_hide_all(); _victory_view.open(chapter_title_text, elapsed_sec)
	get_tree().paused = true; pause_changed.emit(true)

func open_prologue(launch_after: bool = false) -> void:
	_hide_all(); get_tree().paused = true; _story_view.open(launch_after)

func _hide_all() -> void:
	_title_view.visible = false; _pause_view.visible = false
	_story_view.visible = false; _victory_view.visible = false


func is_victory_visible() -> bool: return _victory_view != null and _victory_view.visible
func is_title_visible() -> bool: return _title_view != null and _title_view.visible
func is_pause_visible() -> bool: return _pause_view != null and _pause_view.visible
func is_story_visible() -> bool: return _story_view != null and _story_view.visible
func is_menu_open() -> bool: return is_title_visible() or is_pause_visible() or is_story_visible()


func _build_views() -> void:
	_title_view = TitleScreenView.new()
	_title_view.play_pressed.connect(_on_title_play_pressed)
	_title_view.controls_pressed.connect(func() -> void: _title_view.set_content_visible(false); _pause_view.open_controls_standalone())
	_title_view.hover_sfx.connect(func() -> void: ui_sfx_requested.emit(&"hover"))
	_title_view.confirm_sfx.connect(func() -> void: ui_sfx_requested.emit(&"confirm"))
	_menu_root.add_child(_title_view)

	_pause_view = PauseMenuView.new()
	_pause_view.resume_pressed.connect(resume_game)
	_pause_view.restart_pressed.connect(func() -> void: restart_requested.emit())
	_pause_view.title_pressed.connect(show_title)
	_pause_view.controls_closed.connect(func() -> void: _title_view.set_content_visible(true))
	_pause_view.hover_sfx.connect(func() -> void: ui_sfx_requested.emit(&"hover"))
	_pause_view.confirm_sfx.connect(func() -> void: ui_sfx_requested.emit(&"confirm"))
	_menu_root.add_child(_pause_view)

	_story_view = StoryOverlayView.new()
	_story_view.story_finished.connect(func(launch_game: bool) -> void:
		if launch_game: _prologue_seen = true; start_game()
		else: _title_view.visible = true
	)
	_story_view.confirm_sfx.connect(func() -> void: ui_sfx_requested.emit(&"confirm"))
	_menu_root.add_child(_story_view)

	_victory_view = VictoryOverlayView.new()
	_victory_view.replay_pressed.connect(func() -> void: restart_requested.emit())
	_victory_view.title_pressed.connect(show_title)
	_victory_view.hover_sfx.connect(func() -> void: ui_sfx_requested.emit(&"hover"))
	_victory_view.confirm_sfx.connect(func() -> void: ui_sfx_requested.emit(&"confirm"))
	_menu_root.add_child(_victory_view)


func _on_title_play_pressed() -> void:
	if not _prologue_seen:
		open_prologue(true)
	else:
		start_game()
