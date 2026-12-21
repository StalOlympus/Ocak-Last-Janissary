extends Control

const SLOWMO_FX_SHADER: Shader = preload("res://shaders/slowmo_impact_fx.gdshader")

@onready var viewport_display: TextureRect = $ViewportDisplay
@onready var artistic_stack: ArtisticPostProcessStack = $ArtisticPostProcess
@onready var pixel_viewport: SubViewport = $PixelViewport
@onready var combat_hud: CombatHUD = $CombatHUD
@onready var game_menu: GameMenuOverlay = $GameMenuOverlay
@onready var tech_test_hud: TechTestHUD = $TechTestHUD
@onready var music_director: MusicDirectorComponent = $MusicDirector

var _fx_mat: ShaderMaterial
var _fx_time: float = 0.0
var _last_usec: int = 0
var _cam_rig: CameraRigComponent
var _room_controller: CombatRoomController


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()
	if viewport_display and pixel_viewport:
		pixel_viewport.process_mode = Node.PROCESS_MODE_PAUSABLE
		viewport_display.texture = pixel_viewport.get_texture()
		viewport_display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_fx_mat = ShaderMaterial.new()
		_fx_mat.shader = SLOWMO_FX_SHADER
		viewport_display.material = _fx_mat

	if pixel_viewport:
		var ts := pixel_viewport.find_child("TimeScaleComponent", true, false) as TimeScaleComponent
		if ts:
			if not ts.slowmo_visual_updated.is_connected(_on_slowmo_visual_updated):
				ts.slowmo_visual_updated.connect(_on_slowmo_visual_updated)
			if not ts.shockwave_updated.is_connected(_on_shockwave_updated):
				ts.shockwave_updated.connect(_on_shockwave_updated)
			if not ts.screen_slice_updated.is_connected(_on_screen_slice_updated):
				ts.screen_slice_updated.connect(_on_screen_slice_updated)
			if not ts.execution_onebit_updated.is_connected(_on_execution_onebit_updated):
				ts.execution_onebit_updated.connect(_on_execution_onebit_updated)
		_cam_rig = pixel_viewport.find_child("CameraRig", true, false) as CameraRigComponent
		if _cam_rig and not _cam_rig.pixel_snap_offset_updated.is_connected(_on_pixel_snap_offset_updated):
			_cam_rig.pixel_snap_offset_updated.connect(_on_pixel_snap_offset_updated)
		_room_controller = pixel_viewport.find_child("CombatRoomController", true, false) as CombatRoomController
	if combat_hud and pixel_viewport:
		combat_hud.bind_stage(pixel_viewport)
	if music_director and pixel_viewport:
		music_director.bind_stage(pixel_viewport)
	if _room_controller is ChapterController:
		var ch := _room_controller as ChapterController
		if not ch.chapter_completed.is_connected(_on_chapter_completed):
			ch.chapter_completed.connect(_on_chapter_completed)
	if game_menu:
		game_menu.game_started.connect(func() -> void:
			if combat_hud:
				combat_hud.set_menu_hidden(false)
			if music_director:
				music_director.set_paused_duck(false)
				music_director.set_track_state(MusicDirectorComponent.TrackState.COMBAT)
		)
		game_menu.title_shown.connect(func() -> void:
			if combat_hud:
				combat_hud.set_menu_hidden(true)
			if music_director:
				music_director.set_paused_duck(false)
				music_director.set_track_state(MusicDirectorComponent.TrackState.TITLE)
		)
		game_menu.pause_changed.connect(func(is_paused: bool) -> void:
			if music_director:
				music_director.set_paused_duck(is_paused)
		)
		game_menu.restart_requested.connect(func() -> void:
			if _room_controller is ChapterController:
				(_room_controller as ChapterController).restart_chapter_from_start()
			elif _room_controller:
				_room_controller.reset_room()
			game_menu.resume_game()
			if combat_hud:
				combat_hud.set_menu_hidden(false)
			if music_director:
				music_director.set_paused_duck(false)
				music_director.on_arena_restarted()
		)
		game_menu.presets_requested.connect(func() -> void:
			if tech_test_hud:
				tech_test_hud.toggle_preset_picker()
		)
		game_menu.ui_sfx_requested.connect(func(sfx_id: StringName) -> void:
			if music_director:
				music_director.play_ui_sfx(sfx_id)
		)
		game_menu.quit_requested.connect(func() -> void:
			get_tree().quit()
		)
		if game_menu.show_title_on_start:
			if combat_hud:
				combat_hud.set_menu_hidden(true)
			if music_director:
				music_director.set_track_state(MusicDirectorComponent.TrackState.TITLE, 0.2)
	if artistic_stack and not artistic_stack.presets_changed.is_connected(_sync_camera_pixel_scale):
		artistic_stack.presets_changed.connect(_sync_camera_pixel_scale)
	_sync_camera_pixel_scale()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_ESCAPE or key_ev.keycode == KEY_P:
			if tech_test_hud and tech_test_hud.is_preset_picker_visible():
				if key_ev.keycode == KEY_ESCAPE:
					tech_test_hud.toggle_preset_picker()
			elif game_menu and not game_menu.is_title_visible() and not game_menu.is_story_visible() and not game_menu.is_victory_visible():
				game_menu.toggle_pause()
			get_viewport().set_input_as_handled()
		elif OS.is_debug_build():
			if key_ev.keycode == KEY_F2 and artistic_stack:
				artistic_stack.cycle_tonemapper_preset()
			elif key_ev.keycode == KEY_F3 and artistic_stack:
				artistic_stack.cycle_onebit_preset()
			elif key_ev.keycode == KEY_F4 and tech_test_hud:
				tech_test_hud.toggle_preset_picker()
			elif key_ev.keycode == KEY_F5 and artistic_stack:
				artistic_stack.cycle_propixelizer_preset()
			elif key_ev.keycode == KEY_F6 and tech_test_hud:
				tech_test_hud.toggle_debug_bar()


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now_usec
	_fx_time += real_dt
	if _fx_mat:
		_fx_mat.set_shader_parameter("fx_time", _fx_time)


func _on_slowmo_visual_updated(
	weight: float,
	flash: float,
	impact_cut: float,
	accent_color: Color,
	letterbox: float,
	_zoom_fov_delta: float,
	_focus_world: Vector3
) -> void:
	if _fx_mat:
		_fx_mat.set_shader_parameter("slowmo_weight", weight)
		_fx_mat.set_shader_parameter("impact_flash", flash)
		_fx_mat.set_shader_parameter("impact_cut", impact_cut)
		_fx_mat.set_shader_parameter("accent_color", accent_color)
		_fx_mat.set_shader_parameter("letterbox_amount", letterbox)


func _on_execution_onebit_updated(weight: float, accent_color: Color, inverted: bool) -> void:
	if artistic_stack:
		artistic_stack.set_execution_onebit(weight, accent_color, inverted)


func _on_shockwave_updated(progress: float, strength: float, world_pos: Vector3, color: Color) -> void:
	if _fx_mat == null:
		return
	var center_uv := Vector2(0.5, 0.5)
	if pixel_viewport and world_pos != Vector3.ZERO:
		var cam := pixel_viewport.get_camera_3d()
		if cam and not cam.is_position_behind(world_pos):
			var vp_size := Vector2(pixel_viewport.size)
			if vp_size.x > 0.0 and vp_size.y > 0.0:
				var screen_pt := cam.unproject_position(world_pos) / vp_size
				center_uv = screen_pt.clamp(Vector2(-0.1, -0.1), Vector2(1.1, 1.1))
	_fx_mat.set_shader_parameter("shockwave_center", center_uv)
	_fx_mat.set_shader_parameter("shockwave_progress", progress)
	_fx_mat.set_shader_parameter("shockwave_strength", strength)
	_fx_mat.set_shader_parameter("shockwave_color", color)


func _on_screen_slice_updated(strength: float, world_pos: Vector3, angle_rad: float, color: Color) -> void:
	if _fx_mat == null:
		return
	var center_uv := Vector2(0.5, 0.5)
	if pixel_viewport and world_pos != Vector3.ZERO:
		var cam := pixel_viewport.get_camera_3d()
		if cam and not cam.is_position_behind(world_pos):
			var vp_size := Vector2(pixel_viewport.size)
			if vp_size.x > 0.0 and vp_size.y > 0.0:
				var screen_pt := cam.unproject_position(world_pos) / vp_size
				center_uv = screen_pt.clamp(Vector2(-0.1, -0.1), Vector2(1.1, 1.1))
	_fx_mat.set_shader_parameter("slice_center", center_uv)
	_fx_mat.set_shader_parameter("slice_angle", angle_rad)
	_fx_mat.set_shader_parameter("slice_strength", strength)
	_fx_mat.set_shader_parameter("slice_color", color)


func _sync_camera_pixel_scale() -> void:
	if _cam_rig and artistic_stack:
		_cam_rig.set_pixel_scale(artistic_stack.get_active_pixel_scale())


func _on_pixel_snap_offset_updated(offset: Vector2) -> void:
	if _fx_mat:
		_fx_mat.set_shader_parameter("subpixel_offset", offset)


func _on_chapter_completed(chapter_title: String, elapsed_sec: float) -> void:
	if combat_hud:
		combat_hud.set_menu_hidden(true)
	if game_menu:
		game_menu.show_victory(chapter_title, elapsed_sec)
